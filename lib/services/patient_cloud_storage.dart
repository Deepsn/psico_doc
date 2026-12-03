import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/appointment.dart';
import '../models/patient.dart';

class PatientCloudStorage {
  PatientCloudStorage(this._client);

  static const _patientsTable = 'patients';
  static const _appointmentsTable = 'appointments';
  static const _patientColumns =
      'name, notes, birth_date, gender, created_at, updated_at, deleted_at';
  static const _appointmentColumns =
      'id, patient, start, duration_minutes, status, notes, updated_at, '
      'deleted_at';

  final SupabaseClient _client;

  String get _userId {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Nenhum usuário autenticado.');
    return user.id;
  }

  Future<List<Patient>> fetchPatients() async {
    final rows = await _client
        .from(_patientsTable)
        .select(_patientColumns)
        .eq('user_id', _userId);
    return [for (final row in rows) Patient.fromJson(row)];
  }

  Future<List<Appointment>> fetchAppointments() async {
    final rows = await _client
        .from(_appointmentsTable)
        .select(_appointmentColumns)
        .eq('user_id', _userId);
    return [for (final row in rows) Appointment.fromJson(row)];
  }

  Future<void> upsertPatients(List<Patient> patients) async {
    if (patients.isEmpty) return;
    final userId = _userId;
    await _client.from(_patientsTable).upsert([
      for (final patient in patients) {...patient.toJson(), 'user_id': userId},
    ], onConflict: 'user_id,name');
  }

  Future<void> upsertAppointments(List<Appointment> appointments) async {
    if (appointments.isEmpty) return;
    final userId = _userId;
    await _client.from(_appointmentsTable).upsert([
      for (final appointment in appointments)
        {...appointment.toJson(), 'user_id': userId},
    ], onConflict: 'user_id,id');
  }
}
