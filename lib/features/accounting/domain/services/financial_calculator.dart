import '../../../../core/utils/money.dart';

/// Pure domain service for Weighted Average Cost (WAC) and inventory valuation.
class WacCostingService {
  const WacCostingService();

  /// Computes the updated Weighted Average Cost (in minor units) when new
  /// inventory is received from a supplier purchase invoice.
  ///
  /// Formula:
  /// `((existingQty * currentWac) + (receivedQty * purchaseUnitCost)) / (existingQty + receivedQty)`
  Money calculateNewWac({
    required int existingQty,
    required Money currentWac,
    required int receivedQty,
    required Money purchaseUnitCost,
  }) {
    if (receivedQty <= 0) return currentWac;
    final safeExistingQty = existingQty < 0 ? 0 : existingQty;
    final totalQty = safeExistingQty + receivedQty;
    if (totalQty <= 0) return purchaseUnitCost;

    final existingVal = currentWac.minorUnits * safeExistingQty;
    final incomingVal = purchaseUnitCost.minorUnits * receivedQty;
    final newWacMinor = ((existingVal + incomingVal) / totalQty).round();
    return Money(newWacMinor, currencyCode: purchaseUnitCost.currencyCode);
  }

  /// Computes total inventory asset value across valid sellable items.
  /// Quarantined / damaged items are excluded from sellable valuation.
  Money calculateInventoryValuation(
    List<({int sellableQty, Money unitCost, bool isQuarantined})> items, {
    String currencyCode = 'EGP',
  }) {
    var total = Money(0, currencyCode: currencyCode);
    for (final item in items) {
      if (item.isQuarantined || item.sellableQty <= 0) continue;
      total += item.unitCost.multiplyInt(item.sellableQty);
    }
    return total;
  }

  /// Computes stocktake variance quantity and financial impact.
  ({int varianceQty, Money varianceValue, String classification})
      calculateStocktakeVariance({
    required int systemQty,
    required int physicalQty,
    required Money unitCost,
  }) {
    final varianceQty = physicalQty - systemQty;
    final varianceValue = unitCost.multiplyInt(varianceQty);
    final String classification;
    if (varianceQty > 0) {
      classification = 'surplus';
    } else if (varianceQty < 0) {
      classification = 'shortage';
    } else {
      classification = 'matched';
    }
    return (
      varianceQty: varianceQty,
      varianceValue: varianceValue,
      classification: classification,
    );
  }
}

/// Immutable P&L financial snapshot computed with exact integer minor units.
class FinancialPnLSnapshot {
  final Money grossSales;
  final Money discounts;
  final Money salesReturns;
  final Money netSalesRevenue;
  final Money cogs;
  final Money grossProfit;
  final double grossProfitMarginPercent;
  final Money operatingExpenses;
  final Money gatewayFees;
  final Money damagedWriteOffLosses;
  final Money stocktakeLosses;
  final Money restockingFeeIncome;
  final Money netOperatingProfit;
  final Money netProfit;

  const FinancialPnLSnapshot({
    required this.grossSales,
    required this.discounts,
    required this.salesReturns,
    required this.netSalesRevenue,
    required this.cogs,
    required this.grossProfit,
    required this.grossProfitMarginPercent,
    required this.operatingExpenses,
    required this.gatewayFees,
    required this.damagedWriteOffLosses,
    required this.stocktakeLosses,
    required this.restockingFeeIncome,
    required this.netOperatingProfit,
    required this.netProfit,
  });
}

/// Pure, testable ERP Financial & Cost Accounting Engine.
///
/// Enforces strict separation between Revenue, COGS, Operating Expenses,
/// Gateway Fees, Inventory Losses, and Cash Flow.
class FinancialCalculator {
  const FinancialCalculator();

  /// Computes a full P&L statement using exact integer minor-unit arithmetic.
  FinancialPnLSnapshot computePnL({
    required Money grossSales,
    required Money discounts,
    required Money salesReturns,
    required Money cogs,
    required Money operatingExpenses,
    Money gatewayFees = Money.zero,
    Money damagedWriteOffLosses = Money.zero,
    Money stocktakeLosses = Money.zero,
    Money restockingFeeIncome = Money.zero,
  }) {
    final netSales = (grossSales - discounts - salesReturns)
        .clampMoney(Money(0, currencyCode: grossSales.currencyCode), grossSales);

    final grossProfit = netSales - cogs;
    final double marginPercent = netSales.minorUnits > 0
        ? (grossProfit.minorUnits / netSales.minorUnits) * 100.0
        : 0.0;

    final netOperatingProfit = grossProfit - operatingExpenses;
    final netProfit = netOperatingProfit -
        gatewayFees -
        damagedWriteOffLosses -
        stocktakeLosses +
        restockingFeeIncome;

    return FinancialPnLSnapshot(
      grossSales: grossSales,
      discounts: discounts,
      salesReturns: salesReturns,
      netSalesRevenue: netSales,
      cogs: cogs,
      grossProfit: grossProfit,
      grossProfitMarginPercent: marginPercent,
      operatingExpenses: operatingExpenses,
      gatewayFees: gatewayFees,
      damagedWriteOffLosses: damagedWriteOffLosses,
      stocktakeLosses: stocktakeLosses,
      restockingFeeIncome: restockingFeeIncome,
      netOperatingProfit: netOperatingProfit,
      netProfit: netProfit,
    );
  }

  /// Calculates payment gateway fee separately from sales revenue.
  Money calculateGatewayFee({
    required Money grossAmount,
    required double percentageRate,
    Money fixedFee = Money.zero,
  }) {
    if (grossAmount.isZero) return Money(0, currencyCode: grossAmount.currencyCode);
    return grossAmount.multiplyRate(percentageRate) + fixedFee;
  }
}
