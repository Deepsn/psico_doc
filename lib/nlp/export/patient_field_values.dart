import '../../models/patient.dart';
import '../../models/report_template.dart';
import '../../ui/formatters.dart';
import 'report_field_mapper.dart';

TemplateFieldValues patientFieldValues(
  ReportTemplate template, {
  required String patientName,
  required Patient? record,
  required DateTime today,
}) => {
  for (final field in template.fields)
    if (field.patientAttribute case final attribute?)
      field.id: fitValueToField(
        field,
        _attributeValue(attribute, patientName, record, today),
      ),
};

String _attributeValue(
  PatientAttribute attribute,
  String patientName,
  Patient? record,
  DateTime today,
) => switch (attribute) {
  PatientAttribute.name => patientName,
  PatientAttribute.birthDate => switch (record?.birthDate) {
    final date? => formatDate(date),
    null => '',
  },
  PatientAttribute.age => switch (record?.ageOn(today)) {
    final age? => formatAge(age),
    null => '',
  },
  PatientAttribute.gender => record?.gender?.label ?? '',
  PatientAttribute.notes => record?.notes ?? '',
};
