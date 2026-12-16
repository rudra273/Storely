import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/l10n/app_localizations.dart';
import 'package:storely/l10n/app_localizations_en.dart';
import 'package:storely/screens/onboarding/google_link_sheet.dart';
import 'package:storely/screens/shared/api_error_text.dart';
import 'package:storely/services/api/api_client.dart';
import 'package:storely/services/auth/google_auth.dart';

final l10n = AppLocalizationsEn();

/// Opens the sheet from a button, like the login screen does, and records
/// what it returned.
class _Host extends StatefulWidget {
  final Future<void> Function() sendCode;
  final Future<void> Function(String code) submit;
  final void Function(bool linked) onDone;

  const _Host({
    required this.sendCode,
    required this.submit,
    required this.onDone,
  });

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () async {
          final linked = await showGoogleLinkSheet(
            context,
            email: 'owner@shop.in',
            sendCode: widget.sendCode,
            submit: widget.submit,
          );
          widget.onDone(linked);
        },
        child: const Text('open'),
      ),
    ),
  );
}

Future<void> _open(
  WidgetTester tester, {
  required Future<void> Function() sendCode,
  required Future<void> Function(String code) submit,
  required void Function(bool linked) onDone,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: _Host(sendCode: sendCode, submit: submit, onDone: onDone),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

ApiException _api(int status, String code) =>
    ApiException(status, code, 'server text');

void main() {
  testWidgets('sends the code on open, then links with the typed code', (
    tester,
  ) async {
    var sent = 0;
    final submitted = <String>[];
    bool? result;
    await _open(
      tester,
      sendCode: () async => sent++,
      submit: (code) async => submitted.add(code),
      onDone: (linked) => result = linked,
    );

    expect(sent, 1);
    expect(find.textContaining('owner@shop.in'), findsOneWidget);
    expect(find.text(l10n.googleLinkCodeSent), findsOneWidget);

    // Too short: no request.
    await tester.enterText(
      find.byKey(const ValueKey('google-link-code')),
      '12',
    );
    await tester.tap(find.byKey(const ValueKey('google-link-confirm')));
    await tester.pumpAndSettle();
    expect(submitted, isEmpty);
    expect(find.text(l10n.googleLinkCodeHint), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('google-link-code')),
      '123456',
    );
    await tester.tap(find.byKey(const ValueKey('google-link-confirm')));
    await tester.pumpAndSettle();
    expect(submitted, ['123456']);
    expect(result, isTrue);
    expect(find.byType(GoogleLinkSheet), findsNothing);
  });

  testWidgets('a wrong code keeps the sheet open with a clear message', (
    tester,
  ) async {
    final answers = <Object?>[_api(400, 'invalid_code'), null];
    bool? result;
    await _open(
      tester,
      sendCode: () async {},
      submit: (_) async {
        final next = answers.removeAt(0);
        if (next != null) throw next;
      },
      onDone: (linked) => result = linked,
    );

    await tester.enterText(
      find.byKey(const ValueKey('google-link-code')),
      '000000',
    );
    await tester.tap(find.byKey(const ValueKey('google-link-confirm')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.apiErrorInvalidCode), findsOneWidget);
    expect(result, isNull);

    await tester.enterText(
      find.byKey(const ValueKey('google-link-code')),
      '123456',
    );
    await tester.tap(find.byKey(const ValueKey('google-link-confirm')));
    await tester.pumpAndSettle();
    expect(result, isTrue);
  });

  testWidgets('too many wrong codes and a busy server are explained', (
    tester,
  ) async {
    var sends = 0;
    await _open(
      tester,
      sendCode: () async {
        sends++;
        throw _api(503, 'busy');
      },
      submit: (_) async => throw _api(429, 'code_locked'),
      onDone: (_) {},
    );
    expect(find.text(l10n.apiErrorBusy), findsOneWidget);
    expect(sends, 1); // not retried on its own

    await tester.pump(const Duration(seconds: 30));
    expect(sends, 1);

    await tester.enterText(
      find.byKey(const ValueKey('google-link-code')),
      '123456',
    );
    await tester.tap(find.byKey(const ValueKey('google-link-confirm')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.apiErrorCodeLocked), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('google-link-resend')));
    await tester.pumpAndSettle();
    expect(sends, 2);
  });

  testWidgets('backing out of Google leaves the sheet as it was', (
    tester,
  ) async {
    bool? result;
    await _open(
      tester,
      sendCode: () async {},
      submit: (_) async => throw const GoogleAuthCancelled(),
      onDone: (linked) => result = linked,
    );
    await tester.enterText(
      find.byKey(const ValueKey('google-link-code')),
      '123456',
    );
    await tester.tap(find.byKey(const ValueKey('google-link-confirm')));
    await tester.pumpAndSettle();
    expect(find.byType(GoogleLinkSheet), findsOneWidget);
    expect(result, isNull);

    await tester.tap(find.byKey(const ValueKey('google-link-cancel')));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  group('apiErrorText', () {
    test('maps the security answers to clear messages', () {
      expect(apiErrorText(l10n, _api(503, 'busy')), l10n.apiErrorBusy);
      expect(
        apiErrorText(l10n, _api(429, 'code_locked')),
        l10n.apiErrorCodeLocked,
      );
      expect(
        apiErrorText(l10n, _api(413, 'body_too_large')),
        l10n.apiErrorTooLarge,
      );
      expect(
        apiErrorText(l10n, _api(429, 'rate_limited')),
        l10n.apiErrorRateLimited,
      );
      expect(apiErrorText(l10n, _api(401, 'invalid_google_token')), isNull);
      expect(apiErrorText(l10n, StateError('x')), isNull);
    });
  });
}
