part of '../bills_screen.dart';

// Bill dialogs own their TextEditingControllers so the controllers are
// disposed with the dialog itself, after its exit animation. Disposing them
// right after `await showDialog` returns (while the route is still animating
// out) makes the closing TextField touch a disposed controller.

class _TransactionIdDialog extends StatefulWidget {
  const _TransactionIdDialog();

  @override
  State<_TransactionIdDialog> createState() => _TransactionIdDialogState();
}

class _TransactionIdDialogState extends State<_TransactionIdDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.transactionId),
      content: TextField(
        controller: _ctrl,
        textCapitalization: TextCapitalization.characters,
        decoration: InputDecoration(
          labelText: l10n.txnIdOptional,
          prefixIcon: const Icon(Icons.receipt_long_outlined),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.skip),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ctrl.text),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
