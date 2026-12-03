import 'package:flutter_test/flutter_test.dart';
import 'package:psico_doc/controllers/patients_controller.dart';
import 'package:psico_doc/controllers/settings_controller.dart';
import 'package:psico_doc/models/app_settings.dart';
import 'package:psico_doc/models/appointment.dart';
import 'package:psico_doc/models/patient.dart';
import 'package:psico_doc/nlp/analysis_pipeline.dart';
import 'package:psico_doc/services/patient_storage.dart';
import 'package:psico_doc/services/settings_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures/fake_patient_cloud.dart';
import 'fixtures/sample_reports.dart';

void main() {
  late SettingsController settings;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    settings = SettingsController(SettingsStorage());
    await settings.load();
  });

  PatientsController localController() =>
      PatientsController(PatientStorage(), settings: settings);

  Appointment session(
    String id,
    String patient,
    DateTime start, {
    AppointmentStatus status = AppointmentStatus.scheduled,
  }) => Appointment(
    id: id,
    patient: patient,
    start: start,
    duration: Appointment.defaultDuration,
    status: status,
    updatedAt: DateTime(2026, 11, 1),
  );

  test('keeps patients and sessions separate for each account', () async {
    final controller = localController();
    await controller.load('user-a');
    await controller.addPatient('  Paciente   012 ', notes: ' Quinzenal ');
    await controller.saveAppointment(
      session('1', 'Paciente 012', DateTime(2026, 12, 1, 14)),
    );

    final reloaded = localController();
    await reloaded.load('user-a');
    expect(reloaded.patients.single.name, 'Paciente 012');
    expect(reloaded.patients.single.notes, 'Quinzenal');
    expect(reloaded.appointments.single.start, DateTime(2026, 12, 1, 14));

    final otherAccount = localController();
    await otherAccount.load('user-b');
    expect(otherAccount.patients, isEmpty);
    expect(otherAccount.appointments, isEmpty);
  });

  test('keeps birth date and gender, and computes the age', () async {
    final controller = localController();
    await controller.load('user');
    await controller.addPatient(
      'P. 012',
      birthDate: DateTime(2015, 3, 9),
      gender: PatientGender.nonBinary,
    );

    final reloaded = localController();
    await reloaded.load('user');
    final patient = reloaded.patients.single;
    expect(patient.birthDate, DateTime(2015, 3, 9));
    expect(patient.gender, PatientGender.nonBinary);
    expect(patient.ageOn(DateTime(2026, 3, 8)), 10);
    expect(patient.ageOn(DateTime(2026, 3, 9)), 11);
  });

  test('loads data saved before sync timestamps existed', () async {
    SharedPreferences.setMockInitialValues({
      'patients.user':
          '[{"name":"P. 012","created_at":"2026-11-20T12:00:00.000Z",'
          '"notes":"Quinzenal"}]',
      'appointments.user':
          '[{"id":"1","patient":"P. 012","start":"2026-12-01T17:00:00.000Z",'
          '"duration_minutes":50,"status":"scheduled","notes":""}]',
    });
    final controller = localController();
    await controller.load('user');

    final patient = controller.patients.single;
    expect(patient.notes, 'Quinzenal');
    expect(patient.updatedAt, patient.createdAt);
    expect(controller.appointments.single.isDeleted, isFalse);
  });

  test('rejects empty and duplicate patient names', () async {
    final controller = localController();
    await controller.load('user');
    await controller.addPatient('Paciente 012');

    expect(controller.validateNewName('   '), isNotNull);
    expect(controller.validateNewName('paciente  012'), isNotNull);
    expect(controller.validateNewName('Paciente 013'), isNull);
  });

  test('registers the patient of a new session and finds conflicts', () async {
    final controller = localController();
    await controller.load('user');
    await controller.saveAppointment(
      session('1', 'A. B.', DateTime(2026, 12, 1, 14)),
    );
    await controller.saveAppointment(
      session(
        '2',
        'C. D.',
        DateTime(2026, 12, 1, 14, 30),
        status: AppointmentStatus.canceled,
      ),
    );

    expect(controller.patients.map((patient) => patient.name), [
      'A. B.',
      'C. D.',
    ]);

    final overlapping = session('3', 'C. D.', DateTime(2026, 12, 1, 14, 40));
    final afterwards = session('4', 'C. D.', DateTime(2026, 12, 1, 14, 50));
    expect(controller.conflictsWith(overlapping).map((a) => a.id), ['1']);
    expect(controller.conflictsWith(afterwards), isEmpty);

    await controller.removePatient('A. B.');
    expect(controller.appointments.map((a) => a.id), ['2']);
  });

  test('summarizes patients from the registry, reports and agenda', () async {
    final controller = localController();
    await controller.load('user');
    final report = await AnalysisPipeline().run(
      title: sampleReports.first.title,
      rawText: sampleReports.first.text,
      patient: 'Maria Souza',
    );
    final now = DateTime(2026, 11, 26, 12);
    await controller.saveAppointment(
      session(
        'past',
        'Maria Souza',
        DateTime(2026, 11, 20, 10),
        status: AppointmentStatus.missed,
      ),
    );
    await controller.saveAppointment(
      session('next', 'Maria Souza', DateTime(2026, 11, 27, 10)),
    );
    await controller.addPatient('Zeca');

    final summaries = controller.summaries([report]);
    expect(summaries.map((summary) => summary.name), ['Maria Souza', 'Zeca']);

    final maria = summaries.first;
    expect(maria.initials, 'MS');
    expect(maria.reports.single.id, report.id);
    expect(maria.nextAppointment(now)?.id, 'next');
    expect(maria.history(now).map((a) => a.id), ['past']);
    expect(maria.countWith(AppointmentStatus.missed), 1);
    expect(summaries.last.initials, 'ZE');
  });

  group('cloud sync', () {
    late FakePatientCloud cloud;

    setUp(() => cloud = FakePatientCloud());

    Future<PatientsController> device({bool sync = true}) async {
      final deviceSettings = SettingsController(SettingsStorage());
      await deviceSettings.update(AppSettings(syncPatients: sync));
      final controller = PatientsController(
        _MemoryPatientStorage(),
        settings: deviceSettings,
        cloud: cloud,
      );
      await controller.load('user');
      return controller;
    }

    test('keeps everything on the device while sync is off', () async {
      final phone = await device(sync: false);
      await phone.addPatient('P. 012', notes: 'Quinzenal');
      await phone.pendingPush;
      await phone.sync();

      expect(phone.syncEnabled, isFalse);
      expect(cloud.patients, isEmpty);
      expect(cloud.requests, 0);
    });

    test('uploads existing data when sync is turned on', () async {
      final storage = _MemoryPatientStorage();
      final phoneSettings = SettingsController(SettingsStorage());
      final phone = PatientsController(
        storage,
        settings: phoneSettings,
        cloud: cloud,
      );
      await phone.load('user');
      await phone.addPatient('P. 012');

      await phoneSettings.update(const AppSettings(syncPatients: true));
      await _settle(phone);

      expect(cloud.patients.keys, ['P. 012']);
      expect(phone.lastSyncedAt, isNotNull);
      expect(phone.syncError, isNull);
    });

    test('carries edits and deletions between devices', () async {
      final phone = await device();
      await phone.addPatient('P. 012', notes: 'Quinzenal');
      await phone.saveAppointment(
        session('1', 'P. 012', DateTime(2026, 12, 1, 14)),
      );
      await phone.pendingPush;

      final laptop = await device();
      expect(laptop.patients.single.notes, 'Quinzenal');
      expect(laptop.appointments.single.id, '1');

      await laptop.saveDetails(
        'P. 012',
        notes: 'Semanal',
        birthDate: DateTime(2015, 3, 9),
        gender: PatientGender.female,
      );
      await laptop.pendingPush;
      await phone.sync();
      expect(phone.patients.single.notes, 'Semanal');
      expect(phone.patients.single.birthDate, DateTime(2015, 3, 9));
      expect(phone.patients.single.gender, PatientGender.female);

      await phone.removePatient('P. 012');
      await phone.pendingPush;
      await laptop.sync();
      expect(laptop.patients, isEmpty);
      expect(laptop.appointments, isEmpty);
      expect(cloud.patients['P. 012']!.isDeleted, isTrue);
      expect(cloud.patients['P. 012']!.notes, isEmpty);
    });

    test('keeps offline changes and uploads them on the next sync', () async {
      final phone = await device();
      cloud.failing = true;
      await phone.addPatient('P. 012');
      await phone.pendingPush;

      expect(phone.patients.single.name, 'P. 012');
      expect(phone.syncError, isNotNull);
      expect(cloud.patients, isEmpty);

      cloud.failing = false;
      await phone.sync();
      expect(phone.syncError, isNull);
      expect(cloud.patients.keys, ['P. 012']);
    });
  });
}

Future<void> _settle(PatientsController controller) async {
  for (var attempt = 0; attempt < 20 && controller.isSyncing; attempt++) {
    await Future<void>.delayed(Duration.zero);
  }
  await controller.pendingPush;
}

class _MemoryPatientStorage implements PatientStorage {
  final _patients = <String, List<Patient>>{};
  final _appointments = <String, List<Appointment>>{};

  @override
  Future<List<Patient>> loadPatients(String userId) async => [
    ...?_patients[userId],
  ];

  @override
  Future<List<Appointment>> loadAppointments(String userId) async => [
    ...?_appointments[userId],
  ];

  @override
  Future<void> savePatients(String userId, List<Patient> patients) async =>
      _patients[userId] = [...patients];

  @override
  Future<void> saveAppointments(
    String userId,
    List<Appointment> appointments,
  ) async => _appointments[userId] = [...appointments];
}
