import 'bill_settings.dart';

/// One-off invoice choices for a single bill, picked on the checkout sheet:
/// paper, design and copies. Applied on top of the saved [BillSettings]
/// when that bill is shared or printed; never saved to settings.
class InvoiceOptions {
  final String paperSize;
  final String invoiceTemplate;
  final String thermalTemplate;
  final int copies;

  const InvoiceOptions({
    required this.paperSize,
    required this.invoiceTemplate,
    required this.thermalTemplate,
    required this.copies,
  });

  /// Starts from what the saved settings would print.
  factory InvoiceOptions.from(BillSettings settings) => InvoiceOptions(
    paperSize: settings.paperSize,
    invoiceTemplate: settings.invoiceTemplate,
    thermalTemplate: settings.thermalTemplate,
    copies: settings.printCopies,
  );

  /// [settings] as this bill should print them.
  BillSettings applyTo(BillSettings settings) => settings.copyWith(
    paperSize: paperSize,
    invoiceTemplate: invoiceTemplate,
    thermalTemplate: thermalTemplate,
    printCopies: copies,
  );

  bool get isThermal =>
      paperSize == BillSettings.paper80mm ||
      paperSize == BillSettings.paper58mm;

  /// The design id for [paperSize].
  String get templateId => isThermal ? thermalTemplate : invoiceTemplate;

  InvoiceOptions copyWith({
    String? paperSize,
    String? invoiceTemplate,
    String? thermalTemplate,
    int? copies,
  }) => InvoiceOptions(
    paperSize: paperSize ?? this.paperSize,
    invoiceTemplate: invoiceTemplate ?? this.invoiceTemplate,
    thermalTemplate: thermalTemplate ?? this.thermalTemplate,
    copies: (copies ?? this.copies).clamp(
      BillSettings.minPrintCopies,
      BillSettings.maxPrintCopies,
    ),
  );

  @override
  bool operator ==(Object other) =>
      other is InvoiceOptions &&
      other.paperSize == paperSize &&
      other.invoiceTemplate == invoiceTemplate &&
      other.thermalTemplate == thermalTemplate &&
      other.copies == copies;

  @override
  int get hashCode =>
      Object.hash(paperSize, invoiceTemplate, thermalTemplate, copies);
}
