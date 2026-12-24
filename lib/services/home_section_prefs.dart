import 'portable_preference_keys.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/home_dashboard_period.dart';

/// Sort options for the home Unpaid Bills section.
enum UnpaidBillsSort {
  newest('newest', 'Newest first'),
  oldest('oldest', 'Oldest first'),
  highest('highest', 'Highest amount');

  final String storageValue;
  final String label;
  const UnpaidBillsSort(this.storageValue, this.label);

  static UnpaidBillsSort fromStorage(String? value) =>
      UnpaidBillsSort.values.firstWhere(
        (s) => s.storageValue == value,
        orElse: () => UnpaidBillsSort.newest,
      );
}

/// Per-section display preferences for the home screen.
/// Counts, sort, and visibility persist in SharedPreferences.
/// (The low-stock threshold itself lives in the DB.)
class HomeSectionPrefs extends ChangeNotifier {
  static final HomeSectionPrefs instance = HomeSectionPrefs._();
  HomeSectionPrefs._();

  static const _periodKey = 'home_dashboard_period';
  static const _unpaidCountKey = 'home_unpaid_count';
  static const _unpaidSortKey = 'home_unpaid_sort';
  static const _unpaidHiddenKey = 'home_unpaid_hidden';
  static const _attentionCountKey = 'home_attention_count';
  static const _attentionHiddenKey = 'home_attention_hidden';

  /// Hiding the Home banners or the staff banner on More is per phone, so
  /// these are not portable preferences.
  static const _aiBannerHiddenKey = 'home_ai_banner_hidden';
  static const _staffBannerHiddenKey = 'more_staff_banner_hidden';

  HomeDashboardPeriod _period = HomeDashboardPeriod.today;
  int _unpaidCount = 3;
  UnpaidBillsSort _unpaidSort = UnpaidBillsSort.newest;
  bool _unpaidHidden = false;
  int _attentionCount = 3;
  bool _attentionHidden = false;
  bool _aiBannerHidden = false;
  bool _staffBannerHidden = false;

  HomeDashboardPeriod get period => _period;
  int get unpaidCount => _unpaidCount;
  UnpaidBillsSort get unpaidSort => _unpaidSort;
  bool get unpaidHidden => _unpaidHidden;
  int get attentionCount => _attentionCount;
  bool get attentionHidden => _attentionHidden;

  /// All the Home banners; named for the one banner Home had first.
  bool get aiBannerHidden => _aiBannerHidden;
  bool get staffBannerHidden => _staffBannerHidden;

  /// Sentinel used in pickers to mean "show all".
  static const showAll = 1000000;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final storedPeriod = prefs.getString(_periodKey);
    _period = HomeDashboardPeriod.values.firstWhere(
      (period) => period.name == storedPeriod,
      orElse: () => HomeDashboardPeriod.today,
    );
    _unpaidCount = prefs.getInt(_unpaidCountKey) ?? 3;
    _unpaidSort = UnpaidBillsSort.fromStorage(prefs.getString(_unpaidSortKey));
    _unpaidHidden = prefs.getBool(_unpaidHiddenKey) ?? false;
    _attentionCount = prefs.getInt(_attentionCountKey) ?? 3;
    _attentionHidden = prefs.getBool(_attentionHiddenKey) ?? false;
    _aiBannerHidden = prefs.getBool(_aiBannerHiddenKey) ?? false;
    _staffBannerHidden = prefs.getBool(_staffBannerHiddenKey) ?? false;
  }

  Future<void> setPeriod(HomeDashboardPeriod value) async {
    if (_period == value) return;
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(_periodKey, value.name);
    if (!saved) throw StateError('Could not save the Home period');
    _period = value;
    notifyListeners();
  }

  Future<void> setUnpaidCount(int value) async {
    if (_unpaidCount == value) return;
    final persisted = PortablePreferenceChanges.record(_unpaidCountKey, value);
    _unpaidCount = value;
    notifyListeners();
    await persisted;
  }

  Future<void> setUnpaidSort(UnpaidBillsSort value) async {
    if (_unpaidSort == value) return;
    final persisted = PortablePreferenceChanges.record(
      _unpaidSortKey,
      value.storageValue,
    );
    _unpaidSort = value;
    notifyListeners();
    await persisted;
  }

  Future<void> setUnpaidHidden(bool value) async {
    if (_unpaidHidden == value) return;
    final persisted = PortablePreferenceChanges.record(_unpaidHiddenKey, value);
    _unpaidHidden = value;
    notifyListeners();
    await persisted;
  }

  Future<void> setAttentionCount(int value) async {
    if (_attentionCount == value) return;
    final persisted = PortablePreferenceChanges.record(
      _attentionCountKey,
      value,
    );
    _attentionCount = value;
    notifyListeners();
    await persisted;
  }

  Future<void> setAttentionHidden(bool value) async {
    if (_attentionHidden == value) return;
    final persisted = PortablePreferenceChanges.record(
      _attentionHiddenKey,
      value,
    );
    _attentionHidden = value;
    notifyListeners();
    await persisted;
  }

  Future<void> setAiBannerHidden(bool value) async {
    if (_aiBannerHidden == value) return;
    _aiBannerHidden = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_aiBannerHiddenKey, value);
  }

  Future<void> setStaffBannerHidden(bool value) async {
    if (_staffBannerHidden == value) return;
    _staffBannerHidden = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_staffBannerHiddenKey, value);
  }

  Future<void> reload() async {
    await load();
    notifyListeners();
  }
}
