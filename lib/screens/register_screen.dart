import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../routes/app_routes.dart';
import '../models/auth_user.dart';
import '../services/api_exception.dart';
import '../services/auth_service.dart';
import '../tarz/cart/tarz_cart_controller.dart';
import '../tarz/orders/tarz_orders_controller.dart';
import '../tarz/theme/tarz_colors.dart';
import '../tarz/widgets/hide_when_keyboard_open.dart';
import '../tarz/widgets/tarz_flash_message.dart';
import '../tarz/wishlist/tarz_wishlist_controller.dart';
import '../widgets/register/register_social_button.dart';
import '../widgets/register/register_social_icons.dart';
import '../widgets/register/register_underline_field.dart';
import 'terms_screen.dart';

/// “Register Menu” — Figma üzrə qeydiyyat / sosial giriş ekranı.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _authService = AuthService();
  final _newsletter = ValueNotifier<bool>(false);
  final _loading = ValueNotifier<bool>(false);

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    _newsletter.dispose();
    _loading.dispose();
    _authService.dispose();
    super.dispose();
  }

  void _toast(String m) => TarzFlashMessage.show(context, m);

  Future<void> _submitRegister() async {
    if (_loading.value) return;

    FocusScope.of(context).unfocus();
    _loading.value = true;
    try {
      await _authService.register(
        name: _name.text,
        email: _email.text,
        password: _password.text,
        phone: _phone.text,
      );
      if (!mounted) return;
      try {
        await TarzWishlistController.instance.reload();
        await TarzCartController.instance.reload();
        await TarzOrdersController.instance.reload();
      } catch (_) {}
      if (!mounted) return;
      _toast('Qeydiyyat uğurla tamamlandı');
      Navigator.of(context).pushReplacementNamed(AppRoutes.home);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 403) {
        _toast(
          e.message.contains('email') || e.message.contains('Email')
              ? e.message
              : 'Bu email ilə artıq hesab ola bilər. Daxil ol sınayın.',
        );
        return;
      }
      _toast(e.message);
    } on AuthParseException catch (e) {
      if (mounted) _toast(e.message);
    } on ApiParseException catch (e) {
      if (mounted) _toast(e.message);
    } catch (e) {
      if (mounted) _toast('Gözlənilməz xəta baş verdi');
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
    debugPrint('[rebuild] RegisterScreen');
    final c = context.tarzColors;
    final pageBg = c.isDark ? c.pageBg : const Color(0xFFF2F2F2);
    final barBg = c.isDark ? c.surface : const Color(0xFFE6E6E6);

    return Scaffold(
      backgroundColor: pageBg,
      // false → ekran klaviatura ilə sıxılmır / silkələnmir.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Material(
                  color: barBg,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 20,
                            color: c.ink,
                          ),
                          onPressed: () {
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            } else {
                              Navigator.pushReplacementNamed(
                                context,
                                AppRoutes.login,
                              );
                            }
                          },
                          tooltip: 'Geri',
                        ),
                        Expanded(
                          child: Text(
                            'Register Menu',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: c.inkMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    child: ColoredBox(
                      color: c.surface,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Daxil olun və ya hesab yaradın',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w600,
                                height: 1.2,
                                color: c.ink,
                              ),
                            ),
                            const SizedBox(height: 36),
                            RegisterUnderlineField(
                              label: 'Email',
                              hint: 'Email adresinizi bura qeyd edin',
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: 28),
                            RegisterUnderlineField(
                              label: 'Şifrə',
                              hint: 'Şifrənizi daxil edin',
                              controller: _password,
                              obscureText: true,
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: 28),
                            RegisterUnderlineField(
                              label: 'Ad',
                              hint: 'Adınızı bura qeyd edin',
                              controller: _name,
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: 28),
                            RegisterUnderlineField(
                              label: 'Telefon',
                              hint: '+994 ** *** ** **',
                              controller: _phone,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _submitRegister(),
                            ),
                            const SizedBox(height: 28),
                            _LegalConsentText(
                              onTerms: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (context) => const TermsScreen(),
                                  ),
                                );
                              },
                              onPrivacy: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (context) => const TermsScreen(),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 20),
                            _NewsletterOptIn(listenable: _newsletter),
                            const SizedBox(height: 28),
                            ValueListenableBuilder<bool>(
                              valueListenable: _loading,
                              builder: (context, isLoading, _) {
                                return SizedBox(
                                  width: double.infinity,
                                  height: 56,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: c.primaryButtonBg,
                                      foregroundColor: c.primaryButtonFg,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      elevation: 0,
                                    ),
                                    onPressed:
                                        isLoading ? null : _submitRegister,
                                    child: isLoading
                                        ? SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: c.primaryButtonFg,
                                            ),
                                          )
                                        : const Text(
                                            'Qeydiyyatdan keç',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 22),
                            Center(
                              child: Text(
                                'yaxud',
                                style: TextStyle(
                                  color: c.inkMuted,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),
                            ValueListenableBuilder<bool>(
                              valueListenable: _loading,
                              builder: (context, isLoading, _) {
                                return RegisterSocialButton(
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
                                  onPressed:
                                      isLoading ? null : _submitGoogleLogin,
                                );
                              },
                            ),
                            const SizedBox(height: 14),
                            RegisterSocialButton(
                              label: 'Apple ilə daxil ol',
                              leading: RegisterSocialIcons.apple(),
                              onPressed: () => _toast('Apple'),
                            ),
                            // Yalnız spacer viewInsets oxuyur — TextField-lər yox.
                            const KeyboardBottomSpacer(extra: 28),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NewsletterOptIn extends StatelessWidget {
  const _NewsletterOptIn({required this.listenable});

  final ValueNotifier<bool> listenable;

  @override
  Widget build(BuildContext context) {
    debugPrint('[rebuild] RegisterScreen._NewsletterOptIn');
    final c = context.tarzColors;
    return ValueListenableBuilder<bool>(
      valueListenable: listenable,
      builder: (context, value, _) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 24,
              height: 24,
              child: Checkbox(
                value: value,
                onChanged: (v) => listenable.value = v ?? false,
                activeColor: c.primaryButtonBg,
                checkColor: c.primaryButtonFg,
                side: BorderSide(color: c.border),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Yeni imtiyazlar və sevimli brendlərin kolleksiyalarını '
                'qaçırmamaq üçün bülletenə abunə olun.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: c.inkSecondary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LegalConsentText extends StatefulWidget {
  const _LegalConsentText({
    required this.onTerms,
    required this.onPrivacy,
  });

  final VoidCallback onTerms;
  final VoidCallback onPrivacy;

  @override
  State<_LegalConsentText> createState() => _LegalConsentTextState();
}

class _LegalConsentTextState extends State<_LegalConsentText> {
  late final TapGestureRecognizer _termsTap;
  late final TapGestureRecognizer _privacyTap;

  @override
  void initState() {
    super.initState();
    _termsTap = TapGestureRecognizer()..onTap = widget.onTerms;
    _privacyTap = TapGestureRecognizer()..onTap = widget.onPrivacy;
  }

  @override
  void didUpdateWidget(covariant _LegalConsentText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.onTerms != widget.onTerms) {
      _termsTap.onTap = widget.onTerms;
    }
    if (oldWidget.onPrivacy != widget.onPrivacy) {
      _privacyTap.onTap = widget.onPrivacy;
    }
  }

  @override
  void dispose() {
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('[rebuild] RegisterScreen._LegalConsentText');
    final c = context.tarzColors;
    final base = TextStyle(
      fontSize: 13,
      height: 1.5,
      color: c.inkMuted,
    );
    final link = TextStyle(
      fontSize: 13,
      height: 1.5,
      color: c.ink,
      decoration: TextDecoration.underline,
      decorationColor: c.ink.withValues(alpha: 0.6),
    );

    return RichText(
      text: TextSpan(
        style: base,
        children: [
          const TextSpan(
            text: 'Qeydiyyatdan keçməklə siz loyallıq proqramına daxil olur, ',
          ),
          TextSpan(
            text: 'istifadə şərtləri',
            style: link,
            recognizer: _termsTap,
          ),
          const TextSpan(text: ' və '),
          TextSpan(
            text: 'Məxfilik siyasəti',
            style: link,
            recognizer: _privacyTap,
          ),
          const TextSpan(text: ' ilə razılaşırsınız.'),
        ],
      ),
    );
  }
}
