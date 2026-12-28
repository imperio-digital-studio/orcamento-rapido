import 'dart:io';

import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:orcamento_rapido/src/core/data/app_data.dart';
import 'package:orcamento_rapido/src/core/providers.dart';
import 'package:orcamento_rapido/src/features/backup/services/backup_service.dart';
import 'package:orcamento_rapido/src/features/backup/widgets/import_dialogs.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Encrypted backup: export the whole ledger as a passphrase-protected
/// `.orbackup` file, or restore one (merge or replace).
final class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

final class _BackupScreenState extends ConsumerState<BackupScreen> {
  final _passphrase = TextEditingController();
  final _confirm = TextEditingController();
  String? _exportError;
  bool _exporting = false;
  bool _importing = false;

  @override
  void dispose() {
    _passphrase.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    final passphrase = _passphrase.text;
    if (passphrase.length < BackupService.minPassphraseLength) {
      setState(
        () => _exportError =
            'Use pelo menos ${BackupService.minPassphraseLength} caracteres',
      );
      return;
    }
    if (passphrase != _confirm.text) {
      setState(() => _exportError = 'As senhas não conferem');
      return;
    }
    setState(() {
      _exporting = true;
      _exportError = null;
    });
    try {
      final data = await ref.read(appDataProvider.future);
      final service = ref.read(backupServiceProvider);
      final json = await service.export(data: data, passphrase: passphrase);
      final dir = await getTemporaryDirectory();
      final name = BackupService.suggestedFileName(
        ref.read(clockProvider).now(),
      );
      final file = File('${dir.path}${Platform.pathSeparator}$name');
      await file.writeAsString(json, flush: true);
      await Share.shareXFiles([XFile(file.path)], subject: 'Backup do Orçamento Rápido');
      await file.delete();
      if (mounted) {
        _passphrase.clear();
        _confirm.clear();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _exportError = 'Não foi possível criar o backup');
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _import() async {
    setState(() => _importing = true);
    try {
      final picked = await FilePicker.platform.pickFiles();
      final path = picked?.files.single.path;
      if (path == null) return;
      final raw = await File(path).readAsString();
      if (!mounted) return;

      final passphrase = await promptBackupPassphrase(context);
      if (passphrase == null || passphrase.isEmpty || !mounted) return;

      final service = ref.read(backupServiceProvider);
      final AppData imported;
      try {
        imported = await service.decode(raw: raw, passphrase: passphrase);
      } on BackupException catch (e) {
        if (mounted) _showSnack(_describe(e.error));
        return;
      }
      if (!mounted) return;

      final choice = await showImportPreviewDialog(
        context,
        clientCount: imported.clients.length,
        invoiceCount: imported.invoices.length,
      );
      if (choice == null || !mounted) return;

      await ref
          .read(appDataProvider.notifier)
          .importBackup(imported, merge: choice == ImportMode.merge);
      _showSnack(
        choice == ImportMode.merge
            ? 'Backup mesclado aos seus dados'
            : 'Dados substituídos pelo backup',
      );
    } catch (_) {
      _showSnack('Não foi possível ler esse arquivo');
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  static String _describe(BackupError error) => switch (error) {
    BackupError.wrongPassphrase => 'Senha errada para este backup',
    BackupError.unsupportedVersion =>
      'Este backup precisa de uma versão mais nova do Orçamento Rápido',
    BackupError.invalidFormat => 'Não é um arquivo de backup do Orçamento Rápido',
  };

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Backup')),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.gutter,
          vertical: AppSpacing.md,
        ),
        children: [
          Text('Exportar', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Cria um backup criptografado dos seus clientes, cobranças, '
            'orçamentos, despesas e configurações. Só abre com '
            'a senha que você criar aqui — guarde em lugar seguro.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          VaultTextField(
            label: 'Senha do backup',
            controller: _passphrase,
            obscureText: true,
          ),
          const SizedBox(height: AppSpacing.md),
          VaultTextField(
            label: 'Confirmar a senha',
            controller: _confirm,
            obscureText: true,
            errorText: _exportError,
          ),
          const SizedBox(height: AppSpacing.md),
          VaultButton(
            label: 'Exportar backup criptografado',
            isLoading: _exporting,
            onPressed: _export,
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Restaurar', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Abra um arquivo .${BackupService.fileExtension} e mescle com '
            'os dados atuais ou substitua tudo por ele.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          VaultButton(
            label: 'Importar arquivo de backup',
            variant: VaultButtonVariant.secondary,
            isLoading: _importing,
            onPressed: _import,
          ),
        ],
      ),
    );
  }
}
