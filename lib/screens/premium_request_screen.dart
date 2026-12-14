import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/cloud_defaults.dart';
import '../db/database_helper.dart';
import '../services/cloud/premium_request_service.dart';
import '../services/cloud_service.dart';
import '../theme/app_theme.dart';
import 'shared/cloud_account_dialogs.dart';

class PremiumRequestScreen extends StatefulWidget {
  const PremiumRequestScreen({
    super.key,
    this.requests,
    this.shopId,
    this.shopName,
  });
  final PremiumRequestService? requests;
  final String? shopId;
  final String? shopName;
  @override
  State<PremiumRequestScreen> createState() => _PremiumRequestScreenState();
}

class _PremiumRequestScreenState extends State<PremiumRequestScreen> {
  final _contact = TextEditingController();
  final _phone = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _consent = false;
  bool _busy = false;
  bool _loading = true;
  String? _error;
  String? _message;
  String? _shopId;
  String _shopName = '';
  Map<String, dynamic>? _draft;
  bool get _available => widget.requests != null || CloudDefaults.isAvailable;
  PremiumRequestService get _requests =>
      widget.requests ?? PremiumRequestService.instance;
  String? get _status => (_draft?['response'] as Map?)?['status'] as String?;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      _shopId = widget.shopId ?? await DatabaseHelper.instance.currentShopId();
      _shopName =
          widget.shopName ??
          (await DatabaseHelper.instance.getShopProfile())?.name ??
          'My shop';
      final draft = _available ? await _requests.load() : null;
      if (!mounted) return;
      setState(() {
        _draft = draft;
        final body = draft?['body'] as Map?;
        _contact.text = body?['contact_name']?.toString() ?? '';
        _phone.text = body?['phone']?.toString() ?? '';
        _consent = body != null;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = accountErrorText(error);
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_contact, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = accountErrorText(error));
    } finally {
      if (mounted) {
        try {
          final draft = _available ? await _requests.load() : null;
          if (mounted) setState(() => _draft = draft);
        } catch (error) {
          if (mounted) setState(() => _error = accountErrorText(error));
        }
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate() || !_consent) return;
    await _run(() async {
      await _requests.submit(
        shopId: _shopId!,
        shopName: _shopName,
        contactName: _contact.text,
        phone: _phone.text,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasDraft = _draft != null && _status != 'rejected';
    return Scaffold(
      appBar: AppBar(title: const Text('Request Premium')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Text(_shopName, style: AppText.title),
                if (_shopId != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  const Text('Shop code for web requests'),
                  SelectableText(_shopId!),
                  TextButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: _shopId!));
                      if (!mounted || !context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Shop code copied')),
                      );
                    },
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Copy shop code'),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                const Text(
                  'Premium is for your account: it covers all your businesses. The free plan syncs up to 100 items and 500 bills per business on one phone. Premium removes the limits, adds more phones, staff and web editing, and lets you own up to 5 businesses.',
                ),
                const SizedBox(height: AppSpacing.md),
                if (!_available)
                  const Text(
                    'Requests need an internet connection and a configured Storely service. You can keep using the app offline.',
                  ),
                if (_draft != null)
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _status == null
                              ? 'Not sent — retry your saved request'
                              : 'Request: ${_status!}',
                          style: AppText.body,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Reference: ${(_draft!['body'] as Map)['id']}',
                          style: AppText.caption,
                        ),
                        if (_status == 'pending' || _status == 'contacted')
                          const Text(
                            'Our team will contact you on the number provided.',
                          ),
                        if (_status == 'rejected')
                          const Text(
                            'The request was declined. Contact our team or send a new request.',
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                if (_status == null || _status == 'rejected')
                  Form(
                    key: _form,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _contact,
                          enabled: !hasDraft && !_busy,
                          decoration: const InputDecoration(
                            labelText: 'Contact name',
                          ),
                          validator: (v) => (v ?? '').trim().isEmpty
                              ? 'Enter a contact name'
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _phone,
                          enabled: !hasDraft && !_busy,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Phone with country code',
                            hintText: '+919876543210',
                          ),
                          validator: (v) =>
                              RegExp(
                                r'^\+[1-9][0-9]{7,14}$',
                              ).hasMatch((v ?? '').trim())
                              ? null
                              : 'Use a country code, for example +919876543210',
                        ),
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _consent,
                          onChanged: _busy || hasDraft
                              ? null
                              : (v) => setState(() => _consent = v ?? false),
                          title: const Text(
                            'I agree to be contacted about Storely Premium.',
                          ),
                        ),
                        FilledButton(
                          onPressed: !_available || _busy || !_consent
                              ? null
                              : _submit,
                          child: Text(
                            hasDraft
                                ? 'Retry saved request'
                                : 'Send premium request',
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_status != null)
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _run(() async {
                            if (_draft?['channel'] == 'web') {
                              await CloudService.instance
                                  .findWebPremiumRequest();
                            } else {
                              await _requests.refresh();
                            }
                          }),
                    child: const Text('Refresh request status'),
                  ),
                if (_available) ...[
                  const SizedBox(height: AppSpacing.lg),
                  const Text(
                    'Requested from the web? Find the request sent from this account for this shop code.',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(
                    onPressed:
                        _busy || !CloudService.instance.state.value.isSignedIn
                        ? null
                        : () => _run(() async {
                            final found = await CloudService.instance
                                .findWebPremiumRequest();
                            if (mounted) {
                              setState(
                                () => _message = found
                                    ? 'Web request found. Check its status above.'
                                    : 'No matching web request for this account and shop code.',
                              );
                            }
                          }),
                    child: const Text('Find my web request'),
                  ),
                ],
                if (_status == 'activated') ...[
                  const SizedBox(height: AppSpacing.lg),
                  const Text(
                    'Premium is on for your account and all your businesses. Sync to start using more phones, staff and web editing.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () => _run(() async {
                            await CloudService.instance.syncNow(
                              reason: 'Premium is on',
                            );
                            if (mounted) {
                              setState(
                                () => _message =
                                    CloudService.instance.state.value.error ??
                                    'Synced. Premium is on.',
                              );
                            }
                          }),
                    child: const Text('Sync now'),
                  ),
                ],
                if (_status == 'approved') ...[
                  const SizedBox(height: AppSpacing.lg),
                  ValueListenableBuilder<CloudState>(
                    valueListenable: CloudService.instance.state,
                    builder: (context, state, _) => Text(
                      state.user == null
                          ? 'Sign in before activating.'
                          : 'Signed in as ${state.user!.email}',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Text(
                    'Your request is approved. Activate Premium to turn it on for your account and all your businesses. A backup of this phone is saved first.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () => _run(() async {
                            await CloudService.instance.activatePremium();
                            if (mounted) {
                              setState(
                                () => _message =
                                    CloudService.instance.state.value.message,
                              );
                            }
                          }),
                    child: const Text('Activate Premium'),
                  ),
                ],
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: Text(_message!),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.md),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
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
    );
  }
}
