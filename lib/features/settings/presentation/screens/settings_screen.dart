import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../badges/presentation/cubit/badge_cubit.dart';
import '../../../dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../../products/presentation/cubit/product_cubit.dart';
import '../../../../core/constant/app_colors.dart';
import '../../../../core/constant/app_sizes.dart';
import '../../../../core/helper/helper_fun.dart';
import '../../../../core/helper/responsive_helper.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../data/models/governorate_delivery_model.dart';
import '../../data/models/store_branch_model.dart';
import '../../data/models/store_settings_model.dart';
import '../cubit/settings_cubit.dart';
import '../widgets/cards/badges_settings_card.dart';
import '../widgets/cards/branches_settings_card.dart';
import '../widgets/cards/contact_settings_card.dart';
import '../widgets/cards/delivery_settings_card.dart';
import '../widgets/cards/firestore_settings_card.dart';
import '../widgets/cards/governorates_delivery_card.dart';
import '../widgets/cards/inventory_settings_card.dart';
import '../widgets/cards/loyalty_settings_card.dart';
import '../widgets/cards/regulatory_settings_card.dart';
import '../widgets/cards/smoking_cessation_card.dart';
import '../widgets/cards/staff_commission_settings_card.dart';

/// Comprehensive store settings screen organized into modular settings cards
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _whatsController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _deliveryFeeController = TextEditingController();
  final _thresholdController = TextEditingController();
  final _deliveryTimeController = TextEditingController();
  final _lowStockThresholdController = TextEditingController();
  final _egpPerEarnedPointController = TextEditingController();
  final _egpValuePerRedeemedPointController = TextEditingController();
  final _minPointsToRedeemController = TextEditingController();
  final _cessationDiscountController = TextEditingController();
  final _defaultPackPriceController = TextEditingController();
  final _commissionRateController = TextEditingController();

  bool _enforceAge = true;
  bool _showWarning = true;
  bool _isLoyaltyEnabled = true;
  bool _enableSmokingCessationProgram = true;
  bool _isOnlineStoreEnabled = true;
  bool _isSyncing = false;
  bool _isInitialized = false;
  bool _isSaving = false;
  List<StoreBranchModel> _branches = [];
  List<GovernorateDeliveryModel> _governorates = [];

  bool get _enforceAgeSafe => _enforceAge == true;
  bool get _showWarningSafe => _showWarning == true;
  bool get _isLoyaltyEnabledSafe => _isLoyaltyEnabled == true;
  bool get _enableSmokingCessationSafe => _enableSmokingCessationProgram == true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BadgeCubit>().loadBadges();
    });
  }

  void _initFields(StoreSettingsModel settings) {
    if (_isInitialized) return;

    _enforceAge = settings.enforceAgeVerification == true;
    _showWarning = settings.showNicotineWarningBanner == true;
    _isLoyaltyEnabled = settings.isLoyaltyEnabled == true;
    _enableSmokingCessationProgram =
        settings.enableSmokingCessationProgram == true;
    _isOnlineStoreEnabled = settings.isOnlineStoreEnabled == true;

    _phoneController.text = settings.phoneNumber;
    _whatsController.text = settings.whatsNumber;
    _emailController.text = settings.email;
    _addressController.text = settings.address;
    _deliveryFeeController.text = settings.flatDeliveryFee.toInt().toString();
    _thresholdController.text =
        settings.freeShippingThreshold.toInt().toString();
    _deliveryTimeController.text = settings.estimatedDeliveryTime;
    _lowStockThresholdController.text = settings.lowStockThreshold.toString();
    _egpPerEarnedPointController.text =
        settings.egpPerEarnedPoint == settings.egpPerEarnedPoint.toInt()
            ? settings.egpPerEarnedPoint.toInt().toString()
            : settings.egpPerEarnedPoint.toString();
    _egpValuePerRedeemedPointController.text =
        settings.egpValuePerRedeemedPoint.toString();
    _minPointsToRedeemController.text =
        settings.minPointsToRedeem.toString();
    _cessationDiscountController.text =
        settings.cessationDiscountPercent == settings.cessationDiscountPercent.toInt()
            ? settings.cessationDiscountPercent.toInt().toString()
            : settings.cessationDiscountPercent.toString();
    _defaultPackPriceController.text =
        settings.defaultCigarettePackPrice == settings.defaultCigarettePackPrice.toInt()
            ? settings.defaultCigarettePackPrice.toInt().toString()
            : settings.defaultCigarettePackPrice.toString();
    _commissionRateController.text =
        settings.defaultSalesCommissionRate == settings.defaultSalesCommissionRate.toInt()
            ? settings.defaultSalesCommissionRate.toInt().toString()
            : settings.defaultSalesCommissionRate.toString();

    final dynamic rawBranches = (settings as dynamic).branches;
    if (rawBranches is List) {
      _branches = rawBranches.whereType<StoreBranchModel>().toList();
    } else {
      _branches = [];
    }

    _governorates = List<GovernorateDeliveryModel>.from(
      settings.governorates.isNotEmpty
          ? settings.governorates
          : GovernorateDeliveryModel.defaultGovernorates(),
    );

    _isInitialized = true;
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _whatsController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _deliveryFeeController.dispose();
    _thresholdController.dispose();
    _deliveryTimeController.dispose();
    _lowStockThresholdController.dispose();
    _egpPerEarnedPointController.dispose();
    _egpValuePerRedeemedPointController.dispose();
    _minPointsToRedeemController.dispose();
    _cessationDiscountController.dispose();
    _defaultPackPriceController.dispose();
    _commissionRateController.dispose();
    super.dispose();
  }

  Future<void> _save(BuildContext context) async {
    if (!_formKey.currentState!.validate()) {
      HelperFun.errorSnackbar(
        title: 'error'.tr,
        message: 'يرجى مراجعة الحقول المطلوبة قبل الحفظ',
      );
      return;
    }

    setState(() => _isSaving = true);
    final updated = StoreSettingsModel(
      phoneNumber: _phoneController.text.trim(),
      whatsNumber: _whatsController.text.trim(),
      email: _emailController.text.trim(),
      address: _addressController.text.trim(),
      enforceAgeVerification: _enforceAgeSafe,
      showNicotineWarningBanner: _showWarningSafe,
      flatDeliveryFee: double.tryParse(_deliveryFeeController.text) ?? 0.0,
      freeShippingThreshold:
          double.tryParse(_thresholdController.text) ?? 2000.0,
      estimatedDeliveryTime: _deliveryTimeController.text.trim(),
      lowStockThreshold:
          int.tryParse(_lowStockThresholdController.text.trim()) ?? 10,
      isLoyaltyEnabled: _isLoyaltyEnabledSafe,
      egpPerEarnedPoint:
          double.tryParse(_egpPerEarnedPointController.text.trim()) ?? 10.0,
      egpValuePerRedeemedPoint:
          double.tryParse(_egpValuePerRedeemedPointController.text.trim()) ?? 0.5,
      minPointsToRedeem:
          int.tryParse(_minPointsToRedeemController.text.trim()) ?? 10,
      enableSmokingCessationProgram: _enableSmokingCessationSafe,
      cessationDiscountPercent:
          double.tryParse(_cessationDiscountController.text.trim()) ?? 10.0,
      defaultCigarettePackPrice:
          double.tryParse(_defaultPackPriceController.text.trim()) ?? 90.0,
      defaultSalesCommissionRate:
          double.tryParse(_commissionRateController.text.trim()) ?? 2.5,
      isOnlineStoreEnabled: _isOnlineStoreEnabled,
      branches: _branches,
      governorates: _governorates,
    );

    try {
      await context.read<SettingsCubit>().saveSettings(updated);
      if (mounted) {
        HelperFun.successSnackbar('success'.tr, 'store_settings_saved'.tr);
      }
    } catch (e) {
      if (mounted) {
        HelperFun.errorSnackbar(
          title: 'error'.tr,
          message: 'فشل حفظ الإعدادات: $e',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = HelperFun.isDarkMode(context);
    final isDesktop = ResponsiveHelper.isDesktop(context);

    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        if (state is SettingsLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is SettingsLoaded) {
          _initFields(state.settings);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSizes.lg),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Header
                  _buildHeader(context, isDark, isDesktop),
                  const SizedBox(height: AppSizes.md),

                  // Online Store Mode Switch & Sync Card
                  _buildOnlineStoreSyncCard(context, isDark),
                  const SizedBox(height: AppSizes.lg),

                  // App-Grid of Settings Modules (click any card to edit)
                  _buildSettingsGrid(context, isDark, isDesktop),
                  const SizedBox(height: AppSizes.xl),

                  // Bottom Save Action
                  Align(
                    alignment: Alignment.centerRight,
                    child: _buildSaveButton(),
                  ),
                ],
              ),
            ),
          );
        }

        return Center(
          child: ElevatedButton(
            onPressed: () => context.read<SettingsCubit>().loadSettings(),
            child: Text('reload_settings'.tr),
          ),
        );
      },
    );
  }

  Future<void> _syncNow(BuildContext context) async {
    setState(() => _isSyncing = true);
    try {
      await context.read<ProductCubit>().loadProducts();
      if (context.mounted) {
        await context.read<DashboardCubit>().refreshDashboard();
      }
      if (mounted) {
        HelperFun.successSnackbar(
          'تمت المزامنة',
          'تمت مزامنة المنتجات والمخزون والإحصائيات مع السحابة بنجاح',
        );
      }
    } catch (e) {
      if (mounted) {
        HelperFun.errorSnackbar(title: 'error'.tr, message: 'فشلت المزامنة: $e');
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  Widget _buildSettingsGrid(
    BuildContext context,
    bool isDark,
    bool isDesktop,
  ) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final modules = <_SettingModuleItem>[
      _SettingModuleItem(
        title: isArabic ? 'بيانات التواصل والعنوان' : 'Contact & Address',
        subtitle: isArabic
            ? 'رقم الهاتف، الواتساب، البريد، وعنوان المتجر'
            : 'Phone, WhatsApp, email, and store address',
        icon: Icons.store_mall_directory_rounded,
        color: const Color(0xFF3B82F6),
        badge: _phoneController.text.trim().isNotEmpty
            ? _phoneController.text.trim()
            : null,
        builder: (_) => ContactSettingsCard(
          phoneController: _phoneController,
          whatsController: _whatsController,
          emailController: _emailController,
          addressController: _addressController,
          isDark: isDark,
        ),
      ),
      _SettingModuleItem(
        title: isArabic ? 'الفروع والمخازن' : 'Branches',
        subtitle: isArabic
            ? 'إدارة فروع المتجر النشطة ونقاط البيع'
            : 'Manage active store branches and POS locations',
        icon: Icons.account_tree_rounded,
        color: const Color(0xFF10B981),
        badge: isArabic
            ? '${_branches.length} فروع'
            : '${_branches.length} branches',
        builder: (setDialogState) => BranchesSettingsCard(
          branches: _branches,
          onBranchesChanged: (b) {
            setState(() => _branches = b);
            setDialogState(() {});
          },
          isDark: isDark,
        ),
      ),
      if (_isOnlineStoreEnabled)
        _SettingModuleItem(
          title: isArabic ? 'التوصيل والشحن' : 'Delivery Settings',
          subtitle: isArabic
              ? 'رسوم التوصيل، الشحن المجاني، ومدة التوصيل'
              : 'Delivery fee, free shipping threshold & ETA',
          icon: Icons.local_shipping_rounded,
          color: const Color(0xFF6366F1),
          builder: (_) => DeliverySettingsCard(
            deliveryFeeController: _deliveryFeeController,
            thresholdController: _thresholdController,
            deliveryTimeController: _deliveryTimeController,
            isDark: isDark,
          ),
        ),
      if (_isOnlineStoreEnabled)
        _SettingModuleItem(
          title: isArabic ? 'شحن المحافظات' : 'Governorates Delivery',
          subtitle: isArabic
              ? 'تحديد أسعار التوصيل لكل محافظة أونلاين'
              : 'Configure online delivery fees per governorate',
          icon: Icons.map_rounded,
          color: const Color(0xFF06B6D4),
          badge: isArabic
              ? '${_governorates.length} محافظة'
              : '${_governorates.length} zones',
          builder: (setDialogState) => GovernoratesDeliveryCard(
            governorates: _governorates,
            onGovernoratesChanged: (g) {
              setState(() => _governorates = g);
              setDialogState(() {});
            },
            isDark: isDark,
          ),
        ),
      _SettingModuleItem(
        title: isArabic ? 'تنبيهات المخزون' : 'Inventory Alerts',
        subtitle: isArabic
            ? 'الحد الأدنى لتنبيه نقص الكمية في الفروع'
            : 'Global low-stock threshold across branches',
        icon: Icons.inventory_2_rounded,
        color: const Color(0xFFF59E0B),
        badge: isArabic
            ? 'حد: ${_lowStockThresholdController.text.trim()}'
            : 'Min: ${_lowStockThresholdController.text.trim()}',
        builder: (_) => InventorySettingsCard(
          lowStockThresholdController: _lowStockThresholdController,
          isDark: isDark,
        ),
      ),
      _SettingModuleItem(
        title: isArabic ? 'عمولات المبيعات' : 'Staff Commissions',
        subtitle: isArabic
            ? 'نسبة العمولة الافتراضية للموظفين والكاشير'
            : 'Default sales commission percentage for staff',
        icon: Icons.percent_rounded,
        color: const Color(0xFF8B5CF6),
        badge: '${_commissionRateController.text.trim()}%',
        builder: (_) => StaffCommissionSettingsCard(
          commissionRateController: _commissionRateController,
          isDark: isDark,
        ),
      ),
      _SettingModuleItem(
        title: isArabic ? 'نقاط الولاء والمكافآت' : 'Loyalty Program',
        subtitle: isArabic
            ? 'احتساب واستبدال نقاط العملاء'
            : 'Customer loyalty points earning & redemption',
        icon: Icons.stars_rounded,
        color: const Color(0xFFEC4899),
        badge: _isLoyaltyEnabledSafe
            ? (isArabic ? 'مفعّل' : 'Active')
            : (isArabic ? 'معطّل' : 'Off'),
        builder: (setDialogState) => LoyaltySettingsCard(
          isLoyaltyEnabled: _isLoyaltyEnabledSafe,
          onLoyaltyEnabledChanged: (v) {
            setState(() => _isLoyaltyEnabled = v);
            setDialogState(() {});
          },
          egpPerEarnedPointController: _egpPerEarnedPointController,
          egpValuePerRedeemedPointController:
              _egpValuePerRedeemedPointController,
          minPointsToRedeemController: _minPointsToRedeemController,
          isDark: isDark,
        ),
      ),
      if (_isOnlineStoreEnabled)
        _SettingModuleItem(
          title: isArabic ? 'شارات المتجر (Badges)' : 'Homepage Badges',
          subtitle: isArabic
              ? 'إدارة شارات المنتجات في التطبيق والموقع'
              : 'Manage promotional badges on app & website',
          icon: Icons.verified_rounded,
          color: const Color(0xFFD946EF),
          builder: (_) => BadgesSettingsCard(isDark: isDark),
        ),
      if (_isOnlineStoreEnabled)
        _SettingModuleItem(
          title: isArabic ? 'الضوابط والسن القانوني' : 'Regulatory & Age',
          subtitle: isArabic
              ? 'التحقق من السن +18 وتنبيهات النيكوتين'
              : 'Age verification (+18) and nicotine warnings',
          icon: Icons.gavel_rounded,
          color: const Color(0xFFEF4444),
          badge: _enforceAgeSafe
              ? (isArabic ? '+18 مفعّل' : '+18 On')
              : (isArabic ? 'معطّل' : 'Off'),
          builder: (setDialogState) => RegulatorySettingsCard(
            enforceAge: _enforceAgeSafe,
            showWarning: _showWarningSafe,
            onEnforceAgeChanged: (v) {
              setState(() => _enforceAge = v);
              setDialogState(() {});
            },
            onShowWarningChanged: (v) {
              setState(() => _showWarning = v);
              setDialogState(() {});
            },
            isDark: isDark,
          ),
        ),
      if (_isOnlineStoreEnabled)
        _SettingModuleItem(
          title: isArabic ? 'برنامج الإقلاع عن التدخين' : 'Smoking Cessation',
          subtitle: isArabic
              ? 'خصومات وبرامج التحول من السجائر التقليدية'
              : 'Cessation discount & pack price calculator',
          icon: Icons.health_and_safety_rounded,
          color: const Color(0xFF14B8A6),
          badge: _enableSmokingCessationSafe
              ? (isArabic ? 'مفعّل' : 'Active')
              : (isArabic ? 'معطّل' : 'Off'),
          builder: (setDialogState) => SmokingCessationCard(
            isEnabled: _enableSmokingCessationSafe,
            onEnabledChanged: (v) {
              setState(() => _enableSmokingCessationProgram = v);
              setDialogState(() {});
            },
            cessationDiscountController: _cessationDiscountController,
            defaultPackPriceController: _defaultPackPriceController,
            isDark: isDark,
          ),
        ),
      _SettingModuleItem(
        title: isArabic ? 'قاعدة البيانات والمزامنة' : 'Database & Cache',
        subtitle: isArabic
            ? 'إعدادات التخزين المحلي وتقليل استهلاك Firebase'
            : 'Local cache & Firestore persistence settings',
        icon: Icons.storage_rounded,
        color: const Color(0xFF64748B),
        builder: (_) => FirestoreSettingsCard(isDark: isDark),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final int columns = w >= 1150
            ? 4
            : (w >= 820 ? 3 : (w >= 520 ? 2 : 1));
        const double spacing = AppSizes.md;
        final double itemWidth =
            (w - (spacing * (columns - 1))) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: modules.map((item) {
            return SizedBox(
              width: itemWidth,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _openSettingModuleDialog(context, item, isDark),
                  borderRadius: BorderRadius.circular(AppSizes.borderRadiusLg),
                  child: Container(
                    padding: const EdgeInsets.all(AppSizes.md),
                    decoration: BoxDecoration(
                      color: isDark ? AppColor.darkCard : AppColor.lightCard,
                      borderRadius:
                          BorderRadius.circular(AppSizes.borderRadiusLg),
                      border: Border.all(
                        color:
                            isDark ? AppColor.darkBorder : AppColor.lightBorder,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: item.color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(
                                    AppSizes.borderRadiusMd),
                              ),
                              child: Icon(
                                item.icon,
                                color: item.color,
                                size: 22,
                              ),
                            ),
                            if (item.badge != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: item.color.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  item.badge!,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: item.color,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? AppColor.textPrimaryDark
                                : AppColor.textPrimaryLight,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.subtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark
                                ? AppColor.textSecondaryDark
                                : AppColor.textSecondaryLight,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              isArabic ? 'تعديل' : 'Configure',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: item.color,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 11,
                              color: item.color,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  void _openSettingModuleDialog(
    BuildContext parentContext,
    _SettingModuleItem item,
    bool isDark,
  ) {
    final dialogFormKey = GlobalKey<FormState>();
    final isArabic = Localizations.localeOf(parentContext).languageCode == 'ar';

    showDialog(
      context: parentContext,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680, maxHeight: 740),
                child: Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColor.darkCard
                        : AppColor.lightCard,
                    borderRadius:
                        BorderRadius.circular(AppSizes.borderRadiusLg),
                    border: Border.all(
                      color:
                          isDark ? AppColor.darkBorder : AppColor.lightBorder,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Dialog Header
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: item.color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child:
                                  Icon(item.icon, color: item.color, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.title,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: isDark
                                      ? AppColor.textPrimaryDark
                                      : AppColor.textPrimaryLight,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.of(dialogCtx).pop(),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      // Card Content
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(AppSizes.md),
                          child: Form(
                            key: dialogFormKey,
                            child: item.builder(setDialogState),
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      // Dialog Actions
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.of(dialogCtx).pop(),
                              child: Text(isArabic ? 'إغلاق' : 'Close'),
                            ),
                            const SizedBox(width: 10),
                            ElevatedButton.icon(
                              onPressed: () async {
                                if (!(dialogFormKey.currentState?.validate() ??
                                    true)) {
                                  return;
                                }
                                Navigator.of(dialogCtx).pop();
                                await _save(parentContext);
                              },
                              icon: const Icon(Icons.save_rounded, size: 17),
                              label: Text('save_settings'.tr),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColor.primary,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildOnlineStoreSyncCard(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkCard : AppColor.lightCard,
        borderRadius: BorderRadius.circular(AppSizes.cardRadiusLg),
        border: Border.all(
          color: _isOnlineStoreEnabled
              ? const Color(0xFF10B981).withValues(alpha: 0.45)
              : (isDark ? AppColor.darkBorder : AppColor.lightBorder),
        ),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (_isOnlineStoreEnabled
                          ? const Color(0xFF10B981)
                          : const Color(0xFF64748B))
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _isOnlineStoreEnabled ? Icons.public_rounded : Icons.store_rounded,
                  color: _isOnlineStoreEnabled ? const Color(0xFF10B981) : const Color(0xFF64748B),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isOnlineStoreEnabled
                        ? 'وضع المتجر الإلكتروني + المحل (Online + POS)'
                        : 'وضع المحل المحلي فقط (Physical Store ERP)',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _isOnlineStoreEnabled
                        ? 'أقسام الأونلاين (الطلبات، البانرات، الكوبونات) مفعّلة ومتصلة بالتطبيق والموقع.'
                        : 'إخفاء أقسام الأونلاين والتركيز على الكاشير والمخزون والمصروفات لتقليل استهلاك السيرفر.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark ? AppColor.textSecondaryDark : AppColor.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                onPressed: _isSyncing ? null : () => _syncNow(context),
                icon: _isSyncing
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync_rounded, size: 16),
                label: Text(_isSyncing ? 'جارٍ المزامنة...' : 'مزامنة البيانات (Sync)'),
              ),
              const SizedBox(width: 12),
              Switch.adaptive(
                value: _isOnlineStoreEnabled,
                activeThumbColor: const Color(0xFF10B981),
                onChanged: (val) => setState(() => _isOnlineStoreEnabled = val),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isDark, bool isDesktop) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColor.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppSizes.borderRadiusMd),
          ),
          child: const Icon(
            Icons.settings_suggest_rounded,
            color: AppColor.primary,
            size: 26,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'settings_title'.tr,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: isDark
                      ? AppColor.textPrimaryDark
                      : AppColor.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'settings_subtitle'.tr,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? AppColor.textSecondaryDark
                      : AppColor.textSecondaryLight,
                ),
              ),
            ],
          ),
        ),
        if (isDesktop) _buildSaveButton(),
      ],
    );
  }

  Widget _buildSaveButton() {
    return ElevatedButton.icon(
      onPressed: _isSaving ? null : () => _save(context),
      icon: _isSaving
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.save_rounded, size: 18),
      label: Text('save_settings'.tr),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColor.primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.xl,
          vertical: AppSizes.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppSizes.borderRadiusMd,
          ),
        ),
        elevation: 2,
      ),
    );
  }
}

class _SettingModuleItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String? badge;
  final Widget Function(void Function(VoidCallback) setDialogState) builder;

  const _SettingModuleItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.badge,
    required this.builder,
  });
}
