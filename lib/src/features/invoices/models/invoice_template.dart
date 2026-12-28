/// Which visual PDF template an invoice renders with.
///
/// Stored on the invoice itself so an already-sent invoice never changes
/// its look when the app-wide default changes.
enum InvoiceTemplateId {
  classic,
  modern,
  minimal;

  static InvoiceTemplateId fromName(String name) =>
      InvoiceTemplateId.values.firstWhere(
        (t) => t.name == name,
        orElse: () => InvoiceTemplateId.classic,
      );

  String get label => switch (this) {
    InvoiceTemplateId.classic => 'Clássico',
    InvoiceTemplateId.modern => 'Moderno',
    InvoiceTemplateId.minimal => 'Minimalista',
  };

  String get description => switch (this) {
    InvoiceTemplateId.classic => 'Tabela tradicional com linhas',
    InvoiceTemplateId.modern => 'Cabeçalho com faixa colorida, leve',
    InvoiceTemplateId.minimal => 'Tipográfico, preto e branco',
  };
}
