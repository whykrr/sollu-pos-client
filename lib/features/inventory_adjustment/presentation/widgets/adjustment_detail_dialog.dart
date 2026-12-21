import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:sollu_pos_client/core/enums/stock_adjustment_enums.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/data/stock_adjustment_pdf_service.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/domain/stock_adjustment_models.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/providers/stock_adjustment_providers.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/widgets/adjustment_form_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

/// Stock Adjustment detail modal — 1:1 parity with `AdjustmentDetailPopUp.vue`.
class AdjustmentDetailDialog extends ConsumerStatefulWidget {
  final String adjustmentId;

  const AdjustmentDetailDialog({super.key, required this.adjustmentId});

  static Future<bool?> show(
    BuildContext context, {
    required String adjustmentId,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => AdjustmentDetailDialog(adjustmentId: adjustmentId),
    );
  }

  @override
  ConsumerState<AdjustmentDetailDialog> createState() =>
      _AdjustmentDetailDialogState();
}

class _AdjustmentDetailDialogState
    extends ConsumerState<AdjustmentDetailDialog> {
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
      ref
          .read(stockAdjustmentRepositoryProvider)
          .fetchRemoteAdjustmentDetail(widget.adjustmentId, actorId: actorId);
    });
  }

  Future<String?> _promptReason({
    required String title,
    required String description,
    required String label,
    required String hint,
    required String confirmText,
  }) async {
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: SolluColors.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: ctrl,
                  maxLines: 3,
                  autofocus: true,
                  onChanged: (_) => setModalState(() {}),
                  decoration: InputDecoration(
                    hintText: hint,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: ctrl.text.trim().isEmpty
                  ? null
                  : () => Navigator.of(ctx).pop(ctrl.text.trim()),
              style: ElevatedButton.styleFrom(
                backgroundColor: SolluColors.danger,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: Text(confirmText),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    return res;
  }

  Future<void> _handleApprove(
    StockAdjustmentWithItems detail,
    InventoryAdjustmentAccessPolicy policy,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Persetujuan'),
        content: const Text(
          'Apakah kamu yakin ingin menyetujui penyesuaian ini? Stok barang akan segera diperbarui.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Ya, Setujui'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final needsPin = policy.needsSupervisorPinForApprove(detail.header);
    final auth = await authorizeInventoryAction(
      context,
      needsSupervisorPin: needsPin,
      actionTitle: 'Setujui Penyesuaian Stok',
      requiredPermission: InventoryAdjustmentPermissions.validate,
      excludeEmployeeId: policy.sodSettings.isStockAdjustmentSupervisionEnabled
          ? detail.header.createdBy
          : null,
      allowOwnerBypass: policy.sodSettings.allowOwnerBypass,
    );
    if (!auth.authorized || !mounted) return;

    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString() ?? '';
    setState(() => _isProcessing = true);
    final res = await ref
        .read(stockAdjustmentRepositoryProvider)
        .approveAdjustment(
          adjustmentId: detail.header.id,
          actorId: actorId,
          supervisorId: auth.supervisorId,
          supervisorPin: auth.supervisorPin,
        );
    if (!mounted) return;
    setState(() => _isProcessing = false);
    _showResultSnack(res);
    if (res.success) Navigator.of(context).pop(true);
  }

  Future<void> _handleReject(
    StockAdjustmentWithItems detail,
    InventoryAdjustmentAccessPolicy policy,
  ) async {
    final reason = await _promptReason(
      title: 'Tolak Penyesuaian Stok',
      description:
          'Penyesuaian stok yang ditolak tidak akan memotong atau menambah stok gudang.',
      label: 'Alasan Penolakan',
      hint: 'Tuliskan alasan mengapa penyesuaian ini ditolak...',
      confirmText: 'Tolak Penyesuaian',
    );
    if (reason == null || !mounted) return;

    final needsPin = policy.needsSupervisorPinForApprove(detail.header);
    final auth = await authorizeInventoryAction(
      context,
      needsSupervisorPin: needsPin,
      actionTitle: 'Tolak Penyesuaian Stok',
      requiredPermission: InventoryAdjustmentPermissions.validate,
      excludeEmployeeId: policy.sodSettings.isStockAdjustmentSupervisionEnabled
          ? detail.header.createdBy
          : null,
      allowOwnerBypass: policy.sodSettings.allowOwnerBypass,
    );
    if (!auth.authorized || !mounted) return;

    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString() ?? '';
    setState(() => _isProcessing = true);
    final res = await ref
        .read(stockAdjustmentRepositoryProvider)
        .rejectAdjustment(
          adjustmentId: detail.header.id,
          actorId: actorId,
          notes: reason,
          supervisorId: auth.supervisorId,
          supervisorPin: auth.supervisorPin,
        );
    if (!mounted) return;
    setState(() => _isProcessing = false);
    _showResultSnack(res);
    if (res.success) Navigator.of(context).pop(true);
  }

  Future<void> _handleDeleteRejected(StockAdjustmentWithItems detail) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Penyesuaian Stok Ditolak?'),
        content: Text(
          'Dokumen ${detail.header.adjustmentNumber} akan dihapus secara permanen. Tindakan ini memerlukan koneksi internet.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.danger,
              foregroundColor: Colors.white,
              elevation: 0,
            ),
            child: const Text('Ya, Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString() ?? '';
    setState(() => _isProcessing = true);
    final res = await ref
        .read(stockAdjustmentRepositoryProvider)
        .deleteDraftAdjustment(
          adjustmentId: detail.header.id,
          actorId: actorId,
        );
    if (!mounted) return;
    setState(() => _isProcessing = false);
    _showResultSnack(res);
    if (res.success) Navigator.of(context).pop(true);
  }

  Future<void> _handleReviseRejected(StockAdjustmentWithItems detail) async {
    final updated = await AdjustmentFormDialog.show(
      context,
      existing: detail,
    );
    if (updated == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _handleVoid(
    StockAdjustmentWithItems detail,
    InventoryAdjustmentAccessPolicy policy,
  ) async {
    final reason = await _promptReason(
      title: 'Konfirmasi Pembatalan (Void)',
      description:
          'Membatalkan (Void) penyesuaian stok akan mengembalikan pergerakan stok ke kondisi awal.',
      label: 'Alasan Pembatalan (Void)',
      hint: 'Tulis alasan pembatalan dokumen...',
      confirmText: 'Batalkan Dokumen',
    );
    if (reason == null || !mounted) return;

    // Per user decision: permitted users execute Void directly WITHOUT PIN re-prompt.
    final auth = await authorizeInventoryAction(
      context,
      needsSupervisorPin: policy.needsSupervisorPinForVoid,
      actionTitle: 'Void Penyesuaian Stok',
      requiredPermission: InventoryAdjustmentPermissions.delete,
    );
    if (!auth.authorized || !mounted) return;

    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString() ?? '';
    setState(() => _isProcessing = true);
    final res = await ref
        .read(stockAdjustmentRepositoryProvider)
        .voidAdjustment(
          adjustmentId: detail.header.id,
          actorId: actorId,
          reason: reason,
          supervisorId: auth.supervisorId,
          supervisorPin: auth.supervisorPin,
        );
    if (!mounted) return;
    setState(() => _isProcessing = false);
    _showResultSnack(res);
    if (res.success) Navigator.of(context).pop(true);
  }

  Future<void> _handlePrintMenu(StockAdjustmentWithItems detail) async {
    final profile = ref.read(outletProfileProvider);
    final settings = ref.read(outletSettingsProvider);
    final outletName =
        detail.header.outletName ?? profile?['name']?.toString() ?? 'Outlet';
    final outletAddress = profile?['address']?.toString();
    final outletPhone = profile?['phone']?.toString();
    final paperSize = settings?['paperSize']?.toString() ?? '58mm';

    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text(
          'Cetak Berita Acara',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop('a4'),
            child: const ListTile(
              dense: true,
              leading: Icon(Icons.picture_as_pdf, color: SolluColors.danger),
              title: Text(
                'Berita Acara A4 (PDF)',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text('Preview, simpan PDF, atau cetak ke printer A4'),
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop('thermal'),
            child: ListTile(
              dense: true,
              leading: const Icon(
                Icons.receipt_long,
                color: SolluColors.primary,
              ),
              title: const Text(
                'Bukti Struk Thermal',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text('Format ringkas kertas $paperSize kasir'),
            ),
          ),
        ],
      ),
    );

    if (choice == 'a4') {
      await StockAdjustmentPdfService.previewOrPrintA4(
        detail: detail,
        outletName: outletName,
        outletAddress: outletAddress,
        outletPhone: outletPhone,
      );
    } else if (choice == 'thermal') {
      await StockAdjustmentPdfService.previewOrPrintThermal(
        detail: detail,
        outletName: outletName,
        paperSize: paperSize,
      );
    }
  }

  void _showResultSnack(AdjustmentActionResult res) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(
      stockAdjustmentDetailProvider(widget.adjustmentId),
    );
    final policy = ref.watch(inventoryAdjustmentPolicyProvider);

    return Dialog(
      backgroundColor: SolluColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 700),
        child: detailAsync.when(
          loading: () => const SizedBox(
            height: 240,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Gagal memuat detail: $e'),
          ),
          data: (detail) {
            if (detail == null) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Dokumen tidak ditemukan.'),
              );
            }
            return _buildContent(detail, policy);
          },
        ),
      ),
    );
  }

  Widget _buildContent(
    StockAdjustmentWithItems detail,
    InventoryAdjustmentAccessPolicy policy,
  ) {
    final header = detail.header;
    final status = detail.statusEnum;
    final dateFmt = DateFormat('dd MMM yyyy HH:mm');
    final showStockCols =
        status == AdjustmentStatus.approved ||
        status == AdjustmentStatus.voided;

    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Detail Penyesuaian Stok',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.textDark,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, size: 20),
                color: SolluColors.textMuted,
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: SolluColors.border),

        // Body
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Conditional Document Progress Stepper & Alert Banner
                if (detail.showProgressStepper) ...[
                  _buildProgressStepper(detail),
                  const SizedBox(height: 14),
                ],

                // Info Grid
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: SolluColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: SolluColors.border),
                  ),
                  child: Wrap(
                    spacing: 24,
                    runSpacing: 12,
                    children: [
                      _infoCell('Nomor Dokumen', header.adjustmentNumber, bold: true),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Status',
                            style: TextStyle(
                              fontSize: 11,
                              color: SolluColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 3),
                          _statusBadge(status),
                        ],
                      ),
                      _infoCell('Tanggal Dibuat', dateFmt.format(header.createdAt)),
                      _infoCell('Dibuat Oleh', header.creatorName ?? '-'),
                      _infoCell('Outlet', header.outletName ?? '-'),
                      if (header.approverName != null &&
                          header.approverName!.isNotEmpty)
                        _infoCell(
                          'Diproses Oleh',
                          '${header.approverName}${header.approvedAt != null ? ' (${dateFmt.format(header.approvedAt!)})' : ''}',
                        ),
                      if (header.notes != null && header.notes!.isNotEmpty)
                        SizedBox(
                          width: double.infinity,
                          child: _infoCell('Catatan', header.notes!),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                const Text(
                  'Daftar Barang Penyesuaian',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),

                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: SolluColors.border),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 680),
                      child: DataTable(
                        headingRowHeight: 38,
                        dataRowMinHeight: 46,
                        dataRowMaxHeight: 58,
                        headingRowColor: WidgetStateProperty.all(
                          SolluColors.background,
                        ),
                        columnSpacing: 16,
                        horizontalMargin: 12,
                        columns: [
                          const DataColumn(label: Text('Barang', style: _thStyle)),
                          const DataColumn(label: Text('Alasan', style: _thStyle)),
                          const DataColumn(
                            label: Text('Perubahan Qty', style: _thStyle),
                            numeric: true,
                          ),
                          if (showStockCols) ...[
                            const DataColumn(
                              label: Text('Stok Sebelum', style: _thStyle),
                              numeric: true,
                            ),
                            const DataColumn(
                              label: Text('Stok Sesudah', style: _thStyle),
                              numeric: true,
                            ),
                          ],
                          const DataColumn(label: Text('Catatan', style: _thStyle)),
                        ],
                        rows: detail.items.map((item) {
                          final isPos = item.qtyChange > 0;
                          return DataRow(
                            cells: [
                              DataCell(
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      item.itemName,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                        color: SolluColors.textDark,
                                      ),
                                    ),
                                    Text(
                                      'SKU: ${item.sku ?? '-'} • ${item.uom}',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: SolluColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              DataCell(
                                Text(
                                  AdjustmentReason.labelOf(item.reason),
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              DataCell(
                                Text(
                                  '${isPos ? '+' : ''}${StockAdjustmentPdfService.formatQty(item.qtyChange)}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                    color: isPos
                                        ? SolluColors.success
                                        : SolluColors.danger,
                                  ),
                                ),
                              ),
                              if (showStockCols) ...[
                                DataCell(
                                  Text(
                                    StockAdjustmentPdfService.formatQty(
                                      item.stockBefore,
                                    ),
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                                DataCell(
                                  Text(
                                    StockAdjustmentPdfService.formatQty(
                                      item.stockAfter,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                              DataCell(
                                Text(
                                  item.description?.isNotEmpty == true
                                      ? item.description!
                                      : '-',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: SolluColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const Divider(height: 1, color: SolluColors.border),

        // Footer Actions
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              // Left destructive action (official docs only; drafts live in Pusat Draf)
              if (status == AdjustmentStatus.rejected &&
                  policy.canDeleteRejected(header) &&
                  !header.isOffline)
                TextButton.icon(
                  onPressed: _isProcessing
                      ? null
                      : () => _handleDeleteRejected(detail),
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Hapus'),
                  style: TextButton.styleFrom(
                    foregroundColor: SolluColors.danger,
                    minimumSize: const Size(86, 42),
                  ),
                )
              else if (status == AdjustmentStatus.approved &&
                  policy.canShowVoidAction &&
                  !header.isOffline)
                TextButton.icon(
                  onPressed: (_isProcessing || policy.isStockFrozen)
                      ? null
                      : () => _handleVoid(detail, policy),
                  icon: const Icon(Icons.block, size: 16),
                  label: const Text('Void'),
                  style: TextButton.styleFrom(
                    foregroundColor: SolluColors.danger,
                    minimumSize: const Size(86, 42),
                  ),
                ),

              // Print Berita Acara
              if (policy.canView)
                OutlinedButton.icon(
                  onPressed: _isProcessing
                      ? null
                      : () => _handlePrintMenu(detail),
                  icon: const Icon(
                    Icons.picture_as_pdf_outlined,
                    size: 16,
                    color: SolluColors.danger,
                  ),
                  label: const Text('Cetak Berita Acara'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SolluColors.textDark,
                    side: const BorderSide(color: SolluColors.border),
                    minimumSize: const Size(140, 42),
                  ),
                ),

              TextButton(
                onPressed: _isProcessing
                    ? null
                    : () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: SolluColors.textMuted,
                  minimumSize: const Size(74, 42),
                ),
                child: const Text('Tutup'),
              ),

              // Revise when Rejected (online-only)
              if (status == AdjustmentStatus.rejected &&
                  policy.canEditRejected(header) &&
                  !header.isOffline)
                ElevatedButton.icon(
                  onPressed: (_isProcessing || policy.isStockFrozen)
                      ? null
                      : () => _handleReviseRejected(detail),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Revisi'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SolluColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(104, 42),
                  ),
                ),

              // Reject & Approve when PendingApproval (drafts live in Pusat Draf)
              if (status == AdjustmentStatus.pendingApproval &&
                  policy.canShowReviewActionsFor(header) &&
                  !header.isOffline) ...[
                ElevatedButton.icon(
                  onPressed: _isProcessing
                      ? null
                      : () => _handleReject(detail, policy),
                  icon: const Icon(Icons.close, size: 16),
                  label: const Text('Tolak'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SolluColors.danger,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(94, 42),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: (_isProcessing || policy.isStockFrozen)
                      ? null
                      : () => _handleApprove(detail, policy),
                  icon: const Icon(Icons.check, size: 16),
                  label: const Text('Setujui'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SolluColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(104, 42),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressStepper(StockAdjustmentWithItems detail) {
    final header = detail.header;
    final status = detail.statusEnum;
    final dateFmt = DateFormat('dd MMM yyyy HH:mm');

    if (status == AdjustmentStatus.voided) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF3C7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFFDE68A)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.block, color: SolluColors.warning, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Dokumen Dibatalkan (Void)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: SolluColors.textDark,
                    ),
                  ),
                  if (header.voidReason != null &&
                      header.voidReason!.isNotEmpty)
                    Text(
                      'Alasan: ${header.voidReason}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: SolluColors.textDark,
                      ),
                    ),
                  if (header.voidedByName != null || header.voidedAt != null)
                    Text(
                      'Oleh ${header.voidedByName ?? '-'}${header.voidedAt != null ? ' • ${dateFmt.format(header.voidedAt!)}' : ''}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: SolluColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (status == AdjustmentStatus.rejected) {
      final reasonText =
          (header.rejectionReason != null &&
              header.rejectionReason!.trim().isNotEmpty)
          ? header.rejectionReason!
          : (header.notes ?? '');
      final rejecterText = header.rejecterName ?? header.approverName;
      final rejectedAtValue = header.rejectedAt ?? header.approvedAt;
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFFECACA)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.cancel_outlined,
              color: SolluColors.danger,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Pengajuan Ditolak',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: SolluColors.danger,
                    ),
                  ),
                  if (reasonText.isNotEmpty)
                    Text(
                      'Alasan: $reasonText',
                      style: const TextStyle(
                        fontSize: 12,
                        color: SolluColors.textDark,
                      ),
                    ),
                  if (rejecterText != null || rejectedAtValue != null)
                    Text(
                      'Oleh ${rejecterText ?? '-'}${rejectedAtValue != null ? ' • ${dateFmt.format(rejectedAtValue)}' : ''}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: SolluColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final activeIdx = switch (status) {
      AdjustmentStatus.draft => 0,
      AdjustmentStatus.pendingApproval => 1,
      _ => 2,
    };
    const steps = ['Draf', 'Pengajuan', 'Selesai'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: SolluColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SolluColors.border),
      ),
      child: Row(
        children: [
          for (int i = 0; i < steps.length; i++) ...[
            if (i > 0)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  color: i <= activeIdx
                      ? SolluColors.primary
                      : SolluColors.border,
                ),
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 11,
                  backgroundColor: i <= activeIdx
                      ? SolluColors.primary
                      : SolluColors.border,
                  child: i < activeIdx
                      ? const Icon(Icons.check, size: 13, color: Colors.white)
                      : Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: i <= activeIdx
                                ? Colors.white
                                : SolluColors.textMuted,
                          ),
                        ),
                ),
                const SizedBox(width: 6),
                Text(
                  steps[i],
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: i == activeIdx
                        ? FontWeight.bold
                        : FontWeight.w500,
                    color: i <= activeIdx
                        ? SolluColors.textDark
                        : SolluColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoCell(String label, String value, {bool bold = false}) {
    return SizedBox(
      width: 220,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: SolluColors.textMuted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.w500,
              color: SolluColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(AdjustmentStatus status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: status.backgroundColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: status.borderColor),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: status.textColor,
        ),
      ),
    );
  }

  static const TextStyle _thStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.bold,
    color: SolluColors.textMuted,
  );
}
