import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:sollu_pos_client/core/enums/pos_discount_mode.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/theme/sollu_spacing.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/promo_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/utils/currency_input_formatter.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/cart_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/services/pos_keyboard_manager.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';

class DiscountDialog extends ConsumerStatefulWidget {
  const DiscountDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (context) => const DiscountDialog(),
    );
  }

  @override
  ConsumerState<DiscountDialog> createState() => _DiscountDialogState();
}

class _DiscountDialogState extends ConsumerState<DiscountDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _manualValController = TextEditingController();
  final TextEditingController _manualNameController = TextEditingController();
  final FocusNode _dialogFocusNode = FocusNode();
  final FocusNode _manualValFocusNode = FocusNode();
  final FocusNode _manualNameFocusNode = FocusNode();
  final ScrollController _promoScrollController = ScrollController();
  String _manualType = 'percentage'; // 'percentage' or 'fixed'
  int _selectedPromoIndex = 0;
  bool _isApplying = false;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final discountMode = ref.read(posDiscountModeProvider);
    final appliedDiscount = ref.read(appliedDiscountProvider);

    _manualType = discountMode.defaultDiscountType;
    if (appliedDiscount != null && appliedDiscount.promoId == null) {
      _manualType = discountMode.normalizeType(appliedDiscount.type);
      if (appliedDiscount.value > 0) {
        if (_manualType == 'fixed') {
          _manualValController.text = CurrencyInputFormatter.format(
            appliedDiscount.value.toInt(),
          );
        } else {
          final isWhole = appliedDiscount.value % 1 == 0;
          _manualValController.text = isWhole
              ? appliedDiscount.value.toInt().toString()
              : appliedDiscount.value.toString();
        }
      }
      _manualNameController.text = appliedDiscount.name;
    }

    // Default tab: 0 = Diskon Manual, 1 = Pilih Promo Master
    _tabController = TabController(length: 2, vsync: this, initialIndex: 0);
    _tabController.addListener(() {
      if (!mounted) return;
      if (_tabController.index == 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _focusManualValueWithSelection();
        });
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _dialogFocusNode.requestFocus();
        });
      }
      setState(() {});
    });

    _manualValFocusNode.addListener(() {
      if (_manualValFocusNode.hasFocus && _manualValController.text.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_manualValFocusNode.hasFocus) return;
          _manualValController.selection = TextSelection(
            baseOffset: 0,
            extentOffset: _manualValController.text.length,
          );
        });
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(posKeyboardManagerProvider.notifier)
          .pushScope(PosKeyboardScope.modalDialog);
      _focusManualValueWithSelection();
    });
  }

  void _focusManualValueWithSelection() {
    _manualValFocusNode.requestFocus();
    if (_manualValController.text.isNotEmpty) {
      _manualValController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _manualValController.text.length,
      );
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _promoScrollController.dispose();
    _dialogFocusNode.dispose();
    _manualValFocusNode.dispose();
    _manualNameFocusNode.dispose();
    _manualValController.dispose();
    _manualNameController.dispose();
    super.dispose();
  }

  void _scrollToSelectedPromo() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_promoScrollController.hasClients) return;
      const double itemHeight = 76.0;
      final viewportHeight = _promoScrollController.position.viewportDimension > 0
          ? _promoScrollController.position.viewportDimension
          : 250.0;
      final itemTop = _selectedPromoIndex * itemHeight;
      final itemBottom = itemTop + itemHeight;
      final currentOffset = _promoScrollController.offset;

      double targetOffset = currentOffset;
      if (itemTop < currentOffset) {
        targetOffset = itemTop;
      } else if (itemBottom > currentOffset + viewportHeight) {
        targetOffset = itemBottom - viewportHeight;
      }

      targetOffset = targetOffset.clamp(0.0, _promoScrollController.position.maxScrollExtent);
      if ((targetOffset - currentOffset).abs() > 1.0) {
        _promoScrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _switchManualType(String nextType, PosDiscountMode mode) {
    final normalized = mode.normalizeType(nextType);
    if (normalized == _manualType) {
      _focusManualValueWithSelection();
      return;
    }
    setState(() {
      _manualType = normalized;
      _validationError = null;
      _manualValController.clear();
    });
    _manualValFocusNode.requestFocus();
  }

  void _applyPromo(Promo promo) {
    if (_isApplying) return;
    _isApplying = true;

    ref.read(appliedDiscountProvider.notifier).applyPromo(promo);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Promo "${promo.name}" berhasil diterapkan!'),
        backgroundColor: SolluColors.success,
      ),
    );
  }

  void _applyManualDiscount() {
    if (_isApplying) return;
    final discountMode = ref.read(posDiscountModeProvider);
    final effectiveType = discountMode.normalizeType(_manualType);

    final val = effectiveType == 'fixed'
        ? CurrencyInputFormatter.parse(_manualValController.text)
        : (double.tryParse(
                _manualValController.text.trim().replaceAll(',', '.'),
              ) ??
              0.0);
    if (val <= 0) {
      setState(() {
        _validationError = 'Masukkan nilai diskon yang valid';
      });
      _manualValFocusNode.requestFocus();
      return;
    }

    if (effectiveType == 'percentage' && val > 100) {
      setState(() {
        _validationError = 'Persentase diskon tidak boleh melebihi 100%';
      });
      _focusManualValueWithSelection();
      return;
    }

    _isApplying = true;
    final customName = _manualNameController.text.trim().isNotEmpty
        ? _manualNameController.text.trim()
        : (effectiveType == 'percentage'
              ? 'Diskon $val%'
              : 'Potongan ${CurrencyFormatter.format(val.toInt())}');

    ref
        .read(appliedDiscountProvider.notifier)
        .applyManualDiscount(type: effectiveType, value: val, name: customName);

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Diskon "$customName" berhasil diterapkan!'),
        backgroundColor: SolluColors.success,
      ),
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }

    final isAlt = HardwareKeyboard.instance.isAltPressed;
    final isCtrl = HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    final isShift = HardwareKeyboard.instance.isShiftPressed;
    final discountMode = ref.read(posDiscountModeProvider);

    // Tab 0 = Diskon Manual
    if (_tabController.index == 0) {
      // Ctrl+Tab or F2 switches to Promo Master (Tab 1)
      if ((isCtrl && event.logicalKey == LogicalKeyboardKey.tab) ||
          event.logicalKey == LogicalKeyboardKey.f2) {
        _tabController.animateTo(1);
        return KeyEventResult.handled;
      }

      // Plain Tab / Shift+Tab / ArrowDown / ArrowUp cycles cleanly between Value <-> Note
      if (event.logicalKey == LogicalKeyboardKey.tab) {
        if (_manualValFocusNode.hasFocus && !isShift) {
          _manualNameFocusNode.requestFocus();
        } else if (_manualNameFocusNode.hasFocus && isShift) {
          _focusManualValueWithSelection();
        } else if (!isShift) {
          _manualNameFocusNode.requestFocus();
        } else {
          _focusManualValueWithSelection();
        }
        return KeyEventResult.handled;
      }

      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        if (_manualValFocusNode.hasFocus) {
          _manualNameFocusNode.requestFocus();
          return KeyEventResult.handled;
        }
      } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        if (_manualNameFocusNode.hasFocus) {
          _focusManualValueWithSelection();
          return KeyEventResult.handled;
        }
      }

      // Alt+1 / Alt+ArrowLeft: Select % (if allowed)
      if (isAlt &&
          (event.logicalKey == LogicalKeyboardKey.digit1 ||
              event.logicalKey == LogicalKeyboardKey.numpad1 ||
              event.logicalKey == LogicalKeyboardKey.arrowLeft)) {
        if (discountMode.allowPercentage) {
          _switchManualType('percentage', discountMode);
        }
        return KeyEventResult.handled;
      }

      // Alt+2 / Alt+ArrowRight: Select Rp (if allowed)
      if (isAlt &&
          (event.logicalKey == LogicalKeyboardKey.digit2 ||
              event.logicalKey == LogicalKeyboardKey.numpad2 ||
              event.logicalKey == LogicalKeyboardKey.arrowRight)) {
        if (discountMode.allowFixed) {
          _switchManualType('fixed', discountMode);
        }
        return KeyEventResult.handled;
      }

      // ArrowLeft / ArrowRight toggles % <-> Rp when input is empty & both allowed
      if (discountMode == PosDiscountMode.both &&
          !_manualNameFocusNode.hasFocus) {
        final valText = _manualValController.text.trim();
        if (valText.isEmpty || !_manualValFocusNode.hasFocus) {
          if (event.logicalKey == LogicalKeyboardKey.arrowRight &&
              _manualType == 'percentage') {
            _switchManualType('fixed', discountMode);
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft &&
              _manualType == 'fixed') {
            _switchManualType('percentage', discountMode);
            return KeyEventResult.handled;
          }
        }
      }

      // Ctrl+Delete clears active discount
      if (isCtrl &&
          (event.logicalKey == LogicalKeyboardKey.delete ||
              event.logicalKey == LogicalKeyboardKey.backspace)) {
        if (ref.read(appliedDiscountProvider) != null) {
          ref.read(appliedDiscountProvider.notifier).clearDiscount();
          Navigator.of(context).pop();
          return KeyEventResult.handled;
        }
      }

      // Enter to submit
      if (event.logicalKey == LogicalKeyboardKey.enter ||
          event.logicalKey == LogicalKeyboardKey.numpadEnter) {
        _applyManualDiscount();
        return KeyEventResult.handled;
      }
    }

    // Tab 1 = Pilih Promo Master
    if (_tabController.index == 1) {
      final promos = ref.read(activePromosProvider).asData?.value ?? [];

      if (event.logicalKey == LogicalKeyboardKey.tab ||
          event.logicalKey == LogicalKeyboardKey.f2 ||
          event.logicalKey == LogicalKeyboardKey.arrowLeft) {
        _tabController.animateTo(0);
        return KeyEventResult.handled;
      }

      if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        if (promos.isNotEmpty) {
          setState(() {
            _selectedPromoIndex =
                (_selectedPromoIndex + 1).clamp(0, promos.length - 1);
          });
          _scrollToSelectedPromo();
          return KeyEventResult.handled;
        }
      } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        if (promos.isNotEmpty) {
          setState(() {
            _selectedPromoIndex =
                (_selectedPromoIndex - 1).clamp(0, promos.length - 1);
          });
          _scrollToSelectedPromo();
          return KeyEventResult.handled;
        }
      } else if (event.logicalKey == LogicalKeyboardKey.enter ||
          event.logicalKey == LogicalKeyboardKey.numpadEnter) {
        if (promos.isNotEmpty && _selectedPromoIndex < promos.length) {
          _applyPromo(promos[_selectedPromoIndex]);
          return KeyEventResult.handled;
        }
      }
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final promosAsync = ref.watch(activePromosProvider);
    final appliedDiscount = ref.watch(appliedDiscountProvider);
    final discountMode = ref.watch(posDiscountModeProvider);
    final effectiveManualType = discountMode.normalizeType(_manualType);

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          ref
              .read(posKeyboardManagerProvider.notifier)
              .popScope(PosKeyboardScope.modalDialog);
        }
      },
      child: Focus(
        focusNode: _dialogFocusNode,
        onKeyEvent: _handleKeyEvent,
        child: Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            width: 560,
            height: 550,
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: SolluColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.discount_outlined,
                        color: SolluColors.primary,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Promo & Diskon',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: SolluColors.textDark,
                            ),
                          ),
                          if (appliedDiscount != null)
                            Text(
                              'Aktif: ${appliedDiscount.name}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: SolluColors.success,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          else
                            const Text(
                              'Atur diskon manual atau pilih promo master',
                              style: TextStyle(
                                fontSize: 12,
                                color: SolluColors.textMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (appliedDiscount != null)
                      ExcludeFocus(
                        child: TextButton.icon(
                          onPressed: () {
                            ref
                                .read(appliedDiscountProvider.notifier)
                                .clearDiscount();
                            Navigator.of(context).pop();
                          },
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 16,
                            color: SolluColors.danger,
                          ),
                          label: const Text(
                            'Hapus Diskon',
                            style: TextStyle(color: SolluColors.danger, fontSize: 12),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                // Tab Bar (Default Tab 0: Diskon Manual)
                ExcludeFocus(
                  child: Container(
                    decoration: BoxDecoration(
                      color: SolluColors.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      indicatorSize: TabBarIndicatorSize.tab,
                      dividerColor: Colors.transparent,
                      indicator: BoxDecoration(
                        color: SolluColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: SolluColors.textMuted,
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      tabs: const [
                        Tab(text: 'Diskon Manual'),
                        Tab(text: 'Pilih Promo Master'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Tab Views
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // Tab 0 (Default): Diskon Manual
                      SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Tipe Diskon',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: SolluColors.textDark,
                                  ),
                                ),
                                if (discountMode != PosDiscountMode.both)
                                  Text(
                                    discountMode == PosDiscountMode.percentage
                                        ? 'Mode outlet: Hanya Persen (%)'
                                        : 'Mode outlet: Hanya Rupiah (Rp)',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: SolluColors.textMuted,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ExcludeFocus(
                              child: Row(
                                children: [
                                  if (discountMode.allowPercentage)
                                    Expanded(
                                      child: InkWell(
                                        key: const Key('discount_type_percentage'),
                                        onTap: discountMode == PosDiscountMode.both
                                            ? () => _switchManualType('percentage', discountMode)
                                            : null,
                                        borderRadius: BorderRadius.circular(10),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            color: effectiveManualType == 'percentage'
                                                ? SolluColors.primary.withValues(
                                                    alpha: 0.1,
                                                  )
                                                : Colors.white,
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(
                                              color: effectiveManualType == 'percentage'
                                                  ? SolluColors.primary
                                                  : SolluColors.neutral,
                                              width: effectiveManualType == 'percentage'
                                                  ? 1.5
                                                  : 1,
                                            ),
                                          ),
                                          child: Center(
                                            child: Text(
                                              discountMode == PosDiscountMode.both
                                                  ? 'Persentase (%) [Alt+1]'
                                                  : 'Persentase (%)',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: effectiveManualType == 'percentage'
                                                    ? SolluColors.primary
                                                    : SolluColors.textDark,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (discountMode.allowPercentage &&
                                      discountMode.allowFixed)
                                    const SizedBox(width: 12),
                                  if (discountMode.allowFixed)
                                    Expanded(
                                      child: InkWell(
                                        key: const Key('discount_type_fixed'),
                                        onTap: discountMode == PosDiscountMode.both
                                            ? () => _switchManualType('fixed', discountMode)
                                            : null,
                                        borderRadius: BorderRadius.circular(10),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            color: effectiveManualType == 'fixed'
                                                ? SolluColors.primary.withValues(
                                                    alpha: 0.1,
                                                  )
                                                : Colors.white,
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(
                                              color: effectiveManualType == 'fixed'
                                                  ? SolluColors.primary
                                                  : SolluColors.neutral,
                                              width: effectiveManualType == 'fixed' ? 1.5 : 1,
                                            ),
                                          ),
                                          child: Center(
                                            child: Text(
                                              discountMode == PosDiscountMode.both
                                                  ? 'Nominal Tetap (Rp) [Alt+2]'
                                                  : 'Nominal Tetap (Rp)',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: effectiveManualType == 'fixed'
                                                    ? SolluColors.primary
                                                    : SolluColors.textDark,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              effectiveManualType == 'percentage'
                                  ? 'Persentase Diskon (%)'
                                  : 'Jumlah Potongan (Rp)',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: SolluColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              key: const Key('discount_manual_value_field'),
                              controller: _manualValController,
                              focusNode: _manualValFocusNode,
                              keyboardType: TextInputType.number,
                              inputFormatters: effectiveManualType == 'fixed'
                                  ? [CurrencyInputFormatter()]
                                  : [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9.,]'),
                                      ),
                                    ],
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: SolluColors.primary,
                              ),
                              onChanged: (_) {
                                if (_validationError != null) {
                                  setState(() => _validationError = null);
                                }
                              },
                              decoration: InputDecoration(
                                hintText: effectiveManualType == 'percentage'
                                    ? 'Contoh: 10'
                                    : 'Contoh: 15000',
                                prefixText: effectiveManualType == 'fixed' ? 'Rp ' : null,
                                suffixText: effectiveManualType == 'percentage'
                                    ? '%'
                                    : null,
                                errorText: _validationError,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onSubmitted: (_) => _applyManualDiscount(),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Catatan / Keterangan (Opsional)',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: SolluColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              key: const Key('discount_manual_name_field'),
                              controller: _manualNameController,
                              focusNode: _manualNameFocusNode,
                              decoration: InputDecoration(
                                hintText: 'Cth: Diskon Khusus Karyawan / Kerabat',
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onSubmitted: (_) => _applyManualDiscount(),
                            ),
                            const SizedBox(height: 20),
                            ExcludeFocus(
                              child: SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _applyManualDiscount,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: SolluColors.primary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    elevation: 0,
                                  ),
                                  child: const Text(
                                    'Terapkan Diskon Manual (Enter)',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Tab 1: Promos List from Master Data
                      promosAsync.when(
                        data: (promos) {
                          if (promos.isEmpty) {
                            return Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.local_offer_outlined,
                                    size: 48,
                                    color: SolluColors.neutralMuted.withValues(
                                      alpha: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Belum ada promo aktif',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: SolluColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Promo master data dapat disinkronkan dari web backoffice.',
                                    textAlign: TextAlign.center,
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
                            controller: _promoScrollController,
                            itemCount: promos.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final promo = promos[index];
                              final isApplied =
                                  appliedDiscount?.promoId == promo.id;
                              final isHighlighted = index == _selectedPromoIndex;

                              final String discountTag =
                                  promo.promoType == 'percentage'
                                  ? '${promo.discountValue.toInt()}% OFF'
                                  : 'Potongan ${CurrencyFormatter.format(promo.discountValue.toInt())}';

                              final String dateStr = promo.endDate != null
                                  ? 'Berlaku s/d ${DateFormat('dd MMM yyyy').format(promo.endDate!)}'
                                  : 'Berlaku selamanya';

                              return InkWell(
                                onTap: () {
                                  setState(() {
                                    _selectedPromoIndex = index;
                                  });
                                },
                                onDoubleTap: () => _applyPromo(promo),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: isApplied
                                        ? SolluColors.primary.withValues(alpha: 0.06)
                                        : isHighlighted
                                            ? SolluColors.primary.withValues(alpha: 0.04)
                                            : Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isApplied || isHighlighted
                                          ? SolluColors.primary
                                          : SolluColors.neutral,
                                      width: (isApplied || isHighlighted) ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isApplied
                                              ? SolluColors.primary
                                              : SolluColors.secondary.withValues(
                                                  alpha: 0.15,
                                                ),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          discountTag,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                            color: isApplied
                                                ? Colors.white
                                                : SolluColors.secondaryDark,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              promo.name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                color: SolluColors.textDark,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Target: ${promo.targetType == "product" ? "Per Produk" : "Per Bill"} • $dateStr',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: SolluColors.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      ExcludeFocus(
                                        child: ElevatedButton(
                                          onPressed: () => _applyPromo(promo),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: isApplied
                                                ? SolluColors.success
                                                : SolluColors.primary,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 8,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            elevation: 0,
                                          ),
                                          child: Text(
                                            isApplied ? 'Terpasang' : 'Terapkan',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (err, _) =>
                            Center(child: Text('Gagal memuat promo: $err')),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Footer Shortcuts Guide
                ExcludeFocus(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: SolluColors.neutral, width: 1.0),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _tabController.index == 0
                                ? (discountMode == PosDiscountMode.both
                                    ? '[Tab/↑↓] Kolom  •  [Alt+1/2] %/Rp  •  [Ctrl+Tab/F2] Promo  •  [Enter] Terapkan  •  [Esc] Tutup'
                                    : '[Tab/↑↓] Kolom  •  [Ctrl+Tab/F2] Promo  •  [Enter] Terapkan  •  [Esc] Tutup')
                                : '[↑/↓] Pilih Promo  •  [Enter] Terapkan  •  [Tab/F2] Diskon Manual  •  [Esc] Tutup',
                            style: const TextStyle(
                              fontSize: 11,
                              color: SolluColors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Tutup (Esc)',
                            style: TextStyle(color: SolluColors.textMuted, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CustomerDialog extends ConsumerStatefulWidget {
  const CustomerDialog({super.key});

  static Future<Customer?> show(BuildContext context) {
    return showDialog<Customer?>(
      context: context,
      builder: (context) => const CustomerDialog(),
    );
  }

  @override
  ConsumerState<CustomerDialog> createState() => _CustomerDialogState();
}

class _CustomerDialogState extends ConsumerState<CustomerDialog> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final FocusNode _listFocusNode = FocusNode();
  String _searchQuery = '';
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(posKeyboardManagerProvider.notifier).pushScope(PosKeyboardScope.modalDialog);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _listFocusNode.dispose();
    super.dispose();
  }

  void _selectWalkIn() {
    ref.read(selectedCustomerProvider.notifier).clearCustomer();
    Navigator.of(context).pop(null);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Mode Pelanggan Umum (Walk-in) dipilih'),
        backgroundColor: SolluColors.info,
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _selectCustomer(Customer cust) {
    ref.read(selectedCustomerProvider.notifier).selectCustomer(cust);
    Navigator.of(context).pop(cust);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Pelanggan "${cust.name}" dipilih'),
        backgroundColor: SolluColors.success,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customersProvider);
    final selectedCustomer = ref.watch(selectedCustomerProvider);

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          ref.read(posKeyboardManagerProvider.notifier).popScope();
        }
      },
      child: Focus(
        focusNode: _listFocusNode,
        onKeyEvent: (node, event) {
          if (event is! KeyDownEvent) return KeyEventResult.ignored;

          final customers = customersAsync.asData?.value ?? [];
          final filtered = customers.where((c) {
            if (_searchQuery.isEmpty) return true;
            return c.name.toLowerCase().contains(_searchQuery) ||
                (c.phone != null && c.phone!.contains(_searchQuery));
          }).toList();
          final totalCount = filtered.length + 1; // index 0 is walk-in

          final key = event.logicalKey;

          if (key == LogicalKeyboardKey.escape) {
            Navigator.of(context).pop();
            return KeyEventResult.handled;
          }

          // If search text field has focus
          if (_searchFocusNode.hasFocus) {
            if (key == LogicalKeyboardKey.arrowDown) {
              _listFocusNode.requestFocus();
              setState(() {
                _selectedIndex = (_selectedIndex + 1).clamp(0, totalCount - 1);
              });
              return KeyEventResult.handled;
            }

            if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
              if (_selectedIndex == 0 && _searchQuery.isEmpty) {
                _selectWalkIn();
              } else if (filtered.isNotEmpty) {
                final target = (_selectedIndex == 0) ? filtered.first : filtered[(_selectedIndex - 1).clamp(0, filtered.length - 1)];
                _selectCustomer(target);
              } else if (_selectedIndex == 0) {
                _selectWalkIn();
              }
              return KeyEventResult.handled;
            }

            // Let normal typing (including digit 0) pass to the TextField
            return KeyEventResult.ignored;
          }

          // When focus is on the list (outside search field)
          if (key == LogicalKeyboardKey.arrowDown) {
            setState(() {
              _selectedIndex = (_selectedIndex + 1).clamp(0, totalCount - 1);
            });
            return KeyEventResult.handled;
          }

          if (key == LogicalKeyboardKey.arrowUp) {
            if (_selectedIndex == 0) {
              _searchFocusNode.requestFocus();
            } else {
              setState(() {
                _selectedIndex = (_selectedIndex - 1).clamp(0, totalCount - 1);
              });
            }
            return KeyEventResult.handled;
          }

          if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
            if (_selectedIndex == 0) {
              _selectWalkIn();
            } else if (_selectedIndex - 1 < filtered.length) {
              _selectCustomer(filtered[_selectedIndex - 1]);
            }
            return KeyEventResult.handled;
          }

          // Direct pick 0: Walk-in (only when list is active, not typing in search)
          if (key == LogicalKeyboardKey.digit0 || key == LogicalKeyboardKey.numpad0) {
            _selectWalkIn();
            return KeyEventResult.handled;
          }

          // If user starts typing alphanumeric while in list, refocus search field
          if (event.character != null && event.character!.isNotEmpty && event.character!.codeUnitAt(0) >= 32) {
            _searchFocusNode.requestFocus();
            _searchController.text += event.character!;
            _searchController.selection = TextSelection.collapsed(offset: _searchController.text.length);
            setState(() {
              _searchQuery = _searchController.text.trim().toLowerCase();
              _selectedIndex = 0;
            });
            return KeyEventResult.handled;
          }

          return KeyEventResult.ignored;
        },
        child: AlertDialog(
          title: const Text(
            'Pilih Pelanggan / Member',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: SolluColors.textDark,
            ),
          ),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  autofocus: true,
                  onChanged: (v) {
                    setState(() {
                      _searchQuery = v.trim().toLowerCase();
                      _selectedIndex = 0;
                    });
                  },
                  onSubmitted: (_) {
                    final customers = customersAsync.asData?.value ?? [];
                    final filtered = customers.where((c) {
                      if (_searchQuery.isEmpty) return true;
                      return c.name.toLowerCase().contains(_searchQuery) ||
                          (c.phone != null && c.phone!.contains(_searchQuery));
                    }).toList();
                    if (_selectedIndex == 0 && _searchQuery.isEmpty) {
                      _selectWalkIn();
                    } else if (filtered.isNotEmpty) {
                      final target = (_selectedIndex == 0) ? filtered.first : filtered[(_selectedIndex - 1).clamp(0, filtered.length - 1)];
                      _selectCustomer(target);
                    } else if (_selectedIndex == 0) {
                      _selectWalkIn();
                    }
                  },
                  decoration: InputDecoration(
                    hintText: 'Cari nama atau no HP pelanggan...',
                    prefixIcon: const Icon(Icons.person_search),
                    contentPadding: SolluSpacing.inputPadding,
                    border: OutlineInputBorder(borderRadius: SolluSpacing.radiusSm),
                  ),
                ),
                const SizedBox(height: SolluSpacing.lg),
                SizedBox(
                  height: 260,
                  child: customersAsync.when(
                    data: (customers) {
                      final filtered = customers.where((c) {
                        if (_searchQuery.isEmpty) return true;
                        return c.name.toLowerCase().contains(_searchQuery) ||
                            (c.phone != null && c.phone!.contains(_searchQuery));
                      }).toList();

                      final totalCount = filtered.length + 1;
                      if (_selectedIndex >= totalCount) {
                        _selectedIndex = totalCount - 1;
                      }

                      return ListView.separated(
                        itemCount: totalCount,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1, color: SolluColors.neutral),
                        itemBuilder: (context, index) {
                          final isHighlighted = index == _selectedIndex;

                          if (index == 0) {
                            final isSelected = selectedCustomer == null;
                            return Material(
                              color: isHighlighted ? SolluColors.primary.withValues(alpha: 0.08) : Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                                side: isHighlighted
                                    ? const BorderSide(color: SolluColors.primary, width: 1.5)
                                    : BorderSide.none,
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                leading: const Icon(
                                  Icons.people_outline,
                                  color: SolluColors.primary,
                                ),
                                title: const Text(
                                  '[0] Pelanggan Umum (Walk-in)',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                subtitle: const Text(
                                  'Tanpa data member khusus (Tekan 0)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: SolluColors.textMuted,
                                  ),
                                ),
                                trailing: isSelected
                                    ? const Icon(
                                        Icons.check_circle,
                                        color: SolluColors.primary,
                                        size: 20,
                                      )
                                    : null,
                                onTap: _selectWalkIn,
                              ),
                            );
                          }

                          final cust = filtered[index - 1];
                          final isSelected = selectedCustomer?.id == cust.id;
                          return Material(
                            color: isHighlighted ? SolluColors.primary.withValues(alpha: 0.08) : Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                              side: isHighlighted
                                  ? const BorderSide(color: SolluColors.primary, width: 1.5)
                                  : BorderSide.none,
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              leading: const Icon(
                                Icons.person,
                                color: SolluColors.primary,
                              ),
                              title: Text(
                                cust.name,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: Text(
                                cust.phone ?? cust.code ?? 'Member',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: SolluColors.textMuted,
                                ),
                              ),
                              trailing: isSelected
                                  ? const Icon(
                                      Icons.check_circle,
                                      color: SolluColors.primary,
                                      size: 20,
                                    )
                                  : null,
                              onTap: () => _selectCustomer(cust),
                            ),
                          );
                        },
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (err, _) => Center(child: Text('Error: $err')),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Batal (Esc)',
                style: TextStyle(color: SolluColors.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EditCartItemDialog extends ConsumerStatefulWidget {
  final CartItem item;
  final void Function(
    int qty,
    String? discountType,
    double? discountValue,
    String? notes,
  )
  onSaved;

  const EditCartItemDialog({
    super.key,
    required this.item,
    required this.onSaved,
  });

  static Future<void> show({
    required BuildContext context,
    required CartItem item,
    required void Function(
      int qty,
      String? discountType,
      double? discountValue,
      String? notes,
    )
    onSaved,
  }) {
    return showDialog(
      context: context,
      builder: (context) => EditCartItemDialog(item: item, onSaved: onSaved),
    );
  }

  @override
  ConsumerState<EditCartItemDialog> createState() => _EditCartItemDialogState();
}

class _EditCartItemDialogState extends ConsumerState<EditCartItemDialog> {
  late final TextEditingController _qtyController;
  late final TextEditingController _discountController;
  late final TextEditingController _notesController;
  final FocusNode _dialogFocusNode = FocusNode();
  final FocusNode _qtyFocusNode = FocusNode();
  final FocusNode _discountFocusNode = FocusNode();
  final FocusNode _notesFocusNode = FocusNode();
  String _discountType = 'fixed';
  String? _qtyError;
  String? _discountError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final discountMode = ref.read(posDiscountModeProvider);

    _qtyController = TextEditingController(text: widget.item.qty.toString());
    _discountType = discountMode.normalizeType(
      widget.item.discountType ?? discountMode.defaultDiscountType,
    );

    final initialDiscVal = widget.item.discountValue;
    if (initialDiscVal != null && initialDiscVal > 0) {
      if (_discountType == 'fixed') {
        _discountController = TextEditingController(
          text: CurrencyInputFormatter.format(initialDiscVal.toInt()),
        );
      } else {
        final isWhole = initialDiscVal % 1 == 0;
        _discountController = TextEditingController(
          text: isWhole
              ? initialDiscVal.toInt().toString()
              : initialDiscVal.toString(),
        );
      }
    } else {
      _discountController = TextEditingController();
    }
    _notesController = TextEditingController(text: widget.item.notes ?? '');

    _attachSelectAllOnFocus(_qtyFocusNode, _qtyController);
    _attachSelectAllOnFocus(_discountFocusNode, _discountController);
    _attachSelectAllOnFocus(_notesFocusNode, _notesController);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(posKeyboardManagerProvider.notifier)
          .pushScope(PosKeyboardScope.modalDialog);
      _focusAndSelect(_qtyFocusNode, _qtyController);
    });
  }

  void _attachSelectAllOnFocus(
    FocusNode node,
    TextEditingController controller,
  ) {
    node.addListener(() {
      if (node.hasFocus && controller.text.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !node.hasFocus) return;
          controller.selection = TextSelection(
            baseOffset: 0,
            extentOffset: controller.text.length,
          );
        });
      }
    });
  }

  void _focusAndSelect(FocusNode node, TextEditingController controller) {
    node.requestFocus();
    if (controller.text.isNotEmpty) {
      controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: controller.text.length,
      );
    }
  }

  @override
  void dispose() {
    _dialogFocusNode.dispose();
    _qtyFocusNode.dispose();
    _discountFocusNode.dispose();
    _notesFocusNode.dispose();
    _qtyController.dispose();
    _discountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _switchDiscountType(String nextType, PosDiscountMode mode) {
    final normalized = mode.normalizeType(nextType);
    if (normalized == _discountType) {
      _focusAndSelect(_discountFocusNode, _discountController);
      return;
    }
    setState(() {
      _discountType = normalized;
      _discountError = null;
      _discountController.clear();
    });
    _discountFocusNode.requestFocus();
  }

  void _moveFieldFocus({required bool forward}) {
    if (_qtyFocusNode.hasFocus) {
      if (forward) {
        _focusAndSelect(_discountFocusNode, _discountController);
      } else {
        _focusAndSelect(_notesFocusNode, _notesController);
      }
    } else if (_discountFocusNode.hasFocus) {
      if (forward) {
        _focusAndSelect(_notesFocusNode, _notesController);
      } else {
        _focusAndSelect(_qtyFocusNode, _qtyController);
      }
    } else {
      if (forward) {
        _focusAndSelect(_qtyFocusNode, _qtyController);
      } else {
        _focusAndSelect(_discountFocusNode, _discountController);
      }
    }
  }

  void _submit() {
    if (_isSubmitting) return;
    final discountMode = ref.read(posDiscountModeProvider);
    final effectiveType = discountMode.normalizeType(_discountType);

    final newQty = int.tryParse(_qtyController.text.trim());
    if (newQty == null || newQty <= 0) {
      setState(() => _qtyError = 'Kuantitas minimal 1');
      _focusAndSelect(_qtyFocusNode, _qtyController);
      return;
    }

    double? discVal;
    final discText = _discountController.text.trim();
    if (discText.isNotEmpty) {
      if (effectiveType == 'fixed') {
        discVal = CurrencyInputFormatter.parse(discText);
      } else {
        discVal = double.tryParse(discText.replaceAll(',', '.'));
      }
      if (discVal == null || discVal < 0) {
        setState(() => _discountError = 'Nilai diskon tidak valid');
        _focusAndSelect(_discountFocusNode, _discountController);
        return;
      }
      if (effectiveType == 'percentage' && discVal > 100) {
        setState(() => _discountError = 'Persentase maksimal 100%');
        _focusAndSelect(_discountFocusNode, _discountController);
        return;
      }
    }

    _isSubmitting = true;
    widget.onSaved(
      newQty,
      discVal != null && discVal > 0 ? effectiveType : null,
      discVal != null && discVal > 0 ? discVal : null,
      _notesController.text.trim().isNotEmpty
          ? _notesController.text.trim()
          : null,
    );
    Navigator.of(context).pop();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.escape) {
      Navigator.of(context).pop();
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      _submit();
      return KeyEventResult.handled;
    }

    final isAlt = HardwareKeyboard.instance.isAltPressed;
    final isShift = HardwareKeyboard.instance.isShiftPressed;
    final discountMode = ref.read(posDiscountModeProvider);

    if (isAlt &&
        (event.logicalKey == LogicalKeyboardKey.digit1 ||
            event.logicalKey == LogicalKeyboardKey.numpad1)) {
      if (discountMode.allowPercentage) {
        _switchDiscountType('percentage', discountMode);
      }
      return KeyEventResult.handled;
    }

    if (isAlt &&
        (event.logicalKey == LogicalKeyboardKey.digit2 ||
            event.logicalKey == LogicalKeyboardKey.numpad2)) {
      if (discountMode.allowFixed) {
        _switchDiscountType('fixed', discountMode);
      }
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.tab) {
      _moveFieldFocus(forward: !isShift);
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      _moveFieldFocus(forward: true);
      return KeyEventResult.handled;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      _moveFieldFocus(forward: false);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final discountMode = ref.watch(posDiscountModeProvider);
    final effectiveType = discountMode.normalizeType(_discountType);

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          ref
              .read(posKeyboardManagerProvider.notifier)
              .popScope(PosKeyboardScope.modalDialog);
        }
      },
      child: Focus(
        focusNode: _dialogFocusNode,
        onKeyEvent: _handleKeyEvent,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: SolluColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.edit_note,
                  color: SolluColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ubah Detail Item',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: SolluColors.textDark,
                      ),
                    ),
                    Text(
                      widget.item.name,
                      style: const TextStyle(
                        fontSize: 12,
                        color: SolluColors.textMuted,
                        fontWeight: FontWeight.normal,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // QTY
                  const Text(
                    'Kuantitas',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: SolluColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    key: const Key('edit_item_qty_field'),
                    controller: _qtyController,
                    focusNode: _qtyFocusNode,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: SolluColors.primary,
                    ),
                    onChanged: (_) {
                      if (_qtyError != null) setState(() => _qtyError = null);
                    },
                    decoration: InputDecoration(
                      errorText: _qtyError,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: 16),

                  // DISCOUNT
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Diskon Per Item',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                        ),
                      ),
                      if (discountMode != PosDiscountMode.both)
                        Text(
                          discountMode == PosDiscountMode.percentage
                              ? 'Hanya Persen (%)'
                              : 'Hanya Rupiah (Rp)',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: SolluColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeFocus(
                        child: Container(
                          height: 50,
                          decoration: BoxDecoration(
                            color: SolluColors.background,
                            border: Border.all(color: SolluColors.neutral),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (discountMode.allowPercentage)
                                _buildTypeChip(
                                  key: const Key('edit_item_type_percentage'),
                                  label: '%',
                                  selected: effectiveType == 'percentage',
                                  onTap: discountMode == PosDiscountMode.both
                                      ? () => _switchDiscountType(
                                          'percentage',
                                          discountMode,
                                        )
                                      : null,
                                ),
                              if (discountMode.allowFixed)
                                _buildTypeChip(
                                  key: const Key('edit_item_type_fixed'),
                                  label: 'Rp',
                                  selected: effectiveType == 'fixed',
                                  onTap: discountMode == PosDiscountMode.both
                                      ? () => _switchDiscountType(
                                          'fixed',
                                          discountMode,
                                        )
                                      : null,
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          key: const Key('edit_item_discount_field'),
                          controller: _discountController,
                          focusNode: _discountFocusNode,
                          keyboardType: TextInputType.number,
                          inputFormatters: effectiveType == 'fixed'
                              ? [CurrencyInputFormatter()]
                              : [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'[0-9.,]'),
                                  ),
                                ],
                          onChanged: (_) {
                            if (_discountError != null) {
                              setState(() => _discountError = null);
                            }
                          },
                          decoration: InputDecoration(
                            hintText: effectiveType == 'percentage'
                                ? 'Contoh: 10'
                                : 'Contoh: 5000',
                            prefixText: effectiveType == 'fixed' ? 'Rp ' : null,
                            suffixText: effectiveType == 'percentage' ? '%' : null,
                            errorText: _discountError,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          onSubmitted: (_) => _submit(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // NOTES
                  const Text(
                    'Catatan Tambahan',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: SolluColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    key: const Key('edit_item_notes_field'),
                    controller: _notesController,
                    focusNode: _notesFocusNode,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: 'Misal: Jangan pakai bawang...',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    maxLines: 1,
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: SolluColors.neutral),
                    ),
                    child: Text(
                      discountMode == PosDiscountMode.both
                          ? '[Tab/↑↓] Pindah Kolom  •  [Alt+1/2] %/Rp  •  [Enter] Simpan  •  [Esc] Batal'
                          : '[Tab/↑↓] Pindah Kolom  •  [Enter] Simpan  •  [Esc] Batal',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: SolluColors.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            ExcludeFocus(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Batal (Esc)',
                  style: TextStyle(color: SolluColors.textMuted),
                ),
              ),
            ),
            ExcludeFocus(
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: SolluColors.primary,
                  foregroundColor: Colors.white,
                  padding: SolluSpacing.buttonPadding,
                ),
                child: const Text('Simpan (Enter)'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeChip({
    Key? key,
    required String label,
    required bool selected,
    VoidCallback? onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 44,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? SolluColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: selected ? Colors.white : SolluColors.textDark,
          ),
        ),
      ),
    );
  }
}

class ShortcutHelpDialog extends StatelessWidget {
  const ShortcutHelpDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (context) => const ShortcutHelpDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> shortcuts = [
      {'key': 'F1', 'desc': 'Pencarian Produk / Scan Barcode Ready'},
      {'key': 'F2', 'desc': 'Diskon Transaksi / Item (Perlu Wewenang)'},
      {'key': 'F3', 'desc': 'Fokus Keranjang & Ubah Qty'},
      {'key': 'F4', 'desc': 'Pilih Pelanggan / Member'},
      {'key': 'F5', 'desc': 'Open Price / Ubah Harga Manual (Perlu Wewenang)'},
      {'key': 'F6', 'desc': 'Void Item Keranjang (Perlu Wewenang)'},
      {'key': 'F7', 'desc': 'Void Seluruh Transaksi / Bersihkan (Perlu Wewenang)'},
      {'key': 'F8', 'desc': 'Tahan Pesanan (Hold Bill)'},
      {'key': 'F9', 'desc': 'Daftar Pesanan Ditahan (Recall Bill)'},
      {'key': 'F10', 'desc': 'Bayar Cepat Tunai (Quick Cash)'},
      {'key': 'F11', 'desc': 'Metode Pembayaran Lain (QRIS / EDC / Transfer)'},
      {'key': 'F12', 'desc': 'Bayar & Selesaikan Transaksi (Checkout)'},
      {'key': 'Esc', 'desc': 'Batal / Bersihkan Input / Tutup Modal'},
      {'key': '↑ / ↓', 'desc': 'Navigasi Pilihan Item Keranjang'},
      {'key': 'Enter', 'desc': 'Konfirmasi Aksi / Tambah Item'},
      {'key': 'Ctrl+P', 'desc': 'Cetak Ulang Struk Transaksi Terakhir'},
      {'key': 'Space', 'desc': 'Buka Laci Kasir Manual (Cash Drawer Kick)'},
    ];

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.keyboard, color: SolluColors.primary),
          SizedBox(width: SolluSpacing.md),
          Text(
            'Panduan Keyboard Shortcut',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: SolluColors.textDark,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Gunakan tombol fungsi pada keyboard untuk mempercepat navigasi kasir:',
              style: TextStyle(color: SolluColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: SolluSpacing.lg),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: shortcuts.length,
                separatorBuilder: (context, index) =>
                    const Divider(height: 1, color: SolluColors.neutral),
                itemBuilder: (context, index) {
                  final s = shortcuts[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: SolluColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: SolluColors.primaryLight.withValues(
                                alpha: 0.3,
                              ),
                            ),
                          ),
                          child: Text(
                            s['key']!,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: SolluColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: SolluSpacing.lg),
                        Expanded(
                          child: Text(
                            s['desc']!,
                            style: const TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
                              color: SolluColors.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          style: ElevatedButton.styleFrom(
            backgroundColor: SolluColors.primary,
            foregroundColor: Colors.white,
            padding: SolluSpacing.buttonPadding,
          ),
          child: const Text('Tutup (Esc)'),
        ),
      ],
    );
  }
}

class EmptyCartDialog extends StatelessWidget {
  const EmptyCartDialog({super.key});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (context) => const EmptyCartDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: SolluColors.warning.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.remove_shopping_cart_outlined,
                size: 48,
                color: SolluColors.warning,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Keranjang Masih Kosong',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: SolluColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tidak dapat melanjutkan pembayaran. Silakan pilih minimal satu produk ke dalam keranjang terlebih dahulu.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: SolluColors.textMuted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SolluColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Mengerti (Esc)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Modal Dialog untuk Open Price / Ubah Harga Manual Baris Item (Shortcut F5)
class OpenPriceDialog extends StatefulWidget {
  final CartItem item;
  final Function(double newPrice) onPriceUpdated;

  const OpenPriceDialog({
    super.key,
    required this.item,
    required this.onPriceUpdated,
  });

  static Future<void> show(
    BuildContext context, {
    required CartItem item,
    required Function(double newPrice) onPriceUpdated,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => OpenPriceDialog(
        item: item,
        onPriceUpdated: onPriceUpdated,
      ),
    );
  }

  @override
  State<OpenPriceDialog> createState() => _OpenPriceDialogState();
}

class _OpenPriceDialogState extends State<OpenPriceDialog> {
  final TextEditingController _priceController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _priceController.text = CurrencyInputFormatter.format(widget.item.price.toInt());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
      _priceController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _priceController.text.length,
      );
    });
  }

  @override
  void dispose() {
    _priceController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = CurrencyInputFormatter.parse(_priceController.text);
    if (parsed < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harga tidak boleh negatif'),
          backgroundColor: SolluColors.danger,
        ),
      );
      return;
    }
    widget.onPriceUpdated(parsed);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.enter ||
              event.logicalKey == LogicalKeyboardKey.numpadEnter) {
            _submit();
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.escape) {
            Navigator.of(context).pop();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: SolluColors.neutral, width: 1.5),
        ),
        titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: SolluColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.price_change_outlined, color: SolluColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            const Text(
              'Ubah Harga Jual',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: SolluColors.textDark,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.item.name,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: SolluColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Harga saat ini: ${CurrencyFormatter.format(widget.item.price.toInt())}',
                style: const TextStyle(fontSize: 13, color: SolluColors.textMuted),
              ),
              const SizedBox(height: 16),
              const Text(
                'Harga Satuan Baru (Rp)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: SolluColors.textDark),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _priceController,
                focusNode: _focusNode,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  CurrencyInputFormatter(),
                ],
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: SolluColors.textDark,
                ),
                decoration: InputDecoration(
                  prefixText: 'Rp ',
                  prefixStyle: const TextStyle(fontWeight: FontWeight.bold, color: SolluColors.textMuted),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: SolluColors.neutral, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: SolluColors.primary, width: 2),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Batal (Esc)'),
          ),
          ElevatedButton(
            onPressed: _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              elevation: 0,
            ),
            child: const Text('Simpan (Enter)', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}

/// Modal Dialog Bayar Cepat Tunai (Shortcut F10)
class QuickCashDialog extends StatefulWidget {
  final int totalAmount;
  final Function(double cashReceived) onConfirm;

  const QuickCashDialog({
    super.key,
    required this.totalAmount,
    required this.onConfirm,
  });

  static Future<void> show(
    BuildContext context, {
    required int totalAmount,
    required Function(double cashReceived) onConfirm,
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => QuickCashDialog(
        totalAmount: totalAmount,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  State<QuickCashDialog> createState() => _QuickCashDialogState();
}

class _QuickCashDialogState extends State<QuickCashDialog> {
  final TextEditingController _cashController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  double _cashReceived = 0.0;

  @override
  void initState() {
    super.initState();
    _cashReceived = widget.totalAmount.toDouble();
    _cashController.text = CurrencyInputFormatter.format(widget.totalAmount);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
      _cashController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _cashController.text.length,
      );
    });
  }

  @override
  void dispose() {
    _cashController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  List<double> _getPresets() {
    final total = widget.totalAmount.toDouble();
    final Set<double> presets = {total};

    final standardDenominations = [20000.0, 50000.0, 100000.0, 200000.0];
    for (final denom in standardDenominations) {
      if (denom > total) {
        presets.add(denom);
      }
    }

    final next50k = (total / 50000.0).ceil() * 50000.0;
    if (next50k > total) presets.add(next50k);

    final next100k = (total / 100000.0).ceil() * 100000.0;
    if (next100k > total) presets.add(next100k);

    final sorted = presets.toList()..sort();
    return sorted.take(4).toList();
  }

  void _onPresetSelected(double amount) {
    setState(() {
      _cashReceived = amount;
      _cashController.text = CurrencyInputFormatter.format(amount.toInt());
    });
  }

  void _submit() {
    if (_cashReceived < widget.totalAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Uang tunai kurang dari total tagihan!'),
          backgroundColor: SolluColors.danger,
        ),
      );
      return;
    }
    Navigator.of(context).pop();
    widget.onConfirm(_cashReceived);
  }

  @override
  Widget build(BuildContext context) {
    final double change = (_cashReceived - widget.totalAmount).clamp(0.0, double.infinity);
    final presets = _getPresets();

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.enter ||
              event.logicalKey == LogicalKeyboardKey.numpadEnter) {
            _submit();
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.escape) {
            Navigator.of(context).pop();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: SolluColors.neutral, width: 1.5),
        ),
        titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: SolluColors.success.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.payments_outlined, color: SolluColors.success, size: 22),
            ),
            const SizedBox(width: 12),
            const Text(
              'Bayar Cepat Tunai',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: SolluColors.textDark),
            ),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Total Tagihan Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: SolluColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: SolluColors.neutral, width: 1.5),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Tagihan:', style: TextStyle(fontSize: 14, color: SolluColors.textMuted)),
                    Text(
                      CurrencyFormatter.format(widget.totalAmount),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Pilihan Cepat / Preset Pecahan
              const Text(
                'Pilihan Nominal Cepat',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: SolluColors.textDark),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: presets.map((amount) {
                  final isExact = amount == widget.totalAmount.toDouble();
                  final isSelected = _cashReceived == amount;
                  return InkWell(
                    onTap: () => _onPresetSelected(amount),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? SolluColors.primary.withValues(alpha: 0.1)
                            : Colors.white,
                        border: Border.all(
                          color: isSelected ? SolluColors.primary : SolluColors.neutral,
                          width: isSelected ? 2.0 : 1.5,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isExact ? 'Uang Pas (${CurrencyFormatter.format(amount.toInt())})' : CurrencyFormatter.format(amount.toInt()),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? SolluColors.primary : SolluColors.textDark,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Input Diterima
              const Text(
                'Uang Diterima (Rp)',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: SolluColors.textDark),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _cashController,
                focusNode: _focusNode,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  CurrencyInputFormatter(),
                ],
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: SolluColors.textDark),
                decoration: InputDecoration(
                  prefixText: 'Rp ',
                  prefixStyle: const TextStyle(fontWeight: FontWeight.bold, color: SolluColors.textMuted),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: SolluColors.neutral, width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: SolluColors.primary, width: 2),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
                onChanged: (val) {
                  final parsed = CurrencyInputFormatter.parse(val);
                  setState(() {
                    _cashReceived = parsed;
                  });
                },
              ),
              const SizedBox(height: 14),

              // Kembalian
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: change > 0 ? SolluColors.success.withValues(alpha: 0.08) : SolluColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: change > 0 ? SolluColors.success.withValues(alpha: 0.4) : SolluColors.neutral,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Kembalian:',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: change > 0 ? SolluColors.success : SolluColors.textMuted,
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(change.toInt()),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: change > 0 ? SolluColors.success : SolluColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Batal (Esc)'),
          ),
          ElevatedButton(
            onPressed: _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: SolluColors.success,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              elevation: 0,
            ),
            child: const Text('Selesaikan Pembayaran (Enter)', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
