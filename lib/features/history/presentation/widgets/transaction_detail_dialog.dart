import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/sync/providers/sync_providers.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/features/history/presentation/widgets/edit_payment_method_dialog.dart';
import 'package:sollu_pos_client/features/history/presentation/widgets/history_data_table.dart';
import 'package:sollu_pos_client/features/history/presentation/widgets/void_transaction_dialog.dart';
import 'package:sollu_pos_client/features/pos/data/transaction_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/printer_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

/// Read-only Transaction Detail Modal aligned with `ProductDetailDialog`
/// (`BorderRadius.circular(16)`, `SolluColors.border`, Zero Shadow).
class TransactionDetailDialog extends ConsumerWidget {
  final String transactionId;
  final Future<void> Function(String transactionId)? onRetrySync;
  final Future<void> Function(String transactionId)? onReprint;
  final Future<void> Function(Transaction transaction)? onVoidTransaction;

  const TransactionDetailDialog({
    super.key,
    required this.transactionId,
    this.onRetrySync,
    this.onReprint,
    this.onVoidTransaction,
  });

  static Future<void> show(
    BuildContext context, {
    required String transactionId,
    Future<void> Function(String transactionId)? onRetrySync,
    Future<void> Function(String transactionId)? onReprint,
    Future<void> Function(Transaction transaction)? onVoidTransaction,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => TransactionDetailDialog(
        transactionId: transactionId,
        onRetrySync: onRetrySync,
        onReprint: onReprint,
        onVoidTransaction: onVoidTransaction,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(transactionDetailProvider(transactionId));
    final detail = detailAsync.asData?.value;
    final tx = detail?.transaction;

    return Dialog(
      backgroundColor: SolluColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: SolluColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 720),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context, tx),
            Flexible(
              child: detailAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Gagal memuat detail: $err',
                      style: const TextStyle(color: SolluColors.danger),
                    ),
                  ),
                ),
                data: (loadedDetail) {
                  if (loadedDetail == null) {
                    return const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'Data transaksi tidak ditemukan.',
                          style: TextStyle(color: SolluColors.textMuted),
                        ),
                      ),
                    );
                  }
                  return _buildBody(loadedDetail);
                },
              ),
            ),
            _buildFooter(context, ref, tx),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, Transaction? tx) {
    final isVoid = tx?.status == 'void';
    final isPaid = tx != null && !isVoid && tx.paymentStatus == 'paid';
    final timeStr = tx != null
        ? DateFormat('dd MMM yyyy, HH:mm:ss').format(tx.createdAt)
        : 'Memuat transaksi...';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: SolluColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isVoid
                  ? SolluColors.danger.withValues(alpha: 0.08)
                  : SolluColors.background,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isVoid
                    ? SolluColors.danger.withValues(alpha: 0.25)
                    : SolluColors.border,
              ),
            ),
            child: Icon(
              isVoid ? Icons.cancel_outlined : Icons.receipt_long_outlined,
              color: isVoid ? SolluColors.danger : SolluColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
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
                      tx?.transactionNumber ?? 'Detail Transaksi',
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                        color: SolluColors.textDark,
                      ),
                    ),
                    if (tx != null)
                      _DialogBadge(
                        label: resolveHistoryPaymentStatusLabel(tx),
                        fg: isVoid
                            ? SolluColors.danger
                            : (isPaid
                                  ? SolluColors.success
                                  : SolluColors.warning),
                        bg:
                            (isVoid
                                    ? SolluColors.danger
                                    : (isPaid
                                          ? SolluColors.success
                                          : SolluColors.warning))
                                .withValues(alpha: 0.12),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  timeStr,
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
            icon: const Icon(
              Icons.close_rounded,
              color: SolluColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(TransactionDetailData detail) {
    final tx = detail.transaction;
    final isVoid = tx.status == 'void';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isVoid) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: SolluColors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: SolluColors.danger.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.cancel_outlined,
                    size: 16,
                    color: SolluColors.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tx.notes ?? 'Transaksi telah dibatalkan (VOID).',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: SolluColors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Metadata Summary Box
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: SolluColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SolluColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _InfoCell(
                        label: 'Channel',
                        value: resolveHistoryChannelLabel(tx.channel),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _InfoCell(
                        label: 'Status Sync',
                        value: resolveHistorySyncStatusLabel(tx),
                        valueColor: !tx.isOffline
                            ? SolluColors.success
                            : (tx.syncStatus == 'failed'
                                  ? SolluColors.danger
                                  : SolluColors.warning),
                      ),
                    ),
                    if (tx.cashierName != null && tx.cashierName!.trim().isNotEmpty) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: _InfoCell(
                          label: 'Kasir',
                          value: tx.cashierName!.trim(),
                        ),
                      ),
                    ],
                    if (detail.customer != null) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: _InfoCell(
                          label: 'Pelanggan',
                          value: detail.customer!.name,
                        ),
                      ),
                    ],
                  ],
                ),
                if (!isVoid &&
                    tx.notes != null &&
                    tx.notes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: SolluColors.border),
                  const SizedBox(height: 10),
                  _InfoCell(label: 'Catatan', value: tx.notes!.trim()),
                ],
              ],
            ),
          ),

          const SizedBox(height: 18),
          const Text(
            'Daftar Produk',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: SolluColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: SolluColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SolluColors.border),
            ),
            child: detail.items.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: Text(
                      'Tidak ada item produk.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: SolluColors.textMuted,
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (int i = 0; i < detail.items.length; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, color: SolluColors.border),
                        _buildItemRow(
                          detail.items[i],
                          detail.modifiersByItemId[detail.items[i].id] ??
                              const [],
                        ),
                      ],
                    ],
                  ),
          ),

          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: SolluColors.surfaceMuted,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SolluColors.border),
            ),
            child: Column(
              children: [
                _buildDetailRow(
                  'Subtotal',
                  CurrencyFormatter.format(tx.subtotal.toInt()),
                ),
                if (tx.discountAmount > 0)
                  _buildDetailRow(
                    'Diskon${tx.promoName != null ? " (${tx.promoName})" : ""}',
                    '- ${CurrencyFormatter.format(tx.discountAmount.toInt())}',
                    isGreen: true,
                  ),
                if (tx.serviceChargeAmount > 0)
                  _buildDetailRow(
                    'Service Charge',
                    CurrencyFormatter.format(tx.serviceChargeAmount.toInt()),
                  ),
                if (tx.taxAmount > 0)
                  _buildDetailRow(
                    'Pajak',
                    CurrencyFormatter.format(tx.taxAmount.toInt()),
                  ),
                const SizedBox(height: 8),
                const Divider(height: 1, color: SolluColors.border),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Pembayaran',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14.5,
                        color: SolluColors.textDark,
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(tx.total.toInt()),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: isVoid
                            ? SolluColors.textMuted
                            : SolluColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (detail.payments.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SolluColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: SolluColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'Metode: ${detail.paymentMethods.isNotEmpty ? detail.paymentMethods.map((m) => m.name).toSet().join(" + ") : (detail.paymentMethod?.name ?? "Tunai")}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (tx.isOffline)
                        Flexible(
                          child: Text(
                            tx.syncStatus == 'failed'
                                ? 'Gagal: ${tx.lastSyncError ?? "Server menolak"}'
                                : 'Status: Menunggu Sinkronisasi',
                            textAlign: TextAlign.end,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: tx.syncStatus == 'failed'
                                  ? SolluColors.danger
                                  : SolluColors.warning,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      else
                        const Text(
                          'Status: Tersinkronisasi',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: SolluColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                  if (detail.payments.length > 1) ...[
                    const SizedBox(height: 8),
                    const Divider(height: 1, color: SolluColors.border),
                    const SizedBox(height: 6),
                    for (final pay in detail.payments)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  detail.paymentMethods
                                          .where((m) => m.id == pay.paymentMethodId)
                                          .map((m) => m.name)
                                          .firstOrNull ??
                                      'Tunai',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: SolluColors.textMuted,
                                  ),
                                ),
                                Text(
                                  CurrencyFormatter.format(
                                    (pay.amount - pay.changeAmount).toInt(),
                                  ),
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: SolluColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                            if (pay.paymentReference != null &&
                                pay.paymentReference!.trim().isNotEmpty)
                              Text(
                                'Ref: ${pay.paymentReference!.trim()}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: SolluColors.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ] else if (detail.payments.isNotEmpty &&
                      detail.payments.first.paymentReference != null &&
                      detail.payments.first.paymentReference!.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Ref: ${detail.payments.first.paymentReference!.trim()}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: SolluColors.textMuted,
                      ),
                    ),
                  ],
                  if (detail.payments.fold<double>(
                        0.0,
                        (sum, p) => sum + p.changeAmount,
                      ) >
                      0) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Kembalian: ${CurrencyFormatter.format(detail.payments.fold<double>(0.0, (sum, p) => sum + p.changeAmount).toInt())}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: SolluColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemRow(
    TransactionItem item,
    List<TransactionItemModifier> mods,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${item.qty.toInt()}x ${item.productName}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: SolluColors.textDark,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                CurrencyFormatter.format(item.subtotal.toInt()),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: SolluColors.textDark,
                ),
              ),
            ],
          ),
          if (mods.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 14, top: 3),
              child: Text(
                'Modifier: ${mods.map((m) => m.modifierName).join(", ")}',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: SolluColors.textMuted,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isGreen = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: SolluColors.textMuted),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: isGreen ? SolluColors.success : SolluColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(
    BuildContext context,
    WidgetRef ref,
    Transaction? tx,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: const BoxDecoration(
        color: SolluColors.surfaceMuted,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(15)),
        border: Border(top: BorderSide(color: SolluColors.border)),
      ),
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: 8,
        runSpacing: 8,
        children: [
          if (tx?.isOffline == true)
            OutlinedButton.icon(
              onPressed: () async {
                if (onRetrySync != null) {
                  Navigator.of(context).pop();
                  await onRetrySync!(transactionId);
                  return;
                }
                final messenger = ScaffoldMessenger.of(context);
                final container = ProviderScope.containerOf(
                  context,
                  listen: false,
                );
                final syncEngine = ref.read(syncEngineProvider);
                Navigator.of(context).pop();
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Menyinkronkan transaksi ke server...'),
                    duration: Duration(seconds: 1),
                    backgroundColor: SolluColors.primary,
                  ),
                );

                final result = await syncEngine.retryItem(transactionId);
                container.invalidate(transactionDetailProvider(transactionId));
                final success = result.success;

                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      success
                          ? 'Transaksi berhasil disinkronkan ke server!'
                          : 'Gagal sinkronisasi. Periksa koneksi atau detail error.',
                    ),
                    backgroundColor: success
                        ? SolluColors.success
                        : SolluColors.danger,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              icon: const Icon(Icons.sync_rounded, size: 16),
              label: const Text('Sinkron Ulang'),
              style: OutlinedButton.styleFrom(
                foregroundColor: SolluColors.primary,
                side: const BorderSide(color: SolluColors.primaryBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          if (tx != null)
            OutlinedButton.icon(
              onPressed: () async {
                if (onReprint != null) {
                  Navigator.of(context).pop();
                  await onReprint!(transactionId);
                  return;
                }
                final messenger = ScaffoldMessenger.of(context);
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Mencetak ulang struk...'),
                    duration: Duration(seconds: 1),
                    backgroundColor: SolluColors.secondary,
                  ),
                );

                final result = await printTransactionReceiptAction(
                  ref: ref,
                  transactionId: transactionId,
                );
                if (context.mounted) {
                  Navigator.of(context).pop();
                }

                messenger.showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        Icon(
                          result.success
                              ? Icons.check_circle
                              : Icons.error_outline,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(result.message)),
                      ],
                    ),
                    backgroundColor: result.success
                        ? SolluColors.success
                        : SolluColors.danger,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.print_outlined, size: 16),
              label: const Text('Cetak Struk'),
              style: OutlinedButton.styleFrom(
                foregroundColor: SolluColors.textDark,
                side: const BorderSide(color: SolluColors.borderHover),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          if (tx != null &&
              (tx.status == 'completed' || tx.status == 'paid') &&
              tx.shiftId != null)
            Consumer(
              builder: (ctx, ref, _) {
                final activeShift = ref.watch(activeShiftProvider).asData?.value;
                final isOpenShiftTx =
                    activeShift != null &&
                    activeShift.status == 'open' &&
                    activeShift.id == tx.shiftId;
                if (!isOpenShiftTx) return const SizedBox.shrink();
                return OutlinedButton.icon(
                  onPressed: () async {
                    final updated = await EditPaymentMethodDialog.show(
                      context,
                      transactionId: tx.id,
                    );
                    if (updated == true) {
                      ref.invalidate(transactionDetailProvider(transactionId));
                    }
                  },
                  icon: const Icon(
                    Icons.swap_horiz_rounded,
                    size: 16,
                    color: SolluColors.primary,
                  ),
                  label: const Text(
                    'Ubah Metode Bayar',
                    style: TextStyle(
                      color: SolluColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: SolluColors.primary.withValues(alpha: 0.45),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                );
              },
            ),
          if (tx != null && tx.status != 'void')
            OutlinedButton.icon(
              onPressed: () async {
                if (onVoidTransaction != null) {
                  Navigator.of(context).pop();
                  await onVoidTransaction!(tx);
                  return;
                }
                final container = ProviderScope.containerOf(
                  context,
                  listen: false,
                );
                final navigatorContext = Navigator.of(context).context;
                Navigator.of(context).pop();
                final voided = await VoidTransactionDialog.show(
                  navigatorContext,
                  transaction: tx,
                );
                if (voided == true) {
                  container.invalidate(
                    transactionDetailProvider(transactionId),
                  );
                }
              },
              icon: const Icon(
                Icons.cancel_outlined,
                size: 16,
                color: SolluColors.danger,
              ),
              label: const Text(
                'Void Transaksi',
                style: TextStyle(
                  color: SolluColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                  color: SolluColors.danger.withValues(alpha: 0.4),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}

class _DialogBadge extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;

  const _DialogBadge({
    required this.label,
    required this.fg,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}

class _InfoCell extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoCell({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: SolluColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: valueColor ?? SolluColors.textDark,
          ),
        ),
      ],
    );
  }
}
