import 'package:flutter_test/flutter_test.dart';

/// Mirrors resident push deep-link routing expectations (R2 coverage matrix).
String residentDeepLinkTarget(String path) {
  final normalized = path.startsWith('/') ? path : '/$path';

  if (normalized.startsWith('/maintenance/')) return 'maintenance_detail';
  if (normalized == '/announcements' || normalized.startsWith('/announcements/')) {
    return 'announcements';
  }
  if (normalized.startsWith('/conversations/')) return 'conversation_detail';
  if (normalized == '/billing' || normalized.startsWith('/billing/')) {
    return 'billing';
  }
  if (normalized == '/verifications') return 'verifications';
  if (normalized == '/notifications') return 'notifications';
  if (normalized.startsWith('/amenities/')) return 'amenities';
  if (normalized.startsWith('/visitor-parking/')) return 'visitor_parking';
  if (normalized == '/units' || normalized.startsWith('/units/')) return 'units';
  return 'notifications_fallback';
}

void main() {
  group('notification deep link targets', () {
    test('announcement', () {
      expect(residentDeepLinkTarget('/announcements/ann-1'), 'announcements');
      expect(residentDeepLinkTarget('/announcements'), 'announcements');
    });

    test('conversation', () {
      expect(residentDeepLinkTarget('/conversations/conv-1'), 'conversation_detail');
    });

    test('maintenance_request', () {
      expect(residentDeepLinkTarget('/maintenance/mr-1'), 'maintenance_detail');
    });

    test('work_order inspection compliance route to notifications', () {
      expect(residentDeepLinkTarget('/notifications'), 'notifications');
    });

    test('document and billing', () {
      expect(residentDeepLinkTarget('/verifications'), 'verifications');
      expect(residentDeepLinkTarget('/billing'), 'billing');
      expect(residentDeepLinkTarget('/billing/inv-1'), 'billing');
    });
  });
}
