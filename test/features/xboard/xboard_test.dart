import 'package:fl_clash/features/xboard/xboard_config.dart';
import 'package:fl_clash/features/xboard/xboard_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('xboard config helpers', () {
    test('normalizeXboardUrl removes trailing slash', () {
      expect(
        normalizeXboardUrl('https://panelx.aihu003.icu/'),
        'https://panelx.aihu003.icu',
      );
      expect(
        normalizeXboardUrl('https://panelx.aihu003.icu'),
        'https://panelx.aihu003.icu',
      );
    });

    test('ensureClashMetaFlag appends flag=meta when missing', () {
      expect(
        ensureClashMetaFlag('https://panelx.aihu003.icu/api/v1/client/subscribe?token=abc'),
        'https://panelx.aihu003.icu/api/v1/client/subscribe?token=abc&flag=meta',
      );
      expect(
        ensureClashMetaFlag('https://panelx.aihu003.icu/s/abc?flag=clash'),
        'https://panelx.aihu003.icu/s/abc?flag=clash',
      );
    });
  });

  group('xboard models', () {
    test('formatCents formats CNY amounts accurately', () {
      expect(formatCents(0), '¥0.00');
      expect(formatCents(1990), '¥19.90');
      expect(formatCents(10005), '¥100.05');
    });

    test('stripHtmlTags extracts readable text', () {
      expect(stripHtmlTags('<p>Hello<br/>World</p>'), 'Hello\nWorld');
    });

    test('XboardSession serializes round-trip', () {
      const session = XboardSession(
        authData: 'Bearer token123',
        email: 'test@example.com',
        token: 'abc',
        managedProfileId: 42,
      );
      final restored = XboardSession.fromJson(session.toJson());
      expect(restored.authData, 'Bearer token123');
      expect(restored.email, 'test@example.com');
      expect(restored.managedProfileId, 42);
      expect(restored.isValid, isTrue);
    });

    test('XboardPlan collects available billing periods', () {
      final plan = XboardPlan.fromJson({
        'id': 1,
        'name': 'Standard',
        'transfer_enable': 100,
        'month_price': 1500,
        'year_price': 15000,
        'quarter_price': null,
      });
      expect(plan.availablePeriods.length, 2);
      expect(plan.lowestPrice, 1500);
    });

    test('XboardCoupon computes fixed and percentage discounts', () {
      const fixed = XboardCoupon(code: 'OFF5', type: 1, value: 500);
      expect(fixed.discountFor(1500), 500);
      expect(fixed.discountFor(300), 300);

      const percent = XboardCoupon(code: 'HALF', type: 2, value: 20);
      expect(percent.discountFor(1500), 300);
    });

    test('XboardSubscribeInfo computes usage ratio and active status', () {
      final futureTs =
          DateTime.now().add(const Duration(days: 30)).millisecondsSinceEpoch ~/
          1000;
      final sub = XboardSubscribeInfo.fromJson({
        'plan_id': 2,
        'u': 25,
        'd': 25,
        'transfer_enable': 100,
        'expired_at': futureTs,
        'subscribe_url': 'https://panelx.aihu003.icu/s/token',
      });
      expect(sub.hasActivePlan, isTrue);
      expect(sub.usageRatio, 0.5);
    });
  });
}
