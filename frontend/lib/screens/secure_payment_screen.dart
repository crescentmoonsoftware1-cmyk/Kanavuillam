import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/providers/app_config_provider.dart';
import '../core/theme/app_colors.dart';
import '../services/api_service.dart';
import 'payment_success_screen.dart';

class SecurePaymentScreen extends StatefulWidget {
  final double amount;
  final List<String>? selectedItems;
  final String? fileName;
  final XFile? file;
  final VoidCallback? onFinish;

  const SecurePaymentScreen({
    super.key,
    required this.amount,
    this.selectedItems,
    this.fileName,
    this.file,
    this.onFinish,
  });

  @override
  State<SecurePaymentScreen> createState() => _SecurePaymentScreenState();
}

class _SecurePaymentScreenState extends State<SecurePaymentScreen> {
  bool _isProcessing = false;
  bool _promoApplied = false;
  String? _appliedPromoCode;
  double? _discountedAmount;
  final TextEditingController _promoController = TextEditingController();
  late Razorpay _razorpay;

  // Apple StoreKit (iOS only)
  static const String _appleProductId = String.fromEnvironment(
    'APPLE_IAP_PRODUCT_ID',
    defaultValue: 'in.kanavuillam.app.report_unlock_600',
  );
  bool get _isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
  StreamSubscription<List<PurchaseDetails>>? _applePurchaseSub;
  ProductDetails? _appleProduct;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    if (_isIOS) {
      _initAppleStoreKit();
    }
  }

  Future<void> _initAppleStoreKit() async {
    final iap = InAppPurchase.instance;
    _applePurchaseSub = iap.purchaseStream.listen(
      _onApplePurchaseUpdate,
      onError: (Object error) {
        if (mounted) {
          setState(() => _isProcessing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('App Store error: $error'),
              backgroundColor: AppColors.snackbarError,
            ),
          );
        }
      },
    );
    try {
      final available = await iap.isAvailable();
      if (!available) return;
      final response = await iap.queryProductDetails({_appleProductId});
      if (response.productDetails.isNotEmpty && mounted) {
        setState(() => _appleProduct = response.productDetails.first);
      }
    } catch (e) {
      debugPrint('[StoreKit] Init warning: $e');
    }
  }

  Future<void> _onApplePurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.pending) {
        if (mounted) setState(() => _isProcessing = true);
      } else if (purchase.status == PurchaseStatus.error) {
        if (mounted) {
          setState(() => _isProcessing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(purchase.error?.message ?? 'Purchase failed'),
              backgroundColor: AppColors.snackbarError,
            ),
          );
        }
        if (purchase.pendingCompletePurchase) {
          await InAppPurchase.instance.completePurchase(purchase);
        }
      } else if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        try {
          await ApiService().verifyApplePayment(
            receiptData: purchase.verificationData.serverVerificationData,
            transactionId: purchase.purchaseID ??
                'apple_${DateTime.now().millisecondsSinceEpoch}',
            productId: purchase.productID,
            amount: _appleProduct?.rawPrice ?? 499,
          );
          if (purchase.pendingCompletePurchase) {
            await InAppPurchase.instance.completePurchase(purchase);
          }
          if (mounted) {
            setState(() => _isProcessing = false);
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => PaymentSuccessScreen(
                  amount: _appleProduct?.rawPrice ?? 499,
                  transactionId: purchase.purchaseID ?? 'IAP-${DateTime.now().millisecondsSinceEpoch}',
                  paymentMethod: 'Apple In-App Purchase',
                  onFinish: widget.onFinish,
                ),
              ),
            );
          }
        } catch (e) {
          if (mounted) {
            setState(() => _isProcessing = false);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(e.toString().replaceAll('Exception: ', '')),
                backgroundColor: AppColors.snackbarError,
              ),
            );
          }
        }
      } else if (purchase.status == PurchaseStatus.canceled) {
        if (mounted) setState(() => _isProcessing = false);
      }
    }
  }

  @override
  void dispose() {
    _applePurchaseSub?.cancel();
    _razorpay.clear();
    _promoController.dispose();
    super.dispose();
  }

  void _showPromoDialog(BuildContext context, AppConfigProvider config) {
    bool isValidating = false;
    String? dialogError;
    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          backgroundColor:
              config.isDarkMode ? const Color(0xFF1E2430) : Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            config.tr('Enter Promo Code', 'கூப்பன் குறியீட்டை உள்ளிடவும்'),
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _promoController,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: config.tr('Enter promo code', 'கூப்பன் குறியீடு'),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 8),
                Text(
                  dialogError!,
                  style: const TextStyle(
                      color: AppColors.snackbarError, fontSize: 12.5),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: isValidating ? null : () => Navigator.pop(dialogCtx),
              child: Text(config.tr('Cancel', 'ரத்துசெய்')),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.amberDefault),
              onPressed: isValidating
                  ? null
                  : () async {
                      final code = _promoController.text.trim().toUpperCase();
                      if (code.isEmpty) return;
                      setDialogState(() {
                        isValidating = true;
                        dialogError = null;
                      });
                      try {
                        final res = await ApiService().validatePromoCode(code);
                        if (!mounted || !dialogCtx.mounted) return;
                        final finalAmt =
                            (res['final_amount'] as num?)?.toDouble() ?? 0.0;
                        setState(() {
                          _promoApplied = true;
                          _appliedPromoCode = res['code']?.toString() ?? code;
                          _discountedAmount = finalAmt;
                        });
                        Navigator.pop(dialogCtx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              config.tr(
                                'Promo code applied!',
                                'தள்ளுபடி குறியீடு பயன்படுத்தப்பட்டது!',
                              ),
                            ),
                            backgroundColor: const Color(0xFF16A34A),
                            behavior: SnackBarBehavior.floating,
                            margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        );
                      } catch (e) {
                        if (!mounted || !dialogCtx.mounted) return;
                        setDialogState(() {
                          isValidating = false;
                          dialogError =
                              e.toString().replaceAll('Exception: ', '');
                        });
                      }
                    },
              child: isValidating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : Text(
                      config.tr('Apply', 'பயன்படுத்து'),
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _handlePayment() async {
    final effectiveAmount = _discountedAmount ?? widget.amount;
    setState(() => _isProcessing = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final userEmail = prefs.getString('user_email') ?? '';
      final userPhone = prefs.getString('user_phone') ?? '';

      final api = ApiService();
      final orderData = await api.createRazorpayOrder(
        effectiveAmount,
        promoCode: _appliedPromoCode,
      );

      if (orderData['is_free_unlock'] == true ||
          (!_isIOS && orderData['is_mock'] == true)) {
        final unlockedAmt =
            orderData['is_free_unlock'] == true ? 0.0 : effectiveAmount;
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => PaymentSuccessScreen(
                amount: unlockedAmt,
                transactionId: orderData['id']?.toString() ?? 'PROMO-${DateTime.now().millisecondsSinceEpoch}',
                paymentMethod: _appliedPromoCode != null && _appliedPromoCode!.isNotEmpty
                    ? 'Promo Code ($_appliedPromoCode)'
                    : 'Free Unlock',
                onFinish: widget.onFinish,
              ),
            ),
          );
        }
        return;
      }

      // iOS uses Apple In-App Purchase (StoreKit) per App Store Guideline 3.1.1
      if (_isIOS) {
        final iap = InAppPurchase.instance;
        final available = await iap.isAvailable();
        if (!available) {
          throw Exception(
              'App Store In-App Purchases are currently unavailable on this device.');
        }
        var product = _appleProduct;
        if (product == null) {
          final resp = await iap.queryProductDetails({_appleProductId});
          if (resp.productDetails.isEmpty) {
            throw Exception(
                'App Store product ($_appleProductId) not found yet. Configure it in App Store Connect.');
          }
          product = resp.productDetails.first;
          if (mounted) setState(() => _appleProduct = product);
        }
        await iap.buyConsumable(
          purchaseParam: PurchaseParam(productDetails: product),
        );
        return;
      }

      final keyId = orderData['key_id'] as String?;
      final orderId = orderData['id'] as String?;

      if (keyId == null || keyId.isEmpty || keyId.contains('placeholder')) {
        throw Exception(
          'Razorpay Key ID is not configured on the server yet. Please add your Razorpay keys.',
        );
      }

      final options = {
        'key': keyId,
        'amount': orderData['amount'],
        'name': 'Kanavu Illam',
        'order_id': orderId,
        'description': 'Smart Architectural Plan & 3D Deliverables',
        'timeout': 300,
        'prefill': {
          if (userPhone.isNotEmpty) 'contact': userPhone,
          if (userEmail.isNotEmpty) 'email': userEmail,
        },
        'theme': {
          'color': '#F59E0B',
        },
      };

      _razorpay.open(options);
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        final cleanMsg = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(cleanMsg),
            backgroundColor: AppColors.snackbarError,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    try {
      setState(() => _isProcessing = true);
      final api = ApiService();
      await api.verifyRazorpayPayment({
        'razorpay_order_id': response.orderId ?? '',
        'razorpay_payment_id': response.paymentId ?? '',
        'razorpay_signature': response.signature ?? '',
      });

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => PaymentSuccessScreen(
              amount: _discountedAmount ?? widget.amount,
              transactionId: response.paymentId ?? response.orderId ?? 'RZP-${DateTime.now().millisecondsSinceEpoch}',
              paymentMethod: 'Razorpay (UPI / Card)',
              onFinish: widget.onFinish,
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('[Payment Error] Verification failed: $e');
      if (mounted) {
        final cleanMsg = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Verification Notice: $cleanMsg'),
            backgroundColor: AppColors.snackbarError,
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 92),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    setState(() => _isProcessing = false);
    final errorMsg = response.message ?? 'Payment cancelled or failed';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Payment: $errorMsg'),
        backgroundColor: Colors.black87,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    debugPrint('External Wallet Selected: ${response.walletName}');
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
    final cardColor = config.cardColor;
    final primaryTextColor = config.primaryTextColor;
    final secondaryTextColor = config.secondaryTextColor;
    final borderColor = config.borderColor;
    final surfacePillColor = config.surfacePillColor;

    final displayName =
        widget.fileName ?? (widget.file?.name) ?? 'house_plan.pdf';

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF14171F) : AppColors.canvasGradientTop,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: primaryTextColor,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          config.tr('Review & Pay', 'செலுத்துக'),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: primaryTextColor,
            letterSpacing: -0.2,
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: isDark ? null : AppColors.canvasGradient,
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20.0,
                        vertical: 12.0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. BLUEPRINT PREVIEW CARD
                          Container(
                            padding: const EdgeInsets.all(16.0),
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: borderColor),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: isDark ? 0.35 : 0.06,
                                  ),
                                  blurRadius: 24,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                // Blueprint Icon Thumbnail
                                Container(
                                  width: 56,
                                  height: 56,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: surfacePillColor,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      Icons.architecture_rounded,
                                      size: 28,
                                      color: primaryTextColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),

                                // File Info & Quality Check Passed Pill
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              displayName,
                                              style: GoogleFonts.inter(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w600,
                                                color: primaryTextColor,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () => Navigator.pop(context),
                                            child: Text(
                                              config.tr('Change', 'மாற்று'),
                                              style: GoogleFonts.inter(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600,
                                                color: primaryTextColor,
                                                decoration:
                                                    TextDecoration.underline,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        config.tr(
                                          'Ground Floor • Ready for Analysis',
                                          'தரைத்தளம் • ஆய்வுக்குத் தயார்',
                                        ),
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: secondaryTextColor,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Container(
                                            width: 16,
                                            height: 16,
                                            decoration: BoxDecoration(
                                              color: isDark
                                                  ? Colors.white
                                                  : AppColors.primary,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              Icons.check,
                                              size: 11,
                                              color: isDark
                                                  ? Colors.black
                                                  : Colors.white,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              config.tr(
                                                'Quality check passed',
                                                'வரைபடம் சரிபார்க்கப்பட்டது',
                                              ),
                                              style: GoogleFonts.inter(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: primaryTextColor,
                                              ),
                                              maxLines: 2,
                                              softWrap: true,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 24),

                          // 2. SECTION HEADING
                          Text(
                            config.tr(
                              'What you will get',
                              'நீங்கள் பெறும் அறிக்கைகள்',
                            ),
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: primaryTextColor,
                              letterSpacing: -0.15,
                            ),
                          ),
                          const SizedBox(height: 12),

                          // 3. REPORT DELIVERABLES LIST
                          _buildReportDeliverable(
                            icon: Icons.view_in_ar_rounded,
                            title: config.tr(
                              '3D Model Visualization',
                              '3D கட்டிட மாதிரி',
                            ),
                            subtitle: config.tr(
                              'Photorealistic exterior & floor view',
                              'முழுமையான 3D தோற்றம்',
                            ),
                            config: config,
                          ),
                          const SizedBox(height: 10),
                          _buildReportDeliverable(
                            icon: Icons.explore_rounded,
                            title: config.tr(
                              'Vastu Analysis & Score',
                              'வாஸ்து பகுப்பாய்வு & மதிப்பெண்',
                            ),
                            subtitle: config.tr(
                              'Room-by-room directional compliance',
                              'திசைகள் மற்றும் வாஸ்து திருத்தங்கள்',
                            ),
                            config: config,
                          ),
                          const SizedBox(height: 10),
                          _buildReportDeliverable(
                            icon: Icons.calculate_rounded,
                            title: config.tr(
                              'Cost Breakdown / BOQ',
                              'மதிப்பீட்டு செலவு அறிக்கை',
                            ),
                            subtitle: config.tr(
                              'Live material rates & stage estimates',
                              'பொருள் மற்றும் கட்டமைப்பு செலவுகள்',
                            ),
                            config: config,
                          ),
                          const SizedBox(height: 10),
                          _buildReportDeliverable(
                            icon: Icons.foundation_rounded,
                            title: config.tr(
                              'Structural Safety Check',
                              'கட்டமைப்பு பாதுகாப்பு அறிக்கை',
                            ),
                            subtitle: config.tr(
                              'Footing, beam, column & rebar specs',
                              'தூண்கள், அடித்தளம் விவரங்கள்',
                            ),
                            config: config,
                          ),
                          const SizedBox(height: 14),

                          if (!_isIOS) ...[
                            // Promo / Voucher Row (Android/Web only — iOS uses Apple Offer Codes)
                            InkWell(
                              onTap: () => _showPromoDialog(context, config),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: _promoApplied
                                      ? const Color(0xFFF0FDF4)
                                      : (isDark
                                          ? const Color(0xFF1E2430)
                                          : const Color(0xFFF1F5F9)),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: _promoApplied
                                        ? const Color(0xFF86EFAC)
                                        : (isDark
                                            ? const Color(0xFF2E384D)
                                            : const Color(0xFFE2E8F0)),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _promoApplied
                                          ? Icons.check_circle_rounded
                                          : Icons.local_offer_outlined,
                                      size: 18,
                                      color: _promoApplied
                                          ? const Color(0xFF16A34A)
                                          : AppColors.amberDefault,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _promoApplied
                                            ? config.tr('Promo Code Applied',
                                                'தள்ளுபடி குறியீடு பயன்படுத்தப்பட்டது')
                                            : config.tr('Have a promo code?',
                                                'கூப்பன் குறியீடு உள்ளதா?'),
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: _promoApplied
                                              ? const Color(0xFF16A34A)
                                              : (isDark
                                                  ? Colors.white
                                                  : const Color(0xFF1E293B)),
                                        ),
                                      ),
                                    ),
                                    Text(
                                      _promoApplied
                                          ? config.tr(
                                              'Applied', 'பயன்படுத்தப்பட்டது')
                                          : config.tr('Apply', 'பயன்படுத்து'),
                                      style: GoogleFonts.inter(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: _promoApplied
                                            ? const Color(0xFF16A34A)
                                            : AppColors.amberDefault,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],

                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),

                  // 5. BOTTOM DOCKED PAYMENT PANEL
                  Container(
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(28),
                        topRight: Radius.circular(28),
                      ),
                      border: Border(
                        top: BorderSide(color: borderColor),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.35 : 0.08,
                          ),
                          blurRadius: 20,
                          offset: const Offset(0, -6),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 18,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                config.tr('All 4 reports', '4 அறிக்கைகளும்'),
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  color: secondaryTextColor,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _isIOS
                                    ? (_appleProduct?.price ?? '₹499')
                                    : (_promoApplied
                                        ? '₹${(_discountedAmount ?? 0).toInt()}'
                                        : '₹${widget.amount.toInt()}'),
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w700,
                                  color: _promoApplied
                                      ? const Color(0xFF16A34A)
                                      : primaryTextColor,
                                  letterSpacing: -0.24,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        InkWell(
                          onTap: _isProcessing ? null : _handlePayment,
                          borderRadius: BorderRadius.circular(100),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            height: 52,
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            decoration: BoxDecoration(
                              color: AppColors.amberDefault,
                              borderRadius: BorderRadius.circular(100),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x33E58A18),
                                  blurRadius: 14,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_isProcessing) ...[
                                  const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.onAmberInk,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                Text(
                                  _isProcessing
                                      ? config.tr(
                                          'Processing...', 'செயலாக்குகிறது...')
                                      : (_promoApplied &&
                                              (_discountedAmount ??
                                                      widget.amount) <=
                                                  0)
                                          ? config.tr(
                                              'Unlock All Reports (Free)',
                                              'அறிக்கைகளை திறக்க (இலவசம்)')
                                          : config.tr(
                                              'Proceed to Pay',
                                              'செலுத்துங்கள்',
                                            ),
                                  style: GoogleFonts.inter(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.onAmberInk,
                                  ),
                                ),
                                if (!_isProcessing) ...[
                                  const SizedBox(width: 10),
                                  Container(
                                    width: 26,
                                    height: 26,
                                    decoration: const BoxDecoration(
                                      color: Color(0x241E252D),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 15,
                                      color: AppColors.onAmberInk,
                                    ),
                                  ),
                                ],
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
    );
  }

  Widget _buildReportDeliverable({
    required IconData icon,
    required String title,
    required String subtitle,
    required AppConfigProvider config,
  }) {
    final isDark = config.isDarkMode;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: config.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: config.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: config.surfacePillColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 19, color: config.primaryTextColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: config.primaryTextColor,
                  ),
                  maxLines: 2,
                  softWrap: true,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: config.secondaryTextColor,
                  ),
                  maxLines: 2,
                  softWrap: true,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: AppColors.amberDefault,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check,
              size: 13,
              color: AppColors.onAmberInk,
            ),
          ),
        ],
      ),
    );
  }
}
