import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/stock_conversion_enums.dart';
import 'package:sollu_pos_client/core/enums/stock_initiation_type.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

enum StockConversionDatePreset {
  thisMonth('this_month', 'Bulan Ini'),
  today('today', 'Hari Ini'),
  last7Days('last_7_days', '7 Hari Terakhir'),
  all('all', 'Semua Tanggal'),
  custom('custom', 'Rentang Kustom');

  final String value;
  final String label;
  const StockConversionDatePreset(this.value, this.label);
}

enum StockConversionSortField {
  conversionNumber('conversion_number'),
  createdAt('created_at'),
  status('status'),
  conversionMode('conversion_mode');

  final String apiField;
  const StockConversionSortField(this.apiField);
}

enum StockConversionDirectionFilter {
  all('all', 'Semua'),
  incomingRequests('incoming_requests', 'Permintaan Masuk'),
  intra('intra', 'Dalam Outlet'),
  outgoing('outgoing', 'Keluar (Kirim)'),
  incoming('incoming', 'Masuk (Terima)');

  final String value;
  final String label;
  const StockConversionDirectionFilter(this.value, this.label);
}

class StockConversionFilterState {
  final StockConversionDatePreset preset;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final String? status;
  final String? conversionKind;
  final StockConversionDirectionFilter conversionType;
  final String search;
  final StockConversionSortField sortField;
  final bool sortAscending;

  const StockConversionFilterState({
    this.preset = StockConversionDatePreset.thisMonth,
    this.dateFrom,
    this.dateTo,
    this.status,
    this.conversionKind,
    this.conversionType = StockConversionDirectionFilter.all,
    this.search = '',
    this.sortField = StockConversionSortField.createdAt,
    this.sortAscending = false,
  });

  bool get hasActiveFilters =>
      preset != StockConversionDatePreset.thisMonth ||
      dateFrom != null ||
      dateTo != null ||
      (status != null && status!.isNotEmpty) ||
      (conversionKind != null && conversionKind!.isNotEmpty) ||
      conversionType != StockConversionDirectionFilter.all ||
      search.trim().isNotEmpty;

  ({DateTime? from, DateTime? to}) resolveDateRange({DateTime? now}) {
    final ref = now ?? DateTime.now();
    final todayStart = DateTime(ref.year, ref.month, ref.day);
    final todayEnd = DateTime(ref.year, ref.month, ref.day, 23, 59, 59);
    switch (preset) {
      case StockConversionDatePreset.thisMonth:
        return (from: DateTime(ref.year, ref.month, 1), to: todayEnd);
      case StockConversionDatePreset.today:
        return (from: todayStart, to: todayEnd);
      case StockConversionDatePreset.last7Days:
        return (
          from: todayStart.subtract(const Duration(days: 6)),
          to: todayEnd,
        );
      case StockConversionDatePreset.all:
        return (from: null, to: null);
      case StockConversionDatePreset.custom:
        return (
          from: dateFrom != null
              ? DateTime(dateFrom!.year, dateFrom!.month, dateFrom!.day)
              : null,
          to: dateTo != null
              ? DateTime(dateTo!.year, dateTo!.month, dateTo!.day, 23, 59, 59)
              : null,
        );
    }
  }

  StockConversionFilterState copyWith({
    StockConversionDatePreset? preset,
    DateTime? dateFrom,
    bool clearDateFrom = false,
    DateTime? dateTo,
    bool clearDateTo = false,
    String? status,
    bool clearStatus = false,
    String? conversionKind,
    bool clearConversionKind = false,
    StockConversionDirectionFilter? conversionType,
    String? search,
    StockConversionSortField? sortField,
    bool? sortAscending,
  }) {
    return StockConversionFilterState(
      preset: preset ?? this.preset,
      dateFrom: clearDateFrom ? null : (dateFrom ?? this.dateFrom),
      dateTo: clearDateTo ? null : (dateTo ?? this.dateTo),
      status: clearStatus ? null : (status ?? this.status),
      conversionKind: clearConversionKind
          ? null
          : (conversionKind ?? this.conversionKind),
      conversionType: conversionType ?? this.conversionType,
      search: search ?? this.search,
      sortField: sortField ?? this.sortField,
      sortAscending: sortAscending ?? this.sortAscending,
    );
  }
}

/// Inventory item selectable in Stock Conversion Item Picker (using "Barang" + "Kode:" wording).
class ConvertibleInventoryItem {
  final String inventoryItemId;
  final String name;
  final String? code;
  final String? barcode;
  final String uom;
  final double effectiveStock;
  final double reservedStock;
  final double? availableStockOverride;
  final double sellingPrice;
  final double? averageCost;

  const ConvertibleInventoryItem({
    required this.inventoryItemId,
    required this.name,
    this.code,
    this.barcode,
    required this.uom,
    required this.effectiveStock,
    this.reservedStock = 0.0,
    this.availableStockOverride,
    this.sellingPrice = 0.0,
    this.averageCost,
  });

  double get availableStock =>
      availableStockOverride ?? (effectiveStock - reservedStock);

  factory ConvertibleInventoryItem.fromApiJson(Map<String, dynamic> json) {
    final codeRaw = json['code'] ?? json['sku'];
    final current = (json['current_stock'] as num?)?.toDouble() ?? 0.0;
    final reserved = (json['reserved_stock'] as num?)?.toDouble() ?? 0.0;
    return ConvertibleInventoryItem(
      inventoryItemId: json['inventory_item_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '-',
      code: codeRaw?.toString(),
      barcode: json['barcode']?.toString(),
      uom: json['uom']?.toString() ?? 'Pcs',
      effectiveStock: current,
      reservedStock: reserved < 0 ? 0.0 : reserved,
      availableStockOverride: (json['available_stock'] as num?)?.toDouble(),
      sellingPrice: (json['selling_price'] as num?)?.toDouble() ?? 0.0,
      averageCost: (json['average_cost'] as num?)?.toDouble(),
    );
  }
}

/// Active sibling outlet eligible as destination in cross-outlet conversions.
class DestinationOutletModel {
  final String id;
  final String name;
  final bool isStockFrozen;
  final bool hasAccess;

  const DestinationOutletModel({
    required this.id,
    required this.name,
    this.isStockFrozen = false,
    this.hasAccess = true,
  });

  factory DestinationOutletModel.fromApiJson(Map<String, dynamic> json) {
    return DestinationOutletModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Outlet',
      isStockFrozen:
          json['is_stock_frozen'] == true || json['is_stock_frozen'] == 1,
      hasAccess: json['has_access'] != false && json['has_access'] != 0,
    );
  }
}

class ConversionTemplateLineModel {
  final String id;
  final StockConversionLineRole role;
  final int sortOrder;
  final String inventoryItemId;
  final String name;
  final String? code;
  final String? barcode;
  final String uom;
  final double qty;
  final double? conversionFactor;
  final double currentStock;
  final double? averageCost;
  final double sellingPrice;

  const ConversionTemplateLineModel({
    required this.id,
    required this.role,
    this.sortOrder = 0,
    required this.inventoryItemId,
    required this.name,
    this.code,
    this.barcode,
    required this.uom,
    required this.qty,
    this.conversionFactor,
    this.currentStock = 0.0,
    this.averageCost,
    this.sellingPrice = 0.0,
  });

  factory ConversionTemplateLineModel.fromApiJson(Map<String, dynamic> json) {
    double? parseNullableDouble(dynamic raw) {
      if (raw == null) return null;
      if (raw is num) return raw.toDouble();
      return double.tryParse(raw.toString());
    }

    return ConversionTemplateLineModel(
      id: json['id']?.toString() ?? '',
      role: StockConversionLineRole.fromValue(json['role']?.toString()),
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
      inventoryItemId: json['inventory_item_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '-',
      code: json['code']?.toString(),
      barcode: json['barcode']?.toString(),
      uom: json['uom']?.toString() ?? 'Pcs',
      qty: parseNullableDouble(json['qty']) ?? 1.0,
      conversionFactor: parseNullableDouble(json['conversion_factor']),
      currentStock: parseNullableDouble(json['current_stock']) ?? 0.0,
      averageCost: parseNullableDouble(json['average_cost']),
      sellingPrice: parseNullableDouble(json['selling_price']) ?? 0.0,
    );
  }
}

/// Template rasio konversi synced from `/v2/pos/stock-conversion-templates`.
class ConversionTemplateModel {
  final String id;
  final String? name;
  final StockConversionType templateType;
  final StockConversionAllocationMethod? allocationMethod;
  final String sourceInventoryItemId;
  final String sourceName;
  final String? sourceCode;
  final String? sourceBarcode;
  final String sourceUom;
  final double sourceCurrentStock;
  final double sourceAtToStock;
  final double? sourceAverageCost;
  final String targetInventoryItemId;
  final String targetName;
  final String? targetCode;
  final String? targetBarcode;
  final String targetUom;
  final double targetCurrentStock;
  final double targetAtFromStock;
  final double? targetAverageCost;
  final double sourceQty;
  final double targetQty;
  final bool isBidirectional;
  final bool suggestedReversed;
  final bool isActive;
  final List<ConversionTemplateLineModel> lines;

  const ConversionTemplateModel({
    required this.id,
    this.name,
    this.templateType = StockConversionType.oneToOne,
    this.allocationMethod,
    required this.sourceInventoryItemId,
    required this.sourceName,
    this.sourceCode,
    this.sourceBarcode,
    required this.sourceUom,
    this.sourceCurrentStock = 0,
    this.sourceAtToStock = 0,
    this.sourceAverageCost,
    required this.targetInventoryItemId,
    required this.targetName,
    this.targetCode,
    this.targetBarcode,
    required this.targetUom,
    this.targetCurrentStock = 0,
    this.targetAtFromStock = 0,
    this.targetAverageCost,
    required this.sourceQty,
    required this.targetQty,
    this.isBidirectional = false,
    this.suggestedReversed = false,
    this.isActive = true,
    this.lines = const [],
  });

  factory ConversionTemplateModel.fromApiJson(Map<String, dynamic> json) {
    double? parseNullableDouble(dynamic raw) {
      if (raw == null) return null;
      if (raw is num) return raw.toDouble();
      return double.tryParse(raw.toString());
    }

    final rawLines = json['lines'];
    final parsedLines = rawLines is List
        ? rawLines
              .whereType<Map>()
              .map(
                (e) => ConversionTemplateLineModel.fromApiJson(
                  Map<String, dynamic>.from(e),
                ),
              )
              .toList()
        : const <ConversionTemplateLineModel>[];

    return ConversionTemplateModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString(),
      templateType: StockConversionType.fromValue(
        json['template_type']?.toString(),
      ),
      allocationMethod: json['allocation_method'] != null
          ? StockConversionAllocationMethod.fromValue(
              json['allocation_method'].toString(),
            )
          : null,
      sourceInventoryItemId: json['source_inventory_item_id']?.toString() ?? '',
      sourceName: json['source_name']?.toString() ?? '-',
      sourceCode: json['source_code']?.toString(),
      sourceBarcode: json['source_barcode']?.toString(),
      sourceUom: json['source_uom']?.toString() ?? 'Pcs',
      sourceCurrentStock:
          parseNullableDouble(json['source_current_stock']) ?? 0.0,
      sourceAtToStock: parseNullableDouble(json['source_at_to_stock']) ?? 0.0,
      sourceAverageCost: parseNullableDouble(json['source_average_cost']),
      targetInventoryItemId: json['target_inventory_item_id']?.toString() ?? '',
      targetName: json['target_name']?.toString() ?? '-',
      targetCode: json['target_code']?.toString(),
      targetBarcode: json['target_barcode']?.toString(),
      targetUom: json['target_uom']?.toString() ?? 'Pcs',
      targetCurrentStock:
          parseNullableDouble(json['target_current_stock']) ?? 0.0,
      targetAtFromStock:
          parseNullableDouble(json['target_at_from_stock']) ?? 0.0,
      targetAverageCost: parseNullableDouble(json['target_average_cost']),
      sourceQty: parseNullableDouble(json['source_qty']) ?? 1.0,
      targetQty: parseNullableDouble(json['target_qty']) ?? 1.0,
      isBidirectional:
          json['is_bidirectional'] == true || json['is_bidirectional'] == 1,
      suggestedReversed:
          json['suggested_reversed'] == true ||
          json['suggested_reversed'] == 1,
      isActive: json['is_active'] != false && json['is_active'] != 0,
      lines: parsedLines,
    );
  }

  List<ConversionTemplateLineModel> get sourceLines =>
      lines.where((l) => l.role == StockConversionLineRole.source).toList();

  List<ConversionTemplateLineModel> get targetLines =>
      lines.where((l) => l.role == StockConversionLineRole.target).toList();

  String get displayTitle {
    if (name != null && name!.trim().isNotEmpty) return name!.trim();
    if (templateType != StockConversionType.oneToOne && lines.isNotEmpty) {
      final srcSummary = sourceLines.map((l) => l.name).join(', ');
      final tgtSummary = targetLines.map((l) => l.name).join(', ');
      return '$srcSummary → $tgtSummary';
    }
    return '$sourceName → $targetName';
  }

  String formatLabel({bool? reversedOverride}) {
    if (name != null && name!.trim().isNotEmpty) return name!.trim();
    if (templateType != StockConversionType.oneToOne && lines.isNotEmpty) {
      return displayTitle;
    }
    final rev = reversedOverride ?? suggestedReversed;
    final arrow = isBidirectional ? '⇄' : '→';
    final sQty = _fmtQty(sourceQty);
    final tQty = _fmtQty(targetQty);
    if (rev) {
      return '$targetName ($tQty) $arrow $sourceName ($sQty)';
    }
    return '$sourceName ($sQty) $arrow $targetName ($tQty)';
  }

  static String _fmtQty(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
  }
}

/// Editable line item inside `ConversionFormDialog`.
class ConversionFormLineItem {
  String? templateId;
  ConversionTemplateModel? templateMeta;
  bool isReversed;
  String sourceInventoryItemId;
  String sourceName;
  String? sourceCode;
  String? sourceBarcode;
  String sourceUom;
  double currentSourceStock;
  double? sourceAverageCost;

  String targetInventoryItemId;
  String targetName;
  String? targetCode;
  String? targetBarcode;
  String targetUom;
  double currentTargetStock;

  double sourceQty;
  double targetQty;
  bool saveAsTemplate;
  String notes;

  ConversionFormLineItem({
    this.templateId,
    this.templateMeta,
    this.isReversed = false,
    this.sourceInventoryItemId = '',
    this.sourceName = '',
    this.sourceCode,
    this.sourceBarcode,
    this.sourceUom = 'Pcs',
    this.currentSourceStock = 0.0,
    this.sourceAverageCost,
    this.targetInventoryItemId = '',
    this.targetName = '',
    this.targetCode,
    this.targetBarcode,
    this.targetUom = 'Pcs',
    this.currentTargetStock = 0.0,
    this.sourceQty = 1.0,
    this.targetQty = 1.0,
    this.saveAsTemplate = false,
    this.notes = '',
  });

  bool get hasTemplate => templateId != null && templateId!.isNotEmpty;
  bool get canFlip => hasTemplate && (templateMeta?.isBidirectional ?? false);
  String get templateDisplayLabel {
    if (templateMeta != null) {
      return templateMeta!.formatLabel(reversedOverride: isReversed);
    }
    if (hasTemplate && hasSource && hasTarget) {
      return '$sourceName → $targetName';
    }
    return '';
  }

  bool get hasSource => sourceInventoryItemId.isNotEmpty;
  bool get hasTarget => targetInventoryItemId.isNotEmpty;
  bool get isComplete =>
      hasSource &&
      hasTarget &&
      sourceInventoryItemId != targetInventoryItemId &&
      sourceQty > 0 &&
      targetQty > 0;

  double get ratio => sourceQty > 0 ? (targetQty / sourceQty) : 0.0;
  double get projectedSourceStock => currentSourceStock - sourceQty;
  double get projectedTargetStock => currentTargetStock + targetQty;
  double? get estimatedTotalCost =>
      sourceAverageCost != null ? sourceQty * sourceAverageCost! : null;
  double? get estimatedTargetUnitCost =>
      (estimatedTotalCost != null && targetQty > 0)
      ? estimatedTotalCost! / targetQty
      : null;

  Map<String, dynamic> toApiJson() => {
    if (templateId != null && templateId!.isNotEmpty) 'template_id': templateId,
    'source_inventory_item_id': sourceInventoryItemId,
    'target_inventory_item_id': targetInventoryItemId,
    'source_qty': sourceQty,
    'target_qty': targetQty,
    'save_as_template': saveAsTemplate,
    if (notes.trim().isNotEmpty) 'notes': notes.trim(),
  };
}

/// Editable source or target line item for Many-to-One / One-to-Many conversions.
class ConversionFormMultiLine {
  String inventoryItemId;
  String name;
  String? code;
  String? barcode;
  String uom;
  double currentStock;
  double? averageCost;
  double sellingPrice;
  double qty;
  double? conversionFactor;
  double baseQty;
  bool autoFactor;
  String notes;

  ConversionFormMultiLine({
    this.inventoryItemId = '',
    this.name = '',
    this.code,
    this.barcode,
    this.uom = 'Pcs',
    this.currentStock = 0.0,
    this.averageCost,
    this.sellingPrice = 0.0,
    this.qty = 1.0,
    this.conversionFactor,
    this.baseQty = 1.0,
    this.autoFactor = false,
    this.notes = '',
  });

  bool get hasItem => inventoryItemId.isNotEmpty;
  bool get isValidQty => hasItem && qty > 0;

  double? get estimatedTotalCost =>
      averageCost != null ? qty * averageCost! : null;

  Map<String, dynamic> toApiJson({bool includeConversionFactor = false}) => {
    'inventory_item_id': inventoryItemId,
    'qty': qty,
    if (includeConversionFactor &&
        conversionFactor != null &&
        conversionFactor! > 0)
      'conversion_factor': conversionFactor,
    if (notes.trim().isNotEmpty) 'notes': notes.trim(),
  };
}

enum SmartYieldLevel { under, exact, over }

class SmartYieldEvaluation {
  final double yieldPercentage;
  final double totalEquivalent;
  final double sourceQty;
  final SmartYieldLevel level;

  const SmartYieldEvaluation({
    required this.yieldPercentage,
    required this.totalEquivalent,
    required this.sourceQty,
    required this.level,
  });
}

class OneToManyLineAllocation {
  final double ratio;
  final double totalCost;
  final double unitCost;
  final double? referencePrice;

  const OneToManyLineAllocation({
    required this.ratio,
    required this.totalCost,
    required this.unitCost,
    this.referencePrice,
  });
}

/// Deterministic PSAK 14 calculator mirroring Laravel `StockConversionService::computeOneToManyAllocations`.
class OneToManyAllocationCalculator {
  static double _round4(double v) => (v * 10000).roundToDouble() / 10000;
  static double _round2(double v) => (v * 100).roundToDouble() / 100;

  static SmartYieldEvaluation? evaluateYield({
    required StockConversionAllocationMethod method,
    required double sourceQty,
    required List<ConversionFormMultiLine> targets,
  }) {
    if (method != StockConversionAllocationMethod.conversionFactor ||
        sourceQty <= 0) {
      return null;
    }

    var totalEq = 0.0;
    var hasValid = false;
    for (final line in targets) {
      final factor = line.conversionFactor ?? 0.0;
      if (line.qty > 0 && factor > 0) {
        hasValid = true;
        totalEq += line.qty / factor;
      }
    }
    if (!hasValid) return null;

    final pct = _round2((totalEq / sourceQty) * 100);
    final level = pct > 100.5
        ? SmartYieldLevel.over
        : (pct < 99.5 ? SmartYieldLevel.under : SmartYieldLevel.exact);

    return SmartYieldEvaluation(
      yieldPercentage: pct,
      totalEquivalent: totalEq,
      sourceQty: sourceQty,
      level: level,
    );
  }

  static List<OneToManyLineAllocation> computeAllocations({
    required StockConversionAllocationMethod method,
    required double totalSourceCost,
    required List<ConversionFormMultiLine> targets,
  }) {
    if (targets.isEmpty) return const [];

    final weights = <double>[];
    final refPrices = <double?>[];

    if (method == StockConversionAllocationMethod.conversionFactor) {
      for (final line in targets) {
        final factor = line.conversionFactor ?? 0.0;
        final eq = (line.qty > 0 && factor > 0) ? (line.qty / factor) : line.qty;
        weights.add(eq > 0 ? eq : 0.0);
        refPrices.add(null);
      }
    } else {
      var totalSales = 0.0;
      for (final line in targets) {
        final price = line.sellingPrice;
        refPrices.add(price > 0 ? price : null);
        final val = line.qty * price;
        weights.add(val > 0 ? val : 0.0);
        totalSales += val > 0 ? val : 0.0;
      }
      if (totalSales <= 0) {
        for (var i = 0; i < targets.length; i++) {
          weights[i] = targets[i].qty > 0 ? targets[i].qty : 0.0;
        }
      }
    }

    var totalWeight = weights.fold<double>(0.0, (a, b) => a + b);
    if (totalWeight <= 0) {
      for (var i = 0; i < targets.length; i++) {
        weights[i] = 1.0;
      }
      totalWeight = targets.length.toDouble();
    }

    var maxIdx = 0;
    var maxWeight = -1.0;
    for (var i = 0; i < weights.length; i++) {
      if (weights[i] > maxWeight) {
        maxWeight = weights[i];
        maxIdx = i;
      }
    }

    var sumOther = 0.0;
    final result = List<OneToManyLineAllocation>.filled(
      targets.length,
      const OneToManyLineAllocation(ratio: 0, totalCost: 0, unitCost: 0),
    );

    for (var i = 0; i < targets.length; i++) {
      if (i == maxIdx) continue;
      final ratio = weights[i] / totalWeight;
      final cost = _round4(totalSourceCost * ratio);
      sumOther += cost;
      final qty = targets[i].qty;
      result[i] = OneToManyLineAllocation(
        ratio: ratio,
        totalCost: cost,
        unitCost: qty > 0 ? (cost / qty) : 0.0,
        referencePrice: refPrices[i],
      );
    }

    final maxRatio = weights[maxIdx] / totalWeight;
    final maxCost = _round4(totalSourceCost - sumOther).clamp(0.0, double.infinity);
    final maxQty = targets[maxIdx].qty;
    result[maxIdx] = OneToManyLineAllocation(
      ratio: maxRatio,
      totalCost: maxCost,
      unitCost: maxQty > 0 ? (maxCost / maxQty) : 0.0,
      referencePrice: refPrices[maxIdx],
    );

    return result;
  }
}

/// Header + line items/multi-lines bundle for Detail / Edit / Receive dialogs & PDF export.
class StockConversionWithItems {
  final StockConversionRow header;
  final List<StockConversionItemRow> items;
  final List<StockConversionLineRow> lines;

  const StockConversionWithItems({
    required this.header,
    required this.items,
    this.lines = const [],
  });

  StockConversionType get typeEnum =>
      StockConversionType.fromValue(header.conversionType);

  StockConversionAllocationMethod? get allocationMethodEnum =>
      header.allocationMethod != null
          ? StockConversionAllocationMethod.fromValue(header.allocationMethod)
          : null;

  List<StockConversionLineRow> get sourceLines =>
      lines.where((l) => l.role == StockConversionLineRole.source.value).toList();

  List<StockConversionLineRow> get targetLines =>
      lines.where((l) => l.role == StockConversionLineRole.target.value).toList();

  StockConversionStatus get statusEnum =>
      StockConversionStatus.fromValue(header.status);

  StockConversionMode get modeEnum =>
      StockConversionMode.fromValue(header.conversionMode);

  StockInitiationType get initiationTypeEnum =>
      StockInitiationType.fromValue(header.initiationType);

  bool get isPullRequest => initiationTypeEnum.isPull;

  bool get showProgressStepper =>
      isPullRequest ||
      header.requiresApproval ||
      modeEnum == StockConversionMode.withReceipt ||
      statusEnum == StockConversionStatus.requested ||
      statusEnum == StockConversionStatus.waitingReceipt ||
      statusEnum == StockConversionStatus.rejected ||
      statusEnum == StockConversionStatus.voided;
}

class RemoteConversionFetchResult {
  final bool success;
  final int fetchedCount;
  final int totalRemote;
  final int currentPage;
  final bool hasMore;
  final int? incomingRequestsCount;
  final String? errorMessage;

  const RemoteConversionFetchResult({
    required this.success,
    this.fetchedCount = 0,
    this.totalRemote = 0,
    this.currentPage = 1,
    this.hasMore = false,
    this.incomingRequestsCount,
    this.errorMessage,
  });
}

class ConversionActionResult {
  final bool success;
  final bool queuedOffline;
  final String message;
  final StockConversionWithItems? detail;

  const ConversionActionResult({
    required this.success,
    this.queuedOffline = false,
    required this.message,
    this.detail,
  });
}

class ConversionTemplateActionResult {
  final bool success;
  final String message;
  final ConversionTemplateModel? template;

  const ConversionTemplateActionResult({
    required this.success,
    required this.message,
    this.template,
  });
}

/// Pure policy evaluator mirroring Laravel `PosStockConversionService` + `InventorySodService`
/// + Dual-Gate HPP (`show_hpp && (is_root_user || inventory.view_cost)`).
class InventoryConversionAccessPolicy {
  final Map<String, dynamic>? activeEmployee;
  final InventorySodSettings sodSettings;
  final InventoryConversionSettings conversionSettings;
  final bool enableSupervisorPin;
  final bool isStockFrozen;

  const InventoryConversionAccessPolicy({
    required this.activeEmployee,
    required this.sodSettings,
    required this.conversionSettings,
    required this.enableSupervisorPin,
    required this.isStockFrozen,
  });

  String? get activeEmployeeId => activeEmployee?['id']?.toString();

  bool get canView =>
      activeEmployee?.hasPermission(InventoryConversionPermissions.view) ??
      false;

  bool get canCreate =>
      activeEmployee?.hasPermission(InventoryConversionPermissions.create) ??
      false;

  bool get canUpdate =>
      activeEmployee?.hasPermission(InventoryConversionPermissions.update) ??
      false;

  bool get canDeleteDirectly =>
      activeEmployee?.hasPermission(InventoryConversionPermissions.delete) ??
      false;

  bool get canValidateDirectly =>
      activeEmployee?.hasPermission(InventoryConversionPermissions.validate) ??
      false;

  bool get canReceiveDirectly =>
      activeEmployee?.hasPermission(InventoryConversionPermissions.receive) ??
      false;

  /// When SoD is disabled, `update` also qualifies as validation permission (matches backend policy).
  bool get hasValidationPermission =>
      sodSettings.isStockConversionSupervisionEnabled
          ? canValidateDirectly
          : (canValidateDirectly || canUpdate);

  String initiatorOutletIdOf(StockConversionRow conversion) =>
      StockInitiationType.fromValue(conversion.initiationType).isPull
          ? conversion.toOutletId
          : conversion.fromOutletId;

  bool canAdjustFulfillment(StockConversionRow conversion) =>
      StockInitiationType.fromValue(conversion.initiationType).isPull &&
      StockConversionStatus.fromValue(conversion.status) ==
          StockConversionStatus.requested &&
      conversionSettings.allowPartialFulfillment;

  /// Dual-Gate AND HPP visibility:
  /// 1) Global Cloud switch `inventory_conversion.show_hpp` must be true (else hidden for ALL including Owner).
  /// 2) Active user must hold `inventory.view_cost` (or be Root Owner).
  bool get canViewHpp =>
      conversionSettings.showHpp &&
      (activeEmployee?.hasPermission(InventoryConversionPermissions.viewCost) ??
          false);

  bool get requiresSupervisionOnSubmit {
    if (!sodSettings.isStockConversionSupervisionEnabled) return false;
    final emp = activeEmployee;
    if (emp == null) return true;
    if (emp.canBypassInventorySod(
      allowOwnerBypass: sodSettings.allowOwnerBypass,
    )) {
      return false;
    }
    return true;
  }

  bool isBlockedBySelfApprovalSod(StockConversionRow conversion) {
    if (!sodSettings.isStockConversionSupervisionEnabled) return false;
    final emp = activeEmployee;
    if (emp == null) return false;
    if (emp.canBypassInventorySod(
      allowOwnerBypass: sodSettings.allowOwnerBypass,
    )) {
      return false;
    }
    return conversion.createdBy != null &&
        conversion.createdBy == activeEmployeeId;
  }

  bool isBlockedBySelfReceiveSod(StockConversionRow conversion) {
    if (!sodSettings.isStockConversionReceiveSodEnabled) return false;
    final emp = activeEmployee;
    if (emp == null) return false;
    if (emp.canBypassInventorySod(
      allowOwnerBypass: sodSettings.allowOwnerBypass,
    )) {
      return false;
    }
    final isPull =
        StockInitiationType.fromValue(conversion.initiationType).isPull;
    if (isPull) {
      return conversion.approvedBy != null &&
          conversion.approvedBy == activeEmployeeId;
    }
    return conversion.createdBy != null &&
        conversion.createdBy == activeEmployeeId;
  }

  bool canReviewAtCurrentOutlet(
    StockConversionRow conversion,
    String? currentOutletId,
  ) {
    if (currentOutletId == null || currentOutletId.isEmpty) return true;
    return conversion.fromOutletId == currentOutletId;
  }

  bool canReceiveAtCurrentOutlet(
    StockConversionRow conversion,
    String? currentOutletId,
  ) {
    if (currentOutletId == null || currentOutletId.isEmpty) return true;
    return conversion.toOutletId == currentOutletId;
  }

  bool canShowReviewActionsFor(
    StockConversionRow conversion,
    String? currentOutletId,
  ) =>
      hasValidationPermission &&
      !isBlockedBySelfApprovalSod(conversion) &&
      canReviewAtCurrentOutlet(conversion, currentOutletId);

  bool canShowReceiveActionsFor(
    StockConversionRow conversion,
    String? currentOutletId,
  ) =>
      canReceiveDirectly &&
      !isBlockedBySelfReceiveSod(conversion) &&
      canReceiveAtCurrentOutlet(conversion, currentOutletId);

  bool get canShowVoidAction => canDeleteDirectly || enableSupervisorPin;

  bool needsSupervisorPinForApprove(StockConversionRow conversion) {
    if (!hasValidationPermission) return true;
    if (isBlockedBySelfApprovalSod(conversion)) return true;
    return false;
  }

  bool needsSupervisorPinForReceive(StockConversionRow conversion) {
    if (!canReceiveDirectly) return true;
    if (isBlockedBySelfReceiveSod(conversion)) return true;
    return false;
  }

  bool get isRootUser =>
      activeEmployee?['is_root_user'] == true ||
      activeEmployee?['is_root_user'] == 1;

  bool requiresForcedReceiptForDestination(
    DestinationOutletModel? destination,
  ) {
    if (destination == null || isRootUser) return false;
    return !destination.hasAccess;
  }

  bool canShowVoidActionFor(
    StockConversionRow conversion, {
    String? currentOutletId,
    List<String>? actorOutletIds,
  }) {
    final status = StockConversionStatus.fromValue(conversion.status);
    if (status == StockConversionStatus.requested &&
        currentOutletId != null &&
        currentOutletId.isNotEmpty) {
      if (conversion.fromOutletId != currentOutletId &&
          conversion.toOutletId != currentOutletId) {
        return false;
      }
      return canShowVoidAction;
    }
    if (conversion.isCrossOutlet &&
        conversion.status == StockConversionStatus.completed.value) {
      if (!isRootUser &&
          actorOutletIds != null &&
          !actorOutletIds.contains('*') &&
          !actorOutletIds.contains(conversion.toOutletId)) {
        return enableSupervisorPin;
      }
    }
    return canShowVoidAction;
  }

  bool needsSupervisorPinForVoidConversion(
    StockConversionRow conversion, {
    List<String>? actorOutletIds,
  }) {
    if (!canDeleteDirectly) return true;
    if (conversion.isCrossOutlet &&
        conversion.status == StockConversionStatus.completed.value) {
      if (isRootUser) return false;
      if (actorOutletIds != null &&
          !actorOutletIds.contains('*') &&
          !actorOutletIds.contains(conversion.toOutletId)) {
        return true;
      }
    }
    return false;
  }

  bool get needsSupervisorPinForVoid => !canDeleteDirectly;

  /// Whether the active employee can revise (edit & resubmit) a Rejected conversion.
  /// Mirrors Laravel `StockConversionService::resolveActionCapabilities`.
  bool canEditRejected(
    StockConversionRow conversion, {
    String? currentOutletId,
  }) {
    if (currentOutletId != null &&
        currentOutletId.isNotEmpty &&
        initiatorOutletIdOf(conversion) != currentOutletId) {
      return false;
    }
    final emp = activeEmployee;
    if (emp == null) return false;
    if (emp.isOwnerUser) return true;
    final isOwner =
        conversion.createdBy != null &&
        conversion.createdBy!.isNotEmpty &&
        conversion.createdBy == activeEmployeeId;
    if (isOwner) {
      return canCreate || canUpdate;
    }
    return sodSettings.allowNonOwnerRejectedEdit && canUpdate;
  }

  /// Whether the active employee can permanently delete a Rejected conversion.
  /// Mirrors Laravel `StockConversionService::resolveActionCapabilities`.
  bool canDeleteRejected(
    StockConversionRow conversion, {
    String? currentOutletId,
  }) {
    if (currentOutletId != null &&
        currentOutletId.isNotEmpty &&
        initiatorOutletIdOf(conversion) != currentOutletId) {
      return false;
    }
    final emp = activeEmployee;
    if (emp == null) return false;
    if (emp.isOwnerUser) return true;
    final isOwner =
        conversion.createdBy != null &&
        conversion.createdBy!.isNotEmpty &&
        conversion.createdBy == activeEmployeeId;
    if (isOwner) {
      return canCreate || canDeleteDirectly;
    }
    return sodSettings.allowNonOwnerRejectedDelete && canDeleteDirectly;
  }
}
