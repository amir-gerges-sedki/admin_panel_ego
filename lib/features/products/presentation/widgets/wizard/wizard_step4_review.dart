import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constant/app_colors.dart';
import '../../../../../core/constant/app_sizes.dart';
import '../../../../../core/formatters/formatters.dart';
import '../../../../../core/helper/helper_fun.dart';
import '../../../../badges/presentation/cubit/badge_cubit.dart';
import '../../../data/models/product_model.dart';
import '../../../domain/variation_matrix_engine.dart';
import '../../cubit/product_form_cubit.dart';

/// Step 4 of the product creation wizard: live card preview and inventory KPIs.
class WizardStep4Review extends StatelessWidget {
  final ProductFormState state;

  const WizardStep4Review({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final isDark = HelperFun.isDarkMode(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final color = state.categoryType.accentColor;

    double resolvedPrice = state.basePrice;
    double resolvedSalePrice = state.salePrice;
    if (state.variations.isNotEmpty) {
      final pricedVars = state.variations
          .where((v) => v.price > 0 || v.salePrice > 0)
          .toList();
      final pool = pricedVars.isNotEmpty ? pricedVars : state.variations;
      ProductVariationModel lowestVar = pool.first;
      double lowestEffective = VariationMatrixEngine.effectivePrice(lowestVar);
      for (final v in pool) {
        final eff = VariationMatrixEngine.effectivePrice(v);
        if (eff > 0 && (lowestEffective == 0 || eff < lowestEffective)) {
          lowestEffective = eff;
          lowestVar = v;
        }
      }
      if (lowestVar.salePrice > 0 && lowestVar.salePrice < lowestVar.price) {
        resolvedPrice = lowestVar.price;
        resolvedSalePrice = lowestVar.salePrice;
      } else {
        resolvedPrice = lowestVar.price > 0
            ? lowestVar.price
            : lowestVar.salePrice;
        resolvedSalePrice = 0.0;
      }
    }

    final hasDiscount =
        resolvedPrice > 0 &&
        resolvedSalePrice > 0 &&
        resolvedSalePrice < resolvedPrice;
    final discountPercent = hasDiscount
        ? ((resolvedPrice - resolvedSalePrice) / resolvedPrice * 100).round()
        : 0;
    final totalUnits = state.variations.isNotEmpty
        ? state.variations.fold(0, (s, v) => s + v.stock)
        : state.baseStock;
    final totalInventoryValue = state.variations.isNotEmpty
        ? state.variations.fold<double>(
            0.0,
            (s, v) => s + ((v.salePrice > 0 ? v.salePrice : v.price) * v.stock),
          )
        : (resolvedSalePrice > 0 ? resolvedSalePrice : resolvedPrice) *
              totalUnits;
    final totalInventoryCost = state.variations.isNotEmpty
        ? state.variations.fold<double>(
            0.0,
            (s, v) => s + (v.costPrice * v.stock),
          )
        : state.baseCostPrice * totalUnits;
    final totalInventoryProfit = totalInventoryValue - totalInventoryCost;
    final totalProfitMargin = totalInventoryValue > 0
        ? (totalInventoryProfit / totalInventoryValue * 100)
        : 0.0;

    return Column(
      key: const ValueKey('step_4_review'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSizes.md),
          decoration: BoxDecoration(
            color: isDark ? AppColor.darkCard : AppColor.lightCard,
            borderRadius: BorderRadius.circular(AppSizes.cardRadiusMd),
            border: Border.all(
              color: color.withValues(alpha: 0.35),
              width: 1.2,
            ),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.025),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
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
                        const Icon(
                          Icons.storefront_rounded,
                          size: 16,
                          color: AppColor.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            isArabic
                                ? 'معاينة كارت الصنف'
                                : 'Product Card Preview',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColor.textSecondaryDark
                                  : AppColor.textSecondaryLight,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.success.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isArabic ? 'معاينة حية' : 'Live Preview',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColor.success,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.md),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: state.thumbnail.isNotEmpty
                            ? Image.network(
                                state.thumbnail,
                                width: 100,
                                height: 100,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Container(
                                  width: 100,
                                  height: 100,
                                  color: isDark
                                      ? AppColor.darkSubCard
                                      : AppColor.lightSubCard,
                                  child: Icon(
                                    state.categoryType.icon,
                                    size: 40,
                                    color: color,
                                  ),
                                ),
                              )
                            : Container(
                                width: 100,
                                height: 100,
                                color: isDark
                                    ? AppColor.darkSubCard
                                    : AppColor.lightSubCard,
                                child: Icon(
                                  state.categoryType.icon,
                                  size: 40,
                                  color: color,
                                ),
                              ),
                      ),
                      if (state.isBadgeEnabled && state.badgeId.isNotEmpty)
                        Builder(
                          builder: (context) {
                            Color badgeColor = const Color(0xFFF59E0B);
                            try {
                              final badges =
                                  context.read<BadgeCubit>().currentBadges;
                              final match = badges
                                  .where(
                                    (b) =>
                                        b.id == state.badgeId ||
                                        b.name.toUpperCase() ==
                                            state.badgeId.toUpperCase(),
                                  )
                                  .firstOrNull;
                              if (match != null && match.colorHex.isNotEmpty) {
                                final clean = match.colorHex
                                    .replaceAll('#', '')
                                    .trim();
                                badgeColor = Color(
                                  int.parse('FF$clean', radix: 16),
                                );
                              }
                            } catch (_) {}
                            return Positioned(
                              top: 4,
                              left: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeColor,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  state.badgeId,
                                  style: const TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${isArabic ? state.categoryType.arabicName : state.categoryType.displayName} | ${state.brandName}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: color,
                                ),
                              ),
                            ),
                            if (state.liquidOrigin.isNotEmpty &&
                                state.categoryType ==
                                    ProductCategoryType.liquid)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF0EA5E9,
                                  ).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  state.liquidOrigin == 'Local'
                                      ? (isArabic ? '🇪🇬 محلي' : '🇪🇬 Local')
                                      : (isArabic
                                            ? '🌍 مستورد'
                                            : '🌍 Premium'),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0EA5E9),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          state.title.isNotEmpty &&
                                  !state.title.toLowerCase().contains(
                                    'untitled',
                                  )
                              ? state.title
                              : (state.categoryType ==
                                        ProductCategoryType.disposable
                                    ? (state.selectedFlavors.length == 1
                                          ? '${state.brandName} - ${state.selectedFlavors.first}'
                                          : '${state.brandName} (${state.categoryType.displayName})')
                                    : (state.categoryType ==
                                              ProductCategoryType.liquid
                                          ? '${state.brandName} (${state.categoryType.displayName})'
                                          : '${state.brandName} ${state.categoryType.displayName}')),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          state.description.isNotEmpty
                              ? state.description
                              : (isArabic
                                    ? 'لا يوجد وصف للمنتج'
                                    : 'No description provided'),
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? AppColor.textSecondaryDark
                                : AppColor.textSecondaryLight,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (state.variations.isNotEmpty)
                              Text(
                                isArabic ? 'يبدأ من ' : 'From ',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColor.primary,
                                ),
                              ),
                            Text(
                              AppFormatters.formatEGP(
                                resolvedSalePrice > 0
                                    ? resolvedSalePrice
                                    : resolvedPrice,
                              ),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColor.success,
                              ),
                            ),
                            if (hasDiscount) ...[
                              Text(
                                AppFormatters.formatEGP(resolvedPrice),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey,
                                  decoration: TextDecoration.lineThrough,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColor.error.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: Text(
                                  '-$discountPercent%',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppColor.error,
                                  ),
                                ),
                              ),
                            ],
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColor.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${state.variations.length} ${isArabic ? "متغير متاح" : "SKUs available"}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColor.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final card1 = _buildReviewMetricCard(
              context,
              title: isArabic ? 'يبدأ من (أقل سعر)' : 'Starts From (Min Price)',
              value: AppFormatters.formatEGP(
                resolvedSalePrice > 0 ? resolvedSalePrice : resolvedPrice,
              ),
              icon: Icons.monetization_on_outlined,
              color: AppColor.primary,
            );
            final card2 = _buildReviewMetricCard(
              context,
              title: isArabic ? 'عدد المتغيرات' : 'Variations Count',
              value:
                  '${state.variations.length} ${isArabic ? "متغير" : "variants"}',
              icon: Icons.hub_rounded,
              color: AppColor.success,
            );
            final card3 = _buildReviewMetricCard(
              context,
              title: isArabic ? 'المخزون الإجمالي' : 'Total Stock',
              value: '$totalUnits ${isArabic ? "قطعة" : "units"}',
              icon: Icons.inventory_2_rounded,
              color: AppColor.warning,
            );
            final card4 = _buildReviewMetricCard(
              context,
              title: isArabic ? 'القيمة التقديرية' : 'Estimated Value',
              value: AppFormatters.formatEGP(totalInventoryValue),
              icon: Icons.account_balance_wallet_rounded,
              color: const Color(0xFF8B5CF6),
            );
            final card5 = _buildReviewMetricCard(
              context,
              title: isArabic ? 'صافي الربح التقديري' : 'Projected Profit',
              value: totalInventoryCost > 0
                  ? '${AppFormatters.formatEGP(totalInventoryProfit)} (${totalProfitMargin.toStringAsFixed(0)}%)'
                  : AppFormatters.formatEGP(totalInventoryValue),
              icon: Icons.trending_up_rounded,
              color: const Color(0xFF10B981),
            );

            if (constraints.maxWidth < 720) {
              return Column(
                children: [
                  Row(
                    children: [
                      card1,
                      const SizedBox(width: AppSizes.sm),
                      card2,
                    ],
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Row(
                    children: [
                      card3,
                      const SizedBox(width: AppSizes.sm),
                      card4,
                    ],
                  ),
                  const SizedBox(height: AppSizes.sm),
                  Row(children: [card5]),
                ],
              );
            }

            return Row(
              children: [
                card1,
                const SizedBox(width: AppSizes.sm),
                card2,
                const SizedBox(width: AppSizes.sm),
                card3,
                const SizedBox(width: AppSizes.sm),
                card4,
                const SizedBox(width: AppSizes.sm),
                card5,
              ],
            );
          },
        ),
        const SizedBox(height: AppSizes.md),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isDark ? AppColor.darkSubCard : AppColor.lightSubCard,
            borderRadius: BorderRadius.circular(AppSizes.borderRadiusSm),
            border: Border.all(
              color: const Color(0xFF10B981).withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.cloud_done_rounded,
                size: 18,
                color: Color(0xFF10B981),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isArabic
                      ? 'جاهز للحفظ: سيتم حفظ بيانات الصنف والمواصفات ومصفوفة الـ SKUs في قاعدة البيانات: /Products/{id}'
                      : 'Ready to save: Product details, specs, and SKUs will be saved to: /Products/{id}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReviewMetricCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    final isDark = HelperFun.isDarkMode(context);

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSizes.sm + 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.12 : 0.06),
          borderRadius: BorderRadius.circular(AppSizes.borderRadiusSm),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark
                          ? AppColor.textSecondaryDark
                          : AppColor.textSecondaryLight,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: color,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
