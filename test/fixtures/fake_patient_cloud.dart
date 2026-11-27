import 'package:psico_doc/models/appointment.dart';
import 'package:psico_doc/models/patient.dart';
import 'package:psico_doc/services/patient_cloud_storage.dart';

class FakePatientCloud implements PatientCloudStorage {
  final patients = <String, Patient>{};
  final appointments = <String, Appointment>{};
  var failing = false;
  var requests = 0;

  void _request() {
    requests++;
    if (failing) throw Exception('offline');
  }

  @override
  Future<List<Patient>> fetchPatients() async {
    _request();
    return [...patients.values];
  }

  @override
  Future<List<Appointment>> fetchAppointments() async {
    _request();
    return [...appointments.values];
  }

  @override
  Future<void> upsertPatients(List<Patient> items) async {
    if (items.isEmpty) return;
    _request();
    for (final item in items) {
      final saved = patients[item.name];
      if (saved == null || !item.updatedAt.isBefore(saved.updatedAt)) {
        patients[item.name] = item;
      }
    }
  }

  @override
  Future<void> upsertAppointments(List<Appointment> items) async {
    if (items.isEmpty) return;
    _request();
    for (final item in items) {
      final saved = appointments[item.id];
      if (saved == null || !item.updatedAt.isBefore(saved.updatedAt)) {
        appointments[item.id] = item;
      }
    }
  }
}
