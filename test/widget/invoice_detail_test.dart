import 'package:core_crypto/core_crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:orcamento_rapido/src/core/data/app_data.dart';
import 'package:orcamento_rapido/src/core/providers.dart';
import 'package:orcamento_rapido/src/core/storage/data_key_store.dart';
import 'package:orcamento_rapido/src/core/storage/ledger_store.dart';
import 'package:orcamento_rapido/src/features/invoices/models/invoice.dart';
import 'package:orcamento_rapido/src/features/invoices/models/payment.dart';
import 'package:orcamento_rapido/src/features/invoices/screens/invoice_preview_screen.dart';
import 'package:orcamento_rapido/src/features/settings/models/business_profile.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeSecureStorage secureStorage;
  late FakeVaultFile file;

  setUp(() {
    secureStorage = FakeSecureStorage();
    file = FakeVaultFile();
  });

  Future<void> seed(AppData data) async {
    final store = LedgerStore(
      cipher: const CipherService(),
      keyStore: DataKeyStore(secureStorage),
      file: file,
    );
    await store.save(data);
  }

  Future<void> pumpDetail(WidgetTester tester, String invoiceId) async {
    tester.view.physicalSize = const Size(800, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/invoices/$invoiceId',
      routes: [
        GoRoute(
          path: '/invoices/:id',
          builder: (_, state) =>
              InvoicePreviewScreen(invoiceId: state.pathParameters['id']!),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          secureStorageProvider.overrideWithValue(secureStorage),
          vaultFileProvider.overrideWithValue(file),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('partially paid invoice shows badge, balance, payment history, '
      'and timeline', (tester) async {
    await seed(
      AppData(
        profile: const BusinessProfile(name: 'Ada'),
        clients: [makeClient()],
        invoices: [
          makeInvoice(
            status: InvoiceStatus.sent,
            sentAt: DateTime(2026, 6, 2),
            dueDate: DateTime.now().add(const Duration(days: 30)),
            payments: [
              makePayment(
                amountMinor: 2500,
                method: PaymentMethod.cash,
                note: 'deposit',
              ),
            ],
          ),
        ],
      ),
    );
    await pumpDetail(tester, 'inv-1');

    // Status chip shows the partial state.
    expect(find.text('Parcial'), findsOneWidget);
    // Partially-paid banner with exact amounts.
    expect(
      find.textContaining(
        r'Parcialmente paga — $25.00 de $100.00 recebidos, faltam $75.00',
      ),
      findsOneWidget,
    );
    // Items card shows total / paid / balance rows.
    expect(find.text('Saldo a receber'), findsOneWidget);
    expect(find.text(r'-$25.00'), findsOneWidget);
    // Payment history row.
    expect(find.text('Pagamentos'), findsOneWidget);
    expect(find.text('Dinheiro'), findsOneWidget);
    // Timeline events.
    expect(find.text('Cobrança criada'), findsOneWidget);
    expect(find.text('Enviada ao cliente'), findsOneWidget);
    expect(find.text('Pagamento recebido'), findsOneWidget);
  });

  testWidgets('recording the remaining balance marks the invoice paid', (
    tester,
  ) async {
    await seed(
      AppData(
        profile: const BusinessProfile(name: 'Ada'),
        clients: [makeClient()],
        invoices: [
          makeInvoice(
            status: InvoiceStatus.sent,
            sentAt: DateTime(2026, 6, 2),
            dueDate: DateTime.now().add(const Duration(days: 30)),
            payments: [makePayment(amountMinor: 4000)],
          ),
        ],
      ),
    );
    await pumpDetail(tester, 'inv-1');

    // Open the record-payment sheet from the quick action.
    await tester.tap(find.text('Pagamento'));
    await tester.pumpAndSettle();

    // Amount is prefilled with the open balance ($60.00) — just submit.
    expect(find.byKey(const Key('payment-amount')), findsOneWidget);
    await tester.tap(find.byKey(const Key('payment-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Paga'), findsWidgets);
    expect(find.text('Paga por completo'), findsOneWidget);
    expect(find.textContaining('paga por completo'), findsOneWidget);
  });

  testWidgets('overpayment is rejected with a friendly error', (tester) async {
    await seed(
      AppData(
        profile: const BusinessProfile(name: 'Ada'),
        clients: [makeClient()],
        invoices: [
          makeInvoice(
            status: InvoiceStatus.sent,
            sentAt: DateTime(2026, 6, 2),
            dueDate: DateTime.now().add(const Duration(days: 30)),
          ),
        ],
      ),
    );
    await pumpDetail(tester, 'inv-1');

    await tester.tap(find.text('Pagamento'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('payment-amount')), '100.01');
    await tester.tap(find.byKey(const Key('payment-submit')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('mais do que os'),
      findsOneWidget,
      reason: 'overpayment must be blocked in the sheet',
    );
  });
}
