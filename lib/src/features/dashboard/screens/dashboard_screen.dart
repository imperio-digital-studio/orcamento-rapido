import 'dart:async';

import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orcamento_rapido/src/core/data/app_data.dart';
import 'package:orcamento_rapido/src/core/formats.dart';
import 'package:orcamento_rapido/src/core/providers.dart';
import 'package:orcamento_rapido/src/core/widgets/amount_text.dart';
import 'package:orcamento_rapido/src/core/widgets/donation_card.dart';
import 'package:orcamento_rapido/src/core/widgets/async_view.dart';
import 'package:orcamento_rapido/src/features/dashboard/dashboard_providers.dart';
import 'package:orcamento_rapido/src/features/dashboard/services/dashboard_stats.dart';
import 'package:orcamento_rapido/src/features/dashboard/widgets/revenue_chart.dart';
import 'package:orcamento_rapido/src/features/expenses/services/expense_stats.dart';
import 'package:orcamento_rapido/src/features/invoices/models/invoice.dart';
import 'package:orcamento_rapido/src/features/invoices/widgets/invoice_tile.dart';

final class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

final class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _checkedRecurringRun = false;
  bool _checkedAutoBackup = false;
  bool _checkedInvoiceNotify = false;

  /// Posts an invoice-reminder notification once per open when any sent
  /// invoices are overdue or due soon (deduped to once a day internally).
  void _maybeNotifyInvoices() {
    if (_checkedInvoiceNotify) return;
    _checkedInvoiceNotify = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final data = ref.read(appDataProvider).valueOrNull;
      if (data == null) return;
      unawaited(
        ref.read(invoiceNotifierProvider).checkOnOpen(data, DateTime.now()),
      );
    });
  }

  /// Runs a scheduled backup once per app open, when one is due (F-4 auto-backup).
  /// Silent and fire-and-forget; failures are recorded and shown in Settings.
  void _maybeRunAutoBackup() {
    if (_checkedAutoBackup) return;
    _checkedAutoBackup = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref
            .read(autoBackupServiceProvider)
            .runIfDue(ref.read(ledgerBackupProducerProvider)),
      );
    });
  }

  /// Surfaces the "N cobranças geradas das recorrências" banner
  /// exactly once after the load-time materializer run.
  void _maybeAnnounceRecurringRun() {
    if (_checkedRecurringRun) return;
    _checkedRecurringRun = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final result = ref
          .read(appDataProvider.notifier)
          .takeRecurringRunResult();
      if (result == null || !result.hasChanges) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.summary),
          action: SnackBarAction(
            label: 'Ver',
            onPressed: () {
              if (mounted) context.go('/invoices');
            },
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(appDataProvider);
    if (asyncData.hasValue) {
      _maybeAnnounceRecurringRun();
      _maybeRunAutoBackup();
      _maybeNotifyInvoices();
    }

    return Scaffold(
      body: AsyncView<AppData>(
        value: asyncData,
        builder: (data) => _DashboardBody(data: data),
      ),
    );
  }
}

final class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.data});

  final AppData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Memoized: recomputed only when the underlying invoices/expenses change,
    // not on every dashboard rebuild (theme, media query, snackbar, …).
    final stats = ref.watch(dashboardStatsProvider)!;
    final expenseStats = ref.watch(expenseStatsProvider)!;
    final profitThisMonth = stats.paidThisMonth - expenseStats.thisMonth;

    if (data.invoices.isEmpty) {
      final needsProfile = data.profile.displayName.isEmpty;
      return SafeArea(
        child: Column(
          children: [
            Expanded(child: _EmptyDashboard(needsProfile: needsProfile)),
            // Área fixa de doação também na primeira tela (padrão
            // Império Digital: botão + QR Code, sem travar função).
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.gutter,
                0,
                AppSpacing.gutter,
                AppSpacing.lg,
              ),
              child: const DonationCard(),
            ),
          ],
        ),
      );
    }

    final c = SuiteColors.of(context);
    final recent = [...data.invoices]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final openCount = data.invoices
        .where(
          (i) => i.status == InvoiceStatus.sent && i.currency == stats.currency,
        )
        .length;
    final now = DateTime.now();
    final name = data.profile.displayName;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.gutter,
        MediaQuery.paddingOf(context).top + AppSpacing.lg,
        AppSpacing.gutter,
        AppSpacing.xl,
      ),
      children: [
        Text(
          Formats.weekdayDate(now),
          style: AppTextStyles.label.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          name.isEmpty ? 'Início' : name,
          style: AppTextStyles.h2.copyWith(color: c.textPrimary),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.lg),
        const DonationCard(),
        const SizedBox(height: AppSpacing.lg),
        HeroMetricCard(
          label: 'A receber',
          trailing: stats.overdueCount > 0
              ? DeltaBadge(
                  delta: 0,
                  label: '${stats.overdueCount} vencidas',
                  polarity: DeltaPolarity.upIsBad,
                  subtle: true,
                )
              : null,
          value: AmountText(stats.outstanding, style: AppTextStyles.hero),
          delta: Flexible(
            child: Text(
              openCount == 1
                  ? 'Em 1 cobrança aberta'
                  : 'Em $openCount cobranças abertas',
              style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
            ),
          ),
          footer: [
            StatTile(
              label: 'Vencidas (${stats.overdueCount})',
              value: stats.overdueAmount.format(),
              valueColor: stats.overdueCount > 0 ? c.negative : null,
            ),
            StatTile(
              label: 'Recebido no mês',
              value: stats.paidThisMonth.format(),
              valueColor: c.positive,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.smd),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: MetricCard(
                label: 'Despesas',
                caption: 'Este mês',
                icon: Icons.payments_outlined,
                value: AmountText(
                  expenseStats.thisMonth,
                  style: AppTextStyles.numberMedium,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.smd),
            Expanded(
              child: MetricCard(
                label: 'Lucro',
                caption: 'Este mês',
                icon: Icons.trending_up,
                value: AmountText(
                  profitThisMonth,
                  style: AppTextStyles.numberMedium,
                  tone: MoneyTone.signed,
                ),
              ),
            ),
          ],
        ),
        if (stats.otherCurrencyCount > 0 ||
            expenseStats.otherCurrencyCount > 0) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _otherCurrencyNote(stats, expenseStats),
            style: AppTextStyles.caption.copyWith(color: c.textTertiary),
          ),
        ],
        const SizedBox(height: AppSpacing.smd),
        VaultCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Receita x despesas — últimos 6 meses',
                style: AppTextStyles.label.copyWith(color: c.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              RepaintBoundary(
                child: RevenueChart(
                  months: stats.monthlyRevenue,
                  expenses: expenseStats.monthlyTotals,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SectionHeader(
          title: 'Cobranças recentes',
          actionLabel: 'Ver tudo',
          onAction: () => context.go('/invoices'),
        ),
        RowGroup(
          separatorIndent: InvoiceTile.separatorIndent,
          children: [
            for (final invoice in recent.take(5))
              InvoiceTile(
                invoice: invoice,
                clientName:
                    data.clientById(invoice.clientId)?.name ?? 'Desconhecido',
                onTap: () => context.go('/invoices/${invoice.id}'),
              ),
          ],
        ),
      ],
    );
  }
}

String _otherCurrencyNote(DashboardStats stats, ExpenseStats expenseStats) {
  final parts = <String>[
    if (stats.otherCurrencyCount > 0) '${stats.otherCurrencyCount} cobrança(s)',
    if (expenseStats.otherCurrencyCount > 0)
      '${expenseStats.otherCurrencyCount} despesa(s)',
  ];
  return '${parts.join(' e ')} em outras moedas não entraram na conta '
      '(valores em ${stats.currency}).';
}

/// The dashboard before the first invoice: where to start.
class _EmptyDashboard extends StatelessWidget {
  const _EmptyDashboard({required this.needsProfile});

  final bool needsProfile;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      icon: Icons.receipt_long_outlined,
      title: needsProfile ? 'Bem-vindo ao Orçamento Rápido' : 'Nenhuma cobrança ainda',
      message: needsProfile
          ? 'Comece pelos dados do seu negócio. Eles aparecem em toda '
                'cobrança que você enviar.'
          : 'Crie sua primeira cobrança para ver seu negócio '
                'de relance.',
      action: VaultButton(
        key: needsProfile ? const Key('setup-profile-cta') : null,
        label: needsProfile ? 'Configurar meu negócio' : 'Nova cobrança',
        isFullWidth: false,
        onPressed: () =>
            context.go(needsProfile ? '/settings' : '/invoices/new'),
      ),
      secondaryAction: needsProfile
          ? VaultButton(
              label: 'Nova cobrança',
              isFullWidth: false,
              variant: VaultButtonVariant.secondary,
              onPressed: () => context.go('/invoices/new'),
            )
          : null,
    );
  }
}
