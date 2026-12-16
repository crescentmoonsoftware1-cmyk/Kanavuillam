import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/providers/app_config_provider.dart';
import 'secure_payment_screen.dart';

/// Screen converted from dircetion/code.html & screen.png.
/// Displays the uploaded 2D floor plan card and the "Choose Plot Facing Direction" dialog.
class DirectionScreen extends StatefulWidget {
  final XFile groundFile;
  final Uint8List? groundFileBytes;
  final XFile? firstFloorFile;
  final XFile? secondFloorFile;
  final int selectedFloors;
  final Function(
    XFile ground,
    XFile? first,
    XFile? second,
    int floors,
    Set<String> selectedIds,
    String orientation,
  )? onStartGeneration;

  const DirectionScreen({
    super.key,
    required this.groundFile,
    this.groundFileBytes,
    this.firstFloorFile,
    this.secondFloorFile,
    this.selectedFloors = 0,
    this.onStartGeneration,
  });

  @override
  State<DirectionScreen> createState() => _DirectionScreenState();
}

class _DirectionScreenState extends State<DirectionScreen>
    with SingleTickerProviderStateMixin {
  late XFile _currentFile;
  String _selectedDirection = 'East';

  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _currentFile = widget.groundFile;

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _scaleAnimation = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );

    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _onConfirmAndContinue() async {
    final selectedIdsSet = {'3d', 'vastu', 'cost', 'structural'};

    final bool? completed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SecurePaymentScreen(
          amount: 499.0,
          selectedItems: const [
            '3D Visualization',
            'Vastu Analysis',
            'Cost Estimation',
            'Structural Design',
          ],
          file: _currentFile,
          fileName: _currentFile.name,
          onFinish: () {
            widget.onStartGeneration?.call(
              _currentFile,
              widget.firstFloorFile,
              widget.secondFloorFile,
              widget.selectedFloors,
              selectedIdsSet,
              _selectedDirection,
            );
          },
        ),
      ),
    );

    if (mounted && completed == true) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      }
    }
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
      backgroundColor: Colors.transparent,
      body: SizedBox(
        width: double.infinity,
        height: double.infinity,
        child: Stack(
          children: [
            // ── 1. BLURRED UPLOAD SCREEN BACKDROP ─────────────────────────
            Positioned.fill(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                behavior: HitTestBehavior.opaque,
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.30),
                  ),
                ),
              ),
            ),

            // ── 2. TOP BACK BUTTON ────────────────────────────────────────
            Positioned(
              top: 0,
              left: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  child: InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(100),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF222938)
                            : Colors.white.withValues(alpha: 0.9),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: config.borderColor,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x101B212F),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 16,
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF364050),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ── 3. CHOOSE PLOT FACING DIRECTION CARD ─────────────────────
            Positioned.fill(
              top: 56,
              child: Center(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 24,
                    ),
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                          child: Container(
                            width: 350,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(32),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x4D1B212F),
                                  blurRadius: 60,
                                  offset: Offset(0, 24),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(32),
                              child: ColoredBox(
                                color: config.cardColor,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                // A. Header Band with Compass Needle
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFF364050),
                                        Color(0xFF1B212F),
                                      ],
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Compass Icon Circle
                                      Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF2E3744),
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: const Color(0xFFFBA73B),
                                            width: 1.5,
                                          ),
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Color(0x33000000),
                                              blurRadius: 8,
                                              offset: Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: const Center(
                                          child: Icon(
                                            Icons.explore_rounded,
                                            size: 26,
                                            color: Color(0xFFE58A18),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              config.tr(
                                                'Choose Plot Facing Direction',
                                                'மனையின் திசையைத் தேர்வுசெய்க',
                                              ),
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                fontSize: 19,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                                letterSpacing: -0.3,
                                                height: 1.25,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              config.tr(
                                                'Which direction does your main entrance face?',
                                                'உங்கள் வீட்டின் பிரதான வாசல் எந்தத் திசையை நோக்கியுள்ளது?',
                                              ),
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w400,
                                                color: Colors.white
                                                    .withValues(alpha: 0.7),
                                                height: 1.3,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // B. 2x2 Direction Grid & Controls
                                Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    children: [
                                      // 2x2 Grid
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _buildDirectionCard(
                                              direction: 'East',
                                              name: config.tr(
                                                'East',
                                                'கிழக்கு',
                                              ),
                                              caption: config.tr(
                                                'Sunrise / Prosperity',
                                                'சூரிய உதயம் / வளம்',
                                              ),
                                              icon: Icons.wb_sunny_outlined,
                                              config: config,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: _buildDirectionCard(
                                              direction: 'North',
                                              name: config.tr(
                                                'North',
                                                'வடக்கு',
                                              ),
                                              caption: config.tr(
                                                'Kubera / Wealth Zone',
                                                'குபேர மூலை / செல்வம்',
                                              ),
                                              icon: Icons.explore_outlined,
                                              config: config,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _buildDirectionCard(
                                              direction: 'West',
                                              name: config.tr(
                                                'West',
                                                'மேற்கு',
                                              ),
                                              caption: config.tr(
                                                'Vayu Moolai / Wind',
                                                'வாயு மூலை / காற்று',
                                              ),
                                              icon: Icons.air_rounded,
                                              config: config,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: _buildDirectionCard(
                                              direction: 'South',
                                              name: config.tr(
                                                'South',
                                                'தெற்கு',
                                              ),
                                              caption: config.tr(
                                                'Yama / Strength',
                                                'எம மூலை / வலிமை',
                                              ),
                                              icon: Icons
                                                  .local_fire_department_outlined,
                                              config: config,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),

                                      // C. Info Note
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? const Color(0xFF222938)
                                              : const Color(0xFFF1F5F9),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          border: Border.all(
                                            color: config.borderColor,
                                          ),
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Icon(
                                              Icons.info_outline_rounded,
                                              size: 16,
                                              color: isDark
                                                  ? const Color(0xFFFBA73B)
                                                  : const Color(0xFF64748B),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                config.tr(
                                                  'Vastu score is calculated based on your entrance direction. Correct selection = accurate report.',
                                                  'உங்கள் வாசல் திசையை அடிப்படையாகக் கொண்டு வாஸ்து மதிப்பெண் கணக்கிடப்படுகிறது.',
                                                ),
                                                style:
                                                    GoogleFonts.plusJakartaSans(
                                                  fontSize: 11.5,
                                                  color: isDark
                                                      ? const Color(0xFFCBD5E1)
                                                      : const Color(
                                                          0xFF364050,
                                                        ),
                                                  height: 1.35,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 16),

                                      // D. Confirm CTA Button
                                      GestureDetector(
                                        onTap: _onConfirmAndContinue,
                                        child: Container(
                                          height: 54,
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
                                            borderRadius: BorderRadius.circular(
                                              100,
                                            ),
                                            boxShadow: const [
                                              BoxShadow(
                                                color: Color(0x59E58A18),
                                                blurRadius: 20,
                                                offset: Offset(0, 6),
                                              ),
                                            ],
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  config.tr(
                                                    'Confirm & Continue',
                                                    'உறுதி செய்து தொடர்க',
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: GoogleFonts
                                                      .plusJakartaSans(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w700,
                                                    color: const Color(
                                                      0xFF1E252D,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              const Icon(
                                                Icons.arrow_forward_rounded,
                                                size: 20,
                                                color: Color(0xFF1E252D),
                                              ),
                                            ],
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
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDirectionCard({
    required String direction,
    required String name,
    required String caption,
    required IconData icon,
    required AppConfigProvider config,
  }) {
    final isSelected = _selectedDirection == direction;
    final isDark = config.isDarkMode;

    return GestureDetector(
      onTap: () => setState(() => _selectedDirection = direction),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        height: 96,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF3A2E1C) : const Color(0xFFFDEBCB))
              : (isDark ? const Color(0xFF222938) : const Color(0xFFF4F7FB)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFFE58A18) : config.borderColor,
            width: isSelected ? 1.5 : 1.0,
          ),
          boxShadow: isSelected
              ? const [
                  BoxShadow(
                    color: Color(0x26E58A18),
                    blurRadius: 14,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Stack(
          children: [
            // Check badge
            if (isSelected)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE58A18),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.check_rounded,
                      size: 13,
                      color: Color(0xFF1E252D),
                    ),
                  ),
                ),
              ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Top Icon Circle
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white.withValues(alpha: 0.8)
                        : const Color(0xFFE9EEF4),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 17,
                    color: isSelected
                        ? const Color(0xFFB46205)
                        : const Color(0xFF364050),
                  ),
                ),

                // Name & Caption
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? const Color(0xFFFBA73B)
                            : config.primaryTextColor,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      caption,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w400,
                        color: isSelected
                            ? const Color(0xFFFBA73B)
                            : config.secondaryTextColor,
                        height: 1.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
