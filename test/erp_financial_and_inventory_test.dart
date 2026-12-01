import 'package:admin_panel_ego/core/utils/money.dart';
import 'package:admin_panel_ego/features/accounting/domain/services/financial_calculator.dart';
import 'package:admin_panel_ego/features/dashboard/domain/calculators/order_analytics_calculator.dart';
import 'package:admin_panel_ego/features/orders/data/models/order_model.dart';
import 'package:admin_panel_ego/features/products/data/models/stock_movement_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const wacService = WacCostingService();
  const financialCalc = FinancialCalculator();
  const analyticsCalc = OrderAnalyticsCalculator();

  group('Money Integer Minor Units', () {
    test('avoids floating-point precision drift', () {
      final a = Money.fromMajor(0.10);
      final b = Money.fromMajor(0.20);
      expect((a + b).minorUnits, 30);
      expect((a + b).majorUnits, 0.30);
    });

    test('computes gateway fee separately with half-up rounding', () {
      final fee = financialCalc.calculateGatewayFee(
        grossAmount: Money.fromMajor(220),
        percentageRate: 0.025,
        fixedFee: Money.fromMajor(3),
      );
      expect(fee, Money.fromMajor(8.50));
    });
  });

  group('WAC Costing & Inventory Valuation', () {
    test('calculates Weighted Average Cost accurately on restock', () {
      // 10 units @ 100 EGP + 10 units @ 120 EGP = 20 units @ 110 EGP
      final newWac = wacService.calculateNewWac(
        existingQty: 10,
        currentWac: Money.fromMajor(100),
        receivedQty: 10,
        purchaseUnitCost: Money.fromMajor(120),
      );
      expect(newWac, Money.fromMajor(110));
    });

    test('excludes quarantined items from sellable inventory valuation', () {
      final totalValue = wacService.calculateInventoryValuation([
        (sellableQty: 50, unitCost: Money.fromMajor(100), isQuarantined: false),
        (sellableQty: 10, unitCost: Money.fromMajor(100), isQuarantined: true),
      ]);
      expect(totalValue, Money.fromMajor(5000));
    });
  });

  group('Stocktake Variance Calculations', () {
    test('classifies shortage (Mango ICE: 50 -> 46 @ 100 EGP = -400 EGP)', () {
      final res = wacService.calculateStocktakeVariance(
        systemQty: 50,
        physicalQty: 46,
        unitCost: Money.fromMajor(100),
      );
      expect(res.varianceQty, -4);
      expect(res.varianceValue, Money.fromMajor(-400));
      expect(res.classification, 'shortage');
    });

    test('classifies surplus and matched counts', () {
      final surplus = wacService.calculateStocktakeVariance(
        systemQty: 20,
        physicalQty: 23,
        unitCost: Money.fromMajor(50),
      );
      expect(surplus.varianceQty, 3);
      expect(surplus.varianceValue, Money.fromMajor(150));
      expect(surplus.classification, 'surplus');

      final matched = wacService.calculateStocktakeVariance(
        systemQty: 20,
        physicalQty: 20,
        unitCost: Money.fromMajor(50),
      );
      expect(matched.varianceQty, 0);
      expect(matched.classification, 'matched');
    });
  });

  group('P&L & Order Analytics Reconciliation', () {
    test(
      'computes Net Sales, Gross Profit, Net Operating Profit, and Net Profit',
      () {
        final pnl = financialCalc.computePnL(
          grossSales: Money.fromMajor(1000),
          discounts: Money.fromMajor(100),
          salesReturns: Money.fromMajor(200),
          cogs: Money.fromMajor(420),
          operatingExpenses: Money.fromMajor(150),
          gatewayFees: Money.fromMajor(10),
          damagedWriteOffLosses: Money.fromMajor(30),
          stocktakeLosses: Money.fromMajor(20),
          restockingFeeIncome: Money.fromMajor(20),
        );

        expect(pnl.netSalesRevenue, Money.fromMajor(700));
        expect(pnl.grossProfit, Money.fromMajor(280));
        expect(pnl.grossProfitMarginPercent, closeTo(40.0, 0.01));
        expect(pnl.netOperatingProfit, Money.fromMajor(130));
        expect(pnl.netProfit, Money.fromMajor(90));
      },
    );

    test('handles zero net sales safely without division by zero', () {
      final pnl = financialCalc.computePnL(
        grossSales: Money.fromMajor(220),
        discounts: Money.zero,
        salesReturns: Money.fromMajor(220),
        cogs: Money.zero,
        operatingExpenses: Money.zero,
      );
      expect(pnl.netSalesRevenue, Money.zero);
      expect(pnl.grossProfitMarginPercent, 0.0);
    });

    test(
      'retains restocking fee as profit on full return in OrderAnalyticsCalculator',
      () {
        final returnedOrder = OrderModel(
          id: 'POS-TEST-1',
          userId: 'pos_cashier',
          status: 'returned',
          orderDate: DateTime(2026, 11, 29, 12, 0),
          items: const [
            OrderItemModel(
              productId: 'p1',
              title: 'Liquid',
              price: 220,
              quantity: 1,
            ),
          ],
          paymentMethod: 'cash',
          paymentStatus: 'paid',
          shippingAddress: const ShippingAddressModel(
            name: 'Walk-in',
            phoneNumber: '',
            street: '',
            city: '',
          ),
          subTotal: 220,
          shippingCost: 0,
          totalAmount: 220,
          refundedAmount: 200,
          rawDocData: const {'source': 'pos', 'restockingFeeTotal': 20.0},
        );

        final result = analyticsCalc.calculate(orders: [returnedOrder]);
        expect(result.totalRevenue, 20.0);
        expect(result.totalCost, 0.0);
        expect(result.netProfit, 20.0);
      },
    );
  });

  group('Duplicate Return Prevention & Movement Types', () {
    test('prevents returning more units than originally sold', () {
      final order = OrderModel(
        id: 'POS-TEST-2',
        userId: 'pos_cashier',
        status: 'partially_returned',
        orderDate: DateTime(2026, 11, 29),
        items: const [
          OrderItemModel(
            productId: 'p1',
            title: 'Pod',
            price: 100,
            quantity: 3,
          ),
        ],
        paymentMethod: 'cash',
        shippingAddress: const ShippingAddressModel(
          name: 'Walk-in',
          phoneNumber: '',
          street: '',
          city: '',
        ),
        subTotal: 300,
        shippingCost: 0,
        totalAmount: 300,
        returnHistory: const [
          {
            'items': [
              {'productId': 'p1', 'title': 'Pod', 'quantity': 2},
            ],
          },
        ],
      );

      expect(order.alreadyReturnedQtyForItem(0), 2);
      expect(order.remainingReturnableQtyForItem(0), 1);
      expect(order.hasAnyReturnableItems, isTrue);
    });

    test('parses all ERP stock movement types accurately', () {
      expect(
        StockMovementType.fromString('pos_sale'),
        StockMovementType.posSale,
      );
      expect(
        StockMovementType.fromString('online_order'),
        StockMovementType.onlineOrder,
      );
      expect(
        StockMovementType.fromString('supplier_return'),
        StockMovementType.supplierReturn,
      );
      expect(
        StockMovementType.fromString('transfer_out'),
        StockMovementType.transferOut,
      );
      expect(
        StockMovementType.fromString('transfer_in'),
        StockMovementType.transferIn,
      );
      expect(
        StockMovementType.fromString('opening_stock'),
        StockMovementType.openingStock,
      );
      expect(
        StockMovementType.fromString('expired'),
        StockMovementType.expired,
      );
    });
  });
}
