import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Option item for [SolluFilterDropdown].
class SolluFilterOption<T> {
  final T value;
  final String label;
  final IconData? icon;
  final int? count;
  final bool isChild;

  const SolluFilterOption({
    required this.value,
    required this.label,
    this.icon,
    this.count,
    this.isChild = false,
  });
}

/// Pill dropdown filter aligned with `FilterDropdown.vue` in `sollu-app`.
///
/// Features:
/// - Uniform compact trigger (`height: 34px`, `BorderRadius.circular(8)`).
/// - Active highlight (`primaryTint` fill, `primaryBorder`, `"Label: Value"`).
/// - Anchored popup menu with search box when options > 6 (or [searchable]).
/// - Optional `"Semua"` reset option and item count badges.
class SolluFilterDropdown<T> extends StatefulWidget {
  final T? value;
  final String label;
  final String? placeholder;
  final List<SolluFilterOption<T>> options;
  final IconData? icon;
  final bool showAllOption;
  final String allOptionLabel;
  final bool? searchable;
  final ValueChanged<T?> onChanged;

  const SolluFilterDropdown({
    super.key,
    required this.value,
    required this.label,
    required this.options,
    required this.onChanged,
    this.placeholder,
    this.icon,
    this.showAllOption = true,
    this.allOptionLabel = 'Semua',
    this.searchable,
  });

  @override
  State<SolluFilterDropdown<T>> createState() => _SolluFilterDropdownState<T>();
}

class _SolluFilterDropdownState<T> extends State<SolluFilterDropdown<T>> {
  final LayerLink _layerLink = LayerLink();
  final GlobalKey _triggerKey = GlobalKey();
  OverlayEntry? _overlayEntry;
  bool _isOpen = false;
  bool _isHovered = false;

  bool get _hasActiveValue => widget.value != null && widget.value != '';

  SolluFilterOption<T>? get _selectedOption {
    if (!_hasActiveValue) return null;
    for (final opt in widget.options) {
      if (opt.value == widget.value) return opt;
    }
    return null;
  }

  String get _triggerLabel {
    if (!_hasActiveValue) {
      return widget.placeholder ?? widget.label;
    }
    final selected = _selectedOption;
    if (selected == null) {
      return widget.placeholder ?? widget.label;
    }
    return '${widget.label}: ${selected.label}';
  }

  @override
  void dispose() {
    _removeOverlay(notify: false);
    super.dispose();
  }

  void _toggleMenu() {
    if (_isOpen) {
      _removeOverlay();
    } else {
      _showOverlay();
    }
  }

  void _removeOverlay({bool notify = true}) {
    _overlayEntry?.remove();
    _overlayEntry = null;
    if (notify && mounted) {
      setState(() => _isOpen = false);
    } else {
      _isOpen = false;
    }
  }

  void _showOverlay() {
    final overlay = Overlay.of(context);
    final renderBox =
        _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final triggerSize = renderBox.size;
    final triggerOffset = renderBox.localToGlobal(Offset.zero);
    final screenSize = MediaQuery.of(context).size;

    const menuWidth = 248.0;
    const estimatedHeight = 290.0;

    final showAbove =
        triggerOffset.dy + triggerSize.height + 6 + estimatedHeight >
            screenSize.height &&
        triggerOffset.dy > estimatedHeight;

    double offsetX = 0;
    if (triggerOffset.dx + menuWidth > screenSize.width - 12) {
      offsetX = (screenSize.width - 12) - (triggerOffset.dx + menuWidth);
      if (triggerOffset.dx + offsetX < 12) {
        offsetX = 12 - triggerOffset.dx;
      }
    }

    final offsetY = showAbove
        ? -(estimatedHeight + 6)
        : triggerSize.height + 6;

    _overlayEntry = OverlayEntry(
      builder: (overlayContext) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _removeOverlay,
                child: const SizedBox.expand(),
              ),
            ),
            CompositedTransformFollower(
              link: _layerLink,
              showWhenUnlinked: false,
              offset: Offset(offsetX, offsetY),
              child: Material(
                color: Colors.transparent,
                child: _SolluFilterDropdownMenu<T>(
                  width: menuWidth,
                  label: widget.label,
                  value: widget.value,
                  options: widget.options,
                  showAllOption: widget.showAllOption,
                  allOptionLabel: widget.allOptionLabel,
                  searchable:
                      widget.searchable ?? (widget.options.length > 6),
                  onSelected: (val) {
                    _removeOverlay();
                    widget.onChanged(val);
                  },
                ),
              ),
            ),
          ],
        );
      },
    );

    overlay.insert(_overlayEntry!);
    setState(() => _isOpen = true);
  }

  @override
  Widget build(BuildContext context) {
    final isActive = _hasActiveValue && _selectedOption != null;

    return CompositedTransformTarget(
      link: _layerLink,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          key: _triggerKey,
          onTap: _toggleMenu,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: isActive ? SolluColors.primaryTint : SolluColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isActive
                    ? SolluColors.primaryBorder
                    : (_isOpen
                          ? SolluColors.primary
                          : (_isHovered
                                ? SolluColors.borderHover
                                : SolluColors.border)),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.icon != null) ...[
                  Icon(
                    widget.icon,
                    size: 14,
                    color: isActive
                        ? SolluColors.primary
                        : SolluColors.neutralMuted,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  _triggerLabel,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.2,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                    color: isActive
                        ? SolluColors.primary
                        : SolluColors.neutralDarker,
                  ),
                ),
                const SizedBox(width: 6),
                AnimatedRotation(
                  turns: _isOpen ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 150),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: isActive
                        ? SolluColors.primary
                        : SolluColors.neutralMuted,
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

class _SolluFilterDropdownMenu<T> extends StatefulWidget {
  final double width;
  final String label;
  final T? value;
  final List<SolluFilterOption<T>> options;
  final bool showAllOption;
  final String allOptionLabel;
  final bool searchable;
  final ValueChanged<T?> onSelected;

  const _SolluFilterDropdownMenu({
    required this.width,
    required this.label,
    required this.value,
    required this.options,
    required this.showAllOption,
    required this.allOptionLabel,
    required this.searchable,
    required this.onSelected,
  });

  @override
  State<_SolluFilterDropdownMenu<T>> createState() =>
      _SolluFilterDropdownMenuState<T>();
}

class _SolluFilterDropdownMenuState<T>
    extends State<_SolluFilterDropdownMenu<T>> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SolluFilterOption<T>> get _filteredOptions {
    if (_query.trim().isEmpty) return widget.options;
    final q = _query.trim().toLowerCase();
    return widget.options
        .where((o) => o.label.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredOptions;
    final hasActive = widget.value != null && widget.value != '';

    return Container(
      width: widget.width,
      constraints: const BoxConstraints(maxHeight: 290),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: SolluColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SolluColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.searchable) ...[
            SizedBox(
              height: 32,
              child: TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(
                  fontSize: 12,
                  color: SolluColors.textDark,
                ),
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Cari ${widget.label.toLowerCase()}...',
                  hintStyle: const TextStyle(
                    fontSize: 12,
                    color: SolluColors.neutralMuted,
                  ),
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 14,
                    color: SolluColors.neutralMuted,
                  ),
                  prefixIconConstraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  filled: true,
                  fillColor: SolluColors.surfaceMuted,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: SolluColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: SolluColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: SolluColors.primary),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                if (widget.showAllOption && _query.trim().isEmpty)
                  _DropdownItemTile(
                    label: widget.allOptionLabel,
                    isSelected: !hasActive,
                    onTap: () => widget.onSelected(null),
                  ),
                if (filtered.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                    child: Text(
                      'Tidak ditemukan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: SolluColors.neutralMuted,
                      ),
                    ),
                  )
                else
                  for (final option in filtered)
                    _DropdownItemTile(
                      label: option.label,
                      icon: option.icon,
                      count: option.count,
                      indent: option.isChild,
                      isSelected: widget.value == option.value,
                      onTap: () => widget.onSelected(option.value),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DropdownItemTile extends StatelessWidget {
  final String label;
  final IconData? icon;
  final int? count;
  final bool indent;
  final bool isSelected;
  final VoidCallback onTap;

  const _DropdownItemTile({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
    this.count,
    this.indent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? SolluColors.primaryTint : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        hoverColor: SolluColors.surfaceMuted,
        child: Padding(
          padding: EdgeInsets.only(
            left: indent ? 20 : 10,
            right: 10,
            top: 7,
            bottom: 7,
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: isSelected
                      ? SolluColors.primary
                      : SolluColors.neutralMuted,
                ),
                const SizedBox(width: 8),
              ] else if (indent) ...[
                const Icon(
                  Icons.subdirectory_arrow_right_rounded,
                  size: 13,
                  color: SolluColors.neutralMuted,
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? SolluColors.primary
                        : SolluColors.neutralDarker,
                  ),
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 11,
                    color: SolluColors.neutralMuted,
                  ),
                ),
              ],
              if (isSelected) ...[
                const SizedBox(width: 6),
                const Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: SolluColors.primary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
