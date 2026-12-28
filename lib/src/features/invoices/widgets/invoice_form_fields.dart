import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:orcamento_rapido/src/core/money/money.dart';
import 'package:orcamento_rapido/src/features/clients/models/client.dart';
import 'package:orcamento_rapido/src/features/invoices/models/invoice.dart';
import 'package:orcamento_rapido/src/features/invoices/services/invoice_calculator.dart';

/// Form building blocks for the invoice editor, split out to keep the
/// screen readable.
final class ClientDropdown extends StatelessWidget {
  const ClientDropdown({
    required this.clients,
    required this.selectedId,
    required this.onChanged,
    super.key,
  });

  final List<Client> clients;
  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Cliente', style: AppTextStyles.label),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          key: const Key('client-dropdown'),
          initialValue: selectedId,
          hint: Text(
            clients.isEmpty
                ? 'Cadastre um cliente antes (aba Clientes)'
                : 'Selecione um cliente',
          ),
          items: [
            for (final client in clients)
              DropdownMenuItem(
                value: client.id,
                child: Text(
                  client.company.isEmpty
                      ? client.name
                      : '${client.name} — ${client.company}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: clients.isEmpty ? null : onChanged,
        ),
      ],
    );
  }
}

final class DateField extends StatelessWidget {
  const DateField({
    required this.label,
    required this.value,
    required this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label),
        const SizedBox(height: AppSpacing.sm),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
          child: InputDecorator(
            decoration: const InputDecoration(
              suffixIcon: Icon(Icons.calendar_today_outlined, size: 18),
            ),
            child: Text(value),
          ),
        ),
      ],
    );
  }
}

final class CurrencyDropdown extends StatelessWidget {
  const CurrencyDropdown({
    required this.value,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final String value;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final options = {...Currencies.supported, value}.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Moeda', style: AppTextStyles.label),
        const SizedBox(height: AppSpacing.sm),
        DropdownButtonFormField<String>(
          initialValue: value,
          items: [
            for (final code in options)
              DropdownMenuItem(
                value: code,
                child: Text('$code (${Currencies.symbol(code)})'),
              ),
          ],
          onChanged: enabled ? (code) => onChanged(code ?? value) : null,
        ),
        if (!enabled)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              'Remova os itens para trocar a moeda.',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
      ],
    );
  }
}

final class LineItemsSection extends StatelessWidget {
  const LineItemsSection({
    required this.items,
    required this.currency,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final List<LineItem> items;
  final String currency;
  final VoidCallback onAdd;
  final ValueChanged<LineItem> onEdit;
  final ValueChanged<LineItem> onDelete;

  @override
  Widget build(BuildContext context) {
    final c = SuiteColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Itens',
          trailing: TextButton.icon(
            key: const Key('add-line-item'),
            onPressed: onAdd,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Adicionar item'),
          ),
        ),
        if (items.isEmpty)
          VaultCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Text(
                  'Nenhum item ainda. Toque em "Adicionar item" para cobrar seu serviço.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ),
            ),
          )
        else
          RowGroup(
            separatorIndent: AppSpacing.md,
            children: [
              for (final item in items)
                AppListRow(
                  onTap: () => onEdit(item),
                  title: item.description,
                  subtitle:
                      '${formatQuantityMilli(item.quantityMilli)} × '
                      '${item.unitPrice(currency).format()}',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.total(currency).format(),
                        style: AppTextStyles.number.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remover item',
                        icon: const Icon(Icons.delete_outline, size: 20),
                        onPressed: () => onDelete(item),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

final class TaxDiscountSection extends StatelessWidget {
  const TaxDiscountSection({
    required this.taxRateController,
    required this.discountController,
    required this.discountType,
    required this.currency,
    required this.onDiscountTypeChanged,
    required this.onChanged,
    super.key,
  });

  final TextEditingController taxRateController;
  final TextEditingController discountController;
  final DiscountType discountType;
  final String currency;
  final ValueChanged<DiscountType> onDiscountTypeChanged;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: VaultTextField(
                label: 'Imposto (%)',
                controller: taxRateController,
                hint: '7.5',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => onChanged(),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: VaultTextField(
                label: discountType == DiscountType.fixed
                    ? 'Desconto ($currency)'
                    : 'Desconto (%)',
                controller: discountController,
                hint: discountType == DiscountType.fixed ? '50.00' : '10',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => onChanged(),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AppSegmentedControl<DiscountType>(
          segments: const [
            AppSegment(value: DiscountType.none, label: 'Sem desconto'),
            AppSegment(value: DiscountType.percent, label: 'Porcentagem'),
            AppSegment(value: DiscountType.fixed, label: 'Valor fixo'),
          ],
          selected: discountType,
          onChanged: onDiscountTypeChanged,
        ),
      ],
    );
  }
}

/// Live subtotal / discount / tax / total preview at the bottom of the form.
final class TotalsPreview extends StatelessWidget {
  const TotalsPreview({required this.invoice, super.key});

  final Invoice invoice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totals = InvoiceCalculator.calculate(invoice);

    Widget row(String label, String value, {bool bold = false}) {
      final style = bold
          ? theme.textTheme.titleLarge
          : theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: style),
            Text(value, style: style),
          ],
        ),
      );
    }

    return VaultCard(
      child: Column(
        children: [
          row('Subtotal', totals.subtotal.format()),
          if (!totals.discount.isZero)
            row('Desconto', '-${totals.discount.format()}'),
          if (invoice.taxRateBp != 0)
            row(
              'Imposto (${formatBasisPoints(invoice.taxRateBp)}%)',
              totals.tax.format(),
            ),
          const Divider(height: 16),
          row('Total', totals.total.format(), bold: true),
        ],
      ),
    );
  }
}
