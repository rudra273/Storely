import 'package:flutter/material.dart';

import '../config/cloud_defaults.dart';
import '../db/database_helper.dart';
import '../l10n/l10n.dart';
import '../services/api/api_client.dart';
import '../services/app_log.dart';
import '../services/cloud/premium_request_service.dart';
import '../services/cloud_service.dart';
import '../theme/app_theme.dart';

/// Request Premium for the signed-in account, naming the open business.
/// Premium is on the owner's account and covers all their businesses.
class PremiumRequestScreen extends StatefulWidget {
  const PremiumRequestScreen({
    super.key,
    this.requests,
    this.shopId,
    this.shopName,
    this.onPremiumOn,
  });

  final PremiumRequestService? requests;
  final String? shopId;
  final String? shopName;

  /// Refreshes the account's plan once Premium is on (defaults to a sync,
  /// which reloads the plan).
  final Future<void> Function()? onPremiumOn;

  @override
  State<PremiumRequestScreen> createState() => _PremiumRequestScreenState();
}

class _PremiumRequestScreenState extends State<PremiumRequestScreen> {
  static final _phonePattern = RegExp(r'^\+[1-9][0-9]{7,14}$');

  final _shopNameField = TextEditingController();
  final _contact = TextEditingController();
  final _phone = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _consent = false;
  bool _busy = false;
  bool _loading = true;
  bool _premiumOn = false;
  bool _planRefreshed = false;
  String? _error;
  String? _message;
  String? _shopId;
  PremiumRequest? _latest;

  bool get _available => widget.requests != null || CloudDefaults.isAvailable;
  PremiumRequestService get _requests =>
      widget.requests ?? PremiumRequestService.instance;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_shopNameField, _contact, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    PremiumRequest? latest;
    Object? failure;
    try {
      _shopId = widget.shopId ?? await DatabaseHelper.instance.currentShopId();
      final name =
          widget.shopName ??
          (await DatabaseHelper.instance.getShopProfile())?.name;
      _shopNameField.text = name ?? '';
      if (_available && _requests.isSignedIn) {
        _contact.text = _requests.api()?.user?.fullName ?? '';
        latest = await _requests.latest();
      }
    } catch (e, stack) {
      AppLog.error('Premium request', e, stack);
      failure = e;
    }
    if (!mounted) return;
    setState(() {
      _latest = latest;
      _error = failure == null ? null : _errorText(failure, sending: false);
      _loading = false;
    });
    await _afterStatus();
  }

  /// Approval grants Premium at once: reload the plan so the app shows it.
  Future<void> _afterStatus() async {
    final plan = widget.requests == null
        ? CloudService.instance.state.value.plan
        : null;
    final on = _premiumOn || (plan != null ? plan.premium : (_latest?.premiumOn ?? false));
    if (!on || _planRefreshed) return;
    _planRefreshed = true;
    try {
      await (widget.onPremiumOn ??
          () => CloudService.instance.syncNow(reason: 'Premium is on'))();
    } catch (error, stack) {
      AppLog.error('Premium plan refresh', error, stack);
    }
  }

  String _errorText(Object error, {required bool sending}) {
    final l10n = context.l10n;
    if (error is PremiumRequestRefused) {
      return switch (error.reason) {
        PremiumRefusal.notOwner => l10n.premiumReqOwnerOnly,
        PremiumRefusal.alreadyPremium => l10n.premiumReqAlreadyPremium,
      };
    }
    if (error is ApiException) return error.message;
    if (error is StateError) return error.message;
    return sending ? l10n.premiumReqSendError : l10n.premiumReqLoadError;
  }

  Future<void> _refresh() async {
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      final latest = await _requests.latest();
      if (!mounted) return;
      setState(() => _latest = latest);
      await _afterStatus();
    } catch (error, stack) {
      AppLog.error('Premium request status', error, stack);
      if (mounted) setState(() => _error = _errorText(error, sending: false));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate() || !_consent || _shopId == null) {
      return;
    }
    final l10n = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      final sent = await _requests.submit(
        shopId: _shopId!,
        shopName: _shopNameField.text,
        contactName: _contact.text,
        phone: _normalisedPhone(_phone.text),
      );
      if (!mounted) return;
      setState(() {
        _latest = sent;
        _message = l10n.premiumReqSent;
      });
      await _afterStatus();
    } on PremiumRequestRefused catch (error) {
      if (!mounted) return;
      setState(() {
        if (error.reason == PremiumRefusal.alreadyPremium) {
          _premiumOn = true;
          _message = l10n.premiumReqAlreadyPremium;
        } else {
          _error = _errorText(error, sending: true);
        }
      });
      await _afterStatus();
    } catch (error, stack) {
      AppLog.error('Premium request', error, stack);
      if (mounted) setState(() => _error = _errorText(error, sending: true));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _normalisedPhone(String value) =>
      value.replaceAll(RegExp(r'[\s()-]'), '');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final signedIn = _available && _requests.isSignedIn;
    final latest = _latest;
    final plan = widget.requests == null
        ? CloudService.instance.state.value.plan
        : null;
    // Prefer live account plan so expired/suspended owners can request renewal
    // even if their previous request is still marked approved/activated.
    final premiumOn =
        _premiumOn || (plan != null ? plan.premium : (latest?.premiumOn ?? false));
    final canRequest =
        signedIn &&
        !premiumOn &&
        (latest == null || latest.status == 'rejected' || latest.premiumOn);
    final secondary = AppText.subheadline.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.premiumReqTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              top: false,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  Text(l10n.premiumReqAbout, style: secondary),
                  const SizedBox(height: AppSpacing.lg),
                  if (!_available)
                    Text(l10n.premiumReqOffline, style: secondary)
                  else if (!signedIn)
                    Text(l10n.premiumReqSignIn, style: secondary),
                  if (premiumOn)
                    _PremiumOnCard(
                      status: latest?.premiumOn == true ? latest : null,
                    )
                  else if (latest != null && !latest.premiumOn)
                    _StatusCard(
                      request: latest,
                      busy: _busy,
                      onRefresh: _refresh,
                    ),
                  if (canRequest) ...[
                    if (latest != null) const SizedBox(height: AppSpacing.lg),
                    _RequestForm(
                      formKey: _form,
                      shopName: _shopNameField,
                      contact: _contact,
                      phone: _phone,
                      consent: _consent,
                      busy: _busy,
                      phoneValid: (v) =>
                          _phonePattern.hasMatch(_normalisedPhone(v)),
                      onConsent: (v) => setState(() => _consent = v),
                      onSubmit: _submit,
                    ),
                  ],
                  if (_message != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: Text(
                        _message!,
                        style: AppText.body.copyWith(
                          color: AppColors.labelOf(context),
                        ),
                      ),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: Text(
                        _error!,
                        style: AppText.body.copyWith(
                          color: AppColors.dangerOf(context),
                        ),
                      ),
                    ),
                  if (_busy)
                    const Padding(
                      padding: EdgeInsets.all(AppSpacing.md),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
            ),
    );
  }
}

String _statusLabel(BuildContext context, String status) {
  final l10n = context.l10n;
  return switch (status) {
    'contacted' => l10n.premiumReqStatusContacted,
    'approved' => l10n.premiumReqStatusApproved,
    'rejected' => l10n.premiumReqStatusRejected,
    'activated' => l10n.premiumReqStatusActivated,
    _ => l10n.premiumReqStatusPending,
  };
}

PillVariant _statusVariant(String status) => switch (status) {
  'approved' || 'activated' => PillVariant.success,
  'rejected' => PillVariant.out,
  'contacted' => PillVariant.info,
  _ => PillVariant.warning,
};

class _StatusCard extends StatelessWidget {
  final PremiumRequest request;
  final bool busy;
  final VoidCallback onRefresh;

  const _StatusCard({
    required this.request,
    required this.busy,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final body = request.status == 'rejected'
        ? l10n.premiumReqRejectedBody
        : l10n.premiumReqOpenBody;
    return AppCard(
      key: const ValueKey('premium-request-status'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.premiumReqStatusTitle,
                style: AppText.headline.copyWith(
                  color: AppColors.labelOf(context),
                ),
              ),
              StatusPill(
                label: _statusLabel(context, request.status),
                variant: _statusVariant(request.status),
              ),
            ],
          ),
          if (request.shopName != null && request.shopName!.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                request.shopName!,
                style: AppText.subheadline.copyWith(
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            body,
            style: AppText.body.copyWith(color: AppColors.labelOf(context)),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: busy ? null : onRefresh,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l10n.premiumReqRefresh),
          ),
        ],
      ),
    );
  }
}

class _PremiumOnCard extends StatelessWidget {
  final PremiumRequest? status;

  const _PremiumOnCard({this.status});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppCard(
      key: const ValueKey('premium-request-on'),
      borderColor: AppColors.brandGoldBorderOf(context),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppIconTile(icon: Icons.workspace_premium_rounded, brand: true),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (status != null) ...[
                  StatusPill(
                    label: _statusLabel(context, status!.status),
                    variant: PillVariant.success,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Text(
                  l10n.premiumReqOnBody,
                  style: AppText.body.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController shopName;
  final TextEditingController contact;
  final TextEditingController phone;
  final bool consent;
  final bool busy;
  final bool Function(String) phoneValid;
  final ValueChanged<bool> onConsent;
  final VoidCallback onSubmit;

  const _RequestForm({
    required this.formKey,
    required this.shopName,
    required this.contact,
    required this.phone,
    required this.consent,
    required this.busy,
    required this.phoneValid,
    required this.onConsent,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const ValueKey('premium-request-shop-name'),
            controller: shopName,
            enabled: !busy,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(labelText: l10n.premiumReqBusinessName),
            validator: (v) => (v ?? '').trim().isEmpty
                ? l10n.premiumReqBusinessNameError
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            key: const ValueKey('premium-request-contact'),
            controller: contact,
            enabled: !busy,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: l10n.premiumReqContactName),
            validator: (v) => (v ?? '').trim().isEmpty
                ? l10n.premiumReqContactNameError
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            key: const ValueKey('premium-request-phone'),
            controller: phone,
            enabled: !busy,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: l10n.premiumReqPhone,
              hintText: '+919876543210',
            ),
            validator: (v) =>
                phoneValid(v ?? '') ? null : l10n.premiumReqPhoneError,
          ),
          const SizedBox(height: AppSpacing.sm),
          CheckboxListTile(
            key: const ValueKey('premium-request-consent'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: consent,
            onChanged: busy ? null : (v) => onConsent(v ?? false),
            title: Text(l10n.premiumReqConsent, style: AppText.body),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            key: const ValueKey('premium-request-send'),
            onPressed: busy || !consent ? null : onSubmit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
            ),
            child: Text(l10n.premiumReqSend),
          ),
        ],
      ),
    );
  }
}
