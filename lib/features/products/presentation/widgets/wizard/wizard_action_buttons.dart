import 'package:flutter/material.dart';
import '../../../../../core/constant/app_colors.dart';
import '../../../../../core/constant/app_sizes.dart';
import '../../cubit/product_form_cubit.dart';

/// Bottom navigation & save action bar for the product creation wizard.
class WizardActionButtons extends StatelessWidget {
  final ProductFormState state;
  final ProductFormCubit cubit;

  const WizardActionButtons({
    super.key,
    required this.state,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isFirstStep = state.currentStep == 0;
    final isLastStep = state.currentStep == 3;

    final String nextLabel;
    switch (state.currentStep) {
      case 0:
        nextLabel = isArabic ? 'المتابعة إلى المواصفات' : 'Continue to Specs';
        break;
      case 1:
        nextLabel = isArabic
            ? 'الانتقال إلى المتغيرات'
            : 'Continue to Variations';
        break;
      case 2:
        nextLabel = isArabic ? 'مراجعة الصنف النهائي' : 'Review Product';
        break;
      case 3:
      default:
        nextLabel = isArabic ? 'حفظ المنتج' : 'Save Product';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 500;

          final prevButton = isFirstStep
              ? OutlinedButton(
                  onPressed: () => Navigator.maybePop(context),
                  child: Text(isArabic ? 'إلغاء' : 'Cancel'),
                )
              : OutlinedButton.icon(
                  onPressed: () => cubit.prevStep(),
                  icon: const Icon(Icons.arrow_back_rounded, size: 16),
                  label: Text(isArabic ? 'السابق' : 'Back'),
                );

          final stepPill = Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColor.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              isArabic
                  ? 'الخطوة ${state.currentStep + 1} من 4'
                  : 'Step ${state.currentStep + 1} of 4',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColor.primary,
              ),
            ),
          );

          final nextButton = !isLastStep
              ? ElevatedButton.icon(
                  onPressed: () {
                    if (state.currentStep == 1) {
                      cubit.advanceFromSpecsToMatrix();
                    } else {
                      cubit.nextStep();
                    }
                  },
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  label: Text(nextLabel),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.md,
                      vertical: 12,
                    ),
                  ),
                )
              : ElevatedButton.icon(
                  onPressed: state.isSubmitting
                      ? null
                      : () => cubit.saveProduct(),
                  icon: state.isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.cloud_upload_rounded, size: 18),
                  label: Text(
                    state.isSubmitting
                        ? (isArabic ? 'جاري الحفظ...' : 'Saving...')
                        : nextLabel,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColor.success,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.lg,
                      vertical: 14,
                    ),
                  ),
                );

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(child: stepPill),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: prevButton),
                    const SizedBox(width: 10),
                    Expanded(child: nextButton),
                  ],
                ),
              ],
            );
          }

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              prevButton,
              stepPill,
              nextButton,
            ],
          );
        },
      ),
    );
  }
}
