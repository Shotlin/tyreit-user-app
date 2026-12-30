import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'store.dart';

/// True when the customer asked their phone (or our demo panel) for less motion.
bool calm() => store.bench.calm || WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;

/// Everything the hand and ear feel. Sound can be switched off in Account.
class Feel {
  static final _pool = <String, AudioPlayer>{};
  static final _last = <String, int>{};

  /// Browsers only allow sound after the first touch.
  static bool ready = false;

  /// Widget tests have no sound card.
  static bool mute = false;
  static Future<void> play(String n, [double vol = .4]) async {
    if (!store.sound || !ready || mute) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - (_last[n] ?? 0) < 45) return;
    _last[n] = now;
    try {
      final p = _pool[n] ??= AudioPlayer(playerId: n)..setReleaseMode(ReleaseMode.stop);
      await p.stop();
      await p.play(AssetSource('sfx/$n.wav'), volume: vol, mode: kIsWeb ? PlayerMode.mediaPlayer : PlayerMode.lowLatency);
    } catch (_) {/* a missing sound never blocks a tap */}
  }

  static void tick() {
    HapticFeedback.selectionClick();
    play('tick', .22);
  }

  static void pop() {
    HapticFeedback.lightImpact();
    play('pop', .3);
  }

  static void bolt() {
    HapticFeedback.mediumImpact();
    Timer(const Duration(milliseconds: 60), HapticFeedback.lightImpact);
    play('wrench', .3);
  }

  static void thud() {
    HapticFeedback.heavyImpact();
    play('thud', .45);
  }

  static void no() {
    HapticFeedback.heavyImpact();
    Timer(const Duration(milliseconds: 90), HapticFeedback.heavyImpact);
  }

  static void done() {
    HapticFeedback.mediumImpact();
    play('done', .45);
  }
}
