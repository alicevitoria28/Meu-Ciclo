import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/constants.dart';
import '../data/database.dart';

class SosService {
  static Future<Position?> currentPosition() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return null;
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 8),
      );
    } catch (_) {
      return null;
    }
  }

  static String mapsLink(Position p) => 'https://maps.google.com/?q=${p.latitude},${p.longitude}';

  /// Liga direto para a polícia. Android: liga na hora. iOS: o sistema pede uma confirmação.
  static Future<void> callPolice() async {
    final ok = await FlutterPhoneDirectCaller.callNumber(Phones.police);
    if (ok != true) await launchUrl(Uri.parse('tel:${Phones.police}'));
  }

  static Future<void> callWomenLine() async {
    final ok = await FlutterPhoneDirectCaller.callNumber(Phones.womenLine);
    if (ok != true) await launchUrl(Uri.parse('tel:${Phones.womenLine}'));
  }

  /// Abre o SMS já pronto, com localização, para todos os contatos de emergência.
  /// (iOS e Android não permitem envio 100% silencioso por apps de loja: a pessoa toca em "enviar".)
  static Future<bool> alertContacts() async {
    final contacts = await AppDatabase.instance.contacts();
    if (contacts.isEmpty) return false;
    final pos = await currentPosition();
    final loc = pos == null ? 'Não consegui obter minha localização.' : 'Minha localização: ${mapsLink(pos)}';
    final msg = 'SOCORRO! Estou em perigo e preciso de ajuda agora. $loc';
    final numbers = contacts.map((c) => c.phone.replaceAll(RegExp(r'[^0-9+]'), '')).join(',');
    final uri = Uri(scheme: 'sms', path: numbers, queryParameters: {'body': msg});
    return launchUrl(uri);
  }
}
