import 'package:flutter/material.dart';

import '../../../models/analyzed_report.dart';
import '../../widgets/anonymized_text.dart';
import '../../widgets/responsive_list_view.dart';
import '../../widgets/section_card.dart';
import 'copy_button.dart';

class AnonymizedTextTab extends StatelessWidget {
  const AnonymizedTextTab({super.key, required this.report});

  final AnalyzedReport report;

  @override
  Widget build(BuildContext context) {
    return ResponsiveListView(
      children: [
        SectionCard(
          title: 'Texto anonimizado',
          icon: Icons.description_outlined,
          trailing: CopyButton(text: report.anonymizedText),
          child: AnonymizedText(report.anonymizedText),
        ),
      ],
    );
  }
}
