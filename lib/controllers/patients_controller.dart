import 'package:flutter/foundation.dart';

import '../models/analyzed_report.dart';
import '../models/appointment.dart';
import '../models/patient.dart';
import '../models/patient_summary.dart';
import '../services/patient_cloud_storage.dart';
import '../services/patient_storage.dart';
import 'settings_controller.dart';

class PatientsController extends ChangeNotifier {
  PatientsController(this._storage, {required this._settings, this._cloud}) {
    _wasSyncEnabled = syncEnabled;
    _settings.addListener(_onSettingsChanged);
  }

  final PatientStorage _storage;
  final SettingsController _settings;
  final PatientCloudStorage? _cloud;
  String? _userId;
  int _loadRequest = 0;
  List<Patient> _patientRecords = [];
  List<Appointment> _appointmentRecords = [];
  late bool _wasSyncEnabled;
  bool _isSyncing = false;
  String? _syncError;
  DateTime? _lastSyncedAt;
  Future<void> _pendingPush = Future.value();

  bool get canSync => _cloud != null;

  bool get syncEnabled => canSync && _settings.settings.syncPatients;

  bool get isSyncing => _isSyncing;

  String? get syncError => _syncError;

  DateTime? get lastSyncedAt => _lastSyncedAt;

  @visibleForTesting
  Future<void> get pendingPush => _pendingPush;

  List<Patient> get patients =>
      List.unmodifiable(_patientRecords.where((patient) => !patient.isDeleted));

  List<Appointment> get appointments => List.unmodifiable(
    _appointmentRecords.where((appointment) => !appointment.isDeleted),
  );

  List<PatientSummary> summaries(Iterable<AnalyzedReport> reports) =>
      PatientSummary.all(
        patients: patients,
        reports: reports,
        appointments: appointments,
      );

  PatientSummary summaryFor(String name, Iterable<AnalyzedReport> reports) =>
      PatientSummary.of(
        name,
        patients: patients,
        reports: reports,
        appointments: appointments,
      );

  List<Appointment> appointmentsOn(DateTime day) => [
    for (final appointment in appointments)
      if (appointment.isOn(day)) appointment,
  ];

  List<Appointment> upcoming(DateTime now) => [
    for (final appointment in appointments)
      if (appointment.isUpcoming(now)) appointment,
  ];

  List<Appointment> conflictsWith(Appointment candidate) => [
    for (final appointment in appointments)
      if (appointment.overlaps(candidate)) appointment,
  ];

  String? validateNewName(String? name) {
    final normalized = normalizePatientName(name);
    if (normalized == null) {
      return 'Informe um código ou as iniciais do paciente.';
    }
    final lowered = normalized.toLowerCase();
    if (patients.any((patient) => patient.name.toLowerCase() == lowered)) {
      return 'Já existe um paciente com esse nome.';
    }
    return null;
  }

  Future<void> load(String userId) async {
    final request = ++_loadRequest;
    _userId = userId;
    final (patients, appointments) = await (
      _storage.loadPatients(userId),
      _storage.loadAppointments(userId),
    ).wait;
    if (request != _loadRequest) return;
    _patientRecords = patients..sort(_byName);
    _appointmentRecords = appointments..sort(_byStart);
    notifyListeners();
    await sync();
  }

  void clear() {
    _loadRequest++;
    _userId = null;
    _patientRecords = [];
    _appointmentRecords = [];
    _isSyncing = false;
    _syncError = null;
    _lastSyncedAt = null;
    _pendingPush = Future.value();
    notifyListeners();
  }

  Future<void> sync() async {
    final cloud = _cloud;
    final userId = _userId;
    if (cloud == null || userId == null || !syncEnabled || _isSyncing) return;
    final request = _loadRequest;
    _isSyncing = true;
    _syncError = null;
    notifyListeners();

    try {
      await _pendingPush;
      final (remotePatients, remoteAppointments) = await (
        cloud.fetchPatients(),
        cloud.fetchAppointments(),
      ).wait;
      if (request != _loadRequest) return;

      final patients = _merge(
        _patientRecords,
        remotePatients,
        keyOf: (patient) => patient.name,
        updatedAtOf: (patient) => patient.updatedAt,
      );
      final appointments = _merge(
        _appointmentRecords,
        remoteAppointments,
        keyOf: (appointment) => appointment.id,
        updatedAtOf: (appointment) => appointment.updatedAt,
      );
      _patientRecords = patients.merged..sort(_byName);
      _appointmentRecords = appointments.merged..sort(_byStart);
      notifyListeners();

      await Future.wait([
        _storage.savePatients(userId, _patientRecords),
        _storage.saveAppointments(userId, _appointmentRecords),
      ]);
      await cloud.upsertPatients(patients.newerLocally);
      await cloud.upsertAppointments(appointments.newerLocally);
      _lastSyncedAt = DateTime.now();
    } catch (_) {
      if (request == _loadRequest) {
        _syncError = 'Não foi possível sincronizar pacientes e agenda.';
      }
    } finally {
      if (request == _loadRequest) {
        _isSyncing = false;
        notifyListeners();
      }
    }
  }

  Future<Patient> addPatient(
    String name, {
    String notes = '',
    DateTime? birthDate,
    PatientGender? gender,
  }) async {
    final now = DateTime.now();
    final patient = Patient(
      name: normalizePatientName(name)!,
      createdAt: now,
      updatedAt: now,
      notes: notes.trim(),
      birthDate: birthDate,
      gender: gender,
    );
    _putPatient(patient);
    await _commit(patients: [patient]);
    return patient;
  }

  Future<void> saveDetails(
    String name, {
    required String notes,
    required DateTime? birthDate,
    required PatientGender? gender,
  }) async {
    final now = DateTime.now();
    final existing =
        _activePatient(name) ??
        Patient(name: name, createdAt: now, updatedAt: now);
    final patient = existing.withDetails(
      updatedAt: now,
      notes: notes.trim(),
      birthDate: birthDate,
      gender: gender,
    );
    _putPatient(patient);
    await _commit(patients: [patient]);
  }

  Patient? patientNamed(String name) => _activePatient(name);

  Future<void> removePatient(String name) async {
    final now = DateTime.now();
    final patient = _activePatient(name)?.markDeleted(now);
    final removedAppointments = [
      for (final appointment in appointments)
        if (appointment.patient == name) appointment.markDeleted(now),
    ];
    if (patient != null) _putPatient(patient);
    removedAppointments.forEach(_putAppointment);
    await _commit(patients: [?patient], appointments: removedAppointments);
  }

  Future<void> saveAppointment(Appointment appointment) async {
    final now = DateTime.now();
    final saved = appointment.copyWith(updatedAt: now);
    final newPatient = _activePatient(saved.patient) == null
        ? Patient(name: saved.patient, createdAt: now, updatedAt: now)
        : null;
    if (newPatient != null) _putPatient(newPatient);
    _putAppointment(saved);
    await _commit(patients: [?newPatient], appointments: [saved]);
  }

  Future<void> removeAppointment(Appointment appointment) async {
    final removed = appointment.markDeleted(DateTime.now());
    _putAppointment(removed);
    await _commit(appointments: [removed]);
  }

  Patient? _activePatient(String name) =>
      patients.where((patient) => patient.name == name).firstOrNull;

  void _putPatient(Patient patient) {
    _patientRecords = [
      for (final saved in _patientRecords)
        if (saved.name != patient.name) saved,
      patient,
    ]..sort(_byName);
  }

  void _putAppointment(Appointment appointment) {
    _appointmentRecords = [
      for (final saved in _appointmentRecords)
        if (saved.id != appointment.id) saved,
      appointment,
    ]..sort(_byStart);
  }

  Future<void> _commit({
    List<Patient> patients = const [],
    List<Appointment> appointments = const [],
  }) async {
    notifyListeners();
    final userId = _userId;
    if (userId == null) return;
    await Future.wait([
      if (patients.isNotEmpty) _storage.savePatients(userId, _patientRecords),
      if (appointments.isNotEmpty)
        _storage.saveAppointments(userId, _appointmentRecords),
    ]);
    if (syncEnabled) _queuePush(patients, appointments);
  }

  void _queuePush(List<Patient> patients, List<Appointment> appointments) {
    final cloud = _cloud!;
    final request = _loadRequest;
    _pendingPush = _pendingPush.then((_) async {
      try {
        await cloud.upsertPatients(patients);
        await cloud.upsertAppointments(appointments);
        if (request == _loadRequest) _syncError = null;
      } catch (_) {
        if (request != _loadRequest) return;
        _syncError =
            'Alterações salvas só neste dispositivo. Toque em sincronizar '
            'para tentar de novo.';
      }
      notifyListeners();
    });
  }

  void _onSettingsChanged() {
    final enabled = syncEnabled;
    if (enabled == _wasSyncEnabled) return;
    _wasSyncEnabled = enabled;
    if (enabled) {
      sync();
    } else {
      _syncError = null;
      notifyListeners();
    }
  }

  // Last write wins per record. Deletions are kept as tombstones (records with
  // `deletedAt`) so a device that still has the record cannot bring it back.
  static ({List<T> merged, List<T> newerLocally}) _merge<T>(
    List<T> local,
    List<T> remote, {
    required String Function(T item) keyOf,
    required DateTime Function(T item) updatedAtOf,
  }) {
    final merged = {for (final item in remote) keyOf(item): item};
    final newerLocally = <T>[];
    for (final item in local) {
      final remoteItem = merged[keyOf(item)];
      if (remoteItem == null ||
          updatedAtOf(item).isAfter(updatedAtOf(remoteItem))) {
        merged[keyOf(item)] = item;
        newerLocally.add(item);
      }
    }
    return (merged: merged.values.toList(), newerLocally: newerLocally);
  }

  static int _byName(Patient a, Patient b) =>
      a.name.toLowerCase().compareTo(b.name.toLowerCase());

  static int _byStart(Appointment a, Appointment b) =>
      a.start.compareTo(b.start);

  @override
  void dispose() {
    _settings.removeListener(_onSettingsChanged);
    super.dispose();
  }
}
