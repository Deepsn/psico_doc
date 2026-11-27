import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/appointment.dart';
import '../models/patient.dart';

class PatientStorage {
  static String _patientsKey(String userId) => 'patients.$userId';

  static String _appointmentsKey(String userId) => 'appointments.$userId';

  Future<List<Patient>> loadPatients(String userId) async => [
    for (final item in await _loadList(_patientsKey(userId)))
      Patient.fromJson(item),
  ];

  Future<List<Appointment>> loadAppointments(String userId) async => [
    for (final item in await _loadList(_appointmentsKey(userId)))
      Appointment.fromJson(item),
  ];

  Future<void> savePatients(String userId, List<Patient> patients) => _saveList(
    _patientsKey(userId),
    [for (final patient in patients) patient.toJson()],
  );

  Future<void> saveAppointments(
    String userId,
    List<Appointment> appointments,
  ) => _saveList(_appointmentsKey(userId), [
    for (final appointment in appointments) appointment.toJson(),
  ]);

  Future<List<Map<String, dynamic>>> _loadList(String key) async {
    final preferences = await SharedPreferences.getInstance();
    final json = preferences.getString(key);
    if (json == null) return const [];
    return (jsonDecode(json) as List).cast<Map<String, dynamic>>();
  }

  Future<void> _saveList(String key, List<Map<String, dynamic>> items) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(key, jsonEncode(items));
  }
}
