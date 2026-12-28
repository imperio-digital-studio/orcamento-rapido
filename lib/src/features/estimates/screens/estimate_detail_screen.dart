import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orcamento_rapido/src/core/data/app_data.dart';
import 'package:orcamento_rapido/src/core/formats.dart';
import 'package:orcamento_rapido/src/core/providers.dart';
import 'package:orcamento_rapido/src/core/widgets/amount_text.dart';
import 'package:orcamento_rapido/src/core/widgets/async_view.dart';
import 'package:orcamento_rapido/src/features/estimates/models/estimate.dart';
import 'package:orcamento_rapido/src/features/estimates/services/estimate_math.dart';
import 'package:orcamento_rapido/src/features/estimates/services/estimate_pdf_service.dart';
import 'package:orcamento_rapido/src/features/estimates/widgets/estimate_widgets.dart';
import 'package:orcamento_rapido/src/features/invoices/widgets/invoice_detail_widgets.dart';
import 'package:printing/printing.dart';

/// Estimate detail: totals hero, actions (send/share PDF, accept, decline,
/// convert to invoice, duplicate), items, template picker.
final class EstimateDetailScreen extends ConsumerWidget {
  const EstimateDetailScreen({required this.estimateId, super.key});

  final String estimateId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(appDataProvider);

    return AsyncView<AppData>(
      value: asyncData,
      builder: (data) {
        final estimate = data.estimateById(estimateId);
        if (estimate == null) {
          return const Scaffold(
            body: AppEmptyState(
              icon: Icons.request_quote_outlined,
              title: 'Orçamento não encontrado',
              message: 'Este orçamento não existe mais.',
            ),
          );
        }
        return _DetailBody(data: data, estimate: estimate);
      },
    );
  }
}

final class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.data, required this.estimate});

  final AppData data;
  final Estimate estimate;

  Future<void> _sharePdf(BuildContext context) async {
    final client = data.clientById(estimate.clientId);
    if (client == null) return;
    final bytes = await EstimatePdfService.renderInBackground(
      profile: data.profile,
      client: client,
      estimate: estimate,
      now: DateTime.now(),
    );
    await Printing.sharePdf(bytes: bytes, filename: '${estimate.number}.pdf');
  }

  Future<void> _convert(BuildContext context, WidgetRef ref) async {
    final invoice = await ref
        .read(appDataProvider.notifier)
        .convertEstimateToInvoice(estimate.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Rascunho da cobrança ${invoice.number} criado'),
        action: SnackBarAction(
          label: 'Abrir',
          onPressed: () => context.go('/invoices/${invoice.id}'),
        ),
      ),
    );
  }

  Future<void> _duplicate(BuildContext context, WidgetRef ref) async {
    final copy = await ref
        .read(appDataProvider.notifier)
        .duplicateEstimate(estimate.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Duplicado como ${copy.number}')));
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir orçamento?'),
        content: Text('${estimate.number} será excluído para sempre.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await ref.read(appDataProvider.notifier).deleteEstimate(estimate.id);
    if (context.mounted) context.go('/invoices/estimates');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final client = data.clientById(estimate.clientId);
    final notifier = ref.read(appDataProvider.notifier);
    final totals = EstimateMath.totals(estimate);
    final isOpen =
        estimate.status == EstimateStatus.draft ||
        estimate.status == EstimateStatus.sent;

    return Scaffold(
      appBar: AppBar(
        title: Text(estimate.number),
        actions: [
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () =>
                context.go('/invoices/estimates/${estimate.id}/edit'),
          ),
          IconButton(
            tooltip: 'Excluir',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.gutter,
          AppSpacing.sm,
          AppSpacing.gutter,
          AppSpacing.xl,
        ),
        children: [
          HeroMetricCard(
            label: client == null
                ? 'Cliente desconhecido'
                : client.company.isEmpty
                ? client.name
                : '${client.name} — ${client.company}',
            trailing: EstimateStatusChip(estimate: estimate),
            value: AmountText(totals.total, style: AppTextStyles.display),
            delta: estimate.isConverted
                ? Flexible(
                    child: Text(
                      'Virou a cobrança '
                      '${estimate.convertedInvoiceNumber ?? ''}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: SuiteColors.of(context).textSecondary,
                      ),
                    ),
                  )
                : null,
            footer: [
              StatTile(
                label: 'Emitido',
                value: Formats.date(estimate.issueDate),
              ),
              StatTile(
                label: 'Válido até',
                value: Formats.date(estimate.validUntil),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              QuickAction(
                icon: Icons.ios_share,
                label: 'Compartilhar PDF',
                onTap: () => _sharePdf(context),
              ),
              const SizedBox(width: AppSpacing.smd),
              QuickAction(
                icon: Icons.copy_outlined,
                label: 'Duplicar',
                onTap: () => _duplicate(context, ref),
              ),
              if (isOpen && !estimate.isConverted) ...[
                const SizedBox(width: AppSpacing.smd),
                QuickAction(
                  icon: Icons.receipt_long_outlined,
                  label: 'Virar cobrança',
                  onTap: () => _convert(context, ref),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (estimate.status == EstimateStatus.draft)
            VaultButton(
              label: 'Marcar como enviado',
              onPressed: () =>
                  notifier.setEstimateStatus(estimate.id, EstimateStatus.sent),
            ),
          if (estimate.status == EstimateStatus.sent) ...[
            Row(
              children: [
                Expanded(
                  child: VaultButton(
                    key: const Key('accept-estimate'),
                    label: 'Aceitar',
                    onPressed: () => notifier.setEstimateStatus(
                      estimate.id,
                      EstimateStatus.accepted,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.smd),
                Expanded(
                  child: VaultButton(
                    key: const Key('decline-estimate'),
                    label: 'Recusar',
                    variant: VaultButtonVariant.secondary,
                    onPressed: () => notifier.setEstimateStatus(
                      estimate.id,
                      EstimateStatus.declined,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Itens'),
          InvoiceItemsCard(invoice: EstimateMath.shadowInvoice(estimate)),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Modelo do PDF'),
          TemplatePicker(
            selected: estimate.template,
            onChanged: (template) =>
                notifier.setEstimateTemplate(estimate.id, template),
          ),
          if (estimate.notes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(title: 'Observações'),
            VaultCard(child: Text(estimate.notes)),
          ],
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}
