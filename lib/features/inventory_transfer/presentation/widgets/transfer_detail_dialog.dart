import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:sollu_pos_client/core/enums/stock_transfer_enums.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/widgets/inventory/initiation_type_selector.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/providers/stock_adjustment_providers.dart'
    show authorizeInventoryAction;
import 'package:sollu_pos_client/features/inventory_transfer/data/stock_transfer_pdf_service.dart';
import 'package:sollu_pos_client/features/inventory_transfer/domain/stock_transfer_models.dart';
import 'package:sollu_pos_client/features/inventory_transfer/presentation/providers/stock_transfer_providers.dart';
import 'package:sollu_pos_client/features/inventory_transfer/presentation/widgets/transfer_form_dialog.dart';
import 'package:sollu_pos_client/features/inventory_transfer/presentation/widgets/transfer_receive_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

/// Stock Transfer detail modal — 1:1 parity with `TransferDetail.vue`.
class TransferDetailDialog extends ConsumerStatefulWidget {
  final String transferId;

  const TransferDetailDialog({super.key, required this.transferId});

  static Future<bool?> show(
    BuildContext context, {
    required String transferId,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => TransferDetailDialog(transferId: transferId),
    );
  }

  @override
  ConsumerState<TransferDetailDialog> createState() =>
      _TransferDetailDialogState();
}

class _TransferDetailDialogState extends ConsumerState<TransferDetailDialog> {
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
      ref
          .read(stockTransferRepositoryProvider)
          .fetchRemoteTransferDetail(widget.transferId, actorId: actorId);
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
                const SizedBox(height: 10),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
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
    StockTransferWithItems detail,
    InventoryTransferAccessPolicy policy,
  ) async {
    List<({String id, double qty, String? fulfillmentNote})>? adjustedItems;
    if (policy.canAdjustFulfillment(detail.header)) {
      final result = await _promptFulfillmentAdjustment(detail);
      if (result == null || !mounted) return;
      adjustedItems = result;
    }

    final auth = await authorizeInventoryAction(
      context,
      needsSupervisorPin: policy.needsSupervisorPinForApprove(detail.header),
      actionTitle: detail.statusEnum == StockTransferStatus.requested
          ? 'Otorisasi Validasi Permintaan Stok'
          : 'Otorisasi Persetujuan Mutasi',
      requiredPermission: InventoryTransferPermissions.validate,
      excludeEmployeeId: policy.isBlockedBySelfApprovalSod(detail.header)
          ? policy.activeEmployeeId
          : null,
      allowOwnerBypass: policy.sodSettings.allowOwnerBypass,
    );
    if (!auth.authorized || !mounted) return;

    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
    if (actorId == null) return;

    setState(() => _isProcessing = true);
    final res = await ref
        .read(stockTransferRepositoryProvider)
        .approveTransfer(
          id: detail.header.id,
          actorId: actorId,
          supervisorId: auth.supervisorId,
          supervisorPin: auth.supervisorPin,
          adjustedItems: adjustedItems,
        );
    if (!mounted) return;
    setState(() => _isProcessing = false);
    _showResult(res);
  }

  Future<List<({String id, double qty, String? fulfillmentNote})>?>
  _promptFulfillmentAdjustment(StockTransferWithItems detail) async {
    final qtyCtrls = <String, TextEditingController>{};
    final noteCtrls = <String, TextEditingController>{};
    for (final item in detail.items) {
      final maxQty = item.qtyRequested ?? item.qty;
      qtyCtrls[item.id] = TextEditingController(
        text: StockTransferPdfService.formatQty(maxQty),
      );
      noteCtrls[item.id] = TextEditingController(
        text: item.fulfillmentNote ?? '',
      );
    }

    String? validationError;
    final res =
        await showDialog<
          List<({String id, double qty, String? fulfillmentNote})>
        >(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setModalState) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              title: const Text(
                'Validasi & Penyesuaian Qty Kirim',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: 520,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Anda dapat menurunkan jumlah kirim apabila stok gudang terbatas (0 < Qty ≤ Qty Diminta).',
                      style: TextStyle(
                        fontSize: 12,
                        color: SolluColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 320),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: detail.items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final item = detail.items[idx];
                          final maxQty = item.qtyRequested ?? item.qty;
                          return Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: SolluColors.background,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: SolluColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${item.name} (Diminta: ${StockTransferPdfService.formatQty(maxQty)} ${item.uom})',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    SizedBox(
                                      width: 110,
                                      child: TextField(
                                        controller: qtyCtrls[item.id],
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        decoration: InputDecoration(
                                          labelText: 'Qty Kirim',
                                          isDense: true,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: TextField(
                                        controller: noteCtrls[item.id],
                                        decoration: InputDecoration(
                                          labelText:
                                              'Catatan penyesuaian (opsional)',
                                          isDense: true,
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                        ),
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
                    if (validationError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        validationError!,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: SolluColors.danger,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final out =
                        <({String id, double qty, String? fulfillmentNote})>[];
                    for (final item in detail.items) {
                      final maxQty = item.qtyRequested ?? item.qty;
                      final parsed =
                          double.tryParse(
                            qtyCtrls[item.id]!.text.replaceAll(',', '.'),
                          ) ??
                          0.0;
                      if (parsed <= 0 || parsed > maxQty + 0.0001) {
                        setModalState(() {
                          validationError =
                              'Qty ${item.name} harus > 0 dan ≤ ${StockTransferPdfService.formatQty(maxQty)}.';
                        });
                        return;
                      }
                      final note = noteCtrls[item.id]!.text.trim();
                      out.add((
                        id: item.id,
                        qty: parsed,
                        fulfillmentNote: note.isEmpty ? null : note,
                      ));
                    }
                    Navigator.of(ctx).pop(out);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SolluColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                  ),
                  child: const Text('Validasi & Kirim'),
                ),
              ],
            ),
          ),
        );

    for (final c in qtyCtrls.values) {
      c.dispose();
    }
    for (final c in noteCtrls.values) {
      c.dispose();
    }
    return res;
  }

  Future<void> _handleReject(
    StockTransferWithItems detail,
    InventoryTransferAccessPolicy policy,
  ) async {
    final notes = await _promptReason(
      title: 'Tolak Pengajuan Mutasi',
      description: 'Berikan alasan penolakan mutasi stok ini.',
      label: 'Alasan Penolakan',
      hint: 'Misal: Stok asal dibutuhkan untuk pesanan outlet.',
      confirmText: 'Tolak Mutasi',
    );
    if (notes == null || !mounted) return;

    final auth = await authorizeInventoryAction(
      context,
      needsSupervisorPin: policy.needsSupervisorPinForApprove(detail.header),
      actionTitle: 'Otorisasi Penolakan Mutasi',
      requiredPermission: InventoryTransferPermissions.validate,
      excludeEmployeeId: policy.isBlockedBySelfApprovalSod(detail.header)
          ? policy.activeEmployeeId
          : null,
      allowOwnerBypass: policy.sodSettings.allowOwnerBypass,
    );
    if (!auth.authorized || !mounted) return;

    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
    if (actorId == null) return;

    setState(() => _isProcessing = true);
    final res = await ref
        .read(stockTransferRepositoryProvider)
        .rejectTransfer(
          id: detail.header.id,
          actorId: actorId,
          notes: notes,
          supervisorId: auth.supervisorId,
          supervisorPin: auth.supervisorPin,
        );
    if (!mounted) return;
    setState(() => _isProcessing = false);
    _showResult(res);
  }

  Future<void> _handleDeleteRejected(StockTransferWithItems detail) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Mutasi Stok Ditolak?'),
        content: Text(
          'Dokumen ${detail.header.transferNumber} akan dihapus secara permanen. Tindakan ini memerlukan koneksi internet.',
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

    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
    if (actorId == null || actorId.isEmpty) return;

    setState(() => _isProcessing = true);
    final res = await ref
        .read(stockTransferRepositoryProvider)
        .deleteDraft(id: detail.header.id, actorId: actorId);
    if (!mounted) return;
    setState(() => _isProcessing = false);
    _showResult(res, closeOnSuccess: true);
  }

  Future<void> _handleVoid(
    StockTransferWithItems detail,
    InventoryTransferAccessPolicy policy,
    List<String>? actorOutletIds,
  ) async {
    final reason = await _promptReason(
      title: 'Batalkan (Void) Mutasi Stok',
      description:
          'Mutasi pembalik (storno) akan diterbitkan untuk mengembalikan stok ke posisi semula.',
      label: 'Alasan Pembatalan',
      hint: 'Misal: Salah pilih outlet tujuan.',
      confirmText: 'Void Mutasi',
    );
    if (reason == null || !mounted) return;

    final auth = await authorizeInventoryAction(
      context,
      needsSupervisorPin: policy.needsSupervisorPinForVoid(
        detail.header,
        actorOutletIds: actorOutletIds,
      ),
      actionTitle: 'Otorisasi Void Mutasi Stok',
      requiredPermission: InventoryTransferPermissions.delete,
      allowOwnerBypass: policy.sodSettings.allowOwnerBypass,
    );
    if (!auth.authorized || !mounted) return;

    final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
    if (actorId == null) return;

    setState(() => _isProcessing = true);
    final res = await ref
        .read(stockTransferRepositoryProvider)
        .voidTransfer(
          id: detail.header.id,
          actorId: actorId,
          reason: reason,
          supervisorId: auth.supervisorId,
          supervisorPin: auth.supervisorPin,
        );
    if (!mounted) return;
    setState(() => _isProcessing = false);
    _showResult(res);
  }

  void _showResult(TransferActionResult res, {bool closeOnSuccess = false}) {
    ref.invalidate(outletProfileProvider);
    ref.invalidate(outletSettingsProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
      ),
    );
    if (res.success && closeOnSuccess) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(
      stockTransferDetailProvider(widget.transferId),
    );
    final policy = ref.watch(inventoryTransferPolicyProvider);
    final currentOutletId = ref.watch(currentOutletIdProvider);
    final outletProfile = ref.watch(outletProfileProvider);
    final actorId = ref.watch(activeEmployeeProvider)?['id']?.toString();
    final actorOutletIds = ref
        .read(stockTransferRepositoryProvider)
        .getCachedActorOutletIds(actorId);
    final dateFmt = DateFormat('dd MMM yyyy HH:mm', 'id_ID');

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      backgroundColor: SolluColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 680),
        child: detailAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Gagal memuat rincian: $e')),
          data: (detail) {
            if (detail == null) {
              return const Center(
                child: Text('Dokumen mutasi stok tidak ditemukan.'),
              );
            }
            final h = detail.header;
            final status = detail.statusEnum;
            final showHpp = policy.canViewHpp;
            final canPrint =
                status != StockTransferStatus.draft &&
                status != StockTransferStatus.rejected &&
                status != StockTransferStatus.voided;

            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Row(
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
                                  h.transferNumber,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: SolluColors.textDark,
                                  ),
                                ),
                                _badge(
                                  status.label,
                                  status.textColor,
                                  status.backgroundColor,
                                  status.borderColor,
                                ),
                                if (detail.isPullRequest)
                                  const StockRequestBadge(),
                                _badge(
                                  detail.modeEnum.shortLabel,
                                  detail.modeEnum == StockTransferMode.twoStep
                                      ? const Color(0xFF7C3AED)
                                      : SolluColors.info,
                                  const Color(0xFFF8FAFC),
                                  SolluColors.border,
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${h.fromOutletName ?? '-'} ➔ ${h.toOutletName ?? '-'}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: SolluColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (status == StockTransferStatus.voided) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Text(
                        'Dibatalkan (Void): ${h.voidReason ?? '-'} (${h.voidedByName ?? '-'})',
                        style: const TextStyle(
                          fontSize: 12,
                          color: SolluColors.danger,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],

                  if (status == StockTransferStatus.rejected) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Text(
                        'Ditolak: ${h.rejectionReason ?? h.notes ?? '-'} (${h.rejecterName ?? '-'})',
                        style: const TextStyle(
                          fontSize: 12,
                          color: SolluColors.danger,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],

                  if (detail.showProgressStepper) ...[
                    _buildProgressStepper(detail),
                    const SizedBox(height: 10),
                  ],

                  // Audit metadata
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: SolluColors.background,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: SolluColors.border),
                    ),
                    child: Wrap(
                      spacing: 24,
                      runSpacing: 8,
                      children: [
                        _meta('Dibuat', '${h.requesterName ?? '-'} • ${dateFmt.format(h.createdAt.toLocal())}'),
                        if (h.approverName != null)
                          _meta('Disetujui', h.approverName!),
                        if (h.shipperName != null)
                          _meta('Dikirim', h.shipperName!),
                        if (h.receiverName != null)
                          _meta('Diterima', h.receiverName!),
                        if (h.notes != null && h.notes!.isNotEmpty)
                          _meta('Catatan', h.notes!),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Items table
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: SolluColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: SolluColors.border),
                      ),
                      child: ListView.separated(
                        padding: const EdgeInsets.all(10),
                        itemCount: detail.items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 6),
                        itemBuilder: (_, idx) {
                          final item = detail.items[idx];
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: SolluColors.surface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: SolluColors.border),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        'SKU: ${item.sku ?? '-'} • ${item.uom}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: SolluColors.textMuted,
                                        ),
                                      ),
                                      if (item.fulfillmentNote != null &&
                                          item.fulfillmentNote!.isNotEmpty)
                                        Text(
                                          'Catatan Gudang: ${item.fulfillmentNote}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFF0369A1),
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                      if (item.differenceReason != null &&
                                          item.differenceReason!.isNotEmpty)
                                        Text(
                                          'Selisih: ${item.differenceReason}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: SolluColors.danger,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (item.qtyRequested != null &&
                                        (item.qtyRequested! - item.qty).abs() >
                                            0.0001)
                                      Text(
                                        'Diminta: ${StockTransferPdfService.formatQty(item.qtyRequested)} ${item.uom}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: SolluColors.textMuted,
                                        ),
                                      ),
                                    Text(
                                      status == StockTransferStatus.requested
                                          ? 'Diminta: ${StockTransferPdfService.formatQty(item.qty)} ${item.uom}'
                                          : 'Kirim: ${StockTransferPdfService.formatQty(item.qty)} ${item.uom}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (detail.isReceived)
                                      Text(
                                        'Terima: ${StockTransferPdfService.formatQty(item.qtyReceived)} ${item.uom}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: SolluColors.success,
                                        ),
                                      ),
                                    if (showHpp && item.unitCost != null)
                                      Text(
                                        'HPP: ${StockTransferPdfService.formatRupiah(item.unitCost)} (${StockTransferPdfService.formatRupiah(item.totalCost ?? (item.qty * item.unitCost!))})',
                                        style: const TextStyle(
                                          fontSize: 11,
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
                  ),
                  const SizedBox(height: 12),

                  // Footer Actions
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Wrap(
                        spacing: 8,
                        children: [
                          if (canPrint) ...[
                            OutlinedButton.icon(
                              onPressed: () =>
                                  StockTransferPdfService.previewAndPrintBeritaAcara(
                                    detail: detail,
                                    canViewHpp: showHpp,
                                    outletName:
                                        outletProfile?['name']?.toString() ??
                                        'Sollu POS',
                                    outletAddress:
                                        outletProfile?['address']?.toString(),
                                    outletPhone:
                                        outletProfile?['phone']?.toString(),
                                  ),
                              icon: const Icon(
                                Icons.picture_as_pdf_outlined,
                                size: 16,
                              ),
                              label: Text(
                                status == StockTransferStatus.requested
                                    ? 'Cetak Picking List'
                                    : 'Cetak PDF A4',
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  StockTransferPdfService.printThermalSummary(
                                    detail: detail,
                                    canViewHpp: showHpp,
                                    outletName:
                                        outletProfile?['name']?.toString() ??
                                        'Sollu POS',
                                  ),
                              icon: const Icon(Icons.print_outlined, size: 16),
                              label: const Text('Struk Thermal'),
                            ),
                          ],
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (status == StockTransferStatus.rejected &&
                              policy.canDeleteRejected(h, currentOutletId))
                            OutlinedButton.icon(
                              onPressed: _isProcessing
                                  ? null
                                  : () => _handleDeleteRejected(detail),
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 16,
                                color: SolluColors.danger,
                              ),
                              label: const Text('Hapus'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SolluColors.danger,
                                side: const BorderSide(
                                  color: Color(0xFFFECACA),
                                ),
                              ),
                            ),
                          if (policy.canEditAtCurrentOutlet(h, currentOutletId))
                            ElevatedButton(
                              onPressed: _isProcessing
                                  ? null
                                  : () async {
                                      final navigator = Navigator.of(context);
                                      final ok = await TransferFormDialog.show(
                                        context,
                                        existing: detail,
                                      );
                                      if (ok == true && mounted) {
                                        navigator.pop(true);
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SolluColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                              ),
                              child: Text(
                                status == StockTransferStatus.rejected
                                    ? 'Revisi'
                                    : 'Edit',
                              ),
                            ),
                          if ((status == StockTransferStatus.pending ||
                                  status == StockTransferStatus.requested) &&
                              policy.canReviewAtCurrentOutlet(
                                h,
                                currentOutletId,
                              ) &&
                              policy.canShowReviewActions) ...[
                            OutlinedButton(
                              onPressed: _isProcessing
                                  ? null
                                  : () => _handleReject(detail, policy),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SolluColors.danger,
                              ),
                              child: const Text('Tolak'),
                            ),
                            ElevatedButton(
                              onPressed: _isProcessing
                                  ? null
                                  : () => _handleApprove(detail, policy),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SolluColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                              ),
                              child: Text(
                                status == StockTransferStatus.requested
                                    ? 'Validasi & Kirim'
                                    : (detail.modeEnum ==
                                              StockTransferMode.twoStep
                                          ? 'Setujui & Kirim'
                                          : 'Setujui & Selesaikan'),
                              ),
                            ),
                          ],
                          if (status == StockTransferStatus.inTransit &&
                              policy.canReceiveAtCurrentOutlet(
                                h,
                                currentOutletId,
                              ) &&
                              policy.canShowReceiveActions)
                            ElevatedButton(
                              onPressed: _isProcessing
                                  ? null
                                  : () async {
                                      final navigator = Navigator.of(context);
                                      final ok =
                                          await TransferReceiveDialog.show(
                                            context,
                                            transfer: detail,
                                          );
                                      if (ok == true && mounted) {
                                        navigator.pop(true);
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SolluColors.success,
                                foregroundColor: Colors.white,
                                elevation: 0,
                              ),
                              child: const Text('Terima Barang'),
                            ),
                          if (policy.canShowVoidActionFor(
                            h,
                            currentOutletId: currentOutletId,
                            actorOutletIds: actorOutletIds,
                          ))
                            OutlinedButton(
                              onPressed: _isProcessing
                                  ? null
                                  : () => _handleVoid(
                                      detail,
                                      policy,
                                      actorOutletIds,
                                    ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SolluColors.danger,
                              ),
                              child: const Text('Void'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildProgressStepper(StockTransferWithItems detail) {
    final status = detail.statusEnum;
    final steps = detail.isPullRequest
        ? const ['Diminta', 'Dalam Perjalanan', 'Selesai']
        : const ['Pengajuan', 'Dalam Perjalanan', 'Selesai'];
    int activeIdx = 0;
    if (status == StockTransferStatus.inTransit) {
      activeIdx = 1;
    } else if (status == StockTransferStatus.completed) {
      activeIdx = 2;
    } else if (status == StockTransferStatus.rejected ||
        status == StockTransferStatus.voided) {
      activeIdx = -1;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: SolluColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SolluColors.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: activeIdx >= i
                          ? SolluColors.primary
                          : (activeIdx == -1
                                ? const Color(0xFFFEE2E2)
                                : const Color(0xFFE2E8F0)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: activeIdx >= i
                            ? Colors.white
                            : (activeIdx == -1
                                  ? SolluColors.danger
                                  : SolluColors.textMuted),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      steps[i],
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: activeIdx == i
                            ? FontWeight.bold
                            : FontWeight.w500,
                        color: activeIdx >= i
                            ? SolluColors.textDark
                            : SolluColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < steps.length - 1)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: SolluColors.textMuted,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _badge(String label, Color fg, Color bg, Color border) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }

  Widget _meta(String k, String v) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          k,
          style: const TextStyle(fontSize: 10.5, color: SolluColors.textMuted),
        ),
        Text(
          v,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: SolluColors.textDark,
          ),
        ),
      ],
    );
  }
}
