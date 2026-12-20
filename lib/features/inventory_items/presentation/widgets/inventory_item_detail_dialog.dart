import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/features/inventory_items/domain/inventory_item_models.dart';
import 'package:sollu_pos_client/features/inventory_items/presentation/providers/inventory_item_providers.dart';

/// 1:1 parity with Web `Inventory/Stock/Components/Detail.vue` (single-outlet scope).
class InventoryItemDetailDialog extends ConsumerStatefulWidget {
  final InventoryStockRow item;
  final String actorId;
  final bool localCanViewCost;
  final bool localCanUpdate;
  final VoidCallback onMutated;

  const InventoryItemDetailDialog({
    super.key,
    required this.item,
    required this.actorId,
    required this.localCanViewCost,
    required this.localCanUpdate,
    required this.onMutated,
  });

  static Future<void> show(
    BuildContext context, {
    required InventoryStockRow item,
    required String actorId,
    required bool localCanViewCost,
    required bool localCanUpdate,
    required VoidCallback onMutated,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => InventoryItemDetailDialog(
        item: item,
        actorId: actorId,
        localCanViewCost: localCanViewCost,
        localCanUpdate: localCanUpdate,
        onMutated: onMutated,
      ),
    );
  }

  @override
  ConsumerState<InventoryItemDetailDialog> createState() =>
      _InventoryItemDetailDialogState();
}

class _InventoryItemDetailDialogState
    extends ConsumerState<InventoryItemDetailDialog> {
  InventoryItemDetailPayload? _detail;
  bool _loading = true;
  bool _movementsLoading = false;
  bool _isMutating = false;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() => _loading = true);
    final payload = await ref
        .read(inventoryItemRepositoryProvider)
        .fetchItemDetail(
          id: widget.item.inventoryItemId,
          actorId: widget.actorId,
          fallbackRow: widget.item,
          localCanViewCost: widget.localCanViewCost,
          localCanUpdate: widget.localCanUpdate,
        );
    if (!mounted) return;
    setState(() {
      _detail = payload;
      _loading = false;
    });
  }

  Future<void> _changeMovementsPage(int page) async {
    final detail = _detail;
    if (detail == null || detail.isOfflineFallback) return;
    setState(() => _movementsLoading = true);
    final nextPage = await ref
        .read(inventoryItemRepositoryProvider)
        .fetchMovements(
          id: detail.itemId,
          actorId: widget.actorId,
          page: page,
        );
    if (!mounted) return;
    setState(() {
      if (nextPage != null) {
        _detail = InventoryItemDetailPayload(
          itemId: detail.itemId,
          name: detail.name,
          sku: detail.sku,
          barcode: detail.barcode,
          itemType: detail.itemType,
          isActive: detail.isActive,
          trackInventory: detail.trackInventory,
          uomLabel: detail.uomLabel,
          categoryName: detail.categoryName,
          outletName: detail.outletName,
          currentBalance: detail.currentBalance,
          movements: nextPage,
          canViewCost: detail.canViewCost,
          canUpdate: detail.canUpdate,
          isOfflineFallback: detail.isOfflineFallback,
        );
      }
      _movementsLoading = false;
    });
  }

  Future<void> _openEditMinimumStock() async {
    final detail = _detail;
    final bal = detail?.currentBalance;
    if (detail == null || bal == null) return;

    final controller = TextEditingController(
      text: formatStockQty(bal.minimumStock),
    );
    final parsed = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Minimum Stok • ${bal.outletName}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
          ],
          decoration: InputDecoration(
            labelText: 'Batas Minimum Stok (${detail.uomLabel})',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = double.tryParse(controller.text.trim());
              if (value == null || value < 0) return;
              Navigator.of(ctx).pop(value);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (parsed == null) return;

    setState(() => _isMutating = true);
    final res = await ref
        .read(inventoryItemRepositoryProvider)
        .updateMinimumStock(
          id: bal.balanceId.isNotEmpty ? bal.balanceId : detail.itemId,
          actorId: widget.actorId,
          minimumStock: parsed,
        );
    if (!mounted) return;
    setState(() => _isMutating = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
      ),
    );
    if (res.success) {
      widget.onMutated();
      await _loadDetail();
    }
  }

  Future<void> _reactivateTracking() async {
    final detail = _detail;
    if (detail == null) return;
    setState(() => _isMutating = true);
    final res = await ref
        .read(inventoryItemRepositoryProvider)
        .toggleTracking(
          id: detail.itemId,
          actorId: widget.actorId,
          isActive: true,
        );
    if (!mounted) return;
    setState(() => _isMutating = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
      ),
    );
    if (res.success) {
      widget.onMutated();
      await _loadDetail();
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    final canViewCost = detail?.canViewCost ?? widget.localCanViewCost;
    final canUpdate =
        (detail?.canUpdate ?? widget.localCanUpdate) &&
        !(detail?.isOfflineFallback ?? true);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: SolluColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760, maxHeight: 740),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          detail?.name ?? widget.item.itemName,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            if ((detail?.sku ?? widget.item.sku) != null)
                              'SKU: ${detail?.sku ?? widget.item.sku}',
                            if ((detail?.categoryName ??
                                    widget.item.categoryName) !=
                                null)
                              (detail?.categoryName ??
                                  widget.item.categoryName)!,
                            if (detail != null) detail.outletName,
                          ].join(' • '),
                          style: const TextStyle(
                            fontSize: 12,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Expanded(
                child: _loading || detail == null
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (detail.isOfflineFallback)
                              Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: SolluColors.warning.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: SolluColors.warning.withValues(
                                      alpha: 0.35,
                                    ),
                                  ),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.wifi_off_rounded,
                                      size: 16,
                                      color: SolluColors.warning,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Mode Offline: menampilkan saldo lokal perangkat. Riwayat mutasi & pengubahan batas minimum membutuhkan koneksi server.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: SolluColors.warning,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            _buildHeaderCard(
                              detail,
                              canViewCost: canViewCost,
                              canUpdate: canUpdate,
                            ),
                            const SizedBox(height: 16),
                            _buildMovementsSection(
                              detail,
                              canViewCost: canViewCost,
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard(
    InventoryItemDetailPayload detail, {
    required bool canViewCost,
    required bool canUpdate,
  }) {
    final bal = detail.currentBalance;
    final stockColor = bal == null
        ? SolluColors.textMuted
        : (bal.isOutOfStock
              ? SolluColors.danger
              : (bal.isLowStock ? SolluColors.warning : SolluColors.textDark));
    final statusLabel = bal == null
        ? '-'
        : (bal.isOutOfStock ? 'Habis' : (bal.isLowStock ? 'Menipis' : 'Aman'));
    final statusColor = bal == null
        ? SolluColors.textMuted
        : (bal.isOutOfStock
              ? SolluColors.danger
              : (bal.isLowStock ? SolluColors.warning : SolluColors.success));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SolluColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SolluColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _metaPill('SKU', detail.sku ?? '-'),
              if (detail.barcode != null && detail.barcode!.isNotEmpty)
                _metaPill('Barcode', detail.barcode!),
              _metaPill('Kategori', detail.categoryName ?? '-'),
              _metaPill(
                'Tipe',
                detail.itemType == 'raw_material' ? 'Bahan Baku' : 'Produk',
              ),
              if (detail.isTrackingInactive && canUpdate)
                OutlinedButton.icon(
                  onPressed: _isMutating ? null : _reactivateTracking,
                  icon: const Icon(Icons.check_rounded, size: 14),
                  label: const Text('Aktifkan Lacak Stok'),
                ),
            ],
          ),
          if (bal != null) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            bal.outletName,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: SolluColors.textMuted,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              statusLabel,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: statusColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            bal.currentStockFormatted,
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: stockColor,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            detail.uomLabel,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: SolluColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (canUpdate)
                  OutlinedButton.icon(
                    onPressed: _isMutating ? null : _openEditMinimumStock,
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: Text('Min: ${bal.minimumStockFormatted} • Ubah'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SolluColors.textDark,
                      side: const BorderSide(color: SolluColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: SolluColors.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: SolluColors.border),
                    ),
                    child: Text(
                      'Min: ${bal.minimumStockFormatted} ${detail.uomLabel}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
            if (canViewCost) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _valuationTile(
                      label: 'Beli Terakhir',
                      value: bal.lastPurchaseCost != null
                          ? '${CurrencyFormatter.format(bal.lastPurchaseCost!.round())}/${detail.uomLabel}'
                          : '-',
                      subtitle: bal.lastPurchasedAt != null
                          ? DateFormat('dd MMM yyyy').format(bal.lastPurchasedAt!)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _valuationTile(
                      label: 'HPP Rata-rata',
                      value: (bal.averageCost ?? 0) > 0
                          ? '${CurrencyFormatter.format(bal.averageCost!.round())}/${detail.uomLabel}'
                          : '-',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _valuationTile(
                      label: 'Nilai Stok',
                      value: CurrencyFormatter.format(
                        (bal.totalValue ?? 0).round(),
                      ),
                      valueColor: SolluColors.success,
                    ),
                  ),
                ],
              ),
            ],
          ] else ...[
            const SizedBox(height: 10),
            const Text(
              'Belum ada saldo stok aktif pada outlet ini.',
              style: TextStyle(fontSize: 12, color: SolluColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMovementsSection(
    InventoryItemDetailPayload detail, {
    required bool canViewCost,
  }) {
    final movs = detail.movements;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.history_rounded,
                  size: 16,
                  color: SolluColors.textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  'Riwayat Mutasi • ${detail.outletName}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.textDark,
                  ),
                ),
              ],
            ),
            if (movs.total > 0)
              Text(
                '${movs.total} catatan',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: SolluColors.textMuted,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (detail.isOfflineFallback)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: SolluColors.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SolluColors.border),
            ),
            child: const Center(
              child: Text(
                'Riwayat mutasi hanya tersedia saat terhubung ke server.',
                style: TextStyle(fontSize: 12.5, color: SolluColors.textMuted),
              ),
            ),
          )
        else if (_movementsLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (movs.data.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: SolluColors.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SolluColors.border),
            ),
            child: const Center(
              child: Text(
                'Belum ada riwayat mutasi stok untuk barang ini.',
                style: TextStyle(fontSize: 12.5, color: SolluColors.textMuted),
              ),
            ),
          )
        else ...[
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SolluColors.border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: movs.data.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, idx) {
                final m = movs.data[idx];
                final isIncoming = m.qtyChange >= 0;
                final dateObj = m.effectiveAt ?? m.createdAt;
                final dateStr = dateObj != null
                    ? DateFormat('dd MMM yyyy HH:mm').format(dateObj)
                    : '-';
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  m.movementType,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: SolluColors.textDark,
                                  ),
                                ),
                                if (m.sourceDocumentNumber != null &&
                                    m.sourceDocumentNumber!.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: SolluColors.surfaceMuted,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      m.sourceDocumentNumber!,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontFamily: 'monospace',
                                        color: SolluColors.textDark,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            if (m.description != null &&
                                m.description!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  m.description!,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: SolluColors.textMuted,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 2),
                            Text(
                              '$dateStr${m.creatorName != null ? ' • ${m.creatorName}' : ''}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: SolluColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${isIncoming ? '+' : ''}${m.qtyChangeFormatted} ${detail.uomLabel}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: isIncoming
                                  ? SolluColors.success
                                  : SolluColors.danger,
                            ),
                          ),
                          Text(
                            '${m.stockBeforeFormatted} → ${m.stockAfterFormatted}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: SolluColors.textMuted,
                            ),
                          ),
                          if (canViewCost && m.unitCost != null)
                            Text(
                              '@ ${CurrencyFormatter.format(m.unitCost!.round())}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: SolluColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (movs.lastPage > 1) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: movs.currentPage > 1
                      ? () => _changeMovementsPage(movs.currentPage - 1)
                      : null,
                  child: const Text('Sebelumnya'),
                ),
                Text(
                  'Hal ${movs.currentPage} / ${movs.lastPage}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: SolluColors.textMuted,
                  ),
                ),
                TextButton(
                  onPressed: movs.currentPage < movs.lastPage
                      ? () => _changeMovementsPage(movs.currentPage + 1)
                      : null,
                  child: const Text('Berikutnya'),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }

  Widget _metaPill(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: SolluColors.surface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: SolluColors.border),
      ),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 11.5, color: SolluColors.textDark),
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(color: SolluColors.textMuted),
            ),
            TextSpan(
              text: value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _valuationTile({
    required String label,
    required String value,
    String? subtitle,
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: SolluColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SolluColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: SolluColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: valueColor ?? SolluColors.textDark,
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 10,
                color: SolluColors.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}
