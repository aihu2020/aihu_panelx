import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../xboard_config.dart';
import '../xboard_providers.dart';
import '../xboard_strings.dart';

Future<void> openXboardRechargeStore() async {
  final uri = Uri.parse(xboardRechargeUrl);
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok) {
    dialogs.showBanner(
      XboardStrings.current.openStoreFailed,
      level: BannerLevel.warning,
    );
  }
}

Future<bool?> showXboardCdkRedeemDialog(BuildContext context, WidgetRef ref) {
  return dialogs.showCommonDialog<bool>(
    context: context,
    child: _XboardCdkRedeemDialog(ref: ref),
  );
}

class _XboardCdkRedeemDialog extends StatefulWidget {
  const _XboardCdkRedeemDialog({required this.ref});

  final WidgetRef ref;

  @override
  State<_XboardCdkRedeemDialog> createState() => _XboardCdkRedeemDialogState();
}

class _XboardCdkRedeemDialogState extends State<_XboardCdkRedeemDialog> {
  final _controller = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = XboardStrings.of(context);
    final code = _controller.text.trim();
    if (code.isEmpty) {
      setState(() => _error = strings.cdkEmpty);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await widget.ref
          .read(xboardAuthProvider.notifier)
          .redeemCdk(code);
      if (!mounted) return;
      Navigator.of(context).pop(true);
      dialogs.showBanner(result.message, level: BannerLevel.success);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = XboardStrings.of(context);
    final colorScheme = context.colorScheme;
    return AlertDialog(
      title: strings.redeemCdk,
      hasFields: true,
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: Text(context.appLocalizations.cancel),
        ),
        TextButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const ActivityIndicator(size: 16)
              : Text(strings.redeemCdk),
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            strings.cdkGuide,
            style: AppTextStyle.footnote
                .of(context)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          TextFormField(
            controller: _controller,
            autocorrect: false,
            enableIMEPersonalizedLearning: false,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => unawaited(_submit()),
            decoration: InputDecoration(
              hintText: strings.cdkCodeHint,
              errorText: _error,
            ),
          ),
        ],
      ),
    );
  }
}
