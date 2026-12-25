import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' show ClientException;

import '../../l10n/l10n.dart';
import '../../services/ai/ai_messages.dart';
import '../../services/api/api_client.dart';
import '../../services/cloud_service.dart';
import '../../theme/app_theme.dart';
import 'ai_notice.dart';

/// Storely Stocker reads photos and the first rows of files. It never saves.
abstract class Stocker {
  static const maxPhotos = 5;

  /// Makes the Stocker of one shop. Tests put their own here.
  static Stocker Function(String shopId) of = _StorelyStocker.new;

  /// How many reads are left today, or why nothing can be read now.
  Future<({int left, String? problem})> access();

  /// Whether the owner agrees to what is sent. Asked once for each account.
  Future<bool> agree(BuildContext context);

  /// Photos from the 'camera' or the 'gallery'. Empty when none was chosen.
  Future<List<Uint8List>> pick(String from);

  Future<Json> read(Json request);
}

const _usedUp = 'You have used all of today’s reads. Try again tomorrow.';

/// Known errors only. What a provider said is never shown.
String stockerProblem(Object error) {
  if (error is SocketException ||
      error is ClientException ||
      error is TimeoutException) {
    return 'No answer from Storely. Check your internet and try again.';
  }
  if (error is PlatformException) {
    return error.code == 'camera'
        ? 'Allow the camera for Storely in your phone’s settings, or choose from the gallery.'
        : 'This photo could not be opened. Try another one.';
  }
  return switch (error is ApiException ? error.code : null) {
    'ai_daily_limit' => _usedUp,
    'ai_capacity' =>
      'Storely AI has reached today’s limit for all shops. Try again tomorrow.',
    'ai_invalid_task' =>
      'This could not be used. For photos, take them again, one page in each photo.',
    'ai_throttled' ||
    'busy' ||
    'rate_limited' => 'Storely is busy. Try again in a minute.',
    _ => 'It could not be read, and it was not counted. Try again.',
  };
}

class _StorelyStocker implements Stocker {
  final String shopId;
  _StorelyStocker(this.shopId);

  AiClient? get _client {
    final api = CloudService.instance.accountApi;
    final actor = api?.user?.id;
    return api == null || actor == null ? null : AiClient(api, actor, shopId);
  }

  @override
  Future<({int left, String? problem})> access() async {
    final client = _client;
    if (client == null) {
      return (left: 0, problem: 'Sign in to use Storely Stocker.');
    }
    try {
      final left = (await client.access()).readsLeft;
      return (
        left: left ?? 0,
        problem: left == null
            ? 'Storely Stocker is not available now.'
            : left == 0
            ? _usedUp
            : null,
      );
    } catch (error) {
      return (left: 0, problem: stockerProblem(error));
    }
  }

  @override
  Future<bool> agree(BuildContext context) async {
    final actor = _client?.actor;
    return actor != null && await confirmStockerNotice(context, actor: actor);
  }

  @override
  Future<List<Uint8List>> pick(String from) async =>
      await const MethodChannel(
        'storely/ai/photo',
      ).invokeListMethod<Uint8List>(from) ??
      const [];

  @override
  Future<Json> read(Json request) async {
    final client = _client;
    if (client == null) throw const SocketException('Signed out');
    return client.stocker(request);
  }
}

/// "Add using AI": 'camera', 'gallery' or 'file'. A file may need no read, so
/// it can be chosen with none left.
Future<String?> showStockerSheet(
  BuildContext context,
  Stocker stocker, {
  required bool purchase,
}) => showAppOptionSheet<String>(
  context,
  title: 'Storely Stocker',
  builder: (_) => _StockerOptions(stocker: stocker, purchase: purchase),
);

class _StockerOptions extends StatefulWidget {
  final Stocker stocker;
  final bool purchase;
  const _StockerOptions({required this.stocker, required this.purchase});

  @override
  State<_StockerOptions> createState() => _StockerOptionsState();
}

class _StockerOptionsState extends State<_StockerOptions> {
  late final _access = widget.stocker.access();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final bill = widget.purchase;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FutureBuilder(
          future: _access,
          builder: (context, state) => Row(
            children: [
              const StorelyAiMark(size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  switch (state.data) {
                    null => l.stockerChecking,
                    (left: _, problem: final String problem) =>
                      '$problem ${l.stockerNoPhotos}',
                    (:final left, problem: _) => l.stockerReadsLeft(left),
                  },
                  key: const ValueKey('stocker-reads-left'),
                  style: AppText.subheadline.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final (id, icon, title, subtitle) in [
          (
            'camera',
            Icons.photo_camera_outlined,
            l.stockerTakePhoto,
            bill ? l.stockerBillPhotoHint : l.stockerListPhotoHint,
          ),
          (
            'gallery',
            Icons.photo_library_outlined,
            l.stockerChoosePhotos,
            bill ? l.stockerBillPhotoHint : l.stockerListPhotoHint,
          ),
          (
            'file',
            Icons.upload_file_outlined,
            l.stockerFile,
            bill ? l.stockerBillFileHint : l.stockerListFileHint,
          ),
        ])
          AppSheetOption(
            key: ValueKey('stocker-$id'),
            leading: AppOptionIcon(icon),
            title: title,
            subtitle: subtitle,
            onTap: () => Navigator.pop(context, id),
          ),
      ],
    );
  }
}
