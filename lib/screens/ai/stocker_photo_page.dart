import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../services/ai/bill_photo.dart';
import '../../services/ai/stocker.dart';
import '../../theme/app_theme.dart';
import 'stocker.dart';

/// What Stocker read from photos. One of [bill] and [items] is set.
typedef StockerPhotosRead = ({
  BillPhotoReading? bill,
  ItemListReading? items,
  String photosKey,
});

/// Has photos of a supplier bill or of an item list read. Null when the owner
/// left, or after telling them why it cannot be done now.
Future<StockerPhotosRead?> readStockerPhotos(
  BuildContext context,
  Stocker stocker, {
  required bool bill,
  required String from,
}) async {
  final access = await stocker.access();
  if (!context.mounted) return null;
  if (access.problem case final problem?) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(problem)));
    return null;
  }
  if (!await stocker.agree(context) || !context.mounted) return null;
  return Navigator.of(context).push<StockerPhotosRead>(
    MaterialPageRoute(
      builder: (_) => StockerPhotoPage(
        stocker: stocker,
        bill: bill,
        from: from,
        readsLeft: access.left,
      ),
    ),
  );
}

/// One to five photos of one bill or list. Pops with what was read.
class StockerPhotoPage extends StatefulWidget {
  final Stocker stocker;

  /// A supplier bill. False: a list of the shop's own items.
  final bool bill;

  /// Opened at once: the 'camera' or the 'gallery'.
  final String from;
  final int readsLeft;
  const StockerPhotoPage({
    super.key,
    required this.stocker,
    required this.bill,
    required this.from,
    required this.readsLeft,
  });

  @override
  State<StockerPhotoPage> createState() => _StockerPhotoPageState();
}

class _StockerPhotoPageState extends State<StockerPhotoPage> {
  final _photos = <Uint8List>[];
  bool _picking = false;
  String? _problem;

  /// Kept while the photos are the same, so a lost answer is not counted twice.
  String? _key;

  /// The read being waited for. Stop leaves it, and its answer is ignored.
  Object? _reading;

  String get _thing => widget.bill ? 'bill' : 'list';

  @override
  void initState() {
    super.initState();
    _pick(widget.from);
  }

  Future<void> _pick(String from) async {
    if (_picking) return;
    setState(() {
      _picking = true;
      _problem = null;
    });
    String? problem;
    var picked = const <Uint8List>[];
    try {
      picked = await widget.stocker.pick(from);
    } catch (error) {
      problem = stockerProblem(error);
    }
    if (!mounted) return;
    final room = Stocker.maxPhotos - _photos.length;
    setState(() {
      _picking = false;
      if (picked.isNotEmpty) _key = null;
      _photos.addAll(picked.take(room));
      _problem = picked.length > room
          ? 'Use up to ${Stocker.maxPhotos} photos for one $_thing.'
          : problem;
    });
  }

  Future<void> _read() async {
    final run = Object();
    setState(() {
      _reading = run;
      _problem = null;
    });
    String? problem;
    try {
      final photos = List.of(_photos);
      final json = await widget.stocker.read(
        stockerPhotos(
          _key ??= const Uuid().v4(),
          bill: widget.bill,
          photos: photos,
        ),
      );
      if (!mounted || _reading != run) return;
      final bill = widget.bill ? BillPhotoReading.fromJson(json) : null;
      final items = widget.bill ? null : ItemListReading.fromJson(json);
      if (bill?.bill != null || (items?.items.isNotEmpty ?? false)) {
        Navigator.pop<StockerPhotosRead>(context, (
          bill: bill,
          items: items,
          photosKey: photosKey(photos),
        ));
        return;
      }
      problem = widget.bill
          ? 'This does not look like a supplier bill, so it was not counted. Take a clear photo of the whole bill.'
          : items!.isBill
          ? 'This is a supplier bill, so nothing was added and it was not counted. Add it in New purchase, from Store → Purchases.'
          : 'This does not look like a list of items, so it was not counted. Take a clear photo of the whole list.';
    } catch (error) {
      problem = stockerProblem(error);
    }
    if (!mounted || _reading != run) return;
    setState(() {
      _reading = null;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final reading = _reading != null;
    final muted = AppText.body.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    final full = _photos.length >= Stocker.maxPhotos;
    final left = widget.readsLeft;
    return PopScope(
      canPop: !reading,
      onPopInvokedWithResult: (did, _) {
        if (!did) setState(() => _reading = null);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.bill ? 'Read a supplier bill' : 'Read an item list',
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              'Take one $_thing at a time. Lay it flat, in good light, with all four corners in the photo. Use one photo for each page.',
              style: muted,
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_photos.isNotEmpty)
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final (i, photo) in _photos.indexed)
                    _Page(
                      number: i + 1,
                      photo: photo,
                      onRemove: reading
                          ? null
                          : () => setState(() {
                              _photos.removeAt(i);
                              _key = null;
                            }),
                    ),
                ],
              ),
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton.icon(
              onPressed: reading || _picking || full
                  ? null
                  : () => _pick('camera'),
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(_photos.isEmpty ? 'Take a photo' : 'Add a page'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: reading || _picking || full
                  ? null
                  : () => _pick('gallery'),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Choose photos'),
            ),
            if (_problem case final problem?) ...[
              const SizedBox(height: AppSpacing.lg),
              Text(
                problem,
                key: const ValueKey('stocker-problem'),
                style: AppText.body.copyWith(
                  color: AppColors.dangerOf(context),
                ),
              ),
            ],
            if (reading) ...[
              const SizedBox(height: AppSpacing.xl),
              const LinearProgressIndicator(),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Storely Stocker is reading the $_thing. A long one can take a minute.',
                style: muted,
              ),
            ],
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!reading)
                  Text(
                    '$left ${left == 1 ? 'read' : 'reads'} left today',
                    textAlign: TextAlign.center,
                    style: AppText.footnote.copyWith(
                      color: AppColors.secondaryLabelOf(context),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                reading
                    ? OutlinedButton(
                        onPressed: () => setState(() => _reading = null),
                        child: const Text('Stop'),
                      )
                    : FilledButton(
                        onPressed: _photos.isEmpty || _picking ? null : _read,
                        child: Text('Read $_thing'),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  final int number;
  final Uint8List photo;
  final VoidCallback? onRemove;
  const _Page({required this.number, required this.photo, this.onRemove});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 104,
    height: 140,
    child: Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: AppRadius.mdRadius,
          child: Image.memory(
            photo,
            fit: BoxFit.cover,
            cacheWidth: 312,
            semanticLabel: 'Page $number',
            errorBuilder: (_, _, _) => ColoredBox(
              color: AppColors.surfaceOf(context),
              child: const Icon(Icons.image_outlined),
            ),
          ),
        ),
        if (onRemove != null)
          Align(
            alignment: Alignment.topRight,
            child: IconButton.filled(
              tooltip: 'Remove page $number',
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded, size: 18),
            ),
          ),
      ],
    ),
  );
}
