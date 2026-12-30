import 'package:flutter/widgets.dart';
import 'package:path_drawing/path_drawing.dart';

String _o(double x, double y, double r) => 'M${x - r} ${y}a$r $r 0 1 0 ${2 * r} 0a$r $r 0 1 0 ${-2 * r} 0';

/// Drawn for Tyre It. [s] = stroked part, [f] = filled part.
final _p = <String, ({String s, String f})>{
  'home': (s: '', f: 'M3.5 11 12 3.8l8.5 7.2v8a1.8 1.8 0 0 1-1.8 1.8h-4V15H9.300v5.8h-4A1.8 1.8 0 0 1 3.5 19z'),
  'shop': (s: '${_o(12, 12, 9)}${_o(12, 12, 4)}M12 3v3M12 18v3M3 12h3M18 12h3M5.6 5.6l2.2 2.2M16.2 16.2l2.2 2.2M18.4 5.6l-2.2 2.2M7.8 16.2l-2.2 2.2', f: ''),
  'box': (s: 'M12 3l8 4.2v9.6L12 21l-8-4.2V7.2zM4.3 7.3L12 11.3l7.7-4M12 11.5V21', f: ''),
  'user': (s: '', f: '${_o(12, 8, 4)}M4 20.5c.6-4.2 4-6.3 8-6.3s7.4 2.1 8 6.3z'),
  'cart': (s: 'M3 4h2.5l2.3 11h10l2.2-8H6.3', f: '${_o(9.5, 19.3, 1.7)}${_o(16.8, 19.3, 1.7)}'),
  'back': (s: 'M14.5 5l-7 7 7 7', f: ''), 'next': (s: 'M9.5 5l7 7-7 7', f: ''), 'down': (s: 'M5 9.5l7 7 7-7', f: ''), 'x': (s: 'M6 6l12 12M18 6L6 18', f: ''), 'tick': (s: 'M5 12.5l4.7 4.7L19 7.5', f: ''), 'plus': (s: 'M12 5v14M5 12h14', f: ''), 'minus': (s: 'M5 12h14', f: ''),
  'search': (s: '${_o(10.8, 10.8, 6.3)}M15.7 15.7l4.6 4.6', f: ''), 'heart': (s: 'M12 20S3.5 15 3.5 8.900A4.6 4.6 0 0 1 12 6.5a4.6 4.6 0 0 1 8.5 2.4C20.5 15 12 20 12 20z', f: ''), 'heartf': (s: 'M12 20S3.5 15 3.5 8.900A4.6 4.6 0 0 1 12 6.5a4.6 4.6 0 0 1 8.5 2.4C20.5 15 12 20 12 20z', f: 'M12 20S3.5 15 3.5 8.900A4.6 4.6 0 0 1 12 6.5a4.6 4.6 0 0 1 8.5 2.4C20.5 15 12 20 12 20z'),
  'pin': (s: '', f: 'M12 21.5S5 15 5 9.700a7 7 0 0 1 14 0C19 15 12 21.5 12 21.5z${_o(12, 9.6, 2.6)}'),
  'scan': (s: 'M4 8.5V6a2 2 0 0 1 2-2h2.5M15.5 4H18a2 2 0 0 1 2 2v2.5M20 15.5V18a2 2 0 0 1-2 2h-2.5M8.5 20H6a2 2 0 0 1-2-2v-2.5M4 12h16', f: ''),
  'spanner': (s: '', f: 'M20.3 6.9L17 10.2l-3.2-3.2 3.3-3.3a5.2 5.2 0 0 0-6.7 6.7l-6.8 6.8a2.26 2.26 0 0 0 3.2 3.2l6.8-6.8a5.2 5.2 0 0 0 6.7-6.7z'),
  'key': (s: '${_o(8, 15.5, 4.5)}M11.5 12.5l8-8M16 8l3 3', f: ''), 'filter': (s: 'M4 7h9M19 7h1M4 17h1M11 17h9M16 4.5v5M8 14.5v5', f: ''), 'compare': (s: 'M8 4v16M8 4L4.5 7.5M8 4l3.5 3.5M16 20V4M16 20l-3.5-3.5M16 20l3.5-3.5', f: ''),
  'call': (s: '', f: 'M6.6 3.5 9.4 3.2l1.9 4.6-2.2 1.7a12.5 12.5 0 0 0 5.4 5.4l1.7-2.2 4.6 1.9-.3 2.8c-.2 1.8-1.7 3.2-3.5 3.1C9.6 20 4 14.4 3.5 7c-.1-1.800 1.300-3.300 3.100-3.500z'),
  'chat': (s: 'M12 3.800a8.200 8.200 0 0 0-7.100 12.300L3.800 20.200l4.200-1.100A8.200 8.200 0 1 0 12 3.800zM8.500 10h7M8.500 13.800h4.500', f: ''),
  'bin': (s: 'M4.5 7h15M9.5 7V4.5h5V7M6.5 7l1 13h9l1-13', f: ''), 'globe': (s: '${_o(12, 12, 8.5)}M3.5 12h17M12 3.5c5 5.5 5 11.5 0 17M12 3.5c-5 5.5-5 11.5 0 17', f: ''), 'bell': (s: 'M6 16.5V11a6 6 0 0 1 12 0v5.5l1.5 2h-15zM10 21h4', f: ''), 'sound': (s: 'M4 9.5v5h3.5L12 18.5v-13L7.5 9.5zM15.5 9a4.2 4.2 0 0 1 0 6M18 6.5a8 8 0 0 1 0 11', f: ''), 'doc': (s: 'M6 3.5h8l4.5 4.5v12.5H6zM9 12h6M9 16h6', f: ''),
  'help': (s: '${_o(12, 12, 8.5)}M9.7 9.700A2.5 2.5 0 1 1 12 13v1.2M12 17v.1', f: ''), 'lock': (s: 'M6 10.5h12v10H6zM8.5 10.5V8a3.5 3.5 0 0 1 7 0v2.5', f: ''), 'car': (s: 'M4 16.5v-4l2-5.5h12l2 5.5v4zM4 12.5h16M6.5 16.5V19M17.5 16.5V19', f: ''), 'flask': (s: 'M9 3.5h6M10 3.5v6L5 19a1.5 1.5 0 0 0 1.3 2h11.4a1.5 1.5 0 0 0 1.3-2l-5-9.5v-6M7.5 15h9', f: ''), 'cam': (s: 'M4 8h3.5L9 5.5h6L16.5 8H20v11H4z${_o(12, 13, 3.3)}', f: ''), 'clock': (s: '${_o(12, 12, 8.5)}M12 7v5.3l3.5 2', f: ''),
  'share': (s: 'M12 14V4M8 7.500L12 3.5l4 4M5 12v7.5h14V12', f: ''), 'ruler': (s: 'M3.5 15.500L15.500 3.5l5 5L8.500 20.5zM7 12l2 2M10 9l2.500 2.500M13 6l2 2', f: ''), 'drop': (s: 'M12 3.5S5.500 11 5.500 15a6.500 6.500 0 0 0 13 0C18.500 11 12 3.5 12 3.5z', f: ''), 'shield': (s: 'M12 3.5l7.5 3v5.500c0 4.500-3.200 7.500-7.500 9-4.300-1.500-7.500-4.500-7.500-9V6.500zM8.500 12l2.500 2.500 4.500-5', f: ''), 'gauge': (s: 'M4.600 17.500a8.800 8.800 0 1 1 14.800 0M12 14l4-5', f: _o(12, 14, 1.7)), 'phone': (s: 'M7 3.5h10v17H7zM11 17.700h2', f: ''), 'gift': (s: 'M4 9h16v4H4zM5.500 13v7.500h13V13M12 9v11.500M12 9S7 8.500 7.500 5.500 12 5 12 9s4-6.500 4.500-3.500S12 9 12 9', f: ''), 'refresh': (s: 'M19 12a7 7 0 1 1-2.200-5.100M19.500 3.500v4.500H15', f: ''),
};
final _cache = <String, Path>{};
Path _path(String d) => _cache[d] ??= (parseSvgPathData(d)..fillType = PathFillType.evenOdd);

class Ico extends StatelessWidget {
  final String n;
  final double s, w;
  final Color? c;
  const Ico(this.n, {super.key, this.s = 24, this.w = 2.4, this.c});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(s), painter: _I(n, c ?? DefaultTextStyle.of(context).style.color ?? const Color(0xFF4B0D16), w));
}

class _I extends CustomPainter {
  final String n;
  final Color c;
  final double w;
  _I(this.n, this.c, this.w);
  @override
  void paint(Canvas k, Size s) {
    final p = _p[n];
    assert(p != null, 'No icon called $n');
    if (p == null) return;
    k.scale(s.width / 24);
    if (p.f.isNotEmpty) k.drawPath(_path(p.f), Paint()..color = c);
    if (p.s.isNotEmpty) {
      k.drawPath(_path(p.s), Paint()
        ..color = c
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round);
    }
  }

  @override
  bool shouldRepaint(_I o) => o.n != n || o.c != c || o.w != w;
}
