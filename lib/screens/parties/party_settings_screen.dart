part of '../parties_screen.dart';

/// Shop-wide party lists: categories and custom fields. Every change is
/// saved at once.
class PartySettingsScreen extends StatefulWidget {
  const PartySettingsScreen({super.key});

  @override
  State<PartySettingsScreen> createState() => _PartySettingsScreenState();
}

class _PartySettingsScreenState extends State<PartySettingsScreen> {
  PartySettings _settings = const PartySettings();
  bool _loading = true;

  /// Set when loading failed. Nothing can be edited then: saving would replace
  /// the shop's lists with empty ones.
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final settings = await DatabaseHelper.instance.getPartySettings();
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error;
      });
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save(
    PartySettings next, {
    Map<String, String> renamedCategories = const {},
  }) async {
    try {
      await DatabaseHelper.instance.savePartySettings(
        next,
        renamedCategories: renamedCategories,
      );
      if (!mounted) return;
      setState(() => _settings = next);
    } catch (error) {
      if (!mounted) return;
      _showSnack(
        error is ArgumentError ? '${error.message}' : friendlyError(error),
      );
    }
  }

  Future<String?> _askName({
    required String title,
    required String hint,
    String initial = '',
    required Iterable<String> taken,
  }) => showDialog<String>(
    context: context,
    builder: (_) => _PartyNameDialog(
      title: title,
      hint: hint,
      initial: initial,
      taken: {for (final name in taken) name.toLowerCase()},
    ),
  );

  Future<void> _addCategory() async {
    final name = await _askName(
      title: 'New category',
      hint: 'Ex: Retail, Wholesale, Route A',
      taken: _settings.categories,
    );
    if (name == null || !mounted) return;
    await _save(
      _settings.copyWith(categories: [..._settings.categories, name]),
    );
  }

  Future<void> _renameCategory(String old) async {
    final name = await _askName(
      title: 'Rename category',
      hint: 'Category name',
      initial: old,
      taken: _settings.categories.where((c) => c != old),
    );
    if (name == null || name == old || !mounted) return;
    await _save(
      _settings.copyWith(
        categories: [for (final c in _settings.categories) c == old ? name : c],
      ),
      renamedCategories: {old: name},
    );
  }

  Future<void> _deleteCategory(String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete "$name"?'),
        content: const Text('Parties in this category stay, with no category.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.l10n.cancel),
          ),
          FilledButton(
            key: const ValueKey('party-category-delete-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _save(
      _settings.copyWith(
        categories: [
          for (final c in _settings.categories)
            if (c != name) c,
        ],
      ),
    );
  }

  Future<void> _addField() async {
    final name = await _askName(
      title: 'New custom field',
      hint: 'Ex: Aadhaar no., Route, Birthday',
      taken: _settings.customFields.map((f) => f.name),
    );
    if (name == null || !mounted) return;
    final field = PartyCustomField(
      id: DateTime.now().microsecondsSinceEpoch.toRadixString(36),
      name: name,
    );
    await _save(
      _settings.copyWith(customFields: [..._settings.customFields, field]),
    );
  }

  Future<void> _renameField(PartyCustomField field) async {
    final name = await _askName(
      title: 'Rename field',
      hint: 'Field name',
      initial: field.name,
      taken: _settings.customFields
          .where((f) => f.id != field.id)
          .map((f) => f.name),
    );
    if (name == null || name == field.name || !mounted) return;
    await _save(
      _settings.copyWith(
        customFields: [
          for (final f in _settings.customFields)
            f.id == field.id ? PartyCustomField(id: f.id, name: name) : f,
        ],
      ),
    );
  }

  Future<void> _deleteField(PartyCustomField field) async {
    final sure = await confirmLoss(
      context,
      title: context.l10n.askFieldTitle(field.name),
      body: context.l10n.askFieldBody,
      action: context.l10n.delete,
    );
    if (!sure || !mounted) return;
    await _save(
      _settings.copyWith(
        customFields: [
          for (final f in _settings.customFields)
            if (f.id != field.id) f,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fieldsFull =
        _settings.customFields.length >= PartySettings.maxCustomFields;
    return Scaffold(
      backgroundColor: AppColors.surfaceOf(context),
      appBar: AppBar(title: const Text('Party settings')),
      body: _loading
          ? const AppSkeletonList()
          : _loadError != null
          ? AppErrorState(error: _loadError, onRetry: _load)
          : ListView(
              padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
              children: [
                const _SettingsSection(
                  title: 'Party categories',
                  subtitle: 'Group parties, then filter the list by group.',
                ),
                for (final name in _settings.categories)
                  _SettingsItem(
                    key: ValueKey('party-category-$name'),
                    icon: Icons.sell_outlined,
                    title: name,
                    onRename: () => _renameCategory(name),
                    onDelete: () => _deleteCategory(name),
                  ),
                _AddTile(
                  key: const ValueKey('party-category-add'),
                  label: 'Add category',
                  onTap: _addCategory,
                ),
                const _SettingsSection(
                  title: 'Custom fields',
                  subtitle:
                      'Extra details to fill in for each party, up to '
                      '${PartySettings.maxCustomFields}.',
                ),
                for (final field in _settings.customFields)
                  _SettingsItem(
                    key: ValueKey('party-field-${field.id}'),
                    icon: Icons.notes_rounded,
                    title: field.name,
                    onRename: () => _renameField(field),
                    onDelete: () => _deleteField(field),
                  ),
                if (!fieldsFull)
                  _AddTile(
                    key: const ValueKey('party-field-add'),
                    label: 'Add custom field',
                    onTap: _addField,
                  ),
              ],
            ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SettingsSection({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: AppText.caption.copyWith(
              color: AppColors.secondaryLabelOf(context),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppText.caption.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const _SettingsItem({
    super.key,
    required this.icon,
    required this.title,
    required this.onRename,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.only(left: AppSpacing.lg),
      leading: Icon(icon, color: AppColors.secondaryLabelOf(context)),
      title: Text(title, style: AppText.body),
      onTap: onRename,
      trailing: IconButton(
        tooltip: 'Delete $title',
        icon: const Icon(Icons.delete_outline_rounded),
        onPressed: onDelete,
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _AddTile({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.tintOf(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      leading: Icon(Icons.add_rounded, color: color),
      title: Text(label, style: AppText.label.copyWith(color: color)),
      onTap: onTap,
    );
  }
}

/// Asks for a short name that is not already [taken] (lower-cased).
class _PartyNameDialog extends StatefulWidget {
  final String title;
  final String hint;
  final String initial;
  final Set<String> taken;

  const _PartyNameDialog({
    required this.title,
    required this.hint,
    required this.initial,
    required this.taken,
  });

  @override
  State<_PartyNameDialog> createState() => _PartyNameDialogState();
}

class _PartyNameDialogState extends State<_PartyNameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = Party.cleanText(_controller.text);
    if (name == null) {
      setState(() => _error = 'Enter a name');
      return;
    }
    if (widget.taken.contains(name.toLowerCase())) {
      setState(() => _error = '"$name" already exists');
      return;
    }
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const ValueKey('party-setting-name'),
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        inputFormatters: [LengthLimitingTextInputFormatter(30)],
        decoration: InputDecoration(
          labelText: 'Name',
          hintText: widget.hint,
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          key: const ValueKey('party-setting-save'),
          onPressed: _submit,
          child: Text(context.l10n.save),
        ),
      ],
    );
  }
}
