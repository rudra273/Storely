import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/support_config.dart';
import '../../l10n/l10n.dart';
import '../../models/shop_profile.dart';
import '../../theme/app_theme.dart';

/// A shop owner asks us to build a website for their business. The phone's
/// email app opens with the request ready; the app itself sends nothing.
class WebsiteRequestScreen extends StatefulWidget {
  final ShopProfile? shop;

  const WebsiteRequestScreen({super.key, required this.shop});

  @override
  State<WebsiteRequestScreen> createState() => _WebsiteRequestScreenState();
}

/// [english] goes in the email, whatever the app's language.
enum _Need {
  items('Show items'),
  orders('Take orders'),
  contact('Contact and map'),
  unsure('Not sure yet');

  final String english;
  const _Need(this.english);

  String label(AppLocalizations l10n) => switch (this) {
    items => l10n.webReqNeedItems,
    orders => l10n.webReqNeedOrders,
    contact => l10n.webReqNeedContact,
    unsure => l10n.webReqNeedUnsure,
  };
}

class _WebsiteRequestScreenState extends State<WebsiteRequestScreen> {
  final _form = GlobalKey<FormState>();
  late final _shop = TextEditingController(text: widget.shop?.name.trim());
  late final _phone = TextEditingController(text: widget.shop?.phone);
  late final _city = TextEditingController(text: widget.shop?.city);
  final _sells = TextEditingController();
  final _note = TextEditingController();
  final _needs = <_Need>{};
  bool _opening = false;

  @override
  void dispose() {
    for (final field in [_shop, _phone, _city, _sells, _note]) {
      field.dispose();
    }
    super.dispose();
  }

  String get _body {
    final lines = [
      ('Shop', _shop.text),
      ('Phone', _phone.text),
      ('City', _city.text),
      ('Sells', _sells.text),
      (
        'Needs',
        _Need.values.where(_needs.contains).map((n) => n.english).join(', '),
      ),
      ('Note', _note.text),
    ];
    return [
      'I would like a website for my shop.',
      '',
      for (final (label, value) in lines)
        if (value.trim().isNotEmpty) '$label: ${value.trim()}',
    ].join('\n');
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _opening = true);
    final body = _body;
    final subject = 'Website request: ${_shop.text.trim()}';
    var opened = false;
    try {
      // Encoded by hand: Uri's own query would turn spaces into plus signs.
      opened = await launchUrl(
        Uri.parse(
          'mailto:${SupportConfig.email}'
          '?subject=${Uri.encodeComponent(subject)}'
          '&body=${Uri.encodeComponent(body)}',
        ),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      // Handled below, like a phone without an email app.
    }
    if (!opened) await Clipboard.setData(ClipboardData(text: body));
    if (!mounted) return;
    setState(() => _opening = false);
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.webReqNoMail(SupportConfig.email))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = AppText.subheadline.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    const gap = SizedBox(height: AppSpacing.lg);
    String? required(String? value) =>
        value == null || value.trim().isEmpty ? l10n.webReqRequired : null;
    return Scaffold(
      appBar: navyAppBar(title: l10n.webReqTitle),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: AppPicture(AppPictures.website, size: 96)),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.webReqHeading,
                textAlign: TextAlign.center,
                style: AppText.title2,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(l10n.webReqIntro, textAlign: TextAlign.center, style: muted),
              const SizedBox(height: AppSpacing.xl),
              TextFormField(
                key: const ValueKey('web-req-shop'),
                controller: _shop,
                maxLength: 80,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: l10n.webReqShop,
                  counterText: '',
                ),
                validator: required,
              ),
              gap,
              TextFormField(
                key: const ValueKey('web-req-phone'),
                controller: _phone,
                maxLength: 20,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: l10n.webReqPhone,
                  counterText: '',
                ),
                validator: (value) {
                  final digits = (value ?? '').replaceAll(RegExp('[^0-9]'), '');
                  return digits.length < 10 ? l10n.webReqPhoneInvalid : null;
                },
              ),
              gap,
              TextFormField(
                key: const ValueKey('web-req-city'),
                controller: _city,
                maxLength: 60,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: l10n.webReqCity,
                  hintText: l10n.optional,
                  counterText: '',
                ),
              ),
              gap,
              TextFormField(
                key: const ValueKey('web-req-sells'),
                controller: _sells,
                maxLength: 120,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.webReqSells,
                  counterText: '',
                ),
                validator: required,
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(l10n.webReqNeeds, style: AppText.headline),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final need in _Need.values)
                    FilterChip(
                      key: ValueKey('web-req-${need.name}'),
                      label: Text(need.label(l10n)),
                      selected: _needs.contains(need),
                      onSelected: (on) => setState(
                        () => on ? _needs.add(need) : _needs.remove(need),
                      ),
                    ),
                ],
              ),
              gap,
              TextFormField(
                key: const ValueKey('web-req-note'),
                controller: _note,
                minLines: 3,
                maxLines: 6,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.webReqNote,
                  hintText: l10n.optional,
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(l10n.webReqHow, style: muted),
              gap,
              FilledButton.icon(
                key: const ValueKey('web-req-send'),
                onPressed: _opening ? null : _send,
                icon: const Icon(Icons.mail_outline_rounded, size: 20),
                label: Text(l10n.webReqSend),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
