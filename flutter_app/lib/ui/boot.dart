// What a connected build shows until the server's catalogue is in: the logo, a rolling tyre, and a way to retry.
import 'dart:async';
import 'package:flutter/material.dart';
import '../core/live.dart';
import '../core/store.dart';
import '../data/api.dart';
import '../core/i18n.dart';
import 'art.dart';
import 'kit.dart';
import 'logo.dart';
import 'theme.dart';

class Boot extends StatefulWidget {
  final Widget app;
  const Boot({super.key, required this.app});
  @override
  State<Boot> createState() => _BootState();
}

class _BootState extends State<Boot> {
  bool failed = false;
  late final Timer _tick;
  late final AppLifecycleListener _life;

  @override
  void initState() {
    super.initState();
    _load();
    _tick = Timer.periodic(const Duration(seconds: 12), (_) {
      if (Remote.ready) Remote.poll();
    });
    _life = AppLifecycleListener(onResume: () {
      if (Remote.ready) Remote.sync().catchError((_) {});
    });
  }

  @override
  void dispose() {
    _tick.cancel();
    _life.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => failed = false);
    try {
      await Remote.catalogue();
      store.prune();
      Api.onSignedOut = Remote.clear;
      if (Api.signedIn) {
        Remote.sync().catchError((_) {});
      } else if (store.user != null) {
        Remote.clear();
      }
    } catch (e) {
      debugPrint('Catalogue did not load: $e');
      failed = true;
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Remote.ready
      ? widget.app
      : MaterialApp(
          theme: theme(), debugShowCheckedModeBanner: false,
          home: Scaffold(
              backgroundColor: C.maroon,
              body: Center(
                  child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Logo(h: 56, ink: C.butter, tyre: C.rubber),
                        const SizedBox(height: 28),
                        if (failed) ...[
                          Text(t('Cannot reach Tyre It. Check your internet and try again.'), textAlign: TextAlign.center, style: ts(18, w: 700, c: C.butter)),
                          const SizedBox(height: 18),
                          Btn(t('Try again'), kind: Kind.cream, onTap: _load),
                        ] else
                          const ColorFiltered(colorFilter: brighter, child: Rolling()),
                      ])))));
}
