import 'package:flutter/material.dart';

/// How an imported backup is applied.
enum ImportMode { merge, replace }

/// Passphrase prompt used when opening a backup file.
Future<String?> promptBackupPassphrase(BuildContext context) {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Senha do backup'),
      content: TextField(
        controller: controller,
        autofocus: true,
        obscureText: true,
        textInputAction: TextInputAction.done,
        decoration: const InputDecoration(hintText: 'Senha deste arquivo'),
        onSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(controller.text),
          child: const Text('Abrir'),
        ),
      ],
    ),
  ).whenComplete(controller.dispose);
}

/// Shows what the backup contains and asks how to apply it.
Future<ImportMode?> showImportPreviewDialog(
  BuildContext context, {
  required int clientCount,
  required int invoiceCount,
}) {
  String plural(int n, String word) => '$n $word${n == 1 ? '' : 's'}';
  return showDialog<ImportMode>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Restaurar backup'),
      content: Text(
        'Este backup tem ${plural(clientCount, 'cliente')} e '
        '${plural(invoiceCount, 'cobrança')}.\n\n'
        'Mesclar mantém seus dados atuais e soma o backup (em conflito, '
        'vale a versão mais nova). Substituir apaga tudo neste '
        'aparelho — inclusive os dados do negócio — e põe o backup no lugar.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(ImportMode.replace),
          child: const Text('Substituir'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(ImportMode.merge),
          child: const Text('Mesclar'),
        ),
      ],
    ),
  );
}
