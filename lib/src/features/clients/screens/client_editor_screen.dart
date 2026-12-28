import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orcamento_rapido/src/core/providers.dart';
import 'package:orcamento_rapido/src/features/clients/models/client.dart';

/// Create ([clientId] null) or edit an existing client.
final class ClientEditorScreen extends ConsumerStatefulWidget {
  const ClientEditorScreen({this.clientId, super.key});

  final String? clientId;

  @override
  ConsumerState<ClientEditorScreen> createState() => _ClientEditorScreenState();
}

final class _ClientEditorScreenState extends ConsumerState<ClientEditorScreen> {
  final _name = TextEditingController();
  final _company = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _notes = TextEditingController();

  String? _nameError;
  bool _initialized = false;

  @override
  void dispose() {
    _name.dispose();
    _company.dispose();
    _email.dispose();
    _address.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _initFrom(Client? existing) {
    if (_initialized || existing == null) {
      _initialized = true;
      return;
    }
    _initialized = true;
    _name.text = existing.name;
    _company.text = existing.company;
    _email.text = existing.email;
    _address.text = existing.address;
    _notes.text = existing.notes;
  }

  Future<void> _save(Client? existing) async {
    final name = _name.text.trim();
    setState(() => _nameError = name.isEmpty ? 'Informe o nome' : null);
    if (_nameError != null) return;

    final notifier = ref.read(appDataProvider.notifier);
    if (existing == null) {
      await notifier.createClient(
        (id) => Client(
          id: id,
          name: name,
          company: _company.text.trim(),
          email: _email.text.trim(),
          address: _address.text.trim(),
          notes: _notes.text.trim(),
          createdAt: DateTime.now(),
        ),
      );
    } else {
      await notifier.updateClient(
        existing.copyWith(
          name: name,
          company: _company.text.trim(),
          email: _email.text.trim(),
          address: _address.text.trim(),
          notes: _notes.text.trim(),
        ),
      );
    }
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/clients');
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider).valueOrNull;
    final existing = widget.clientId == null
        ? null
        : data?.clientById(widget.clientId!);
    _initFrom(existing);

    return Scaffold(
      appBar: AppBar(
        title: Text(existing == null ? 'Novo cliente' : 'Editar cliente'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.gutter,
          vertical: AppSpacing.md,
        ),
        children: [
          VaultTextField(
            label: 'Nome',
            controller: _name,
            hint: 'Maria Silva',
            errorText: _nameError,
            autofocus: existing == null,
          ),
          const SizedBox(height: AppSpacing.md),
          VaultTextField(
            label: 'Empresa',
            controller: _company,
            hint: 'Empresa Exemplo Ltda',
          ),
          const SizedBox(height: AppSpacing.md),
          VaultTextField(
            label: 'E-mail',
            controller: _email,
            hint: 'maria@empresa.com.br',
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: AppSpacing.md),
          VaultTextField(
            label: 'Endereço',
            controller: _address,
            hint: 'Rua Exemplo, 123, Centro',
          ),
          const SizedBox(height: AppSpacing.md),
          VaultTextField(
            label: 'Observações',
            controller: _notes,
            hint: 'Prefere cobrança no fim do mês',
          ),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            button: true,
            label: existing == null ? 'Adicionar cliente' : 'Salvar alterações',
            child: ExcludeSemantics(
              child: VaultButton(
                label: existing == null
                    ? 'Adicionar cliente'
                    : 'Salvar alterações',
                onPressed: () => _save(existing),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
