import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/sync/services/pos_audit_event_service.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/pin_security_helper.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/auth_provider.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/employee_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';

class EmployeeLoginDialog extends ConsumerStatefulWidget {
  final String? preselectedEmployeeId;

  const EmployeeLoginDialog({
    super.key,
    this.preselectedEmployeeId,
  });

  static Future<bool?> show(
    BuildContext context, {
    String? preselectedEmployeeId,
    bool barrierDismissible = true,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (context) => EmployeeLoginDialog(
        preselectedEmployeeId: preselectedEmployeeId,
      ),
    );
  }

  @override
  ConsumerState<EmployeeLoginDialog> createState() => _EmployeeLoginDialogState();
}

class _EmployeeLoginDialogState extends ConsumerState<EmployeeLoginDialog> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  Employee? _selectedEmployee;
  bool _didApplyPreselection = false;
  String _searchQuery = '';
  int _selectedEmployeeIndex = 0;
  String _inputPin = '';
  String _errorMessage = '';
  bool _isSyncing = false;
  final PinAttemptLimiter _pinLimiter = PinAttemptLimiter();
  Timer? _lockoutTimer;

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  bool _hasPin(Employee emp) => emp.pin != null && emp.pin!.trim().isNotEmpty;

  void _startLockoutTicker() {
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final remaining = _pinLimiter.remainingLockoutSeconds;
      if (remaining <= 0) {
        timer.cancel();
        setState(() {
          _errorMessage = '';
        });
      } else {
        setState(() {
          _errorMessage =
              'Terlalu banyak percobaan PIN gagal. Coba lagi dalam $remaining detik.';
        });
      }
    });
  }

  void _onDigitPressed(String digit) {
    if (_pinLimiter.isLocked) {
      setState(() {
        _errorMessage =
            'Terlalu banyak percobaan PIN gagal. Coba lagi dalam ${_pinLimiter.remainingLockoutSeconds} detik.';
      });
      return;
    }
    if (_inputPin.length < 6) {
      setState(() {
        _inputPin += digit;
        _errorMessage = '';
      });
      if (_inputPin.length == 6) {
        _verifyPin(_inputPin);
      }
    }
  }

  void _onBackspacePressed() {
    if (_inputPin.isNotEmpty) {
      setState(() {
        _inputPin = _inputPin.substring(0, _inputPin.length - 1);
        _errorMessage = '';
      });
    }
  }

  void _onClearPressed() {
    setState(() {
      _inputPin = '';
      _errorMessage = '';
    });
  }

  void _verifyPin(String inputPin) {
    if (_pinLimiter.isLocked) {
      setState(() {
        _errorMessage =
            'Terlalu banyak percobaan PIN gagal. Coba lagi dalam ${_pinLimiter.remainingLockoutSeconds} detik.';
        _inputPin = '';
      });
      return;
    }

    final storedPin = _selectedEmployee?.pin;
    if (_selectedEmployee != null &&
        PinSecurityHelper.verifyPin(inputPin, storedPin)) {
      _pinLimiter.reset();
      // PIN Valid
      List<String> perms = [];
      if (_selectedEmployee!.permissions != null) {
        try {
          final decoded = jsonDecode(_selectedEmployee!.permissions!);
          if (decoded is List) {
            perms = decoded.map((e) => e.toString()).toList();
          }
        } catch (_) {}
      }

      final isRoot = _selectedEmployee!.isRootUser || _selectedEmployee!.role == 'Akun Utama';
      final roleLabel = isRoot ? 'Akun Utama' : (_selectedEmployee!.role ?? 'Kasir');

      final previousEmployee = ref.read(activeEmployeeProvider);
      final mapEmployee = {
        'id': _selectedEmployee!.id,
        'name': _selectedEmployee!.name,
        'role': roleLabel,
        'is_root_user': isRoot,
        'is_owner': (_selectedEmployee!.isOwner ?? false) || isRoot,
        'permissions': perms,
      };
      ref.read(activeEmployeeProvider.notifier).login(mapEmployee);

      // Catat jejak audit perpindahan kasir saat berganti dari akun lain
      final prevId = previousEmployee?['id']?.toString();
      if (prevId != _selectedEmployee!.id) {
        final activeShift = ref.read(activeShiftProvider).asData?.value;
        unawaited(
          ref.read(posAuditEventServiceProvider).logCashierSwitched(
                fromUserId: prevId,
                fromUserName: previousEmployee?['name']?.toString(),
                toUserId: _selectedEmployee!.id,
                toUserName: _selectedEmployee!.name,
                shiftId: activeShift?.id,
              ),
        );
      }

      Navigator.of(context).pop(true);
    } else {
      // PIN Salah
      final locked = _pinLimiter.recordFailure();
      if (locked) {
        _startLockoutTicker();
        unawaited(
          ref.read(posAuditEventServiceProvider).logPinLockout(
                targetUserId: _selectedEmployee?.id,
                targetUserName: _selectedEmployee?.name,
                attempts: 5,
              ),
        );
      }
      setState(() {
        _errorMessage = locked
            ? 'Terlalu banyak percobaan PIN gagal. Coba lagi dalam ${_pinLimiter.remainingLockoutSeconds} detik.'
            : 'PIN tidak valid!';
        _inputPin = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final employeesAsync = ref.watch(employeeListProvider);
    final employees = employeesAsync.asData?.value ?? [];
    if (!_didApplyPreselection &&
        widget.preselectedEmployeeId != null &&
        employees.isNotEmpty) {
      _didApplyPreselection = true;
      for (final emp in employees) {
        if (emp.id == widget.preselectedEmployeeId) {
          _selectedEmployee = emp;
          break;
        }
      }
    }
    final filtered = employees.where((emp) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return emp.name.toLowerCase().contains(q) || (emp.role != null && emp.role!.toLowerCase().contains(q));
    }).toList();

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;

        // Escape key handling
        if (key == LogicalKeyboardKey.escape) {
          if (_selectedEmployee != null) {
            setState(() {
              _selectedEmployee = null;
              _inputPin = '';
              _errorMessage = '';
            });
            return KeyEventResult.handled;
          } else {
            Navigator.of(context).pop();
            return KeyEventResult.handled;
          }
        }

        // When in Employee Selection mode
        if (_selectedEmployee == null) {
          if (key == LogicalKeyboardKey.arrowDown) {
            if (filtered.isNotEmpty) {
              setState(() {
                _selectedEmployeeIndex = (_selectedEmployeeIndex + 1).clamp(0, filtered.length - 1);
              });
            }
            return KeyEventResult.handled;
          }

          if (key == LogicalKeyboardKey.arrowUp) {
            if (filtered.isNotEmpty) {
              setState(() {
                _selectedEmployeeIndex = (_selectedEmployeeIndex - 1).clamp(0, filtered.length - 1);
              });
            }
            return KeyEventResult.handled;
          }

          if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
            if (filtered.isNotEmpty && _selectedEmployeeIndex < filtered.length) {
              final selected = filtered[_selectedEmployeeIndex];
              if (_hasPin(selected)) {
                setState(() {
                  _selectedEmployee = selected;
                  _inputPin = '';
                  _errorMessage = '';
                });
              }
            }
            return KeyEventResult.handled;
          }
        } else {
          // When in PIN entry mode
          if (key == LogicalKeyboardKey.backspace || key == LogicalKeyboardKey.delete) {
            _onBackspacePressed();
            return KeyEventResult.handled;
          }

          if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
            if (_inputPin.length == 6) {
              _verifyPin(_inputPin);
            }
            return KeyEventResult.handled;
          }

          final digitMap = {
            LogicalKeyboardKey.digit0: '0',
            LogicalKeyboardKey.numpad0: '0',
            LogicalKeyboardKey.digit1: '1',
            LogicalKeyboardKey.numpad1: '1',
            LogicalKeyboardKey.digit2: '2',
            LogicalKeyboardKey.numpad2: '2',
            LogicalKeyboardKey.digit3: '3',
            LogicalKeyboardKey.numpad3: '3',
            LogicalKeyboardKey.digit4: '4',
            LogicalKeyboardKey.numpad4: '4',
            LogicalKeyboardKey.digit5: '5',
            LogicalKeyboardKey.numpad5: '5',
            LogicalKeyboardKey.digit6: '6',
            LogicalKeyboardKey.numpad6: '6',
            LogicalKeyboardKey.digit7: '7',
            LogicalKeyboardKey.numpad7: '7',
            LogicalKeyboardKey.digit8: '8',
            LogicalKeyboardKey.numpad8: '8',
            LogicalKeyboardKey.digit9: '9',
            LogicalKeyboardKey.numpad9: '9',
          };

          if (digitMap.containsKey(key)) {
            _onDigitPressed(digitMap[key]!);
            return KeyEventResult.handled;
          }
        }

        return KeyEventResult.ignored;
      },
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: _selectedEmployee == null
                ? _buildEmployeeSelection(filtered, employeesAsync.isLoading)
                : _buildPinVerification(),
          ),
        ),
      ),
    );
  }

  Widget _buildEmployeeSelection(List<Employee> filtered, bool isLoading) {
    if (_selectedEmployeeIndex >= filtered.length && filtered.isNotEmpty) {
      _selectedEmployeeIndex = filtered.length - 1;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Pilih Karyawan',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: SolluColors.textDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isSyncing
                    ? null
                    : () async {
                        setState(() => _isSyncing = true);
                        try {
                          await ref.read(employeeRepositoryProvider).syncEmployees();
                          ref.invalidate(employeeListProvider);
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Gagal memuat daftar karyawan. Periksa koneksi internet.',
                                ),
                              ),
                            );
                          }
                        } finally {
                          if (mounted) setState(() => _isSyncing = false);
                        }
                      },
                icon: _isSyncing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Segarkan'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            controller: _searchController,
            autofocus: true,
            onChanged: (val) {
              setState(() {
                _searchQuery = val.trim();
                _selectedEmployeeIndex = 0;
              });
            },
            decoration: InputDecoration(
              hintText: 'Cari nama atau jabatan karyawan...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 280,
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
                  ? Center(
                      child: Text(
                        _searchQuery.isNotEmpty
                            ? 'Tidak ada karyawan cocok dengan "$_searchQuery"'
                            : 'Belum ada data karyawan. Ketuk Segarkan untuk memuat ulang.',
                        style: const TextStyle(color: SolluColors.textMuted),
                      ),
                    )
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final emp = filtered[index];
                        final isRoot = emp.isRootUser || emp.role == 'Akun Utama';
                        final roleLabel = isRoot ? 'Akun Utama' : (emp.role ?? 'Kasir');
                        final hasPin = _hasPin(emp);
                        final isHighlighted = index == _selectedEmployeeIndex;

                        return Container(
                          color: isHighlighted ? SolluColors.primary.withValues(alpha: 0.08) : null,
                          child: Opacity(
                            opacity: hasPin ? 1.0 : 0.6,
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isRoot ? SolluColors.primary : SolluColors.primaryLight,
                                child: Text(
                                  emp.name.isNotEmpty ? emp.name[0].toUpperCase() : '?',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ),
                              title: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      emp.name,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isHighlighted && hasPin
                                            ? SolluColors.primary
                                            : SolluColors.textDark,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (isRoot) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: SolluColors.primary.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'Akun Utama',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: SolluColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              subtitle: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      roleLabel,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (!hasPin) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: SolluColors.warning.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Text(
                                        'Belum ada PIN',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: SolluColors.warning,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              trailing: isHighlighted && hasPin
                                  ? const Icon(Icons.arrow_forward_ios, size: 14, color: SolluColors.primary)
                                  : null,
                              onTap: hasPin
                                  ? () {
                                      setState(() {
                                        _selectedEmployee = emp;
                                        _inputPin = '';
                                        _errorMessage = '';
                                      });
                                    }
                                  : null,
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildPinVerification() {
    final emp = _selectedEmployee!;
    final isRoot = emp.isRootUser || emp.role == 'Akun Utama';
    final roleLabel = isRoot ? 'Akun Utama' : (emp.role ?? 'Kasir');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Kembali (Esc)',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: () {
                setState(() {
                  _selectedEmployee = null;
                  _inputPin = '';
                  _errorMessage = '';
                });
              },
            ),
            const Expanded(
              child: Text(
                'Masukkan PIN Kasir',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: SolluColors.textDark,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(width: 48),
          ],
        ),
        const SizedBox(height: 12),
        CircleAvatar(
          radius: 28,
          backgroundColor: isRoot ? SolluColors.primary : SolluColors.primaryLight,
          child: Text(
            emp.name.isNotEmpty ? emp.name[0].toUpperCase() : '?',
            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          emp.name,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: SolluColors.textDark),
        ),
        Text(
          roleLabel,
          style: const TextStyle(color: SolluColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 16),

        // 6-Dot PIN Indicator (Touch & Keyboard friendly, zero OS virtual keyboard)
        _buildPinDots(),

        if (_errorMessage.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            _errorMessage,
            style: const TextStyle(color: SolluColors.danger, fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],

        const SizedBox(height: 16),

        // On-Screen Touch Numpad (56dp height)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: _buildNumpad(),
        ),
      ],
    );
  }

  Widget _buildPinDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(6, (index) {
        final isFilled = index < _inputPin.length;
        final hasError = _errorMessage.isNotEmpty;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 6),
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: hasError
                ? SolluColors.danger
                : (isFilled ? SolluColors.primary : SolluColors.background),
            border: Border.all(
              color: hasError
                  ? SolluColors.danger
                  : (isFilled ? SolluColors.primary : SolluColors.neutral),
              width: 1.5,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildNumpad() {
    return Column(
      children: [
        Row(
          children: [
            _buildNumpadKey('1'),
            const SizedBox(width: 12),
            _buildNumpadKey('2'),
            const SizedBox(width: 12),
            _buildNumpadKey('3'),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _buildNumpadKey('4'),
            const SizedBox(width: 12),
            _buildNumpadKey('5'),
            const SizedBox(width: 12),
            _buildNumpadKey('6'),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _buildNumpadKey('7'),
            const SizedBox(width: 12),
            _buildNumpadKey('8'),
            const SizedBox(width: 12),
            _buildNumpadKey('9'),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _buildActionKey(
              icon: Icons.clear_all,
              label: 'C',
              onPressed: _onClearPressed,
            ),
            const SizedBox(width: 12),
            _buildNumpadKey('0'),
            const SizedBox(width: 12),
            _buildActionKey(
              icon: Icons.backspace_outlined,
              label: '⌫',
              onPressed: _onBackspacePressed,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildNumpadKey(String digit) {
    return Expanded(
      child: Material(
        color: SolluColors.background,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _onDigitPressed(digit),
          child: Container(
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SolluColors.neutral, width: 1.2),
            ),
            child: Text(
              digit,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: SolluColors.textDark,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionKey({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return Expanded(
      child: Material(
        color: SolluColors.background,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Container(
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SolluColors.neutral, width: 1.2),
            ),
            child: Icon(icon, color: SolluColors.neutralDark, size: 22),
          ),
        ),
      ),
    );
  }
}
