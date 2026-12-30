import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'core/store.dart';
import 'screens/renewed.dart';
import 'screens/account.dart';
import 'screens/buy.dart';
import 'screens/extra.dart';
import 'screens/find.dart';
import 'screens/garage.dart';
import 'screens/home.dart';
import 'screens/orders.dart';
import 'screens/shop.dart';
import 'ui/nav.dart';

GoRoute _p(String path, Widget Function(GoRouterState) w) => GoRoute(path: path, pageBuilder: (c, s) => grow(s, w(s)));
StatefulShellBranch _tab(String path, Widget w) => StatefulShellBranch(routes: [GoRoute(path: path, pageBuilder: (c, s) => NoTransitionPage(key: s.pageKey, child: w))]);

GoRouter makeRouter([String? at]) => GoRouter(
      initialLocation: at ?? (store.seen ? '/' : '/welcome'),
      errorPageBuilder: (c, s) => grow(s, const Lost()),
      routes: [
        StatefulShellRoute(
            builder: (c, s, shell) => Shell(shell),
            navigatorContainerBuilder: (c, shell, kids) => TabStack(index: shell.currentIndex, children: kids),
            branches: [_tab('/', const Home()), _tab('/shop', const Shop()), _tab('/orders', const Orders()), _tab('/account', const Account())]),
        _p('/welcome', (s) => const Welcome()),
        _p('/search', (s) => const Search()),
        _p('/brands', (s) => const BrandDial()),
        _p('/size', (s) => SizePick(start: s.uri.queryParameters['s'])),
        _p('/add-car', (s) => AddCar(start: s.uri.queryParameters['v'])),
        _p('/garage', (s) => const Garage()),
        _p('/tyre/:sku', (s) => Product(s.pathParameters['sku']!)),
        _p('/compare', (s) => const Compare()),
        _p('/saved', (s) => const Saved()),
        _p('/renewed', (s) => const Renewed()),
        _p('/scan', (s) => const Scan()),
        _p('/choose', (s) => const Choose()),
        _p('/size-lab', (s) => const SizeLab()),
        _p('/cart', (s) => const Cart()),
        _p('/checkout', (s) => const Checkout()),
        _p('/pay', (s) => const PayPage()),
        _p('/pay/:id', (s) => PayPage(id: s.pathParameters['id'])),
        _p('/waiting/:id', (s) => Waiting(s.pathParameters['id']!)),
        _p('/done/:id', (s) => Done(s.pathParameters['id']!)),
        _p('/order/:id', (s) => OrderPage(s.pathParameters['id']!)),
        _p('/track/:id', (s) => Track(s.pathParameters['id']!)),
        _p('/login', (s) => const Login()),
        _p('/addresses', (s) => const Addresses()),
        _p('/help', (s) => HelpPage(order: s.uri.queryParameters['order'], topic: s.uri.queryParameters['topic'])),
        _p('/privacy', (s) => const Privacy()),
        _p('/check', (s) => CheckTyres(dot: s.uri.queryParameters['dot'])),
        _p('/service', (s) => const ServiceVisit()),
        _p('/care', (s) => const Care()),
        _p('/refer', (s) => const Refer()),
      ],
    );
