import 'package:flutter/material.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';

/// Compact search input aligned with `FilterSearch.vue` in `sollu-app`.
class SolluFilterSearch extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String value;
  final String placeholder;
  final double? width;
  final ValueChanged<String> onChanged;
  final VoidCallback? onClear;

  const SolluFilterSearch({
    super.key,
    required this.controller,
    required this.value,
    required this.onChanged,
    this.focusNode,
    this.placeholder = 'Cari...',
    this.width = 250,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final field = SizedBox(
      height: 34,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        style: const TextStyle(
          fontSize: 12.5,
          color: SolluColors.textDark,
        ),
        decoration: InputDecoration(
          hintText: placeholder,
          hintStyle: const TextStyle(
            fontSize: 12,
            color: SolluColors.neutralMuted,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            size: 16,
            color: SolluColors.neutralMuted,
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 32,
            minHeight: 34,
          ),
          suffixIcon: value.isNotEmpty
              ? IconButton(
                  tooltip: 'Hapus pencarian',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 34,
                  ),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 15,
                    color: SolluColors.textMuted,
                  ),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                    onClear?.call();
                  },
                )
              : null,
          isDense: true,
          filled: true,
          fillColor: SolluColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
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
            borderSide: const BorderSide(
              color: SolluColors.primary,
              width: 1.5,
            ),
          ),
        ),
      ),
    );

    if (width != null) {
      return SizedBox(width: width, child: field);
    }
    return field;
  }
}
