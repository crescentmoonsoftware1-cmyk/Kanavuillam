import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../core/providers/app_config_provider.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_decor.dart';
import '../services/api_service.dart';
import '../utils/legal_texts.dart';
import 'history_screen.dart';
import 'shell_screen.dart';

/// High-fidelity Authentication Screen (Login & Sign Up)
/// Based on stitch_kanavu_illam_home_screen/kanavu_illam_login_screen and kanavu_illam_sign_up_screen
class AuthScreen extends StatefulWidget {
  final bool isLogin;
  const AuthScreen({super.key, this.isLogin = true});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();

  late bool _isLogin;
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _termsAccepted = false;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _isLogin = widget.isLogin;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleAuth(AppConfigProvider config) async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (!_isLogin && !_termsAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            config.tr(
              'Please accept Terms & Conditions and Privacy Policy to continue.',
              'தொடர விதிமுறைகள் மற்றும் தனியுரிமைக் கொள்கையை ஒப்புக்கொள்ளவும்.',
            ),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final endpoint = _isLogin ? '/auth/login' : '/auth/signup';
      final body = {
        'email': _emailController.text.trim(),
        'password': _passwordController.text,
        if (!_isLogin) 'name': _nameController.text.trim(),
      };

      final response = await ApiService.post(endpoint, body);

      if (response != null && response['error'] == null) {
        HistoryScreen.clearCache();
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
        final user = response['user'] as Map<String, dynamic>?;
        final email =
            (user?['email'] as String?) ?? _emailController.text.trim();
        final meta = user?['user_metadata'] as Map<String, dynamic>?;
        final name = (meta?['name'] as String?) ??
            (meta?['full_name'] as String?) ??
            _nameController.text.trim();
        final phone = (meta?['phone'] as String?) ?? '';

        final userId = (user?['id'] as String?) ?? '';
        if (userId.isNotEmpty) await prefs.setString('user_id', userId);
        await prefs.setString('user_email', email);
        if (name.isNotEmpty) await prefs.setString('user_name', name);
        if (phone.isNotEmpty) await prefs.setString('user_phone', phone);
        final session = response['session'] as Map<String, dynamic>?;
        final token = session?['access_token'] as String?;
        final refreshToken = session?['refresh_token'] as String?;
        if (token != null && token.isNotEmpty) {
          await prefs.setString('auth_token', token);
        }
        if (refreshToken != null && refreshToken.isNotEmpty) {
          await prefs.setString('refresh_token', refreshToken);
        }
        final expiresAt = session?['expires_at'];
        if (expiresAt != null) {
          await prefs.setInt(
              'token_expires_at',
              (expiresAt is int
                  ? expiresAt
                  : int.tryParse(expiresAt.toString()) ?? 0));
        }

        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => ShellScreen(userData: response['user']),
            ),
            (route) => false,
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                response?['error'] ??
                    config.tr(
                      'Authentication failed. Please check credentials.',
                      'அங்கீகாரம் தோல்வியடைந்தது. விவரங்களைச் சரிபார்க்கவும்.',
                    ),
              ),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _signInWithGoogle(AppConfigProvider config) async {
    setState(() => _isLoading = true);
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn.instance;

      await googleSignIn.initialize(
        serverClientId:
            '723007380953-4bl2rk9mmervcchn2i7037fe2bm2sp54.apps.googleusercontent.com',
      );

      final googleUser = await googleSignIn.authenticate();
      final GoogleSignInAuthentication googleAuth = googleUser.authentication;
      final String? idToken = googleAuth.idToken;

      if (idToken == null) {
        throw Exception('Failed to get ID token from Google.');
      }

      final response = await ApiService.post('/auth/google/token', {
        'idToken': idToken,
        'email': googleUser.email,
        'name': googleUser.displayName,
      });

      if (response != null && response['error'] == null) {
        HistoryScreen.clearCache();
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
        final user = response['user'] as Map<String, dynamic>?;
        final email = (user?['email'] as String?) ?? googleUser.email;
        final meta = user?['user_metadata'] as Map<String, dynamic>?;
        final name = (meta?['name'] as String?) ??
            (meta?['full_name'] as String?) ??
            googleUser.displayName ??
            email.split('@').first;

        final userId = (user?['id'] as String?) ?? '';
        if (userId.isNotEmpty) await prefs.setString('user_id', userId);
        await prefs.setString('user_email', email);
        await prefs.setString('user_name', name);
        final session = response['session'] as Map<String, dynamic>?;
        final token = session?['access_token'] as String?;
        final refreshToken = session?['refresh_token'] as String?;
        if (token != null && token.isNotEmpty) {
          await prefs.setString('auth_token', token);
        }
        if (refreshToken != null && refreshToken.isNotEmpty) {
          await prefs.setString('refresh_token', refreshToken);
        }
        final expiresAt = session?['expires_at'];
        if (expiresAt != null) {
          await prefs.setInt(
              'token_expires_at',
              (expiresAt is int
                  ? expiresAt
                  : int.tryParse(expiresAt.toString()) ?? 0));
        }

        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => ShellScreen(userData: response['user']),
            ),
          );
        }
      } else {
        throw Exception(
          response?['error'] ??
              config.tr(
                'Google Authentication failed on server',
                'Google உள்நுழைவு சர்வரில் தோல்வியடைந்தது',
              ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _signInWithApple(AppConfigProvider config) async {
    setState(() => _isLoading = true);
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
      final idToken = credential.identityToken;
      if (idToken == null || idToken.isEmpty) {
        throw Exception('Failed to get ID token from Apple.');
      }

      final fullName = [credential.givenName, credential.familyName]
          .where((s) => s != null && s.trim().isNotEmpty)
          .join(' ')
          .trim();

      final response = await ApiService.post('/auth/apple/token', {
        'idToken': idToken,
        if (credential.email != null) 'email': credential.email,
        if (fullName.isNotEmpty) 'name': fullName,
      });

      if (response != null && response['error'] == null) {
        HistoryScreen.clearCache();
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();
        final user = response['user'] as Map<String, dynamic>?;
        final email = (user?['email'] as String?) ?? credential.email ?? '';
        final meta = user?['user_metadata'] as Map<String, dynamic>?;
        final name = (meta?['name'] as String?) ??
            (meta?['full_name'] as String?) ??
            (fullName.isNotEmpty ? fullName : email.split('@').first);

        final userId = (user?['id'] as String?) ?? '';
        if (userId.isNotEmpty) await prefs.setString('user_id', userId);
        if (email.isNotEmpty) await prefs.setString('user_email', email);
        if (name.isNotEmpty) await prefs.setString('user_name', name);

        final session = response['session'] as Map<String, dynamic>?;
        if (session != null && session['access_token'] != null) {
          await prefs.setString('auth_token', session['access_token']);
          if (session['refresh_token'] != null) {
            await prefs.setString('refresh_token', session['refresh_token']);
          }
          if (session['expires_at'] != null) {
            final exp = session['expires_at'];
            await prefs.setInt(
              'token_expires_at',
              exp is int ? exp : int.tryParse(exp.toString()) ?? 0,
            );
          }
        }

        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => ShellScreen(
                userData: user ??
                    {
                      'email': email,
                      'user_metadata': {'name': name}
                    },
              ),
            ),
          );
        }
      } else {
        throw Exception(
          response?['error'] ??
              config.tr(
                'Apple Authentication failed on server',
                'Apple உள்நுழைவு சர்வரில் தோல்வியடைந்தது',
              ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showTermsDialog(BuildContext context, AppConfigProvider config) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = config.isDarkMode;
        return Container(
          height: MediaQuery.of(context).size.height * 0.82,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1D2128) : AppColors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : AppColors.cardBorder,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    config.tr(
                      'Terms & Conditions',
                      'விதிமுறைகள் மற்றும் நிபந்தனைகள்',
                    ),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppColors.deepInk,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: isDark
                          ? const Color(0xFF9EACB9)
                          : AppColors.quietGrey,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              Divider(
                color: isDark ? const Color(0xFF334155) : AppColors.cardBorder,
                height: 24,
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(right: 8, bottom: 16),
                  child: Text(
                    LegalTexts.termsAndConditions,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      height: 1.6,
                      color: isDark
                          ? const Color(0xFFCDD6E0)
                          : AppColors.readingSlate,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showPrivacyDialog(BuildContext context, AppConfigProvider config) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = config.isDarkMode;
        return Container(
          height: MediaQuery.of(context).size.height * 0.82,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1D2128) : AppColors.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(
              color: isDark ? const Color(0xFF334155) : AppColors.cardBorder,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    config.tr(
                      'Privacy Policy',
                      'தனியுரிமைக் கொள்கை',
                    ),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppColors.deepInk,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: isDark
                          ? const Color(0xFF9EACB9)
                          : AppColors.quietGrey,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              Divider(
                color: isDark ? const Color(0xFF334155) : AppColors.cardBorder,
                height: 24,
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(right: 8, bottom: 16),
                  child: Text(
                    LegalTexts.privacyPolicy,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      height: 1.6,
                      color: isDark
                          ? const Color(0xFFCDD6E0)
                          : AppColors.readingSlate,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _handleForgotPassword(
      AppConfigProvider config, bool isDark) async {
    final emailText = _emailController.text.trim();
    final resetEmailController = TextEditingController(text: emailText);

    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        bool isSubmitting = false;
        String? dialogError;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              title: Text(
                config.tr('Reset Password', 'கடவுச்சொல்லை மீட்டமைக்க'),
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: isDark ? Colors.white : AppColors.deepInk,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    config.tr(
                      'Enter your registered email address and we will send you a password reset link.',
                      'உங்கள் பதிவுசெய்த மின்னஞ்சல் முகவரியை உள்ளிடவும், மீட்டமைப்பு இணைப்பை அனுப்புவோம்.',
                    ),
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      height: 1.5,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: resetEmailController,
                    keyboardType: TextInputType.emailAddress,
                    enabled: !isSubmitting,
                    autofocus: emailText.isEmpty,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      color: isDark ? Colors.white : AppColors.deepInk,
                    ),
                    decoration: InputDecoration(
                      labelText:
                          config.tr('Email address', 'மின்னஞ்சல் முகவரி'),
                      labelStyle: GoogleFonts.plusJakartaSans(
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                      prefixIcon: Icon(
                        Icons.email_outlined,
                        size: 20,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide:
                            const BorderSide(color: AppColors.amber, width: 2),
                      ),
                    ),
                  ),
                  if (dialogError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      dialogError!,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: const Color(0xFFC2410C),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting
                      ? null
                      : () => Navigator.of(dialogCtx).pop(false),
                  child: Text(
                    config.tr('Cancel', 'ரத்துசெய்'),
                    style: GoogleFonts.plusJakartaSans(
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.amber,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final targetEmail = resetEmailController.text.trim();
                          if (targetEmail.isEmpty ||
                              !targetEmail.contains('@')) {
                            setDialogState(() {
                              dialogError = config.tr(
                                'Please enter a valid email address.',
                                'சரியான மின்னஞ்சல் முகவரியை உள்ளிடவும்.',
                              );
                            });
                            return;
                          }

                          setDialogState(() {
                            isSubmitting = true;
                            dialogError = null;
                          });

                          final res =
                              await ApiService.sendPasswordReset(targetEmail);

                          if (!dialogCtx.mounted) return;

                          if (res['success'] == true) {
                            Navigator.of(dialogCtx).pop(true);
                          } else {
                            setDialogState(() {
                              isSubmitting = false;
                              dialogError = res['error']?.toString() ??
                                  config.tr(
                                    'Failed to send reset link. Please try again.',
                                    'மீட்டமைப்பு இணைப்பை அனுப்ப முடியவில்லை. மீண்டும் முயற்சிக்கவும்.',
                                  );
                            });
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          config.tr('Send Link', 'இணைப்பு அனுப்புக'),
                          style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w600),
                        ),
                ),
              ],
            );
          },
        );
      },
    );

    if (submitted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            config.tr(
              'Password reset link sent to your email. Please check your inbox.',
              'கடவுச்சொல் மீட்டமைப்பு இணைப்பு உங்கள் மின்னஞ்சலுக்கு அனுப்பப்பட்டது.',
            ),
          ),
          backgroundColor: const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hintText,
    required IconData prefixIcon,
    bool isPassword = false,
    bool isEmail = false,
    bool isRequired = false,
    String? Function(String?)? validator,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final boxBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF4F7FB);
    final boxBorder =
        isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final hintCol = isDark ? const Color(0xFF94A3B8) : AppColors.quietGrey;
    final textCol = isDark ? Colors.white : AppColors.deepInk;

    return Container(
      height: 54,
      decoration: BoxDecoration(
        color: boxBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: boxBorder, width: 1.0),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Icon(prefixIcon, size: 20, color: hintCol),
          const SizedBox(width: 12),
          Expanded(
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                if (isRequired)
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: controller,
                    builder: (context, value, _) {
                      if (value.text.isNotEmpty) return const SizedBox.shrink();
                      return IgnorePointer(
                        child: Text.rich(
                          TextSpan(
                            text: hintText,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              color: hintCol,
                            ),
                            children: [
                              TextSpan(
                                text: ' *',
                                style: GoogleFonts.plusJakartaSans(
                                  color: const Color(0xFFC2410C),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                TextFormField(
                  controller: controller,
                  obscureText: isPassword && _obscurePassword,
                  keyboardType:
                      isEmail ? TextInputType.emailAddress : TextInputType.text,
                  validator: validator,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: textCol,
                  ),
                  decoration: InputDecoration(
                    hintText: isRequired ? null : hintText,
                    hintStyle: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: hintCol,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ],
            ),
          ),
          if (isPassword)
            IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20,
                color: AppColors.quietGrey,
              ),
              onPressed: () {
                setState(() => _obscurePassword = !_obscurePassword);
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppConfigProvider config;
    try {
      config = context.watch<AppConfigProvider>();
    } catch (_) {
      config = AppConfigProvider();
    }
    final isDark = config.isDarkMode;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: isDark
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1B212F), Color(0xFF0F1319)],
                )
              : AppColors.pageGradient,
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                    horizontal: 20.0, vertical: 16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Brand Logo
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0, bottom: 20.0),
                      child: Image.asset(
                        'assets/images/logo.png',
                        height: 95,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),

                    // Main Elevated Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24.0),
                      decoration: AppDecor.card(
                        radius: 32,
                        color:
                            isDark ? const Color(0xFF1D2128) : AppColors.card,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Card Title
                            Text(
                              config.tr(
                                _isLogin ? 'Welcome back' : 'Create account',
                                _isLogin
                                    ? 'மீண்டும் வருக'
                                    : 'கணக்கு தொடங்குங்கள்',
                              ),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color:
                                    isDark ? Colors.white : AppColors.deepInk,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Name field (Sign Up only)
                            if (!_isLogin) ...[
                              _buildInputField(
                                controller: _nameController,
                                hintText: config.tr('Full Name', 'முழு பெயர்'),
                                prefixIcon: Icons.person_outline,
                                isRequired: true,
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return config.tr('Please enter full name',
                                        'பெயரை உள்ளிடவும்');
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                            ],

                            // Email or Phone field
                            _buildInputField(
                              controller: _emailController,
                              hintText: config.tr(
                                _isLogin ? 'Email or Phone' : 'Email address',
                                _isLogin
                                    ? 'மின்னஞ்சல் அல்லது தொலைபேசி'
                                    : 'மின்னஞ்சல் முகவரி',
                              ),
                              prefixIcon: Icons.mail_outline,
                              isEmail: true,
                              isRequired: !_isLogin,
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return config.tr(
                                    _isLogin
                                        ? 'Please enter email or phone'
                                        : 'Please enter email',
                                    _isLogin
                                        ? 'மின்னஞ்சல் அல்லது தொலைபேசியை உள்ளிடவும்'
                                        : 'மின்னஞ்சலை உள்ளிடவும்',
                                  );
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),

                            // Password field
                            _buildInputField(
                              controller: _passwordController,
                              hintText: config.tr('Password', 'கடவுச்சொல்'),
                              prefixIcon: Icons.lock_outline,
                              isPassword: true,
                              isRequired: !_isLogin,
                              validator: (val) {
                                if (val == null || val.isEmpty) {
                                  return config.tr('Please enter password',
                                      'கடவுச்சொல்லை உள்ளிடவும்');
                                }
                                if (val.length < 6) {
                                  return config.tr('Min 6 characters',
                                      'குறைந்தது 6 எழுத்துக்கள்');
                                }
                                return null;
                              },
                            ),

                            // Required field note (Sign Up only matching UX reference)
                            if (!_isLogin) ...[
                              const SizedBox(height: 10),
                              Padding(
                                padding: const EdgeInsets.only(left: 4.0),
                                child: Row(
                                  children: [
                                    Text(
                                      '* ',
                                      style: GoogleFonts.plusJakartaSans(
                                        color: const Color(0xFFC2410C),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      config.tr(
                                          'Required field', 'கட்டாய புலம்'),
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: isDark
                                            ? const Color(0xFF94A3B8)
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            // Forgot Password (Sign in only)
                            if (_isLogin) ...[
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerRight,
                                child: InkWell(
                                  onTap: () =>
                                      _handleForgotPassword(config, isDark),
                                  child: Text(
                                    config.tr('Forgot Password?',
                                        'கடவுச்சொல் மறந்துவிட்டதா?'),
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? const Color(0xFFBDC7DB)
                                          : AppColors.steelBinder,
                                    ),
                                  ),
                                ),
                              ),
                            ],

                            // Terms & Privacy Policy Checkbox (Sign Up only)
                            if (!_isLogin) ...[
                              const SizedBox(height: 14),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  InkWell(
                                    onTap: () {
                                      setState(() =>
                                          _termsAccepted = !_termsAccepted);
                                    },
                                    borderRadius: BorderRadius.circular(6),
                                    child: Container(
                                      width: 20,
                                      height: 20,
                                      decoration: BoxDecoration(
                                        color: _termsAccepted
                                            ? AppColors.amber
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: _termsAccepted
                                              ? AppColors.amber
                                              : const Color(0xFF94A3B8),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: _termsAccepted
                                          ? const Icon(
                                              Icons.check,
                                              size: 14,
                                              color: AppColors.onAmberInk,
                                            )
                                          : null,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Wrap(
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          config.tr('I agree to ',
                                              'ஒப்புக்கொள்கிறேன்: '),
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 13,
                                            color: isDark
                                                ? const Color(0xFFBDC7DB)
                                                : AppColors.steelBinder,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () =>
                                              _showTermsDialog(context, config),
                                          child: Text(
                                            config.tr('Terms', 'விதிமுறைகள்'),
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: isDark
                                                  ? Colors.white
                                                  : AppColors.deepInk,
                                              decoration:
                                                  TextDecoration.underline,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          config.tr(' & ', ' & '),
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 13,
                                            color: isDark
                                                ? const Color(0xFFBDC7DB)
                                                : AppColors.steelBinder,
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () => _showPrivacyDialog(
                                              context, config),
                                          child: Text(
                                            config.tr('Privacy Policy',
                                                'தனியுரிமைக் கொள்கை'),
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                              color: isDark
                                                  ? Colors.white
                                                  : AppColors.deepInk,
                                              decoration:
                                                  TextDecoration.underline,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],

                            const SizedBox(height: 22),

                            // Primary Amber CTA Button
                            AppDecor.primaryPillButton(
                              label: config.tr(
                                _isLogin ? 'Sign in' : 'Register',
                                _isLogin ? 'உள்நுழைக' : 'பதிவு செய்',
                              ),
                              icon: Icons.arrow_forward_rounded,
                              isLoading: _isLoading,
                              onTap: () => _handleAuth(config),
                            ),

                            // Divider with "or" & Google Sign In (both Login & Sign Up)
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 16.0),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Container(
                                      height: 1,
                                      color: isDark
                                          ? const Color(0xFF334155)
                                          : const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12.0),
                                    child: Text(
                                      config.tr('or', 'அல்லது'),
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.quietGrey,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Container(
                                      height: 1,
                                      color: isDark
                                          ? const Color(0xFF334155)
                                          : const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Continue with Google Button
                            InkWell(
                              onTap: () => _signInWithGoogle(config),
                              borderRadius: BorderRadius.circular(100),
                              child: Container(
                                height: 52,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF282E38)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(
                                    color: isDark
                                        ? const Color(0xFF3D4758)
                                        : const Color(0xFFE2E8F0),
                                    width: 1.0,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: Image.asset(
                                        'assets/images/search.png',
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) =>
                                            const CustomPaint(
                                          painter: GoogleGLogoPainter(),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Flexible(
                                      child: Text(
                                        config.tr('Continue with Google',
                                            'Google மூலம் தொடரவும்'),
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? Colors.white
                                              : AppColors.deepInk,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            if (!kIsWeb &&
                                defaultTargetPlatform ==
                                    TargetPlatform.iOS) ...[
                              const SizedBox(height: 12),
                              InkWell(
                                onTap: () => _signInWithApple(config),
                                borderRadius: BorderRadius.circular(100),
                                child: Container(
                                  height: 52,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: isDark ? Colors.white : Colors.black,
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.apple,
                                        size: 22,
                                        color: isDark
                                            ? Colors.black
                                            : Colors.white,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        config.tr('Continue with Apple',
                                            'Apple மூலம் தொடரவும்'),
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? Colors.black
                                              : Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],

                            // Affirmative consent notice (Terms & Privacy Policy)
                            Padding(
                              padding: const EdgeInsets.only(top: 14.0),
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    config.tr(
                                        'By continuing, you agree to our ',
                                        'தொடர்வதன் மூலம், நீங்கள் எங்களின் '),
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      color: isDark
                                          ? const Color(0xFF94A3B8)
                                          : AppColors.quietGrey,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () =>
                                        _showTermsDialog(context, config),
                                    child: Text(
                                      config.tr('Terms', 'விதிமுறைகள்'),
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? Colors.white
                                            : AppColors.deepInk,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    config.tr(' and ', ' மற்றும் '),
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      color: isDark
                                          ? const Color(0xFF94A3B8)
                                          : AppColors.quietGrey,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () =>
                                        _showPrivacyDialog(context, config),
                                    child: Text(
                                      config.tr('Privacy Policy',
                                          'தனியுரிமைக் கொள்கை'),
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? Colors.white
                                            : AppColors.deepInk,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Bottom Link: Switch between Login & Sign Up
                    Padding(
                      padding: const EdgeInsets.only(top: 20.0, bottom: 12.0),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            config.tr(
                              _isLogin
                                  ? "Don't have an account? "
                                  : "Already have an account? ",
                              _isLogin
                                  ? 'கணக்கு இல்லையா? '
                                  : 'ஏற்கனவே கணக்கு உள்ளதா? ',
                            ),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.quietGrey,
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _isLogin = !_isLogin;
                                _formKey.currentState?.reset();
                              });
                            },
                            child: Text(
                              config.tr(
                                _isLogin ? 'Register' : 'Sign in',
                                _isLogin ? 'பதிவு செய்' : 'உள்நுழைக',
                              ),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color:
                                    isDark ? Colors.white : AppColors.deepInk,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Official Multi-Color Google G Logo
class GoogleGLogoPainter extends CustomPainter {
  const GoogleGLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;

    final bluePaint = Paint()..color = const Color(0xFF4285F4);
    final bluePath = Path();
    bluePath.moveTo(22.56 * scale, 12.25 * scale);
    bluePath.cubicTo(22.56 * scale, 11.47 * scale, 22.49 * scale, 10.72 * scale,
        22.36 * scale, 10.0 * scale);
    bluePath.lineTo(12.0 * scale, 10.0 * scale);
    bluePath.lineTo(12.0 * scale, 14.26 * scale);
    bluePath.lineTo(17.92 * scale, 14.26 * scale);
    bluePath.cubicTo(17.66 * scale, 15.63 * scale, 16.88 * scale, 16.79 * scale,
        15.71 * scale, 17.57 * scale);
    bluePath.lineTo(15.71 * scale, 20.34 * scale);
    bluePath.lineTo(19.28 * scale, 20.34 * scale);
    bluePath.cubicTo(21.36 * scale, 18.42 * scale, 22.56 * scale, 15.60 * scale,
        22.56 * scale, 12.25 * scale);
    canvas.drawPath(bluePath, bluePaint);

    final greenPaint = Paint()..color = const Color(0xFF34A853);
    final greenPath = Path();
    greenPath.moveTo(12.0 * scale, 23.0 * scale);
    greenPath.cubicTo(14.97 * scale, 23.0 * scale, 17.46 * scale, 22.02 * scale,
        19.28 * scale, 20.34 * scale);
    greenPath.lineTo(15.71 * scale, 17.57 * scale);
    greenPath.cubicTo(14.73 * scale, 18.23 * scale, 13.48 * scale,
        18.63 * scale, 12.0 * scale, 18.63 * scale);
    greenPath.cubicTo(9.14 * scale, 18.63 * scale, 6.71 * scale, 16.70 * scale,
        5.84 * scale, 14.10 * scale);
    greenPath.lineTo(2.18 * scale, 14.10 * scale);
    greenPath.lineTo(2.18 * scale, 16.94 * scale);
    greenPath.cubicTo(3.99 * scale, 20.53 * scale, 7.70 * scale, 23.0 * scale,
        12.0 * scale, 23.0 * scale);
    canvas.drawPath(greenPath, greenPaint);

    final yellowPaint = Paint()..color = const Color(0xFFFBBC05);
    final yellowPath = Path();
    yellowPath.moveTo(5.84 * scale, 14.10 * scale);
    yellowPath.cubicTo(5.62 * scale, 13.44 * scale, 5.49 * scale, 12.74 * scale,
        5.49 * scale, 12.0 * scale);
    yellowPath.cubicTo(5.49 * scale, 11.26 * scale, 5.62 * scale, 10.56 * scale,
        5.84 * scale, 9.90 * scale);
    yellowPath.lineTo(5.84 * scale, 7.06 * scale);
    yellowPath.lineTo(2.18 * scale, 7.06 * scale);
    yellowPath.cubicTo(1.43 * scale, 8.55 * scale, 1.0 * scale, 10.22 * scale,
        1.0 * scale, 12.0 * scale);
    yellowPath.cubicTo(1.0 * scale, 13.78 * scale, 1.43 * scale, 15.45 * scale,
        2.18 * scale, 16.94 * scale);
    yellowPath.lineTo(5.84 * scale, 14.10 * scale);
    canvas.drawPath(yellowPath, yellowPaint);

    final redPaint = Paint()..color = const Color(0xFFEA4335);
    final redPath = Path();
    redPath.moveTo(12.0 * scale, 5.38 * scale);
    redPath.cubicTo(13.62 * scale, 5.38 * scale, 15.06 * scale, 5.94 * scale,
        16.21 * scale, 7.02 * scale);
    redPath.lineTo(19.36 * scale, 3.87 * scale);
    redPath.cubicTo(17.45 * scale, 2.09 * scale, 14.97 * scale, 1.0 * scale,
        12.0 * scale, 1.0 * scale);
    redPath.cubicTo(7.70 * scale, 1.0 * scale, 3.99 * scale, 3.47 * scale,
        2.18 * scale, 7.06 * scale);
    redPath.lineTo(5.84 * scale, 9.90 * scale);
    redPath.cubicTo(6.71 * scale, 7.30 * scale, 9.14 * scale, 5.38 * scale,
        12.0 * scale, 5.38 * scale);
    canvas.drawPath(redPath, redPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Standalone route alias for Login Screen
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) => const AuthScreen(isLogin: true);
}

/// Standalone route alias for Create Account Screen
class CreateAccountScreen extends StatelessWidget {
  const CreateAccountScreen({super.key});

  @override
  Widget build(BuildContext context) => const AuthScreen(isLogin: false);
}
