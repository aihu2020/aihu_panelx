import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../xboard_config.dart';
import '../xboard_providers.dart';
import '../xboard_strings.dart';

enum _AuthMode { login, register, forget }

Future<void> showXboardAuthModal(BuildContext context) {
  return showFloatingDialog<void>(
    context: context,
    child: const LiquidGlassScope(enabled: false, child: _XboardAuthModal()),
  );
}

class XboardAndroidGuestGate extends StatefulWidget {
  const XboardAndroidGuestGate({
    super.key,
    required this.locked,
    required this.child,
  });

  final bool locked;
  final Widget child;

  @override
  State<XboardAndroidGuestGate> createState() => _XboardAndroidGuestGateState();
}

class _XboardAndroidGuestGateState extends State<XboardAndroidGuestGate> {
  bool _dialogOpen = false;

  Future<void> _openAuth() async {
    if (!widget.locked || _dialogOpen || !mounted) {
      return;
    }
    _dialogOpen = true;
    try {
      await showXboardAuthModal(context);
    } finally {
      if (mounted) {
        _dialogOpen = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        AbsorbPointer(absorbing: widget.locked, child: widget.child),
        if (widget.locked)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => unawaited(_openAuth()),
            ),
          ),
      ],
    );
  }
}

class XboardAuthGatePage extends StatelessWidget {
  const XboardAuthGatePage({super.key});

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    return AppBackground(
      child: Surface(
        color: Colors.transparent,
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.only(bottom: keyboardInset),
            child: Center(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: const _XboardAuthContent(modal: false),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _XboardAuthModal extends ConsumerWidget {
  const _XboardAuthModal();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(xboardAuthProvider.select((state) => state.isLoggedIn), (
      _,
      loggedIn,
    ) {
      if (loggedIn && context.mounted) {
        Navigator.of(context).pop();
      }
    });
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: Center(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Surface(
              color: Colors.transparent,
              child: _XboardAuthContent(
                modal: true,
                onClose: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _XboardAuthContent extends ConsumerStatefulWidget {
  const _XboardAuthContent({required this.modal, this.onClose});

  final bool modal;
  final VoidCallback? onClose;

  @override
  ConsumerState<_XboardAuthContent> createState() => _XboardAuthContentState();
}

class _XboardAuthContentState extends ConsumerState<_XboardAuthContent> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _codeController = TextEditingController();
  final _inviteController = TextEditingController();

  _AuthMode _mode = _AuthMode.login;
  bool _submitting = false;
  bool _sendingCode = false;
  int _cooldown = 0;
  Timer? _cooldownTimer;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ref.read(xboardAuthProvider.notifier).loadGuestConfig());
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _codeController.dispose();
    _inviteController.dispose();
    super.dispose();
  }

  void _switchMode(_AuthMode mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      _error = null;
    });
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldown = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _cooldown <= 1) {
        timer.cancel();
        if (mounted) setState(() => _cooldown = 0);
        return;
      }
      setState(() => _cooldown--);
    });
  }

  Future<void> _sendCode() async {
    final strings = XboardStrings.of(context);
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = strings.emailRequired);
      return;
    }
    setState(() {
      _sendingCode = true;
      _error = null;
    });
    try {
      await ref.read(xboardAuthProvider.notifier).sendEmailVerify(email);
      if (!mounted) return;
      _startCooldown();
      dialogs.showBanner(strings.codeSent, level: BannerLevel.success);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _sendingCode = false);
    }
  }

  Future<void> _submit() async {
    final strings = XboardStrings.of(context);
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final notifier = ref.read(xboardAuthProvider.notifier);
    try {
      switch (_mode) {
        case _AuthMode.login:
          await notifier.login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
          if (mounted) {
            dialogs.showBanner(
              strings.loginSuccess,
              level: BannerLevel.success,
            );
          }
        case _AuthMode.register:
          await notifier.register(
            email: _emailController.text.trim(),
            password: _passwordController.text,
            emailCode: _codeController.text.trim(),
            inviteCode: _inviteController.text.trim(),
          );
          if (mounted) {
            dialogs.showBanner(
              strings.registerSuccess,
              level: BannerLevel.success,
            );
          }
        case _AuthMode.forget:
          await notifier.forgetPassword(
            email: _emailController.text.trim(),
            emailCode: _codeController.text.trim(),
            password: _passwordController.text,
          );
          if (mounted) {
            dialogs.showBanner(
              strings.resetSuccess,
              level: BannerLevel.success,
            );
            setState(() {
              _mode = _AuthMode.login;
              _passwordController.clear();
              _confirmPasswordController.clear();
              _codeController.clear();
            });
          }
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString());
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _buildHeader(BuildContext context, String description) {
    final colorScheme = context.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Image.asset('assets/images/icon.png', width: 76, height: 76),
        const SizedBox(height: 4),
        Text(
          xboardAppName,
          style: AppTextStyle.title1
              .of(context, emphasized: true)
              .copyWith(color: colorScheme.onSurface),
        ),
        Text(
          description.isNotEmpty ? description : xboardAppSubtitle,
          textAlign: TextAlign.center,
          style: AppTextStyle.subheadline
              .of(context)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _buildModalHeader(BuildContext context, XboardStrings strings) {
    final colorScheme = context.colorScheme;
    return Row(
      spacing: 12,
      children: [
        Image.asset('assets/images/icon.png', width: 38, height: 38),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 2,
            children: [
              Text(
                strings.loginRequiredTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.headline
                    .of(context, emphasized: true)
                    .copyWith(color: colorScheme.onSurface),
              ),
              Text(
                strings.loginRequiredSubtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyle.caption1
                    .of(context)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        if (widget.onClose case final onClose?)
          IconButton(
            tooltip: strings.close,
            onPressed: onClose,
            icon: const GlyphIcon(AppGlyphs.close),
          ),
      ],
    );
  }

  Widget _buildCodeField(XboardStrings strings) {
    final canSend = !_sendingCode && _cooldown == 0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Expanded(
          child: TextFormField(
            controller: _codeController,
            keyboardType: TextInputType.number,
            autocorrect: false,
            enableIMEPersonalizedLearning: false,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(hintText: strings.emailCodeHint),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return strings.codeRequired;
              }
              return null;
            },
          ),
        ),
        SizedBox(
          height: 48,
          child: OutlinedButton(
            onPressed: canSend ? _sendCode : null,
            child: _sendingCode
                ? const ActivityIndicator(size: 16)
                : Text(
                    _cooldown > 0
                        ? strings.retryAfter(_cooldown)
                        : strings.sendCode,
                  ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildFormFields(
    XboardStrings strings, {
    required bool requireEmailCode,
    required bool requireInvite,
  }) {
    final needsCode =
        _mode == _AuthMode.forget ||
        (_mode == _AuthMode.register && requireEmailCode);
    return [
      TextFormField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        autocorrect: false,
        enableIMEPersonalizedLearning: false,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(hintText: strings.emailHint),
        validator: (value) {
          final v = value?.trim() ?? '';
          if (v.isEmpty || !v.contains('@')) return strings.emailRequired;
          return null;
        },
      ),
      if (needsCode) _buildCodeField(strings),
      SecretTextFormField(
        controller: _passwordController,
        textInputAction: _mode == _AuthMode.login
            ? TextInputAction.done
            : TextInputAction.next,
        onFieldSubmitted: _mode == _AuthMode.login
            ? (_) => unawaited(_submit())
            : null,
        decoration: InputDecoration(
          hintText: _mode == _AuthMode.forget
              ? strings.newPassword
              : strings.passwordHint,
        ),
        validator: (value) {
          if (value == null || value.length < 6) {
            return strings.passwordTooShort;
          }
          return null;
        },
      ),
      if (_mode != _AuthMode.login)
        SecretTextFormField(
          controller: _confirmPasswordController,
          textInputAction: _mode == _AuthMode.register
              ? TextInputAction.next
              : TextInputAction.done,
          onFieldSubmitted: _mode == _AuthMode.forget
              ? (_) => unawaited(_submit())
              : null,
          decoration: InputDecoration(hintText: strings.confirmPassword),
          validator: (value) {
            if (value != _passwordController.text) {
              return strings.passwordMismatch;
            }
            return null;
          },
        ),
      if (_mode == _AuthMode.register)
        TextFormField(
          controller: _inviteController,
          autocorrect: false,
          enableIMEPersonalizedLearning: false,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => unawaited(_submit()),
          decoration: InputDecoration(
            hintText: requireInvite
                ? strings.inviteCodeRequired
                : strings.inviteCodeOptional,
          ),
          validator: requireInvite
              ? (value) {
                  if (value == null || value.trim().isEmpty) {
                    return strings.inviteCodeRequired;
                  }
                  return null;
                }
              : null,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final strings = XboardStrings.of(context);
    final guestConfig = ref.watch(
      xboardAuthProvider.select((state) => state.guestConfig),
    );
    final colorScheme = context.colorScheme;
    final submitText = switch (_mode) {
      _AuthMode.login => strings.login,
      _AuthMode.register => strings.register,
      _AuthMode.forget => strings.resetPassword,
    };

    final formBody = Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          if (widget.modal) _buildModalHeader(context, strings),
          SegmentedControl<_AuthMode>(
            segments: [
              (_AuthMode.login, strings.login),
              (_AuthMode.register, strings.register),
              (_AuthMode.forget, strings.resetPassword),
            ],
            value: _mode,
            onChanged: _switchMode,
          ),
          const SizedBox(height: 2),
          ..._buildFormFields(
            strings,
            requireEmailCode: guestConfig.isEmailVerify,
            requireInvite: guestConfig.isInviteForce,
          ),
          if (_error != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: ShapeDecoration(
                color: colorScheme.errorContainer,
                shape: AppShape.all(AppCorner.md),
              ),
              child: Text(
                _error!,
                style: AppTextStyle.footnote
                    .of(context)
                    .copyWith(color: colorScheme.onErrorContainer),
              ),
            ),
          const SizedBox(height: 2),
          SizedBox(
            height: 46,
            child: FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? ActivityIndicator(
                      size: 18,
                      color: colorScheme.onPrimary,
                    )
                  : Text(submitText),
            ),
          ),
        ],
      ),
    );

    if (widget.modal) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: ShapeDecoration(
          color: SurfaceLevel.floatingOf(
            colorScheme,
          ).colorOf(colorScheme).withValues(alpha: 1.0),
          shape: AppShape.all(AppCorner.xl),
          shadows: [
            BoxShadow(
              color: colorScheme.shadow.withValues(alpha: 0.22),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: formBody,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        _buildHeader(context, guestConfig.appDescription),
        AppCardBackdrop(
          borderRadius: AppRadius.all(AppCorner.xl),
          padding: const EdgeInsets.all(20),
          child: formBody,
        ),
      ],
    );
  }
}
