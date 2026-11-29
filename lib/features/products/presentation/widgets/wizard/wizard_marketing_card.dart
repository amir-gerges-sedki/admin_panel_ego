import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constant/app_colors.dart';
import '../../../../../core/constant/app_sizes.dart';
import '../../../../../core/localization/app_localizations.dart';
import '../../../../badges/data/models/badge_model.dart';
import '../../../../badges/presentation/cubit/badge_cubit.dart';
import '../../../../badges/presentation/cubit/badge_state.dart';
import '../../../../badges/presentation/widgets/badge_form_dialog.dart';
import '../../../../badges/presentation/widgets/badges_management_dialog.dart';
import '../../cubit/product_form_cubit.dart';

/// Online-store publishing toggle & homepage promotional badge section for Step 2.
class WizardMarketingCard extends StatelessWidget {
  final ProductFormState state;
  final ProductFormCubit cubit;
  final bool isDark;

  const WizardMarketingCard({
    super.key,
    required this.state,
    required this.cubit,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildOnlinePublishingSection(context),
        const SizedBox(height: AppSizes.md),
        _buildHomepageBadgeSection(context),
      ],
    );
  }

  Widget _buildOnlinePublishingSection(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSubCard : AppColor.lightSubCard,
        borderRadius: BorderRadius.circular(AppSizes.borderRadiusMd),
        border: Border.all(
          color: state.isOnline
              ? AppColor.primary.withValues(alpha: 0.4)
              : (isDark ? AppColor.darkBorder : AppColor.lightBorder),
          width: state.isOnline ? 1.2 : 1.0,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: (state.isOnline ? AppColor.primary : AppColor.warning)
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    state.isOnline
                        ? Icons.storefront_rounded
                        : Icons.point_of_sale_rounded,
                    color: state.isOnline ? AppColor.primary : AppColor.warning,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              isArabic
                                  ? 'نشر في تطبيق المتجر أونلاين'
                                  : 'Publish to Online Mobile App',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? AppColor.textPrimaryDark
                                    : AppColor.textPrimaryLight,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: (state.isOnline
                                      ? AppColor.success
                                      : AppColor.warning)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              state.isOnline
                                  ? (isArabic ? 'أونلاين + كاشير' : 'Online & POS')
                                  : (isArabic ? 'كاشير / فرع فقط' : 'POS / Store Only'),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: state.isOnline
                                    ? AppColor.success
                                    : AppColor.warning,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        state.isOnline
                            ? (isArabic
                                ? 'المنتج متاح للشراء في تطبيق الموبايل والكاشير.'
                                : 'Product will appear in mobile app store and cashier.')
                            : (isArabic
                                ? 'المنتج مخفي تماماً عن تطبيق الموبايل، ومتاح للكاشير والفرع الداخلي فقط.'
                                : 'Product is hidden from mobile app and only accessible in Cashier/ERP.'),
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? AppColor.textSecondaryDark
                              : AppColor.textSecondaryLight,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(
            value: state.isOnline,
            activeThumbColor: AppColor.primary,
            activeTrackColor: AppColor.primary.withValues(alpha: 0.4),
            onChanged: (v) => cubit.setIsOnline(v),
          ),
        ],
      ),
    );
  }

  Widget _buildHomepageBadgeSection(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSubCard : AppColor.lightSubCard,
        borderRadius: BorderRadius.circular(AppSizes.borderRadiusMd),
        border: Border.all(
          color: state.isBadgeEnabled
              ? const Color(0xFFF59E0B).withValues(alpha: 0.4)
              : (isDark ? AppColor.darkBorder : AppColor.lightBorder),
          width: state.isBadgeEnabled ? 1.2 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.stars_rounded,
                        color: Color(0xFFF59E0B),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isArabic ? 'شارة الصفحة الرئيسية' : 'Homepage Badge',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColor.textPrimaryDark
                                  : AppColor.textPrimaryLight,
                            ),
                          ),
                          Text(
                            isArabic
                                ? 'تفعيل شارة ترويجية (مثل: SALE / NEW / HOT DEAL) لعرض الصنف وتمييزه بالصفحة الرئيسية'
                                : 'Enable promotional badge (e.g. SALE / NEW / HOT DEAL) to feature product on homepage',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? AppColor.textSecondaryDark
                                  : AppColor.textSecondaryLight,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch(
                value: state.isBadgeEnabled,
                activeThumbColor: const Color(0xFFF59E0B),
                onChanged: (v) => cubit.setBadgeEnabled(v),
              ),
            ],
          ),
          if (state.isBadgeEnabled) ...[
            const SizedBox(height: AppSizes.md),
            const Divider(height: 1),
            const SizedBox(height: AppSizes.md),
            if (state.badgeId.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.stars_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'معاينة شارة المتجر: ${state.badgeId}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSizes.sm),
            ],
            BlocBuilder<BadgeCubit, BadgeState>(
              builder: (context, badgeState) {
                if (badgeState is BadgeLoading) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                }

                final badges = badgeState is BadgeLoaded
                    ? badgeState.badges
                    : <BadgeModel>[];

                if (badges.isEmpty) {
                  final defaultOptions = [
                    'SALE',
                    'NEW',
                    'POPULAR',
                    'HOT DEAL',
                    'LIMITED',
                  ];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'اختر نوع الباتش (أو أضف نوعاً جديداً في فايربيس):',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: defaultOptions.map((opt) {
                          final isSelected = state.badgeId.toUpperCase() == opt;
                          return ChoiceChip(
                            label: Text(
                              opt,
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isSelected ? Colors.white : null,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: const Color(0xFFF59E0B),
                            onSelected: (selected) {
                              if (selected) {
                                cubit.setBadgeId(opt);
                              }
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () {
                          BadgeFormDialog.show(
                            context,
                            onSave: (b) {
                              context.read<BadgeCubit>().addBadge(b);
                              cubit.setBadgeId(b.name);
                            },
                          );
                        },
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('إضافة نوع باتش مخصص إلى فايربيس'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xFFF59E0B),
                          padding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  );
                }

                if (state.badgeId.isEmpty && badges.isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    cubit.setBadgeId(badges.first.name);
                  });
                }

                final selectedValue =
                    badges.any(
                      (b) =>
                          b.name.toUpperCase() == state.badgeId.toUpperCase() ||
                          b.id == state.badgeId,
                    )
                    ? (badges
                          .firstWhere(
                            (b) =>
                                b.name.toUpperCase() ==
                                    state.badgeId.toUpperCase() ||
                                b.id == state.badgeId,
                          )
                          .name)
                    : (badges.isNotEmpty ? badges.first.name : null);

                return Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('badge_$selectedValue'),
                        isExpanded: true,
                        initialValue: selectedValue,
                        decoration: InputDecoration(
                          labelText: isArabic
                              ? 'نوع الشارة (SALE, NEW, POPULAR...) *'
                              : 'Badge Type (SALE, NEW, POPULAR...) *',
                          prefixIcon: const Icon(Icons.stars_rounded, size: 18),
                        ),
                        items: badges.map((b) {
                          return DropdownMenuItem<String>(
                            value: b.name,
                            child: Text(
                              b.nameAr.isNotEmpty
                                  ? '${b.name} (${b.nameAr})'
                                  : b.name,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            cubit.setBadgeId(val);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: AppSizes.sm),
                    IconButton(
                      icon: const Icon(
                        Icons.add_circle_outline_rounded,
                        size: 24,
                        color: Color(0xFFF59E0B),
                      ),
                      tooltip: 'إضافة نوع باتش جديد إلى فايربيس',
                      onPressed: () {
                        BadgeFormDialog.show(
                          context,
                          onSave: (b) {
                            context.read<BadgeCubit>().addBadge(b);
                            cubit.setBadgeId(b.name);
                          },
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.settings_outlined,
                        size: 22,
                        color: Color(0xFFF59E0B),
                      ),
                      tooltip: 'manage_badges'.tr,
                      onPressed: () => BadgesManagementDialog.show(context),
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
