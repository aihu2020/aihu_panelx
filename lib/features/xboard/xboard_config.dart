const xboardBaseUrl = String.fromEnvironment(
  'XBOARD_API_URL',
  defaultValue: 'https://panelx.aihu003.icu',
);

const xboardRechargeUrl = String.fromEnvironment(
  'XBOARD_RECHARGE_URL',
  defaultValue: 'https://mall.aihu003.icu/',
);

const xboardAppName = String.fromEnvironment(
  'XBOARD_APP_NAME',
  defaultValue: '艾弧VPN',
);

const xboardAppSubtitle = String.fromEnvironment(
  'XBOARD_APP_SUBTITLE',
  defaultValue: '艾弧VPN专属高速通道',
);

const xboardEnableUpstreamUpdate = bool.fromEnvironment(
  'ENABLE_UPSTREAM_UPDATE',
  defaultValue: true,
);

String normalizeXboardUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.endsWith('/')) {
    return trimmed.substring(0, trimmed.length - 1);
  }
  return trimmed;
}

String ensureClashMetaFlag(String subscribeUrl) {
  final uri = Uri.tryParse(subscribeUrl.trim());
  if (uri == null || !uri.hasScheme) {
    return subscribeUrl.trim();
  }
  if (uri.queryParameters.containsKey('flag')) {
    return uri.toString();
  }
  final params = Map<String, String>.from(uri.queryParameters);
  params['flag'] = 'meta';
  return uri.replace(queryParameters: params).toString();
}
