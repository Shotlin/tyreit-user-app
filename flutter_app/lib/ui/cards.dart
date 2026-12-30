import 'package:flutter/material.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/rules.dart';
import '../data/catalog.dart';
import '../data/partners.dart';
import '../data/vehicles.dart';
import 'art.dart';
import 'icons.dart';
import 'kit.dart';
import 'motion.dart';
import 'nav.dart';
import 'theme.dart';

String stockText(Tyre x) => switch (x.stock) { Stock.inStock => t('In stock'), Stock.confirm => t('We confirm stock first'), Stock.out => t('Not available now') };

/// Photo of a tyre; the black MRF is lifted a little on dark grounds.
class TyrePic extends StatelessWidget {
  final String img;
  final double h;
  final bool lift;
  const TyrePic(this.img, {super.key, required this.h, this.lift = false});
  @override
  Widget build(BuildContext context) {
    final p = Pic(img, h: h, cache: (h * 2.2).round());
    return lift ? ColorFiltered(colorFilter: brighter, child: p) : p;
  }
}

class TyreCard extends StatelessWidget {
  final Tyre x;
  final int i;
  final double h;
  final bool enter;
  const TyreCard(this.x, {super.key, this.i = 0, this.h = 286, this.enter = true});
  @override
  Widget build(BuildContext context) => Watch((c, s) {
        final bg = C.card(x.brand), fg = C.ink(bg), f = fit(x, s.activeCar), out = x.stock == Stock.out, wish = s.wish.contains(x.sku);
        final card = Stack(children: [
          Tile(
              bg: bg, height: h, padding: const EdgeInsets.fromLTRB(16, 15, 14, 15), onTap: () => Go.to(context, '/tyre/${x.sku}'),
              label: '${x.maker.name} ${t(x.name)}, ${x.size}, ${rupee(x.price)}, ${x.off > 0 ? '${t('M.R.P.')} ${rupee(x.mrp)}, ' : ''}${x.isNew ? '' : '${t('Not new')}, '}${stockText(x)}${f == Fit.fits ? ', ${t('Fits your {car}', {'car': vehicleById(s.activeCar!.vehicle).model})}' : ''}',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(x.maker.name, style: ts(15, w: 700, c: fg)),
                Padding(padding: const EdgeInsets.only(right: 34), child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(t(x.name), maxLines: 1, style: ts(22, w: 800, c: fg, h: 1.1)))),
                Expanded(child: Center(child: Opacity(opacity: out ? .45 : 1, child: Hero(tag: 'none${x.sku}$hashCode', child: TyrePic(x.img, h: h * .46))))),
                SizedBox(height: 18, child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Mrp(x, size: 13.5, c: C.soft(bg)))),
                Text(rupee(x.price), style: ts(25, w: 800, c: fg)),
                const SizedBox(height: 5),
                Row(children: [
                  if (f == Fit.fits && !out) ...[Ico('tick', s: 16, w: 4, c: fg), const SizedBox(width: 5)],
                  Flexible(child: Text(out ? stockText(x) : !x.isNew ? '${t(x.name)} · ${x.size}' : f == Fit.fits ? t('Fits your {car}', {'car': vehicleById(s.activeCar!.vehicle).model}) : x.isTube ? '${t('Tube')} · ${x.size}' : x.size, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14, w: 650, c: C.soft(bg)))),
                ]),
              ])),
          Positioned(
              right: 5, top: 5,
              child: IcoBtn(wish ? 'heartf' : 'heart', label: wish ? t('Remove from saved') : t('Save this tyre'), bg: Colors.transparent, fg: fg, onTap: () {
                Feel.pop();
                s.toggleWish(x.sku);
              })),
        ]);
        return enter ? Reveal(from: Offset(i.isEven ? -26 : 26, 80), turn: i.isEven ? -.05 : .05, delay: (i % 4) * 55, child: card) : card;
      });
}

/// How a service partner is shown everywhere: the words "Service partner", the area, the number and hours.
String partnerLines(Partner p) => '${t('Service partner')} · ${t(p.area)}\n${p.phone}\n${t(p.hours)}';

/// The printed M.R.P. struck through beside the discount. A service partner who sells at M.R.P. shows just that.
class Mrp extends StatelessWidget {
  final Tyre x;
  final int qty;
  final double size;
  final Color? c;
  const Mrp(this.x, {super.key, this.qty = 1, this.size = 14, this.c});
  @override
  Widget build(BuildContext context) {
    final col = c ?? DefaultTextStyle.of(context).style.color ?? C.maroon, st = ts(size, w: 650, c: col, h: 1.2);
    // A used tyre has no printed price of its own; say what it is instead.
    if (!x.isNew) return Text(t('Not new'), maxLines: 1, style: st.copyWith(fontVariations: const [FontVariation('wght', 800)]));
    return Text.rich(TextSpan(style: st, children: x.off == 0
        ? [TextSpan(text: t('M.R.P.'))]
        : [TextSpan(text: '${t('M.R.P.')} '), TextSpan(text: rupee(x.mrp * qty), style: st.copyWith(decoration: TextDecoration.lineThrough, decorationColor: col, decorationThickness: 2)), TextSpan(text: '  ${t('{n}% off', {'n': x.off})}', style: st.copyWith(fontVariations: const [FontVariation('wght', 800)]))]), maxLines: 1);
  }
}

/// Price with the small honest line under it.
class Price extends StatelessWidget {
  final int v;
  final double size;
  final Color? c;
  const Price(this.v, {super.key, this.size = 34, this.c});
  @override
  Widget build(BuildContext context) => FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Num(v, style: ts(size, w: 800, c: c ?? DefaultTextStyle.of(context).style.color)));
}

/// Tyres roll in one after another and stand in a row on the road.
class TyreRoad extends StatelessWidget {
  final int n;
  final double h;
  final Color road, dash;
  const TyreRoad(this.n, {super.key, this.h = 130, this.road = C.maroon, this.dash = C.marigold});
  @override
  Widget build(BuildContext context) => SizedBox(
      height: h,
      child: LayoutBuilder(builder: (_, b) {
        final k = n.clamp(0, 8), s = (h * .68).clamp(0.0, b.maxWidth / (k == 0 ? 1 : k) * .92), g = k > 1 ? ((b.maxWidth - 28 - s * k) / (k - 1)).clamp(-s * .3, 14.0) : 0.0, w = s * k + g * (k - 1), x0 = (b.maxWidth - w) / 2;
        return ClipRect(
            child: Stack(children: [
          Positioned(left: 0, right: 0, bottom: 0, height: h * .2, child: CustomPaint(painter: RoadPainter(0, road: road, dash: dash))),
          for (var i = 0; i < k; i++) Positioned(left: x0 + i * (s + g), bottom: h * .13, child: Spring(key: ValueKey(i), from: b.maxWidth + 60, to: 0, spring: const SpringDescription(mass: 1, stiffness: 62, damping: 12), delay: Duration(milliseconds: 120 + i * 110), builder: (_, x, _) => Roller(size: s, x: x))),
        ]));
      }));
}

/// Small numbered or plain section title.
class H2 extends StatelessWidget {
  final String text;
  final EdgeInsets padding;
  final double size;
  const H2(this.text, {super.key, this.padding = const EdgeInsets.fromLTRB(4, 34, 4, 14), this.size = 31});
  @override
  Widget build(BuildContext context) => Padding(padding: padding, child: Reveal(from: const Offset(-40, 0), scale: 1, child: Semantics(header: true, child: Text(text.replaceAll(' R1', '\u00A0R1'), style: ts(size, w: 800)))));
}
