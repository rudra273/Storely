import '../../models/bill.dart';
import '../../models/bill_settings.dart';
import '../../models/gst_states.dart';
import '../../models/shop_profile.dart';
import '../invoice_format.dart';
import '../invoice_view.dart';

/// Seller block lines, following the shop show_* switches.
InvoiceParty? sellerParty(ShopProfile? shop, BillSettings settings) {
  final name = InvoiceFormat.cleanText(shop?.name) ?? 'Storely';
  final address = InvoiceFormat.cleanText(shop?.fullAddress);
  final phone = InvoiceFormat.cleanText(shop?.phone);
  final email = InvoiceFormat.cleanText(shop?.email);
  final gstin = InvoiceFormat.cleanGstin(shop?.gstin);
  final pan = InvoiceFormat.cleanText(shop?.pan);
  return _party('Seller / From', hasName: settings.showShopName, [
    if (settings.showShopName) name,
    if (address != null && settings.showShopAddress) address,
    if (phone != null && settings.showShopPhone) 'Phone: $phone',
    if (email != null && settings.showShopEmail) 'Email: $email',
    if (gstin != null && settings.showShopGstin) 'GSTIN: $gstin',
    if (pan != null && settings.showShopGstin) 'PAN: $pan',
  ]);
}

/// Buyer block lines. A B2B buyer (B2B bill or a GSTIN) is named by its GST
/// legal/trade name, with the contact, GSTIN and place of supply below.
InvoiceParty? buyerParty(Bill bill, BillSettings settings) {
  final customerName =
      InvoiceFormat.cleanText(bill.customerName) ?? 'Walk-in Customer';
  final legalName = InvoiceFormat.cleanText(bill.customerGstLegalName);
  final tradeName = InvoiceFormat.cleanText(bill.customerGstTradeName);
  final gstin = InvoiceFormat.cleanGstin(bill.customerGstin);
  final address = InvoiceFormat.cleanText(bill.customerAddressSnapshot);
  final phone = InvoiceFormat.cleanText(bill.customerPhone);
  final supplyState = InvoiceFormat.cleanStateCode(
    bill.placeOfSupplyStateCode ?? gstin,
  );
  final isB2b = bill.billType == Bill.typeB2b || gstin != null;
  final displayName = isB2b
      ? legalName ?? tradeName ?? customerName
      : customerName;

  return _party('Buyer / Bill To', hasName: settings.showCustomerName, [
    if (settings.showCustomerName) displayName,
    if (settings.showCustomerTradeName &&
        isB2b &&
        tradeName != null &&
        tradeName != displayName)
      'Trade Name: $tradeName',
    if (settings.showCustomerLegalName &&
        isB2b &&
        legalName != null &&
        legalName != displayName)
      'Legal Name: $legalName',
    if (settings.showCustomerName && isB2b && customerName != displayName)
      'Contact: $customerName',
    if (settings.showCustomerGstin && isB2b && gstin != null) 'GSTIN: $gstin',
    if (phone != null && settings.showCustomerPhone) 'Phone: $phone',
    if (address != null && settings.showCustomerAddress) 'Address: $address',
    if (settings.showCustomerPlaceOfSupply && isB2b && supplyState != null)
      'Place of Supply: ${gstStateLabel(supplyState)}',
  ]);
}

/// Invoice details strip: number, credit-note reference, date, place of
/// supply, supply type and tax mode.
List<InvoiceField> metaFields(
  Bill bill,
  ShopProfile? shop,
  BillSettings settings, {
  required DocumentSpec document,
  required String number,
  required bool billHasGst,
}) {
  final shopState = gstStateCode(shop?.gstin);
  // A counter (B2C) sale is supplied in the shop's own state.
  final supplyState =
      InvoiceFormat.cleanStateCode(
        bill.placeOfSupplyStateCode ?? bill.customerGstin,
      ) ??
      shopState;
  final supplyType = shopState == null || supplyState == null
      ? null
      : shopState == supplyState
      ? 'Intra-state'
      : 'Inter-state';

  return [
    if (settings.showInvoiceNumber)
      InvoiceField(InvoiceFieldKind.number, document.numberLabel, number),
    if (document.againstNumber != null)
      InvoiceField(
        InvoiceFieldKind.againstInvoice,
        'Against Invoice',
        document.againstNumber!,
      ),
    if (settings.showInvoiceDate)
      InvoiceField(
        InvoiceFieldKind.date,
        'Date',
        InvoiceFormat.longDate(bill.createdAt),
      ),
    if (settings.showInvoicePlaceOfSupply)
      InvoiceField(
        InvoiceFieldKind.placeOfSupply,
        'Place of Supply',
        supplyState == null ? '-' : gstStateLabel(supplyState),
      ),
    if (settings.showInvoiceSupplyType)
      InvoiceField(
        InvoiceFieldKind.supplyType,
        'Supply Type',
        supplyType ?? '-',
      ),
    if (billHasGst)
      InvoiceField(InvoiceFieldKind.taxMode, 'Tax Mode', taxModeText(bill)),
  ];
}

String taxModeText(Bill bill) => bill.taxMode == Bill.taxModeExclusive
    ? 'Prices excl. GST'
    : 'Prices incl. GST';

/// Ship-to block for a B2B bill: the buyer's name, address, GSTIN and
/// state (bills hold no separate delivery address yet). Null for B2C.
InvoiceParty? consigneeParty(Bill bill, BillSettings settings) {
  final gstin = InvoiceFormat.cleanGstin(bill.customerGstin);
  final isB2b = bill.billType == Bill.typeB2b || gstin != null;
  if (!isB2b) return null;
  final legalName = InvoiceFormat.cleanText(bill.customerGstLegalName);
  final tradeName = InvoiceFormat.cleanText(bill.customerGstTradeName);
  final name =
      legalName ??
      tradeName ??
      InvoiceFormat.cleanText(bill.customerName) ??
      'Walk-in Customer';
  final address = InvoiceFormat.cleanText(bill.customerAddressSnapshot);
  final state = InvoiceFormat.cleanStateCode(
    bill.placeOfSupplyStateCode ?? gstin,
  );
  return _party('Ship To / Consignee', hasName: settings.showCustomerName, [
    if (settings.showCustomerName) name,
    if (address != null && settings.showCustomerAddress) address,
    if (settings.showCustomerGstin && gstin != null) 'GSTIN: $gstin',
    if (settings.showCustomerPlaceOfSupply && state != null)
      'State: ${gstStateLabel(state)}',
  ]);
}

InvoiceParty? _party(
  String heading,
  List<String> lines, {
  bool hasName = false,
}) {
  final visible = lines
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  // The name line can only be first when it survived the filter.
  return visible.isEmpty
      ? null
      : InvoiceParty(heading, visible, hasName: hasName);
}
