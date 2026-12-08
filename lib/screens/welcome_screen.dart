import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../theme/app_theme.dart';
import '../utils/test_keys.dart';
import '../l10n/l10n.dart';
import '../services/sample_data.dart';

/// First-run step 3: name the shop. Shown after sign-in to an account that
/// does not belong to a shop yet and has none on this phone.
class WelcomeScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const WelcomeScreen({super.key, required this.onComplete});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shopNameCtrl = TextEditingController();
  bool _isSaving = false;
  bool _addSampleData = false;

  @override
  void dispose() {
    _shopNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveShopName() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    final addSamples = _addSampleData;
    setState(() => _isSaving = true);
    try {
      await DatabaseHelper.instance.saveShopName(_shopNameCtrl.text);
      if (addSamples) await SampleData.addProducts();
      if (!mounted) return;
      widget.onComplete();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Invalid argument: ', '')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              // Minus the keyboard, so the form (and Continue) stays above it.
              minHeight:
                  MediaQuery.sizeOf(context).height -
                  MediaQuery.paddingOf(context).vertical -
                  MediaQuery.viewInsetsOf(context).bottom -
                  AppSpacing.xxl * 2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Align(
                  child: ClipRRect(
                    borderRadius: AppRadius.lgRadius,
                    child: Image.asset(
                      Theme.of(context).brightness == Brightness.dark
                          ? 'assets/icon/app/storely-clear-dark.png'
                          : 'assets/icon/android/storely.png',
                      width: 72,
                      height: 72,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                Text(
                  context.l10n.welcomeTitle,
                  textAlign: TextAlign.center,
                  style: AppText.display.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  context.l10n.welcomeCreate,
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxxl),
                _createShopForm(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _createShopForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Form(
          key: _formKey,
          child: TestKeys.tag(
            TestKeys.welcomeShopNameField,
            TextFormField(
              enabled: !_isSaving,
              controller: _shopNameCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: context.l10n.shopName,
                prefixIcon: const Icon(Icons.store_mall_directory_outlined),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? context.l10n.required
                  : null,
              onFieldSubmitted: (_) => _saveShopName(),
            ),
            textField: true,
          ),
        ),
        CheckboxListTile(
          key: const ValueKey('welcome-sample-data'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _addSampleData,
          onChanged: _isSaving
              ? null
              : (value) => setState(() => _addSampleData = value ?? false),
          title: Text(context.l10n.addSampleProducts),
          subtitle: Text(
            context.l10n.sampleProductsHint,
            style: AppText.caption,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TestKeys.tag(
          TestKeys.welcomeContinueBtn,
          FilledButton.icon(
            onPressed: _isSaving ? null : _saveShopName,
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.arrow_forward_rounded),
            label: Text(context.l10n.continueLabel),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
            ),
          ),
          button: true,
        ),
      ],
    );
  }
}
