import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import '../core/feel.dart';
import '../core/i18n.dart';
import '../core/store.dart';
import '../data/config.dart';
import 'art.dart';
import 'dock.dart';
import 'icons.dart';
import 'motion.dart';
import 'nav.dart';
import 'theme.dart';

/// Rebuilds when anything in the store changes.
class Watch extends StatelessWidget {
  final Widget Function(BuildContext, Store) builder;
  const Watch(this.builder, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: store, builder: (c, _) => builder(c, store));
}

/// Everything pressable. Squashes like rubber under the thumb and remembers where it was pressed, so the next page can grow out of it.
class Tap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final double squash;
  final bool? selected, checked, expanded;
  final bool radio;
  final BorderRadius? radius;
  const Tap({super.key, required this.child, required this.onTap, this.label, this.squash = .96, this.selected, this.checked, this.expanded, this.radio = false, this.radius});
  @override
  State<Tap> createState() => _TapState();
}

class _TapState extends State<Tap> with SingleTickerProviderStateMixin {
  late final c = AnimationController.unbounded(vsync: this, value: 1);
  bool hover = false, focus = false;
  void _to(double v) {
    if (!calm()) c.animateWith(SpringSimulation(Springs.pop, c.value, v, c.velocity));
  }

  void _go() {
    final b = context.findRenderObject() as RenderBox?;
    if (b != null && b.hasSize) Origin.last = b.localToGlobal(Offset.zero) & b.size;
    widget.onTap!();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    final w = ScaleTransition(scale: c, child: widget.child);
    return Semantics(
        container: true, button: widget.checked == null && !widget.radio, enabled: on, label: widget.label, selected: widget.radio ? null : widget.selected, checked: widget.radio ? widget.selected : widget.checked, inMutuallyExclusiveGroup: widget.radio ? true : null, expanded: widget.expanded, onTap: on ? _go : null,
        excludeSemantics: widget.label != null,
        child: FocusableActionDetector(
            enabled: on, mouseCursor: on ? SystemMouseCursors.click : MouseCursor.defer,
            onShowHoverHighlight: (v) {
              hover = v;
              if (on) _to(v ? 1.018 : 1);
            },
            onShowFocusHighlight: (v) => setState(() => focus = v),
            actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _go())},
            child: GestureDetector(
                behavior: HitTestBehavior.opaque, excludeFromSemantics: true,
                onTapDown: on ? (_) => _to(widget.squash) : null, onTapCancel: on ? () => _to(1) : null, onTapUp: on ? (_) => _to(hover ? 1.018 : 1) : null, onTap: on ? _go : null,
                child: focus ? DecoratedBox(position: DecorationPosition.foreground, decoration: BoxDecoration(borderRadius: widget.radius ?? BorderRadius.circular(22), border: Border.all(color: C.maroon, width: 3)), child: w) : w)));
  }
}

enum Kind { red, cream, dark, white, soft, marigold }

class Btn extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final Kind kind;
  final bool full, sm;
  final String? icon;
  const Btn(this.text, {super.key, required this.onTap, this.kind = Kind.red, this.full = false, this.sm = false, this.icon});
  @override
  Widget build(BuildContext context) {
    final off = onTap == null;
    final (bg, fg) = off ? (const Color(0xFFE6D5C2), const Color(0xFF7B6259)) : switch (kind) { Kind.red => (C.red, C.white), Kind.cream => (C.butter, C.maroon), Kind.dark => (C.maroon, C.butter), Kind.white => (C.white, C.maroon), Kind.soft => (const Color(0x174B0D16), C.maroon), Kind.marigold => (C.marigold, C.maroon) };
    return Tap(
        onTap: onTap, label: text, radius: BorderRadius.circular(sm ? 16 : 20),
        child: Container(
            constraints: BoxConstraints(minHeight: sm ? 46 : 56), width: full ? double.infinity : null, padding: EdgeInsets.symmetric(horizontal: sm ? 16 : 20, vertical: 6), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(sm ? 16 : 20)),
            child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Ico(icon!, s: sm ? 20 : 22, c: fg), const SizedBox(width: 9)],
              Flexible(child: Text(text, textAlign: TextAlign.center, maxLines: 2, style: ts(sm ? 16 : 18, w: 750, c: fg, h: 1.08))),
            ])));
  }
}

class IcoBtn extends StatelessWidget {
  final String n, label;
  final VoidCallback? onTap;
  final Color? bg, fg;
  final double s;
  const IcoBtn(this.n, {super.key, required this.label, required this.onTap, this.bg, this.fg, this.s = 48});
  @override
  Widget build(BuildContext context) => Tap(onTap: onTap, label: label, squash: .88, radius: BorderRadius.circular(s), child: Container(width: s, height: s, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: bg ?? const Color(0x124B0D16)), child: Ico(n, c: fg ?? DefaultTextStyle.of(context).style.color)));
}

/// A block of colour. Text inside picks up the right ink by itself.
class Tile extends StatelessWidget {
  final Color bg;
  final Widget child;
  final EdgeInsets padding;
  final double? height;
  final double minHeight;
  final VoidCallback? onTap;
  final String? label;
  final double r, pattern;
  final bool? selected, checked;
  final bool radio;
  const Tile({super.key, this.bg = C.white, required this.child, this.padding = const EdgeInsets.all(20), this.height, this.minHeight = 0, this.onTap, this.label, this.r = rad, this.pattern = 0, this.selected, this.checked, this.radio = false});
  @override
  Widget build(BuildContext context) {
    final box = AnimatedContainer(
        duration: Duration(milliseconds: calm() ? 0 : 280), curve: Curves.easeOut, height: height, width: double.infinity, constraints: minHeight > 0 ? BoxConstraints(minHeight: minHeight) : null, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(r)),
        child: DefaultTextStyle(style: ts(17, c: C.ink(bg)), child: Stack(fit: height != null ? StackFit.expand : StackFit.passthrough, children: [if (pattern > 0) Pattern(o: pattern, c: C.ink(bg)), Padding(padding: padding, child: child)])));
    return onTap == null ? box : Tap(onTap: onTap, label: label, squash: .975, radius: BorderRadius.circular(r), selected: selected, checked: checked, radio: radio, child: box);
  }
}

/// The doodles behind a header or a tile. They drift, rock and hop, each at its own pace.
class Pattern extends StatelessWidget {
  final double o;
  final Color c;

  /// Direction and speed of the drift in pixels a second.
  final Offset wind;
  final double cell;
  const Pattern({super.key, this.o = .09, this.c = C.maroon, this.wind = const Offset(-7, -4), this.cell = 104});
  @override
  Widget build(BuildContext context) => Positioned.fill(child: IgnorePointer(child: ExcludeSemantics(child: RepaintBoundary(child: ClipRect(child: Live(half: true, builder: (_, k) => WithArt(const ['doodles'], builder: (_, im) => CustomPaint(size: Size.infinite, painter: _Field(im[0], k, c.withValues(alpha: o * 1.25), wind, cell)))))))));
}

class _Field extends CustomPainter {
  final ui.Image im;
  final ValueListenable<double> k;
  final Color c;
  final Offset wind;
  final double cell;
  _Field(this.im, this.k, this.c, this.wind, this.cell) : super(repaint: k);

  /// Things that may turn all the way round: sun, wheel cross, nut, steering wheel.
  static const _round = {2, 5, 8, 13};
  @override
  void paint(Canvas canvas, Size s) {
    if (s.isEmpty) return;
    final t = k.value + 40, q = im.width / 4, ox = wind.dx * t, oy = wind.dy * t, i0 = (-ox / cell).floor() - 1, j0 = (-oy / cell).floor() - 1, n = (s.width / cell).ceil() + 2, m = (s.height / cell).ceil() + 2;
    final at = <RSTransform>[], src = <Rect>[];
    for (var j = j0; j < j0 + m; j++) {
      for (var i = i0; i < i0 + n; i++) {
        // The same doodle always lives in the same place of an endless sheet.
        final h = ((i * 73856093) ^ (j * 19349663)) & 0x7fffffff, id = (i * 5 + j * 7 + (h >> 4) % 3) % 16, f = (h % 628) / 100, hop = math.max(0.0, math.sin(t * .9 + f * 3) - .86) * 60;
        final x = i * cell + ox + (h % 23) - 11 + (j.isOdd ? cell / 2 : 0), y = j * cell + oy + ((h >> 7) % 23) - 11 - hop;
        final a = _round.contains(id) ? t * (h.isEven ? .5 : -.5) + f : math.sin(t * .8 + f) * .16 + ((h >> 3) % 9 - 4) * .05;
        at.add(RSTransform.fromComponents(rotation: a, scale: cell * .66 / q, anchorX: q / 2, anchorY: q / 2, translateX: x, translateY: y));
        src.add(Rect.fromLTWH((id % 4) * q, (id ~/ 4) * q, q, q));
      }
    }
    canvas.drawAtlas(im, at, src, null, null, null, Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = ColorFilter.mode(c, BlendMode.srcIn));
  }

  @override
  bool shouldRepaint(_Field o) => o.c != c || o.im != im || o.cell != cell;
}

/// Little doodle that draws itself in, then breathes.
class Doodle extends StatelessWidget {
  final String n;
  final double w;
  final Color? c;
  final int delay;
  const Doodle(this.n, {super.key, this.w = 80, this.c, this.delay = 200});
  @override
  Widget build(BuildContext context) => IgnorePointer(
      child: Spring(from: 0, to: 1, delay: Duration(milliseconds: delay), builder: (_, v, k) => ClipRect(clipper: _Wipe(v), child: Transform.rotate(angle: (1 - v) * -.3, child: k)), child: Pic('d-$n', w: w, tint: c ?? DefaultTextStyle.of(context).style.color)));
}

class _Wipe extends CustomClipper<Rect> {
  final double v;
  _Wipe(this.v);
  @override
  Rect getClip(Size s) => Rect.fromLTRB(-20, -20, v >= .99 ? s.width + 20 : s.width * v, s.height + 20);
  @override
  bool shouldReclip(_Wipe o) => o.v != v;
}

/// Handwritten aside, written left to right.
class Say extends StatelessWidget {
  final String text;
  final double size, rot;
  final Color? c;
  final int delay;
  const Say(this.text, {super.key, this.size = 26, this.rot = -8, this.c, this.delay = 500});
  @override
  Widget build(BuildContext context) => IgnorePointer(child: Transform.rotate(angle: rot * math.pi / 180, child: Spring(from: 0, to: 1, spring: const SpringDescription(mass: 1, stiffness: 60, damping: 16), delay: Duration(milliseconds: delay), builder: (_, v, k) => ClipRect(clipper: _Wipe(v), child: k), child: Text(text, style: hand(size, c: c ?? DefaultTextStyle.of(context).style.color)))));
}

/// Hand-drawn underline.
class Under extends StatelessWidget {
  final double w;
  final Color c;
  final int delay;
  const Under({super.key, this.w = 120, this.c = C.marigold, this.delay = 700});
  @override
  Widget build(BuildContext context) => Spring(from: 0, to: 1, delay: Duration(milliseconds: delay), builder: (_, v, _) => CustomPaint(size: Size(w, w * .1), painter: _U(v.clamp(0, 1), c)));
}

class _U extends CustomPainter {
  final double v;
  final Color c;
  _U(this.v, this.c);
  @override
  void paint(Canvas k, Size s) {
    final p = Path()
      ..moveTo(2, s.height * .6)
      ..cubicTo(s.width * .3, -s.height * .2, s.width * .7, s.height * 1.1, s.width - 2, s.height * .3);
    for (final m in p.computeMetrics()) {
      k.drawPath(m.extractPath(0, m.length * v), Paint()
        ..color = c
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = s.width * .034);
    }
  }

  @override
  bool shouldRepaint(_U o) => o.v != v;
}

/// Headline whose letters arrive wide and settle, using the font's real width axis.
class Shout extends StatelessWidget {
  final String text;
  final double size, w;
  final Color? c;
  final int delay;
  final TextAlign align;
  const Shout(this.text, {super.key, this.size = 44, this.w = 800, this.c, this.delay = 0, this.align = TextAlign.start});
  @override
  Widget build(BuildContext context) {
    final st = ts(size, w: w, c: c ?? DefaultTextStyle.of(context).style.color, h: .98, wd: 102);
    if (calm()) return Text(text, textAlign: align, style: st);
    final words = text.split(' ');
    return Semantics(
        container: true, header: true, label: text, excludeSemantics: true,
        child: Wrap(alignment: align == TextAlign.center ? WrapAlignment.center : WrapAlignment.start, children: [
          for (var i = 0; i < words.length; i++)
            Spring(
                key: ValueKey('$text$i'), from: 0, to: 1, spring: const SpringDescription(mass: 1, stiffness: 240, damping: 20), delay: Duration(milliseconds: delay + i * 70),
                builder: (_, v, _) {
                  final q = (1 - v).clamp(0.0, 1.0);
                  return Opacity(opacity: (v * 1.6).clamp(0.0, 1.0), child: Transform.translate(offset: Offset(0, q * size * .7), child: Transform.rotate(angle: q * .08, alignment: Alignment.bottomLeft, child: Text(words[i] + (i < words.length - 1 ? ' ' : ''), style: q > .004 ? ts(size, w: w, c: st.color, h: .98, wd: (102 - q * 24).roundToDouble()) : st))));
                }),
        ]));
  }
}

/// Numbers roll like an odometer.
class Num extends StatelessWidget {
  final int v;
  final TextStyle style;
  final String pre;
  const Num(this.v, {super.key, required this.style, this.pre = '₹'});
  @override
  Widget build(BuildContext context) {
    final s = pre == '₹' ? inrText(v) : '$v', h = style.fontSize! * 1.16, st = style.copyWith(height: 1.16, fontFeatures: const [FontFeature.tabularFigures()]);
    if (calm()) return Text('$pre$s', style: st);
    return Semantics(
        label: '$pre$s', excludeSemantics: true,
        child: SizedBox(
            height: h * MediaQuery.textScalerOf(context).scale(1),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (pre.isNotEmpty) Text(pre, style: st),
              for (var i = 0; i < s.length; i++)
                int.tryParse(s[i]) == null
                    ? Text(s[i], key: ValueKey('c${s.length - i}'), style: st)
                    : ClipRect(key: ValueKey(s.length - i), child: Spring(from: 0, to: double.parse(s[i]), spring: const SpringDescription(mass: 1, stiffness: 130, damping: 18), delay: Duration(milliseconds: (s.length - i) * 25), builder: (_, y, _) {
                        final a = y.floor(), f = y - a;
                        return Stack(children: [Opacity(opacity: 0, child: Text('0', style: st)), for (final k in [0, 1]) FractionalTranslation(translation: Offset(0, k - f), child: Text('${(a + k) % 10}', style: st))]);
                      })),
            ])));
  }
}

String inrText(int n) {
  final s = n.abs().toString();
  if (s.length <= 3) return s;
  return s.substring(0, s.length - 3).replaceAllMapped(RegExp(r'\B(?=(\d{2})+(?!\d))'), (_) => ',') + ',${s.substring(s.length - 3)}';
}

class Chip2 extends StatelessWidget {
  final String text;
  final bool on, radio;
  final VoidCallback onTap;
  final Color? bg, onBg, fg;
  final String? icon;
  const Chip2(this.text, {super.key, this.on = false, required this.onTap, this.radio = false, this.bg, this.onBg, this.fg, this.icon});
  @override
  Widget build(BuildContext context) {
    final b = on ? onBg ?? C.maroon : bg ?? C.white, f = on ? C.ink(b) : fg ?? C.maroon;
    return Tap(onTap: onTap, label: text, selected: on, radio: radio, radius: BorderRadius.circular(15), child: AnimatedContainer(duration: const Duration(milliseconds: 200), constraints: const BoxConstraints(minHeight: 44), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: b, borderRadius: BorderRadius.circular(15)), child: Row(mainAxisSize: MainAxisSize.min, children: [if (icon != null) ...[Ico(icon!, s: 19, c: f), const SizedBox(width: 7)], Text(text, style: ts(16, w: 650, c: f))])));
  }
}

/// Green tick, red cross or a question, in a disc.
class Mark extends StatelessWidget {
  final String kind;
  final double s;
  const Mark({super.key, this.kind = 'yes', this.s = 26});
  @override
  Widget build(BuildContext context) => Spring(from: .3, to: 1, spring: Springs.pop, builder: (_, v, k) => Transform.scale(scale: v, child: Transform.rotate(angle: (1 - v) * -1.5, child: k)), child: Container(width: s, height: s, alignment: Alignment.center, decoration: BoxDecoration(shape: BoxShape.circle, color: switch (kind) { 'no' => C.red, 'q' => C.marigold, _ => C.leaf }), child: kind == 'q' ? Text('?', style: ts(s * .62, w: 800, c: C.maroon, h: 1.1)) : Ico(kind == 'no' ? 'x' : 'tick', s: s * .62, w: 3.8, c: C.white)));
}

class Field extends StatelessWidget {
  final String label;
  final TextEditingController c;
  final String? error, hint, prefix;
  final bool digits, showLabel, auto;
  final int? max;
  final int lines;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onDone;
  final Iterable<String>? fill;
  final Widget? lead, trail;
  final double size;
  final FocusNode? focus;
  const Field(this.label, this.c, {super.key, this.error, this.hint, this.digits = false, this.max, this.lines = 1, this.onChanged, this.onDone, this.fill, this.lead, this.trail, this.showLabel = true, this.size = 17, this.prefix, this.focus, this.auto = false});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (showLabel) Padding(padding: const EdgeInsets.fromLTRB(4, 16, 4, 7), child: ExcludeSemantics(child: Text(label, style: ts(15, w: 700)))),
        Semantics(
            label: label,
            child: TextField(
            controller: c, focusNode: focus, autofocus: auto, onChanged: onChanged, onSubmitted: (_) => onDone?.call(), maxLines: lines, keyboardType: digits ? TextInputType.number : lines > 1 ? TextInputType.multiline : TextInputType.text, textInputAction: lines > 1 ? null : TextInputAction.done, autofillHints: fill,
            inputFormatters: [if (digits) FilteringTextInputFormatter.digitsOnly, if (max != null) LengthLimitingTextInputFormatter(max)], style: ts(size, w: size > 20 ? 750 : 550, c: C.maroon),
            decoration: InputDecoration(
                filled: true, fillColor: C.white, hintText: hint, hintStyle: ts(size, w: 500, c: const Color(0xFF8A5F5A)), semanticCounterText: showLabel ? null : label, prefixText: prefix, prefixStyle: ts(size, w: 800, c: C.maroon), prefixIcon: lead == null ? null : Padding(padding: const EdgeInsets.only(left: 16, right: 10), child: lead), prefixIconConstraints: const BoxConstraints(), suffixIcon: trail, contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: size > 20 ? 18 : 17), errorText: error, errorStyle: ts(15, w: 650, c: DefaultTextStyle.of(context).style.color == C.white ? C.white : C.redDeep), errorMaxLines: 3,
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none), focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: C.maroon, width: 3)), errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: C.red, width: 3)), focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: const BorderSide(color: C.red, width: 3))))),
      ]);
}

/// Page frame: header, a scrolling body, and an optional bar at the bottom.
class Page2 extends StatelessWidget {
  final Color bg;
  final Widget? header, bar;
  final List<Widget> children;
  final double pattern;
  final ScrollController? scroll;
  final double maxWidth;
  final EdgeInsets? padding;

  /// Shown on the left on a computer while the rest scrolls beside it.
  final Widget? side;
  const Page2({super.key, this.bg = C.butter, this.header, this.bar, required this.children, this.pattern = .05, this.scroll, this.maxWidth = 640, this.padding, this.side});
  @override
  Widget build(BuildContext context) {
    final wide = isWide(context), w = MediaQuery.sizeOf(context).width, two = wide && side != null, cap = two ? 1160.0 : maxWidth, g = wide ? math.max(28.0, (w - cap) / 2) : pad;
    final list = ListView(controller: scroll, padding: padding ?? EdgeInsets.fromLTRB(two ? 0 : g, 4, two ? 0 : g, 28), children: [if (side != null && !wide) side!, ...children]);
    final dock = bar == null ? Dock.of(context) : null;
    return Scaffold(
        backgroundColor: bg,
        bottomNavigationBar: dock == null ? null : Dock(dock),
        body: DefaultTextStyle(
            style: ts(17, c: C.ink(bg)),
            child: Stack(children: [
              if (pattern > 0) Pattern(o: pattern, c: C.ink(bg)),
              SafeArea(
                  bottom: false,
                  child: Column(children: [
                    if (wide) const WebTop(),
                    if (header != null) Padding(padding: EdgeInsets.symmetric(horizontal: wide ? g : 0), child: header!),
                    Expanded(child: two ? Padding(padding: EdgeInsets.symmetric(horizontal: g), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(flex: 10, child: SingleChildScrollView(child: side!)), const SizedBox(width: 28), Expanded(flex: 11, child: list)])) : list),
                    if (bar != null) Container(padding: EdgeInsets.fromLTRB(g, 12, g, 14 + MediaQuery.paddingOf(context).bottom), child: bar),
                  ])),
            ])));
  }
}

class Top extends StatelessWidget {
  final String title;
  final List<Widget> actions;
  final String back;
  const Top(this.title, {super.key, this.actions = const [], this.back = 'back'});
  @override
  Widget build(BuildContext context) => SizedBox(height: 64, child: Padding(padding: const EdgeInsets.symmetric(horizontal: pad), child: Row(children: [IcoBtn(back, label: t('Go back'), onTap: () => Go.back(context)), const SizedBox(width: 12), Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(21, w: 750))), ...actions])));
}

/// Bottom sheet on a phone, a card in the middle on a computer.
Future<T?> sheet<T>(BuildContext context, String title, Widget Function(BuildContext) body) {
  final wide = isWide(context);
  Widget inner(BuildContext c, double maxH) => Container(
      constraints: BoxConstraints(maxHeight: maxH, maxWidth: wide ? 480 : 640), decoration: BoxDecoration(color: C.butter, borderRadius: wide ? BorderRadius.circular(34) : const BorderRadius.vertical(top: Radius.circular(34))),
      child: DefaultTextStyle(
          style: ts(17, c: C.maroon),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (!wide) Center(child: Container(margin: const EdgeInsets.only(top: 12), width: 46, height: 5, decoration: BoxDecoration(color: const Color(0x404B0D16), borderRadius: BorderRadius.circular(3)))),
            Padding(padding: const EdgeInsets.fromLTRB(20, 10, 10, 8), child: Row(children: [Expanded(child: Semantics(header: true, child: Text(title, style: ts(27, w: 800)))), IcoBtn('x', label: t('Close'), onTap: () => Navigator.pop(c))])),
            Flexible(child: SingleChildScrollView(padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + MediaQuery.paddingOf(c).bottom), child: body(c))),
          ])));
  if (wide) return showGeneralDialog<T>(context: context, barrierDismissible: true, barrierLabel: t('Close'), barrierColor: const Color(0x8C2B060B), transitionDuration: Duration(milliseconds: calm() ? 0 : 340), pageBuilder: (c, _, _) => Center(child: Material(color: Colors.transparent, child: inner(c, MediaQuery.sizeOf(c).height * .86))), transitionBuilder: (_, a, _, k) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .9, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)), child: k)));
  return showModalBottomSheet<T>(context: context, isScrollControlled: true, useRootNavigator: true, backgroundColor: Colors.transparent, barrierColor: const Color(0x8C2B060B), sheetAnimationStyle: calm() ? AnimationStyle.noAnimation : const AnimationStyle(duration: Duration(milliseconds: 380), curve: Curves.easeOutBack, reverseDuration: Duration(milliseconds: 220)), builder: (c) => Padding(padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom), child: inner(c, (MediaQuery.sizeOf(c).height - MediaQuery.viewInsetsOf(c).bottom) * .9)));
}

/// Short message with an optional action. One at a time.
OverlayEntry? _toast;
Timer? _tt;
void toast(BuildContext context, String text, [String? action, VoidCallback? onTap]) {
  _tt?.cancel();
  _toast?.remove();
  final o = Overlay.of(context, rootOverlay: true);
  void close() {
    _tt?.cancel();
    _toast?.remove();
    _toast = null;
  }

  final e = OverlayEntry(
      builder: (c) => Positioned(
          left: pad, right: pad, bottom: 108 + MediaQuery.paddingOf(c).bottom + MediaQuery.viewInsetsOf(c).bottom,
          child: Center(
              child: Material(
                  color: Colors.transparent,
                  child: Spring(from: 1, to: 0, spring: Springs.drop, builder: (_, v, k) => Transform.translate(offset: Offset(0, v * 120), child: Transform.rotate(angle: v * .06, child: k)), child: Semantics(liveRegion: true, child: Container(constraints: const BoxConstraints(maxWidth: 460, minHeight: 56), padding: const EdgeInsets.fromLTRB(18, 6, 8, 6), decoration: BoxDecoration(color: C.rubber, borderRadius: BorderRadius.circular(20)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Rolled(), const SizedBox(width: 12), Flexible(child: Padding(padding: const EdgeInsets.only(right: 8), child: Text(text, style: ts(16, w: 600, c: C.butter)))), if (action != null) Tap(onTap: () { close(); onTap?.call(); }, label: action, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12), child: Text(action, style: ts(16, w: 800, c: C.marigold))))]))))))));
  _toast = e;
  o.insert(e);
  _tt = Timer(Duration(milliseconds: action == null ? 2800 : 5000), close);
}

class Rolled extends StatelessWidget {
  const Rolled({super.key});
  @override
  Widget build(BuildContext context) => Spring(from: -4, to: 0, builder: (_, v, k) => Transform.rotate(angle: v, child: k), child: const ColorFiltered(colorFilter: ColorFilter.matrix([1.7, 0, 0, 0, 20, 0, 1.7, 0, 0, 20, 0, 0, 1.7, 0, 20, 0, 0, 0, 1, 0]), child: Pic('tyre-side', w: 28, h: 28, cache: 84)));
}


class Switch2 extends StatelessWidget {
  final bool on;
  const Switch2(this.on, {super.key});
  @override
  Widget build(BuildContext context) => AnimatedContainer(duration: const Duration(milliseconds: 220), width: 58, height: 34, decoration: BoxDecoration(color: on ? C.leaf : const Color(0xFFCBAE9C), borderRadius: BorderRadius.circular(17)), child: Spring(to: on ? 1 : 0, spring: Springs.snap, builder: (_, v, _) => Transform.translate(offset: Offset(4 + v * 24, 4), child: Align(alignment: Alignment.topLeft, child: Container(width: 26, height: 26, decoration: const BoxDecoration(shape: BoxShape.circle, color: C.white))))));
}

/// Settings-style row.
class Row2 extends StatelessWidget {
  final String icon, title;
  final String? sub, value;
  final bool? on;
  final VoidCallback onTap;
  const Row2(this.icon, this.title, {super.key, this.sub, this.value, this.on, required this.onTap});
  @override
  Widget build(BuildContext context) => Tap(
      onTap: onTap, label: [title, ?sub, ?value].join(', '), checked: on, squash: .985,
      child: Container(color: C.white, constraints: const BoxConstraints(minHeight: 64), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11), child: Row(children: [Ico(icon, s: 22, c: C.red), const SizedBox(width: 14), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: ts(17, w: 700, c: C.maroon)), if (sub != null) Text(sub!, style: ts(14, c: C.mute))])), if (value != null) Padding(padding: const EdgeInsets.only(right: 8, left: 8), child: Text(value!, style: ts(15, w: 600, c: C.mute))), on == null ? const Ico('next', s: 18, c: C.maroon) : Switch2(on!)])));
}

class Rows extends StatelessWidget {
  final List<Widget> children;
  const Rows(this.children, {super.key});
  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(rad), child: Column(children: [for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(height: 2), children[i]]]));
}

class Kv extends StatelessWidget {
  final String k, v;
  const Kv(this.k, this.v, {super.key});
  @override
  Widget build(BuildContext context) => MergeSemantics(child: Padding(padding: const EdgeInsets.symmetric(vertical: 7), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: Text(k, style: ts(17, w: 550))), const SizedBox(width: 16), Flexible(child: Text(v, textAlign: TextAlign.right, style: ts(17, w: 700, tab: true)))])));
}

/// Two or more columns that never leave a card alone and stretched.
class Cols extends StatelessWidget {
  final int n;
  final List<Widget> children;
  final double g;
  const Cols(this.n, this.children, {super.key, this.g = gap});
  @override
  Widget build(BuildContext context) => Column(children: [
        for (var i = 0; i < children.length; i += n)
          Padding(padding: EdgeInsets.only(top: i == 0 ? 0 : g), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (var k = 0; k < n; k++) ...[if (k > 0) SizedBox(width: g), Expanded(child: i + k < children.length ? children[i + k] : const SizedBox())]])),
      ]);
}

class CartBtn extends StatelessWidget {
  final Color? fg, bg;
  const CartBtn({super.key, this.fg, this.bg});
  static final key2 = GlobalKey();
  @override
  Widget build(BuildContext context) => Watch((c, s) {
        final n = s.cartCount;
        return Spring(
            key: ValueKey('cart$n'), from: n == 0 ? 1 : 1.35, to: 1, spring: Springs.pop, builder: (_, v, k) => Transform.scale(scale: v, child: k),
            child: Stack(clipBehavior: Clip.none, children: [
              IcoBtn('cart', label: n == 0 ? t('Cart') : t('Cart, {n} tyres', {'n': n}), onTap: () => Go.to(context, '/cart'), bg: bg, fg: fg),
              if (n > 0) Positioned(top: -3, right: -3, child: IgnorePointer(child: ExcludeSemantics(child: Container(constraints: const BoxConstraints(minWidth: 22), height: 22, alignment: Alignment.center, padding: const EdgeInsets.symmetric(horizontal: 5), decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(11), border: Border.all(color: C.butter, width: 2)), child: Text('$n', style: ts(13, w: 800, c: C.white, h: 1)))))),
            ]));
      });
}

/// Slide the tyre along the road to pay.
class RoadSlide extends StatefulWidget {
  final String label;
  final VoidCallback onDone;
  const RoadSlide({super.key, required this.label, required this.onDone});
  @override
  State<RoadSlide> createState() => _RoadSlideState();
}

class _RoadSlideState extends State<RoadSlide> with SingleTickerProviderStateMixin {
  late final c = AnimationController.unbounded(vsync: this);
  bool gone = false;
  double max = 200;
  int notch = 0;
  void _finish() {
    if (gone) return;
    setState(() => gone = true);
    Feel.bolt();
    c.animateTo(max, duration: Duration(milliseconds: calm() ? 0 : 240), curve: Curves.easeOut).whenComplete(widget.onDone);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
      button: true, label: widget.label, onTap: _finish, excludeSemantics: true,
      child: FocusableActionDetector(
          actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _finish())},
          child: LayoutBuilder(builder: (_, b) {
            max = b.maxWidth - 72;
            return GestureDetector(
                onHorizontalDragUpdate: gone ? null : (d) {
                  c.value = (c.value + d.primaryDelta!).clamp(0, max);
                  if (c.value ~/ 26 != notch) {
                    notch = c.value ~/ 26;
                    HapticFeedback.selectionClick();
                  }
                },
                onHorizontalDragEnd: gone ? null : (d) => c.value > max * .82 || d.primaryVelocity! > 1400 && c.value > max * .4 ? _finish() : c.animateWith(SpringSimulation(Springs.soft, c.value, 0, 0)),
                child: AnimatedBuilder(
                    animation: c,
                    builder: (_, _) => Container(
                        height: 76, width: double.infinity, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(color: C.rubber, borderRadius: BorderRadius.circular(26)),
                        child: Stack(alignment: Alignment.centerLeft, children: [
                          Container(width: c.value + 72, decoration: BoxDecoration(color: C.red, borderRadius: BorderRadius.circular(26))),
                          Positioned.fill(child: Opacity(opacity: (1 - c.value / max * 2).clamp(0, 1), child: Padding(padding: const EdgeInsets.only(left: 76, right: 12), child: Center(child: Text(widget.label, textAlign: TextAlign.center, style: ts(18, w: 750, c: C.butter)))))),
                          Transform.translate(offset: Offset(c.value + 4, 0), child: Stack(alignment: Alignment.center, children: [Transform.rotate(angle: c.value / 34, child: const ColorFiltered(colorFilter: brighter, child: Pic('tyre-side', w: 68, h: 68, cache: 200))), const Ico('next', s: 26, w: 3.4, c: C.butter)])),
                        ]))));
          })));
}

/// Round dial that turns like a wheel and clicks from stop to stop. Drag, tap a label, or use the arrow keys.
class Dial extends StatefulWidget {
  final List<String> labels;
  final int value;
  final ValueChanged<int> onChange;
  final double size;
  final Widget center;
  final Color ring, ink;
  final double font;
  const Dial({super.key, required this.labels, required this.value, required this.onChange, required this.size, required this.center, this.ring = const Color(0x1F4B0D16), this.ink = C.maroon, this.font = 17});
  @override
  State<Dial> createState() => _DialState();
}

class _DialState extends State<Dial> with SingleTickerProviderStateMixin {
  late final c = AnimationController.unbounded(vsync: this, value: -widget.value * step);
  double get step => 2 * math.pi / widget.labels.length;
  late int now = widget.value;
  @override
  void didUpdateWidget(Dial o) {
    super.didUpdateWidget(o);
    if (widget.value != now) _to(widget.value);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  int _at(double a) => ((-a / step).round() % widget.labels.length + widget.labels.length) % widget.labels.length;
  void _set(int i) {
    if (i == now) return;
    now = i;
    Feel.tick();
    widget.onChange(i);
  }

  void _to(int i) {
    _set(i);
    var to = -i * step;
    while (to - c.value > math.pi) {
      to -= 2 * math.pi;
    }
    while (c.value - to > math.pi) {
      to += 2 * math.pi;
    }
    calm() ? c.value = to : c.animateWith(SpringSimulation(Springs.soft, c.value, to, c.velocity));
  }

  double _ang(Offset p) => math.atan2(p.dy - widget.size / 2, p.dx - widget.size / 2);
  double _last = 0, _v = 0;
  Duration? _tm;
  @override
  Widget build(BuildContext context) {
    final n = widget.labels.length, s = widget.size;
    return Semantics(
        container: true, slider: true, value: widget.labels[now], increasedValue: widget.labels[(now + 1) % n], decreasedValue: widget.labels[(now - 1 + n) % n], onIncrease: () => _to((now + 1) % n), onDecrease: () => _to((now - 1 + n) % n),
        child: FocusableActionDetector(
            shortcuts: const {SingleActivator(LogicalKeyboardKey.arrowRight): DirectionalFocusIntent(TraversalDirection.right), SingleActivator(LogicalKeyboardKey.arrowLeft): DirectionalFocusIntent(TraversalDirection.left)},
            actions: {DirectionalFocusIntent: CallbackAction<DirectionalFocusIntent>(onInvoke: (i) => _to((now + (i.direction == TraversalDirection.right ? 1 : -1) + n) % n))},
            child: RawGestureDetector(
                gestures: {
                  _Eager: GestureRecognizerFactoryWithHandlers<_Eager>(_Eager.new, (g) {
                    g.onStart = (d) {
                      c.stop();
                      _last = _ang(d.localPosition);
                      _v = 0;
                    };
                    g.onUpdate = (d) {
                      var k = _ang(d.localPosition) - _last;
                      if (k > math.pi) k -= 2 * math.pi;
                      if (k < -math.pi) k += 2 * math.pi;
                      _last = _ang(d.localPosition);
                      final dt = d.sourceTimeStamp != null && _tm != null ? (d.sourceTimeStamp! - _tm!).inMicroseconds / 1e6 : .016;
                      _tm = d.sourceTimeStamp;
                      if (dt > 0) _v = _v * .6 + k / dt * .4;
                      c.value += k;
                      _set(_at(c.value));
                    };
                    g.onEnd = (d) => _to(_at(c.value + _v.clamp(-9.0, 9.0) * .18));
                  })
                },
                child: SizedBox.square(
                    dimension: s,
                    child: AnimatedBuilder(
                        animation: c,
                        child: Pic('tyre-side', w: s * .66, h: s * .66, cache: 600),
                        builder: (_, k) => Stack(alignment: Alignment.center, children: [
                              Container(decoration: BoxDecoration(shape: BoxShape.circle, color: widget.ring)),
                              Transform.rotate(angle: c.value, child: k),
                              for (var i = 0; i < n; i++)
                                () {
                                  final a = c.value + i * step - math.pi / 2, up = (1 + math.cos(c.value + i * step)) / 2, on = i == now;
                                  return Transform.translate(offset: Offset(math.cos(a), math.sin(a)) * s * .415, child: Tap(onTap: () => _to(i), label: widget.labels[i], selected: on, child: Container(constraints: const BoxConstraints(minWidth: 44, minHeight: 44), padding: const EdgeInsets.symmetric(horizontal: 8), decoration: BoxDecoration(color: on ? C.maroon : null, borderRadius: BorderRadius.circular(14)), child: Center(widthFactor: 1, heightFactor: 1, child: Text(widget.labels[i], style: ts(widget.font, w: 800, c: on ? C.butter : widget.ink.withValues(alpha: .72 + up * .28)))))));
                                }(),
                              widget.center,
                            ]))))));
  }
}

class _Eager extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    // Wins over the page scroll at once, but a plain tap on a label still goes through.
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(PointerDeviceKind k, double? s) => globalDistanceMoved.abs() > 5;
}

/// PIN code sheet, used wherever delivery matters.
void pinSheet(BuildContext context) => sheet(context, t('Where are you?'), (c) => const _Pin());

class _Pin extends StatefulWidget {
  const _Pin();
  @override
  State<_Pin> createState() => _PinState();
}

class _PinState extends State<_Pin> {
  final c = TextEditingController(text: store.pin);
  @override
  Widget build(BuildContext context) {
    final z = zones[c.text], rate = deliveryRate(c.text);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(t('Your PIN code tells us how fast we can reach you and what it costs.'), style: ts(16, c: C.mute)),
      Field(t('PIN code'), c, digits: true, max: 6, size: 26, onChanged: (_) => setState(() {})),
      const SizedBox(height: 10),
      Wrap(spacing: gap, runSpacing: gap, children: [for (final e in zones.entries) Chip2(t(e.value.area).split(',').first, on: c.text == e.key, onTap: () => setState(() => c.text = e.key))]),
      const SizedBox(height: 14),
      if (c.text.length == 6) Tile(bg: z == null ? C.blush : C.mint, padding: const EdgeInsets.all(16), child: Text(z == null ? t('We do not serve this PIN yet') : canPickup(c.text) ? t('Delivery ₹{p} a tyre. We can also collect your car.', {'p': rate!}) : t('Delivery ₹{p} a tyre. Too far to collect your car.', {'p': rate!}), style: ts(16, w: 650))),
      const SizedBox(height: 14),
      Btn(t('Use this PIN'), full: true, onTap: c.text.length != 6 ? null : () {
        store.set((s) => s.pin = c.text);
        Feel.bolt();
        Navigator.pop(context);
      }),
    ]);
  }
}
