// Reaching a service partner: call, WhatsApp, and sending your live location.
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/i18n.dart';
import '../data/partners.dart';
import 'kit.dart';
import 'theme.dart';

Future<void> _open(BuildContext context, Uri u) async {
  var ok = false;
  try {
    ok = await launchUrl(u, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) toast(context, t('This device could not open that. The number is {p}.', {'p': u.path.replaceAll('/', '')}));
}

void callPartner(BuildContext context, Partner p) => _open(context, Uri(scheme: 'tel', path: p.phone.replaceAll(' ', '')));

void whatsappPartner(BuildContext context, Partner p, String text) => _open(context, Uri.https('wa.me', '/${p.whatsapp}', {'text': text}));

/// Where the phone is now, or null with a message saying why not.
Future<({double lat, double lng})?> whereAmI(BuildContext context) async {
  void no(String why) {
    if (context.mounted) toast(context, t(why));
  }

  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      no('Location is switched off. Turn it on and try again.');
      return null;
    }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
      no('We need permission to see your location. You can also type the address.');
      return null;
    }
    final at = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)));
    return (lat: at.latitude, lng: at.longitude);
  } catch (_) {
    no('We could not find your location. Please type the address.');
    return null;
  }
}

String mapLink(double lat, double lng) => 'https://maps.google.com/?q=${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';

/// The number in large figures, with Call and WhatsApp.
class ContactRow extends StatelessWidget {
  final Partner p;
  final String message;
  const ContactRow(this.p, {super.key, this.message = 'Hello, I am writing from the Tyre It app.'});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(p.phone, style: ts(24, w: 800, tab: true)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          Btn(t('Call'), sm: true, kind: Kind.red, icon: 'call', onTap: () => callPartner(context, p)),
          Btn('WhatsApp', sm: true, kind: Kind.marigold, icon: 'chat', onTap: () => whatsappPartner(context, p, t(message))),
        ]),
      ]);
}

/// Sends the live location to the service partner on WhatsApp, for quick delivery (client change 18).
class ShareLocation extends StatefulWidget {
  final Partner p;
  final String note;
  final void Function(double lat, double lng)? onFound;
  const ShareLocation(this.p, {super.key, this.note = 'Please deliver here.', this.onFound});
  @override
  State<ShareLocation> createState() => _ShareLocationState();
}

class _ShareLocationState extends State<ShareLocation> {
  bool busy = false;

  Future<void> send() async {
    setState(() => busy = true);
    final at = await whereAmI(context);
    if (!mounted) return;
    setState(() => busy = false);
    if (at == null) return;
    widget.onFound?.call(at.lat, at.lng);
    whatsappPartner(context, widget.p, '${t(widget.note)}\n${mapLink(at.lat, at.lng)}');
  }

  @override
  Widget build(BuildContext context) => Btn(busy ? t('Finding you…') : t('Share my location on WhatsApp'), full: true, kind: Kind.dark, icon: 'pin', onTap: busy ? null : send);
}
