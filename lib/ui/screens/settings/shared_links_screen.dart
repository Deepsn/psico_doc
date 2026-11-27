import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../controllers/report_shares_controller.dart';
import '../../widgets/responsive_list_view.dart';
import '../../widgets/share_link_tile.dart';

Future<void> openSharedLinks(BuildContext context) {
  context.read<ReportSharesController>().load();
  return Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const SharedLinksScreen()));
}

class SharedLinksScreen extends StatelessWidget {
  const SharedLinksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final shares = context.watch<ReportSharesController>();
    final colors = Theme.of(context).colorScheme;

    final Widget body;
    if (!shares.isLoaded && shares.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (!shares.isLoaded) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Text(shares.loadError ?? 'Nenhum link carregado.'),
            OutlinedButton.icon(
              onPressed: shares.load,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    } else if (shares.shares.isEmpty) {
      body = const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'Nenhum link compartilhado. Abra um laudo e toque em '
            '"Compartilhar" para gerar um link para o paciente.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    } else {
      body = ResponsiveListView(
        maxContentWidth: 800,
        spacing: 0,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Links que dão acesso ao resultado de um laudo sem login. '
              'Revogue os que não forem mais necessários.',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
          ),
          for (final share in shares.shares)
            ShareLinkTile(share: share, showTitle: true),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Links compartilhados'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: shares.isLoading ? null : shares.load,
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: body,
    );
  }
}
