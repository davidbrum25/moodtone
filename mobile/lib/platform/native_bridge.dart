import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/models.dart';

/// Incoming native intent or deep link forwarded from the host OS.
class NativeIncomingEvent {
  /// Event kind: `'sharedImage'`, `'sharedText'`, or `'deepLink'`.
  final String type;
  final String value;

  const NativeIncomingEvent({required this.type, required this.value});

  @override
  String toString() => 'NativeIncomingEvent(type: $type, value: $value)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NativeIncomingEvent &&
          runtimeType == other.runtimeType &&
          type == other.type &&
          value == other.value;

  @override
  int get hashCode => Object.hash(type, value);
}

/// Platform channel bridge for Android home widget sync, incoming intents,
/// and subtle Arena & Silicio haptic cues.
class NativeBridge {
  NativeBridge._();

  static final NativeBridge instance = NativeBridge._();

  static const MethodChannel _methodChannel =
      MethodChannel('ar.brusan.moodtone/native');
  static const EventChannel _eventChannel =
      EventChannel('ar.brusan.moodtone/events');

  bool hapticsEnabled = true;

  bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Stream<NativeIncomingEvent>? _cachedIncomingEvents;

  /// Pushes the active palette to the Android home screen widget.
  Future<void> syncHomeWidget(PaletteModel palette) async {
    if (!isAndroid) return;
    try {
      await _methodChannel.invokeMethod<void>(
        'updateWidget',
        jsonEncode(palette.toJson()),
      );
    } on MissingPluginException {
      // Safe no-op in widget tests or platforms without the native handler.
    } on PlatformException {
      // Ignore native sync failures so editing flows are never interrupted.
    }
  }

  /// Syncs the palette and asks the Android launcher to pin the widget.
  Future<bool> requestPinHomeWidget(PaletteModel palette) async {
    if (!isAndroid) return false;
    try {
      final result = await _methodChannel.invokeMethod<bool>(
        'requestPinWidget',
        jsonEncode(palette.toJson()),
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Reads and consumes any cold-start share/deep-link intent on Android.
  Future<NativeIncomingEvent?> getInitialIntent() async {
    if (!isAndroid) return null;
    try {
      final raw = await _methodChannel.invokeMethod<dynamic>(
        'getInitialIntent',
      );
      return _parseEvent(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Broadcast stream of warm-start share/deep-link intents delivered live.
  Stream<NativeIncomingEvent> get incomingEvents {
    if (!isAndroid) {
      return const Stream<NativeIncomingEvent>.empty();
    }
    return _cachedIncomingEvents ??= _eventChannel
        .receiveBroadcastStream()
        .map(_parseEvent)
        .where((event) => event != null)
        .cast<NativeIncomingEvent>()
        .handleError((Object _) {
          // Swallow MissingPluginException / PlatformException on non-Android hosts.
        });
  }

  NativeIncomingEvent? _parseEvent(dynamic raw) {
    if (raw is! Map) return null;
    final type = raw['type'];
    final value = raw['value'];
    if (type is! String || value is! String || value.isEmpty) return null;
    if (type != 'sharedImage' && type != 'sharedText' && type != 'deepLink') {
      return null;
    }
    return NativeIncomingEvent(type: type, value: value);
  }

  Future<void> hapticLight() async {
    if (!hapticsEnabled) return;
    try {
      await HapticFeedback.lightImpact();
    } on MissingPluginException {
      // Safe no-op in tests.
    } on PlatformException {
      // Ignore devices without haptic feedback support.
    }
  }

  Future<void> hapticMedium() async {
    if (!hapticsEnabled) return;
    try {
      await HapticFeedback.mediumImpact();
    } on MissingPluginException {
      // Safe no-op in tests.
    } on PlatformException {
      // Ignore devices without haptic feedback support.
    }
  }

  Future<void> hapticSuccess() async {
    if (!hapticsEnabled) return;
    try {
      await HapticFeedback.selectionClick();
    } on MissingPluginException {
      // Safe no-op in tests.
    } on PlatformException {
      // Ignore devices without haptic feedback support.
    }
  }
}
