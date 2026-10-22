import 'package:flutter/material.dart';

/// Reminds the professional that automated results must be validated,
/// following the CFP guide on Artificial Intelligence in Psychology (2024).
class AiDisclaimerBanner extends StatelessWidget {
  const AiDisclaimerBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.verified_user_outlined,
            color: colors.onSecondaryContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Ferramenta de apoio: os resultados são gerados automaticamente, '
              'podem conter imprecisões e devem ser validados por um(a) '
              'psicólogo(a) antes de qualquer uso clínico (CFP, 2024).',
              style: TextStyle(color: colors.onSecondaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}
