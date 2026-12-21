import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Responsive toolbar aligned with `ActionBar.vue` in `sollu-app`.
///
/// Desktop/Tablet (`>= 768px`): Single horizontal row with scrollable [filters]
/// on the left and non-wrapping [search], [tools], and [primaryAction] on the right.
/// Mobile (`< 768px`): Two rows — search/tools on top, scrollable filters below.
class SolluActionBar extends StatefulWidget {
  final List<Widget> filters;
  final Widget? search;
  final List<Widget> tools;
  final Widget? refreshAction;
  final Widget? primaryAction;
  final double spacing;

  const SolluActionBar({
    super.key,
    this.filters = const [],
    this.search,
    this.tools = const [],
    this.refreshAction,
    this.primaryAction,
    this.spacing = 8.0,
  });

  @override
  State<SolluActionBar> createState() => _SolluActionBarState();
}

class _SolluActionBarState extends State<SolluActionBar> {
  final ScrollController _filterScrollController = ScrollController();
  bool _canScrollLeft = false;
  bool _canScrollRight = false;

  @override
  void initState() {
    super.initState();
    _filterScrollController.addListener(_updateScrollIndicators);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateScrollIndicators());
  }

  @override
  void didUpdateWidget(covariant SolluActionBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateScrollIndicators());
  }

  @override
  void dispose() {
    _filterScrollController.removeListener(_updateScrollIndicators);
    _filterScrollController.dispose();
    super.dispose();
  }

  void _updateScrollIndicators() {
    if (!mounted || !_filterScrollController.hasClients) return;
    final pos = _filterScrollController.position;
    final left = pos.pixels > 4;
    final right = pos.pixels < pos.maxScrollExtent - 4;
    if (left != _canScrollLeft || right != _canScrollRight) {
      setState(() {
        _canScrollLeft = left;
        _canScrollRight = right;
      });
    }
  }

  Widget _buildFilterTrack(List<Widget> items) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Stack(
      alignment: Alignment.centerLeft,
      children: [
        NotificationListener<ScrollMetricsNotification>(
          onNotification: (_) {
            _updateScrollIndicators();
            return false;
          },
          child: SingleChildScrollView(
            controller: _filterScrollController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  if (i > 0) SizedBox(width: widget.spacing),
                  items[i],
                ],
              ],
            ),
          ),
        ),
        if (_canScrollLeft)
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Container(
                width: 20,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      SolluColors.surface,
                      SolluColors.surface.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (_canScrollRight)
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Container(
                width: 20,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                    colors: [
                      SolluColors.surface,
                      SolluColors.surface.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _buildRightWidgets() {
    final items = <Widget>[];
    if (widget.search != null) {
      items.add(widget.search!);
    }
    for (final tool in widget.tools) {
      if (items.isNotEmpty) items.add(SizedBox(width: widget.spacing));
      items.add(tool);
    }
    if (widget.refreshAction != null) {
      if (items.isNotEmpty) items.add(SizedBox(width: widget.spacing));
      items.add(widget.refreshAction!);
    }
    if (widget.primaryAction != null) {
      if (items.isNotEmpty) items.add(SizedBox(width: widget.spacing));
      items.add(widget.primaryAction!);
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 768;

        if (isCompact) {
          final secondaryItems = <Widget>[
            ...widget.filters,
            ...widget.tools,
          ];
          final hasTopRow =
              widget.search != null ||
              widget.refreshAction != null ||
              widget.primaryAction != null;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (hasTopRow)
                Row(
                  children: [
                    if (widget.search != null)
                      Expanded(child: widget.search!)
                    else
                      const Spacer(),
                    if (widget.refreshAction != null) ...[
                      SizedBox(width: widget.spacing),
                      widget.refreshAction!,
                    ],
                    if (widget.primaryAction != null) ...[
                      SizedBox(width: widget.spacing),
                      widget.primaryAction!,
                    ],
                  ],
                ),
              if (secondaryItems.isNotEmpty) ...[
                if (hasTopRow)
                  const SizedBox(height: 8),
                _buildFilterTrack(secondaryItems),
              ],
            ],
          );
        }

        final rightWidgets = _buildRightWidgets();
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: _buildFilterTrack(widget.filters)),
            if (rightWidgets.isNotEmpty) ...[
              const SizedBox(width: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: rightWidgets,
              ),
            ],
          ],
        );
      },
    );
  }
}
