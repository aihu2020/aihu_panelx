import 'package:fl_clash/features/xboard/views/markdown_view.dart';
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
      expect(sub.remainingRatio, 0.5);
      expect(sub.isLowTraffic, isFalse);
      expect(sub.isExpiringSoon(), isFalse);
    });

    test('XboardSubscribeInfo flags expiry within 7 days and traffic <= 20%', () {
      final now = DateTime.now().toUtc();
      final sixDaysLater =
          now.add(const Duration(days: 6, hours: 1)).millisecondsSinceEpoch ~/
          1000;
      final soonSub = XboardSubscribeInfo.fromJson({
        'plan_id': 3,
        'u': 50,
        'd': 30,
        'transfer_enable': 100,
        'expired_at': sixDaysLater,
      });
      expect(soonSub.isExpiringSoon(now), isTrue);
      expect(soonSub.remainingDays(now), 7);
      expect(soonSub.remainingBytes, 20);
      expect(soonSub.remainingRatio, closeTo(0.20, 0.0001));
      expect(soonSub.isLowTraffic, isTrue);

      final eightDaysLater =
          now.add(const Duration(days: 8)).millisecondsSinceEpoch ~/ 1000;
      final healthySub = XboardSubscribeInfo.fromJson({
        'plan_id': 3,
        'u': 30,
        'd': 40,
        'transfer_enable': 100,
        'expired_at': eightDaysLater,
      });
      expect(healthySub.isExpiringSoon(now), isFalse);
      expect(healthySub.isLowTraffic, isFalse);
    });
  });

  group('xboard markdown helpers', () {
    test('normalizeMarkdownSource normalizes line breaks and HTML breaks', () {
      expect(
        normalizeMarkdownSource('<p>**Hello**<br/>World &amp; `code`</p>'),
        '**Hello**\nWorld & `code`',
      );
      expect(
        normalizeMarkdownSource('## Title\r\n- item 1\r\n- item 2'),
        '## Title\n- item 1\n- item 2',
      );
      expect(
        normalizeMarkdownSource(
          '<h3>Notice</h3><p><b>Bold</b> and <a href="https://example.com">link</a></p>',
        ),
        '### Notice\n\n**Bold** and [link](https://example.com)',
      );
    });
  });
}
