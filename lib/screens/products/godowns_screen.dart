part of '../products_screen.dart';

/// Lists the shop's godowns: add, rename, make default, delete (empty ones).
class GodownsScreen extends StatefulWidget {
  const GodownsScreen({super.key});

  @override
  State<GodownsScreen> createState() => _GodownsScreenState();
}

class _GodownsScreenState extends State<GodownsScreen> {
  List<Godown> _godowns = const [];
  bool _loading = true;
  Object? _loadError;

  bool get _canEdit =>
      DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _retry() {
    setState(() => _loading = true);
    return _load();
  }

  Future<void> _load() async {
    try {
      final godowns = await DatabaseHelper.instance.getGodowns();
      if (!mounted) return;
      setState(() {
        _godowns = godowns;
        _loadError = null;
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

  /// Runs [change], then reloads; failures show as a snackbar.
  Future<void> _apply(Future<void> Function() change) async {
    try {
      await change();
    } catch (error) {
      if (!mounted) return;
      _showSnack(friendlyError(error));
      return;
    }
    await _load();
  }

  Future<void> _add() async {
    final name = await _askName(title: 'Add godown');
    if (name == null) return;
    await _apply(() => DatabaseHelper.instance.addGodown(name));
  }

  Future<void> _rename(Godown godown) async {
    final name = await _askName(title: 'Rename godown', initial: godown.name);
    if (name == null || name == godown.name) return;
    await _apply(() => DatabaseHelper.instance.renameGodown(godown.uuid, name));
  }

  Future<void> _delete(Godown godown) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete godown?'),
        content: Text('"${godown.name}" must have no stock left.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: StorelyTheme.destructiveButton(context),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _apply(() => DatabaseHelper.instance.deleteGodown(godown.uuid));
  }

  Future<String?> _askName({required String title, String? initial}) {
    return showDialog<String>(
      context: context,
      builder: (_) => _GodownNameDialog(title: title, initial: initial),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceOf(context),
      appBar: AppBar(title: const Text('Godowns')),
      body: _loading
          ? const AppSkeletonList()
          : _loadError != null
          ? AppErrorState(error: _loadError, onRetry: _retry)
          : ListView.separated(
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: _godowns.length + 1,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (_, index) => index == 0
                  ? const _GodownsIntro()
                  : _GodownRow(
                      godown: _godowns[index - 1],
                      canEdit: _canEdit,
                      onRename: () => _rename(_godowns[index - 1]),
                      onMakeDefault: () => _apply(
                        () => DatabaseHelper.instance.setDefaultGodown(
                          _godowns[index - 1].uuid,
                        ),
                      ),
                      onDelete: () => _delete(_godowns[index - 1]),
                    ),
            ),
      floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
      floatingActionButton: _canEdit
          ? FloatingActionButton.extended(
              key: const ValueKey('godown-add'),
              onPressed: _add,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add godown'),
            )
          : null,
    );
  }
}

class _GodownsIntro extends StatelessWidget {
  const _GodownsIntro();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Text(
        'Stock is tracked per godown. Sales, purchases and imports use the '
        'default godown; move stock between godowns from an item.',
        style: AppText.caption.copyWith(
          color: AppColors.secondaryLabelOf(context),
        ),
      ),
    );
  }
}

class _GodownRow extends StatelessWidget {
  final Godown godown;
  final bool canEdit;
  final VoidCallback onRename;
  final VoidCallback onMakeDefault;
  final VoidCallback onDelete;

  const _GodownRow({
    required this.godown,
    required this.canEdit,
    required this.onRename,
    required this.onMakeDefault,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.xs,
      ),
      leading: Icon(Icons.warehouse_outlined, color: AppColors.tintOf(context)),
      title: Text(godown.name, style: AppText.body),
      subtitle: godown.isDefault
          ? Text(
              'Default · sales and purchases use this',
              style: AppText.caption.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            )
          : null,
      trailing: canEdit
          ? PopupMenuButton<VoidCallback>(
              tooltip: context.l10n.more,
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(value: onRename, child: const Text('Rename')),
                if (!godown.isDefault) ...[
                  PopupMenuItem(
                    value: onMakeDefault,
                    child: const Text('Make default'),
                  ),
                  PopupMenuItem(
                    value: onDelete,
                    child: Text(
                      context.l10n.delete,
                      style: TextStyle(color: AppColors.dangerOf(context)),
                    ),
                  ),
                ],
              ],
            )
          : null,
    );
  }
}

class _GodownNameDialog extends StatefulWidget {
  final String title;
  final String? initial;

  const _GodownNameDialog({required this.title, this.initial});

  @override
  State<_GodownNameDialog> createState() => _GodownNameDialogState();
}

class _GodownNameDialogState extends State<_GodownNameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _controller.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter a name');
      return;
    }
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const ValueKey('godown-name'),
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: 'Godown name',
          hintText: 'Ex: Back store',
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
          key: const ValueKey('godown-name-save'),
          onPressed: _submit,
          child: Text(context.l10n.save),
        ),
      ],
    );
  }
}
