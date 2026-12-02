import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:pdf/widgets.dart' as pw;

import '../invoice_view.dart';
import 'invoice_template.dart';
import 'thermal_lines.dart';
import 'thermal_render.dart';

/// A receipt style described once as [ThermalLine]s and drawn both as the
/// receipt PDF and as ESC/POS text, so the two always match.
abstract class LineThermalTemplate extends ThermalTemplate {
  const LineThermalTemplate();

  /// The receipt's lines for [kit]'s view and paper width.
  List<ThermalLine> lines(ThermalKit kit);

  @override
  pw.Page buildPage(InvoiceView view, ThermalSpec spec) => thermalPdfPage(
    lines(ThermalKit(view, spec.paper)),
    spec,
    logo: view.logo,
  );

  @override
  List<int> buildEscPos(
    InvoiceView view,
    ThermalSpec spec,
    CapabilityProfile profile,
  ) => thermalEscPos(
    lines(ThermalKit(view, spec.paper)),
    spec,
    profile,
    logo: view.logo,
  );
}
