import 'package:orcamento_rapido/src/core/formats.dart';
import 'package:orcamento_rapido/src/features/clients/models/client.dart';
import 'package:orcamento_rapido/src/features/invoices/models/invoice.dart';
import 'package:orcamento_rapido/src/features/invoices/services/payment_math.dart';
import 'package:orcamento_rapido/src/features/settings/models/business_profile.dart';

/// Builds the friendly payment-reminder message shared from the invoice
/// detail screen. Pure string work — unit tested.
abstract final class ReminderService {
  static String buildReminderText({
    required BusinessProfile profile,
    required Client client,
    required Invoice invoice,
    required DateTime now,
  }) {
    final balance = PaymentMath.balanceDue(invoice);
    final due = Formats.date(invoice.dueDate);
    final overdue = invoice.isOverdue(now);

    final buffer = StringBuffer()
      ..write('Olá ${client.name},\n\n')
      ..write(
        overdue
            ? 'Passando para lembrar que a cobrança ${invoice.number} '
                  'de ${balance.format()} venceu em $due.'
            : 'Passando para lembrar que a cobrança ${invoice.number} '
                  'de ${balance.format()} vence em $due.',
      )
      ..write('\n\nObrigado!');
    if (profile.displayName.isNotEmpty) {
      buffer.write('\n${profile.displayName}');
    }
    return buffer.toString();
  }
}
