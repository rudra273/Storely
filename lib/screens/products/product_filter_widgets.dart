part of '../products_screen.dart';

class _AddOptionDialog extends StatefulWidget {
  final String label;

  const _AddOptionDialog({required this.label});

  @override
  State<_AddOptionDialog> createState() => _AddOptionDialogState();
}

class _AddOptionDialogState extends State<_AddOptionDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _normaliseOptionName(_controller.text);
    if (text == null) return;
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Add ${widget.label}'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(labelText: '${widget.label} name'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.accentOf(context),
            foregroundColor: AppColors.onAccentOf(context),
          ),
          child: const Text('Add'),
        ),
      ],
    );
  }
}

class _ActiveFilterChip extends StatelessWidget {
  final String label;
  final VoidCallback onDeleted;
  final bool isClearAction;

  const _ActiveFilterChip({
    required this.label,
    required this.onDeleted,
    this.isClearAction = false,
  });

  @override
  Widget build(BuildContext context) {
    return InputChip(
      label: Text(
        label,
        overflow: TextOverflow.ellipsis,
        style: AppText.footnote.copyWith(
          color: isClearAction
              ? AppColors.secondaryLabelOf(context)
              : AppColors.onAccentSoftOf(context),
          fontWeight: FontWeight.w600,
        ),
      ),
      deleteIcon: Icon(
        isClearAction ? Icons.filter_alt_off_rounded : Icons.close_rounded,
        size: 16,
      ),
      onDeleted: onDeleted,
      backgroundColor: isClearAction
          ? AppColors.fillOf(context)
          : AppColors.accentSoftOf(context),
      side: BorderSide.none,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

class _FilterSheetSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<String> options;
  final Set<String> selected;
  final String emptyText;
  final void Function(String value, bool selected) onChanged;

  const _FilterSheetSection({
    required this.title,
    required this.icon,
    required this.options,
    required this.selected,
    required this.emptyText,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        border: Border.all(color: AppColors.cardBorderOf(context)),
        borderRadius: AppRadius.lgRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.tintOf(context)),
              const SizedBox(width: AppSpacing.sm),
              Text(title, style: AppText.headline),
            ],
          ),
          const SizedBox(height: 10),
          if (options.isEmpty)
            Text(
              emptyText,
              style: AppText.subheadline.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 164),
              child: Scrollbar(
                thumbVisibility: options.length > 8,
                child: SingleChildScrollView(
                  primary: false,
                  padding: const EdgeInsets.only(right: 4),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: options
                        .map(
                          (option) => FilterChip(
                            label: Text(
                              option,
                              overflow: TextOverflow.ellipsis,
                            ),
                            selected: selected.contains(option),
                            onSelected: (value) => onChanged(option, value),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PurchaseDateFilterTile extends StatelessWidget {
  final DateTime? date;
  final VoidCallback onPick;
  final VoidCallback? onClear;

  const _PurchaseDateFilterTile({
    required this.date,
    required this.onPick,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        border: Border.all(color: AppColors.cardBorderOf(context)),
        borderRadius: AppRadius.lgRadius,
      ),
      child: Row(
        children: [
          Icon(
            Icons.event_outlined,
            size: 20,
            color: AppColors.tintOf(context),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Purchase Date', style: AppText.headline),
                const SizedBox(height: 2),
                Text(
                  date == null ? 'Any date' : _formatFullDate(date!),
                  overflow: TextOverflow.ellipsis,
                  style: AppText.subheadline.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
              ],
            ),
          ),
          if (onClear != null)
            IconButton(
              onPressed: onClear,
              tooltip: 'Clear date',
              icon: const Icon(Icons.close_rounded),
            ),
          OutlinedButton(
            onPressed: onPick,
            child: Text(date == null ? 'Choose' : 'Change'),
          ),
        ],
      ),
    );
  }
}

/// Full-page staging screen for a purchase batch: add/import many products
/// against one supplier+date, then commit them all on Confirm.

/// Horizontally scrolling row of filter pills under the Items app bar.
class _ItemsFilterBar extends StatelessWidget {
  final List<Widget> children;

  const _ItemsFilterBar({required this.children});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        border: Border(
          bottom: BorderSide(color: AppColors.separatorOf(context), width: 0.5),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// Rounded filter pill; cream when [active].
class _FilterPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool active;
  final VoidCallback onTap;

  const _FilterPill({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
    this.icon,
    this.trailingIcon,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = active
        ? AppColors.onAccentSoftOf(context)
        : AppColors.labelOf(context);
    return Material(
      color: active
          ? AppColors.accentSoftOf(context)
          : AppColors.fillOf(context),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm + 2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  active ? Icons.check_rounded : icon,
                  size: 16,
                  color: foreground,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 160),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: AppSpacing.xs + 2),
                Icon(trailingIcon, size: 18, color: foreground),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetSectionLabel extends StatelessWidget {
  final String text;

  const _SheetSectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        text,
        style: AppText.label.copyWith(
          color: AppColors.secondaryLabelOf(context),
        ),
      ),
    );
  }
}

class _SheetOptionTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SheetOptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      title: Text(
        label,
        style: AppText.body.copyWith(
          color: AppColors.labelOf(context),
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      trailing: selected
          ? Icon(Icons.check_rounded, color: AppColors.tintOf(context))
          : null,
      onTap: onTap,
    );
  }
}

/// The Items screen's single bottom action area: Create New Item (primary)
/// and Bulk Action (secondary). There is no second "add" button anywhere.
class _ItemsBottomActions extends StatelessWidget {
  final VoidCallback onCreate;
  final VoidCallback onBulkAction;

  const _ItemsBottomActions({
    required this.onCreate,
    required this.onBulkAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: TestKeys.tag(
              TestKeys.addProductBtn,
              FilledButton.icon(
                key: const ValueKey('items-create-new'),
                onPressed: onCreate,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                  elevation: 3,
                  shadowColor: Colors.black26,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  textStyle: AppText.headline,
                ),
                icon: const Icon(Icons.add_circle_rounded, size: 20),
                label: const Text(
                  'Create New Item',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              label: 'Create New Item',
              button: true,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              key: const ValueKey('items-bulk-action'),
              onPressed: onBulkAction,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.surfaceElevatedOf(context),
                foregroundColor: AppColors.labelOf(context),
                minimumSize: const Size.fromHeight(52),
                shape: StadiumBorder(
                  side: BorderSide(color: AppColors.separatorOf(context)),
                ),
                elevation: 3,
                shadowColor: Colors.black26,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                textStyle: AppText.headline,
              ),
              icon: const Icon(Icons.drive_folder_upload_outlined, size: 20),
              label: const Text(
                'Bulk Action',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
