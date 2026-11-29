import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constant/app_colors.dart';
import '../../../../core/constant/app_sizes.dart';
import '../../../../core/formatters/formatters.dart';
import '../../../../core/helper/helper_fun.dart';
import '../../data/models/dashboard_analytics_model.dart';
import '../cubit/dashboard_cubit.dart';

/// Displays ranked per-branch revenue, expenses, and net profit/loss comparison.
class BranchComparisonCard extends StatelessWidget {
  final DashboardAnalyticsModel analytics;

  const BranchComparisonCard({super.key, required this.analytics});

  @override
  Widget build(BuildContext context) {
    final branches = analytics.branchBreakdown;
    if (branches.isEmpty) return const SizedBox.shrink();

    final isDark = HelperFun.isDarkMode(context);

    return Container(
      padding: const EdgeInsets.all(AppSizes.lg),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkCard : AppColor.lightCard,
        borderRadius: BorderRadius.circular(AppSizes.cardRadiusLg),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF06B6D4).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppSizes.borderRadiusSm),
                ),
                child: const Icon(
                  Icons.store_mall_directory_rounded,
                  color: Color(0xFF06B6D4),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'مقارنة أداء الفروع (الأرباح والخسائر)',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'اضغط على أي فرع لعرض إحصائياته الكاملة في لوحة التحكم',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? AppColor.textSecondaryDark : AppColor.textSecondaryLight,
                      ),
                    ),
                  ],
                ),
              ),
              if (analytics.selectedBranchId != 'all')
                TextButton.icon(
                  onPressed: () => context.read<DashboardCubit>().changeBranch('all'),
                  icon: const Icon(Icons.clear_all_rounded, size: 16),
                  label: const Text('عرض كل الفروع', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          const SizedBox(height: AppSizes.md),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: branches.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final b = branches[index];
              final isSelected = analytics.selectedBranchId == b.branchId;
              final isLoss = b.netProfit < 0;
              final profitColor = isLoss ? AppColor.error : const Color(0xFF10B981);

              return InkWell(
                onTap: () => context.read<DashboardCubit>().changeBranch(
                      isSelected ? 'all' : b.branchId,
                    ),
                borderRadius: BorderRadius.circular(AppSizes.borderRadiusMd),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF06B6D4).withValues(alpha: 0.1)
                        : (isDark ? AppColor.darkSubCard : AppColor.lightSubCard),
                    borderRadius: BorderRadius.circular(AppSizes.borderRadiusMd),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF06B6D4)
                          : (isDark ? AppColor.darkBorder : AppColor.lightBorder),
                      width: isSelected ? 1.5 : 1.0,
                    ),
                  ),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 13,
                            backgroundColor: (index == 0 && !isLoss
                                    ? const Color(0xFF10B981)
                                    : (isLoss ? AppColor.error : AppColor.primary))
                                .withValues(alpha: 0.15),
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: index == 0 && !isLoss
                                    ? const Color(0xFF10B981)
                                    : (isLoss ? AppColor.error : AppColor.primary),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    b.branchName,
                                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                                  ),
                                  if (isLoss) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                      decoration: BoxDecoration(
                                        color: AppColor.error.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'خسارة',
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColor.error),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                '${b.ordersCount} طلب • ${b.isWarehouse ? "مخزن" : "فرع بيع"}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark ? AppColor.textSecondaryDark : AppColor.textSecondaryLight,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 18,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _metricCol('الإيراد', AppFormatters.formatEGP(b.revenue), isDark),
                          _metricCol('التكلفة', AppFormatters.formatEGP(b.cost), isDark),
                          _metricCol('المصاريف', AppFormatters.formatEGP(b.expenses), isDark),
                          _metricCol(
                            isLoss ? 'صافي الخسارة' : 'صافي الربح',
                            AppFormatters.formatEGP(b.netProfit),
                            isDark,
                            valueColor: profitColor,
                            isBold: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _metricCol(
    String label,
    String value,
    bool isDark, {
    Color? valueColor,
    bool isBold = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: isDark ? AppColor.textMutedDark : AppColor.textMutedLight,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 13 : 12,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            color: valueColor ?? (isDark ? AppColor.textPrimaryDark : AppColor.textPrimaryLight),
          ),
        ),
      ],
    );
  }
}
