/// Formatação de datas em português (pt-BR), sem depender de locale do
/// pacote intl: nomes de mês e dia da semana ficam aqui.
abstract final class Formats {
  static const List<String> _mesesCurtos = [
    'jan', 'fev', 'mar', 'abr', 'mai', 'jun',
    'jul', 'ago', 'set', 'out', 'nov', 'dez',
  ];

  static const List<String> _meses = [
    'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
    'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
  ];

  static const List<String> _diasSemana = [
    'segunda-feira', 'terça-feira', 'quarta-feira', 'quinta-feira',
    'sexta-feira', 'sábado', 'domingo',
  ];

  /// Ex.: `3 jul 2026`
  static String date(DateTime value) =>
      '${value.day} ${_mesesCurtos[value.month - 1]} ${value.year}';

  /// Ex.: `3 jul`
  static String dateShort(DateTime value) =>
      '${value.day} ${_mesesCurtos[value.month - 1]}';

  /// Ex.: `jul`
  static String monthShort(DateTime value) => _mesesCurtos[value.month - 1];

  /// Ex.: `julho de 2026`
  static String monthYear(DateTime value) =>
      '${_meses[value.month - 1]} de ${value.year}';

  /// Ex.: `domingo, 27 de dezembro`
  static String weekdayDate(DateTime value) =>
      '${_diasSemana[value.weekday - 1]}, ${value.day} de '
      '${_meses[value.month - 1]}';
}
