import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../controllers/report_shares_controller.dart';
import '../../models/report_share.dart';
import '../formatters.dart';

class ShareLinkTile extends StatelessWidget {
  const ShareLinkTile({
    super.key,
    required this.share,
    this.showTitle = false,
    this.onError,
    this.onRevoked,
  });

  final ReportShare share;
  final bool showTitle;
  final ValueChanged<String>? onError;
  final VoidCallback? onRevoked;

  Future<void> _revoke(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Revogar link?'),
        content: const Text(
          'Quem tiver o link não conseguirá mais ver o resultado. '
          'Esta ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Revogar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final error = await context.read<ReportSharesController>().revoke(share);
    if (error == null) {
      onRevoked?.call();
      return;
    }
    if (!context.mounted) return;
    if (onError case final onError?) {
      onError(error);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final shares = context.watch<ReportSharesController>();
    final theme = Theme.of(context);
    final link = shares.linkFor(share).toString();
    final expired = share.isExpired(DateTime.now());
    final validity = expired
        ? 'Expirou em ${formatDate(share.expiresAt)}'
        : 'Válido até ${formatDate(share.expiresAt)}';

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        expired ? Icons.link_off : Icons.link,
        color: expired ? theme.colorScheme.outline : theme.colorScheme.primary,
      ),
      title: Text(
        showTitle ? share.title : link,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        [
          if (showTitle) link,
          'Criado em ${formatDate(share.createdAt)} · $validity',
        ].join('\n'),
      ),
      isThreeLine: showTitle,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!expired) CopyLinkButton(link: link),
          if (shares.isRevoking(share))
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            IconButton(
              tooltip: expired ? 'Remover link' : 'Revogar link',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _revoke(context),
            ),
        ],
      ),
    );
  }
}

class CopyLinkButton extends StatefulWidget {
  const CopyLinkButton({super.key, required this.link});

  final String link;

  @override
  State<CopyLinkButton> createState() => _CopyLinkButtonState();
}

class _CopyLinkButtonState extends State<CopyLinkButton> {
  static const _feedbackDuration = Duration(seconds: 2);

  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.link));
    if (!mounted) return;
    _resetTimer?.cancel();
    setState(() => _resetTimer = Timer(_feedbackDuration, _reset));
  }

  void _reset() {
    if (mounted) setState(() => _resetTimer = null);
  }

  @override
  Widget build(BuildContext context) {
    final copied = _resetTimer != null;
    return IconButton(
      tooltip: copied ? 'Link copiado' : 'Copiar link',
      icon: Icon(copied ? Icons.check : Icons.copy_outlined),
      onPressed: _copy,
    );
  }
}
