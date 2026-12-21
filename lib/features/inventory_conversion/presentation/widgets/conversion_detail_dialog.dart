import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/stock_conversion_enums.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/widgets/inventory/initiation_type_selector.dart';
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
  final ScrollController _tableHScrollCtrl = ScrollController();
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

  @override
  void dispose() {
    _tableHScrollCtrl.dispose();
    super.dispose();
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

  Future<void> _handleApprove(StockConversionWithItems detail) async {
    final policy = ref.read(inventoryConversionPolicyProvider);
    final actorId = policy.activeEmployeeId;
    if (actorId == null || actorId.isEmpty) return;

    List<({String id, double sourceQty, double targetQty, String? fulfillmentNote})>?
    adjustedItems;
    List<({String id, double qty, String? fulfillmentNote})>? adjustedLines;

    if (policy.canAdjustFulfillment(detail.header)) {
      final adjusted = await _promptFulfillmentAdjustment(detail);
      if (adjusted == null || !mounted) return;
      adjustedItems = adjusted.items;
      adjustedLines = adjusted.lines;
    }

    final needsPin = policy.needsSupervisorPinForApprove(detail.header);
    final auth = await authorizeInventoryAction(
      context,
      needsSupervisorPin: needsPin,
      actionTitle: detail.statusEnum == StockConversionStatus.requested
          ? 'Otorisasi Validasi Permintaan Konversi'
          : 'Otorisasi Persetujuan Konversi',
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
          adjustedItems: adjustedItems,
          adjustedLines: adjustedLines,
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

  Future<
    ({
      List<({String id, double sourceQty, double targetQty, String? fulfillmentNote})>?
      items,
      List<({String id, double qty, String? fulfillmentNote})>? lines,
    })?
  >
  _promptFulfillmentAdjustment(StockConversionWithItems detail) async {
    final isOneToOne = detail.typeEnum == StockConversionType.oneToOne;
    final srcCtrls = <String, TextEditingController>{};
    final tgtCtrls = <String, TextEditingController>{};
    final lineCtrls = <String, TextEditingController>{};
    final noteCtrls = <String, TextEditingController>{};

    if (isOneToOne) {
      for (final item in detail.items) {
        srcCtrls[item.id] = TextEditingController(
          text: StockConversionPdfService.formatQty(
            item.requestedSourceQty ?? item.sourceQty,
          ),
        );
        tgtCtrls[item.id] = TextEditingController(
          text: StockConversionPdfService.formatQty(
            item.requestedTargetQty ?? item.targetQty,
          ),
        );
        noteCtrls[item.id] = TextEditingController(
          text: item.fulfillmentNote ?? '',
        );
      }
    } else {
      for (final line in detail.lines) {
        lineCtrls[line.id] = TextEditingController(
          text: StockConversionPdfService.formatQty(
            line.qtyRequested ?? line.qty,
          ),
        );
        noteCtrls[line.id] = TextEditingController(
          text: line.fulfillmentNote ?? '',
        );
      }
    }

    String? validationError;
    final res =
        await showDialog<
          ({
            List<
              ({
                String id,
                double sourceQty,
                double targetQty,
                String? fulfillmentNote,
              })
            >?
            items,
            List<({String id, double qty, String? fulfillmentNote})>? lines,
          })
        >(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setModalState) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              title: const Text(
                'Validasi & Penyesuaian Pemenuhan Konversi',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: 560,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Anda dapat menurunkan kuantitas apabila stok gudang terbatas (0 < Qty ≤ Qty Diminta). Alokasi HPP akan dihitung ulang otomatis oleh server.',
                      style: TextStyle(
                        fontSize: 12,
                        color: SolluColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 340),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: isOneToOne
                            ? detail.items.length
                            : detail.lines.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          if (isOneToOne) {
                            final item = detail.items[idx];
                            final maxSrc =
                                item.requestedSourceQty ?? item.sourceQty;
                            final maxTgt =
                                item.requestedTargetQty ?? item.targetQty;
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
                                    '${item.sourceName} → ${item.targetName}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: srcCtrls[item.id],
                                          keyboardType:
                                              const TextInputType.numberWithOptions(
                                                decimal: true,
                                              ),
                                          decoration: InputDecoration(
                                            labelText:
                                                'Sumber (≤ ${StockConversionPdfService.formatQty(maxSrc)} ${item.sourceUom})',
                                            isDense: true,
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: TextField(
                                          controller: tgtCtrls[item.id],
                                          keyboardType:
                                              const TextInputType.numberWithOptions(
                                                decimal: true,
                                              ),
                                          decoration: InputDecoration(
                                            labelText:
                                                'Hasil (≤ ${StockConversionPdfService.formatQty(maxTgt)} ${item.targetUom})',
                                            isDense: true,
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: noteCtrls[item.id],
                                    decoration: InputDecoration(
                                      labelText:
                                          'Catatan penyesuaian (opsional)',
                                      isDense: true,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }

                          final line = detail.lines[idx];
                          final maxQty = line.qtyRequested ?? line.qty;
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
                                  '[${line.role == 'source' ? 'Sumber' : 'Hasil'}] ${line.name} (Diminta: ${StockConversionPdfService.formatQty(maxQty)} ${line.uom})',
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
                                        controller: lineCtrls[line.id],
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        decoration: InputDecoration(
                                          labelText: 'Qty Proses',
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
                                        controller: noteCtrls[line.id],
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
                    if (isOneToOne) {
                      final out =
                          <
                            ({
                              String id,
                              double sourceQty,
                              double targetQty,
                              String? fulfillmentNote,
                            })
                          >[];
                      for (final item in detail.items) {
                        final maxSrc =
                            item.requestedSourceQty ?? item.sourceQty;
                        final maxTgt =
                            item.requestedTargetQty ?? item.targetQty;
                        final sQty =
                            double.tryParse(
                              srcCtrls[item.id]!.text.replaceAll(',', '.'),
                            ) ??
                            0.0;
                        final tQty =
                            double.tryParse(
                              tgtCtrls[item.id]!.text.replaceAll(',', '.'),
                            ) ??
                            0.0;
                        if (sQty <= 0 || sQty > maxSrc + 0.0001) {
                          setModalState(() {
                            validationError =
                                'Qty sumber ${item.sourceName} harus > 0 dan ≤ ${StockConversionPdfService.formatQty(maxSrc)}.';
                          });
                          return;
                        }
                        if (tQty <= 0 || tQty > maxTgt + 0.0001) {
                          setModalState(() {
                            validationError =
                                'Qty hasil ${item.targetName} harus > 0 dan ≤ ${StockConversionPdfService.formatQty(maxTgt)}.';
                          });
                          return;
                        }
                        final note = noteCtrls[item.id]!.text.trim();
                        out.add((
                          id: item.id,
                          sourceQty: sQty,
                          targetQty: tQty,
                          fulfillmentNote: note.isEmpty ? null : note,
                        ));
                      }
                      Navigator.of(ctx).pop((items: out, lines: null));
                    } else {
                      final out =
                          <({String id, double qty, String? fulfillmentNote})>[];
                      for (final line in detail.lines) {
                        final maxQty = line.qtyRequested ?? line.qty;
                        final parsed =
                            double.tryParse(
                              lineCtrls[line.id]!.text.replaceAll(',', '.'),
                            ) ??
                            0.0;
                        if (parsed <= 0 || parsed > maxQty + 0.0001) {
                          setModalState(() {
                            validationError =
                                'Qty ${line.name} harus > 0 dan ≤ ${StockConversionPdfService.formatQty(maxQty)}.';
                          });
                          return;
                        }
                        final note = noteCtrls[line.id]!.text.trim();
                        out.add((
                          id: line.id,
                          qty: parsed,
                          fulfillmentNote: note.isEmpty ? null : note,
                        ));
                      }
                      Navigator.of(ctx).pop((items: null, lines: out));
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SolluColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                  ),
                  child: const Text('Validasi & Proses'),
                ),
              ],
            ),
          ),
        );

    for (final c in srcCtrls.values) {
      c.dispose();
    }
    for (final c in tgtCtrls.values) {
      c.dispose();
    }
    for (final c in lineCtrls.values) {
      c.dispose();
    }
    for (final c in noteCtrls.values) {
      c.dispose();
    }
    return res;
  }

  Future<void> _handleReject(StockConversionWithItems detail) async {
    final reason = await _promptReason(
      title: 'Tolak Pengajuan Konversi?',
      description:
          'Tuliskan alasan penolakan agar pembuat draf tahu apa yang perlu diperbaiki.',
      label: 'Alasan Penolakan *',
      hint: 'Alasan penolakan...',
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
      title: 'Batalkan Konversi Stok?',
      description:
          'Pembatalan akan membalikkan seluruh pergerakan stok sumber & hasil konversi secara simetris. Tindakan ini memerlukan koneksi server.',
      label: 'Alasan Pembatalan *',
      hint: 'Alasan pembatalan...',
      confirmText: 'Ya, Batalkan',
    );
    if (reason == null || !mounted) return;

    final policy = ref.read(inventoryConversionPolicyProvider);
    final actorId = policy.activeEmployeeId;
    if (actorId == null || actorId.isEmpty) return;

    final actorOutletIds = ref
        .read(stockConversionRepositoryProvider)
        .getCachedActorOutletIds(actorId);
    final needsPin = policy.needsSupervisorPinForVoidConversion(
      detail.header,
      actorOutletIds: actorOutletIds,
    );

    final auth = await authorizeInventoryAction(
      context,
      needsSupervisorPin: needsPin,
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

  Future<void> _handleDeleteRejected(StockConversionWithItems detail) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Konversi Stok Ditolak?'),
        content: Text(
          'Dokumen ${detail.header.conversionNumber} akan dihapus secara permanen. Tindakan ini memerlukan koneksi internet.',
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
    if (res.success) Navigator.of(context).pop(true);
  }

  Future<void> _handleReviseRejected(StockConversionWithItems detail) async {
    final updated = await ConversionFormDialog.show(
      context,
      existing: detail,
    );
    if (updated == true && mounted) {
      Navigator.of(context).pop(true);
    }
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
    final repo = ref.read(stockConversionRepositoryProvider);
    final currentOutletId = repo.currentOutletId;
    final actorOutletIds = repo.getCachedActorOutletIds(policy.activeEmployeeId);

    return Dialog(
      backgroundColor: SolluColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960, maxHeight: 740),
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
            final canDownloadPdf =
                status != StockConversionStatus.draft &&
                status != StockConversionStatus.rejected &&
                status != StockConversionStatus.voided;

            return Column(
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const Text(
                              'Detail Konversi Stok',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: SolluColors.textDark,
                              ),
                            ),
                            if (detail.isPullRequest) ...[
                              const SizedBox(width: 8),
                              const StockRequestBadge(),
                            ],
                          ],
                        ),
                      ),
                      if (h.isOffline)
                        Container(
                          margin: const EdgeInsets.only(right: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            h.syncStatus == 'failed'
                                ? 'Sync Gagal'
                                : 'Antrean Offline',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: SolluColors.warning,
                            ),
                          ),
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
                        const SizedBox(height: 12),
                      ],

                      if (status == StockConversionStatus.rejected) ...[
                        Container(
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
                                    if ((h.rejectionReason ?? h.notes ?? '')
                                        .trim()
                                        .isNotEmpty)
                                      Text(
                                        'Alasan: ${(h.rejectionReason != null && h.rejectionReason!.trim().isNotEmpty) ? h.rejectionReason! : h.notes!}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: SolluColors.textDark,
                                        ),
                                      ),
                                    if ((h.rejecterName ?? h.approverName) !=
                                            null ||
                                        (h.rejectedAt ?? h.approvedAt) != null)
                                      Text(
                                        'Oleh ${h.rejecterName ?? h.approverName ?? '-'}${(h.rejectedAt ?? h.approvedAt) != null ? ' • ${dateFmt.format((h.rejectedAt ?? h.approvedAt)!)}' : ''}',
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
                        ),
                        const SizedBox(height: 12),
                      ],

                      if (status == StockConversionStatus.voided &&
                          h.voidReason != null &&
                          h.voidReason!.isNotEmpty) ...[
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
                        const SizedBox(height: 12),
                      ],

                      // Header Info Card (2-column grid matching ConversionDetailPopUp.vue)
                      _buildHeaderInfoGrid(h, detail, status, dateFmt),
                      const SizedBox(height: 12),

                      if (_hasFulfillmentAdjustments(detail)) ...[
                        _buildFulfillmentAdjustmentBanner(detail),
                        const SizedBox(height: 12),
                      ],

                      if (detail.typeEnum == StockConversionType.oneToMany &&
                          h.yieldPercentage != null) ...[
                        _buildYieldBanner(h.yieldPercentage!),
                        const SizedBox(height: 12),
                      ],

                      if (detail.typeEnum == StockConversionType.oneToOne) ...[
                        const Text(
                          'Daftar Barang Konversi',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            if (constraints.maxWidth >= 600) {
                              return _buildDesktopDetailTable(
                                maxWidth: constraints.maxWidth,
                                items: detail.items,
                                showHpp: showHpp,
                              );
                            }
                            return _buildMobileDetailCards(
                              items: detail.items,
                              showHpp: showHpp,
                            );
                          },
                        ),
                      ] else
                        _buildMultiLineDetailSection(
                          detail: detail,
                          showHpp: showHpp,
                        ),
                    ],
                  ),
                ),

                // Footer Action Bar (PDF & Void on left, status actions on right)
                const Divider(height: 1, color: SolluColors.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (canDownloadPdf)
                            PopupMenuButton<String>(
                              tooltip: 'Unduh PDF / Cetak',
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
                                    title: Text('Unduh / Cetak PDF A4'),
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
                              child: Container(
                                height: 34,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: SolluColors.borderHover,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.picture_as_pdf_outlined,
                                      size: 15,
                                      color: SolluColors.textDark,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      status == StockConversionStatus.requested
                                          ? 'Picking List'
                                          : 'Unduh PDF',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: SolluColors.textDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          if (status == StockConversionStatus.rejected &&
                              !h.isOffline &&
                              policy.canDeleteRejected(
                                h,
                                currentOutletId: currentOutletId,
                              ))
                            OutlinedButton.icon(
                              onPressed: _isProcessing
                                  ? null
                                  : () => _handleDeleteRejected(detail),
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 15,
                                color: SolluColors.danger,
                              ),
                              label: const Text('Hapus'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SolluColors.danger,
                                side: const BorderSide(
                                  color: Color(0xFFFECACA),
                                ),
                                minimumSize: const Size(0, 34),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),

                          if ((status == StockConversionStatus.requested ||
                                  status ==
                                      StockConversionStatus.pendingApproval ||
                                  status ==
                                      StockConversionStatus.waitingReceipt ||
                                  status == StockConversionStatus.completed) &&
                              (status == StockConversionStatus.requested ||
                                  isOriginOutlet) &&
                              !h.isOffline &&
                              policy.canShowVoidActionFor(
                                h,
                                currentOutletId: currentOutletId,
                                actorOutletIds: actorOutletIds,
                              ))
                            OutlinedButton.icon(
                              onPressed: _isProcessing || policy.isStockFrozen
                                  ? null
                                  : () => _handleVoid(detail),
                              icon: const Icon(
                                Icons.block_outlined,
                                size: 15,
                                color: SolluColors.danger,
                              ),
                              label: const Text('Batalkan (Void)'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SolluColors.danger,
                                side: const BorderSide(
                                  color: Color(0xFFFECACA),
                                ),
                                minimumSize: const Size(0, 34),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                        ],
                      ),

                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (status == StockConversionStatus.rejected &&
                              !h.isOffline &&
                              policy.canEditRejected(
                                h,
                                currentOutletId: currentOutletId,
                              ))
                            ElevatedButton.icon(
                              onPressed: _isProcessing || policy.isStockFrozen
                                  ? null
                                  : () => _handleReviseRejected(detail),
                              icon: const Icon(Icons.edit_outlined, size: 15),
                              label: const Text('Revisi'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SolluColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                minimumSize: const Size(0, 34),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),

                          if ((status == StockConversionStatus.pendingApproval ||
                                  status == StockConversionStatus.requested) &&
                              policy.canShowReviewActionsFor(
                                h,
                                currentOutletId,
                              )) ...[
                            OutlinedButton(
                              onPressed: _isProcessing
                                  ? null
                                  : () => _handleReject(detail),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SolluColors.danger,
                                side: const BorderSide(
                                  color: Color(0xFFFECACA),
                                ),
                                minimumSize: const Size(0, 34),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text('Tolak'),
                            ),
                            ElevatedButton(
                              onPressed: _isProcessing || policy.isStockFrozen
                                  ? null
                                  : () => _handleApprove(detail),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SolluColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                minimumSize: const Size(0, 34),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: Text(
                                status == StockConversionStatus.requested
                                    ? 'Validasi & Proses'
                                    : 'Setujui',
                              ),
                            ),
                          ],

                          if (status == StockConversionStatus.waitingReceipt &&
                              canReceiveHere &&
                              policy.canShowReceiveActionsFor(
                                h,
                                currentOutletId,
                              ))
                            ElevatedButton.icon(
                              onPressed: _isProcessing || policy.isStockFrozen
                                  ? null
                                  : () => _handleReceive(detail),
                              icon: const Icon(
                                Icons.inventory_2_outlined,
                                size: 15,
                              ),
                              label: const Text('Terima Barang'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SolluColors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                minimumSize: const Size(0, 34),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                        ],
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

  Widget _buildHeaderInfoGrid(
    StockConversionRow h,
    StockConversionWithItems detail,
    StockConversionStatus status,
    DateFormat dateFmt,
  ) {
    final isReceiptMode = detail.modeEnum == StockConversionMode.withReceipt;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SolluColors.surfaceMuted.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SolluColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _metaCell('Nomor Dokumen', h.conversionNumber)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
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
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _metaCell('Outlet Asal', h.fromOutletName ?? '-'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _metaCell('Outlet Tujuan', h.toOutletName ?? '-'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Alur Dokumen',
                      style: TextStyle(
                        fontSize: 11,
                        color: SolluColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isReceiptMode
                            ? const Color(0xFFF5F3FF)
                            : const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: isReceiptMode
                              ? const Color(0xFFDDD6FE)
                              : const Color(0xFFBAE6FD),
                        ),
                      ),
                      child: Text(
                        detail.modeEnum.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isReceiptMode
                              ? const Color(0xFF7C3AED)
                              : SolluColors.info,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _metaCell('Tanggal Dibuat', dateFmt.format(h.createdAt)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tipe Konversi',
                      style: TextStyle(
                        fontSize: 11,
                        color: SolluColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: detail.typeEnum.backgroundColor,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: detail.typeEnum.borderColor,
                            ),
                          ),
                          child: Text(
                            detail.typeEnum.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: detail.typeEnum.textColor,
                            ),
                          ),
                        ),
                        if (detail.typeEnum == StockConversionType.oneToMany &&
                            detail.allocationMethodEnum != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2FE),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: const Color(0xFFBAE6FD),
                              ),
                            ),
                            child: Text(
                              detail.allocationMethodEnum!.label,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: SolluColors.info,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _metaCell('Dibuat Oleh', h.creatorName ?? '-')),
              const SizedBox(width: 12),
              Expanded(
                child: status == StockConversionStatus.rejected
                    ? ((h.rejecterName ?? h.approverName) != null &&
                              (h.rejecterName ?? h.approverName)!.isNotEmpty
                          ? _metaCell(
                              'Ditolak Oleh',
                              (h.rejectedAt ?? h.approvedAt) != null
                                  ? '${h.rejecterName ?? h.approverName} (${dateFmt.format((h.rejectedAt ?? h.approvedAt)!)})'
                                  : (h.rejecterName ?? h.approverName)!,
                            )
                          : const SizedBox.shrink())
                    : ((h.approverName != null && h.approverName!.isNotEmpty)
                          ? _metaCell(
                              'Disetujui / Diterapkan Oleh',
                              h.approvedAt != null
                                  ? '${h.approverName} (${dateFmt.format(h.approvedAt!)})'
                                  : h.approverName!,
                            )
                          : const SizedBox.shrink()),
              ),
            ],
          ),
          if (h.receiverName != null && h.receiverName!.isNotEmpty) ...[
            const SizedBox(height: 10),
            _metaCell(
              'Diterima Oleh',
              h.receivedAt != null
                  ? '${h.receiverName} (${dateFmt.format(h.receivedAt!)})'
                  : h.receiverName!,
            ),
          ],
          if (h.notes != null && h.notes!.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: SolluColors.border),
            const SizedBox(height: 8),
            const Text(
              'Catatan',
              style: TextStyle(fontSize: 11, color: SolluColors.textMuted),
            ),
            const SizedBox(height: 2),
            Text(
              h.notes!,
              style: const TextStyle(fontSize: 12, color: SolluColors.textDark),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildYieldBanner(double yieldPct) {
    final isOver = yieldPct > 100.5;
    final isUnder = yieldPct < 99.5;
    final bg = isOver
        ? const Color(0xFFFFFBEB)
        : (isUnder ? const Color(0xFFF0F9FF) : const Color(0xFFECFDF5));
    final border = isOver
        ? const Color(0xFFFDE68A)
        : (isUnder ? const Color(0xFFBAE6FD) : const Color(0xFFA7F3D0));
    final fg = isOver
        ? const Color(0xFF92400E)
        : (isUnder ? const Color(0xFF075985) : const Color(0xFF065F46));
    final icon = isOver
        ? Icons.warning_amber_rounded
        : (isUnder ? Icons.info_outline : Icons.check_circle_outline);
    final msg = isOver
        ? 'Total pecahan melebihi estimasi sumber (+${(yieldPct - 100).toStringAsFixed(1)}%)'
        : (isUnder
              ? 'Tersisa ${(100 - yieldPct).toStringAsFixed(1)}% belum dipecah / susut normal'
              : 'Total pecahan pas 100% sesuai estimasi sumber');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              msg,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
          Text(
            '${yieldPct.toStringAsFixed(2)}%',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMultiLineDetailSection({
    required StockConversionWithItems detail,
    required bool showHpp,
  }) {
    final isOneToMany = detail.typeEnum == StockConversionType.oneToMany;
    final sources = detail.sourceLines;
    final targets = detail.targetLines;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '1. Barang Sumber (Stok Keluar)',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: SolluColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: SolluColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: SolluColors.border),
          ),
          child: Column(
            children: [
              for (int i = 0; i < sources.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: Color(0xFFF1F5F9)),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sources[i].name,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: SolluColors.textDark,
                              ),
                            ),
                            Text(
                              'Kode: ${sources[i].code ?? '-'} • ${sources[i].uom}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: SolluColors.neutralMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '-${StockConversionPdfService.formatQty(sources[i].qty)} ${sources[i].uom}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.danger,
                        ),
                      ),
                      if (showHpp) ...[
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              StockConversionPdfService.formatRupiah(
                                sources[i].totalCost,
                              ),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: SolluColors.textDark,
                              ),
                            ),
                            Text(
                              '${StockConversionPdfService.formatRupiah(sources[i].unitCost)}/unit',
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: SolluColors.neutralMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          '2. Barang Tujuan (Stok Masuk)',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: SolluColors.textDark,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: SolluColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: SolluColors.border),
          ),
          child: Column(
            children: [
              for (int i = 0; i < targets.length; i++) ...[
                if (i > 0) const Divider(height: 1, color: Color(0xFFF1F5F9)),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              targets[i].name,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: SolluColors.textDark,
                              ),
                            ),
                            Text(
                              'Kode: ${targets[i].code ?? '-'} • ${targets[i].uom}'
                              '${isOneToMany && targets[i].conversionFactor != null ? ' • Faktor 1:${StockConversionPdfService.formatQty(targets[i].conversionFactor)}' : ''}'
                              '${isOneToMany && targets[i].costAllocationRatio != null ? ' • Porsi ${(targets[i].costAllocationRatio! * 100).toStringAsFixed(1)}%' : ''}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: SolluColors.neutralMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '+${StockConversionPdfService.formatQty(targets[i].qtyReceived > 0 ? targets[i].qtyReceived : targets[i].qty)} ${targets[i].uom}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: SolluColors.success,
                            ),
                          ),
                          if (targets[i].qtyDifference > 0)
                            Text(
                              'Selisih: -${StockConversionPdfService.formatQty(targets[i].qtyDifference)}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: SolluColors.danger,
                              ),
                            ),
                        ],
                      ),
                      if (showHpp) ...[
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              StockConversionPdfService.formatRupiah(
                                targets[i].unitCost,
                              ),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: SolluColors.textDark,
                              ),
                            ),
                            Text(
                              'Total: ${StockConversionPdfService.formatRupiah(targets[i].totalCost)}',
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: SolluColors.neutralMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopDetailTable({
    required double maxWidth,
    required List<StockConversionItemRow> items,
    required bool showHpp,
  }) {
    final minTableWidth = showHpp ? 860.0 : 640.0;
    final tableWidth = math.max(maxWidth, minTableWidth);
    const thStyle = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w600,
      color: SolluColors.textMuted,
    );

    return Container(
      decoration: BoxDecoration(
        color: SolluColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SolluColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Scrollbar(
        controller: _tableHScrollCtrl,
        thumbVisibility: tableWidth > maxWidth,
        child: SingleChildScrollView(
          controller: _tableHScrollCtrl,
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: tableWidth,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: const BoxDecoration(
                    color: SolluColors.surfaceMuted,
                    border: Border(
                      bottom: BorderSide(color: SolluColors.border),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        flex: 24,
                        child: Text('Barang Sumber', style: thStyle),
                      ),
                      const SizedBox(
                        width: 96,
                        child: Text(
                          'Qty Keluar',
                          textAlign: TextAlign.right,
                          style: thStyle,
                        ),
                      ),
                      if (showHpp)
                        const SizedBox(
                          width: 115,
                          child: Text(
                            'Total HPP',
                            textAlign: TextAlign.right,
                            style: thStyle,
                          ),
                        ),
                      const SizedBox(width: 12),
                      const Expanded(
                        flex: 24,
                        child: Text('Barang Tujuan', style: thStyle),
                      ),
                      const SizedBox(
                        width: 105,
                        child: Text(
                          'Qty Target',
                          textAlign: TextAlign.right,
                          style: thStyle,
                        ),
                      ),
                      const SizedBox(
                        width: 115,
                        child: Text(
                          'Qty Diterima',
                          textAlign: TextAlign.right,
                          style: thStyle,
                        ),
                      ),
                      if (showHpp)
                        const SizedBox(
                          width: 115,
                          child: Text(
                            'HPP / Unit',
                            textAlign: TextAlign.right,
                            style: thStyle,
                          ),
                        ),
                    ],
                  ),
                ),
                for (int i = 0; i < items.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  _buildDesktopDetailRow(items[i], showHpp: showHpp),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopDetailRow(
    StockConversionItemRow item, {
    required bool showHpp,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.sourceName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SolluColors.textDark,
                  ),
                ),
                Text(
                  'Kode: ${item.sourceCode ?? '-'} • ${item.sourceUom}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: SolluColors.neutralMuted,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 96,
            child: Text(
              '-${StockConversionPdfService.formatQty(item.sourceQty)}',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: SolluColors.danger,
              ),
            ),
          ),
          if (showHpp)
            SizedBox(
              width: 115,
              child: Text(
                StockConversionPdfService.formatRupiah(item.totalSourceCost),
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 12,
                  color: SolluColors.textDark,
                ),
              ),
            ),
          const SizedBox(width: 12),
          Expanded(
            flex: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.targetName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SolluColors.textDark,
                  ),
                ),
                Text(
                  'Kode: ${item.targetCode ?? '-'} • ${item.targetUom}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: SolluColors.neutralMuted,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 105,
            child: Text(
              StockConversionPdfService.formatQty(item.targetQty),
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 12, color: SolluColors.textDark),
            ),
          ),
          SizedBox(
            width: 115,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '+${StockConversionPdfService.formatQty(item.qtyReceived)}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: SolluColors.success,
                  ),
                ),
                if (item.qtyDifference > 0)
                  Text(
                    'Selisih: -${StockConversionPdfService.formatQty(item.qtyDifference)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: SolluColors.danger,
                    ),
                  ),
              ],
            ),
          ),
          if (showHpp)
            SizedBox(
              width: 115,
              child: Text(
                StockConversionPdfService.formatRupiah(item.targetUnitCost),
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 12,
                  color: SolluColors.textDark,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMobileDetailCards({
    required List<StockConversionItemRow> items,
    required bool showHpp,
  }) {
    return Column(
      children: [
        for (final item in items)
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
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: SolluColors.textDark,
                            ),
                          ),
                          Text(
                            'Qty: -${StockConversionPdfService.formatQty(item.sourceQty)} ${item.sourceUom}',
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
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.arrow_forward,
                        size: 16,
                        color: SolluColors.primary,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: SolluColors.textDark,
                            ),
                          ),
                          Text(
                            'Diterima: +${StockConversionPdfService.formatQty(item.qtyReceived)} ${item.targetUom}',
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
                if (showHpp && item.totalSourceCost != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Total HPP: ${StockConversionPdfService.formatRupiah(item.totalSourceCost)} • HPP/Unit: ${StockConversionPdfService.formatRupiah(item.targetUnitCost)}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: SolluColors.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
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

  bool _hasFulfillmentAdjustments(StockConversionWithItems detail) {
    if (detail.typeEnum == StockConversionType.oneToOne) {
      return detail.items.any(
        (i) =>
            (i.fulfillmentNote != null && i.fulfillmentNote!.isNotEmpty) ||
            (i.requestedSourceQty != null &&
                (i.requestedSourceQty! - i.sourceQty).abs() > 0.0001) ||
            (i.requestedTargetQty != null &&
                (i.requestedTargetQty! - i.targetQty).abs() > 0.0001),
      );
    }
    return detail.lines.any(
      (l) =>
          (l.fulfillmentNote != null && l.fulfillmentNote!.isNotEmpty) ||
          (l.qtyRequested != null &&
              (l.qtyRequested! - l.qty).abs() > 0.0001),
    );
  }

  Widget _buildFulfillmentAdjustmentBanner(StockConversionWithItems detail) {
    final notes = <String>[];
    if (detail.typeEnum == StockConversionType.oneToOne) {
      for (final i in detail.items) {
        final parts = <String>[];
        if (i.requestedSourceQty != null &&
            (i.requestedSourceQty! - i.sourceQty).abs() > 0.0001) {
          parts.add(
            'Sumber: ${StockConversionPdfService.formatQty(i.requestedSourceQty)} → ${StockConversionPdfService.formatQty(i.sourceQty)} ${i.sourceUom}',
          );
        }
        if (i.requestedTargetQty != null &&
            (i.requestedTargetQty! - i.targetQty).abs() > 0.0001) {
          parts.add(
            'Hasil: ${StockConversionPdfService.formatQty(i.requestedTargetQty)} → ${StockConversionPdfService.formatQty(i.targetQty)} ${i.targetUom}',
          );
        }
        if (i.fulfillmentNote != null && i.fulfillmentNote!.isNotEmpty) {
          parts.add('Catatan: ${i.fulfillmentNote}');
        }
        if (parts.isNotEmpty) {
          notes.add('${i.sourceName} → ${i.targetName} (${parts.join(' • ')})');
        }
      }
    } else {
      for (final l in detail.lines) {
        final parts = <String>[];
        if (l.qtyRequested != null &&
            (l.qtyRequested! - l.qty).abs() > 0.0001) {
          parts.add(
            '${StockConversionPdfService.formatQty(l.qtyRequested)} → ${StockConversionPdfService.formatQty(l.qty)} ${l.uom}',
          );
        }
        if (l.fulfillmentNote != null && l.fulfillmentNote!.isNotEmpty) {
          parts.add('Catatan: ${l.fulfillmentNote}');
        }
        if (parts.isNotEmpty) {
          notes.add('${l.name} (${parts.join(' • ')})');
        }
      }
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFE0F2FE),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF7DD3FC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Penyesuaian Pemenuhan Gudang',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0369A1),
            ),
          ),
          const SizedBox(height: 4),
          for (final n in notes)
            Text(
              '• $n',
              style: const TextStyle(fontSize: 11.5, color: SolluColors.textDark),
            ),
        ],
      ),
    );
  }

  Widget _buildStepper(StockConversionWithItems detail) {
    final status = detail.statusEnum;
    final hasApproval = detail.header.requiresApproval;
    final hasReceipt =
        detail.modeEnum == StockConversionMode.withReceipt ||
        status == StockConversionStatus.waitingReceipt;

    final steps = detail.isPullRequest
        ? <String>[
            'Diminta',
            if (hasReceipt) 'Menunggu Penerimaan',
            if (status == StockConversionStatus.rejected)
              'Ditolak'
            else if (status == StockConversionStatus.voided)
              'Dibatalkan'
            else
              'Selesai',
          ]
        : <String>[
            'Draf',
            if (hasApproval) 'Pengajuan',
            if (hasReceipt) 'Menunggu Penerimaan',
            if (status == StockConversionStatus.rejected)
              'Ditolak'
            else if (status == StockConversionStatus.voided)
              'Dibatalkan'
            else
              'Selesai',
          ];

    int activeIdx = 0;
    if (detail.isPullRequest) {
      switch (status) {
        case StockConversionStatus.draft:
        case StockConversionStatus.requested:
        case StockConversionStatus.pendingApproval:
          activeIdx = 0;
          break;
        case StockConversionStatus.waitingReceipt:
          activeIdx = hasReceipt ? 1 : 0;
          break;
        case StockConversionStatus.completed:
        case StockConversionStatus.rejected:
        case StockConversionStatus.voided:
          activeIdx = steps.length - 1;
          break;
      }
    } else {
      switch (status) {
        case StockConversionStatus.draft:
          activeIdx = 0;
          break;
        case StockConversionStatus.requested:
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
