import 'package:fl_clash/common/app_localizations.dart';
import 'package:flutter/widgets.dart';

class XboardStrings {
  const XboardStrings._(this.isZh);

  final bool isZh;

  static XboardStrings of(BuildContext context) {
    final locale = Localizations.maybeLocaleOf(context);
    final code = locale?.languageCode ?? currentAppLocalizations.localeName;
    return XboardStrings._(code.startsWith('zh'));
  }

  static XboardStrings get current =>
      XboardStrings._(currentAppLocalizations.localeName.startsWith('zh'));

  String get login => isZh ? '登录' : 'Sign In';
  String get register => isZh ? '注册' : 'Register';
  String get resetPassword => isZh ? '找回密码' : 'Reset Password';
  String get email => isZh ? '邮箱' : 'Email';
  String get emailHint => isZh ? '请输入邮箱地址' : 'Enter your email';
  String get password => isZh ? '密码' : 'Password';
  String get passwordHint => isZh ? '请输入密码' : 'Enter your password';
  String get newPassword => isZh ? '新密码' : 'New Password';
  String get confirmPassword => isZh ? '确认密码' : 'Confirm Password';
  String get emailCode => isZh ? '邮箱验证码' : 'Email Code';
  String get emailCodeHint => isZh ? '请输入 6 位验证码' : 'Enter verification code';
  String get sendCode => isZh ? '获取验证码' : 'Send Code';
  String retryAfter(int seconds) => isZh ? '${seconds}s 后重试' : '${seconds}s';
  String get inviteCode => isZh ? '邀请码' : 'Invite Code';
  String get inviteCodeOptional =>
      isZh ? '邀请码（选填）' : 'Invite code (optional)';
  String get inviteCodeRequired =>
      isZh ? '请输入邀请码（必填）' : 'Enter invite code (required)';
  String get emailRequired => isZh ? '请输入有效的邮箱地址' : 'Enter a valid email';
  String get passwordTooShort =>
      isZh ? '密码长度不能少于 6 位' : 'Password must be at least 6 characters';
  String get passwordMismatch =>
      isZh ? '两次输入的密码不一致' : 'Passwords do not match';
  String get codeRequired => isZh ? '请输入邮箱验证码' : 'Enter the verification code';
  String get codeSent =>
      isZh ? '验证码已发送，请查收邮件' : 'Verification code sent to your email';
  String get resetSuccess =>
      isZh ? '密码重置成功，请使用新密码登录' : 'Password reset successful, please sign in';
  String get loginSuccess => isZh ? '登录成功' : 'Signed in successfully';
  String get registerSuccess => isZh ? '注册成功，正在同步订阅' : 'Registered successfully';
  String get sessionExpired =>
      isZh ? '登录状态已过期，请重新登录' : 'Session expired, please sign in again';
  String get networkError =>
      isZh ? '网络连接失败，请稍后重试' : 'Network request failed, please try again';

  String get shop => isZh ? '套餐' : 'Plans';
  String get account => isZh ? '我的账号' : 'Account';
  String get walletBalance => isZh ? '账户余额' : 'Balance';
  String get buyCdkRecharge => isZh ? '购买 CDK 充值' : 'Buy CDK';
  String get redeemCdk => isZh ? '兑换 CDK' : 'Redeem CDK';
  String get cdkCode => isZh ? 'CDK 兑换码' : 'CDK Code';
  String get cdkCodeHint =>
      isZh ? '请输入购买的 CDK 卡密' : 'Enter your CDK gift card code';
  String get cdkRedeemSuccess => isZh ? 'CDK 兑换成功' : 'CDK redeemed successfully';
  String get cdkEmpty => isZh ? '请输入 CDK 卡密' : 'Please enter a CDK code';
  String get cdkGuide => isZh
      ? '本站采用 CDK 余额充值方式：先点击「购买 CDK 充值」前往商店获取卡密，再返回此处点击「兑换 CDK」即可到账。'
      : 'Top up your balance by purchasing a CDK in the store, then redeem it here.';
  String get notices => isZh ? '系统公告' : 'Announcements';
  String get noNotices => isZh ? '暂无公告' : 'No announcements yet';
  String get latestNotice => isZh ? '最新公告' : 'Announcement';
  String get syncSubscription => isZh ? '刷新订阅' : 'Sync Subscription';
  String get syncing => isZh ? '同步中...' : 'Syncing...';
  String get syncSuccess => isZh ? '订阅已更新' : 'Subscription synced';
  String get noActivePlan => isZh ? '暂无有效套餐' : 'No Active Plan';
  String get noActivePlanDesc =>
      isZh ? '请先前往套餐页购买订阅后再连接' : 'Purchase a plan to fetch nodes';
  String get expired => isZh ? '已过期' : 'Expired';
  String get unlimitedTime => isZh ? '长期有效' : 'Never expires';
  String daysLeft(int days) => isZh ? '剩余 $days 天' : '$days days left';
  String resetInDays(int days) =>
      isZh ? '$days 天后重置流量' : 'Resets in $days days';
  String get goBuyPlan => isZh ? '选购套餐' : 'Browse Plans';
  String get logout => isZh ? '退出登录' : 'Sign Out';
  String get logoutConfirm => isZh
      ? '退出登录将断开当前代理连接并清除本地订阅，确定继续吗？'
      : 'Signing out disconnects the proxy and clears the synced profile. Continue?';

  String get plansTitle => isZh ? '订阅套餐' : 'Subscription Plans';
  String get noPlans => isZh ? '暂无可购套餐' : 'No plans available';
  String get selectPeriod => isZh ? '选择订阅周期' : 'Select Billing Cycle';
  String get buyNow => isZh ? '立即购买' : 'Subscribe';
  String get confirmOrder => isZh ? '确认订单' : 'Confirm Order';
  String get couponCode => isZh ? '优惠券（选填）' : 'Coupon (optional)';
  String get applyCoupon => isZh ? '验证' : 'Apply';
  String get couponApplied => isZh ? '优惠券已生效' : 'Coupon applied';
  String get originalPrice => isZh ? '套餐原价' : 'Plan Price';
  String get discount => isZh ? '优惠抵扣' : 'Discount';
  String get payableAmount => isZh ? '应付金额' : 'Total Due';
  String get currentBalance => isZh ? '当前余额' : 'Current Balance';
  String get insufficientBalance =>
      isZh ? '余额不足，请先购买并兑换 CDK 充值' : 'Insufficient balance. Recharge via CDK first.';
  String balanceShortfall(String amount) =>
      isZh ? '还差 $amount，请先购买 CDK 充值后完成开通' : 'Short by $amount. Top up via CDK first.';
  String get payWithBalance => isZh ? '使用余额立即开通' : 'Pay with Balance';
  String get purchaseSuccess =>
      isZh ? '套餐开通成功，正在同步最新节点' : 'Plan activated! Syncing subscription...';
  String get orders => isZh ? '我的订单' : 'Orders';
  String get noOrders => isZh ? '暂无订单记录' : 'No orders yet';
  String get pendingOrderTip => isZh
      ? '你有未支付订单，请先使用余额支付或取消后再下单'
      : 'You have an unpaid order. Pay or cancel it before creating a new one.';
  String get cancelOrder => isZh ? '取消订单' : 'Cancel';
  String get payOrder => isZh ? '余额支付' : 'Pay Now';
  String get orderCancelled => isZh ? '订单已取消' : 'Order cancelled';
  String get refresh => isZh ? '刷新' : 'Refresh';
  String get close => isZh ? '关闭' : 'Close';
  String get updateProxyEnabledTip => isZh
      ? '为了保证更新顺利，已自动开启代理加速'
      : 'Proxy acceleration enabled automatically for a smooth update';
  String get updateProxyExpiredTip => isZh
      ? '您的订阅已过期，无法开启代理加速更新'
      : 'Your subscription has expired; cannot enable proxy acceleration for update';
  String get loginRequiredTitle => isZh ? '登录或注册账号' : 'Sign In or Register';
  String get loginRequiredSubtitle => isZh
      ? '登录后即可同步订阅并开启加速'
      : 'Sign in to sync your subscription and connect';
  String planExpireSoonDays(int days) => isZh
      ? '套餐倒计时：距离到期仅剩 $days 天，请及时续费'
      : 'Plan expires in $days day(s). Please renew soon.';
  String planExpireSoonHours(int hours) => isZh
      ? '套餐倒计时：距离到期不足 1 天（约 $hours 小时），请及时续费'
      : 'Plan expires in about $hours hour(s). Please renew soon.';
  String trafficLowWarning(String remaining, int percent) => isZh
      ? '流量预警：剩余流量不足 20%（剩余 $remaining，约 $percent%）'
      : 'Low traffic warning: $remaining (~$percent%) remaining.';
  String get trafficExhaustedWarning => isZh
      ? '流量预警：当前套餐流量已用尽，请续费或重置流量'
      : 'Traffic exhausted. Please renew or reset your plan traffic.';
  String get renewNow => isZh ? '去续费' : 'Renew';
  String get openStoreFailed =>
      isZh ? '无法打开外部浏览器，请手动访问充值商店' : 'Could not open browser for recharge store';
  String monthlyTraffic(int gb) => isZh ? '$gb GB 流量' : '$gb GB Traffic';
  String speedLimit(int mbps) =>
      isZh ? '限速 $mbps Mbps' : 'Speed limit $mbps Mbps';
  String deviceLimit(int count) =>
      isZh ? '最多 $count 台设备' : 'Up to $count devices';

  String periodLabel(String period) => switch (period) {
    'month_price' => isZh ? '月付' : 'Monthly',
    'quarter_price' => isZh ? '季付' : 'Quarterly',
    'half_year_price' => isZh ? '半年付' : 'Half-Yearly',
    'year_price' => isZh ? '年付' : 'Yearly',
    'two_year_price' => isZh ? '两年付' : '2 Years',
    'three_year_price' => isZh ? '三年付' : '3 Years',
    'onetime_price' => isZh ? '一次性' : 'One-Time',
    'reset_price' => isZh ? '重置流量包' : 'Traffic Reset',
    _ => period,
  };

  String orderStatusLabel(int status) => switch (status) {
    0 => isZh ? '待支付' : 'Pending',
    1 => isZh ? '开通中' : 'Processing',
    2 => isZh ? '已取消' : 'Cancelled',
    3 => isZh ? '已完成' : 'Completed',
    4 => isZh ? '已折抵' : 'Discounted',
    _ => isZh ? '未知' : 'Unknown',
  };
}
