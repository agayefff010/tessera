import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../routes/app_routes.dart';
import '../models/auth_user.dart';
import '../services/api_exception.dart';
import '../services/auth_service.dart';
import '../tarz/theme/tarz_colors.dart';
import '../tarz/widgets/hide_when_keyboard_open.dart';
import '../tarz/widgets/tarz_bottom_navigation.dart';
import '../tarz/widgets/tarz_flash_message.dart';
import '../tarz/cart/tarz_cart_controller.dart';
import '../tarz/orders/tarz_orders_controller.dart';
import '../tarz/wishlist/tarz_wishlist_controller.dart';
import '../widgets/register/register_social_icons.dart';
import 'terms_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const double _hMargin = 20;

  final _scrollController = ScrollController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _emailFieldKey = GlobalKey();
  final _passwordFieldKey = GlobalKey();
  final _authService = AuthService();
  final _loading = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _emailFocus.addListener(_onEmailFocus);
    _passwordFocus.addListener(_onPasswordFocus);
  }

  @override
  void dispose() {
    _emailFocus.removeListener(_onEmailFocus);
    _passwordFocus.removeListener(_onPasswordFocus);
    _scrollController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _loading.dispose();
    _authService.dispose();
    super.dispose();
  }

  void _onEmailFocus() {
    if (_emailFocus.hasFocus) _ensureVisible(_emailFieldKey);
  }

  void _onPasswordFocus() {
    if (_passwordFocus.hasFocus) _ensureVisible(_passwordFieldKey);
  }

  void _ensureVisible(GlobalKey key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = key.currentContext;
      if (ctx == null || !mounted) return;
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        alignment: 0.2,
      );
    });
  }

  void _toast(String message) => TarzFlashMessage.show(context, message);

  void _onNavChanged(int index) {
    if (index == 4) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (route) => false,
      arguments: index,
    );
  }

  Future<void> _submitLogin() async {
    if (_loading.value) return;

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      _toast('Email və şifrə daxil edin');
      return;
    }

    FocusScope.of(context).unfocus();
    _loading.value = true;
    
    try {
      await _authService.login(email: email, password: password);

      if (!mounted) return;
      try {
        await TarzWishlistController.instance.reload();
        await TarzCartController.instance.reload();
        await TarzOrdersController.instance.reload();
      } catch (_) {}
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    } on ApiException catch (e) {
     
      if (mounted) _toast(e.message);
    } on AuthParseException catch (e) {
      
      if (mounted) _toast(e.message);
    } on ApiParseException catch (e) {
     
      if (mounted) _toast(e.message);
    } catch (e) {
      
      if (mounted) _toast('Gözlənilməz xəta: $e');
    } finally {
      if (mounted) _loading.value = false;
    }
  }

  Future<void> _submitGoogleLogin() async {
    if (_loading.value) return;

    FocusScope.of(context).unfocus();
    _loading.value = true;
    try {
      final result = await _authService.loginWithGoogle();
      if (result == null || !mounted) return;
      try {
        await TarzWishlistController.instance.reload();
        await TarzCartController.instance.reload();
        await TarzOrdersController.instance.reload();
      } catch (_) {}
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    } on ApiException catch (e) {
      if (mounted) _toast(e.message);
    } on AuthParseException catch (e) {
      if (mounted) _toast(e.message);
    } on ApiParseException catch (e) {
      if (mounted) _toast(e.message);
    } catch (_) {
      if (mounted) _toast('Google ilə daxil olmaq mümkün olmadı.');
    } finally {
      if (mounted) _loading.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    return Scaffold(
      backgroundColor: c.pageBg,
      // false: navbar klaviatura ilə yuxarı qalxmır.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(_hMargin, 56, _hMargin, 16),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Daxil olun\nvə ya hesab yaradın',
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w500,
                        height: 1.25,
                        color: c.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 28),
                    KeyedSubtree(
                      key: _emailFieldKey,
                      child: _CredentialsBox(
                        emailController: _emailController,
                        passwordController: _passwordController,
                        emailFocus: _emailFocus,
                        passwordFocus: _passwordFocus,
                        passwordFieldKey: _passwordFieldKey,
                        onSubmit: _submitLogin,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ValueListenableBuilder<bool>(
                      valueListenable: _loading,
                      builder: (context, isLoading, _) {
                        return SizedBox(
                          width: double.infinity,
                          height: 40,
                          child: FilledButton(
                            onPressed: isLoading ? null : _submitLogin,
                            style: FilledButton.styleFrom(
                              backgroundColor: c.primaryButtonBg,
                              foregroundColor: c.primaryButtonFg,
                              elevation: 0,
                              shape: const StadiumBorder(),
                            ),
                            child: isLoading
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: c.primaryButtonFg,
                                    ),
                                  )
                                : const Text(
                                    'Daxil ol',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    const _LoginRegisterLink(),
                    const SizedBox(height: 20),
                    ValueListenableBuilder<bool>(
                      valueListenable: _loading,
                      builder: (context, isLoading, _) {
                        return _LoginSocialButton(
                          label: 'Google ilə daxil ol',
                          leading: isLoading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : RegisterSocialIcons.google(),
                          onPressed: isLoading ? null : _submitGoogleLogin,
                        );
                      },
                    ),
                    const SizedBox(height: 9),
                    _LoginSocialButton(
                      label: 'Apple ilə daxil ol',
                      leading: RegisterSocialIcons.apple(),
                      onPressed: () => _toast('Apple ilə daxil ol'),
                    ),
                    const KeyboardBottomSpacer(extra: 24),
                  ],
                ),
              ),
            ),
            HideWhenKeyboardOpen(
              child: _LoginBottomChrome(
                onToast: _toast,
                onNavChanged: _onNavChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginBottomChrome extends StatelessWidget {
  const _LoginBottomChrome({
    required this.onToast,
    required this.onNavChanged,
  });

  final ValueChanged<String> onToast;
  final ValueChanged<int> onNavChanged;

  static const double _hMargin = 20;

  @override
  Widget build(BuildContext context) {
    debugPrint('[rebuild] LoginScreen._LoginBottomChrome');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(_hMargin, 0, _hMargin, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BottomLink(
                text: 'Dəstək xidməti',
                onTap: () => onToast('Dəstək xidməti'),
              ),
              const SizedBox(height: 6),
              _BottomLink(
                text: 'Bildiriş tənzimləmələri',
                onTap: () => onToast('Bildiriş tənzimləmələri'),
              ),
              const SizedBox(height: 6),
              _BottomLink(
                text: 'İstifadə şərtləri',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (context) => const TermsScreen(),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        TarzBottomNavigation(
          currentIndex: 4,
          onChanged: onNavChanged,
        ),
      ],
    );
  }
}

class _CredentialsBox extends StatelessWidget {
  const _CredentialsBox({
    required this.emailController,
    required this.passwordController,
    required this.emailFocus,
    required this.passwordFocus,
    required this.passwordFieldKey,
    required this.onSubmit,
  });

  final TextEditingController emailController;
  final TextEditingController passwordController;
  final FocusNode emailFocus;
  final FocusNode passwordFocus;
  final GlobalKey passwordFieldKey;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    debugPrint('[rebuild] LoginScreen._CredentialsBox');
    final c = context.tarzColors;
    final borderColor = c.isDark ? c.border : const Color(0xFF909090);
    final fieldStyle = TextStyle(fontSize: 14, color: c.inkSecondary);
    final hintStyle = TextStyle(fontSize: 13, color: c.inkMuted);

    return Container(
      height: 84,
      decoration: BoxDecoration(
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Column(
        children: [
          Expanded(
            child: TextField(
              controller: emailController,
              focusNode: emailFocus,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              style: fieldStyle,
              onSubmitted: (_) => passwordFocus.requestFocus(),
              decoration: InputDecoration(
                hintText: 'Email və ya telefon',
                hintStyle: hintStyle,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                isDense: true,
              ),
            ),
          ),
          Divider(height: 1, thickness: 1, color: borderColor),
          Expanded(
            child: KeyedSubtree(
              key: passwordFieldKey,
              child: TextField(
                controller: passwordController,
                focusNode: passwordFocus,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => onSubmit(),
                style: fieldStyle,
                decoration: InputDecoration(
                  hintText: 'Şifrə',
                  hintStyle: hintStyle,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  isDense: true,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomLink extends StatelessWidget {
  const _BottomLink({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = context.tarzColors.inkMuted;
    return GestureDetector(
      onTap: onTap,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: color,
          decoration: TextDecoration.underline,
          decorationColor: color,
        ),
      ),
    );
  }
}

class _LoginRegisterLink extends StatefulWidget {
  const _LoginRegisterLink();

  @override
  State<_LoginRegisterLink> createState() => _LoginRegisterLinkState();
}

class _LoginRegisterLinkState extends State<_LoginRegisterLink> {
  late final TapGestureRecognizer _registerTap;

  @override
  void initState() {
    super.initState();
    _registerTap = TapGestureRecognizer()
      ..onTap = () => Navigator.pushNamed(context, AppRoutes.register);
  }

  @override
  void dispose() {
    _registerTap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('[rebuild] LoginScreen._LoginRegisterLink');
    final c = context.tarzColors;
    return Center(
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: TextStyle(
            fontSize: 13,
            color: c.inkMuted,
          ),
          children: [
            const TextSpan(text: 'Hesabınız yoxdur? '),
            TextSpan(
              text: 'Qeydiyyatdan keçin',
              style: TextStyle(
                color: c.ink,
                decoration: TextDecoration.underline,
                fontWeight: FontWeight.w500,
              ),
              recognizer: _registerTap,
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginSocialButton extends StatelessWidget {
  const _LoginSocialButton({
    required this.label,
    required this.leading,
    this.onPressed,
  });

  final String label;
  final Widget leading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.tarzColors;
    return SizedBox(
      width: double.infinity,
      height: 40,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: c.surface,
          foregroundColor: c.inkSecondary,
          side: BorderSide(
            color: (c.isDark ? c.border : c.inkSecondary).withValues(alpha: 0.85),
            width: 1,
          ),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(width: 28, child: Center(child: leading)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: c.inkSecondary,
                ),
              ),
            ),
            const SizedBox(width: 36),
          ],
        ),
      ),
    );
  }
}
