import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orcamento_rapido/src/core/data/app_data.dart';
import 'package:orcamento_rapido/src/core/money/money.dart';
import 'package:orcamento_rapido/src/core/providers.dart';
import 'package:orcamento_rapido/src/core/widgets/amount_text.dart';
import 'package:orcamento_rapido/src/core/widgets/async_view.dart';
import 'package:orcamento_rapido/src/features/clients/models/client.dart';
import 'package:orcamento_rapido/src/features/clients/services/client_statement_pdf_service.dart';
import 'package:orcamento_rapido/src/features/invoices/models/invoice.dart';
import 'package:orcamento_rapido/src/features/invoices/services/invoice_calculator.dart';
import 'package:orcamento_rapido/src/features/invoices/services/payment_math.dart';
import 'package:orcamento_rapido/src/features/invoices/widgets/invoice_tile.dart';
import 'package:printing/printing.dart';

final class ClientDetailScreen extends ConsumerWidget {
  const ClientDetailScreen({required this.clientId, super.key});

  final String clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(appDataProvider);

    return AsyncView<AppData>(
      value: asyncData,
      builder: (data) {
        final client = data.clientById(clientId);
        if (client == null) {
          return const Scaffold(
            body: AppEmptyState(
              icon: Icons.person_off_outlined,
              title: 'Cliente não encontrado',
              message: 'Este cliente não existe mais.',
            ),
          );
        }
        return _DetailBody(data: data, client: client);
      },
    );
  }
}

final class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.data, required this.client});

  final AppData data;
  final Client client;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final invoiceCount = data.invoicesForClient(client.id).length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir cliente?'),
        content: Text(
          invoiceCount == 0
              ? 'Isso vai remover ${client.name}.'
              : 'Isso vai remover ${client.name} e as $invoiceCount '
                    'cobrança(s) dele. Não dá para desfazer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(appDataProvider.notifier).deleteClient(client.id);
    if (context.mounted) context.go('/clients');
  }

  Future<void> _shareStatement(BuildContext context) async {
    final bytes = await ClientStatementPdfService.renderInBackground(
      profile: data.profile,
      client: client,
      invoices: data.invoicesForClient(client.id),
    );
    final safeName = client.name.replaceAll(RegExp(r'[^\w\- ]'), '').trim();
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'statement-${safeName.isEmpty ? 'client' : safeName}.pdf',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = SuiteColors.of(context);
    final invoices = data.invoicesForClient(client.id)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    // Per-currency totals so mixed-currency clients stay exact.
    final billed = <String, Money>{};
    final outstanding = <String, Money>{};
    for (final invoice in invoices) {
      final totals = InvoiceCalculator.calculate(invoice);
      billed[invoice.currency] =
          (billed[invoice.currency] ?? Money.zero(invoice.currency)) +
          totals.total;
      if (invoice.status == InvoiceStatus.sent) {
        outstanding[invoice.currency] =
            (outstanding[invoice.currency] ?? Money.zero(invoice.currency)) +
            PaymentMath.balanceDue(invoice, totals: totals);
      }
    }

    Widget figure(Map<String, Money> totals) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final money
            in totals.isEmpty
                ? [Money.zero(data.profile.defaultCurrency)]
                : totals.values)
          AmountText(money, style: AppTextStyles.numberMedium),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(client.name),
        actions: [
          if (invoices.isNotEmpty)
            IconButton(
              tooltip: 'Compartilhar extrato',
              icon: const Icon(Icons.summarize_outlined),
              onPressed: () => _shareStatement(context),
            ),
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.go('/clients/${client.id}/edit'),
          ),
          IconButton(
            tooltip: 'Excluir',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/invoices/new?clientId=${client.id}'),
        icon: const Icon(Icons.add),
        label: const Text('Cobrança'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.gutter,
          AppSpacing.sm,
          AppSpacing.gutter,
          96,
        ),
        children: [
          VaultCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (client.company.isNotEmpty)
                  _infoRow(c, Icons.business_outlined, client.company),
                if (client.email.isNotEmpty)
                  _infoRow(c, Icons.email_outlined, client.email),
                if (client.address.isNotEmpty)
                  _infoRow(c, Icons.place_outlined, client.address),
                if (client.notes.isNotEmpty)
                  _infoRow(c, Icons.notes_outlined, client.notes),
                if (client.company.isEmpty &&
                    client.email.isEmpty &&
                    client.address.isEmpty &&
                    client.notes.isEmpty)
                  Text(
                    'Sem detalhes ainda.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.smd),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: MetricCard(label: 'Total cobrado', value: figure(billed)),
              ),
              const SizedBox(width: AppSpacing.smd),
              Expanded(
                child: MetricCard(
                  label: 'A receber',
                  value: figure(outstanding),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Cobranças'),
          if (invoices.isEmpty)
            const AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'Nenhuma cobrança ainda',
              message: 'Nenhuma cobrança para este cliente ainda.',
              compact: true,
            )
          else
            RowGroup(
              separatorIndent: InvoiceTile.separatorIndent,
              children: [
                for (final invoice in invoices)
                  InvoiceTile(
                    invoice: invoice,
                    clientName: client.name,
                    onTap: () => context.go('/invoices/${invoice.id}'),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _infoRow(SuiteColors c, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Centres the 18 px icon on the first 15 px body line, so it
          // stays aligned when notes wrap.
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Icon(icon, size: 18, color: c.textSecondary),
          ),
          const SizedBox(width: AppSpacing.smd),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.bodyMedium.copyWith(color: c.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
