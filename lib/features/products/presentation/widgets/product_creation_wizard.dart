import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../common/widgets/dialogs/unified_modal_sheet.dart';
import '../../../../core/constant/app_sizes.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/helper/helper_fun.dart';
import '../../../badges/data/repositories/badge_repository.dart';
import '../../../badges/presentation/cubit/badge_cubit.dart';
import '../../../badges/presentation/cubit/badge_state.dart';
import '../../../brands/data/repositories/brand_repository.dart';
import '../../../brands/presentation/cubit/brand_cubit.dart';
import '../../../settings/presentation/cubit/settings_cubit.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/product_repository.dart';
import '../cubit/product_cubit.dart';
import '../cubit/product_form_cubit.dart';
import 'dynamic_variation_matrix_view.dart';
import 'wizard/wizard_action_buttons.dart';
import 'wizard/wizard_step1_type_selection.dart';
import 'wizard/wizard_step2_dynamic_form.dart';
import 'wizard/wizard_step4_review.dart';
import 'wizard/wizard_stepper_header.dart';

/// Orchestrates the 4-step product creation & editing wizard.
class ProductCreationWizard extends StatelessWidget {
  final ProductModel? initialProduct;
  final ValueChanged<ProductModel>? onSave;

  const ProductCreationWizard({super.key, this.initialProduct, this.onSave});

  static void show(
    BuildContext context, {
    ProductModel? initialProduct,
    ValueChanged<ProductModel>? onSave,
  }) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    SettingsCubit? settingsCubit;
    try {
      settingsCubit = context.read<SettingsCubit>();
    } catch (_) {}

    UnifiedModalSheet.show(
      context: context,
      title: initialProduct == null
          ? (isArabic ? 'إضافة صنف جديد' : 'Add New Product')
          : (isArabic ? 'تعديل الصنف' : 'Edit Product'),
      subtitle: isArabic
          ? 'معالج متكامل لاختيار نوع المنتج، المواصفات الديناميكية، ومصفوفة المتغيرات'
          : 'Streamlined wizard for product category, dynamic specs, and variations matrix',
      icon: Icons.inventory_2_outlined,
      maxWidth: 1020,
      content: MultiBlocProvider(
        providers: [
          if (settingsCubit != null)
            BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<ProductFormCubit>(
            create: (ctx) {
              final ProductRepository repo =
                  sl.isRegistered<ProductRepository>()
                  ? sl<ProductRepository>()
                  : ProductRepositoryImpl();

              final cubit = ProductFormCubit(repo);

              if (initialProduct != null) {
                cubit.initForEditProduct(initialProduct);
              } else {
                cubit.initForNewProduct();
                final settingsState = settingsCubit?.state;
                final bool isOnlineStoreEnabled =
                    settingsState is SettingsLoaded
                    ? settingsState.settings.isOnlineStoreEnabled
                    : true;
                if (!isOnlineStoreEnabled) {
                  cubit.setIsOnline(false);
                }
              }
              return cubit;
            },
          ),
          BlocProvider<BrandCubit>.value(
            value: () {
              final cubit = sl.isRegistered<BrandCubit>()
                  ? sl<BrandCubit>()
                  : BrandCubit(
                      sl.isRegistered<BrandRepository>()
                          ? sl<BrandRepository>()
                          : BrandRepositoryImpl(),
                    );
              if (cubit.state is BrandInitial) {
                cubit.loadBrands();
              }
              return cubit;
            }(),
          ),
          BlocProvider<BadgeCubit>.value(
            value: () {
              final cubit = sl.isRegistered<BadgeCubit>()
                  ? sl<BadgeCubit>()
                  : BadgeCubit(
                      sl.isRegistered<BadgeRepository>()
                          ? sl<BadgeRepository>()
                          : BadgeRepositoryImpl(),
                    );
              if (cubit.state is BadgeInitial) {
                cubit.loadBadges();
              }
              return cubit;
            }(),
          ),
        ],
        child: ProductCreationWizard(
          initialProduct: initialProduct,
          onSave: onSave,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProductFormCubit, ProductFormState>(
      buildWhen: (previous, current) {
        if (previous.currentStep != current.currentStep) return true;
        if (previous.isSubmitting != current.isSubmitting) return true;
        if (previous.categoryType != current.categoryType) return true;
        if (current.currentStep != 2) return true;
        return false;
      },
      listener: (context, state) {
        if (state.isSuccess) {
          final product = context.read<ProductFormCubit>().buildProductModel();
          if (onSave != null) {
            onSave!(product);
          } else {
            context.read<ProductCubit>().loadProducts();
            if (sl.isRegistered<BrandCubit>()) {
              sl<BrandCubit>().loadBrands();
            }
          }
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
          HelperFun.successSnackbar(
            'تم حفظ الصنف بنجاح',
            'تم حفظ "${product.displayTitle}" في كتالوج المتجر وقاعدة البيانات.',
          );
        }
        if (state.errorMessage != null) {
          HelperFun.errorSnackbar(
            title: 'خطأ أثناء الحفظ',
            message: state.errorMessage!,
          );
        }
      },
      builder: (context, state) {
        final cubit = context.read<ProductFormCubit>();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WizardStepperHeader(currentStep: state.currentStep, cubit: cubit),
            const SizedBox(height: AppSizes.md),
            _buildCurrentStepView(state, cubit),
            const SizedBox(height: AppSizes.lg),
            WizardActionButtons(state: state, cubit: cubit),
          ],
        );
      },
    );
  }

  Widget _buildCurrentStepView(
    ProductFormState state,
    ProductFormCubit cubit,
  ) {
    switch (state.currentStep) {
      case 0:
        return WizardStep1TypeSelection(state: state, cubit: cubit);
      case 1:
        return WizardStep2DynamicForm(state: state, cubit: cubit);
      case 2:
        return const DynamicVariationMatrixView(key: ValueKey('step_3_matrix'));
      case 3:
        return WizardStep4Review(state: state);
      default:
        return const SizedBox.shrink();
    }
  }
}
