part of '../products_screen.dart';

/// Settings for making a bill, opened from the billing screen's menu. How the
/// printed invoice looks is a separate page ([BillSettingsScreen]).
class BillingSettingsScreen extends StatefulWidget {
  const BillingSettingsScreen({super.key});

  @override
  State<BillingSettingsScreen> createState() => _BillingSettingsScreenState();
}

class _BillingSettingsScreenState extends State<BillingSettingsScreen> {
  /// Voice billing needs an account, and each account has its own languages.
  final String? _actor = storelyAiEnabled
      ? CloudService.instance.accountApi?.user?.id
      : null;
  List<String>? _languages;
  ItemSettings? _items;
  Object? _error;
  bool _saving = false;

  bool get _canEdit =>
      DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final languages = _actor == null
          ? null
          : await savedBillingLanguages(_actor);
      final items = await DatabaseHelper.instance.getItemSettings();
      if (!mounted) return;
      setState(() {
        _languages = languages;
        _items = items;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _chooseLanguages(String actor) async {
    final chosen = await chooseBillingLanguages(context, actor: actor);
    if (chosen != null && mounted) setState(() => _languages = chosen);
  }

  /// Saves at once; on failure the switch flips back. Reads the saved
  /// settings first, so nothing changed elsewhere is overwritten.
  Future<void> _setPartyPrice(bool value) async {
    if (_saving) return;
    final previous = _items!;
    setState(() {
      _saving = true;
      _items = previous.copyWith(partyWisePrice: value);
    });
    final db = DatabaseHelper.instance;
    try {
      final next = (await db.getItemSettings()).copyWith(partyWisePrice: value);
      await db.saveItemSettings(next);
    } catch (error) {
      if (!mounted) return;
      setState(() => _items = previous);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(context.l10n.isgCouldNotSave(friendlyError(error))),
          ),
        );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = _items;
    final languages = _languages;
    final printer = ThermalPrinterService.instance;
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(title: Text(l10n.billingSettings)),
      body: items == null
          ? _error == null
                ? const AppSkeletonList()
                : Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        l10n.isgCouldNotLoad(friendlyError(_error!)),
                        textAlign: TextAlign.center,
                        style: AppText.body,
                      ),
                    ),
                  )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              children: [
                if (_actor case final actor?) ...[
                  _SettingsHeader(l10n.billingSettingsVoice),
                  _GroupCard(
                    children: [
                      _IsRow(
                        key: const ValueKey('settings-billing-languages'),
                        icon: Icons.mic_none_rounded,
                        title: l10n.billingLanguages,
                        subtitle: languages == null
                            ? null
                            : billingLanguagesLabel(languages),
                        onTap: () => _chooseLanguages(actor),
                      ),
                    ],
                  ),
                ],
                _SettingsHeader(l10n.isgPrices),
                _GroupCard(
                  children: [
                    _IsSwitchRow(
                      key: const ValueKey('billing-setting-party-price'),
                      icon: Icons.people_outline_rounded,
                      title: l10n.isgPartyPrice,
                      subtitle: l10n.isgPartyPriceSub,
                      value: items.partyWisePrice,
                      onChanged: _canEdit && !_saving ? _setPartyPrice : null,
                    ),
                    _IsRow(
                      key: const ValueKey('billing-setting-tax'),
                      icon: Icons.percent_rounded,
                      title: l10n.storeTaxPricing,
                      onTap: () => _open(const ItemSettingsScreen()),
                    ),
                  ],
                ),
                _SettingsHeader(l10n.billingSettingsPrinting),
                _GroupCard(
                  children: [
                    ListenableBuilder(
                      listenable: printer,
                      builder: (context, _) => _IsRow(
                        key: const ValueKey('billing-setting-printer'),
                        icon: Icons.print_outlined,
                        title: l10n.prTitle,
                        subtitle: printerLabel(
                          printer,
                          notConfigured: l10n.prNotChosen,
                          fallbackName: l10n.storePrinterFallback,
                        ),
                        onTap: () => _open(const PrinterSetupScreen()),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}
