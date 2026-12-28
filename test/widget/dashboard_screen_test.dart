import 'package:core_crypto/core_crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orcamento_rapido/src/core/data/app_data.dart';
import 'package:orcamento_rapido/src/core/providers.dart';
import 'package:orcamento_rapido/src/core/storage/data_key_store.dart';
import 'package:orcamento_rapido/src/core/storage/ledger_store.dart';
import 'package:orcamento_rapido/src/features/dashboard/screens/dashboard_screen.dart';
import 'package:orcamento_rapido/src/features/invoices/models/invoice.dart';
import 'package:orcamento_rapido/src/features/settings/models/business_profile.dart';

import '../helpers/fakes.dart';

void main() {
  testWidgets('dashboard renders stats and recent invoices from a fake repo', (
    tester,
  ) async {
    final secureStorage = FakeSecureStorage();
    final file = FakeVaultFile();

    // Seed the encrypted store exactly the way the app writes it.
    final store = LedgerStore(
      cipher: const CipherService(),
      keyStore: DataKeyStore(secureStorage),
      file: file,
    );
    final now = DateTime.now();
    await store.save(
      AppData(
        profile: const BusinessProfile(name: 'Ada', defaultCurrency: 'USD'),
        clients: [makeClient()],
        invoices: [
          makeInvoice(
            id: 'sent-1',
            number: 'INV-2026-0001',
            status: InvoiceStatus.sent,
            dueDate: now.add(const Duration(days: 10)),
            items: const [
              LineItem(
                id: 'i1',
                description: 'Design',
                quantityMilli: 1000,
                unitPriceMinor: 25000, // $250.00 outstanding
              ),
            ],
          ),
          makeInvoice(
            id: 'paid-1',
            number: 'INV-2026-0002',
            status: InvoiceStatus.paid,
            paidAt: now,
            items: const [
              LineItem(
                id: 'i2',
                description: 'Build',
                quantityMilli: 1000,
                unitPriceMinor: 10000, // $100.00 paid this month
              ),
            ],
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secureStorageProvider.overrideWithValue(secureStorage),
          vaultFileProvider.overrideWithValue(file),
        ],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );

    // First frame is the loading spinner while the vault decrypts.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();

    expect(find.text('A receber'), findsOneWidget);
    expect(find.textContaining('250.00', findRichText: true), findsWidgets);
    expect(find.text('Recebido no mês'), findsOneWidget);
    expect(find.text(r'$100.00'), findsWidgets);
    expect(find.text('Vencidas (0)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Receita x despesas — últimos 6 meses'),
      200,
    );
    expect(find.text('Receita x despesas — últimos 6 meses'), findsOneWidget);

    // Recent invoices list shows both invoices with the client name.
    await tester.scrollUntilVisible(find.text('INV-2026-0001'), 200);
    expect(find.text('INV-2026-0001'), findsOneWidget);
    expect(find.textContaining('Ada Lovelace'), findsWidgets);
  });

  testWidgets(
    'fresh install: empty dashboard guides towards the business profile',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureStorageProvider.overrideWithValue(FakeSecureStorage()),
            vaultFileProvider.overrideWithValue(FakeVaultFile()),
          ],
          child: const MaterialApp(home: DashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Bem-vindo ao Orçamento Rápido'), findsOneWidget);
      expect(find.text('Configurar meu negócio'), findsOneWidget);
      expect(find.text('Nova cobrança'), findsOneWidget);
    },
  );

  testWidgets(
    'with a profile set the empty state offers a first invoice instead',
    (tester) async {
      final secureStorage = FakeSecureStorage();
      final file = FakeVaultFile();
      final store = LedgerStore(
        cipher: const CipherService(),
        keyStore: DataKeyStore(secureStorage),
        file: file,
      );
      await store.save(
        const AppData(profile: BusinessProfile(businessName: 'Ada Studio')),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureStorageProvider.overrideWithValue(secureStorage),
            vaultFileProvider.overrideWithValue(file),
          ],
          child: const MaterialApp(home: DashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Nenhuma cobrança ainda'), findsOneWidget);
      expect(find.text('Nova cobrança'), findsOneWidget);
      expect(find.text('Configurar meu negócio'), findsNothing);
    },
  );
}
