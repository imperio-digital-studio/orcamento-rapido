import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:orcamento_rapido/src/core/formats.dart';
import 'package:orcamento_rapido/src/features/invoices/models/invoice.dart';
import 'package:orcamento_rapido/src/features/invoices/models/payment.dart';

/// Payment history rows on the invoice detail screen. Long-press a row to
/// remove a mistakenly recorded payment.
final class PaymentHistoryCard extends StatelessWidget {
  const PaymentHistoryCard({
    required this.invoice,
    required this.onRemove,
    super.key,
  });

  final Invoice invoice;
  final ValueChanged<Payment> onRemove;

  Future<void> _confirmRemove(BuildContext context, Payment payment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover pagamento?'),
        content: Text(
          'Remover o pagamento de ${payment.amount(invoice.currency).format()} '
          'de ${Formats.date(payment.date)}? O saldo a receber vai '
          'voltar a subir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (confirmed == true) onRemove(payment);
  }

  @override
  Widget build(BuildContext context) {
    final c = SuiteColors.of(context);

    return RowGroup(
      children: [
        for (final payment in invoice.payments)
          AppListRow(
            onLongPress: () => _confirmRemove(context, payment),
            leading: IconBadge(
              icon: Icons.payments_outlined,
              color: c.positive,
              size: 36,
            ),
            title: payment.method.label,
            subtitle: payment.note.isEmpty
                ? Formats.date(payment.date)
                : '${Formats.date(payment.date)} · ${payment.note}',
            trailing: Text(
              payment.amount(invoice.currency).format(),
              style: AppTextStyles.number.copyWith(color: c.positive),
            ),
          ),
      ],
    );
  }
}
