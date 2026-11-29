import 'package:flutter/material.dart';
import '../../../../../core/constant/app_colors.dart';
import '../../../../../core/constant/app_sizes.dart';
import '../../../../../core/helper/helper_fun.dart';
import '../../cubit/product_form_cubit.dart';

/// Breadcrumb-style progress header for the 4-step product creation wizard.
class WizardStepperHeader extends StatelessWidget {
  final int currentStep;
  final ProductFormCubit cubit;

  const WizardStepperHeader({
    super.key,
    required this.currentStep,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = HelperFun.isDarkMode(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final steps = [
      {
        'index': 0,
        'title': isArabic ? '١. نوع المنتج' : '1. Product Type',
        'subtitle': isArabic ? 'التصنيف الرئيسي' : 'Category Type',
        'icon': Icons.category_rounded,
      },
      {
        'index': 1,
        'title': isArabic ? '٢. المواصفات الديناميكية' : '2. Dynamic Specs',
        'subtitle': isArabic ? 'الخصائص والمواصفات' : 'Attributes & Specs',
        'icon': Icons.tune_rounded,
      },
      {
        'index': 2,
        'title': isArabic ? '٣. مصفوفة المتغيرات' : '3. Variations Matrix',
        'subtitle': isArabic ? 'الأسعار والمخزون' : 'Pricing & Inventory',
        'icon': Icons.hub_rounded,
      },
      {
        'index': 3,
        'title': isArabic ? '٤. المراجعة والحفظ' : '4. Review & Save',
        'subtitle': isArabic ? 'المعاينة والاعتماد' : 'Review & Confirm',
        'icon': Icons.check_circle_outline_rounded,
      },
    ];

    final progressValue = (currentStep + 1) / steps.length;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.md,
        vertical: AppSizes.sm + 2,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSubCard : AppColor.lightSubCard,
        borderRadius: BorderRadius.circular(AppSizes.borderRadiusMd),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
        ),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: progressValue,
              minHeight: 3,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.06),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColor.primary),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: steps.map((step) {
              final idx = step['index'] as int;
              final isCurrent = idx == currentStep;
              final isPassed = idx < currentStep;

              final Color stepColor = isCurrent
                  ? AppColor.primary
                  : (isPassed
                        ? AppColor.success
                        : (isDark
                              ? AppColor.textMutedDark
                              : AppColor.textMutedLight));

              return Expanded(
                child: InkWell(
                  onTap: () {
                    if (idx <= currentStep || idx == currentStep + 1) {
                      if (idx == 2 && currentStep == 1) {
                        cubit.advanceFromSpecsToMatrix();
                      } else {
                        cubit.setStep(idx);
                      }
                    }
                  },
                  borderRadius: BorderRadius.circular(AppSizes.borderRadiusSm),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      vertical: 6,
                      horizontal: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? AppColor.primary.withValues(alpha: 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(
                        AppSizes.borderRadiusSm,
                      ),
                      border: isCurrent
                          ? Border.all(
                              color: AppColor.primary.withValues(alpha: 0.35),
                            )
                          : null,
                    ),
                    child: Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isCurrent
                                ? AppColor.primary
                                : (isPassed
                                      ? AppColor.success.withValues(alpha: 0.2)
                                      : (isDark
                                            ? Colors.white
                                                  .withValues(alpha: 0.08)
                                            : Colors.black
                                                  .withValues(alpha: 0.05))),
                            boxShadow: isCurrent && !isDark
                                ? [
                                    BoxShadow(
                                      color: Colors.black
                                          .withValues(alpha: 0.04),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ]
                                : [],
                          ),
                          child: Center(
                            child: isPassed
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 14,
                                    color: AppColor.success,
                                  )
                                : (isCurrent
                                      ? Text(
                                          '${idx + 1}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11,
                                          ),
                                        )
                                      : Icon(
                                          step['icon'] as IconData,
                                          size: 13,
                                          color: stepColor,
                                        )),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                step['title'] as String,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isCurrent
                                      ? FontWeight.w800
                                      : (isPassed
                                            ? FontWeight.w700
                                            : FontWeight.w600),
                                  color: isCurrent
                                      ? AppColor.primary
                                      : (isPassed
                                            ? (isDark
                                                  ? Colors.white
                                                  : Colors.black87)
                                            : (isDark
                                                  ? AppColor.textMutedDark
                                                  : AppColor.textMutedLight)),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                step['subtitle'] as String,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  color: isDark
                                      ? AppColor.textMutedDark
                                      : AppColor.textMutedLight,
                                ),
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
