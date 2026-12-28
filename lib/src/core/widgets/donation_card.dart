import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Área fixa de doação do Orçamento Rápido.
///
/// O app é grátis, sem propaganda e sem função travada. A doação é
/// voluntária e abre a campanha pública no navegador.
const String donationUrl =
    'https://www.doativa.com/ajude-a-manter-o-orcamento-rapido-gratis-para-autonomos';

Future<void> openDonationPage() async {
  await launchUrl(Uri.parse(donationUrl), mode: LaunchMode.externalApplication);
}

class DonationCard extends StatelessWidget {
  const DonationCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.favorite, color: scheme.onPrimaryContainer),
                const SizedBox(width: 8),
                Text(
                  'Apoiar o app ❤️',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Você usa grátis, sem propaganda e sem mensalidade. '
              'Se o app te ajuda a fechar serviço, apoie com R\$5, R\$10 ou R\$15 '
              'e mantenha ele grátis para outros autônomos. '
              'Nenhuma função fica travada: doar é só se quiser. Obrigado!',
              style: TextStyle(color: scheme.onPrimaryContainer),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: openDonationPage,
              icon: const Icon(Icons.volunteer_activism),
              label: const Text('Apoiar agora'),
            ),
          ],
        ),
      ),
    );
  }
}
