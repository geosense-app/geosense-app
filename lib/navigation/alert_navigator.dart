import 'package:flutter/material.dart';
import 'package:geosense_korelasi/pages/guard_alert/disaster_alert_page.dart';

/// Navigator global agar Guard Alert bisa dibuka dari mana saja
/// (tombol navbar, kejadian baru, atau ketukan notifikasi).
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class AlertNavigator {
  AlertNavigator._();

  static bool _isOpen = false;

  static Future<void> open() async {
    if (_isOpen) return;

    final nav = appNavigatorKey.currentState;
    if (nav == null) {
      // Navigator belum siap (mis. aplikasi baru dibuka dari full-screen intent).
      WidgetsBinding.instance.addPostFrameCallback((_) => open());
      return;
    }

    _isOpen = true;
    try {
      await nav.push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/guard-alert'),
          fullscreenDialog: true,
          builder: (_) => const DisasterAlertPage(),
        ),
      );
    } finally {
      _isOpen = false;
    }
  }
}
