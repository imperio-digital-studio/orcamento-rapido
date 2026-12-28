import 'package:core_backup/core_backup.dart';
import 'package:core_lock/core_lock.dart';
import 'package:core_theme/core_theme.dart';
import 'package:core_ui/core_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:orcamento_rapido/src/core/app_info.dart';
import 'package:orcamento_rapido/src/core/money/money.dart';
import 'package:orcamento_rapido/src/core/providers.dart';
import 'package:orcamento_rapido/src/core/widgets/donation_card.dart';
import 'package:orcamento_rapido/src/features/invoices/models/invoice_template.dart';
import 'package:orcamento_rapido/src/features/security/providers/lock_providers.dart';
import 'package:orcamento_rapido/src/features/settings/models/business_profile.dart';
import 'package:orcamento_rapido/src/features/settings/widgets/logo_section.dart';
import 'package:orcamento_rapido/src/features/settings/widgets/security_section.dart';

final class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

final class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _name = TextEditingController();
  final _businessName = TextEditingController();
  final _address = TextEditingController();
  final _email = TextEditingController();
  final _taxId = TextEditingController();
  final _taxRate = TextEditingController();
  final _prefix = TextEditingController();

  String _currency = 'USD';
  String? _taxRateError;
  bool _initialized = false;

  @override
  void dispose() {
    _name.dispose();
    _businessName.dispose();
    _address.dispose();
    _email.dispose();
    _taxId.dispose();
    _taxRate.dispose();
    _prefix.dispose();
    super.dispose();
  }

  void _initFrom(BusinessProfile profile) {
    if (_initialized) return;
    _initialized = true;
    _name.text = profile.name;
    _businessName.text = profile.businessName;
    _address.text = profile.address;
    _email.text = profile.email;
    _taxId.text = profile.taxId;
    _taxRate.text = formatBasisPoints(profile.defaultTaxRateBp);
    _prefix.text = profile.invoicePrefix;
    _currency = profile.defaultCurrency;
  }

  BusinessProfile get _storedProfile =>
      ref.read(appDataProvider).requireValue.profile;

  /// Instant-apply settings (logo, template, footer toggle) save straight
  /// away; the text fields below still use the explicit Save button.
  Future<void> _apply(BusinessProfile profile) =>
      ref.read(appDataProvider.notifier).saveProfile(profile);

  Future<void> _save() async {
    final taxBp = tryParseBasisPoints(_taxRate.text);
    setState(() {
      _taxRateError = (taxBp == null || taxBp < 0)
          ? 'Informe uma taxa como 7,5'
          : null;
    });
    if (_taxRateError != null) return;

    final prefix = _prefix.text.trim();
    await _apply(
      _storedProfile.copyWith(
        name: _name.text.trim(),
        businessName: _businessName.text.trim(),
        address: _address.text.trim(),
        email: _email.text.trim(),
        taxId: _taxId.text.trim(),
        defaultCurrency: _currency,
        defaultTaxRateBp: taxBp!,
        invoicePrefix: prefix.isEmpty ? 'INV' : prefix,
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Dados do negócio salvos')));
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider).valueOrNull;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    _initFrom(data.profile);
    final profile = data.profile;

    final c = SuiteColors.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.gutter,
          0,
          AppSpacing.gutter,
          AppSpacing.xl,
        ),
        children: [
          const SectionHeader(title: 'Tema', subtitle: 'Claro, escuro ou automático (segue o celular).'),
          RowGroup(
            children: [
              AppearanceSetting(controller: ref.watch(appearanceProvider)),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(
            title: 'Seu negócio',
            subtitle: 'Aparece em todo orçamento que você envia.',
          ),
          LogoSection(
            profile: profile,
            onLogoChanged: (logo) =>
                _apply(_storedProfile.copyWith(logoBase64: logo)),
          ),
          const SizedBox(height: AppSpacing.smd),
          AppTextField(label: 'Seu nome', controller: _name, hint: 'Maria Silva'),
          const SizedBox(height: AppSpacing.smd),
          AppTextField(
            label: 'Nome do negócio',
            controller: _businessName,
            hint: 'Maria Silva Serviços',
          ),
          const SizedBox(height: AppSpacing.smd),
          AppTextField(
            label: 'Endereço',
            controller: _address,
            hint: 'Rua Exemplo, 123, Centro',
          ),
          const SizedBox(height: AppSpacing.smd),
          AppTextField(
            label: 'E-mail',
            controller: _email,
            hint: 'maria@meunegocio.com.br',
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: AppSpacing.smd),
          AppTextField(
            label: 'CPF/CNPJ',
            controller: _taxId,
            hint: 'ex.: CPF ou CNPJ',
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Padrões da cobrança'),
          DropdownButtonFormField<String>(
            key: const Key('default-currency'),
            initialValue: _currency,
            decoration: const InputDecoration(labelText: 'Moeda padrão'),
            items: [
              for (final code in {..._orderedCurrencies()})
                DropdownMenuItem(
                  value: code,
                  child: Text('$code (${Currencies.symbol(code)})'),
                ),
            ],
            onChanged: (code) => setState(() => _currency = code ?? _currency),
          ),
          const SizedBox(height: AppSpacing.smd),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppTextField(
                  label: 'Imposto padrão (%)',
                  controller: _taxRate,
                  hint: '7.5',
                  errorText: _taxRateError,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.smd),
              Expanded(
                child: AppTextField(
                  label: 'Prefixo da cobrança',
                  controller: _prefix,
                  hint: 'INV',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          VaultButton(label: 'Salvar configurações', onPressed: _save),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'PDFs da cobrança'),
          AppSegmentedControl<InvoiceTemplateId>(
            key: const Key('default-template'),
            segments: [
              for (final template in InvoiceTemplateId.values)
                AppSegment(value: template, label: template.label),
            ],
            selected: profile.defaultTemplate,
            onChanged: (template) =>
                _apply(_storedProfile.copyWith(defaultTemplate: template)),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${profile.defaultTemplate.description}. Cobranças novas começam com '
            'esse visual; dá para trocar em cada cobrança.',
            style: AppTextStyles.bodySmall.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          RowGroup(
            children: [
              SettingsTile(
                key: const Key('pdf-footer-toggle'),
                icon: Icons.short_text,
                title: 'Rodapé do PDF',
                subtitle: 'Linha "Gerado com o Orçamento Rápido"',
                trailing: Switch(
                  value: profile.showPdfFooter,
                  onChanged: (value) =>
                      _apply(_storedProfile.copyWith(showPdfFooter: value)),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const SecuritySection(),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Backup'),
          RowGroup(
            children: [
              SettingsTile(
                key: const Key('backup-tile'),
                icon: Icons.save_alt,
                title: 'Backup e restauração',
                subtitle: 'Exportar e importar .orbackup criptografado',
                onTap: () => context.push('/settings/backup'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          VaultCard(
            padding: EdgeInsets.zero,
            child: AutoBackupSection(
              service: ref.watch(autoBackupServiceProvider),
              producer: ref.watch(ledgerBackupProducerProvider),
              onRevealGate: () => confirmAppLockIdentity(
                context,
                ref.read(lockControllerProvider),
                reason: 'Mostrar sua senha de backup',
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Sobre'),
          VaultCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.request_quote, size: 44),
                    const SizedBox(width: AppSpacing.smd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Orçamento Rápido', style: AppTextStyles.h4),
                          Text(
                            'Versão ${ref.watch(appVersionProvider).valueOrNull ?? ''}',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                const SizedBox(height: AppSpacing.md),
                Text(
                  AppInfo.privacyBlurb,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(title: 'Apoiar o app ❤️'),
          const DonationCard(),
          const SizedBox(height: AppSpacing.lg),
          Center(child: Image.asset('assets/brand/logo-imperio-digital.png', height: 72)),
          const Center(child: Text('Império Digital', style: TextStyle(fontWeight: FontWeight.bold))),
          const Center(child: Text('Estúdio independente de apps gratuitos')),
        ],
      ),
    );
  }

  List<String> _orderedCurrencies() => [
    ...Currencies.supported,
    if (!Currencies.supported.contains(_currency)) _currency,
  ];
}

