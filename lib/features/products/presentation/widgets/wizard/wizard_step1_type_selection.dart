import 'package:flutter/material.dart';
import '../../../../../core/constant/app_colors.dart';
import '../../../../../core/constant/app_sizes.dart';
import '../../../../../core/helper/helper_fun.dart';
import '../../../data/models/product_model.dart';
import '../../cubit/product_form_cubit.dart';
import '../product_type_card.dart';

/// Step 1 of the product creation wizard: selects the product category type.
class WizardStep1TypeSelection extends StatelessWidget {
  final ProductFormState state;
  final ProductFormCubit cubit;

  const WizardStep1TypeSelection({
    super.key,
    required this.state,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = HelperFun.isDarkMode(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Column(
      key: const ValueKey('step_1_types'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSizes.md),
          decoration: BoxDecoration(
            color: isDark ? AppColor.darkSubCard : AppColor.lightSubCard,
            borderRadius: BorderRadius.circular(AppSizes.borderRadiusMd),
            border: Border.all(
              color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.touch_app_rounded,
                color: AppColor.primary,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic
                          ? 'اختر نوع المنتج للبدء'
                          : 'Select Product Category to Begin',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? AppColor.textPrimaryDark
                            : AppColor.textPrimaryLight,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isArabic
                          ? 'سيتم تخصيص شاشة المواصفات ومصفوفة المتغيرات بدقة وفقاً لنوع المنتج لتجنب أي حقول غير ضرورية'
                          : 'Specifications and variations matrix will adapt precisely to the selected product type.',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColor.textSecondaryDark
                            : AppColor.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.lg),
        LayoutBuilder(
          builder: (context, constraints) {
            final int crossAxisCount;
            final double childAspectRatio;

            if (constraints.maxWidth > 860) {
              crossAxisCount = 4;
              childAspectRatio = 2.4;
            } else if (constraints.maxWidth > 520) {
              crossAxisCount = 2;
              childAspectRatio = 3.2;
            } else {
              crossAxisCount = 1;
              childAspectRatio = 4.0;
            }

            return GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: AppSizes.sm + 4,
              mainAxisSpacing: AppSizes.sm + 4,
              childAspectRatio: childAspectRatio,
              children: ProductCategoryType.visibleTypes.map((type) {
                return ProductTypeCard(
                  type: type,
                  isSelected: state.categoryType == type,
                  onSelect: () => cubit.selectCategoryType(type),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
