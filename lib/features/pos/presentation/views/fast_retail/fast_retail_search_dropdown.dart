import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/currency_formatter.dart';
import 'package:sollu_pos_client/features/pos/data/pos_repository.dart';

/// Floating Dropdown Overlay untuk live fulltext omni-search di Kasir Cepat
class FastRetailSearchDropdown extends StatefulWidget {
  final List<PosItem> items;
  final int selectedIndex;
  final ValueChanged<PosItem> onItemSelected;
  final VoidCallback? onClose;
  final int multiplier;
  final String query;
  final int? totalCount;
  final bool hasMore;
  final bool isLoadingMore;
  final VoidCallback? onLoadMore;
  final double width;
  final double maxHeight;

  const FastRetailSearchDropdown({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onItemSelected,
    this.onClose,
    this.multiplier = 1,
    this.query = '',
    this.totalCount,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.onLoadMore,
    this.width = 540,
    this.maxHeight = 420,
  });

  @override
  State<FastRetailSearchDropdown> createState() =>
      _FastRetailSearchDropdownState();
}

class _FastRetailSearchDropdownState extends State<FastRetailSearchDropdown> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _selectedItemKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _scrollToSelected();
  }

  @override
  void didUpdateWidget(covariant FastRetailSearchDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.items != widget.items) {
      _scrollToSelected();
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!widget.hasMore || widget.isLoadingMore || widget.onLoadMore == null) {
      return;
    }
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 120) {
      widget.onLoadMore!();
    }
  }

  void _scrollToSelected() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients || widget.items.isEmpty) {
        return;
      }

      final selectedContext = _selectedItemKey.currentContext;
      if (selectedContext != null) {
        Scrollable.ensureVisible(
          selectedContext,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        );
        return;
      }

      const double estimatedItemHeight = 62.0;
      final viewportHeight = _scrollController.position.viewportDimension > 0
          ? _scrollController.position.viewportDimension
          : 250.0;
      final safeIndex = widget.selectedIndex.clamp(0, widget.items.length - 1);
      final itemTop = safeIndex * estimatedItemHeight;
      final itemBottom = itemTop + estimatedItemHeight;
      final currentOffset = _scrollController.offset;

      double targetOffset = currentOffset;
      if (itemTop < currentOffset) {
        targetOffset = itemTop;
      } else if (itemBottom > currentOffset + viewportHeight) {
        targetOffset = itemBottom - viewportHeight;
      }

      targetOffset = targetOffset.clamp(
        0.0,
        _scrollController.position.maxScrollExtent,
      );
      if ((targetOffset - currentOffset).abs() > 1.0) {
        _scrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Widget _buildHighlightedText(
    String text, {
    required TextStyle baseStyle,
    int? maxLines,
    TextOverflow? overflow,
  }) {
    final tokens = widget.query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    if (tokens.isEmpty || text.isEmpty) {
      return Text(
        text,
        style: baseStyle,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    final lowerText = text.toLowerCase();
    final ranges = <({int start, int end})>[];

    for (final token in tokens) {
      var searchFrom = 0;
      while (searchFrom < lowerText.length) {
        final idx = lowerText.indexOf(token, searchFrom);
        if (idx == -1) break;
        ranges.add((start: idx, end: idx + token.length));
        searchFrom = idx + token.length;
      }
    }

    if (ranges.isEmpty) {
      return Text(
        text,
        style: baseStyle,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    ranges.sort((a, b) {
      final cmp = a.start.compareTo(b.start);
      return cmp != 0 ? cmp : b.end.compareTo(a.end);
    });

    final merged = <({int start, int end})>[];
    for (final r in ranges) {
      if (merged.isEmpty || r.start > merged.last.end) {
        merged.add(r);
      } else if (r.end > merged.last.end) {
        final last = merged.removeLast();
        merged.add((start: last.start, end: r.end));
      }
    }

    final highlightStyle = baseStyle.copyWith(
      color: SolluColors.primary,
      backgroundColor: SolluColors.primaryTint,
      fontWeight: FontWeight.w700,
    );

    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final range in merged) {
      if (range.start > cursor) {
        spans.add(
          TextSpan(
            text: text.substring(cursor, range.start),
            style: baseStyle,
          ),
        );
      }
      spans.add(
        TextSpan(
          text: text.substring(range.start, range.end),
          style: highlightStyle,
        ),
      );
      cursor = range.end;
    }
    if (cursor < text.length) {
      spans.add(
        TextSpan(
          text: text.substring(cursor),
          style: baseStyle,
        ),
      );
    }

    return Text.rich(
      TextSpan(children: spans),
      maxLines: maxLines,
      overflow: overflow,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      final trimmedQuery = widget.query.trim();
      return Material(
        elevation: 6,
        shadowColor: Colors.black.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        color: SolluColors.surface,
        child: Container(
          width: widget.width,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: SolluColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SolluColors.border, width: 1.0),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.search_off_rounded,
                size: 18,
                color: SolluColors.textMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  trimmedQuery.isNotEmpty
                      ? 'Tidak ada produk yang cocok untuk "$trimmedQuery".'
                      : 'Tidak ada produk yang cocok dengan pencarian.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: SolluColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final effectiveTotal = widget.totalCount ?? widget.items.length;
    final headerText = effectiveTotal > widget.items.length
        ? 'Menampilkan ${widget.items.length} dari $effectiveTotal produk'
        : '${widget.items.length} produk ditemukan';
    final showFooterRow = widget.isLoadingMore || widget.hasMore;
    final totalListItems = widget.items.length + (showFooterRow ? 1 : 0);

    return Material(
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
      color: SolluColors.surface,
      child: Container(
        width: widget.width,
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        decoration: BoxDecoration(
          color: SolluColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: SolluColors.primaryBorder, width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Compact Result Counter Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: const BoxDecoration(
                color: SolluColors.surfaceMuted,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(10.5),
                  topRight: Radius.circular(10.5),
                ),
                border: Border(
                  bottom: BorderSide(color: SolluColors.border, width: 1.0),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.inventory_2_outlined,
                    size: 14,
                    color: SolluColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      headerText,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: SolluColors.textDark,
                      ),
                    ),
                  ),
                  if (widget.hasMore)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: SolluColors.primaryTint,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: SolluColors.primaryBorder),
                      ),
                      child: const Text(
                        'Scroll / ↓ muat lagi',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: SolluColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Dropdown List
            Flexible(
              child: Scrollbar(
                controller: _scrollController,
                thumbVisibility: widget.items.length > 6,
                child: ListView.separated(
                  controller: _scrollController,
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  itemCount: totalListItems,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1, color: SolluColors.border),
                  itemBuilder: (context, index) {
                    if (index >= widget.items.length) {
                      if (widget.isLoadingMore) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Memuat produk lainnya...',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: SolluColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      final remaining = (effectiveTotal - widget.items.length)
                          .clamp(0, effectiveTotal);
                      return InkWell(
                        onTap: widget.onLoadMore,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.expand_more_rounded,
                                size: 16,
                                color: SolluColors.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                remaining > 0
                                    ? 'Muat lebih banyak ($remaining tersisa)'
                                    : 'Muat lebih banyak',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: SolluColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final item = widget.items[index];
                    final isSelected = index == widget.selectedIndex;

                    final String stockText;
                    if (item.isService) {
                      stockText = 'Layanan';
                    } else if (!item.trackInventory) {
                      stockText = 'Stok: ∞';
                    } else {
                      stockText = 'Stok: ${item.stock.toInt()} ${item.unit}';
                    }

                    final codeText = item.barcode ?? item.sku;

                    return InkWell(
                      key: isSelected ? _selectedItemKey : null,
                      onTap: () => widget.onItemSelected(item),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        color: isSelected
                            ? SolluColors.primaryTint
                            : Colors.transparent,
                        child: Row(
                          children: [
                            if (isSelected)
                              Container(
                                width: 3,
                                height: 28,
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  color: SolluColors.primary,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (widget.multiplier > 1) ...[
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 1,
                                          ),
                                          margin: const EdgeInsets.only(
                                            right: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: SolluColors.primary,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            '${widget.multiplier}x',
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                      Expanded(
                                        child: _buildHighlightedText(
                                          item.name,
                                          baseStyle: TextStyle(
                                            fontSize: 13,
                                            fontWeight: isSelected
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                            color: SolluColors.textDark,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      if (codeText != null &&
                                          codeText.isNotEmpty)
                                        _buildHighlightedText(
                                          codeText,
                                          baseStyle: const TextStyle(
                                            fontFamily: 'monospace',
                                            fontSize: 11,
                                            color: SolluColors.textMuted,
                                          ),
                                        ),
                                      if (item.variantCombination != null &&
                                          item.variantCombination!.isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: SolluColors.surfaceMuted,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                            border: Border.all(
                                              color: SolluColors.border,
                                              width: 0.8,
                                            ),
                                          ),
                                          child: _buildHighlightedText(
                                            item.variantCombination!,
                                            baseStyle: const TextStyle(
                                              fontSize: 10.5,
                                              color: SolluColors.textMuted,
                                            ),
                                          ),
                                        ),
                                      Text(
                                        stockText,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: item.stock <= 0 &&
                                                  item.trackInventory
                                              ? SolluColors.danger
                                              : SolluColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              CurrencyFormatter.format(item.price.toInt()),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: SolluColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            // Footer Hints
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: const BoxDecoration(
                color: SolluColors.surfaceMuted,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(10.5),
                  bottomRight: Radius.circular(10.5),
                ),
                border: Border(
                  top: BorderSide(color: SolluColors.border, width: 1.0),
                ),
              ),
              child: const FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '[↑ / ↓] Navigasi Baris',
                      style: TextStyle(
                        fontSize: 11,
                        color: SolluColors.textMuted,
                      ),
                    ),
                    SizedBox(width: 16),
                    Text(
                      '[Enter] Pilih & Masuk Keranjang',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: SolluColors.primary,
                      ),
                    ),
                    SizedBox(width: 16),
                    Text(
                      '[Esc] Tutup',
                      style: TextStyle(
                        fontSize: 11,
                        color: SolluColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
