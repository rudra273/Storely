import 'package:flutter/foundation.dart';

/// Storely AI is on in debug builds. A Play release hides it and does not ask
/// for the microphone unless it is built with `STORELY_AI=true`
/// (see docs/release.md).
const storelyAiEnabled = bool.fromEnvironment(
  'STORELY_AI',
  defaultValue: !kReleaseMode,
);
