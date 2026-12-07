import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:sollu_pos_client/core/enums/stock_conversion_enums.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/presentation/providers/stock_adjustment_providers.dart'
    show authorizeInventoryAction;
import 'package:sollu_pos_client/features/inventory_conversion/data/stock_conversion_pdf_service.dart';
import 'package:sollu_pos_client/features/inventory_conversion/domain/stock_conversion_models.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/providers/stock_conversion_providers.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/widgets/conversion_form_dialog.dart';
import 'package:sollu_pos_client/features/inventory_conversion/presentation/widgets/conversion_receive_dialog.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

/// Stock Conversion detail modal — 1:1 parity with `ConversionDetailPopUp.vue`.
class ConversionDetailDialog extends ConsumerStatefulWidget {
  final String conversionId;

  const ConversionDetailDialog({super.key, required this.conversionId});

  static Future<bool?> show(
    BuildContext context, {
    required String conversionId,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ConversionDetailDialog(conversionId: conversionId),
    );
  }

  @override
  ConsumerState<ConversionDetailDialog> createState() =>
      _ConversionDetailDialogState();
}

class _ConversionDetailDialogState
    extends ConsumerState<ConversionDetailDialog> {
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
      ref
          .read(stockConversionRepositoryProvider)
          .fetchRemoteConversionDetail(widget.conversionId, actorId: actorId);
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

  Future<void> _handleEdit(StockConversionWithItems detail) async {
    Navigator.of(context).pop(false);
    await ConversionFormDialog.show(context, existing: detail);
  }

  Future<void> _handleDelete(StockConversionWithItems detail) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Draf Konversi Stok'),
        content: const Text(
          'Draf konversi stok ini akan dihapus secara permanen. Lanjutkan?',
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
            child: const Text('Ya, Hapus Draf'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final actorId = ref.read(inventoryConversionPolicyProvider).activeEmployeeId;
    if (actorId == null || actorId.isEmpty) return;

    setState(() => _isProcessing = true);
    final res = await ref
        .read(stockConversionRepositoryProvider)
        .deleteDraftConversion(
          conversionId: detail.header.id,
          actorId: actorId,
        );
    if (!mounted) return;
    setState(() => _isProcessing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
      ),
    );
    if (res.success) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _handleApprove(StockConversionWithItems detail) async {
    final policy = ref.read(inventoryConversionPolicyProvider);
    final actorId = policy.activeEmployeeId;
    if (actorId == null || actorId.isEmpty) return;

    final needsPin = policy.needsSupervisorPinForApprove(detail.header);
    final auth = await authorizeInventoryAction(
      context,
      needsSupervisorPin: needsPin,
      actionTitle: 'Otorisasi Persetujuan Konversi',
      requiredPermission: InventoryConversionPermissions.validate,
      excludeEmployeeId: policy.isBlockedBySelfApprovalSod(detail.header)
          ? actorId
          : null,
      allowOwnerBypass: policy.sodSettings.allowOwnerBypass,
    );
    if (!auth.authorized || !mounted) return;

    setState(() => _isProcessing = true);
    final res = await ref
        .read(stockConversionRepositoryProvider)
        .approveConversion(
          conversionId: detail.header.id,
          actorId: actorId,
          supervisorId: auth.supervisorId,
          supervisorPin: auth.supervisorPin,
        );
    if (!mounted) return;
    setState(() => _isProcessing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
      ),
    );
  }

  Future<void> _handleReject(StockConversionWithItems detail) async {
    final reason = await _promptReason(
      title: 'Tolak Pengajuan Konversi',
      description:
          'Berikan alasan penolakan agar pembuat draf dapat melakukan perbaikan.',
      label: 'Alasan Penolakan *',
      hint: 'Contoh: Rasio konversi tidak sesuai dengan kemasan',
      confirmText: 'Tolak Pengajuan',
    );
    if (reason == null || !mounted) return;

    final policy = ref.read(inventoryConversionPolicyProvider);
    final actorId = policy.activeEmployeeId;
    if (actorId == null || actorId.isEmpty) return;

    final needsPin = policy.needsSupervisorPinForApprove(detail.header);
    final auth = await authorizeInventoryAction(
      context,
      needsSupervisorPin: needsPin,
      actionTitle: 'Otorisasi Penolakan Konversi',
      requiredPermission: InventoryConversionPermissions.validate,
      excludeEmployeeId: policy.isBlockedBySelfApprovalSod(detail.header)
          ? actorId
          : null,
      allowOwnerBypass: policy.sodSettings.allowOwnerBypass,
    );
    if (!auth.authorized || !mounted) return;

    setState(() => _isProcessing = true);
    final res = await ref
        .read(stockConversionRepositoryProvider)
        .rejectConversion(
          conversionId: detail.header.id,
          actorId: actorId,
          notes: reason,
          supervisorId: auth.supervisorId,
          supervisorPin: auth.supervisorPin,
        );
    if (!mounted) return;
    setState(() => _isProcessing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
      ),
    );
  }

  Future<void> _handleReceive(StockConversionWithItems detail) async {
    final received = await ConversionReceiveDialog.show(
      context,
      conversion: detail,
    );
    if (received == true && mounted) {
      final actorId = ref.read(activeEmployeeProvider)?['id']?.toString();
      await ref
          .read(stockConversionRepositoryProvider)
          .fetchRemoteConversionDetail(widget.conversionId, actorId: actorId);
    }
  }

  Future<void> _handleVoid(StockConversionWithItems detail) async {
    final reason = await _promptReason(
      title: 'Batalkan (Void) Konversi Stok',
      description:
          'Pembatalan akan membalikkan seluruh pergerakan stok sumber & hasil konversi secara simetris. Tindakan ini memerlukan koneksi server.',
      label: 'Alasan Pembatalan *',
      hint: 'Contoh: Salah pilih barang tujuan saat input',
      confirmText: 'Ya, Batalkan Konversi',
    );
    if (reason == null || !mounted) return;

    final policy = ref.read(inventoryConversionPolicyProvider);
    final actorId = policy.activeEmployeeId;
    if (actorId == null || actorId.isEmpty) return;

    final auth = await authorizeInventoryAction(
      context,
      needsSupervisorPin: policy.needsSupervisorPinForVoid,
      actionTitle: 'Otorisasi Pembatalan (Void) Konversi',
      requiredPermission: InventoryConversionPermissions.delete,
      allowOwnerBypass: policy.sodSettings.allowOwnerBypass,
    );
    if (!auth.authorized || !mounted) return;

    setState(() => _isProcessing = true);
    final res = await ref
        .read(stockConversionRepositoryProvider)
        .voidConversion(
          conversionId: detail.header.id,
          actorId: actorId,
          reason: reason,
          supervisorId: auth.supervisorId,
          supervisorPin: auth.supervisorPin,
        );
    if (!mounted) return;
    setState(() => _isProcessing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message),
        backgroundColor: res.success ? SolluColors.success : SolluColors.danger,
      ),
    );
  }

  Future<void> _printA4(
    StockConversionWithItems detail,
    bool canViewHpp,
  ) async {
    final profile = ref.read(outletProfileProvider);
    final outletName =
        detail.header.fromOutletName ??
        profile?['name']?.toString() ??
        'Sollu POS';
    await StockConversionPdfService.previewOrPrintA4(
      detail: detail,
      canViewHpp: canViewHpp,
      outletName: outletName,
      outletAddress: profile?['address']?.toString(),
      outletPhone: profile?['phone']?.toString(),
    );
  }

  Future<void> _printThermal(
    StockConversionWithItems detail,
    bool canViewHpp,
  ) async {
    final profile = ref.read(outletProfileProvider);
    final settings = ref.read(outletSettingsProvider);
    final outletName =
        detail.header.fromOutletName ??
        profile?['name']?.toString() ??
        'Sollu POS';
    final paperSize = settings?['paperSize']?.toString() ?? '58mm';
    await StockConversionPdfService.previewOrPrintThermal(
      detail: detail,
      canViewHpp: canViewHpp,
      outletName: outletName,
      paperSize: paperSize,
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(
      stockConversionDetailProvider(widget.conversionId),
    );
    final policy = ref.watch(inventoryConversionPolicyProvider);
    final currentOutletId =
        ref.read(stockConversionRepositoryProvider).currentOutletId;

    return Dialog(
      backgroundColor: SolluColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880, maxHeight: 720),
        child: detailAsync.when(
          loading: () => const SizedBox(
            height: 280,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Gagal memuat rincian konversi: $e'),
          ),
          data: (detail) {
            if (detail == null) {
              return const SizedBox(
                height: 200,
                child: Center(child: Text('Dokumen konversi tidak ditemukan.')),
              );
            }

            final h = detail.header;
            final status = detail.statusEnum;
            final showHpp = policy.canViewHpp;
            final dateFmt = DateFormat('dd MMM yyyy, HH:mm');
            final isOriginOutlet =
                currentOutletId == null || h.fromOutletId == currentOutletId;
            final canReceiveHere = policy.canReceiveAtCurrentOutlet(
              h,
              currentOutletId,
            );

            return Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  h.conversionNumber,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: SolluColors.textDark,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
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
                                ),
                                if (h.isOffline)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      h.syncStatus == 'failed'
                                          ? 'Sync Gagal'
                                          : 'Antrean Offline',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: SolluColors.warning,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              h.isCrossOutlet
                                  ? 'Lintas Outlet: ${h.fromOutletName ?? '-'} → ${h.toOutletName ?? '-'}'
                                  : 'Dalam Outlet: ${h.fromOutletName ?? '-'}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: SolluColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Cetak / Ekspor PDF',
                        icon: const Icon(
                          Icons.print_outlined,
                          color: SolluColors.textDark,
                        ),
                        onSelected: (val) {
                          if (val == 'a4') {
                            _printA4(detail, showHpp);
                          } else if (val == 'thermal') {
                            _printThermal(detail, showHpp);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'a4',
                            child: ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.picture_as_pdf_outlined),
                              title: Text('Ekspor / Cetak PDF A4'),
                            ),
                          ),
                          PopupMenuItem(
                            value: 'thermal',
                            child: ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.receipt_long_outlined),
                              title: Text('Cetak Bukti Thermal'),
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        icon: const Icon(
                          Icons.close,
                          color: SolluColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: SolluColors.border),

                // Scrollable Body
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (detail.showProgressStepper) ...[
                        _buildStepper(detail),
                        const SizedBox(height: 14),
                      ],

                      // Metadata Card
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: SolluColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: SolluColors.border),
                        ),
                        child: Wrap(
                          spacing: 24,
                          runSpacing: 8,
                          children: [
                            _metaCell(
                              'Alur Dokumen',
                              detail.modeEnum.shortLabel,
                            ),
                            _metaCell(
                              'Tanggal Dibuat',
                              dateFmt.format(h.createdAt),
                            ),
                            _metaCell('Dibuat Oleh', h.creatorName ?? '-'),
                            if (h.approverName != null &&
                                h.approverName!.isNotEmpty)
                              _metaCell(
                                status == StockConversionStatus.rejected
                                    ? 'Ditolak Oleh'
                                    : 'Disetujui Oleh',
                                h.approverName!,
                              ),
                            if (h.receiverName != null &&
                                h.receiverName!.isNotEmpty)
                              _metaCell('Diterima Oleh', h.receiverName!),
                            if (h.voidedByName != null &&
                                h.voidedByName!.isNotEmpty)
                              _metaCell('Dibatalkan Oleh', h.voidedByName!),
                          ],
                        ),
                      ),

                      if (h.notes != null && h.notes!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: SolluColors.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: SolluColors.border),
                          ),
                          child: Text(
                            'Catatan: ${h.notes}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: SolluColors.textDark,
                            ),
                          ),
                        ),
                      ],

                      if (status == StockConversionStatus.voided &&
                          h.voidReason != null &&
                          h.voidReason!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Text(
                            'Alasan Pembatalan: ${h.voidReason}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: SolluColors.danger,
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 14),
                      const Text(
                        'Rincian Barang Dikonversi',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),

                      for (final item in detail.items)
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: SolluColors.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: SolluColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'BARANG SUMBER',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: SolluColors.textMuted,
                                          ),
                                        ),
                                        Text(
                                          item.sourceName,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: SolluColors.textDark,
                                          ),
                                        ),
                                        Text(
                                          'Kode: ${item.sourceCode ?? '-'} • Qty: -${StockConversionPdfService.formatQty(item.sourceQty)} ${item.sourceUom}',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: SolluColors.danger,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    child: Icon(
                                      Icons.arrow_forward,
                                      size: 16,
                                      color: SolluColors.primary,
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'BARANG TUJUAN',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: SolluColors.textMuted,
                                          ),
                                        ),
                                        Text(
                                          item.targetName,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: SolluColors.textDark,
                                          ),
                                        ),
                                        Text(
                                          'Kode: ${item.targetCode ?? '-'} • Hasil: +${StockConversionPdfService.formatQty(item.targetQty)} ${item.targetUom}',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: SolluColors.success,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (item.sourceStockAfter != null ||
                                  item.targetStockAfter != null ||
                                  item.qtyReceived > 0 ||
                                  item.qtyDifference > 0 ||
                                  (showHpp && item.totalSourceCost != null)) ...[
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 14,
                                  runSpacing: 4,
                                  children: [
                                    if (item.sourceStockBefore != null &&
                                        item.sourceStockAfter != null)
                                      Text(
                                        'Stok Sumber: ${StockConversionPdfService.formatQty(item.sourceStockBefore)} → ${StockConversionPdfService.formatQty(item.sourceStockAfter)} ${item.sourceUom}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: SolluColors.textMuted,
                                        ),
                                      ),
                                    if (item.targetStockBefore != null &&
                                        item.targetStockAfter != null)
                                      Text(
                                        'Stok Tujuan: ${StockConversionPdfService.formatQty(item.targetStockBefore)} → ${StockConversionPdfService.formatQty(item.targetStockAfter)} ${item.targetUom}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: SolluColors.textMuted,
                                        ),
                                      ),
                                    if (item.qtyReceived > 0 ||
                                        item.qtyDifference > 0)
                                      Text(
                                        'Diterima: ${StockConversionPdfService.formatQty(item.qtyReceived)} ${item.targetUom}${item.qtyDifference > 0 ? ' (Selisih: -${StockConversionPdfService.formatQty(item.qtyDifference)})' : ''}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: item.qtyDifference > 0
                                              ? SolluColors.warning
                                              : SolluColors.success,
                                        ),
                                      ),
                                    if (showHpp && item.totalSourceCost != null)
                                      Text(
                                        'Nilai Sumber: ${StockConversionPdfService.formatRupiah(item.totalSourceCost)} • HPP/${item.targetUom}: ${StockConversionPdfService.formatRupiah(item.targetUnitCost)}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: SolluColors.primary,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                              if (item.differenceReason != null &&
                                  item.differenceReason!.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    'Alasan Selisih: ${item.differenceReason}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: SolluColors.warning,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),

                // Footer Action Bar
                const Divider(height: 1, color: SolluColors.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // Print A4 quick button
                      OutlinedButton.icon(
                        onPressed: () => _printA4(detail, showHpp),
                        icon: const Icon(Icons.picture_as_pdf_outlined, size: 15),
                        label: const Text('PDF A4'),
                      ),

                      // Draft Edit & Delete
                      if (status == StockConversionStatus.draft &&
                          isOriginOutlet &&
                          policy.canUpdate)
                        OutlinedButton.icon(
                          onPressed: _isProcessing || policy.isStockFrozen
                              ? null
                              : () => _handleEdit(detail),
                          icon: const Icon(Icons.edit_outlined, size: 15),
                          label: const Text('Ubah Draf'),
                        ),
                      if (status == StockConversionStatus.draft &&
                          isOriginOutlet &&
                          policy.canDeleteDirectly)
                        TextButton.icon(
                          onPressed:
                              _isProcessing ? null : () => _handleDelete(detail),
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 15,
                            color: SolluColors.danger,
                          ),
                          label: const Text(
                            'Hapus',
                            style: TextStyle(color: SolluColors.danger),
                          ),
                        ),

                      // Pending Approval -> Reject & Approve
                      if (status == StockConversionStatus.pendingApproval &&
                          isOriginOutlet &&
                          policy.canShowReviewActions) ...[
                        OutlinedButton.icon(
                          onPressed:
                              _isProcessing ? null : () => _handleReject(detail),
                          icon: const Icon(
                            Icons.close,
                            size: 15,
                            color: SolluColors.danger,
                          ),
                          label: const Text(
                            'Tolak',
                            style: TextStyle(color: SolluColors.danger),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: _isProcessing || policy.isStockFrozen
                              ? null
                              : () => _handleApprove(detail),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('Setujui'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SolluColors.success,
                            foregroundColor: Colors.white,
                            elevation: 0,
                          ),
                        ),
                      ],

                      // WaitingReceipt -> Receive (only at destination outlet!)
                      if (status == StockConversionStatus.waitingReceipt &&
                          canReceiveHere &&
                          policy.canShowReceiveActions)
                        ElevatedButton.icon(
                          onPressed: _isProcessing || policy.isStockFrozen
                              ? null
                              : () => _handleReceive(detail),
                          icon: const Icon(Icons.inventory_outlined, size: 16),
                          label: const Text('Terima Barang'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SolluColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                          ),
                        ),

                      // Void for PendingApproval / WaitingReceipt / Completed (not for offline unpushed)
                      if ((status == StockConversionStatus.pendingApproval ||
                              status == StockConversionStatus.waitingReceipt ||
                              status == StockConversionStatus.completed) &&
                          isOriginOutlet &&
                          !h.isOffline &&
                          policy.canShowVoidAction)
                        OutlinedButton.icon(
                          onPressed: _isProcessing || policy.isStockFrozen
                              ? null
                              : () => _handleVoid(detail),
                          icon: const Icon(
                            Icons.cancel_outlined,
                            size: 15,
                            color: SolluColors.danger,
                          ),
                          label: const Text(
                            'Batalkan (Void)',
                            style: TextStyle(color: SolluColors.danger),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _metaCell(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: SolluColors.textMuted),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: SolluColors.textDark,
          ),
        ),
      ],
    );
  }

  Widget _buildStepper(StockConversionWithItems detail) {
    final status = detail.statusEnum;
    final hasApproval = detail.header.requiresApproval;
    final hasReceipt =
        detail.modeEnum == StockConversionMode.withReceipt ||
        status == StockConversionStatus.waitingReceipt;

    final steps = <String>[
      'Draf',
      if (hasApproval) 'Persetujuan',
      if (hasReceipt) 'Penerimaan',
      if (status == StockConversionStatus.rejected)
        'Ditolak'
      else if (status == StockConversionStatus.voided)
        'Dibatalkan'
      else
        'Selesai',
    ];

    int activeIdx = 0;
    switch (status) {
      case StockConversionStatus.draft:
        activeIdx = 0;
        break;
      case StockConversionStatus.pendingApproval:
        activeIdx = hasApproval ? 1 : 0;
        break;
      case StockConversionStatus.waitingReceipt:
        activeIdx = hasApproval ? 2 : 1;
        break;
      case StockConversionStatus.completed:
      case StockConversionStatus.rejected:
      case StockConversionStatus.voided:
        activeIdx = steps.length - 1;
        break;
    }

    final isNegativeTerminal =
        status == StockConversionStatus.rejected ||
        status == StockConversionStatus.voided;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  color: i <= activeIdx
                      ? (isNegativeTerminal && i == activeIdx
                            ? SolluColors.danger
                            : SolluColors.primary)
                      : SolluColors.border,
                ),
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 10,
                  backgroundColor: i <= activeIdx
                      ? (isNegativeTerminal && i == activeIdx
                            ? SolluColors.danger
                            : SolluColors.primary)
                      : SolluColors.border,
                  child: Text(
                    '${i + 1}',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: i <= activeIdx
                          ? Colors.white
                          : SolluColors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  steps[i],
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: i == activeIdx
                        ? FontWeight.bold
                        : FontWeight.w500,
                    color: i == activeIdx
                        ? (isNegativeTerminal
                              ? SolluColors.danger
                              : SolluColors.primary)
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
}
