import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../common/widgets/image_picker/dual_image_picker_field.dart';
import '../../../../../core/constant/app_colors.dart';
import '../../../../../core/constant/app_sizes.dart';
import '../../../../../core/helper/helper_fun.dart';
import '../../../../brands/presentation/cubit/brand_cubit.dart';
import '../../../../brands/presentation/widgets/brand_form_dialog.dart';
import '../../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../data/models/product_model.dart';
import '../../cubit/product_form_cubit.dart';
import '../dynamic_type_forms.dart';
import 'wizard_marketing_card.dart';

/// Step 2 of the product creation wizard: identity, media, optional online
/// marketing settings, and category-specific dynamic form fields.
class WizardStep2DynamicForm extends StatelessWidget {
  final ProductFormState state;
  final ProductFormCubit cubit;

  const WizardStep2DynamicForm({
    super.key,
    required this.state,
    required this.cubit,
  });

  bool _isOnlineStoreEnabled(BuildContext context) {
    try {
      final settingsState = context.watch<SettingsCubit>().state;
      if (settingsState is SettingsLoaded) {
        return settingsState.settings.isOnlineStoreEnabled;
      }
    } catch (_) {}
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = HelperFun.isDarkMode(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return BlocBuilder<ProductFormCubit, ProductFormState>(
      builder: (context, formState) {
        return BlocBuilder<BrandCubit, BrandState>(
          key: const ValueKey('step_2_specs'),
          builder: (context, brandState) {
            final List<String> brandsList = [];

            if (brandState is BrandLoaded) {
              for (final b in brandState.brands) {
                final name = b.name.trim();
                if (name.isNotEmpty && !brandsList.contains(name)) {
                  brandsList.add(name);
                }
              }
            }
            if (brandState is BrandInitial) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                context.read<BrandCubit>().loadBrands();
              });
            }

            if (formState.brandName.isEmpty && brandsList.isNotEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                final firstBrand =
                    (brandState is BrandLoaded && brandState.brands.isNotEmpty)
                    ? brandState.brands.first
                    : null;
                cubit.updateBasicInfo(
                  brandId: firstBrand?.id ?? '',
                  brandName: firstBrand?.name ?? brandsList.first,
                );
              });
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCategoryBanner(context, formState, isDark, isArabic),
                const SizedBox(height: AppSizes.md),
                _buildIdentityCard(
                  context,
                  formState,
                  isDark,
                  brandState,
                  brandsList,
                ),
                const SizedBox(height: AppSizes.md),
                _buildMediaCard(context, formState, isDark),
                const SizedBox(height: AppSizes.md),
                if (_isOnlineStoreEnabled(context)) ...[
                  WizardMarketingCard(
                    state: formState,
                    cubit: cubit,
                    isDark: isDark,
                  ),
                  const SizedBox(height: AppSizes.lg),
                ] else
                  const SizedBox(height: AppSizes.sm),
                const Divider(height: 1),
                const SizedBox(height: AppSizes.lg),
                const DynamicTypeFormSection(),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildCategoryBanner(
    BuildContext context,
    ProductFormState formState,
    bool isDark,
    bool isArabic,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.md,
        vertical: AppSizes.sm + 2,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            formState.categoryType.accentColor.withValues(
              alpha: isDark ? 0.16 : 0.08,
            ),
            formState.categoryType.accentColor.withValues(
              alpha: isDark ? 0.04 : 0.01,
            ),
          ],
        ),
        borderRadius: BorderRadius.circular(AppSizes.borderRadiusMd),
        border: Border.all(
          color: formState.categoryType.accentColor.withValues(alpha: 0.25),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 560;

          final infoWidget = Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: state.categoryType.accentColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: state.categoryType.accentColor.withValues(
                      alpha: 0.35,
                    ),
                  ),
                ),
                child: Icon(
                  formState.categoryType.icon,
                  color: formState.categoryType.accentColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            isArabic
                                ? 'المواصفات الأساسية للصنف: ${formState.categoryType.arabicName}'
                                : 'Core Specs: ${formState.categoryType.displayName}',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? AppColor.textPrimaryDark
                                  : AppColor.textPrimaryLight,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: formState.categoryType.accentColor
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            formState.categoryType.displayName,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: formState.categoryType.accentColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formState.categoryType.description,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? AppColor.textMutedDark
                            : AppColor.textMutedLight,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          );

          final actionButton = OutlinedButton.icon(
            onPressed: () => cubit.setStep(0),
            icon: const Icon(Icons.swap_horiz_rounded, size: 16),
            label: Text(
              isArabic ? 'تغيير نوع المنتج' : 'Change Product Type',
              style: const TextStyle(fontSize: 12),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: formState.categoryType.accentColor,
              side: BorderSide(
                color: formState.categoryType.accentColor.withValues(
                  alpha: 0.4,
                ),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
            ),
          );

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                infoWidget,
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: actionButton,
                ),
              ],
            );
          }

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: infoWidget),
              const SizedBox(width: 12),
              actionButton,
            ],
          );
        },
      ),
    );
  }

  Widget _buildOriginButton({
    required BuildContext context,
    required String title,
    required String emoji,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = HelperFun.isDarkMode(context);
    const activeColor = Color(0xFF0EA5E9);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.borderRadiusSm),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor
              : (isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : Colors.black.withValues(alpha: 0.03)),
          borderRadius: BorderRadius.circular(AppSizes.borderRadiusSm),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF38BDF8)
                : (isDark ? AppColor.darkBorder : AppColor.lightBorder),
            width: isSelected ? 1.6 : 1.0,
          ),
          boxShadow: isSelected && !isDark
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected
                      ? Colors.white
                      : (isDark
                            ? AppColor.textSecondaryDark
                            : AppColor.textSecondaryLight),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 13,
              color: isSelected
                  ? Colors.white
                  : (isDark
                        ? Colors.white.withValues(alpha: 0.3)
                        : Colors.black.withValues(alpha: 0.25)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIdentityCard(
    BuildContext context,
    ProductFormState formState,
    bool isDark,
    BrandState brandState,
    List<String> brandsList,
  ) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSubCard : AppColor.lightSubCard,
        borderRadius: BorderRadius.circular(AppSizes.borderRadiusMd),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildCardHeader(
            title: isArabic
                ? 'هوية الصنف والماركة المصنعة'
                : 'Product Identity & Brand',
            icon: Icons.badge_outlined,
            color: AppColor.primary,
          ),
          const SizedBox(height: AppSizes.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final isStacked = constraints.maxWidth < 620;

              final titleWidget =
                  formState.categoryType == ProductCategoryType.liquid
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppColor.darkCard : AppColor.lightCard,
                        borderRadius: BorderRadius.circular(
                          AppSizes.borderRadiusSm,
                        ),
                        border: Border.all(
                          color: const Color(0xFF0EA5E9).withValues(
                            alpha: 0.35,
                          ),
                        ),
                      ),
                      child: LayoutBuilder(
                        builder: (context, originConstraints) {
                          final isNarrow = originConstraints.maxWidth < 410;

                          final label = Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.water_drop_rounded,
                                size: 18,
                                color: Color(0xFF0EA5E9),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isArabic ? 'مصدر الليكويد:' : 'Liquid Origin:',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          );

                          final buttons = Row(
                            mainAxisSize: isNarrow
                                ? MainAxisSize.max
                                : MainAxisSize.min,
                            children: [
                              isNarrow
                                  ? Expanded(
                                      child: _buildOriginButton(
                                        context: context,
                                        title: isArabic
                                            ? 'سائل محلي'
                                            : 'Local Liquid',
                                        emoji: '🇪🇬',
                                        isSelected:
                                            formState.liquidOrigin == 'Local',
                                        onTap: () =>
                                            cubit.setLiquidOrigin('Local'),
                                      ),
                                    )
                                  : _buildOriginButton(
                                      context: context,
                                      title: isArabic
                                          ? 'سائل محلي'
                                          : 'Local Liquid',
                                      emoji: '🇪🇬',
                                      isSelected:
                                          formState.liquidOrigin == 'Local',
                                      onTap: () =>
                                          cubit.setLiquidOrigin('Local'),
                                    ),
                              const SizedBox(width: 6),
                              isNarrow
                                  ? Expanded(
                                      child: _buildOriginButton(
                                        context: context,
                                        title: isArabic
                                            ? 'مستورد بريميوم'
                                            : 'Premium Liquid',
                                        emoji: '🌍',
                                        isSelected:
                                            formState.liquidOrigin == 'Premium',
                                        onTap: () =>
                                            cubit.setLiquidOrigin('Premium'),
                                      ),
                                    )
                                  : _buildOriginButton(
                                      context: context,
                                      title: isArabic
                                          ? 'مستورد بريميوم'
                                          : 'Premium Liquid',
                                      emoji: '🌍',
                                      isSelected:
                                          formState.liquidOrigin == 'Premium',
                                      onTap: () =>
                                          cubit.setLiquidOrigin('Premium'),
                                    ),
                            ],
                          );

                          if (isNarrow) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                label,
                                const SizedBox(height: 6),
                                buttons,
                              ],
                            );
                          }

                          return Row(
                            children: [
                              label,
                              const Spacer(),
                              buttons,
                            ],
                          );
                        },
                      ),
                    )
                  : formState.categoryType == ProductCategoryType.disposable
                  ? Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppColor.darkCard : AppColor.lightCard,
                        borderRadius: BorderRadius.circular(
                          AppSizes.borderRadiusSm,
                        ),
                        border: Border.all(
                          color: const Color(0xFFF59E0B).withValues(
                            alpha: 0.35,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.cloud_queue_rounded,
                            size: 20,
                            color: Color(0xFFF59E0B),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  isArabic
                                      ? 'سحبة جاهزة (Disposable Vape)'
                                      : 'Disposable Vape',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  isArabic
                                      ? 'يُحدد الاسم تلقائياً في المتجر من النكهة والماركة'
                                      : 'Title auto-resolved from Flavor & Brand in storefront',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: isDark
                                        ? AppColor.textSecondaryDark
                                        : AppColor.textSecondaryLight,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  : TextFormField(
                      initialValue: formState.title,
                      decoration: InputDecoration(
                        labelText: isArabic
                            ? 'اسم الصنف / العنوان *'
                            : 'Product Title *',
                        hintText: isArabic
                            ? 'مثال: Pod Kit / Box Mod / Coil'
                            : 'e.g. Pod Kit / Box Mod / Coil',
                        prefixIcon: const Icon(
                          Icons.label_outline_rounded,
                          size: 18,
                        ),
                      ),
                      onChanged: (v) => cubit.updateBasicInfo(title: v),
                    );

              final brandWidget = Row(
                children: [
                  Expanded(
                    child: brandState is BrandLoading
                        ? Container(
                            height: 48,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColor.darkCard
                                  : AppColor.lightCard,
                              borderRadius: BorderRadius.circular(
                                AppSizes.borderRadiusSm,
                              ),
                              border: Border.all(
                                color: isDark
                                    ? AppColor.darkBorder
                                    : AppColor.lightBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  isArabic
                                      ? 'جاري جلب قائمة الماركات...'
                                      : 'Loading brands...',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          )
                        : (brandsList.isEmpty
                              ? TextFormField(
                                  initialValue: formState.brandName,
                                  decoration: InputDecoration(
                                    labelText: isArabic
                                        ? 'الماركة المصنعة *'
                                        : 'Brand Name *',
                                    hintText: isArabic
                                        ? 'اكتب اسم الماركة...'
                                        : 'Enter brand name...',
                                    prefixIcon: const Icon(
                                      Icons.business_rounded,
                                      size: 18,
                                    ),
                                  ),
                                  onChanged: (val) =>
                                      cubit.updateBasicInfo(brandName: val),
                                )
                              : DropdownButtonFormField<String>(
                                  key: ValueKey(
                                    'brand_${brandsList.contains(formState.brandName) ? formState.brandName : (brandsList.isNotEmpty ? brandsList.first : "")}',
                                  ),
                                  isExpanded: true,
                                  initialValue:
                                      brandsList.contains(formState.brandName)
                                      ? formState.brandName
                                      : (brandsList.isNotEmpty
                                            ? brandsList.first
                                            : null),
                                  decoration: InputDecoration(
                                    labelText: isArabic
                                        ? 'الماركة المصنعة *'
                                        : 'Brand Name *',
                                    prefixIcon: const Icon(
                                      Icons.business_rounded,
                                      size: 18,
                                    ),
                                  ),
                                  items: brandsList
                                      .map(
                                        (b) => DropdownMenuItem(
                                          value: b,
                                          child: Text(
                                            b,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      final matched =
                                          (brandState is BrandLoaded)
                                          ? brandState.brands
                                                .where((b) => b.name == val)
                                                .firstOrNull
                                          : null;
                                      cubit.updateBasicInfo(
                                        brandId: matched?.id ?? '',
                                        brandName: val,
                                      );
                                    }
                                  },
                                )),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(
                      Icons.add_business_rounded,
                      size: 22,
                      color: AppColor.primary,
                    ),
                    tooltip: isArabic ? 'إضافة ماركة جديدة' : 'Add New Brand',
                    onPressed: () {
                      BrandFormDialog.show(
                        context,
                        onSave: (brand) {
                          context.read<BrandCubit>().addBrand(brand);
                          cubit.updateBasicInfo(
                            brandId: brand.id,
                            brandName: brand.name,
                          );
                        },
                      );
                    },
                  ),
                ],
              );

              if (isStacked) {
                return Column(
                  children: [
                    titleWidget,
                    const SizedBox(height: AppSizes.md),
                    brandWidget,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(flex: 6, child: titleWidget),
                  const SizedBox(width: AppSizes.md),
                  Expanded(flex: 4, child: brandWidget),
                ],
              );
            },
          ),
          const SizedBox(height: AppSizes.md),
          TextFormField(
            initialValue: formState.description,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: isArabic
                  ? 'وصف المنتج ومميزاته'
                  : 'Product Description',
              hintText: isArabic
                  ? 'اكتب مواصفات وتفاصيل الفيب ومحتويات العلبة...'
                  : 'Enter vape specifications, details, and box contents...',
              prefixIcon: const Icon(Icons.notes_rounded, size: 18),
            ),
            onChanged: (v) => cubit.updateBasicInfo(description: v),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaCard(
    BuildContext context,
    ProductFormState formState,
    bool isDark,
  ) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Container(
      padding: const EdgeInsets.all(AppSizes.md),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSubCard : AppColor.lightSubCard,
        borderRadius: BorderRadius.circular(AppSizes.borderRadiusMd),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DualImagePickerField(
            initialUrl: formState.thumbnail,
            label: isArabic ? 'الصورة الرئيسية للمنتج' : 'Main Product Image',
            storageFolder: 'products',
            customFileName: formState.title.trim().isNotEmpty
                ? 'prod_${formState.title.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_')}'
                : null,
            onImageChanged: (url) {
              cubit.updateBasicInfo(thumbnail: url);
            },
          ),
          if (formState.variations.any((v) => v.image.isNotEmpty)) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  isArabic
                      ? 'اختر من صور المتغيرات:'
                      : 'Pick from variations:',
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
                ...formState.variations
                    .where((v) => v.image.isNotEmpty)
                    .map(
                      (v) => InkWell(
                        onTap: () => cubit.setThumbnail(v.image),
                        borderRadius: BorderRadius.circular(4),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColor.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: AppColor.primary.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            v.sku,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColor.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCardHeader({
    required String title,
    required IconData icon,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
