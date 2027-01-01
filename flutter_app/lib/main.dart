import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'core/feel.dart';
import 'core/store.dart';
import 'data/api.dart';
import 'data/config.dart';
import 'router.dart';
import 'screens/account.dart';
import 'ui/art.dart';
import 'ui/boot.dart';
import 'ui/logo.dart';
import 'ui/side.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent, statusBarIconBrightness: Brightness.dark, systemNavigationBarColor: C.maroon, systemNavigationBarIconBrightness: Brightness.light));
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // The website's address follows every page, so refresh, back and shared links work.
  GoRouter.optionURLReflectsImperativeAPIs = true;
  await store.load();
  await Art.load(logoTyre);
  if (kIsWeb && Uri.base.queryParameters['sem'] == '1') SemanticsBinding.instance.ensureSemantics();
  PaintingBinding.instance.imageCache.maximumSizeBytes = 90 << 20;
  if (online) await Api.load();
  runApp(online ? const Boot(app: TyreIt()) : const TyreIt());
}

class TyreIt extends StatefulWidget {
  const TyreIt({super.key});
  @override
  State<TyreIt> createState() => _TyreItState();
}

class _TyreItState extends State<TyreIt> {
  final GoRouter router = makeRouter();
  bool intro = !(kIsWeb && Uri.base.queryParameters['sem'] == '1');

  /// A browser may hand us the keyboard before the first page has a size. Nothing takes it until then.
  bool laid = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? setState(() => laid = true) : null);
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Tyre It', theme: theme(), routerConfig: router, debugShowCheckedModeBanner: false,
        builder: (c, k) => Listener(
            onPointerDown: (_) => Feel.ready = true, behavior: HitTestBehavior.translucent,
            // Pages rebuild themselves when the language changes.
            child: ListenableBuilder(listenable: store, builder: (c, _) => MediaQuery.withClampedTextScaling(minScaleFactor: 1, maxScaleFactor: 1.25, child: Stack(children: [KeyedSubtree(key: ValueKey('${store.lang}${store.bench.calm}'), child: ExcludeFocus(excluding: !laid, child: SideShell(router: router, child: k!))), if (intro) Positioned.fill(child: Splash(() => setState(() => intro = false)))])))),
      );
}
