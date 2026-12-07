import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/models/printer_model.dart';
import 'package:sollu_pos_client/core/models/receipt_print_context.dart';
import 'package:sollu_pos_client/core/providers/preferences_provider.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/printer_provider.dart';

class PrinterSettingsScreen extends ConsumerStatefulWidget {
  const PrinterSettingsScreen({super.key});

  @override
  ConsumerState<PrinterSettingsScreen> createState() =>
      _PrinterSettingsScreenState();
}

class _PrinterSettingsScreenState extends ConsumerState<PrinterSettingsScreen> {
  int _selectedTabIndex = 0;
  bool _isTesting = false;
  bool _showAdvancedSettings = false;

  // Controllers for Network Printer Form
  final TextEditingController _netNameController =
      TextEditingController(text: 'Printer Kasir');
  final TextEditingController _netIpController =
      TextEditingController(text: '192.168.1.200');
  final TextEditingController _netPortController =
      TextEditingController(text: '9100');
  PrinterPaperSize _netPaperSize = PrinterPaperSize.mm80;

  @override
  void dispose() {
    _netNameController.dispose();
    _netIpController.dispose();
    _netPortController.dispose();
    super.dispose();
  }

  Future<void> _handleTestPrint(PrinterConfig config) async {
    setState(() => _isTesting = true);
    final result = await printTestReceiptAction(ref: ref, config: config);

    if (mounted) {
      setState(() => _isTesting = false);
      ScaffoldMessenger.of(context).showSnackBar(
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedPrinter = ref.watch(selectedPrinterProvider);
    final availablePrintersAsync = ref.watch(availablePrintersProvider);
    final isDesktop =
        Platform.isWindows || Platform.isMacOS || Platform.isLinux;

    return Scaffold(
      backgroundColor: SolluColors.background,
      appBar: AppBar(
        title: const Text(
          'Pengaturan Printer',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: SolluColors.textDark,
          ),
        ),
        backgroundColor: SolluColors.surface,
        elevation: 0,
        iconTheme: const IconThemeData(color: SolluColors.textDark),
        actions: [
          IconButton(
            tooltip: 'Cari Ulang Printer',
            icon: const Icon(Icons.refresh),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              ref.read(availablePrintersProvider.notifier).refresh();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Kartu Status Printer Terhubung
                _buildActivePrinterCard(selectedPrinter),

                const SizedBox(height: 16),

                // 1b. Status & Pratinjau Logo Struk Kasir (disinkronkan dari Backoffice)
                _buildReceiptLogoStatusCard(),

                const SizedBox(height: 20),

                // 2. Pengaturan Cetak (tampil saat printer sudah dipilih)
                if (selectedPrinter != null) ...[
                  _buildPrinterPreferencesCard(selectedPrinter),
                  const SizedBox(height: 20),
                ],

                // 3. Pilih & Hubungkan Printer
                _buildPrinterSelectorCard(
                  availablePrintersAsync: availablePrintersAsync,
                  selectedPrinter: selectedPrinter,
                  isDesktop: isDesktop,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCardContainer({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: SolluColors.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }

  Widget _buildActivePrinterCard(PrinterConfig? selected) {
    final hasPrinter = selected != null;

    return _buildCardContainer(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: hasPrinter
                        ? SolluColors.success.withValues(alpha: 0.1)
                        : SolluColors.textMuted.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.print_rounded,
                    color:
                        hasPrinter ? SolluColors.success : SolluColors.textMuted,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Printer Terhubung',
                        style: TextStyle(
                          fontSize: 12,
                          color: SolluColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hasPrinter ? selected.name : 'Belum ada printer dipilih',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                        ),
                      ),
                      if (hasPrinter) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _buildBadge(
                              label: selected.connectionType.label,
                              backgroundColor:
                                  SolluColors.secondary.withValues(alpha: 0.12),
                              textColor: SolluColors.secondaryDark,
                            ),
                            _buildBadge(
                              label: '${selected.paperSize.paperWidth} mm',
                              backgroundColor:
                                  SolluColors.primary.withValues(alpha: 0.1),
                              textColor: SolluColors.primary,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (hasPrinter) ...[
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(
                    selected.connectionType == PrinterConnectionType.bluetooth
                        ? Icons.bluetooth
                        : (selected.connectionType ==
                                PrinterConnectionType.network
                            ? Icons.wifi
                            : Icons.usb),
                    size: 16,
                    color: SolluColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      selected.connectionType == PrinterConnectionType.network
                          ? 'Alamat IP: ${selected.ipAddress ?? selected.address}:${selected.port}'
                          : 'Alamat perangkat: ${selected.address}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: SolluColors.textMuted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _isTesting ? null : () => _handleTestPrint(selected),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SolluColors.primary,
                        side: const BorderSide(color: SolluColors.primary),
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: _isTesting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.receipt_long, size: 18),
                      label: Text(_isTesting ? 'Mencetak...' : 'Uji Cetak'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    tooltip: 'Putuskan Printer',
                    style: IconButton.styleFrom(
                      backgroundColor: SolluColors.danger.withValues(alpha: 0.1),
                      foregroundColor: SolluColors.danger,
                      minimumSize: const Size(48, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () {
                      ref
                          .read(selectedPrinterProvider.notifier)
                          .removePrinter();
                    },
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 12),
              const Text(
                'Pilih atau hubungkan printer di bawah ini untuk mulai mencetak struk.',
                style: TextStyle(fontSize: 13, color: SolluColors.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptLogoStatusCard() {
    final outletSetting = ref.watch(outletSettingsProvider);
    final outletProfile = ref.watch(outletProfileProvider);
    final showLogo =
        ReceiptPrintContext.shouldShowLogo(outletSetting, outletProfile);

    final hasExplicitSettingPath =
        outletSetting != null &&
        (outletSetting.containsKey('localLogoPath') ||
            outletSetting.containsKey('local_logo_path'));
    final rawLogoPath = hasExplicitSettingPath
        ? (outletSetting['localLogoPath'] ?? outletSetting['local_logo_path'])
        : (outletProfile?['local_logo_path'] ??
            outletProfile?['localLogoPath']);
    final logoPath = rawLogoPath?.toString().trim();
    final logoFile =
        (logoPath != null && logoPath.isNotEmpty) ? File(logoPath) : null;
    final hasLocalLogo = logoFile != null && logoFile.existsSync();

    final logoSource =
        (outletSetting?['logoSource'] ?? outletSetting?['logo_source'] ?? 'outlet')
            .toString();
    final resolvedSource =
        (outletSetting?['resolvedLogoSource'] ??
                outletSetting?['resolved_logo_source'])
            ?.toString();

    String badgeLabel;
    Color badgeBg;
    Color badgeText;
    String description;

    if (!showLogo) {
      badgeLabel = 'Nonaktif';
      badgeBg = SolluColors.textMuted.withValues(alpha: 0.12);
      badgeText = SolluColors.textMuted;
      description =
          'Pencetakan logo sedang dinonaktifkan di Pengaturan Struk Backoffice.';
    } else if (!hasLocalLogo) {
      badgeLabel = 'Belum Diatur';
      badgeBg = SolluColors.warning.withValues(alpha: 0.14);
      badgeText = SolluColors.warning;
      description = logoSource == 'business'
          ? 'Mode Logo Usaha aktif, namun logo usaha belum diunggah di Backoffice.'
          : 'Logo outlet dan logo usaha belum tersedia atau belum tersinkronisasi.';
    } else if (resolvedSource == 'outlet') {
      badgeLabel = 'Logo Outlet';
      badgeBg = SolluColors.success.withValues(alpha: 0.12);
      badgeText = SolluColors.success;
      description =
          'Menggunakan logo khusus outlet (menimpa logo usaha) pada struk kasir.';
    } else if (resolvedSource == 'business') {
      badgeLabel =
          logoSource == 'outlet' ? 'Logo Usaha (Fallback)' : 'Logo Usaha';
      badgeBg = SolluColors.primary.withValues(alpha: 0.12);
      badgeText = SolluColors.primary;
      description = logoSource == 'outlet'
          ? 'Logo outlet belum diatur; otomatis mencetak Logo Usaha pada struk.'
          : 'Selalu mencetak Logo Usaha sesuai pengaturan level struk outlet.';
    } else {
      badgeLabel = 'Logo Aktif';
      badgeBg = SolluColors.primary.withValues(alpha: 0.12);
      badgeText = SolluColors.primary;
      description = 'Logo tersimpan lokal dan siap dicetak pada struk kasir.';
    }

    return _buildCardContainer(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: SolluColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: SolluColors.textMuted.withValues(alpha: 0.2),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: showLogo && hasLocalLogo
                  ? Padding(
                      padding: const EdgeInsets.all(4),
                      child: Image.file(
                        logoFile,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.broken_image_outlined,
                          color: SolluColors.textMuted,
                        ),
                      ),
                    )
                  : Icon(
                      showLogo
                          ? Icons.storefront_outlined
                          : Icons.hide_image_outlined,
                      color: SolluColors.textMuted,
                      size: 26,
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Logo Struk Kasir',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.textDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildBadge(
                        label: badgeLabel,
                        backgroundColor: badgeBg,
                        textColor: badgeText,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 12,
                      color: SolluColors.textMuted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge({
    required String label,
    required Color backgroundColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildPrinterPreferencesCard(PrinterConfig selected) {
    return _buildCardContainer(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pengaturan Cetak',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: SolluColors.textDark,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Ukuran Kertas',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: SolluColors.textDark,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _buildOptionCard(
                    title: '58 mm',
                    subtitle:
                        'Kertas kecil (${PrinterPaperSize.mm58.maxCharsFor(selected.fontType)} karakter/baris)',
                    isSelected: selected.paperSize == PrinterPaperSize.mm58,
                    onTap: () {
                      ref
                          .read(selectedPrinterProvider.notifier)
                          .updatePaperSize(PrinterPaperSize.mm58);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildOptionCard(
                    title: '80 mm',
                    subtitle:
                        'Kertas lebar (${PrinterPaperSize.mm80.maxCharsFor(selected.fontType)} karakter/baris)',
                    isSelected: selected.paperSize == PrinterPaperSize.mm80,
                    onTap: () {
                      ref
                          .read(selectedPrinterProvider.notifier)
                          .updatePaperSize(PrinterPaperSize.mm80);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 4),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Cetak Struk Otomatis',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Langsung cetak struk setelah pembayaran selesai',
                style: TextStyle(fontSize: 12, color: SolluColors.textMuted),
              ),
              value: ref.watch(outletSettingsServiceProvider).getAutoPrint(),
              activeTrackColor: SolluColors.primary,
              onChanged: (val) {
                ref.read(selectedPrinterProvider.notifier).updateAutoPrint(val);
                setState(() {});
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Potong Kertas Otomatis',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Otomatis memotong kertas jika didukung oleh printer',
                style: TextStyle(fontSize: 12, color: SolluColors.textMuted),
              ),
              value: selected.autoCut,
              activeTrackColor: SolluColors.primary,
              onChanged: (val) {
                ref.read(selectedPrinterProvider.notifier).updateAutoCut(val);
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Buka Laci Kasir Otomatis',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Buka laci uang secara otomatis saat mencetak struk',
                style: TextStyle(fontSize: 12, color: SolluColors.textMuted),
              ),
              value: selected.openCashDrawer,
              activeTrackColor: SolluColors.primary,
              onChanged: (val) {
                ref
                    .read(selectedPrinterProvider.notifier)
                    .updateCashDrawer(val);
              },
            ),
            const Divider(height: 1),
            const SizedBox(height: 8),
            InkWell(
              onTap: () {
                setState(() => _showAdvancedSettings = !_showAdvancedSettings);
              },
              borderRadius: BorderRadius.circular(12),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: SolluColors.textMuted,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Pengaturan Lanjutan',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: SolluColors.textDark,
                          ),
                        ),
                      ),
                      Icon(
                        _showAdvancedSettings
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: SolluColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_showAdvancedSettings) ...[
              const SizedBox(height: 12),
              const Text(
                'Ukuran Teks Struk',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: SolluColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildOptionCard(
                      title: 'Teks Normal',
                      subtitle:
                          'Standar, jelas dibaca (${selected.paperSize.maxCharsFor(PrinterFontType.fontA)} karakter)',
                      isSelected: selected.fontType == PrinterFontType.fontA,
                      onTap: () {
                        ref
                            .read(selectedPrinterProvider.notifier)
                            .updateFontType(PrinterFontType.fontA);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildOptionCard(
                      title: 'Teks Ringkas',
                      subtitle:
                          'Lebih padat & hemat kertas (${selected.paperSize.maxCharsFor(PrinterFontType.fontB)} karakter)',
                      isSelected: selected.fontType == PrinterFontType.fontB,
                      onTap: () {
                        ref
                            .read(selectedPrinterProvider.notifier)
                            .updateFontType(PrinterFontType.fontB);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Kualitas Cetak Logo',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: SolluColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildOptionCard(
                      title: 'Kualitas Tinggi',
                      subtitle: 'Tajam, disarankan untuk printer modern',
                      isSelected: selected.imageMode == PrinterImageMode.raster,
                      onTap: () {
                        ref
                            .read(selectedPrinterProvider.notifier)
                            .updateImageMode(PrinterImageMode.raster);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildOptionCard(
                      title: 'Mode Kompatibel',
                      subtitle: 'Gunakan jika logo gagal tercetak di printer lama',
                      isSelected:
                          selected.imageMode == PrinterImageMode.bitImageColumn,
                      onTap: () {
                        ref
                            .read(selectedPrinterProvider.notifier)
                            .updateImageMode(PrinterImageMode.bitImageColumn);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildFeedLinesControl(selected),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFeedLinesControl(PrinterConfig selected) {
    final feedLines = selected.feedLines.clamp(0, 10);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SolluColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SolluColors.neutral),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Spasi Akhir Struk',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: SolluColors.textDark,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Jumlah baris kosong sebelum kertas disobek atau dipotong',
                  style: TextStyle(fontSize: 11, color: SolluColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton.outlined(
                tooltip: 'Kurangi Spasi',
                onPressed: feedLines > 0
                    ? () => ref
                        .read(selectedPrinterProvider.notifier)
                        .updateFeedLines(feedLines - 1)
                    : null,
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: EdgeInsets.zero,
                  side: const BorderSide(color: SolluColors.neutral),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.remove, size: 18),
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 70),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  '$feedLines baris',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.primary,
                  ),
                ),
              ),
              IconButton.outlined(
                tooltip: 'Tambah Spasi',
                onPressed: feedLines < 10
                    ? () => ref
                        .read(selectedPrinterProvider.notifier)
                        .updateFeedLines(feedLines + 1)
                    : null,
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: EdgeInsets.zero,
                  side: const BorderSide(color: SolluColors.neutral),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.add, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOptionCard({
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 68),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? SolluColors.primary.withValues(alpha: 0.06)
              : SolluColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? SolluColors.primary : SolluColors.neutral,
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color:
                          isSelected ? SolluColors.primary : SolluColors.textDark,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  isSelected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  size: 18,
                  color:
                      isSelected ? SolluColors.primary : SolluColors.textMuted,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 11, color: SolluColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrinterSelectorCard({
    required AsyncValue<List<DiscoveredPrinterInfo>> availablePrintersAsync,
    required PrinterConfig? selectedPrinter,
    required bool isDesktop,
  }) {
    return _buildCardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih & Hubungkan Printer',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isDesktop
                      ? 'Pilih printer yang terpasang di komputer atau hubungkan lewat jaringan.'
                      : 'Pilih printer Bluetooth yang sudah dipasangkan atau hubungkan lewat jaringan.',
                  style: const TextStyle(
                    fontSize: 12,
                    color: SolluColors.textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  height: 48,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: SolluColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: SolluColors.neutral),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildSegmentTab(
                          label: isDesktop
                              ? 'Printer Kabel / USB'
                              : 'Printer Bluetooth',
                          isSelected: _selectedTabIndex == 0,
                          onTap: () => setState(() => _selectedTabIndex = 0),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _buildSegmentTab(
                          label: 'Printer Jaringan',
                          isSelected: _selectedTabIndex == 1,
                          onTap: () => setState(() => _selectedTabIndex = 1),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_selectedTabIndex == 0)
            _buildLocalPrintersTab(
              availablePrintersAsync,
              selectedPrinter,
              isDesktop,
            )
          else
            _buildNetworkPrinterTab(selectedPrinter),
        ],
      ),
    );
  }

  Widget _buildSegmentTab({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? SolluColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : SolluColors.textDark,
          ),
        ),
      ),
    );
  }

  Widget _buildLocalPrintersTab(
    AsyncValue<List<DiscoveredPrinterInfo>> availablePrintersAsync,
    PrinterConfig? selected,
    bool isDesktop,
  ) {
    return availablePrintersAsync.when(
      data: (devices) {
        if (devices.isEmpty) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isDesktop ? Icons.print_disabled : Icons.bluetooth_searching,
                    size: 42,
                    color: SolluColors.textMuted.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isDesktop
                        ? 'Belum ada printer terdeteksi'
                        : 'Belum ada printer Bluetooth',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: SolluColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isDesktop
                        ? 'Pastikan kabel printer terpasang dan driver printer sudah terinstal di perangkat ini.'
                        : 'Pastikan Bluetooth aktif dan printer sudah dipasangkan (pair) melalui pengaturan perangkat.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: SolluColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      ref.read(availablePrintersProvider.notifier).refresh();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SolluColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(140, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Cari Ulang'),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          itemCount: devices.length,
          separatorBuilder: (context, index) => const Divider(height: 16),
          itemBuilder: (context, index) {
            final dev = devices[index];
            final isCurrentSelected = selected?.address == dev.address;

            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isCurrentSelected
                      ? SolluColors.primary.withValues(alpha: 0.1)
                      : SolluColors.background,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  dev.connectionType == PrinterConnectionType.bluetooth
                      ? Icons.bluetooth
                      : Icons.print,
                  color: isCurrentSelected
                      ? SolluColors.primary
                      : SolluColors.textMuted,
                ),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      dev.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isCurrentSelected
                            ? SolluColors.primary
                            : SolluColors.textDark,
                      ),
                    ),
                  ),
                  if (dev.isDefault)
                    Container(
                      margin: const EdgeInsets.only(left: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Utama',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.brown,
                        ),
                      ),
                    ),
                ],
              ),
              subtitle: Text(
                dev.address,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: SolluColors.textMuted,
                ),
              ),
              trailing: isCurrentSelected
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: SolluColors.success.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check, size: 14, color: SolluColors.success),
                          SizedBox(width: 4),
                          Text(
                            'Terhubung',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: SolluColors.success,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ElevatedButton(
                      onPressed: () {
                        final newConfig = PrinterConfig(
                          name: dev.name,
                          address: dev.address,
                          connectionType: dev.connectionType,
                          paperSize: selected?.paperSize ??
                              (isDesktop
                                  ? PrinterPaperSize.mm80
                                  : PrinterPaperSize.mm58),
                          autoCut: selected?.autoCut ?? false,
                          openCashDrawer: selected?.openCashDrawer ?? false,
                          feedLines: selected?.feedLines ?? 3,
                          fontType: selected?.fontType ?? PrinterFontType.fontA,
                          imageMode:
                              selected?.imageMode ?? PrinterImageMode.raster,
                        );
                        ref
                            .read(selectedPrinterProvider.notifier)
                            .savePrinter(newConfig);

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Printer ${dev.name} terhubung.'),
                            backgroundColor: SolluColors.success,
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SolluColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        minimumSize: const Size(76, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Pilih'),
                    ),
            );
          },
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            'Gagal memuat daftar printer. Silakan coba lagi.',
            style: const TextStyle(color: SolluColors.danger),
          ),
        ),
      ),
    );
  }

  Widget _buildNetworkPrinterTab(PrinterConfig? selected) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _netNameController,
            decoration: InputDecoration(
              labelText: 'Nama Printer',
              hintText: 'Contoh: Printer Kasir atau Printer Dapur',
              prefixIcon: const Icon(Icons.badge_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _netIpController,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: 'Alamat IP Printer',
                    hintText: 'Contoh: 192.168.1.200',
                    prefixIcon: const Icon(Icons.wifi),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _netPortController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Port',
                    hintText: '9100',
                    helperText: 'Standar: 9100',
                    prefixIcon: const Icon(Icons.numbers),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Text(
                'Ukuran Kertas:',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(width: 10),
              ChoiceChip(
                label: const Text('58 mm'),
                selected: _netPaperSize == PrinterPaperSize.mm58,
                onSelected: (val) {
                  if (val) setState(() => _netPaperSize = PrinterPaperSize.mm58);
                },
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('80 mm'),
                selected: _netPaperSize == PrinterPaperSize.mm80,
                onSelected: (val) {
                  if (val) setState(() => _netPaperSize = PrinterPaperSize.mm80);
                },
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isTesting
                      ? null
                      : () {
                          final ip = _netIpController.text.trim();
                          final port =
                              int.tryParse(_netPortController.text.trim()) ??
                                  9100;
                          if (ip.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Alamat IP printer wajib diisi.'),
                                backgroundColor: SolluColors.danger,
                              ),
                            );
                            return;
                          }
                          final tempConfig = PrinterConfig(
                            name: _netNameController.text.trim().isNotEmpty
                                ? _netNameController.text.trim()
                                : 'Printer Jaringan',
                            address: '$ip:$port',
                            ipAddress: ip,
                            port: port,
                            connectionType: PrinterConnectionType.network,
                            paperSize: _netPaperSize,
                            autoCut: selected?.autoCut ?? false,
                            openCashDrawer: selected?.openCashDrawer ?? false,
                            feedLines: selected?.feedLines ?? 3,
                            fontType:
                                selected?.fontType ?? PrinterFontType.fontA,
                            imageMode:
                                selected?.imageMode ?? PrinterImageMode.raster,
                          );
                          _handleTestPrint(tempConfig);
                        },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SolluColors.primary,
                    side: const BorderSide(color: SolluColors.primary),
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.wifi_tethering, size: 18),
                  label: const Text('Uji Koneksi'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    final ip = _netIpController.text.trim();
                    final port =
                        int.tryParse(_netPortController.text.trim()) ?? 9100;
                    if (ip.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Alamat IP printer wajib diisi.'),
                          backgroundColor: SolluColors.danger,
                        ),
                      );
                      return;
                    }
                    final config = PrinterConfig(
                      name: _netNameController.text.trim().isNotEmpty
                          ? _netNameController.text.trim()
                          : 'Printer Jaringan',
                      address: '$ip:$port',
                      ipAddress: ip,
                      port: port,
                      connectionType: PrinterConnectionType.network,
                      paperSize: _netPaperSize,
                      autoCut: selected?.autoCut ?? false,
                      openCashDrawer: selected?.openCashDrawer ?? false,
                      feedLines: selected?.feedLines ?? 3,
                      fontType: selected?.fontType ?? PrinterFontType.fontA,
                      imageMode:
                          selected?.imageMode ?? PrinterImageMode.raster,
                    );
                    ref
                        .read(selectedPrinterProvider.notifier)
                        .savePrinter(config);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            Text('Printer jaringan ($ip:$port) berhasil disimpan.'),
                        backgroundColor: SolluColors.success,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SolluColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.save, size: 18),
                  label: const Text('Simpan & Gunakan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
