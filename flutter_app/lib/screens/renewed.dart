// Retread and refurbished tyres (client change 9). Never mixed in with new ones, and never dressed up as new.
import 'package:flutter/material.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/rules.dart';
import '../data/catalog.dart';
import '../ui/art.dart';
import '../ui/cards.dart';
import '../ui/kit.dart';
import '../ui/motion.dart';
import '../ui/nav.dart';
import '../ui/theme.dart';

class Renewed extends StatefulWidget {
  const Renewed({super.key});
  @override
  State<Renewed> createState() => _RenewedState();
}

class _RenewedState extends State<Renewed> {
  Segment? seg;

  @override
  Widget build(BuildContext context) => Watch((context, s) {
        final all = runFilter(const Filter(mine: false, renewed: true), s.activeCar), list = all.where((x) => seg == null || x.seg == seg).toList(), wide = isWide(context);
        final kinds = [for (final k in Segment.values) if (all.any((x) => x.seg == k)) k];
        Widget what(String name, String say, Color bg, int i) => Reveal(from: Offset(i == 0 ? -80 : 80, 0), delay: i * 90, child: Tile(bg: bg, r: 24, padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, style: ts(24, w: 800, h: 1.05)), const SizedBox(height: 6), Text(say, style: ts(16, w: 550))])));
        return Page2(
            maxWidth: 1000, header: Top(t('Retread & refurbished'), actions: const [CartBtn()]),
            children: [
              Tile(bg: C.maroon, pattern: .07, height: 190, padding: EdgeInsets.zero, child: Stack(clipBehavior: Clip.hardEdge, children: [
                Positioned(right: -34, bottom: -34, child: Clock(builder: (_, k) => Transform.rotate(angle: calm() ? 0 : k * .5, child: const Pic('tyre-hcv', w: 200, h: 200, cache: 500)))),
                Positioned(left: 20, top: 20, right: 140, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Shout(t('A second life, clearly marked.'), size: 30), const SizedBox(height: 8), Text(t('These are not new tyres. Every one shows tread left, age and warranty.'), style: ts(15, w: 600))])),
              ])),
              const SizedBox(height: gap),
              Cols(wide ? 2 : 1, [
                what(t('Retread'), t('A used casing that passed a check, with a new tread bonded on.'), C.marigold, 0),
                what(t('Refurbished'), t('A used tyre that was repaired and checked. Less tread than new.'), C.mint, 1),
              ]),
              const SizedBox(height: gap),
              Tile(bg: C.blush, r: 22, padding: const EdgeInsets.all(14), child: Text(t('Ask the service partner before putting one on a front wheel. Change or return is free within 7 days.'), style: ts(15, w: 650))),
              const SizedBox(height: 14),
              SizedBox(height: 46, child: ListView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, children: [
                Chip2(t('All'), on: seg == null, radio: true, onTap: () { Feel.tick(); setState(() => seg = null); }),
                for (final k in kinds) Padding(padding: const EdgeInsets.only(left: 6), child: Chip2(t(segmentNames[k]!), on: seg == k, radio: true, onTap: () { Feel.tick(); setState(() => seg = k); })),
              ])),
              const SizedBox(height: 14),
              if (list.isEmpty) Tile(child: Text(t('Nothing matches'), style: ts(20, w: 750)))
              else Cols(wide ? 4 : 2, [for (var i = 0; i < list.length; i++) TyreCard(list[i], key: ValueKey(list[i].sku), i: i)]),
              const SizedBox(height: 14),
              Btn(t('See new tyres'), kind: Kind.soft, full: true, onTap: () => Go.to(context, '/shop')),
            ]);
      });
}
