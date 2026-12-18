import 'dart:async';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/printer_provider.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_status_button.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/pos_cashier_badge.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/transaction_history_dialog.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/cash_movement_dialog.dart';
import 'fast_retail_keyboard_guide_dialog.dart';
import 'fast_retail_search_dropdown.dart';

enum _FastRetailHeaderAction { history, cash, reprint, drawer, guide }

/// Header Kasir Cepat dengan Omni-Bar, Multiplier [3x], Live Search Dropdown & Mode Switcher
class FastRetailHeader extends ConsumerStatefulWidget implements PreferredSizeWidget {
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final VoidCallback onFocusTable;
  final Function(String query, int multiplier) onBarcodeOrSearchSubmit;
  final ValueChanged<PosItem> onItemPickedFromDropdown;
  final void Function(PosItem item, int multiplier)? onItemPickedWithMultiplier;
  final VoidCallback onEmptyEnterCheckout;
  final VoidCallback onClearCartRequested;
  final VoidCallback onBackToDashboard;
  final VoidCallback? onReprintLastReceipt;
  final VoidCallback? onOpenCashDrawer;
  final VoidCallback? onOpenGuide;
  final DateTime? lastBarcodeProcessedAt;
  final ValueListenable<int>? dismissDropdownListenable;
  final ValueListenable<int>? revealDropdownListenable;

  const FastRetailHeader({
    super.key,
    required this.searchController,
    required this.searchFocusNode,
    required this.onFocusTable,
    required this.onBarcodeOrSearchSubmit,
    required this.onItemPickedFromDropdown,
    this.onItemPickedWithMultiplier,
    required this.onEmptyEnterCheckout,
    required this.onClearCartRequested,
    required this.onBackToDashboard,
    this.onReprintLastReceipt,
    this.onOpenCashDrawer,
    this.onOpenGuide,
    this.lastBarcodeProcessedAt,
    this.dismissDropdownListenable,
    this.revealDropdownListenable,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  ConsumerState<FastRetailHeader> createState() => _FastRetailHeaderState();
}

class _FastRetailHeaderState extends ConsumerState<FastRetailHeader> {
  static const int _pageSize = 25;

  final LayerLink _layerLink = LayerLink();
  final GlobalKey _omniAnchorKey = GlobalKey();
  OverlayEntry? _overlayEntry;
  List<PosItem> _searchResults = [];
  int _totalSearchCount = 0;
  bool _hasMoreResults = false;
  bool _isLoadingMore = false;
  int _searchRequestId = 0;
  String _loadedQuery = '';
  int _selectedDropdownIndex = 0;
  bool _hasUserNavigatedDropdown = false;
  int _currentMultiplier = 1;
  String _effectiveQuery = '';
  Timer? _debounceTimer;
  DateTime? _lastSubmitTime;

  @override
  void initState() {
    super.initState();
    widget.searchController.addListener(_onSearchInputChanged);
    widget.searchFocusNode.addListener(_onFocusChanged);
    widget.dismissDropdownListenable?.addListener(_onExternalDismissDropdown);
    widget.revealDropdownListenable?.addListener(_onExternalRevealDropdown);
  }

  @override
  void didUpdateWidget(covariant FastRetailHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dismissDropdownListenable != widget.dismissDropdownListenable) {
      oldWidget.dismissDropdownListenable?.removeListener(_onExternalDismissDropdown);
      widget.dismissDropdownListenable?.addListener(_onExternalDismissDropdown);
    }
    if (oldWidget.revealDropdownListenable != widget.revealDropdownListenable) {
      oldWidget.revealDropdownListenable?.removeListener(_onExternalRevealDropdown);
      widget.revealDropdownListenable?.addListener(_onExternalRevealDropdown);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _removeDropdownOverlay();
    widget.dismissDropdownListenable?.removeListener(_onExternalDismissDropdown);
    widget.revealDropdownListenable?.removeListener(_onExternalRevealDropdown);
    widget.searchController.removeListener(_onSearchInputChanged);
    widget.searchFocusNode.removeListener(_onFocusChanged);
    super.dispose();
  }

  void _onExternalDismissDropdown() {
    _debounceTimer?.cancel();
    _hasUserNavigatedDropdown = false;
    _removeDropdownOverlay();
  }

  void _onExternalRevealDropdown() {
    _debounceTimer?.cancel();
    _parseMultiplierAndQuery(widget.searchController.text);
    if (_effectiveQuery.isEmpty) return;

    if (!widget.searchFocusNode.hasFocus && widget.searchFocusNode.canRequestFocus) {
      widget.searchFocusNode.requestFocus();
    }

    if (_loadedQuery == _effectiveQuery && _searchResults.isNotEmpty) {
      setState(() {
        _hasUserNavigatedDropdown = true;
        _selectedDropdownIndex = 0;
      });
      _showDropdownOverlay();
      return;
    }

    _performSearch(_effectiveQuery, highlightFirst: true);
  }

  void _onFocusChanged() {
    if (!widget.searchFocusNode.hasFocus) {
      _removeDropdownOverlay();
    }
  }

  void _parseMultiplierAndQuery(String input) {
    final trimmed = input.trim();
    final multiplierRegex = RegExp(r'^(\d+)\*(.*)$');
    final match = multiplierRegex.firstMatch(trimmed);

    if (match != null) {
      final multVal = int.tryParse(match.group(1) ?? '1') ?? 1;
      _currentMultiplier = multVal > 0 ? multVal : 1;
      _effectiveQuery = (match.group(2) ?? '').trim();
    } else {
      _currentMultiplier = 1;
      _effectiveQuery = trimmed;
    }
  }

  Future<void> _performSearch(
    String querySnapshot, {
    bool highlightFirst = false,
  }) async {
    final reqId = ++_searchRequestId;
    final posRepo = ref.read(posRepositoryProvider);
    final page = await posRepo.searchItemsPaginated(
      querySnapshot,
      limit: _pageSize,
      offset: 0,
    );
    if (!mounted || reqId != _searchRequestId || querySnapshot != _effectiveQuery) {
      return;
    }

    setState(() {
      _searchResults = page.items;
      _totalSearchCount = page.totalCount;
      _hasMoreResults = page.hasMore;
      _isLoadingMore = false;
      _loadedQuery = querySnapshot;
      _selectedDropdownIndex = 0;
      _hasUserNavigatedDropdown = highlightFirst && page.items.isNotEmpty;
    });

    if (widget.searchFocusNode.hasFocus && _effectiveQuery.isNotEmpty) {
      _showDropdownOverlay();
    } else {
      _removeDropdownOverlay();
    }
  }

  Future<void> _loadMoreResults() async {
    if (_isLoadingMore || !_hasMoreResults || _effectiveQuery.isEmpty) return;

    final reqId = _searchRequestId;
    final querySnapshot = _effectiveQuery;
    setState(() {
      _isLoadingMore = true;
    });
    _overlayEntry?.markNeedsBuild();

    final posRepo = ref.read(posRepositoryProvider);
    final page = await posRepo.searchItemsPaginated(
      querySnapshot,
      limit: _pageSize,
      offset: _searchResults.length,
    );

    if (!mounted || reqId != _searchRequestId || querySnapshot != _effectiveQuery) {
      return;
    }

    final existingIds = _searchResults.map((e) => e.id).toSet();
    final appended = page.items.where((item) => !existingIds.contains(item.id));

    setState(() {
      _searchResults = [..._searchResults, ...appended];
      _totalSearchCount = page.totalCount;
      _hasMoreResults = page.hasMore;
      _isLoadingMore = false;
    });
    _overlayEntry?.markNeedsBuild();
  }

  void _onSearchInputChanged() {
    final text = widget.searchController.text;
    _parseMultiplierAndQuery(text);
    _hasUserNavigatedDropdown = false;
    setState(() {});

    _debounceTimer?.cancel();
    if (_effectiveQuery.isEmpty) {
      _searchRequestId++;
      _searchResults = [];
      _totalSearchCount = 0;
      _hasMoreResults = false;
      _isLoadingMore = false;
      _loadedQuery = '';
      _removeDropdownOverlay();
      return;
    }

    final querySnapshot = _effectiveQuery;
    _debounceTimer = Timer(const Duration(milliseconds: 150), () {
      _performSearch(querySnapshot);
    });
  }

  double _resolveDropdownWidth() {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final maxAllowed = (screenWidth - 32).clamp(300.0, 760.0);
    final box = _omniAnchorKey.currentContext?.findRenderObject() as RenderBox?;
    final anchorWidth = box != null && box.hasSize ? box.size.width : 540.0;
    return anchorWidth.clamp(540.0 > maxAllowed ? maxAllowed : 540.0, maxAllowed);
  }

  double _resolveDropdownMaxHeight() {
    final screenHeight = MediaQuery.sizeOf(context).height;
    return (screenHeight * 0.55).clamp(300.0, 440.0);
  }

  void _showDropdownOverlay() {
    _removeDropdownOverlay();

    final overlay = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (ctx) {
        final dropdownWidth = _resolveDropdownWidth();
        final dropdownMaxHeight = _resolveDropdownMaxHeight();

        return Stack(
          children: [
            // Dismiss on tap outside
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _removeDropdownOverlay,
              ),
            ),
            Positioned(
              width: dropdownWidth,
              child: CompositedTransformFollower(
                link: _layerLink,
                showWhenUnlinked: false,
                offset: const Offset(0, 46),
                child: TextFieldTapRegion(
                  child: FastRetailSearchDropdown(
                    items: _searchResults,
                    selectedIndex: _selectedDropdownIndex,
                    multiplier: _currentMultiplier,
                    query: _effectiveQuery,
                    totalCount: _totalSearchCount,
                    hasMore: _hasMoreResults,
                    isLoadingMore: _isLoadingMore,
                    onLoadMore: _loadMoreResults,
                    width: dropdownWidth,
                    maxHeight: dropdownMaxHeight,
                    onItemSelected: (item) {
                      final mult = _currentMultiplier;
                      _hasUserNavigatedDropdown = false;
                      _removeDropdownOverlay();
                      if (widget.onItemPickedWithMultiplier != null) {
                        widget.onItemPickedWithMultiplier!(item, mult);
                      } else {
                        widget.onItemPickedFromDropdown(item);
                      }
                    },
                    onClose: _removeDropdownOverlay,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    overlay.insert(_overlayEntry!);
  }

  void _removeDropdownOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  KeyEventResult _handleOmniKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;

    // Arrow Down
    if (key == LogicalKeyboardKey.arrowDown) {
      if (_overlayEntry != null && _searchResults.isNotEmpty) {
        final nextIndex = (_selectedDropdownIndex + 1).clamp(0, _searchResults.length - 1);
        setState(() {
          _hasUserNavigatedDropdown = true;
          _selectedDropdownIndex = nextIndex;
        });
        _overlayEntry?.markNeedsBuild();
        if (nextIndex >= _searchResults.length - 4 && _hasMoreResults) {
          _loadMoreResults();
        }
        return KeyEventResult.handled;
      } else if (widget.searchController.text.isEmpty) {
        widget.onFocusTable();
        return KeyEventResult.handled;
      }
    }

    // Arrow Up
    if (key == LogicalKeyboardKey.arrowUp) {
      if (_overlayEntry != null && _searchResults.isNotEmpty) {
        setState(() {
          _hasUserNavigatedDropdown = true;
          _selectedDropdownIndex = (_selectedDropdownIndex - 1).clamp(0, _searchResults.length - 1);
        });
        _overlayEntry?.markNeedsBuild();
        return KeyEventResult.handled;
      }
    }

    // Enter
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      // Prioritaskan dropdown HANYA jika kasir sengaja menavigasi via panah bawah
      if (_overlayEntry != null && _searchResults.isNotEmpty && _hasUserNavigatedDropdown) {
        final chosen = _searchResults[_selectedDropdownIndex];
        final mult = _currentMultiplier;
        _hasUserNavigatedDropdown = false;
        _removeDropdownOverlay();
        if (widget.onItemPickedWithMultiplier != null) {
          widget.onItemPickedWithMultiplier!(chosen, mult);
        } else {
          widget.onItemPickedFromDropdown(chosen);
        }
        return KeyEventResult.handled;
      }

      if (widget.searchController.text.trim().isEmpty) {
        final now = clock.now();
        // Cooldown guard micro-window (<150ms): cegah false checkout trigger akibat Enter suffix barcode scanner
        if (_lastSubmitTime != null &&
            now.difference(_lastSubmitTime!) < const Duration(milliseconds: 150)) {
          return KeyEventResult.handled;
        }
        if (widget.lastBarcodeProcessedAt != null &&
            now.difference(widget.lastBarcodeProcessedAt!) < const Duration(milliseconds: 150)) {
          return KeyEventResult.handled;
        }

        // 2-Enter flow part 1: Empty omni-bar Enter opens checkout
        widget.onEmptyEnterCheckout();
        return KeyEventResult.handled;
      } else {
        _lastSubmitTime = clock.now();
        _hasUserNavigatedDropdown = false;
        _removeDropdownOverlay();
        widget.onBarcodeOrSearchSubmit(_effectiveQuery, _currentMultiplier);
        return KeyEventResult.handled;
      }
    }

    // Esc
    if (key == LogicalKeyboardKey.escape) {
      if (_overlayEntry != null) {
        _removeDropdownOverlay();
        return KeyEventResult.handled;
      }
      if (widget.searchController.text.isNotEmpty) {
        widget.searchController.clear();
        setState(() {
          _currentMultiplier = 1;
          _effectiveQuery = '';
        });
        return KeyEventResult.handled;
      } else {
        widget.onClearCartRequested();
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  void _handleFallbackReprint(BuildContext context) {
    final repo = ref.read(transactionRepositoryProvider);
    repo.getLastTransactionId().then((txId) {
      if (!context.mounted) return;
      if (txId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Belum ada transaksi untuk dicetak.')),
        );
        return;
      }
      printTransactionReceiptAction(ref: ref, transactionId: txId);
    });
  }

  PopupMenuItem<_FastRetailHeaderAction> _buildMenuItem({
    required _FastRetailHeaderAction value,
    required IconData icon,
    required String label,
    required String shortcut,
    int? badgeCount,
  }) {
    return PopupMenuItem<_FastRetailHeaderAction>(
      value: value,
      height: 44,
      child: Row(
        children: [
          Icon(icon, size: 18, color: SolluColors.textDark),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: SolluColors.textDark,
              ),
            ),
          ),
          if (badgeCount != null && badgeCount > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: SolluColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$badgeCount',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: SolluColors.primary,
                ),
              ),
            ),
          ],
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: SolluColors.background,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: SolluColors.border),
            ),
            child: Text(
              shortcut,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: SolluColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final featureGating = ref.watch(featureGatingProvider);
    final canUseShift = featureGating.canUseShiftCashier();
    final canUseDrawer = featureGating.canUseCashDrawer();
    final shiftTxCount = ref.watch(currentShiftTransactionsProvider).value?.length ?? 0;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final useWideLogo = screenWidth >= 1280;
    final compactCashierBadge = screenWidth < 1120;
    final modLabel = defaultTargetPlatform == TargetPlatform.macOS ? '⌘' : 'Ctrl+';

    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 14,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1, color: SolluColors.border),
      ),
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Dashboard Back Button
          Tooltip(
            message: 'Kembali ke Dashboard',
            child: InkWell(
              onTap: widget.onBackToDashboard,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: SolluColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: SolluColors.neutral),
                ),
                child: const Icon(Icons.arrow_back, color: SolluColors.textDark, size: 19),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Adaptive Logo: wordmark di layar lebar (≥ 1280px), ikon ringkas di layar lebih kecil
          if (useWideLogo)
            Image.asset(
              'img/logo-colored.png',
              key: const Key('fast_retail_logo_wide'),
              height: 28,
            )
          else
            Image.asset(
              'img/icon-colored.png',
              key: const Key('fast_retail_logo_compact'),
              width: 28,
              height: 28,
              fit: BoxFit.contain,
            ),
          const SizedBox(width: 12),

          // OMNI-BAR TEXTFIELD WITH COMPOSITED TRANSFORM TARGET
          Expanded(
            child: CompositedTransformTarget(
              key: _omniAnchorKey,
              link: _layerLink,
              child: Focus(
                onKeyEvent: _handleOmniKeyEvent,
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: widget.searchController,
                    focusNode: widget.searchFocusNode,
                    textInputAction: TextInputAction.none,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: 'Pindai barcode atau ketik SKU/nama produk (contoh: 3*899123)...',
                      hintStyle: const TextStyle(fontSize: 12.5, color: SolluColors.textMuted),
                      prefixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 10),
                          const Icon(Icons.search, size: 20, color: SolluColors.primary),
                          const SizedBox(width: 6),
                          if (_currentMultiplier > 1) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: SolluColors.primary,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${_currentMultiplier}x',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      suffixIcon: widget.searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18, color: SolluColors.textMuted),
                              onPressed: () {
                                widget.searchController.clear();
                                setState(() {
                                  _currentMultiplier = 1;
                                  _effectiveQuery = '';
                                });
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: SolluColors.neutral),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: SolluColors.neutral),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: SolluColors.primary, width: 2),
                      ),
                      filled: true,
                      fillColor: SolluColors.background,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        // 1. Sync & Online/Offline Status
        const Center(child: SyncStatusButton(compact: true)),
        const SizedBox(width: 8),

        // 2. Cashier Switch & Lock Screen Dropdown (lock icon terpisah dihilangkan)
        Center(
          child: PosCashierBadge(
            compact: compactCashierBadge,
            showLockButton: false,
          ),
        ),
        const SizedBox(width: 8),

        // 3. Overflow Menu ⋮ (Operasional Kasir Cepat & Utilitas)
        Center(
          child: PopupMenuButton<_FastRetailHeaderAction>(
            key: const Key('fast_retail_header_menu_button'),
            tooltip: 'Menu Operasional Kasir',
            offset: const Offset(0, 42),
            constraints: const BoxConstraints(minWidth: 250),
            color: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: SolluColors.border),
            ),
            onSelected: (action) {
              switch (action) {
                case _FastRetailHeaderAction.history:
                  TransactionHistoryDialog.show(context);
                  break;
                case _FastRetailHeaderAction.cash:
                  CashMovementDialog.show(context);
                  break;
                case _FastRetailHeaderAction.reprint:
                  if (widget.onReprintLastReceipt != null) {
                    widget.onReprintLastReceipt!();
                  } else {
                    _handleFallbackReprint(context);
                  }
                  break;
                case _FastRetailHeaderAction.drawer:
                  if (widget.onOpenCashDrawer != null) {
                    widget.onOpenCashDrawer!();
                  } else {
                    openCashDrawerAction(ref: ref);
                  }
                  break;
                case _FastRetailHeaderAction.guide:
                  if (widget.onOpenGuide != null) {
                    widget.onOpenGuide!();
                  } else {
                    FastRetailKeyboardGuideDialog.show(context);
                  }
                  break;
              }
            },
            itemBuilder: (_) => [
              _buildMenuItem(
                value: _FastRetailHeaderAction.history,
                icon: Icons.receipt_long_outlined,
                label: 'Riwayat Transaksi',
                shortcut: '${modLabel}H',
                badgeCount: shiftTxCount,
              ),
              if (canUseShift)
                _buildMenuItem(
                  value: _FastRetailHeaderAction.cash,
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Mutasi Kas',
                  shortcut: '${modLabel}M',
                ),
              _buildMenuItem(
                value: _FastRetailHeaderAction.reprint,
                icon: Icons.print_outlined,
                label: 'Cetak Ulang Struk',
                shortcut: '${modLabel}P',
              ),
              if (canUseDrawer)
                _buildMenuItem(
                  value: _FastRetailHeaderAction.drawer,
                  icon: Icons.point_of_sale_outlined,
                  label: 'Buka Laci Kasir',
                  shortcut: 'Space',
                ),
              const PopupMenuDivider(height: 8),
              _buildMenuItem(
                value: _FastRetailHeaderAction.guide,
                icon: Icons.keyboard_alt_outlined,
                label: 'Panduan Keyboard',
                shortcut: '?',
              ),
            ],
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: SolluColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: SolluColors.neutral),
              ),
              child: const Icon(
                Icons.more_vert_rounded,
                size: 19,
                color: SolluColors.textDark,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
      ],
    );
  }
}

