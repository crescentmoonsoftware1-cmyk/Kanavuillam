import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/providers/app_config_provider.dart';
import '../services/api_service.dart';
import 'shell_screen.dart';

class FeedbackScreen extends StatefulWidget {
  final Map<String, dynamic>? userData;

  const FeedbackScreen({super.key, this.userData});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  int _rating = 4; // Default 4 stars matching mockup
  final TextEditingController _feedbackController = TextEditingController();
  bool _submitted = false;
  bool _isSubmitting = false;

  Future<void> _submitFeedback(AppConfigProvider config) async {
    if (_isSubmitting) return;
    if (_rating == 0 && _feedbackController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            config.tr(
              'Please provide a rating or feedback first.',
              'மதிப்பீடு அல்லது கருத்தை பதிவு செய்யவும்.',
            ),
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
          ),
          backgroundColor: const Color(0xFF1B212F),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final userEmail =
          (widget.userData?['email'] as String?)?.isNotEmpty == true
              ? widget.userData!['email'] as String
              : (prefs.getString('user_email') ?? '');

      final res = await ApiService.submitFeedback(
        rating: _rating,
        comment: _feedbackController.text.trim(),
        email: userEmail.isNotEmpty ? userEmail : null,
      );

      if (mounted) {
        if (res['success'] == true) {
          setState(() {
            _submitted = true;
          });
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                res['error'] ??
                    config.tr(
                      'Could not submit feedback. Please try again.',
                      'கருத்தை சமர்ப்பிக்க முடியவில்லை. மீண்டும் முயற்சிக்கவும்.',
                    ),
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
              ),
              backgroundColor: const Color(0xFFEF4444),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('[Feedback] Submission notice: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              config.tr(
                'Connection error. Please try again.',
                'இணைப்புப் பிழை. மீண்டும் முயற்சிக்கவும்.',
              ),
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
            ),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _exitToHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) => ShellScreen(userData: widget.userData),
      ),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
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
    final primaryTextColor = isDark ? Colors.white : const Color(0xFF18191D);
    final secondaryTextColor =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF8E94A0);
    final cardBg = isDark ? const Color(0xFF131B2E) : const Color(0xFFFCFDFF);
    final borderColor =
        isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: isDark
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0F172A), Color(0xFF1B212F)],
                )
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFE9EEF4), Color(0xFFD8DFE9)],
                ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // ── 1. Top 96px Badge ──
                              Container(
                                width: 96,
                                height: 96,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF222938)
                                      : const Color(0xFF2E3744),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFFBA73B),
                                    width: 4,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                          alpha: isDark ? 0.35 : 0.18),
                                      blurRadius: 28,
                                      offset: const Offset(0, 12),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 46,
                                ),
                              ).animate().scale(
                                  duration: 450.ms, curve: Curves.easeOutBack),
                              const SizedBox(height: 20),

                              // ── 2. Title & Subtitle ──────────────────────────────
                              Text(
                                config.tr(
                                  'Report Downloaded Successfully!',
                                  'அறிக்கை வெற்றிகரமாக பதிவிறக்கப்பட்டது!',
                                ),
                                textAlign: TextAlign.center,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: primaryTextColor,
                                  height: 1.25,
                                  letterSpacing: -0.2,
                                ),
                              )
                                  .animate()
                                  .fadeIn(delay: 150.ms)
                                  .slideY(begin: 0.1),
                              const SizedBox(height: 6),

                              Text(
                                config.tr(
                                  'How was your experience?',
                                  'உங்கள் அனுபவம் எப்படி இருந்தது?',
                                ),
                                textAlign: TextAlign.center,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: secondaryTextColor,
                                ),
                              ).animate().fadeIn(delay: 250.ms),
                              const SizedBox(height: 20),

                              if (!_submitted) ...[
                                // ── 3. 5 Outlined Stars filling with Amber #E58A18 ────
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(5, (index) {
                                    final isSelected = index < _rating;
                                    return GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _rating = index + 1;
                                        });
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4),
                                        child: AnimatedScale(
                                          scale: isSelected ? 1.08 : 1.0,
                                          duration:
                                              const Duration(milliseconds: 150),
                                          child: Icon(
                                            isSelected
                                                ? Icons.star_rounded
                                                : Icons.star_outline_rounded,
                                            size: 42,
                                            color: isSelected
                                                ? const Color(0xFFE58A18)
                                                : (isDark
                                                    ? const Color(0xFF64748B)
                                                    : const Color(0xFF8E94A0)),
                                          ),
                                        ),
                                      ),
                                    );
                                  }),
                                ).animate().fadeIn(delay: 350.ms),
                                const SizedBox(height: 24),

                                // ── 4. Compact 3-Line Rounded Feedback Text Area ─────
                                Container(
                                  width: double.infinity,
                                  height: 94,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  decoration: BoxDecoration(
                                    color: cardBg,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: borderColor,
                                      width: 1,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                            alpha: isDark ? 0.25 : 0.03),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: TextField(
                                    controller: _feedbackController,
                                    maxLines: 3,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w400,
                                      color: primaryTextColor,
                                    ),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                      hintText: config.tr(
                                        'Share your feedback with us (optional)...',
                                        'உங்கள் கருத்துக்களைப் பகிரவும் (விருப்பத்தேர்வு)...',
                                      ),
                                      hintStyle: GoogleFonts.plusJakartaSans(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w400,
                                        color: const Color(0xFF94A3B8),
                                      ),
                                      border: InputBorder.none,
                                    ),
                                  ),
                                )
                                    .animate()
                                    .fadeIn(delay: 450.ms)
                                    .slideY(begin: 0.08),
                                const SizedBox(height: 26),

                                // ── 5. Primary Action Button: Submit Feedback ─────────
                                InkWell(
                                  onTap: _isSubmitting
                                      ? null
                                      : () => _submitFeedback(config),
                                  borderRadius: BorderRadius.circular(100),
                                  child: Container(
                                    height: 56,
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          Color(0xFFFBA73B),
                                          Color(0xFFE58A18),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(100),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFE58A18)
                                              .withValues(alpha: 0.35),
                                          blurRadius: 24,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    alignment: Alignment.center,
                                    child: _isSubmitting
                                        ? const SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.5,
                                              color: Color(0xFF1E252D),
                                            ),
                                          )
                                        : Text(
                                            config.tr('Submit Feedback',
                                                'கருத்தை சமர்ப்பிக்கவும்'),
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: const Color(0xFF1E252D),
                                              letterSpacing: 0.2,
                                            ),
                                          ),
                                  ),
                                ).animate().fadeIn(delay: 550.ms),
                                const SizedBox(height: 12),
                              ] else ...[
                                // ── 4b. Thank You Confirmation Card ───────────────────
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20, vertical: 22),
                                  decoration: BoxDecoration(
                                    color: cardBg,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(color: borderColor),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                            alpha: isDark ? 0.25 : 0.04),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    children: [
                                      const Icon(
                                        Icons.favorite_rounded,
                                        color: Color(0xFFE58A18),
                                        size: 32,
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        config.tr(
                                          'Thank you! Your feedback helps us improve Kanavu illam.',
                                          'நன்றி! உங்கள் கருத்து கனவு இல்லம் செயலியை மேம்படுத்த உதவுகிறது.',
                                        ),
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: primaryTextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                                    .animate()
                                    .fadeIn()
                                    .scale(curve: Curves.easeOutBack),
                                const SizedBox(height: 24),
                              ],

                              // ── 6. Secondary Action Button: Exit to Home ─────────
                              InkWell(
                                onTap: _exitToHome,
                                borderRadius: BorderRadius.circular(100),
                                child: Container(
                                  height: 56,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: cardBg,
                                    borderRadius: BorderRadius.circular(100),
                                    border: Border.all(
                                      color: borderColor,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                            alpha: isDark ? 0.25 : 0.03),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.home_rounded,
                                        size: 20,
                                        color: primaryTextColor,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        config.tr('Exit to Home',
                                            'முகப்புக்குச் செல்'),
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: primaryTextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ).animate().fadeIn(delay: 600.ms),
                            ],
                          ),
                        ),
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
