import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/features/pos/data/transaction_repository.dart';

/// Sort fields supported by [HistoryDataTable] and `HistoryScreen`.
enum HistorySortField {
  transactionNumber,
  createdAt,
  channel,
  notes,
  paymentMethod,
  paymentStatus,
  total,
}

String resolveHistoryChannelLabel(String channel) {
  switch (channel.trim().toLowerCase()) {
    case 'pos':
      return 'POS Kasir';
    case 'direct':
      return 'Penjualan Langsung';
    case 'invoice':
      return 'Invoice / PO';
    case 'wholesale':
      return 'Wholesale';
    default:
      return channel.toUpperCase();
  }
}

String resolveHistoryPaymentStatusLabel(Transaction tx) {
  if (tx.status == 'void') return 'VOID';
  switch (tx.paymentStatus.trim().toLowerCase()) {
    case 'paid':
      return 'Lunas';
    case 'partial':
      return 'Sebagian';
    case 'unpaid':
      return 'Belum Bayar';
    case 'draft':
      return 'Draf';
    default:
      return tx.paymentStatus.toUpperCase();
  }
}

String resolveHistorySyncStatusLabel(Transaction tx) {
  if (!tx.isOffline) return 'Tersinkron';
  switch (tx.syncStatus.trim().toLowerCase()) {
    case 'failed':
      return 'Gagal Sync';
    case 'syncing':
      return 'Menyinkronkan';
    default:
      return 'Menunggu Sync';
  }
}

/// ERP/SaaS-grade Data Table for `HistoryScreen`, aligned with `Table.vue` in `sollu-app`.
///
/// - Desktop/Tablet (`>= 768px`): Sortable sticky-header table with horizontal scroll safety.
/// - Mobile (`< 768px`): Touch-friendly compact cards (`>= 48dp` tap target) with `Wrap` badges.
class HistoryDataTable extends StatelessWidget {
  final List<Transaction> transactions;
  final Map<String, List<TransactionPaymentMethodInfo>> paymentMethodsByTxId;
  final HistorySortField sortField;
  final bool sortAscending;
  final ValueChanged<HistorySortField> onSort;
  final ValueChanged<Transaction> onRowTap;

  const HistoryDataTable({
    super.key,
    required this.transactions,
    this.paymentMethodsByTxId = const {},
    required this.sortField,
    required this.sortAscending,
    required this.onSort,
    required this.onRowTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 768) {
          return _buildMobileList();
        }
        return _buildDesktopTable(constraints.maxWidth);
      },
    );
  }

  Widget _buildDesktopTable(double availableWidth) {
    const double minTableWidth = 980;
    final tableWidth = availableWidth > minTableWidth
        ? availableWidth
        : minTableWidth;

    return Scrollbar(
      thumbVisibility: availableWidth < minTableWidth,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: tableWidth,
          child: Column(
            children: [
              // Sticky Table Header (Slate 100, Zero Shadow)
              Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: const BoxDecoration(
                  color: SolluColors.background,
                  border: Border(
                    bottom: BorderSide(color: SolluColors.border),
                  ),
                ),
                child: Row(
                  children: [
                    _SortableHeaderCell(
                      label: 'No. Transaksi',
                      flex: 24,
                      field: HistorySortField.transactionNumber,
                      activeField: sortField,
                      ascending: sortAscending,
                      onSort: onSort,
                    ),
                    _SortableHeaderCell(
                      label: 'Waktu',
                      flex: 14,
                      field: HistorySortField.createdAt,
                      activeField: sortField,
                      ascending: sortAscending,
                      onSort: onSort,
                    ),
                    _SortableHeaderCell(
                      label: 'Channel',
                      flex: 12,
                      field: HistorySortField.channel,
                      activeField: sortField,
                      ascending: sortAscending,
                      onSort: onSort,
                    ),
                    _SortableHeaderCell(
                      label: 'Promo / Catatan',
                      flex: 15,
                      field: HistorySortField.notes,
                      activeField: sortField,
                      ascending: sortAscending,
                      onSort: onSort,
                    ),
                    _SortableHeaderCell(
                      label: 'Pembayaran',
                      flex: 14,
                      field: HistorySortField.paymentMethod,
                      activeField: sortField,
                      ascending: sortAscending,
                      onSort: onSort,
                    ),
                    _SortableHeaderCell(
                      label: 'Status Bayar',
                      flex: 10,
                      field: HistorySortField.paymentStatus,
                      activeField: sortField,
                      ascending: sortAscending,
                      onSort: onSort,
                    ),
                    _SortableHeaderCell(
                      label: 'Total',
                      flex: 11,
                      field: HistorySortField.total,
                      activeField: sortField,
                      ascending: sortAscending,
                      alignRight: true,
                      onSort: onSort,
                    ),
                    const SizedBox(
                      width: 92,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text('Aksi', style: _headerTextStyle),
                      ),
                    ),
                  ],
                ),
              ),

              // Virtualized Rows
              Expanded(
                child: ListView.separated(
                  itemCount: transactions.length,
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    thickness: 1,
                    color: SolluColors.border,
                  ),
                  itemBuilder: (context, index) {
                    final tx = transactions[index];
                    final paymentLabel = resolveTransactionPaymentLabel(
                      tx,
                      paymentMethodsByTxId[tx.id],
                    );
                    return _DesktopTransactionRow(
                      tx: tx,
                      paymentMethodLabel: paymentLabel,
                      onTap: () => onRowTap(tx),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileList() {
    return ListView.separated(
      padding: const EdgeInsets.all(10),
      itemCount: transactions.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final tx = transactions[index];
        final isVoid = tx.status == 'void';
        final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(tx.createdAt);
        final noteText = _resolveNoteSummary(tx);
        final paymentLabel = resolveTransactionPaymentLabel(
          tx,
          paymentMethodsByTxId[tx.id],
        );

        return Material(
          color: SolluColors.surface,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: () => onRowTap(tx),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              constraints: const BoxConstraints(minHeight: 72),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: SolluColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _TransactionIconBox(isVoid: isVoid),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                tx.transactionNumber,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  color: isVoid
                                      ? SolluColors.textMuted
                                      : SolluColors.textDark,
                                  decoration: isVoid
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              CurrencyFormatter.format(tx.total.toInt()),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13.5,
                                color: isVoid
                                    ? SolluColors.textMuted
                                    : SolluColors.primary,
                                decoration: isVoid
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          noteText.isNotEmpty ? '$dateStr • $noteText' : dateStr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: SolluColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _ChannelPill(channel: tx.channel),
                            if (paymentLabel != '-')
                              _PaymentMethodPill(label: paymentLabel),
                            _PaymentStatusPill(tx: tx),
                            if (tx.isOffline) _LocalDeliveryBadge(tx: tx),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static String _resolveNoteSummary(Transaction tx) {
    final parts = <String>[];
    if (tx.promoName != null && tx.promoName!.trim().isNotEmpty) {
      parts.add('Promo: ${tx.promoName!.trim()}');
    }
    if (tx.notes != null && tx.notes!.trim().isNotEmpty) {
      parts.add(tx.notes!.trim());
    }
    return parts.join(' • ');
  }
}

const TextStyle _headerTextStyle = TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w600,
  color: SolluColors.neutralDarker,
);

class _SortableHeaderCell extends StatelessWidget {
  final String label;
  final int flex;
  final HistorySortField field;
  final HistorySortField activeField;
  final bool ascending;
  final bool alignRight;
  final ValueChanged<HistorySortField> onSort;

  const _SortableHeaderCell({
    required this.label,
    required this.flex,
    required this.field,
    required this.activeField,
    required this.ascending,
    required this.onSort,
    this.alignRight = false,
  });

  @override
  Widget build(BuildContext context) {
    final isActive = field == activeField;
    return Expanded(
      flex: flex,
      child: InkWell(
        onTap: () => onSort(field),
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Row(
            mainAxisAlignment: alignRight
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _headerTextStyle.copyWith(
                    color: isActive
                        ? SolluColors.primary
                        : SolluColors.neutralDarker,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                isActive
                    ? (ascending
                          ? Icons.arrow_upward_rounded
                          : Icons.arrow_downward_rounded)
                    : Icons.unfold_more_rounded,
                size: 14,
                color: isActive ? SolluColors.primary : SolluColors.neutralMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DesktopTransactionRow extends StatefulWidget {
  final Transaction tx;
  final String paymentMethodLabel;
  final VoidCallback onTap;

  const _DesktopTransactionRow({
    required this.tx,
    required this.paymentMethodLabel,
    required this.onTap,
  });

  @override
  State<_DesktopTransactionRow> createState() => _DesktopTransactionRowState();
}

class _DesktopTransactionRowState extends State<_DesktopTransactionRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final tx = widget.tx;
    final isVoid = tx.status == 'void';
    final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(tx.createdAt);
    final hasPromo = tx.promoName != null && tx.promoName!.trim().isNotEmpty;
    final hasNotes = tx.notes != null && tx.notes!.trim().isNotEmpty;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: _hovered ? SolluColors.surfaceMuted : SolluColors.surface,
          child: Row(
            children: [
              // 1. No. Transaksi + Penanda Offline/Perlu Cek non-teknis
              Expanded(
                flex: 24,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Row(
                    children: [
                      _TransactionIconBox(isVoid: isVoid),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                tx.transactionNumber,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isVoid
                                      ? SolluColors.textMuted
                                      : SolluColors.textDark,
                                  decoration: isVoid
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                            ),
                            if (tx.isOffline) ...[
                              const SizedBox(width: 6),
                              _LocalDeliveryBadge(tx: tx),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. Waktu
              Expanded(
                flex: 14,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    dateStr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: SolluColors.textMuted,
                    ),
                  ),
                ),
              ),

              // 3. Channel
              Expanded(
                flex: 12,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _ChannelPill(channel: tx.channel),
                ),
              ),

              // 4. Promo / Catatan
              Expanded(
                flex: 15,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasPromo)
                        Text(
                          'Promo: ${tx.promoName!.trim()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SolluColors.secondary,
                          ),
                        ),
                      if (hasNotes)
                        Text(
                          tx.notes!.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      if (!hasPromo && !hasNotes)
                        const Text(
                          '-',
                          style: TextStyle(
                            fontSize: 12,
                            color: SolluColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // 5. Pembayaran
              Expanded(
                flex: 14,
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _PaymentMethodPill(label: widget.paymentMethodLabel),
                  ),
                ),
              ),

              // 6. Status Bayar
              Expanded(
                flex: 10,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _PaymentStatusPill(tx: tx),
                ),
              ),

              // 7. Total
              Expanded(
                flex: 11,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    CurrencyFormatter.format(tx.total.toInt()),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: isVoid
                          ? SolluColors.textMuted
                          : SolluColors.textDark,
                      decoration: isVoid
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),
                ),
              ),

              // 8. Aksi
              SizedBox(
                width: 92,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton(
                    onPressed: widget.onTap,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SolluColors.primary,
                      backgroundColor: SolluColors.primaryTint,
                      side: const BorderSide(color: SolluColors.primaryBorder),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: const Text(
                      'Detail',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TransactionIconBox extends StatelessWidget {
  final bool isVoid;

  const _TransactionIconBox({required this.isVoid});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: isVoid
            ? SolluColors.danger.withValues(alpha: 0.08)
            : SolluColors.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isVoid
              ? SolluColors.danger.withValues(alpha: 0.25)
              : SolluColors.border,
        ),
      ),
      child: Icon(
        isVoid ? Icons.cancel_outlined : Icons.receipt_long_outlined,
        size: 17,
        color: isVoid ? SolluColors.danger : SolluColors.primary,
      ),
    );
  }
}

class _ChannelPill extends StatelessWidget {
  final String channel;

  const _ChannelPill({required this.channel});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: SolluColors.background,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: SolluColors.border),
      ),
      child: Text(
        resolveHistoryChannelLabel(channel),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: SolluColors.neutralDarker,
        ),
      ),
    );
  }
}

class _PaymentMethodPill extends StatelessWidget {
  final String label;

  const _PaymentMethodPill({required this.label});

  @override
  Widget build(BuildContext context) {
    if (label == '-') {
      return const Text(
        '-',
        style: TextStyle(fontSize: 12, color: SolluColors.textMuted),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: SolluColors.primaryTint,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: SolluColors.primaryBorder),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: SolluColors.primary,
        ),
      ),
    );
  }
}

class _PaymentStatusPill extends StatelessWidget {
  final Transaction tx;

  const _PaymentStatusPill({required this.tx});

  @override
  Widget build(BuildContext context) {
    final isVoid = tx.status == 'void';
    final isPaid = !isVoid && tx.paymentStatus == 'paid';

    final Color fg;
    final Color bg;
    if (isVoid) {
      fg = SolluColors.danger;
      bg = SolluColors.danger.withValues(alpha: 0.10);
    } else if (isPaid) {
      fg = SolluColors.success;
      bg = SolluColors.success.withValues(alpha: 0.12);
    } else {
      fg = SolluColors.warning;
      bg = SolluColors.warning.withValues(alpha: 0.12);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        resolveHistoryPaymentStatusLabel(tx),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

class _LocalDeliveryBadge extends StatelessWidget {
  final Transaction tx;

  const _LocalDeliveryBadge({required this.tx});

  @override
  Widget build(BuildContext context) {
    final isFailed = tx.syncStatus == 'failed';
    final Color fg = isFailed ? SolluColors.danger : SolluColors.warning;
    final Color bg = fg.withValues(alpha: 0.12);
    final IconData icon =
        isFailed ? Icons.error_outline_rounded : Icons.cloud_off_rounded;
    final String label = isFailed ? 'Perlu Cek' : 'Offline';
    final String tooltip = isFailed
        ? (tx.lastSyncError ??
              'Gagal terkirim ke server, ketuk detail untuk kirim ulang')
        : 'Tersimpan di perangkat, menunggu dikirim ke server';

    return Tooltip(
      message: tooltip,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: fg.withValues(alpha: 0.28)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 11, color: fg),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
