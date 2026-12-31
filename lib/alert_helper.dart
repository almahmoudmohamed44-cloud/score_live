import 'package:flutter/material.dart';

class MatchAlertService {
  static bool alertsEnabled = false;

  static Future<void> toggleAlerts(BuildContext context) async {
    alertsEnabled = !alertsEnabled;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: alertsEnabled ? const Color(0xFF054239) : null,
        content: Text(
          alertsEnabled
              ? '🔔 تم تفعيل تنبيهات الأهداف وبداية المباريات'
              : '🔕 تم إيقاف التنبيهات',
        ),
      ),
    );
  }

  static void playKickoffTone() {}
  static void playGoalTone() {}

  static void showNotification(String title, String body, {required bool isGoal}) {}
}
