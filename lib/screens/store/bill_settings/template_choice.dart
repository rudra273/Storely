import '../../../invoice/invoice_paper.dart';
import '../../../invoice/templates/template_registry.dart';
import '../../../models/bill_settings.dart';

/// A template as the gallery shows it (read from [InvoiceTemplates]).
class TemplateChoice {
  final String id;
  final String name;
  final String description;
  final bool usesThemeColor;

  const TemplateChoice({
    required this.id,
    required this.name,
    required this.description,
    required this.usesThemeColor,
  });

  /// The page designs, or the receipt styles when [thermal].
  static List<TemplateChoice> all({required bool thermal}) => thermal
      ? [
          for (final t in InvoiceTemplates.thermals)
            TemplateChoice(
              id: t.id,
              name: t.displayName,
              description: t.description,
              usesThemeColor: t.usesThemeColor,
            ),
        ]
      : [
          for (final t in InvoiceTemplates.pages)
            TemplateChoice(
              id: t.id,
              name: t.displayName,
              description: t.description,
              usesThemeColor: t.usesThemeColor,
            ),
        ];

  /// The template [settings] print with on their paper.
  static TemplateChoice selected(BillSettings settings) {
    final thermal = InvoicePaper.parse(settings.paperSize).isThermal;
    final id = thermal
        ? InvoiceTemplates.thermal(settings.thermalTemplate).id
        : InvoiceTemplates.page(settings.invoiceTemplate).id;
    final choices = all(thermal: thermal);
    return choices.firstWhere((c) => c.id == id, orElse: () => choices.first);
  }
}
