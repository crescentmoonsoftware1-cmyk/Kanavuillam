import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../core/providers/app_config_provider.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_decor.dart';
import '../services/api_service.dart';

class VastuScreen extends StatefulWidget {
  final Map<String, dynamic> projectData;
  final void Function(int tabIndex)? onNavigateToTab;
  final VoidCallback? onNavigateToNext;
  final VoidCallback? onBack;

  const VastuScreen({
    super.key,
    required this.projectData,
    this.onNavigateToTab,
    this.onNavigateToNext,
    this.onBack,
  });

  @override
  State<VastuScreen> createState() => _VastuScreenState();
}

class _VastuScreenState extends State<VastuScreen> {
  int _currentSubTab = 0; // 0: Score, 1: Rooms, 2: Fixes, 3: Dates
  int _analysisFilter = 0; // 0: All, 1: Strengths, 2: Violations, 3: Fixes
  int _selectedCalendarDay = 24; // Default to Nov 24 Karthigai Vastu Day
  DateTime _displayedMonth = DateTime(2026, 11, 1);

  late Future<Map<String, dynamic>> _vastuFuture;
  final Map<String, Map<String, dynamic>> _resultsCache = {};
  String? _activeLangKey;

  @override
  void initState() {
    super.initState();
    final initialVastu = widget.projectData['vastu_data'] ??
        widget.projectData['_vastu'] ??
        (widget.projectData['model_data'] is Map
            ? widget.projectData['model_data']['_vastu']
            : null);
    if (initialVastu != null && initialVastu is Map) {
      _resultsCache['EN'] = Map<String, dynamic>.from(initialVastu);
    }
    _vastuFuture = Future.value(_resultsCache['EN'] ?? _getDemoVastuData('EN'));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppConfigProvider config;
    try {
      config = context.watch<AppConfigProvider>();
    } catch (_) {
      config = AppConfigProvider();
    }
    final langKey = config.isTamil ? 'TA' : 'EN';
    if (_activeLangKey != langKey) {
      _activeLangKey = langKey;
      _vastuFuture = _fetchVastuData(langKey);
    }
  }

  Future<Map<String, dynamic>> _fetchVastuData(String lang) async {
    if (_resultsCache.containsKey(lang)) {
      return _resultsCache[lang]!;
    }

    final pId = widget.projectData['id']?.toString();

    // Check if local projectData already has pre-computed vastu
    final localVastu = widget.projectData['vastu_data'] ??
        widget.projectData['_vastu'] ??
        (widget.projectData['model_data'] is Map
            ? widget.projectData['model_data']['_vastu']
            : null);

    if (pId == null || pId.isEmpty || pId == 'demo') {
      if (localVastu != null && localVastu is Map) {
        final mapped = Map<String, dynamic>.from(localVastu);
        if (lang == 'TA') {
          final demo = _getDemoVastuData(lang);
          demo['score'] = mapped['score'] ?? demo['score'];
          demo['grade'] = mapped['grade'] ?? demo['grade'];
          demo['rooms'] = mapped['rooms'] ?? demo['rooms'];
          demo['orientation'] = mapped['orientation'] ?? demo['orientation'];
          _resultsCache[lang] = demo;
          return demo;
        }
        _resultsCache[lang] = mapped;
        return mapped;
      }
      final demo = _getDemoVastuData(lang);
      _resultsCache[lang] = demo;
      return demo;
    }

    try {
      final res = await ApiService().analyzeVastu(
        pId,
        lang: lang == 'TA' ? 'Tamil' : 'English',
      );
      _resultsCache[lang] = res;
      return res;
    } catch (e) {
      if (localVastu != null && localVastu is Map) {
        final mapped = Map<String, dynamic>.from(localVastu);
        if (lang == 'TA') {
          final demo = _getDemoVastuData(lang);
          demo['score'] = mapped['score'] ?? demo['score'];
          demo['grade'] = mapped['grade'] ?? demo['grade'];
          demo['rooms'] = mapped['rooms'] ?? demo['rooms'];
          demo['orientation'] = mapped['orientation'] ?? demo['orientation'];
          _resultsCache[lang] = demo;
          return demo;
        }
        _resultsCache[lang] = mapped;
        return mapped;
      }
      final demo = _getDemoVastuData(lang);
      _resultsCache[lang] = demo;
      return demo;
    }
  }

  Map<String, dynamic> _getDemoVastuData(String lang) {
    final isTamil = lang == 'TA';
    return {
      'score': 65,
      'grade': 'B',
      'orientation': 'East',
      'strengths': isTamil
          ? [
              'முதன்மை வாயில் 3-வது பாதத்தில் (இந்திரன்) சாதகமாக அமைந்துள்ளது.',
              'பூஜை அறை வடகிழக்கு ஈசான்ய பகுதியில் நேர்த்தியாக அமைந்துள்ளது.',
              'அறைகளின் இட ஒதுக்கீடு முக்கிய வாஸ்து விகிதாச்சாரங்களுடன் பொருந்துகிறது.'
            ]
          : [
              'Main entrance located in favorable 3rd Pada (Indra)',
              'Puja room aligned to pristine North-East quadrant',
              'Spatial room allocation aligns with core Vastu proportions'
            ],
      'violations': isTamil
          ? [
              'கழிவுநீர்த் தொட்டி பிரம்மஸ்தான சுற்றளவோடு மோதுகிறது.',
              'முதன்மை படுக்கையறை வடகிழக்கில் உள்ளது (அக்னி/வருண முரண்பாடு).',
              'சமையலறை மூழ்கி மற்றும் சமையல் அடுப்பு அருகில் வைக்கப்பட்டுள்ளது.',
              'முக்கிய படிக்கட்டு நுழைவாயிலுக்கு அருகில் எதிர்-கடிகார திசையில் சுழல்கிறது.',
              'வடகிழக்கு மண்டலத்தில் கனரக மரச்சாமான்கள் வைக்கப்பட்டுள்ளன.'
            ]
          : [
              'Septic tank positioning clashes with Brahmasthan perimeter',
              'Master bedroom located in North-East (Agni/Varuna clash)',
              'Kitchen sink and cooking stove placed adjacent',
              'Main staircase rotating anti-clockwise near foyer',
              'Heavy furniture placed in the North-East zone'
            ],
      'whyPointsReduced': isTamil
          ? [
              'படுக்கையறை தவறான திசை: 15 புள்ளிகள் குறைப்பு (-15 pts)',
              'பூஜை அறை அக்னி மூலையில்: 10 புள்ளிகள் குறைப்பு (-10 pts)',
              'படிக்கட்டு சுழற்சி அமைப்பு: 10 புள்ளிகள் குறைப்பு (-10 pts)'
            ]
          : [
              'Master bedroom located in North-East (Agni/Varuna clash)',
              'Kitchen sink and cooking stove placed adjacent',
              'Main staircase rotating anti-clockwise near foyer'
            ],
      'rooms': [
        {
          'title': isTamil ? 'வரவேற்பறை' : 'Living Room',
          'subtitle': 'North-West',
          'isCorrect': true,
          'icon': Icons.chair_outlined,
          'analysis': isTamil
              ? [
                  'சரியான வாஸ்து அமைவிடம்',
                  'நேர்மறை ஆற்றலை ஈர்க்கிறது',
                  'நல்வாழ்விற்கு உகந்தது'
                ]
              : [
                  'Perfect Vastu placement',
                  'Enhances positive energy',
                  'Optimal for well-being'
                ]
        },
        {
          'title': isTamil ? 'சமையலறை' : 'Kitchen',
          'subtitle': 'South-East',
          'isCorrect': true,
          'icon': Icons.local_fire_department_outlined,
          'analysis': isTamil
              ? [
                  'அக்னி மூலை - உகந்த அமைவிடம்',
                  'ஆரோக்கியத்தை மேம்படுத்துகிறது',
                  'காலை சூரிய ஒளி பயன்'
                ]
              : [
                  'Ideal Agni fire corner',
                  'Improves digestion & health',
                  'Harnesses morning solar rays'
                ]
        },
        {
          'title': isTamil ? 'கழிவறை' : 'Bathroom',
          'subtitle': 'North-West',
          'isCorrect': true,
          'icon': Icons.bathtub_outlined,
          'analysis': isTamil
              ? [
                  'வாயு மூலை சரியான இடம்',
                  'கழிவுகளை வெளியேற்ற உகந்தது',
                  'துர்நாற்றம் பரவாது'
                ]
              : [
                  'Vayu wind zone alignment',
                  'Optimal waste elimination',
                  'No damp stagnation'
                ]
        },
        {
          'title': isTamil ? 'முதன்மை படுக்கையறை' : 'Master Bedroom',
          'subtitle': 'North-East',
          'isCorrect': false,
          'icon': Icons.bed_outlined,
          'analysis': isTamil
              ? [
                  'கடுமையான வாஸ்து குறைபாடு',
                  'தென்மேற்கிற்கு மாற்ற வேண்டும்',
                  'மன அமைதியின்மை ஏற்படும்'
                ]
              : [
                  'Severe Vastu violation',
                  'Heavy load in spiritual zone',
                  'Weakens decisions & finances'
                ]
        },
        {
          'title': isTamil ? 'பூஜை அறை' : 'Pooja Room',
          'subtitle': 'South-East',
          'isCorrect': false,
          'icon': Icons.wb_sunny_outlined,
          'analysis': isTamil
              ? [
                  'அக்னி மூலையில் அமைத்தல் கூடாது',
                  'வடகிழக்கு ஈசான்யத்திற்கு மாற்றவும்',
                  'மனஅமைதி பாதிக்கும்'
                ]
              : [
                  'Wrong fire placement for worship',
                  'Shift to North-East Ishanya',
                  'Spiritual disturbance'
                ]
        },
      ],
      'fixes': [
        {
          'number': '1',
          'issue': isTamil
              ? 'முதன்மை படுக்கையறை வடகிழக்கில் உள்ளது'
              : 'Master bedroom in North-East',
          'fix': isTamil
              ? 'பூஜை அல்லது படிப்பு அறையாக மாற்றவும்'
              : 'Convert to prayer or study space',
          'points': '+15 pts',
        },
        {
          'number': '2',
          'issue': isTamil
              ? 'படுக்கை வடகிழக்கு நோக்கி உள்ளது'
              : 'Bed frame in North-East',
          'fix': isTamil
              ? 'படுக்கையை தென்மேற்கு நோக்கி நகர்த்தவும்'
              : 'Move bed to South-West quadrant',
          'points': '+8 pts',
        },
        {
          'number': '3',
          'issue': isTamil
              ? 'பூஜை அறை தென்கிழக்கில் உள்ளது'
              : 'Pooja room in South-East',
          'fix': isTamil
              ? 'பூஜை அறையை வடகிழக்கிற்கு மாற்றவும்'
              : 'Shift pooja altar to North-East',
          'points': '+10 pts',
        },
        {
          'number': '4',
          'issue': isTamil
              ? 'திசை ஆற்றல் முரண்பாடுகள்'
              : 'Quadrant energy conflicts',
          'fix': isTamil
              ? 'வாஸ்து பிரமிடு அல்லது படிகங்களை பொருத்தவும்'
              : 'Install Vastu brass pyramid energy studs',
          'points': '+2 pts',
        },
      ]
    };
  }

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppConfigProvider>();
    final isDark = config.isDarkMode;
    final isTamil = config.isTamil;
    final langKey = isTamil ? 'TA' : 'EN';
    final rawPlanName = widget.projectData['name']?.toString() ?? '';
    final planName = (rawPlanName.isEmpty ||
            rawPlanName.contains('|') ||
            rawPlanName.toLowerCase().contains('kanavuillam'))
        ? 'Kanavu Illam'
        : rawPlanName;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: config.canvasGradient,
        ),
        child: SafeArea(
          child: FutureBuilder<Map<String, dynamic>>(
            future: _vastuFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !_resultsCache.containsKey(langKey)) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(color: AppColors.amber),
                      const SizedBox(height: 16),
                      Text(
                        isTamil
                            ? 'வாஸ்து பகுப்பாய்வு செய்யப்படுகிறது...'
                            : 'Analyzing Vastu layout...',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : AppColors.inkQuiet,
                        ),
                      ),
                    ],
                  ),
                );
              }

              if (snapshot.hasError ||
                  !snapshot.hasData ||
                  snapshot.data == null) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            size: 52, color: AppColors.amber),
                        const SizedBox(height: 14),
                        Text(
                          isTamil
                              ? 'வாஸ்து அறிக்கை கிடைக்கவில்லை'
                              : 'Vastu Analysis Unavailable',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : AppColors.inkPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isTamil
                              ? 'வாஸ்து அறிக்கையைப் பெற முடியவில்லை. இணைய இணைப்பை சரிபார்த்து மீண்டும் முயற்சிக்கவும்.'
                              : 'Could not fetch Vastu evaluation. Please check your internet connection and try again.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : AppColors.inkQuiet,
                          ),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              _vastuFuture = _fetchVastuData(langKey);
                            });
                          },
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(isTamil
                              ? 'மீண்டும் முயற்சி செய்'
                              : 'Retry Analysis'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.amber,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final rawData = snapshot.data!;

              // Unwrap active floor data (backend returns { "ground": { ... }, "first": { ... } })
              Map<String, dynamic> data = rawData;
              if (rawData.containsKey('ground') && rawData['ground'] is Map) {
                data = Map<String, dynamic>.from(rawData['ground'] as Map);
              } else if (rawData['rooms'] == null && rawData.isNotEmpty) {
                final match = rawData.values.firstWhere(
                  (v) => v is Map && (v).containsKey('rooms'),
                  orElse: () => null,
                );
                if (match != null) {
                  data = Map<String, dynamic>.from(match as Map);
                }
              }

              final int score =
                  (data['score'] is num) ? (data['score'] as num).toInt() : 100;
              final String grade = score >= 90
                  ? 'A+'
                  : (score >= 80
                      ? 'A'
                      : (score >= 65 ? 'B' : 'C'));
              final String orientation =
                  data['orientation']?.toString() ?? 'North';
              final int pointsLost = (100 - score).clamp(0, 100);

              final List strengths = (data['strengths'] is List)
                  ? (data['strengths'] as List)
                  : [];

              final List violations = (data['violations'] is List)
                  ? (data['violations'] as List)
                  : [];

              final List whyPointsReduced = (data['whyPointsReduced'] is List)
                  ? (data['whyPointsReduced'] as List)
                  : [];

              final List rooms =
                  (data['rooms'] is List) ? (data['rooms'] as List) : [];

              final List fixes =
                  (data['fixes'] is List) ? (data['fixes'] as List) : [];

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20.0, vertical: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ── 1. HEADER ROW ─────────────────────────────────────
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      planName,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? Colors.white
                                            : AppColors.inkPrimary,
                                        letterSpacing: -0.3,
                                        height: 1.15,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      isTamil
                                          ? 'வாஸ்து அறிக்கை'
                                          : 'Vastu report',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: isDark
                                            ? const Color(0xFF94A3B8)
                                            : AppColors.inkQuiet,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // Language Toggle Capsule
                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF1E293B)
                                      : AppColors.card,
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(
                                      color: isDark
                                          ? const Color(0xFF334155)
                                          : AppColors.borderLight),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    GestureDetector(
                                      onTap: () {
                                        if (isTamil) {
                                          config.setTamil(false);
                                          setState(() {
                                            _vastuFuture =
                                                _fetchVastuData('EN');
                                          });
                                        }
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: !isTamil
                                              ? (isDark
                                                  ? Colors.white
                                                  : AppColors.inkDark)
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(100),
                                        ),
                                        child: Text(
                                          'EN',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: !isTamil
                                                ? (isDark
                                                    ? Colors.black
                                                    : Colors.white)
                                                : (isDark
                                                    ? const Color(0xFF94A3B8)
                                                    : AppColors.inkMuted),
                                          ),
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () {
                                        if (!isTamil) {
                                          config.setTamil(true);
                                          setState(() {
                                            _vastuFuture =
                                                _fetchVastuData('TA');
                                          });
                                        }
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: isTamil
                                              ? (isDark
                                                  ? Colors.white
                                                  : AppColors.inkDark)
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(100),
                                        ),
                                        child: Text(
                                          'தமிழ்',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: isTamil
                                                ? (isDark
                                                    ? Colors.black
                                                    : Colors.white)
                                                : (isDark
                                                    ? const Color(0xFF94A3B8)
                                                    : AppColors.inkMuted),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),

                        // ── 2. MAIN TABS ROW (Fixed 5-Tab Bar, Fits All Devices) ─────
                        SizedBox(
                          height: 34,
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildMainTabChip(
                                  title: '3D',
                                  isActive: false,
                                  isDark: isDark,
                                  onTap: () => widget.onNavigateToTab?.call(1),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _buildMainTabChip(
                                  title: isTamil ? 'வாஸ்து' : 'Vastu',
                                  isActive: true,
                                  isDark: isDark,
                                  onTap: () {},
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _buildMainTabChip(
                                  title: isTamil ? 'செலவு' : 'Cost',
                                  isActive: false,
                                  isDark: isDark,
                                  onTap: () => widget.onNavigateToTab?.call(3),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _buildMainTabChip(
                                  title: isTamil ? 'அமைப்பு' : 'Structure',
                                  isActive: false,
                                  isDark: isDark,
                                  onTap: () => widget.onNavigateToTab?.call(4),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: _buildMainTabChip(
                                  title: isTamil ? 'அறிக்கை' : 'Download',
                                  isActive: false,
                                  isDark: isDark,
                                  onTap: () => widget.onNavigateToTab?.call(5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // ── 3. SUB TABS (Score, Rooms, Fixes, Dates with underline) ──
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2.0),
                          child: Row(
                            children: [
                              _buildSubTabItem(
                                index: 0,
                                title: isTamil ? 'மதிப்பெண்' : 'Score',
                                isActive: _currentSubTab == 0,
                                isDark: isDark,
                              ),
                              _buildSubTabItem(
                                index: 1,
                                title: isTamil ? 'அறைகள்' : 'Rooms',
                                isActive: _currentSubTab == 1,
                                isDark: isDark,
                              ),
                              _buildSubTabItem(
                                index: 2,
                                title: isTamil ? 'பரிகாரங்கள்' : 'Fixes',
                                isActive: _currentSubTab == 2,
                                isDark: isDark,
                              ),
                              _buildSubTabItem(
                                index: 3,
                                title: isTamil ? 'நாட்கள்' : 'Dates',
                                isActive: _currentSubTab == 3,
                                isDark: isDark,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),

                        // ── 4. CONTENT CARD (Radius 28, Elevated Card) ────────
                        Expanded(
                          child: _currentSubTab == 3
                              ? _buildDatesSubTab(isTamil, orientation,
                                  isDark: isDark)
                              : Container(
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF131B2E)
                                        : AppColors.card,
                                    borderRadius: BorderRadius.circular(28),
                                    border: Border.all(
                                        color: isDark
                                            ? const Color(0xFF1E293B)
                                            : AppColors.borderLight),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color(0x141B212F),
                                        blurRadius: 32,
                                        offset: Offset(0, 12),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(28),
                                    child: _buildSubTabContent(
                                      subTab: _currentSubTab,
                                      score: score,
                                      grade: grade,
                                      orientation: orientation,
                                      pointsLost: pointsLost,
                                      strengths: strengths,
                                      violations: violations,
                                      whyPointsReduced: whyPointsReduced,
                                      rooms: rooms,
                                      fixes: fixes,
                                      isTamil: isTamil,
                                      isDark: isDark,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // ── SUBTAB WITH ACTIVE UNDERLINE ───────────────────────────────────────────
  Widget _buildSubTabItem({
    required int index,
    required String title,
    required bool isActive,
    bool isDark = false,
  }) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _currentSubTab = index),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                    color: isActive
                        ? (isDark ? Colors.white : AppColors.inkPrimary)
                        : (isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B)),
                  ),
                ),
                if (index == 3) ...[
                  const SizedBox(width: 4),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE97714),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              height: 3,
              width: 55,
              decoration: BoxDecoration(
                color: isActive ? const Color(0xFFE97714) : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── MAIN TAB CHIP ──────────────────────────────────────────────────────────
  Widget _buildMainTabChip({
    required String title,
    required bool isActive,
    required VoidCallback onTap,
    bool isDark = false,
  }) {
    return GestureDetector(
      onTap: isActive ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          color: isActive
              ? (isDark ? Colors.white : AppColors.inkDark)
              : (isDark ? const Color(0xFF1E293B) : AppColors.card),
          borderRadius: BorderRadius.circular(100),
          border: isActive
              ? null
              : Border.all(
                  color:
                      isDark ? const Color(0xFF334155) : AppColors.borderLight),
          boxShadow: isActive
              ? const [
                  BoxShadow(
                    color: Color(0x141B212F),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  )
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            title,
            maxLines: 1,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isActive
                  ? (isDark ? Colors.black : Colors.white)
                  : (isDark ? const Color(0xFF94A3B8) : AppColors.inkMuted),
            ),
          ),
        ),
      ),
    );
  }

  // ── SUBTAB CONTENT SWITCHER ────────────────────────────────────────────────
  Widget _buildSubTabContent({
    required int subTab,
    required int score,
    required String grade,
    required String orientation,
    required int pointsLost,
    required List strengths,
    required List violations,
    required List whyPointsReduced,
    required List rooms,
    required List fixes,
    required bool isTamil,
    bool isDark = false,
  }) {
    switch (subTab) {
      case 1:
        return _buildRoomsView(rooms, isTamil, isDark: isDark);
      case 2:
        return _buildFixesView(
          strengths: strengths,
          violations: violations,
          fixes: fixes,
          score: score,
          isTamil: isTamil,
          isDark: isDark,
        );
      case 0:
      default:
        return _buildScoreView(
          score: score,
          grade: grade,
          orientation: orientation,
          pointsLost: pointsLost,
          whyPointsReduced: whyPointsReduced,
          isTamil: isTamil,
          isDark: isDark,
        );
    }
  }

  // ── 1. SCORE SUBTAB (1:1 with Stitch Prototype) ───────────────────────────
  Widget _buildScoreView({
    required int score,
    required String grade,
    required String orientation,
    required int pointsLost,
    required List whyPointsReduced,
    required bool isTamil,
    bool isDark = false,
  }) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Orientation Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$orientation Facing',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppColors.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isTamil ? 'வீட்டின் திசை அமைப்பு' : 'House orientation',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color:
                          isDark ? const Color(0xFF94A3B8) : AppColors.inkQuiet,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1E293B)
                      : AppColors.canvasGradientTop,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  orientation,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color:
                        isDark ? const Color(0xFFCBD5E1) : AppColors.inkMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Big Score: 65 / 100 with Grade B
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    score.toString(),
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 56,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppColors.inkPrimary,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '/100',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color:
                          isDark ? const Color(0xFF94A3B8) : AppColors.inkQuiet,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFFE58A18) : AppColors.inkDark,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  'Grade $grade',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Amber Progress Bar
          Container(
            width: double.infinity,
            height: 10,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(100),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: (score / 100.0).clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  gradient: AppColors.amberGradient,
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Score Deductions or Perfect Alignment
          if (whyPointsReduced.isEmpty && pointsLost == 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF064E3B).withValues(alpha: 0.3)
                    : const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF16A34A)
                      : const Color(0xFFA7F3D0),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded,
                      color: Color(0xFF10B981), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isTamil
                          ? 'வாஸ்து விதிகளின்படி உங்களின் வரைபடம் சிறப்பான அமைப்பைப் பெற்றுள்ளது. புள்ளிகள் எதுவும் குறைக்கப்படவில்லை!'
                          : 'Your layout adheres excellently to Vastu principles. No points deducted!',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? const Color(0xFF6EE7B7)
                            : const Color(0xFF065F46),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                      color: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFE2E8F0)),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isTamil ? 'மதிப்பெண் குறைவு' : 'Score reduced',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppColors.inkPrimary,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.amberTint,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      '-$pointsLost points',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.amberDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Numbered Reason Rows
            if (whyPointsReduced.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  isTamil
                      ? 'குறிப்பிட்ட குறைபாடுகள் எதுவும் பதிவு செய்யப்படவில்லை.'
                      : 'No specific reduction points listed.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color:
                        isDark ? const Color(0xFF94A3B8) : AppColors.inkQuiet,
                  ),
                ),
              )
            else
              ...whyPointsReduced.asMap().entries.map((entry) {
                final int idx = entry.key + 1;
                final String text = entry.value.toString();
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF334155)
                              : AppColors.canvasGradientTop,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          idx.toString(),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : AppColors.inkMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          text,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? const Color(0xFFE2E8F0)
                                : AppColors.inkDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }

  // ── 2. ROOMS SUBTAB (1:1 with Stitch Prototype) ───────────────────────────
  Widget _buildRoomsView(List rooms, bool isTamil, {bool isDark = false}) {
    final int correctCount =
        rooms.where((r) => r is Map && r['isCorrect'] == true).length;

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isTamil ? 'அறைகள் ஆய்வு' : 'Room audit',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : AppColors.inkPrimary,
                ),
              ),
              Text(
                isTamil
                    ? '$correctCount / ${rooms.length} சரியானது'
                    : '$correctCount of ${rooms.length} correct',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color:
                      isDark ? const Color(0xFF94A3B8) : AppColors.inkReading,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              physics: const BouncingScrollPhysics(),
              itemCount: rooms.length,
              separatorBuilder: (_, __) => Divider(
                  height: 1,
                  color: isDark
                      ? const Color(0xFF1E293B)
                      : const Color(0xFFE2E8F0)),
              itemBuilder: (context, i) {
                final r = rooms[i] as Map;
                final String rawTitle = r['title']?.toString() ?? 'Room';
                final String rawSubtitle = r['subtitle']?.toString() ?? '';
                final String title =
                    isTamil ? _getDynamicTamilRoomTitle(rawTitle) : rawTitle;
                final String subtitle =
                    isTamil ? _getDynamicTamilZone(rawSubtitle) : rawSubtitle;
                final bool isCorrect = r['isCorrect'] == true;
                final IconData icon = (r['icon'] is IconData)
                    ? r['icon'] as IconData
                    : _getDynamicRoomIcon(rawTitle);
                final List analysis =
                    (r['analysis'] is List) ? (r['analysis'] as List) : [];

                return InkWell(
                  onTap: () {
                    _showRoomDetailBottomSheet(
                      context: context,
                      title: title,
                      subtitle: subtitle,
                      isCorrect: isCorrect,
                      analysisList: analysis,
                      isTamil: isTamil,
                      isDark: isDark,
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12.0),
                    child: Row(
                      children: [
                        // Icon circle
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1E293B)
                                : AppColors.canvasGradientTop,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon,
                              size: 22,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : AppColors.inkMuted),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? Colors.white
                                      : AppColors.inkPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : AppColors.inkQuiet,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Status Chip
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isCorrect
                                ? (isDark
                                    ? const Color(0xFF064E3B)
                                        .withValues(alpha: 0.5)
                                    : AppColors.canvasGradientTop)
                                : (isDark
                                    ? const Color(0xFF451A03)
                                        .withValues(alpha: 0.5)
                                    : AppColors.amberTint),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isCorrect
                                    ? Icons.check_rounded
                                    : Icons.warning_amber_rounded,
                                size: 13,
                                color: isCorrect
                                    ? (isDark
                                        ? const Color(0xFF4ADE80)
                                        : AppColors.inkMuted)
                                    : (isDark
                                        ? const Color(0xFFFBBF24)
                                        : AppColors.amberDark),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isCorrect
                                    ? (isTamil ? 'சரியானது' : 'Correct')
                                    : (isTamil ? 'தவறானது' : 'Wrong'),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: isCorrect
                                      ? (isDark
                                          ? const Color(0xFF4ADE80)
                                          : AppColors.inkMuted)
                                      : (isDark
                                          ? const Color(0xFFFBBF24)
                                          : AppColors.amberDark),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: isDark
                              ? const Color(0xFF64748B)
                              : AppColors.inkQuiet,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── 3. FIXES & ANALYSIS SUBTAB (1:1 with Stitch Prototype) ─────────────────
  Widget _buildFixesView({
    required List strengths,
    required List violations,
    required List fixes,
    required int score,
    required bool isTamil,
    bool isDark = false,
  }) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildAnalysisFilterChip(
                  label: isTamil ? 'அனைத்தும்' : 'All',
                  isSelected: _analysisFilter == 0,
                  isDark: isDark,
                  onTap: () => setState(() => _analysisFilter = 0),
                ),
                const SizedBox(width: 6),
                _buildAnalysisFilterChip(
                  label: isTamil
                      ? 'பலங்கள் (${strengths.length})'
                      : 'Strengths (${strengths.length})',
                  isSelected: _analysisFilter == 1,
                  isDark: isDark,
                  onTap: () => setState(() => _analysisFilter = 1),
                ),
                const SizedBox(width: 6),
                _buildAnalysisFilterChip(
                  label: isTamil
                      ? 'குறைபாடுகள் (${violations.length})'
                      : 'Violations (${violations.length})',
                  isSelected: _analysisFilter == 2,
                  isDark: isDark,
                  onTap: () => setState(() => _analysisFilter = 2),
                ),
                const SizedBox(width: 6),
                _buildAnalysisFilterChip(
                  label: isTamil
                      ? 'பரிகாரங்கள் (${fixes.length})'
                      : 'Fixes (${fixes.length})',
                  isSelected: _analysisFilter == 3,
                  isDark: isDark,
                  onTap: () => setState(() => _analysisFilter = 3),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              children: [
                // 1. KEY STRENGTHS
                if (_analysisFilter == 0 || _analysisFilter == 1) ...[
                  Text(
                    isTamil ? 'முக்கிய பலங்கள்' : 'KEY STRENGTHS',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : AppColors.inkReading,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (strengths.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Text(
                        isTamil
                            ? 'குறிப்பிடத்தக்க பலங்கள் எதுவும் பதிவு செய்யப்படவில்லை.'
                            : 'No specific strengths recorded for this layout.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : AppColors.inkQuiet,
                        ),
                      ),
                    )
                  else
                    ...strengths.map((s) => Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF064E3B)
                                          .withValues(alpha: 0.5)
                                      : AppColors.canvasGradientTop,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: isDark
                                      ? const Color(0xFF4ADE80)
                                      : AppColors.inkMuted,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  s.toString(),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? const Color(0xFFE2E8F0)
                                        : AppColors.inkPrimary,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )),
                  const SizedBox(height: 12),
                  Divider(
                      height: 1,
                      color: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFE2E8F0)),
                  const SizedBox(height: 16),
                ],

                // 2. VIOLATIONS
                if (_analysisFilter == 0 || _analysisFilter == 2) ...[
                  Text(
                    isTamil ? 'வாஸ்து குறைபாடுகள்' : 'VIOLATIONS',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : AppColors.inkReading,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (violations.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Text(
                        isTamil
                            ? 'வாஸ்து குறைபாடுகள் எதுவும் கண்டறியப்படவில்லை! உங்கள் வரைபடம் சிறப்பான வாஸ்து அமைப்பைக் கொண்டுள்ளது.'
                            : 'No Vastu violations found! Your floor plan aligns excellently with Vastu principles.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFF10B981)
                              : const Color(0xFF16A34A),
                        ),
                      ),
                    )
                  else
                    ...violations.map((v) => Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF451A03)
                                          .withValues(alpha: 0.5)
                                      : AppColors.amberTint,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.warning_amber_rounded,
                                  size: 16,
                                  color: isDark
                                      ? const Color(0xFFFBBF24)
                                      : AppColors.amberDark,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  v.toString(),
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: isDark
                                        ? const Color(0xFFE2E8F0)
                                        : AppColors.inkPrimary,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )),
                  const SizedBox(height: 12),
                  Divider(
                      height: 1,
                      color: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFE2E8F0)),
                  const SizedBox(height: 16),
                ],

                // 3. FIXES / REMEDIES
                if (_analysisFilter == 0 || _analysisFilter == 3) ...[
                  Text(
                    isTamil ? 'பரிகாரங்கள் & தீர்வுகள்' : 'REMEDIES & FIXES',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : AppColors.inkReading,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (fixes.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Text(
                        isTamil
                            ? 'எந்தப் பரிகாரமும் தேவையில்லை. உங்கள் வரைபடம் முழுமையாக வாஸ்து விதிகளுக்கு இணங்குகிறது.'
                            : 'No remedies required. Your layout is fully compliant with Vastu guidelines.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFF10B981)
                              : const Color(0xFF16A34A),
                        ),
                      ),
                    )
                  else
                    ...fixes.asMap().entries.map((entry) {
                      final int idx = entry.key + 1;
                      final Map f = entry.value as Map;
                      final String issue = (f['issue']?.toString() ?? '')
                          .replaceFirst(RegExp(r'^\d+\.\s*'), '')
                          .trim();
                      final String fix = (f['fix']?.toString() ?? '')
                          .replaceFirst(RegExp(r'^\d+\.\s*'), '')
                          .trim();
                      final String points = f['points']?.toString() ?? '';

                      return Column(
                        children: [
                          if (idx > 1)
                            Divider(
                              height: 1,
                              color: isDark
                                  ? const Color(0xFF1E293B)
                                  : AppColors.borderLight,
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFFE58A18)
                                        : AppColors.inkDark,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    idx.toString(),
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              issue,
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                color: isDark
                                                    ? Colors.white
                                                    : AppColors.inkPrimary,
                                              ),
                                            ),
                                          ),
                                          if (points.isNotEmpty)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: isDark
                                                    ? const Color(0xFF451A03)
                                                    : AppColors.amberTint,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                points,
                                                style:
                                                    GoogleFonts.plusJakartaSans(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: isDark
                                                      ? const Color(0xFFFBBF24)
                                                      : AppColors.amberDark,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        fix,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 12.5,
                                          color: isDark
                                              ? const Color(0xFF94A3B8)
                                              : AppColors.inkReading,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    }),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    bool isDark = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? Colors.white : AppColors.inkDark)
              : (isDark ? const Color(0xFF1E293B) : AppColors.card),
          borderRadius: BorderRadius.circular(100),
          border: isSelected
              ? null
              : Border.all(
                  color:
                      isDark ? const Color(0xFF334155) : AppColors.borderLight),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected
                ? (isDark ? Colors.black : Colors.white)
                : (isDark ? const Color(0xFF94A3B8) : AppColors.inkMuted),
          ),
        ),
      ),
    );
  }

  // ── ROOM DETAILS BOTTOM SHEET ──────────────────────────────────────────────
  void _showRoomDetailBottomSheet({
    required BuildContext context,
    required String title,
    required String subtitle,
    required bool isCorrect,
    required List analysisList,
    required bool isTamil,
    bool isDark = false,
  }) {
    final List defaultAnalysis = isCorrect
        ? (isTamil
            ? [
                'சரியான வாஸ்து அமைவிடம்',
                'நேர்மறை ஆற்றலை ஈர்க்கிறது',
                'நல்வாழ்விற்கு உகந்தது'
              ]
            : [
                'Perfect Vastu placement',
                'Enhances positive energy',
                'Optimal for well-being'
              ])
        : (isTamil
            ? [
                'கடுமையான வாஸ்து குறைபாடு',
                'ஆற்றல் தடையை ஏற்படுத்துகிறது',
                'பரிகாரங்கள் தேவை'
              ]
            : [
                'Severe Vastu violation',
                'Causes restlessness',
                'Weakens decisions & finances'
              ]);

    final items = analysisList.isNotEmpty ? analysisList : defaultAnalysis;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF131B2E) : Colors.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(32),
              topRight: Radius.circular(32),
            ),
          ),
          padding:
              const EdgeInsets.only(top: 20, left: 24, right: 24, bottom: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Drag Handle
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color:
                      isDark ? const Color(0xFF334155) : AppColors.borderLight,
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
              const SizedBox(height: 20),

              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color:
                                  isDark ? Colors.white : AppColors.inkPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isCorrect
                                  ? (isDark
                                      ? const Color(0xFF064E3B)
                                          .withValues(alpha: 0.5)
                                      : AppColors.canvasGradientTop)
                                  : (isDark
                                      ? const Color(0xFF451A03)
                                          .withValues(alpha: 0.5)
                                      : AppColors.amberTint),
                              borderRadius: BorderRadius.circular(100),
                            ),
                            child: Text(
                              isCorrect
                                  ? (isTamil ? 'சரியானது' : 'Correct')
                                  : (isTamil ? 'தவறானது' : 'Wrong'),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isCorrect
                                    ? (isDark
                                        ? const Color(0xFF4ADE80)
                                        : AppColors.inkMuted)
                                    : (isDark
                                        ? const Color(0xFFFBBF24)
                                        : AppColors.amberDark),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          color: isDark
                              ? const Color(0xFF94A3B8)
                              : AppColors.inkQuiet,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Analysis List
              Column(
                children: items.map<Widget>((item) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: AppColors.amberDefault,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            item.toString(),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              color: isDark
                                  ? const Color(0xFFE2E8F0)
                                  : AppColors.inkPrimary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Action Button
              AppDecor.primaryPillButton(
                text: isTamil ? 'புரிந்தது' : 'Got it',
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _getDynamicRoomIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('kitchen')) return Icons.local_fire_department_outlined;
    if (lower.contains('bed')) return Icons.bed_outlined;
    if (lower.contains('bath') ||
        lower.contains('toilet') ||
        lower.contains('wc')) {
      return Icons.bathtub_outlined;
    }
    if (lower.contains('living') ||
        lower.contains('drawing') ||
        lower.contains('guest') ||
        lower.contains('hall')) {
      return Icons.chair_outlined;
    }
    if (lower.contains('stair') || lower.contains('step')) {
      return Icons.stairs_outlined;
    }
    if (lower.contains('pooja') ||
        lower.contains('puja') ||
        lower.contains('prayer')) {
      return Icons.wb_sunny_outlined;
    }
    if (lower.contains('utility') ||
        lower.contains('wash') ||
        lower.contains('store')) {
      return Icons.local_laundry_service_outlined;
    }
    if (lower.contains('dining')) return Icons.restaurant_outlined;
    return Icons.meeting_room_outlined;
  }

  String _getDynamicTamilRoomTitle(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('kitchen')) return 'சமையலறை (Kitchen)';
    if (lower.contains('drawing') && lower.contains('dining')) {
      return 'வரவேற்பறை / உணவருந்தும் அறை';
    }
    if (lower.contains('drawing')) return 'வரவேற்பறை (Drawing Room)';
    if (lower.contains('living') || lower.contains('hall')) return 'வரவேற்பறை';
    if (lower.contains('guest')) return 'விருந்தினர் அறை (Guest Room)';
    if (lower.contains('common') &&
        (lower.contains('bath') || lower.contains('toilet'))) {
      return 'பொது குளியலறை';
    }
    if (lower.contains('attached') &&
        (lower.contains('bath') || lower.contains('toilet'))) {
      return 'இணைக்கப்பட்ட குளியலறை';
    }
    if (lower.contains('wc')) return 'கழிவறை (WC)';
    if (lower.contains('bath') || lower.contains('toilet')) {
      final numMatch = RegExp(r'\d+').firstMatch(title);
      return numMatch != null ? 'குளியலறை ${numMatch.group(0)}' : 'குளியலறை';
    }
    if (lower.contains('master') && lower.contains('bed')) {
      return 'முதன்மை படுக்கையறை';
    }
    if (lower.contains('bed')) {
      final numMatch = RegExp(r'\d+').firstMatch(title);
      return numMatch != null
          ? 'படுக்கையறை ${numMatch.group(0)}'
          : 'படுக்கையறை';
    }
    if (lower.contains('pooja') || lower.contains('puja')) return 'பூஜை அறை';
    if (lower.contains('veranda') || lower.contains('porch')) {
      return 'முகப்பு / வராண்டா';
    }
    if (lower.contains('stair')) return 'மாடிப்படி (Staircase)';
    if (lower.contains('utility')) return 'பயன்பாட்டு அறை (Utility)';
    if (lower.contains('passage')) return 'நடைபாதை (Passage)';
    if (lower.contains('dining')) return 'உணவருந்தும் அறை';
    if (lower.contains('balcony')) return 'பால்கனி (Balcony)';
    return title;
  }

  String _getDynamicTamilZone(String zone) {
    switch (zone) {
      case 'North-East':
        return 'வடகிழக்கு (ஈசான்யம்)';
      case 'South-East':
        return 'தென்கிழக்கு (அக்னி)';
      case 'South-West':
        return 'தென்மேற்கு (நிருதி)';
      case 'North-West':
        return 'வடமேற்கு (வாயு)';
      case 'North':
        return 'வடக்கு';
      case 'South':
        return 'தெற்கு';
      case 'East':
        return 'கிழக்கு';
      case 'West':
        return 'மேற்கு';
      case 'Center-Center':
        return 'மையப்பகுதி (பிரம்மஸ்தானம்)';
      default:
        return zone;
    }
  }

  // ── 4. DATES SUBTAB (Dynamic Tamil Panchangam & Vastu Engine) ─────────────
  // ZERO VERTICAL SCROLL · 100% VIEWPORT-FITTED
  VastuDay? _getVastuDayForDate(DateTime date) {
    for (final v in kVastuDays2026) {
      if (v.monthIndex == date.month && v.dayNumber == date.day) {
        return v;
      }
    }
    return null;
  }

  VastuDay? _getVastuDayForMonth(int month) {
    for (final v in kVastuDays2026) {
      if (v.monthIndex == month) {
        return v;
      }
    }
    return null;
  }

  VastuDay _getNextVastuDay(DateTime fromDate) {
    for (final v in kVastuDays2026) {
      final vDate = DateTime(2026, v.monthIndex, v.dayNumber);
      if (!vDate
          .isBefore(DateTime(fromDate.year, fromDate.month, fromDate.day))) {
        return v;
      }
    }
    return kVastuDays2026.first;
  }

  String _getSuitableFor(VastuDay v, bool isTamil) {
    if (!isTamil) return v.suitableFor;
    switch (v.monthIndex) {
      case 1:
        return 'வடக்கு மற்றும் கிழக்கு பார்த்த மனைகளுக்கு அஸ்திவாரம் இடவும், மனை பூஜை செய்யவும் உகந்தது.';
      case 3:
        return 'வாசல்படி நிலை நிறுத்துதல் மற்றும் பூமி உடைத்து அஸ்திவாரம் தொடங்குவதற்கு ஏற்றது.';
      case 4:
        return 'வடகிழக்கு (ஈசான்ய) மூலையில் பூமி பூஜை செய்து அஸ்திவார குழி தோண்ட சிறந்த நாள்.';
      case 6:
        return 'தலைவாசல் நிலை நிறுத்துதல் மற்றும் வாசக்கால் முகூர்த்தப் பணிகளுக்கு மிகவும் உகந்தது.';
      case 7:
        return 'தள கான்கிரீட் கூரை அமைத்தல் மற்றும் கட்டடக் கட்டமைப்பைத் தொடங்க ஏற்ற நாள்.';
      case 8:
        return 'கிழக்கு பார்த்த மனைக்கு பூமி பூஜை செய்தல் மற்றும் அஸ்திவாரக் கல் நடுவதற்கு உகந்தது.';
      case 10:
        return 'முக்கிய நிலை நிறுத்துதல் மற்றும் சுற்றுச்சுவர் பணிகளைத் தொடங்க மங்களகரமான நாள்.';
      case 11:
      default:
        return 'அஸ்திவாரம் இடுதல், வாசக்கால் அமைத்தல் மற்றும் புதுமனை புகுவிழா செய்ய மிகச் சிறந்த நாள்.';
    }
  }

  Map<String, String> _getTimingsForWeekday(int weekday, bool isTamil) {
    switch (weekday) {
      case DateTime.monday:
        return {
          'rahu': isTamil
              ? 'இராகு காலம்: 7:30 – 9:00 AM'
              : 'Rahu Kalam: 7:30 – 9:00 AM',
          'yama': isTamil
              ? 'எமகண்டம்: 10:30 AM – 12:00 PM'
              : 'Yamagandam: 10:30 AM – 12:00 PM',
          'nalla': isTamil
              ? 'சுப முகூர்த்தம்: 6:00 – 7:30 AM'
              : 'Auspicious: 6:00 – 7:30 AM',
        };
      case DateTime.tuesday:
        return {
          'rahu': isTamil
              ? 'இராகு காலம்: 3:00 – 4:30 PM'
              : 'Rahu Kalam: 3:00 – 4:30 PM',
          'yama': isTamil
              ? 'எமகண்டம்: 9:00 – 10:30 AM'
              : 'Yamagandam: 9:00 – 10:30 AM',
          'nalla': isTamil
              ? 'சுப முகூர்த்தம்: 10:30 – 11:30 AM'
              : 'Auspicious: 10:30 – 11:30 AM',
        };
      case DateTime.wednesday:
        return {
          'rahu': isTamil
              ? 'இராகு காலம்: 12:00 – 1:30 PM'
              : 'Rahu Kalam: 12:00 – 1:30 PM',
          'yama': isTamil
              ? 'எமகண்டம்: 7:30 – 9:00 AM'
              : 'Yamagandam: 7:30 – 9:00 AM',
          'nalla': isTamil
              ? 'சுப முகூர்த்தம்: 9:00 – 10:00 AM'
              : 'Auspicious: 9:00 – 10:00 AM',
        };
      case DateTime.thursday:
        return {
          'rahu': isTamil
              ? 'இராகு காலம்: 1:30 – 3:00 PM'
              : 'Rahu Kalam: 1:30 – 3:00 PM',
          'yama': isTamil
              ? 'எமகண்டம்: 6:00 – 7:30 AM'
              : 'Yamagandam: 6:00 – 7:30 AM',
          'nalla': isTamil
              ? 'சுப முகூர்த்தம்: 9:00 – 10:30 AM'
              : 'Auspicious: 9:00 – 10:30 AM',
        };
      case DateTime.friday:
        return {
          'rahu': isTamil
              ? 'இராகு காலம்: 10:30 AM – 12:00 PM'
              : 'Rahu Kalam: 10:30 AM – 12:00 PM',
          'yama': isTamil
              ? 'எமகண்டம்: 3:00 – 4:30 PM'
              : 'Yamagandam: 3:00 – 4:30 PM',
          'nalla': isTamil
              ? 'சுப முகூர்த்தம்: 9:00 – 10:30 AM'
              : 'Auspicious: 9:00 – 10:30 AM',
        };
      case DateTime.saturday:
        return {
          'rahu': isTamil
              ? 'இராகு காலம்: 9:00 – 10:30 AM'
              : 'Rahu Kalam: 9:00 – 10:30 AM',
          'yama': isTamil
              ? 'எமகண்டம்: 1:30 – 3:00 PM'
              : 'Yamagandam: 1:30 – 3:00 PM',
          'nalla': isTamil
              ? 'சுப முகூர்த்தம்: 7:30 – 9:00 AM'
              : 'Auspicious: 7:30 – 9:00 AM',
        };
      case DateTime.sunday:
      default:
        return {
          'rahu': isTamil
              ? 'இராகு காலம்: 4:30 – 6:00 PM'
              : 'Rahu Kalam: 4:30 – 6:00 PM',
          'yama': isTamil
              ? 'எமகண்டம்: 12:00 – 1:30 PM'
              : 'Yamagandam: 12:00 – 1:30 PM',
          'nalla': isTamil
              ? 'சுப முகூர்த்தம்: 7:30 – 8:30 AM'
              : 'Auspicious: 7:30 – 8:30 AM',
        };
    }
  }

  String _getWeekdayName(int weekday, bool isTamil) {
    switch (weekday) {
      case DateTime.monday:
        return isTamil ? 'திங்கள்' : 'Monday';
      case DateTime.tuesday:
        return isTamil ? 'செவ்வாய்' : 'Tuesday';
      case DateTime.wednesday:
        return isTamil ? 'புதன்' : 'Wednesday';
      case DateTime.thursday:
        return isTamil ? 'வியாழன்' : 'Thursday';
      case DateTime.friday:
        return isTamil ? 'வெள்ளி' : 'Friday';
      case DateTime.saturday:
        return isTamil ? 'சனி' : 'Saturday';
      case DateTime.sunday:
      default:
        return isTamil ? 'ஞாயிறு' : 'Sunday';
    }
  }

  String _getMonthTitle(DateTime dt, bool isTamil) {
    const enMonths = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    const taMonths = [
      'ஜனவரி',
      'பிப்ரவரி',
      'மார்ச்',
      'ஏப்ரல்',
      'மே',
      'ஜூன்',
      'ஜூலை',
      'ஆகஸ்ட்',
      'செப்டம்பர்',
      'அக்டோபர்',
      'நவம்பர்',
      'டிசம்பர்'
    ];
    final mName = isTamil ? taMonths[dt.month - 1] : enMonths[dt.month - 1];
    return '$mName ${dt.year}';
  }

  String _getTamilMonthSubTitle(DateTime dt, bool isTamil) {
    const enTamilSolar = [
      'Thai Month (Solar Jan)',
      'Thai – Masi Month (Solar Feb)',
      'Masi – Panguni Month (Solar Mar)',
      'Chithirai Month (Solar Apr)',
      'Chithirai – Vaikasi Month (Solar May)',
      'Vaikasi – Aani Month (Solar Jun)',
      'Aadi Month (Solar Jul)',
      'Avani Month (Solar Aug)',
      'Purattasi Month (Solar Sep)',
      'Aippasi Month (Solar Oct)',
      'Karthigai Month (Solar Nov)',
      'Margazhi Month (Solar Dec)',
    ];
    const taTamilSolar = [
      'தை மாதம் (சூரிய தை)',
      'தை – மாசி மாதம்',
      'மாசி – பங்குனி மாதம்',
      'சித்திரை மாதம்',
      'சித்திரை – வைகாசி மாதம்',
      'வைகாசி – ஆனி மாதம்',
      'ஆடி மாதம்',
      'ஆவணி மாதம்',
      'புரட்டாசி மாதம்',
      'ஐப்பசி மாதம்',
      'கார்த்திகை மாதம்',
      'மார்கழி மாதம்',
    ];
    return isTamil ? taTamilSolar[dt.month - 1] : enTamilSolar[dt.month - 1];
  }

  Widget _buildDatesSubTab(bool isTamil, String orientation,
      {bool isDark = false}) {
    final daysInMonth =
        DateTime(_displayedMonth.year, _displayedMonth.month + 1, 0).day;
    if (_selectedCalendarDay > daysInMonth) {
      _selectedCalendarDay = daysInMonth;
    }
    final selectedDate = DateTime(
        _displayedMonth.year, _displayedMonth.month, _selectedCalendarDay);
    final vastuDay = _getVastuDayForDate(selectedDate);
    final isVastu = (vastuDay != null);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Calendar Card
          _buildCompactCalendarCard(isTamil, isDark: isDark),
          const SizedBox(height: 12),

          // 2. Compact Day Inspector Card
          _buildDayInspectorCard(isVastu, isTamil, orientation,
              selectedDate: selectedDate, vastuDay: vastuDay, isDark: isDark),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildCompactCalendarCard(bool isTamil, {bool isDark = false}) {
    final cardBg = isDark ? const Color(0xFF1B212F) : Colors.white;
    final slateBorder =
        isDark ? const Color(0xFF2E384D) : const Color(0xFFB8C2D1);
    final textPrimary =
        isDark ? const Color(0xFFF1F5F9) : const Color(0xFF18191D);
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
    const amberPrimary = Color(0xFFF59E0B);
    const amberText = Color(0xFFB46205);
    final amberBgTint =
        isDark ? const Color(0xFF33230A) : const Color(0xFFFFF1D6);

    final vastuInMonth = _getVastuDayForMonth(_displayedMonth.month);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: slateBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F1B212F),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Month Header & Navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  InkWell(
                    onTap: () {
                      setState(() {
                        final prev = DateTime(
                            _displayedMonth.year, _displayedMonth.month - 1, 1);
                        _displayedMonth = prev;
                        final v = _getVastuDayForMonth(prev.month);
                        _selectedCalendarDay = v != null ? v.dayNumber : 1;
                      });
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF2E384D)
                            : const Color(0xFFE9EEF4),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.chevron_left,
                          size: 14, color: textPrimary),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getMonthTitle(_displayedMonth, isTamil),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                      ),
                      Text(
                        _getTamilMonthSubTitle(_displayedMonth, isTamil),
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          color: amberText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () {
                      setState(() {
                        final next = DateTime(
                            _displayedMonth.year, _displayedMonth.month + 1, 1);
                        _displayedMonth = next;
                        final v = _getVastuDayForMonth(next.month);
                        _selectedCalendarDay = v != null ? v.dayNumber : 1;
                      });
                    },
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF2E384D)
                            : const Color(0xFFE9EEF4),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.chevron_right,
                          size: 14, color: textPrimary),
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: amberBgTint,
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: amberPrimary.withValues(alpha: 0.5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (vastuInMonth != null) ...[
                      Icon(Icons.star_rounded, size: 11, color: amberText),
                      const SizedBox(width: 3),
                    ],
                    Text(
                      vastuInMonth != null
                          ? (isTamil
                              ? '1 வாஸ்து நாள் (${vastuInMonth.tamilMonth} ${vastuInMonth.tamilDateNumber})'
                              : '1 Vastu Day (${vastuInMonth.monthName} ${vastuInMonth.dayNumber})')
                          : (isTamil ? 'வழக்கமான மாதம்' : 'Regular Month'),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: amberText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),

          // Weekday header (Exact 7-column alignment with calendar cells)
          Row(
            children: (isTamil
                    ? ['ஞா', 'தி', 'செ', 'பு', 'வி', 'வெ', 'ச']
                    : ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                .map((d) => Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: (d == 'S' || d == 'ஞா')
                                ? Colors.redAccent
                                : textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 3),
          Divider(height: 1, color: slateBorder.withValues(alpha: 0.3)),
          const SizedBox(height: 4),

          // Calendar Days Grid
          _buildCompactMonthDaysGrid(isDark: isDark),
        ],
      ),
    );
  }

  Widget _buildCompactMonthDaysGrid({bool isDark = false}) {
    final textPrimary =
        isDark ? const Color(0xFFF1F5F9) : const Color(0xFF18191D);
    const amberPrimary = Color(0xFFF59E0B);
    const slateDark = Color(0xFF1B212F);

    final daysInMonth =
        DateTime(_displayedMonth.year, _displayedMonth.month + 1, 0).day;
    final firstWeekday =
        DateTime(_displayedMonth.year, _displayedMonth.month, 1).weekday;
    final offset = firstWeekday % 7; // Sunday column is 0
    final vastuInMonth = _getVastuDayForMonth(_displayedMonth.month);

    List<Widget> allCells = [];
    // Blank cells for offset
    for (int i = 0; i < offset; i++) {
      allCells.add(SizedBox(
        height: 31,
        child: Center(
          child: Text(
            '·',
            style: TextStyle(color: isDark ? Colors.white24 : Colors.black26),
          ),
        ),
      ));
    }

    // Days 1..daysInMonth
    for (int d = 1; d <= daysInMonth; d++) {
      final isVastu = (vastuInMonth != null && d == vastuInMonth.dayNumber);
      final isSelected = (d == _selectedCalendarDay);
      final isSunday = ((offset + d - 1) % 7 == 0);

      allCells.add(
        InkWell(
          onTap: () => setState(() => _selectedCalendarDay = d),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 31,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isVastu
                  ? amberPrimary
                  : (isSelected ? slateDark : Colors.transparent),
              borderRadius: BorderRadius.circular(8),
              boxShadow: isVastu
                  ? [
                      BoxShadow(
                        color: amberPrimary.withValues(alpha: 0.4),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      )
                    ]
                  : null,
            ),
            child: Text(
              '$d',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight:
                    (isVastu || isSelected) ? FontWeight.w900 : FontWeight.w600,
                color: isVastu
                    ? const Color(0xFF1B212F)
                    : (isSelected
                        ? Colors.white
                        : (isSunday ? Colors.redAccent : textPrimary)),
              ),
            ),
          ),
        ),
      );
    }

    // Pad trailing cells so total is a multiple of 7
    while (allCells.length % 7 != 0) {
      allCells.add(const SizedBox(height: 31));
    }

    // Group into 7-column rows
    List<Widget> rows = [];
    for (int i = 0; i < allCells.length; i += 7) {
      final weekCells = allCells.sublist(i, i + 7);
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2.5),
          child: Row(
            children: weekCells.map((cell) => Expanded(child: cell)).toList(),
          ),
        ),
      );
    }

    return Column(
      children: rows,
    );
  }

  Widget _buildDayInspectorCard(
    bool isVastu,
    bool isTamil,
    String orientation, {
    required DateTime selectedDate,
    VastuDay? vastuDay,
    bool isDark = false,
  }) {
    const amberPrimary = Color(0xFFF59E0B);
    final cardBg = isDark ? const Color(0xFF1B212F) : Colors.white;
    final cardBorder =
        isDark ? const Color(0xFF2E384D) : const Color(0xFFB8C2D1);
    final dividerColor =
        isDark ? const Color(0xFF2E384D) : const Color(0xFFE2E8F0);
    final primaryText = isDark ? Colors.white : const Color(0xFF0F172A);
    final secondaryText =
        isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final mutedText = isDark ? Colors.white70 : const Color(0xFF64748B);
    final timingText = isDark ? Colors.orangeAccent : const Color(0xFFB45309);
    final adviceText =
        isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E);
    final ritualText =
        isDark ? const Color(0xFF86EFAC) : const Color(0xFF047857);
    final workAccent = isDark ? amberPrimary : const Color(0xFFD97706);

    final orientationText =
        orientation.trim().isNotEmpty ? orientation : 'East';
    final plotAdvice = isTamil
        ? '$orientationText பார்த்த மனை: வடகிழக்கு ஈசான்ய பகுதியில் அஸ்திவாரம் தொடங்கவும்.'
        : '$orientationText-facing plot: Begin foundation pit in the North-East corner.';

    final weekdayName = _getWeekdayName(selectedDate.weekday, isTamil);
    final timings = _getTimingsForWeekday(selectedDate.weekday, isTamil);
    const enMonthShort = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    const taMonthShort = [
      'ஜனவரி',
      'பிப்ரவரி',
      'மார்ச்',
      'ஏப்ரல்',
      'மே',
      'ஜூன்',
      'ஜூலை',
      'ஆகஸ்ட்',
      'செப்டம்பர்',
      'அக்டோபர்',
      'நவம்பர்',
      'டிசம்பர்'
    ];
    final dateDisplay = isTamil
        ? '${taMonthShort[selectedDate.month - 1]} ${selectedDate.day}, ${selectedDate.year}'
        : '${enMonthShort[selectedDate.month - 1]} ${selectedDate.day}, ${selectedDate.year}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cardBorder),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x33000000) : const Color(0x141B212F),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: isVastu
                      ? amberPrimary
                      : (isDark
                          ? const Color(0xFF364050)
                          : const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isVastu) ...[
                      const Icon(
                        Icons.star_rounded,
                        size: 11,
                        color: Color(0xFF1B212F),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      isVastu
                          ? (isTamil
                              ? 'வாஸ்து நாள் · ${vastuDay?.tamilMonth ?? ''} ${vastuDay?.tamilDateNumber ?? ''}'
                              : 'VASTU DAY · ${(vastuDay?.tamilMonth ?? '').toUpperCase()} ${vastuDay?.tamilDateNumber ?? ''}')
                          : (isTamil ? 'வழக்கமான நாள்' : 'REGULAR DAY'),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        color: isVastu
                            ? const Color(0xFF1B212F)
                            : (isDark
                                ? Colors.white70
                                : const Color(0xFF475569)),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                weekdayName,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10.5,
                  color: mutedText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            dateDisplay,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: primaryText,
            ),
          ),
          if (isVastu && vastuDay != null) ...[
            const SizedBox(height: 2),
            Text(
              isTamil ? vastuDay.description : vastuDay.description,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10.5,
                color: secondaryText,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: dividerColor),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.alarm_on_rounded, color: workAccent, size: 19),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isTamil ? 'வாஸ்து நேரம்:' : 'Auspicious Window:',
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 10.5, color: mutedText),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isTamil
                            ? '${vastuDay.muhurthamWindow} (36 நிமிடங்கள்)'
                            : '${vastuDay.muhurthamWindow} (36 mins)',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: primaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  timings['rahu'] ?? '',
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: timingText),
                ),
                Text(
                  timings['yama'] ?? '',
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: timingText),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1.5),
                  child: Icon(
                    Icons.explore_outlined,
                    size: 15,
                    color: adviceText,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    plotAdvice,
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: adviceText),
                    maxLines: 3,
                    softWrap: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: dividerColor),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.foundation_rounded, color: workAccent, size: 16),
                const SizedBox(width: 6),
                Text(
                  isTamil ? 'உகந்த நற்பணிகள்:' : 'Recommended Works:',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: workAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              _getSuitableFor(vastuDay, isTamil),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: primaryText,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.auto_awesome_rounded, color: ritualText, size: 15),
                const SizedBox(width: 6),
                Text(
                  isTamil ? 'பூஜை வழிமுறை:' : 'Ritual Guidance:',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ritualText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              isTamil
                  ? '36 நிமிட முகூர்த்த நேரத்தில் ஈசான்ய (வடகிழக்கு) மூலையில் நவமணிகள், நாணயங்கள் சமர்ப்பித்து முதல் குழியைத் தோண்டவும்.'
                  : 'Begin digging the first foundation pit at the North-East corner with copper coins and Navaratnas during the 36-minute window.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5,
                color: secondaryText,
                height: 1.4,
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              isTamil
                  ? 'வழக்கமான வேலை நாள் (கட்டுமானப் பணிகள் தொடரலாம்).'
                  : 'Standard working day (General construction work permitted).',
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5, color: mutedText, height: 1.35),
            ),
            const SizedBox(height: 10),
            Divider(height: 1, color: dividerColor),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  timings['rahu'] ?? '',
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: timingText),
                ),
                Text(
                  timings['yama'] ?? '',
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: timingText),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              timings['nalla'] ?? '',
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 11, fontWeight: FontWeight.w600, color: ritualText),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1.5),
                  child: Icon(
                    Icons.explore_outlined,
                    size: 15,
                    color: adviceText,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    plotAdvice,
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: adviceText),
                    maxLines: 3,
                    softWrap: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Builder(builder: (ctx) {
              final nextV = _getNextVastuDay(selectedDate);
              return SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: amberPrimary,
                    foregroundColor: const Color(0xFF1B212F),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                  ),
                  onPressed: () {
                    setState(() {
                      _displayedMonth = DateTime(2026, nextV.monthIndex, 1);
                      _selectedCalendarDay = nextV.dayNumber;
                    });
                  },
                  child: Text(
                    isTamil
                        ? 'அடுத்த வாஸ்து நாள் (${nextV.tamilMonth} ${nextV.tamilDateNumber}) ➔'
                        : 'Jump to Next Vastu Day (${nextV.monthName} ${nextV.dayNumber}) ➔',
                    style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.bold, fontSize: 10.5),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

// ==========================================
// VASTU DATES DATA MODELS & CONSTANTS
// ==========================================

class VastuDay {
  final int monthIndex;
  final String monthName;
  final String tamilMonth;
  final int dayNumber;
  final String weekday;
  final int tamilDateNumber;
  final String muhurthamWindow;
  final bool isPast;
  final bool isNext;
  final String description;
  final String suitableFor;

  const VastuDay({
    required this.monthIndex,
    required this.monthName,
    required this.tamilMonth,
    required this.dayNumber,
    required this.weekday,
    required this.tamilDateNumber,
    required this.muhurthamWindow,
    required this.isPast,
    this.isNext = false,
    required this.description,
    required this.suitableFor,
  });
}

// 8 Traditional Tamil Vastu Days in a Year (Authentic Tamil Panchangam 2026)
const List<VastuDay> kVastuDays2026 = [
  VastuDay(
    monthIndex: 1,
    monthName: 'Jan',
    tamilMonth: 'தை',
    dayNumber: 26,
    weekday: 'Monday',
    tamilDateNumber: 12,
    muhurthamWindow: '10:41 AM to 11:17 AM',
    isPast: true,
    description: 'Thai Vastu Day (தை 12)',
    suitableFor: 'Laying Foundation stone for North and East facing houses.',
  ),
  VastuDay(
    monthIndex: 3,
    monthName: 'Mar',
    tamilMonth: 'மாசி',
    dayNumber: 6,
    weekday: 'Friday',
    tamilDateNumber: 22,
    muhurthamWindow: '10:32 AM to 11:08 AM',
    isPast: true,
    description: 'Masi Vastu Day (மாசி 22)',
    suitableFor: 'Door frame fixing and ground breaking.',
  ),
  VastuDay(
    monthIndex: 4,
    monthName: 'Apr',
    tamilMonth: 'சித்திரை',
    dayNumber: 23,
    weekday: 'Thursday',
    tamilDateNumber: 10,
    muhurthamWindow: '8:54 AM to 9:30 AM',
    isPast: true,
    description: 'Chithirai Vastu Day (சித்திரை 10)',
    suitableFor: 'North-East corner foundation digging & Bhoomi Pooja.',
  ),
  VastuDay(
    monthIndex: 6,
    monthName: 'Jun',
    tamilMonth: 'வைகாசி',
    dayNumber: 4,
    weekday: 'Thursday',
    tamilDateNumber: 21,
    muhurthamWindow: '9:58 AM to 10:34 AM',
    isPast: true,
    description: 'Vaikasi Vastu Day (வைகாசி 21)',
    suitableFor: 'Fixing Main entrance frame & Vasakkal Muhurtham.',
  ),
  VastuDay(
    monthIndex: 7,
    monthName: 'Jul',
    tamilMonth: 'ஆடி',
    dayNumber: 27,
    weekday: 'Monday',
    tamilDateNumber: 11,
    muhurthamWindow: '7:44 AM to 8:20 AM',
    isPast: true,
    description: 'Aadi Vastu Day (ஆடி 11)',
    suitableFor: 'Ceiling slab concreting and structural work.',
  ),
  VastuDay(
    monthIndex: 8,
    monthName: 'Aug',
    tamilMonth: 'ஆவணி',
    dayNumber: 23,
    weekday: 'Sunday',
    tamilDateNumber: 6,
    muhurthamWindow: '7:23 AM to 7:59 AM',
    isPast: true,
    description: 'Avani Vastu Day (ஆவணி 6)',
    suitableFor:
        'Laying foundation stone and Bhoomi Pooja for East facing plots.',
  ),
  VastuDay(
    monthIndex: 10,
    monthName: 'Oct',
    tamilMonth: 'ஐப்பசி',
    dayNumber: 28,
    weekday: 'Wednesday',
    tamilDateNumber: 11,
    muhurthamWindow: '7:44 AM to 8:20 AM',
    isPast: true,
    description: 'Aippasi Vastu Day (ஐப்பசி 11)',
    suitableFor: 'Main Door fixing and compound wall commencement.',
  ),
  VastuDay(
    monthIndex: 11,
    monthName: 'Nov',
    tamilMonth: 'கார்த்திகை',
    dayNumber: 24,
    weekday: 'Tuesday',
    tamilDateNumber: 8,
    muhurthamWindow: '11:29 AM to 12:05 PM',
    isPast: false,
    isNext: true,
    description: 'Karthigai Vastu Day (கார்த்திகை 8)',
    suitableFor:
        'Foundation laying, Vasakkal Muhurtham & Griha Pravesham rituals.',
  ),
];

class PoojaGuideItem {
  final String title;
  final String tamilTitle;
  final String subtitle;
  final String subtitleTa;
  final String fullDetails;
  final String fullDetailsTa;
  final IconData icon;

  const PoojaGuideItem({
    required this.title,
    required this.tamilTitle,
    required this.subtitle,
    required this.subtitleTa,
    required this.fullDetails,
    required this.fullDetailsTa,
    required this.icon,
  });
}

const List<PoojaGuideItem> kPoojaGuides = [
  PoojaGuideItem(
    title: 'Bhoomi Pooja',
    tamilTitle: 'பூமி பூஜை',
    subtitle: 'First ground-breaking and digging North-East corner.',
    subtitleTa: 'முதல் மண் வெட்டுதல் மற்றும் வடகிழக்கு மூலை தோண்டுதல்.',
    fullDetails:
        'The sacred ground-breaking ceremony. Clean the Ishanya (North-East) corner thoroughly before sunrise. Dig the first pit in the NE corner during the auspicious Vastu Muhurtham window. Offer navaratnas (9 gems), copper coins, and holy water to invoke Vastu Purusha.',
    fullDetailsTa:
        'புனிதமான பூமி பூஜை சடங்கு. சூரிய உதயத்திற்கு முன் ஈசான்ய (வடகிழக்கு) மூலையை தூய்மைப்படுத்தவும். வாஸ்து முகூர்த்த நேரத்தில் வடகிழக்கு மூலையில் முதல் குழியைத் தோண்டவும். நவமணிகள், செப்பு நாணயங்கள், புனித நீர் சமர்ப்பித்து வாஸ்து புருஷரை வழிபடவும்.',
    icon: Icons.foundation_rounded,
  ),
  PoojaGuideItem(
    title: 'Vasakkal Muhurtham',
    tamilTitle: 'நிலைக் கால் முகூர்த்தம்',
    subtitle: 'Fixing the main entrance door frame.',
    subtitleTa: 'முதன்மை வாசல்படி நிலை நிறுத்துதல்.',
    fullDetails:
        'Fixing the main entrance frame (Thalaivasal). Decorate the teak or solid wooden frame with turmeric, kumkum, and mango leaf thoranam. Fix the frame upright facing an auspicious direction (East, North, or North-East) precisely during the Vastu window.',
    fullDetailsTa:
        'தலைவாசல் நிலை நிறுத்தும் முகூர்த்தம். தேக்கு அல்லது மர வாசற்படியை மஞ்சள், குங்குமம் மற்றும் மாவிலை தோரணத்தால் அலங்கரிக்கவும். வாஸ்து முகூர்த்த நேரத்தில் கிழக்கு, வடக்கு அல்லது வடகிழக்கு திசை நோக்கி நிலையை நிலைநிறுத்தவும்.',
    icon: Icons.door_front_door_outlined,
  ),
  PoojaGuideItem(
    title: 'Slab Concreting',
    tamilTitle: 'கூரை அமைத்தல்',
    subtitle: 'Pouring the ceiling concrete roof slab.',
    subtitleTa: 'தள கான்கிரீட் கூரை அமைத்தல்.',
    fullDetails:
        'Pouring the ceiling slab initiates the shelter boundary. Ensure the shuttering and reinforcement checks are done beforehand. Begin the concrete pour during auspicious daytime hours, starting from the South/West towards North/East.',
    fullDetailsTa:
        'கூரை அமைக்கும் தொடக்க விழா. முன்கூட்டியே சாரக்கட்டு மற்றும் கம்பி அமைப்பை பரிசோதிக்கவும். சுப நேரத்தில் தென்மேற்கு பகுதியிலிருந்து தொடங்கி வடகிழக்கு நோக்கி கான்கிரீட் பணியைத் தொடரவும்.',
    icon: Icons.roofing_rounded,
  ),
  PoojaGuideItem(
    title: 'Griha Pravesham',
    tamilTitle: 'கிரகப்பிரவேசம்',
    subtitle: 'Housewarming ceremony & boiling auspicious milk.',
    subtitleTa: 'புதுமனை புகுவிழா மற்றும் பால் காய்ச்சுதல்.',
    fullDetails:
        'The joyous housewarming ceremony. Enter the house with the right foot forward holding a poorna kumbham. Boil fresh milk in the kitchen until it overflows towards the East or North, symbolizing abundance and prosperity.',
    fullDetailsTa:
        'மங்களகரமான புதுமனை புகுவிழா சடங்கு. பூரண கும்பத்துடன் வலது காலை முன்வைத்து வீட்டினுள் நுழையவும். சமையலறையில் பால் காய்ச்சி, அது கிழக்கு அல்லது வடக்கு நோக்கி பொங்குமாறு செய்து குடும்ப சுபிட்சத்தை வேண்டவும்.',
    icon: Icons.home_rounded,
  ),
];
