import 'dart:async';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/providers/connectivity_provider.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/feature_gating_provider.dart';
import 'package:sollu_pos_client/core/sync/presentation/sync_status_button.dart';
import 'package:sollu_pos_client/features/auth/presentation/widgets/pos_cashier_badge.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/shift_dialogs.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/pos_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/transaction_provider.dart';
import 'package:sollu_pos_client/features/pos/presentation/widgets/transaction_history_dialog.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/cash_movement_dialog.dart';
import 'fast_retail_search_dropdown.dart';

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

  @override
  Widget build(BuildContext context) {
    final activeShiftAsync = ref.watch(activeShiftProvider);
    final isOnline = ref.watch(connectivityProvider);

    return AppBar(
      backgroundColor: Colors.white,
      elevation: 1,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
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
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: SolluColors.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: SolluColors.neutral),
                ),
                child: const Icon(Icons.arrow_back, color: SolluColors.textDark, size: 20),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Logo
          Image.asset('img/logo-colored.png', height: 30),
          const SizedBox(width: 14),

          // OMNI-BAR TEXTFIELD WITH COMPOSITED TRANSFORM TARGET
          Expanded(
            child: CompositedTransformTarget(
              key: _omniAnchorKey,
              link: _layerLink,
              child: Focus(
                onKeyEvent: _handleOmniKeyEvent,
                child: SizedBox(
                  height: 42,
                  child: TextField(
                    controller: widget.searchController,
                    focusNode: widget.searchFocusNode,
                    textInputAction: TextInputAction.none,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: 'Pindai barcode hardware atau ketik SKU/Nama produk (contoh: 3*899123)...',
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
        // Online / Offline Status
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isOnline ? SolluColors.success.withValues(alpha: 0.1) : SolluColors.danger.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isOnline ? SolluColors.success : SolluColors.danger,
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isOnline ? Icons.wifi : Icons.wifi_off,
                  size: 14,
                  color: isOnline ? SolluColors.success : SolluColors.danger,
                ),
                const SizedBox(width: 6),
                Text(
                  isOnline ? 'Online' : 'Offline',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isOnline ? SolluColors.success : SolluColors.danger,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Shift indicator (if feature enabled)
        if (ref.watch(featureGatingProvider).canUseShiftCashier()) ...[
          const SizedBox(width: 8),
          Center(
            child: activeShiftAsync.when(
              data: (shift) {
                final isShiftOpen = shift != null;
                final shiftText = isShiftOpen ? 'Shift #${shift.shiftNumber}' : 'Buka Shift';

                return InkWell(
                  onTap: () {
                    if (isShiftOpen) {
                      CloseShiftDialog.show(context);
                    } else {
                      OpenShiftDialog.show(context);
                    }
                  },
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isShiftOpen
                          ? SolluColors.primary.withValues(alpha: 0.08)
                          : SolluColors.warning.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isShiftOpen ? SolluColors.primary.withValues(alpha: 0.3) : SolluColors.warning,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isShiftOpen ? Icons.storefront : Icons.warning_amber_rounded,
                          size: 14,
                          color: isShiftOpen ? SolluColors.primary : SolluColors.warning,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          shiftText,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: isShiftOpen ? SolluColors.primary : SolluColors.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
            ),
          ),
        ],

        const SizedBox(width: 8),

        // Kas Masuk / Kas Keluar (Ctrl+M)
        Center(
          child: Tooltip(
            message: 'Kas Masuk / Keluar (Ctrl+M)',
            child: InkWell(
              onTap: () => CashMovementDialog.show(context),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                constraints: const BoxConstraints(minHeight: 38),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: SolluColors.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: SolluColors.neutral),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.account_balance_wallet_outlined, size: 16, color: SolluColors.textDark),
                    SizedBox(width: 6),
                    Text(
                      'Kas',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        const SizedBox(width: 8),

        // Riwayat Transaksi Shift (Ctrl+H) with realtime badge
        Center(
          child: Consumer(
            builder: (context, ref, child) {
              final shiftTxAsync = ref.watch(currentShiftTransactionsProvider);
              final count = shiftTxAsync.value?.length ?? 0;
              return Tooltip(
                message: 'Riwayat Transaksi Shift (Ctrl+H)',
                child: InkWell(
                  onTap: () => TransactionHistoryDialog.show(context),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 38),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: count > 0 ? SolluColors.primary.withValues(alpha: 0.08) : SolluColors.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: count > 0 ? SolluColors.primary.withValues(alpha: 0.3) : SolluColors.neutral,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 16,
                          color: count > 0 ? SolluColors.primary : SolluColors.textMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Riwayat ($count)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: count > 0 ? SolluColors.primary : SolluColors.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(width: 8),

        // Cashier badge & lock screen shortcut
        const Center(child: PosCashierBadge(compact: false)),
        const SizedBox(width: 8),

        // Sync button
        Center(
          child: Consumer(
            builder: (context, ref, child) {
              return const SyncStatusButton(compact: true);
            },
          ),
        ),
        const SizedBox(width: 16),
      ],
    );
  }
}

