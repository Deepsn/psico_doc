import 'analyzed_report.dart';

sealed class PatientFilter {
  const PatientFilter();

  const factory PatientFilter.all() = AllPatients;
  const factory PatientFilter.withoutPatient() = WithoutPatient;
  const factory PatientFilter.single(String patient) = SinglePatient;

  bool matches(AnalyzedReport report);
}

class AllPatients extends PatientFilter {
  const AllPatients();

  @override
  bool matches(AnalyzedReport report) => true;

  @override
  bool operator ==(Object other) => other is AllPatients;

  @override
  int get hashCode => (AllPatients).hashCode;
}

class WithoutPatient extends PatientFilter {
  const WithoutPatient();

  @override
  bool matches(AnalyzedReport report) => report.patient == null;

  @override
  bool operator ==(Object other) => other is WithoutPatient;

  @override
  int get hashCode => (WithoutPatient).hashCode;
}

class SinglePatient extends PatientFilter {
  const SinglePatient(this.patient);

  final String patient;

  @override
  bool matches(AnalyzedReport report) => report.patient == patient;

  @override
  bool operator ==(Object other) =>
      other is SinglePatient && other.patient == patient;

  @override
  int get hashCode => patient.hashCode;
}
