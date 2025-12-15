import 'dart:html' as html;

import 'package:flutter/foundation.dart' show kIsWeb;

class NotificationService {
  static bool _permissionGranted = false;

  // Request permission for browser notifications
  static Future<void> requestPermission() async {
    if (!kIsWeb) return;

    try {
      final permission = html.Notification.permission;

      if (permission == 'granted') {
        _permissionGranted = true;
        return;
      }

      if (permission != 'denied') {
        final result = await html.Notification.requestPermission();
        _permissionGranted = result == 'granted';
      }
    } catch (e) {
      print('Error requesting notification permission: $e');
    }
  }

  // Show notification
  static void showNotification(String title, String body, {String? icon}) {
    if (!kIsWeb || !_permissionGranted) return;

    try {
      html.Notification(title, body: body, icon: icon ?? '/icons/Icon-192.png');

      // Play notification sound
      _playNotificationSound();
    } catch (e) {
      print('Error showing notification: $e');
    }
  }

  // Play notification sound
  static void _playNotificationSound() {
    try {
      final audio = html.AudioElement();
      // Simple beep sound
      audio.src =
          'data:audio/wav;base64,UklGRnoGAABXQVZFZm10IBAAAAABAAEAQB8AAEAfAAABAAgAZGF0YQoGAACBhYqFbF1fdJivrJBhNjVgodDbq2EcBj+a2/LDciUFLIHO8tiJNwgZaLvt559NEAxQp+PwtmMcBjiR1/LMeSwFJHfH8N2QQAoUXrTp66hVFApGn+DyvmwhBSuBzfLZiTYIG2m98OScTgwNUrDk77ZiGwY4ktjyzHkrBSR3yPDekEAKFF605+uoVRQKRp/g8r5sIQUrgc3y2Yk2CBtpvfDknE4MDVKw5O+2YhsGOJLY8sx5KwUkd8jw3pBACh';
      audio.volume = 0.3;
      audio.play().then((_) {}).catchError((e) {
        print('Error playing sound: $e');
        return null;
      });
    } catch (e) {
      // Silently fail if audio doesn't work
    }
  }

  // Check if notifications are supported
  static bool isSupported() {
    if (!kIsWeb) return false;
    try {
      return html.Notification.supported;
    } catch (e) {
      return false;
    }
  }

  // Get permission status
  static String getPermissionStatus() {
    if (!kIsWeb) return 'not-supported';
    try {
      return html.Notification.permission ?? 'default';
    } catch (e) {
      return 'not-supported';
    }
  }
}
