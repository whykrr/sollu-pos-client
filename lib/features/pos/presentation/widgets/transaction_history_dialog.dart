import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/features/history/presentation/widgets/void_transaction_dialog.dart';
import 'package:sollu_pos_client/features/pos/data/transaction_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/printer_provider.dart';

class TransactionHistoryDialog extends ConsumerStatefulWidget {
  const TransactionHistoryDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (context) => const TransactionHistoryDialog(),
    );
  }

  @override
  ConsumerState<TransactionHistoryDialog> createState() =>
      _TransactionHistoryDialogState();
}

class _TransactionHistoryDialogState
    extends ConsumerState<TransactionHistoryDialog> {
  int _selectedTabIndex = 0; // 0: Shift Berjalan, 1: Semua Hari Ini
  int _selectedIndex = 0;
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToIndex(int index) {
    if (!_scrollController.hasClients) return;
    const itemHeight = 90.0;
    final targetOffset = (index * itemHeight).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
    );
  }

  Future<void> _reprint(Transaction tx) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text('Mencetak ulang struk ${tx.transactionNumber}...'),
        duration: const Duration(seconds: 1),
        backgroundColor: SolluColors.secondary,
      ),
    );

    final result = await printTransactionReceiptAction(
      ref: ref,
      transactionId: tx.id,
    );

    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              result.success ? Icons.check_circle : Icons.error_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(result.message)),
          ],
        ),
        backgroundColor:
            result.success ? SolluColors.success : SolluColors.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentShiftAsync = ref.watch(currentShiftTransactionsProvider);
    final allAsync = ref.watch(allTransactionsProvider);
    final paymentMap =
        ref.watch(transactionPaymentMethodsProvider).asData?.value ??
        const <String, List<TransactionPaymentMethodInfo>>{};

    final activeAsync = _selectedTabIndex == 0 ? currentShiftAsync : allAsync;
    final List<Transaction> currentList = activeAsync.asData?.value ?? [];

    if (_selectedIndex >= currentList.length && currentList.isNotEmpty) {
      _selectedIndex = currentList.length - 1;
    }

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;

        if (key == LogicalKeyboardKey.escape) {
          Navigator.of(context).pop();
          return KeyEventResult.handled;
        }

        // Ctrl+P / Cmd+P: Reprint Selected
        final isCtrlOrCmd =
            HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed;
        if (isCtrlOrCmd && key == LogicalKeyboardKey.keyP) {
          if (currentList.isNotEmpty && _selectedIndex < currentList.length) {
            _reprint(currentList[_selectedIndex]);
          }
          return KeyEventResult.handled;
        }

        // Arrow Navigation
        if (key == LogicalKeyboardKey.arrowDown) {
          if (currentList.isNotEmpty) {
            setState(() {
              _selectedIndex =
                  (_selectedIndex + 1).clamp(0, currentList.length - 1);
            });
            _scrollToIndex(_selectedIndex);
          }
          return KeyEventResult.handled;
        }

        if (key == LogicalKeyboardKey.arrowUp) {
          if (currentList.isNotEmpty) {
            setState(() {
              _selectedIndex =
                  (_selectedIndex - 1).clamp(0, currentList.length - 1);
            });
            _scrollToIndex(_selectedIndex);
          }
          return KeyEventResult.handled;
        }

        // Tab: Switch tabs
        if (key == LogicalKeyboardKey.tab) {
          setState(() {
            _selectedTabIndex = _selectedTabIndex == 0 ? 1 : 0;
            _selectedIndex = 0;
          });
          return KeyEventResult.handled;
        }

        return KeyEventResult.ignored;
      },
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: SolluColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.receipt_long,
                    color: SolluColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Riwayat Transaksi (Ctrl+H)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: SolluColors.textDark,
                  ),
                ),
              ],
            ),
            // Tab Toggle Filter
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: SolluColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: SolluColors.neutral),
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => setState(() {
                      _selectedTabIndex = 0;
                      _selectedIndex = 0;
                    }),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _selectedTabIndex == 0
                            ? Colors.white
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: _selectedTabIndex == 0
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 4,
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        'Shift Berjalan',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _selectedTabIndex == 0
                              ? SolluColors.primary
                              : SolluColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() {
                      _selectedTabIndex = 1;
                      _selectedIndex = 0;
                    }),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _selectedTabIndex == 1
                            ? Colors.white
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: _selectedTabIndex == 1
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 4,
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        'Semua Hari Ini',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _selectedTabIndex == 1
                              ? SolluColors.primary
                              : SolluColors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 680,
          height: 460,
          child: activeAsync.when(
            data: (transactions) {
              if (transactions.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 48,
                        color: SolluColors.neutralMuted.withValues(alpha: 0.5),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _selectedTabIndex == 0
                            ? 'Belum ada transaksi di shift ini'
                            : 'Belum ada transaksi yang tercatat hari ini',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Transaksi yang diselesaikan kasir akan muncul di sini secara real-time.',
                        style: TextStyle(
                          color: SolluColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                controller: _scrollController,
                itemCount: transactions.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final tx = transactions[index];
                  final timeStr = DateFormat('HH:mm:ss').format(tx.createdAt);
                  final isPaid = tx.paymentStatus == 'paid';
                  final isVoided = tx.status == 'void';
                  final isSelected = index == _selectedIndex;
                  final paymentLabel = resolveTransactionPaymentLabel(
                    tx,
                    paymentMap[tx.id],
                  );

                  return InkWell(
                    onTap: () => setState(() => _selectedIndex = index),
                    borderRadius: BorderRadius.circular(14),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? SolluColors.primary.withValues(alpha: 0.04)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? SolluColors.primary
                              : SolluColors.neutral,
                          width: isSelected ? 2.0 : 1.0,
                        ),
                      ),
                      child: Row(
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
                                      tx.transactionNumber,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: isVoided
                                            ? SolluColors.textMuted
                                            : SolluColors.textDark,
                                        decoration: isVoided
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isVoided
                                            ? SolluColors.danger.withValues(
                                                alpha: 0.15,
                                              )
                                            : isPaid
                                            ? SolluColors.success.withValues(
                                                alpha: 0.15,
                                              )
                                            : SolluColors.warning.withValues(
                                                alpha: 0.15,
                                              ),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        isVoided
                                            ? 'VOID'
                                            : (isPaid
                                                  ? 'Lunas'
                                                  : tx.paymentStatus),
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: isVoided
                                              ? SolluColors.danger
                                              : (isPaid
                                                    ? SolluColors.success
                                                    : SolluColors.warning),
                                        ),
                                      ),
                                    ),
                                    if (paymentLabel != '-')
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: SolluColors.primaryTint,
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                          border: Border.all(
                                            color: SolluColors.primaryBorder,
                                          ),
                                        ),
                                        child: Text(
                                          paymentLabel,
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: SolluColors.primary,
                                          ),
                                        ),
                                      ),
                                    if (tx.isOffline)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: SolluColors.secondary
                                              .withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: const Text(
                                          'Offline',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: SolluColors.secondaryDark,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Pukul $timeStr • ${tx.promoName != null ? "Promo: ${tx.promoName} • " : ""}${tx.channel.toUpperCase()}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: SolluColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.format(tx.total.toInt()),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: isVoided
                                      ? SolluColors.textMuted
                                      : SolluColors.textDark,
                                  decoration: isVoided
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  if (!isVoided)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: OutlinedButton(
                                        onPressed: () {
                                          VoidTransactionDialog.show(
                                            context,
                                            transaction: tx,
                                          );
                                        },
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: SolluColors.danger,
                                          side: const BorderSide(
                                            color: SolluColors.danger,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                        ),
                                        child: const Text(
                                          'Void',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ElevatedButton.icon(
                                    onPressed: () => _reprint(tx),
                                    icon: const Icon(
                                      Icons.print_outlined,
                                      size: 14,
                                    ),
                                    label: const Text(
                                      'Cetak (Ctrl+P)',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: SolluColors.secondary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) =>
                Center(child: Text('Gagal memuat riwayat: $err')),
          ),
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Gunakan ↑/↓ navigasi, Ctrl+P cetak, Tab ganti shift',
                style: TextStyle(fontSize: 11, color: SolluColors.textMuted),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Tutup (Esc)',
                  style: TextStyle(color: SolluColors.textMuted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
