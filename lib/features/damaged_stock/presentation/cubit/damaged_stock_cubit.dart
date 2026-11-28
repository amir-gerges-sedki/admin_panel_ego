import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../products/data/models/product_model.dart';
import '../../data/models/damaged_stock_model.dart';
import '../../data/repositories/damaged_stock_repository.dart';
import 'damaged_stock_state.dart';

class DamagedStockCubit extends Cubit<DamagedStockState> {
  final DamagedStockRepository damagedStockRepository;
  StreamSubscription<List<DamagedStockModel>>? _damagedSubscription;

  DamagedStockCubit([DamagedStockRepository? repository])
      : damagedStockRepository = repository ??
            (sl.isRegistered<DamagedStockRepository>()
                ? sl<DamagedStockRepository>()
                : DamagedStockRepositoryImpl()),
        super(const DamagedStockInitial());

  void loadDamagedStock() {
    emit(const DamagedStockLoading());
    _syncUnsyncedDamagedReturns();
    _damagedSubscription?.cancel();
    _damagedSubscription = damagedStockRepository.watchDamagedStock().listen(
      (damagedList) {
        if (state is DamagedStockLoaded) {
          final currentState = state as DamagedStockLoaded;
          final filtered = _applyFilters(
            damagedList,
            currentState.searchQuery,
            currentState.selectedReason,
            currentState.selectedDateRange,
          );
          emit(currentState.copyWith(
            allDamaged: damagedList,
            filteredDamaged: filtered,
          ));
        } else {
          emit(DamagedStockLoaded(
            allDamaged: damagedList,
            filteredDamaged: damagedList,
          ));
        }
      },
      onError: (error) {
        emit(DamagedStockError(error.toString()));
      },
    );
  }

  Future<void> _syncUnsyncedDamagedReturns() async {
    try {
      final snap = await FirebaseService.stockMovementsCollection
          .where('type', isEqualTo: 'damaged_return')
          .get();
      for (final doc in snap.docs) {
        final data = doc.data();
        if (data['syncedToDamagedStock'] == true) continue;

        final qty = (data['quantity'] as num?)?.toInt() ?? 1;
        final cost = (data['costPricePerUnit'] as num?)?.toDouble() ?? 0.0;
        final rawAttrs = data['variationAttributes'];
        final Map<String, String> attrs = rawAttrs is Map
            ? rawAttrs.map((k, v) => MapEntry(k.toString(), (v ?? '').toString()))
            : <String, String>{};
        final createdAt = DateTime.tryParse(data['createdAt']?.toString() ?? '') ??
            DateTime.now();

        final dmgDoc = FirebaseService.damagedStockCollection.doc();
        await dmgDoc.set({
          'id': dmgDoc.id,
          'productId': data['productId']?.toString() ?? '',
          'productTitle': data['productTitle']?.toString() ?? 'Item',
          'productCategory': '',
          'variationSku': data['variationSku']?.toString() ?? '',
          'variationAttributes': attrs,
          'quantity': qty,
          'costPrice': cost,
          'sellingPrice': cost,
          'totalLoss': cost * qty,
          'reason': 'customer_return_damaged',
          'notes': data['notes']?.toString() ?? '',
          'recordedBy': data['performedBy']?.toString() ?? 'Admin',
          'createdAt': Timestamp.fromDate(createdAt),
          'images': <String>[],
        });

        await doc.reference.update({'syncedToDamagedStock': true});
      }
    } catch (e) {
      debugPrint('Damaged return backfill note: $e');
    }
  }

  void filterDamagedStock({
    String? query,
    DamagedReason? reason,
    bool clearReason = false,
    DateTimeRange? dateRange,
    bool clearDateRange = false,
  }) {
    if (state is! DamagedStockLoaded) return;
    final currentState = state as DamagedStockLoaded;

    final newQuery = query ?? currentState.searchQuery;
    final newReason = clearReason ? null : (reason ?? currentState.selectedReason);
    final newDateRange = clearDateRange ? null : (dateRange ?? currentState.selectedDateRange);

    final filtered = _applyFilters(
      currentState.allDamaged,
      newQuery,
      newReason,
      newDateRange,
    );

    emit(currentState.copyWith(
      filteredDamaged: filtered,
      searchQuery: newQuery,
      selectedReason: newReason,
      clearReason: clearReason,
      selectedDateRange: newDateRange,
      clearDateRange: clearDateRange,
    ));
  }

  List<DamagedStockModel> _applyFilters(
    List<DamagedStockModel> all,
    String query,
    DamagedReason? reason,
    DateTimeRange? dateRange,
  ) {
    return all.where((item) {
      // 1. Search filter (product title, SKU, notes, recordedBy)
      if (query.trim().isNotEmpty) {
        final q = query.toLowerCase().trim();
        final matchesTitle = item.productTitle.toLowerCase().contains(q);
        final matchesSku = item.variationSku.toLowerCase().contains(q);
        final matchesNotes = item.notes.toLowerCase().contains(q);
        final matchesUser = item.recordedBy.toLowerCase().contains(q);
        if (!matchesTitle && !matchesSku && !matchesNotes && !matchesUser) {
          return false;
        }
      }

      // 2. Reason filter
      if (reason != null && item.reason != reason) {
        return false;
      }

      // 3. Date range filter
      if (dateRange != null) {
        final start = DateTime(
          dateRange.start.year,
          dateRange.start.month,
          dateRange.start.day,
        );
        final end = DateTime(
          dateRange.end.year,
          dateRange.end.month,
          dateRange.end.day,
          23,
          59,
          59,
        );
        if (item.createdAt.isBefore(start) || item.createdAt.isAfter(end)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  Future<void> recordDamage({
    required ProductModel product,
    String? variationSku,
    required int quantity,
    required DamagedReason reason,
    double? customCostPrice,
    String? notes,
    String? recordedBy,
    List<String>? images,
  }) async {
    try {
      await damagedStockRepository.recordDamage(
        product: product,
        variationSku: variationSku,
        quantity: quantity,
        reason: reason,
        customCostPrice: customCostPrice,
        notes: notes,
        recordedBy: recordedBy,
        images: images,
      );
    } catch (e) {
      emit(DamagedStockError(e.toString()));
    }
  }

  Future<void> deleteDamage(
    DamagedStockModel record, {
    bool restoreProductStock = true,
  }) async {
    try {
      await damagedStockRepository.deleteDamagedStock(
        record,
        restoreProductStock: restoreProductStock,
      );
    } catch (e) {
      emit(DamagedStockError(e.toString()));
    }
  }

  @override
  Future<void> close() {
    _damagedSubscription?.cancel();
    return super.close();
  }
}
