import '../../models/bill_settings.dart';

/// Copy labels, in print order (the GST rule for goods invoices).
const invoiceCopyLabels = [
  'ORIGINAL FOR RECIPIENT',
  'DUPLICATE FOR TRANSPORTER',
  'TRIPLICATE FOR SUPPLIER',
];

/// One entry per copy to print ([BillSettings.printCopies], 1 to 3): its
/// label when copies are labelled and there is more than one, else null.
/// A single copy stays unlabelled, so a one-page invoice looks as before.
List<String?> invoiceCopies(BillSettings settings, {int? copies}) {
  final count = (copies ?? settings.printCopies).clamp(
    BillSettings.minPrintCopies,
    BillSettings.maxPrintCopies,
  );
  return [
    for (var i = 0; i < count; i++)
      settings.copyLabels && count > 1 ? invoiceCopyLabels[i] : null,
  ];
}
