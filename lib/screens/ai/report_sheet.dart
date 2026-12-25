import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';
import '../../services/ai/ai_messages.dart';
import '../../services/api/api_client.dart';
import '../../theme/app_theme.dart';

/// Lets the merchant tell the Storely team about a bad answer. Nothing leaves
/// the phone before Send report; [send] does the sending and throws when it
/// fails.
Future<void> showReportSheet(
  BuildContext context, {
  required Future<void> Function(ReportReason reason, String note) send,
}) => showAppOptionSheet<void>(
  context,
  title: context.l10n.aiReportTitle,
  builder: (_) => _ReportForm(send),
);

class _ReportForm extends StatefulWidget {
  final Future<void> Function(ReportReason reason, String note) send;
  const _ReportForm(this.send);

  @override
  State<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<_ReportForm> {
  final _note = TextEditingController();
  ReportReason _reason = ReportReason.wrong;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });
    String? error;
    try {
      await widget.send(_reason, _note.text);
    } catch (e) {
      error = e is ApiException && e.status == 429
          ? l.aiReportLimit
          : l.aiReportFailed;
    }
    // The sheet can be swiped away while the report is on its way.
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) {
      if (error != null && messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(error)));
      }
      return;
    }
    if (error == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _sending = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final error = _error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RadioGroup<ReportReason>(
          groupValue: _reason,
          onChanged: (reason) {
            if (reason != null) setState(() => _reason = reason);
          },
          child: Column(
            children: [
              for (final reason in ReportReason.values)
                RadioListTile<ReportReason>(
                  value: reason,
                  enabled: !_sending,
                  contentPadding: EdgeInsets.zero,
                  title: Text(switch (reason) {
                    ReportReason.wrong => l.aiReportWrong,
                    ReportReason.offensive => l.aiReportOffensive,
                    ReportReason.other => l.aiReportOther,
                  }, style: AppText.body),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l.aiReportNote,
          style: AppText.label.copyWith(color: AppColors.labelOf(context)),
        ),
        const SizedBox(height: AppSpacing.xs),
        Semantics(
          label: l.aiReportNote,
          child: TextField(
            key: const ValueKey('ai-report-note'),
            controller: _note,
            enabled: !_sending,
            minLines: 2,
            maxLines: 4,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [
              // The server counts code points, not letters as they look.
              TextInputFormatter.withFunction((_, next) {
                final cut = cutReportText(next.text, AiClient.maxReportNote);
                return cut == next.text
                    ? next
                    : TextEditingValue(
                        text: cut,
                        selection: TextSelection.collapsed(offset: cut.length),
                      );
              }),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          l.aiReportSent,
          style: AppText.footnote.copyWith(
            color: AppColors.secondaryLabelOf(context),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: AppSpacing.md),
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: AppText.callout.copyWith(
                color: AppColors.dangerOf(context),
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          key: const ValueKey('ai-report-send'),
          onPressed: _sending ? null : _send,
          child: _sending
              ? SizedBox.square(
                  dimension: AppSpacing.xl,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    semanticsLabel: l.aiReportSend,
                  ),
                )
              : Text(l.aiReportSend, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}
