import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/services/fcm_push_service.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../../core/services/inventory_stock_manager.dart';
import '../../../customers/domain/services/loyalty_service.dart';
import '../models/order_model.dart';

abstract class OrderRemoteDataSource {
  Future<List<OrderModel>> getOrders();
  Stream<List<OrderModel>> getOrdersStream();
  Future<void> updateOrderStatus(String orderId, String newStatus);
  Future<void> assignOrderBranch({
    required String orderId,
    required String newBranchId,
    required String newBranchName,
  });
  Future<void> processOrderReturn({
    required String orderId,
    required List<Map<String, dynamic>> itemsToReturn,
    required double refundAmount,
    required String reason,
    required bool restockInventory,
    required bool isFullReturn,
    String? performedBy,
  });
}

class OrderRemoteDataSourceImpl implements OrderRemoteDataSource {
  final FirebaseFirestore _firestore;

  OrderRemoteDataSourceImpl({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseService.firestore;

  CollectionReference<Map<String, dynamic>> get _ordersCollection =>
      FirebaseService.ordersCollection;

  @override
  Future<List<OrderModel>> getOrders() async {
    try {
      final snap = await _ordersCollection.get();
      final List<OrderModel> orders = [];

      for (final doc in snap.docs) {
        final data = doc.data();
        data['id'] = doc.id;
        data['_docId'] = doc.id;
        orders.add(OrderModel.fromJson(data));
      }

      orders.sort((a, b) => b.orderDate.compareTo(a.orderDate));
      return orders;
    } catch (e) {
      debugPrint('Firestore Orders fetch error: $e');
      return [];
    }
  }

  @override
  Stream<List<OrderModel>> getOrdersStream() {
    return _ordersCollection.snapshots().map((snapshot) {
      final List<OrderModel> orders = [];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        data['id'] = doc.id;
        data['_docId'] = doc.id;
        orders.add(OrderModel.fromJson(data));
      }
      orders.sort((a, b) => b.orderDate.compareTo(a.orderDate));
      return orders;
    }).handleError((error) {
      debugPrint('Orders Stream error: $error');
      return <OrderModel>[];
    });
  }

  @override
  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    try {
      final cleanId = orderId.replaceAll('#', '').trim();
      final idVariants = [orderId, cleanId, '#$cleanId'];
      final notifTitle = 'تحديث حالة الطلب #$cleanId';
      final notifBody = _getStatusNotificationBody(newStatus, cleanId);
      final notifId = 'NOTIF_ORDER_$cleanId';
      final nowIso = DateTime.now().toIso8601String();

      DocumentSnapshot<Map<String, dynamic>>? matchedDoc;
      String? targetUserId;

      // 1. Try finding the document in 'Orders' collection by direct ID
      for (final idVar in idVariants) {
        try {
          final docSnap = await _ordersCollection.doc(idVar).get();
          if (docSnap.exists) {
            matchedDoc = docSnap;
            break;
          }
        } catch (_) {}
      }

      // 2. Query 'Orders' collection by 'orderId' or 'id' field if not matched by doc ID
      if (matchedDoc == null) {
        try {
          final querySnap = await _ordersCollection
              .where('orderId', whereIn: idVariants)
              .limit(1)
              .get();
          if (querySnap.docs.isNotEmpty) {
            matchedDoc = querySnap.docs.first;
          }
        } catch (_) {}
      }

      if (matchedDoc == null) {
        try {
          final querySnap = await _ordersCollection
              .where('id', whereIn: idVariants)
              .limit(1)
              .get();
          if (querySnap.docs.isNotEmpty) {
            matchedDoc = querySnap.docs.first;
          }
        } catch (_) {}
      }

      // 3. Update the matched order document in Firestore & adjust stock dynamically
      if (matchedDoc != null && matchedDoc.exists) {
        final orderData = matchedDoc.data() ?? {};
        targetUserId = orderData['userId']?.toString() ??
            orderData['customerId']?.toString() ??
            orderData['shippingAddress']?['userId']?.toString();

        final rawItems = (orderData['items'] is List && (orderData['items'] as List).isNotEmpty)
            ? (orderData['items'] as List)
            : [];

        final prevStatus = (orderData['status'] ?? 'pending').toString().toLowerCase().trim();
        final targetStatus = newStatus.toLowerCase().trim();
        final isCancelledTarget = targetStatus == 'cancelled' || targetStatus == 'canceled' || targetStatus == 'rejected' || targetStatus == 'returned';
        final isCancelledPrev = prevStatus == 'cancelled' || prevStatus == 'canceled' || prevStatus == 'rejected' || prevStatus == 'returned';
        final bool currentlyDeducted = orderData['stockDeducted'] != false;

        bool newStockDeducted = currentlyDeducted;

        final orderBranchId = orderData['branchId']?.toString() ?? 'main_branch';

        // If transitioning TO cancelled -> Restock
        if (isCancelledTarget && currentlyDeducted) {
          if (rawItems.isNotEmpty) {
            await _adjustStockForItems(rawItems, isRestock: true, branchId: orderBranchId);
          }
          newStockDeducted = false;
        }
        // If transitioning FROM cancelled back to active -> Deduct stock again
        else if (isCancelledPrev && !isCancelledTarget && !currentlyDeducted) {
          if (rawItems.isNotEmpty) {
            await _adjustStockForItems(rawItems, isRestock: false, branchId: orderBranchId);
          }
          newStockDeducted = true;
        }

        debugPrint(
          '✅ Updating Order doc ${matchedDoc.id} with status: $newStatus (stockDeducted: $newStockDeducted)',
        );
        final statusUpdatePayload = <String, dynamic>{
          'status': targetStatus,
          'stockDeducted': newStockDeducted,
          'isRead': false,
          'updatedAt': nowIso,
        };

        // Loyalty points lifecycle:
        // - Award points ONLY when order becomes 'delivered' (if not already awarded)
        // - Revoke awarded points if order is cancelled/returned after being delivered
        if (targetUserId != null &&
            targetUserId.isNotEmpty &&
            targetUserId != 'guest') {
          if (targetStatus == 'delivered' &&
              orderData['loyaltyPointsAwarded'] != true) {
            final totalAmt =
                (orderData['totalAmount'] as num?)?.toDouble() ??
                (orderData['totalPrice'] as num?)?.toDouble() ??
                0.0;
            final refundedAmt =
                (orderData['refundedAmount'] as num?)?.toDouble() ?? 0.0;
            final netOrderAmt = (totalAmt - refundedAmt).clamp(0.0, totalAmt);
            final earnedPts = LoyaltyService.calculateEarnedPoints(netOrderAmt);
            if (earnedPts > 0) {
              await _adjustUserLoyaltyPoints(targetUserId, earnedPts);
              statusUpdatePayload['loyaltyPointsEarned'] = earnedPts;
              statusUpdatePayload['loyaltyPointsAwarded'] = true;
            }
          } else if (isCancelledTarget) {
            if (orderData['loyaltyPointsAwarded'] == true) {
              final ptsToRevoke =
                  (orderData['loyaltyPointsEarned'] as num?)?.toInt() ?? 0;
              if (ptsToRevoke > 0) {
                await _adjustUserLoyaltyPoints(targetUserId, -ptsToRevoke);
              }
              statusUpdatePayload['loyaltyPointsAwarded'] = false;
              statusUpdatePayload['loyaltyPointsEarned'] = 0;
            }
            // Refund redeemed loyalty points if the order is cancelled/returned
            if (orderData['loyaltyPointsDeducted'] == true &&
                orderData['loyaltyPointsRefunded'] != true) {
              final redeemedPts =
                  (orderData['pointsRedeemed'] as num?)?.toInt() ??
                  (orderData['extraFields']?['pointsRedeemed'] as num?)?.toInt() ??
                  0;
              if (redeemedPts > 0) {
                await _adjustUserLoyaltyPoints(targetUserId, redeemedPts);
                statusUpdatePayload['loyaltyPointsRefunded'] = true;
              }
            }
          }
        }

        await matchedDoc.reference.update(statusUpdatePayload);
      } else {
        debugPrint(
          '⚠️ Warning: Order $orderId was not found in Firestore to update',
        );
      }

      // 4. Send Push Notification ONLY to the customer (Device Token & User Topic)
      _dispatchCustomerPush(
        targetUserId: targetUserId,
        title: notifTitle,
        body: notifBody,
        orderId: cleanId,
        newStatus: newStatus,
        notifId: notifId,
      );
    } catch (e) {
      debugPrint('Update Order Status Error: $e');
      rethrow;
    }
  }

  void _dispatchCustomerPush({
    String? targetUserId,
    required String title,
    required String body,
    required String orderId,
    required String newStatus,
    required String notifId,
  }) async {
    try {
      if (targetUserId == null || targetUserId.isEmpty) {
        debugPrint('⚠️ Target customer userId is missing for order #$orderId');
        return;
      }

      final List<String> customerTokens = [];
      final extraData = {
        'orderId': orderId,
        'status': newStatus.toLowerCase(),
        'type': 'order_status_update',
        'targetRoute': '/orders',
        'targetScreen': '/orders/$orderId',
      };

      // Retrieve customer's device tokens from canonical 'Users' collection
      try {
        final userDoc = await FirebaseService.usersCollection
            .doc(targetUserId)
            .get();
        if (userDoc.exists) {
          final data = userDoc.data() ?? {};
          final token = data['fcmToken']?.toString().trim();
          if (token != null && token.isNotEmpty) {
            customerTokens.add(token);
          }
        }
      } catch (e) {
        debugPrint('Error fetching customer FCM token from Users: $e');
      }

      // Send push notification to customer device
      if (customerTokens.isNotEmpty) {
        final uniqueTokens = customerTokens.toSet().toList();
        await FcmPushService.sendSingleTokenPush(
          deviceToken: uniqueTokens.first,
          title: title,
          body: body,
          type: 'order_status_update',
          targetScreen: '/orders/$orderId',
          broadcastId: notifId,
          extraData: extraData,
        );
      } else {
        // Fallback to customer's personal topic if token is missing
        await FcmPushService.sendTopicPush(
          topic: 'user_$targetUserId',
          title: title,
          body: body,
          type: 'order_status_update',
          targetScreen: '/orders/$orderId',
          broadcastId: notifId,
          extraData: extraData,
        );
      }
    } catch (e) {
      debugPrint('FCM customer push dispatch error: $e');
    }
  }

  String _getStatusNotificationBody(String status, String orderId) {
    switch (status.toLowerCase()) {
      case 'processing':
        return 'طلبك قيد التجهيز والتعبئة الآن من متجر EGO Store.';
      case 'shipped':
        return 'تم شحن طلبك بنجاح وهو في طريقه إليك مع مندوب الشحن!';
      case 'delivered':
        return 'تم تسليم طلبك بنجاح. نتمنى لك تجربة ممتعة مع EGO Store!';
      case 'cancelled':
        return 'تم إلغاء الطلب. يرجى التواصل مع خدمة العملاء لأي استفسار.';
      case 'pending':
        return 'طلبك قيد المراجعة والانتظار في متجر EGO Store.';
      default:
        return 'تم تحديث حالة طلبك #$orderId إلى: $status.';
    }
  }

  Future<DocumentSnapshot<Map<String, dynamic>>?> _findOrderDoc(String orderId) async {
    final cleanId = orderId.replaceAll('#', '').trim();
    final idVariants = [orderId, cleanId, '#$cleanId'];

    for (final idVar in idVariants) {
      try {
        final docSnap = await _ordersCollection.doc(idVar).get();
        if (docSnap.exists) return docSnap;
      } catch (_) {}
    }

    for (final field in ['orderId', 'id']) {
      try {
        final querySnap = await _ordersCollection
            .where(field, whereIn: idVariants)
            .limit(1)
            .get();
        if (querySnap.docs.isNotEmpty) return querySnap.docs.first;
      } catch (_) {}
    }
    return null;
  }

  List<StockAdjustmentItem> _buildStockAdjustmentItems(List<dynamic> rawItems) {
    final List<StockAdjustmentItem> items = [];
    for (final rawItem in rawItems) {
      if (rawItem is! Map) continue;
      final item = Map<String, dynamic>.from(rawItem);
      final productId = item['productId']?.toString().trim() ?? '';
      if (productId.isEmpty) continue;

      final quantity = (item['quantity'] as num?)?.toInt() ?? 1;
      final variationId = item['variationId']?.toString().trim();
      final sku = item['sku']?.toString().trim();
      final selectedVar = (item['selectedVariation'] is Map)
          ? Map<String, dynamic>.from(item['selectedVariation'] as Map)
          : null;
      final Map<String, String>? selectedAttrs = selectedVar?.map(
        (k, v) => MapEntry(k.toString(), v.toString()),
      );

      items.add(StockAdjustmentItem(
        productId: productId,
        quantity: quantity,
        variationId: variationId,
        sku: sku,
        selectedAttributes: selectedAttrs,
        title: item['title']?.toString(),
      ));
    }
    return items;
  }

  @override
  Future<void> assignOrderBranch({
    required String orderId,
    required String newBranchId,
    required String newBranchName,
  }) async {
    final matchedDoc = await _findOrderDoc(orderId);
    if (matchedDoc == null || !matchedDoc.exists) {
      throw Exception('الطلب #$orderId غير موجود.');
    }

    final orderData = matchedDoc.data() ?? {};
    final rawOldBranch = orderData['branchId']?.toString().trim() ?? '';
    final oldBranchId = rawOldBranch.isNotEmpty ? rawOldBranch : 'main_branch';
    final bool currentlyDeducted = orderData['stockDeducted'] != false;
    final rawItems = (orderData['items'] is List && (orderData['items'] as List).isNotEmpty)
        ? (orderData['items'] as List)
        : <dynamic>[];

    if (oldBranchId != newBranchId && currentlyDeducted && rawItems.isNotEmpty) {
      final items = _buildStockAdjustmentItems(rawItems);
      if (items.isNotEmpty) {
        // Deduct from the new branch first with strict stock check so we never
        // restock the old branch if the new branch lacks sufficient inventory.
        await InventoryStockManager.executeAtomicStockAdjustment(
          items: items,
          isRestock: false,
          branchId: newBranchId,
          strictStockCheck: true,
          firestore: _firestore,
        );

        await InventoryStockManager.executeAtomicStockAdjustment(
          items: items,
          isRestock: true,
          branchId: oldBranchId,
          strictStockCheck: false,
          firestore: _firestore,
        );
      }
    }

    await matchedDoc.reference.update({
      'branchId': newBranchId,
      'branchName': newBranchName,
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<void> _adjustStockForItems(
    List<dynamic> rawItems, {
    required bool isRestock,
    String branchId = 'main_branch',
  }) async {
    final items = _buildStockAdjustmentItems(rawItems);
    if (items.isEmpty) return;

    try {
      await InventoryStockManager.executeAtomicStockAdjustment(
        items: items,
        isRestock: isRestock,
        branchId: branchId,
        strictStockCheck: false,
        firestore: _firestore,
      );
      debugPrint('📦 [Admin Order Stock] Successfully ${isRestock ? "Restocked" : "Deducted"} ${items.length} items at branch $branchId');
    } catch (e) {
      debugPrint('⚠️ [Admin Order Stock Error] $e');
    }
  }

  @override
  Future<void> processOrderReturn({
    required String orderId,
    required List<Map<String, dynamic>> itemsToReturn,
    required double refundAmount,
    required String reason,
    required bool restockInventory,
    required bool isFullReturn,
    String? performedBy,
  }) async {
    try {
      final cleanId = orderId.replaceAll('#', '').trim();
      final idVariants = [orderId, cleanId, '#$cleanId'];
      final nowIso = DateTime.now().toIso8601String();

      DocumentSnapshot<Map<String, dynamic>>? matchedDoc;
      String? targetUserId;

      // 1. Locate the order document
      for (final idVar in idVariants) {
        try {
          final docSnap = await _ordersCollection.doc(idVar).get();
          if (docSnap.exists) {
            matchedDoc = docSnap;
            break;
          }
        } catch (_) {}
      }

      if (matchedDoc == null) {
        try {
          final querySnap = await _ordersCollection
              .where('orderId', whereIn: idVariants)
              .limit(1)
              .get();
          if (querySnap.docs.isNotEmpty) {
            matchedDoc = querySnap.docs.first;
          }
        } catch (_) {}
      }

      if (matchedDoc != null && matchedDoc.exists) {
        final orderData = matchedDoc.data() ?? {};
        targetUserId = orderData['userId']?.toString() ??
            orderData['customerId']?.toString() ??
            orderData['shippingAddress']?['userId']?.toString();

        double itemsReturnValue = 0.0;
        for (final item in itemsToReturn) {
          final qty = (item['quantity'] as num?)?.toInt() ?? 1;
          final price = (item['price'] as num?)?.toDouble() ?? 0.0;
          final totalRef = (item['totalRefund'] as num?)?.toDouble();
          itemsReturnValue += totalRef ?? (price * qty);
        }
        final double restockingFee =
            (itemsReturnValue - refundAmount) > 0.01
                ? (itemsReturnValue - refundAmount)
                : 0.0;

        final returnRecord = {
          'id': 'RET_${DateTime.now().millisecondsSinceEpoch}',
          'timestamp': nowIso,
          'items': itemsToReturn,
          'itemsReturnValue': itemsReturnValue,
          'refundAmount': refundAmount,
          if (restockingFee > 0) 'restockingFee': restockingFee,
          'reason': reason,
          'restockInventory': restockInventory,
          'isFullReturn': isFullReturn,
          'performedBy': performedBy ?? 'Admin/Cashier',
        };

        final orderBranchId = orderData['branchId']?.toString() ?? 'main_branch';

        // 2. Restock inventory if requested & log stock movement audit
        if (restockInventory && itemsToReturn.isNotEmpty) {
          await _adjustStockForItems(itemsToReturn, isRestock: true, branchId: orderBranchId);

          for (final item in itemsToReturn) {
            try {
              final prodId = item['productId']?.toString() ?? '';
              final title = item['title']?.toString() ?? 'Item';
              final qty = (item['quantity'] as num?)?.toInt() ?? 1;
              final sku = item['sku']?.toString() ?? '';
              final selectedVar = item['selectedVariation'] is Map
                  ? Map<String, String>.from(item['selectedVariation'] as Map)
                  : <String, String>{};

              await FirebaseService.stockMovementsCollection.add({
                'productId': prodId,
                'productTitle': title,
                'variationSku': sku,
                'variationAttributes': selectedVar,
                'type': 'return',
                'quantity': qty,
                'previousStock': 0,
                'newStock': 0,
                'costPricePerUnit': (item['price'] as num?)?.toDouble() ?? 0.0,
                'totalCost': ((item['price'] as num?)?.toDouble() ?? 0.0) * qty,
                'invoiceNumber': cleanId,
                'notes': 'مرتجع طلبية #$cleanId - $reason',
                'performedBy': performedBy ?? 'Admin',
                'createdAt': nowIso,
              });
            } catch (e) {
              debugPrint('StockMovement return log note: $e');
            }
          }
        } else if (!restockInventory && itemsToReturn.isNotEmpty) {
          // Log damaged / non-restocked returns as loss audit in StockMovements
          for (final item in itemsToReturn) {
            try {
              final prodId = item['productId']?.toString() ?? '';
              final title = item['title']?.toString() ?? 'Item';
              final qty = (item['quantity'] as num?)?.toInt() ?? 1;
              final sku = item['sku']?.toString() ?? '';
              final rawSelVar = item['selectedVariation'];
              final Map<String, String> selectedVar = rawSelVar is Map
                  ? rawSelVar.map(
                      (k, v) => MapEntry(k.toString(), (v ?? '').toString()),
                    )
                  : <String, String>{};
              final unitPrice = (item['price'] as num?)?.toDouble() ?? 0.0;

              try {
                await FirebaseService.stockMovementsCollection.add({
                  'productId': prodId,
                  'productTitle': title,
                  'variationSku': sku,
                  'variationAttributes': selectedVar,
                  'type': 'damaged_return',
                  'quantity': qty,
                  'previousStock': 0,
                  'newStock': 0,
                  'costPricePerUnit': unitPrice,
                  'totalCost': unitPrice * qty,
                  'invoiceNumber': cleanId,
                  'notes': 'مرتجع تالف (غير صالح للبيع) طلبية #$cleanId - $reason',
                  'performedBy': performedBy ?? 'Admin',
                  'syncedToDamagedStock': true,
                  'createdAt': nowIso,
                });
              } catch (e) {
                debugPrint('StockMovement damaged_return log note: $e');
              }

              // Also add to 'damaged_stock' collection so it appears in Damaged Stock screen
              // with one-click Restore to Stock support if it turns out not to be damaged.
              try {
                final unitPrice = (item['price'] as num?)?.toDouble() ?? 0.0;
                double actualCostPrice = unitPrice;
                String prodCategory = '';
                if (prodId.isNotEmpty) {
                  try {
                    final pSnap = await _firestore.collection('Products').doc(prodId).get();
                    if (pSnap.exists && pSnap.data() != null) {
                      final pData = pSnap.data()!;
                      prodCategory = (pData['categoryId'] ?? '').toString();
                      final baseCost = (pData['costPrice'] as num?)?.toDouble() ?? 0.0;
                      if (baseCost > 0) actualCostPrice = baseCost;
                      final pVars = pData['productVariations'];
                      if (pVars is List && sku.isNotEmpty) {
                        for (final pv in pVars) {
                          if (pv is Map && pv['sku']?.toString() == sku) {
                            final vCost = (pv['costPrice'] as num?)?.toDouble() ?? 0.0;
                            if (vCost > 0) actualCostPrice = vCost;
                            break;
                          }
                        }
                      }
                    }
                  } catch (_) {}
                }
                final dmgDoc = FirebaseService.damagedStockCollection.doc();
                await dmgDoc.set({
                  'id': dmgDoc.id,
                  'productId': prodId,
                  'productTitle': title,
                  'productCategory': prodCategory,
                  'variationSku': sku,
                  'variationAttributes': selectedVar,
                  'quantity': qty,
                  'costPrice': actualCostPrice,
                  'sellingPrice': unitPrice,
                  'totalLoss': actualCostPrice * qty,
                  'reason': 'customer_return_damaged',
                  'notes': 'مرتجع تالف طلبية #$cleanId - $reason',
                  'recordedBy': performedBy ?? 'Admin',
                  'createdAt': Timestamp.now(),
                  'images': <String>[],
                });
              } catch (e) {
                debugPrint('DamagedStock damaged_return write error: $e');
              }
            } catch (e) {
              debugPrint('Damaged return item error: $e');
            }
          }
        }

        // 3. Update order document with return history and optional status change
        final updatePayload = <String, dynamic>{
          'returnHistory': FieldValue.arrayUnion([returnRecord]),
          'refundedAmount': FieldValue.increment(refundAmount),
          if (restockingFee > 0)
            'restockingFeeTotal': FieldValue.increment(restockingFee),
          'returnReason': reason,
          'updatedAt': nowIso,
        };

        if (isFullReturn) {
          updatePayload['status'] = 'returned';
        } else {
          updatePayload['status'] = 'partially_returned';
        }

        // Refund redeemed points on full return if they were deducted at checkout
        if (isFullReturn &&
            orderData['loyaltyPointsDeducted'] == true &&
            orderData['loyaltyPointsRefunded'] != true &&
            targetUserId != null &&
            targetUserId.isNotEmpty &&
            targetUserId != 'guest') {
          final redeemedPts =
              (orderData['pointsRedeemed'] as num?)?.toInt() ??
              (orderData['extraFields']?['pointsRedeemed'] as num?)?.toInt() ??
              0;
          if (redeemedPts > 0) {
            await _adjustUserLoyaltyPoints(targetUserId, redeemedPts);
            updatePayload['loyaltyPointsRefunded'] = true;
          }
        }

        // Revoke awarded loyalty points on return if they were previously awarded
        if (orderData['loyaltyPointsAwarded'] == true &&
            targetUserId != null &&
            targetUserId.isNotEmpty &&
            targetUserId != 'guest') {
          final alreadyEarned =
              (orderData['loyaltyPointsEarned'] as num?)?.toInt() ?? 0;
          if (alreadyEarned > 0) {
            final int ptsToRevoke = isFullReturn
                ? alreadyEarned
                : LoyaltyService.calculateEarnedPoints(refundAmount)
                    .clamp(0, alreadyEarned);
            if (ptsToRevoke > 0) {
              await _adjustUserLoyaltyPoints(targetUserId, -ptsToRevoke);
              final remainingPts =
                  (alreadyEarned - ptsToRevoke).clamp(0, alreadyEarned);
              updatePayload['loyaltyPointsEarned'] = remainingPts;
              if (isFullReturn || remainingPts == 0) {
                updatePayload['loyaltyPointsAwarded'] = false;
              }
            } else if (isFullReturn) {
              updatePayload['loyaltyPointsAwarded'] = false;
              updatePayload['loyaltyPointsEarned'] = 0;
            }
          }
        }

        await matchedDoc.reference.update(updatePayload);

        // Log retained restocking/return fee to Treasury Ledger so admin can audit who & which order it came from
        if (restockingFee > 0) {
          try {
            final customerName = (orderData['shippingAddress'] is Map
                    ? orderData['shippingAddress']['name']?.toString()
                    : null) ??
                orderData['customerName']?.toString() ??
                'عميل';
            final rawMethod = (orderData['paymentMethod'] ?? 'cash').toString().toLowerCase();
            String channelCode = 'cash';
            if (rawMethod.contains('card') || rawMethod.contains('visa')) {
              channelCode = 'card';
            } else if (rawMethod.contains('insta')) {
              channelCode = 'instapay';
            } else if (rawMethod.contains('voda') || rawMethod.contains('wallet')) {
              channelCode = 'vodafone_cash';
            }

            await _firestore.collection('treasury_transactions').add({
              'type': 'cash_in',
              'channel': channelCode,
              'amount': restockingFee,
              'reason': 'رسوم إرجاع / خصم مستقطع — طلب #$cleanId (العميل: $customerName) • $reason',
              'referenceNumber': cleanId,
              'branchId': orderBranchId,
              'branchName': orderData['branchName']?.toString() ?? '',
              'performedBy': performedBy ?? 'Admin/Cashier',
              'sourceType': 'restocking_fee',
              'createdAt': Timestamp.now(),
            });
          } catch (e) {
            debugPrint('Treasury restocking fee log error: $e');
          }
        }

        // 4. Send notification to customer
        _dispatchCustomerPush(
          targetUserId: targetUserId,
          title: 'إرجاع طلب #$cleanId',
          body: 'تم استرجاع الأصناف بنجاح وإيداع المبلغ المسترد (${refundAmount.toStringAsFixed(2)} ج.م).',
          orderId: cleanId,
          newStatus: isFullReturn ? 'returned' : 'partially_returned',
          notifId: 'NOTIF_RET_$cleanId',
        );
      }
    } catch (e) {
      debugPrint('Process Order Return Error: $e');
      rethrow;
    }
  }

  /// Safely adjusts a customer's loyaltyPoints balance (clamped at >= 0).
  Future<void> _adjustUserLoyaltyPoints(String userId, int delta) async {
    if (delta == 0 || userId.isEmpty || userId == 'guest') return;
    try {
      final userRef = _firestore.collection('Users').doc(userId);
      await _firestore.runTransaction((tx) async {
        final snap = await tx.get(userRef);
        final current =
            (snap.data()?['loyaltyPoints'] as num?)?.toInt() ?? 0;
        final next = (current + delta).clamp(0, 9999999);
        tx.set(userRef, {'loyaltyPoints': next}, SetOptions(merge: true));
      });
    } catch (e) {
      debugPrint('Loyalty points adjustment note: $e');
    }
  }
}
