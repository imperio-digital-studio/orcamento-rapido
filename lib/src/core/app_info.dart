import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Identidade do app.
abstract final class AppInfo {
  static const String name = 'Orçamento Rápido';
  static const String slogan =
      'Fazer orçamento em PDF grátis para autônomo e MEI: mande no WhatsApp em 1 minuto.';
  static const String privacyBlurb =
      'Seus dados do negócio ficam só neste aparelho, criptografados. '
      'O app é 100% offline: não faz nenhuma requisição de rede.';
}

/// Versão instalada, lida da plataforma.
final appVersionProvider = FutureProvider<String>(
  (ref) async => (await PackageInfo.fromPlatform()).version,
);

