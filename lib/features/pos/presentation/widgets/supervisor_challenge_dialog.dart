import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';
import 'package:sollu_pos_client/core/theme/sollu_colors.dart';
import 'package:sollu_pos_client/core/utils/pin_security_helper.dart';
import 'package:sollu_pos_client/core/utils/supervisor_auth_proof_helper.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/employee_provider.dart';

class SupervisorChallengeDialog extends ConsumerStatefulWidget {
  final String actionTitle;
  final String requiredPermission;
  final bool strictPermission;
  final String? excludeEmployeeId;
  final bool allowOwnerBypass;
  final String? proofAction;
  final String? proofEntityId;

  const SupervisorChallengeDialog({
    super.key,
    required this.actionTitle,
    required this.requiredPermission,
    this.strictPermission = false,
    this.excludeEmployeeId,
    this.allowOwnerBypass = true,
    this.proofAction,
    this.proofEntityId,
  });

  /// Helper statis untuk memanggil dialog otorisasi supervisi.
  /// Saat [proofAction] & [proofEntityId] diberikan, mengembalikan bukti HMAC-SHA256
  /// device-bound (tanpa plaintext PIN) agar aman disimpan di antrean outbox offline.
  static Future<
      ({
        bool authorized,
        String? supervisorId,
        String? supervisorName,
        String? pin,
        String? authorizedAt,
        String? authProof,
      })> authorize(
    BuildContext context, {
    required String actionTitle,
    required String requiredPermission,
    bool strictPermission = false,
    String? excludeEmployeeId,
    bool allowOwnerBypass = true,
    String? proofAction,
    String? proofEntityId,
  }) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (context) => SupervisorChallengeDialog(
        actionTitle: actionTitle,
        requiredPermission: requiredPermission,
        strictPermission: strictPermission,
        excludeEmployeeId: excludeEmployeeId,
        allowOwnerBypass: allowOwnerBypass,
        proofAction: proofAction,
        proofEntityId: proofEntityId,
      ),
    );

    if (result != null && result['authorized'] == true) {
      return (
        authorized: true,
        supervisorId: result['supervisorId'] as String?,
        supervisorName: result['supervisorName'] as String?,
        pin: result['pin'] as String?,
        authorizedAt: result['authorizedAt'] as String?,
        authProof: result['authProof'] as String?,
      );
    }

    return (
      authorized: false,
      supervisorId: null,
      supervisorName: null,
      pin: null,
      authorizedAt: null,
      authProof: null,
    );
  }

  @override
  ConsumerState<SupervisorChallengeDialog> createState() =>
      _SupervisorChallengeDialogState();
}

class _SupervisorChallengeDialogState
    extends ConsumerState<SupervisorChallengeDialog> {
  Employee? _selectedSupervisor;
  List<Employee> _eligibleSupervisors = [];
  int _selectedSupervisorIndex = 0;
  String _inputPin = '';
  String _errorMessage = '';
  bool _isVerifying = false;
  int _failedAttempts = 0;
  int _lockoutSeconds = 0;
  Timer? _lockoutTimer;

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    super.dispose();
  }

  void _startLockout() {
    setState(() {
      _lockoutSeconds = 30;
      _errorMessage = 'Terlalu banyak percobaan salah. Terkunci 30 detik.';
      _inputPin = '';
    });

    _lockoutTimer?.cancel();
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _lockoutSeconds--;
        if (_lockoutSeconds <= 0) {
          timer.cancel();
          _failedAttempts = 0;
          _errorMessage = '';
        } else {
          _errorMessage = 'Terlalu banyak percobaan salah. Terkunci $_lockoutSeconds detik.';
        }
      });
    });
  }

  void _onDigitPressed(String digit) {
    if (_lockoutSeconds > 0) return;
    if (_inputPin.length < 6) {
      setState(() {
        _inputPin += digit;
        _errorMessage = '';
      });
      if (_inputPin.length == 6) {
        _verifySupervisorPin();
      }
    }
  }

  void _onBackspacePressed() {
    if (_lockoutSeconds > 0) return;
    if (_inputPin.isNotEmpty) {
      setState(() {
        _inputPin = _inputPin.substring(0, _inputPin.length - 1);
        _errorMessage = '';
      });
    }
  }

  void _onClearPressed() {
    if (_lockoutSeconds > 0) return;
    setState(() {
      _inputPin = '';
      _errorMessage = '';
    });
  }

  bool _isAuthorizedSupervisor(Employee emp) {
    final isRoot = emp.isRootUser || emp.role == 'Akun Utama';
    final isOwner =
        isRoot || (emp.isOwner ?? false) || (emp.role ?? '').toLowerCase() == 'owner';

    // SoD guard: creator cannot approve their own document unless root or owner bypass allowed
    if (widget.excludeEmployeeId != null &&
        widget.excludeEmployeeId!.isNotEmpty &&
        emp.id == widget.excludeEmployeeId) {
      final canBypassSelf = isRoot || (widget.allowOwnerBypass && isOwner);
      if (!canBypassSelf) return false;
    }

    if (isRoot) return true;
    if (emp.permissions == null || emp.permissions!.isEmpty) return false;

    try {
      final decoded = jsonDecode(emp.permissions!);
      if (decoded is List) {
        final perms = decoded.map((e) => e.toString()).toList();
        if (perms.contains('*') || perms.contains('all')) return true;
        if (!widget.strictPermission) {
          if (perms.contains('transaction.validation_supervision')) return true;
          if (perms.contains('transaction.*')) return true;
        }
        if (perms.contains(widget.requiredPermission)) return true;
      }
    } catch (_) {}

    return false;
  }

  Future<void> _verifySupervisorPin() async {
    if (_selectedSupervisor == null || _lockoutSeconds > 0) return;
    setState(() => _isVerifying = true);

    try {
      final storedPin = _selectedSupervisor!.pin;
      final isMatch = PinSecurityHelper.verifyPin(_inputPin, storedPin);

      if (isMatch && mounted) {
        String? authorizedAt;
        String? authProof;
        final hasProofTarget =
            widget.proofAction != null &&
            widget.proofAction!.isNotEmpty &&
            widget.proofEntityId != null &&
            widget.proofEntityId!.isNotEmpty;

        if (hasProofTarget) {
          final secureStorage = SecureStorageService();
          final sig = await secureStorage.getHardwareSignature();
          final outletDeviceId = await secureStorage.getOutletDeviceId();
          if (sig != null &&
              sig.isNotEmpty &&
              outletDeviceId != null &&
              outletDeviceId.isNotEmpty) {
            final proofObj = SupervisorAuthProofHelper.create(
              hardwareSignature: sig,
              outletDeviceId: outletDeviceId,
              action: widget.proofAction!,
              entityId: widget.proofEntityId!,
              supervisorId: _selectedSupervisor!.id,
              supervisorName: _selectedSupervisor!.name,
            );
            authorizedAt = proofObj.authorizedAtIso;
            authProof = proofObj.authProof;
          }
        }

        if (!mounted) return;
        Navigator.of(context).pop({
          'authorized': true,
          'supervisorId': _selectedSupervisor!.id,
          'supervisorName': _selectedSupervisor!.name,
          // Never return plaintext PIN when a device-bound HMAC proof is generated.
          'pin': hasProofTarget && authProof != null ? null : _inputPin,
          'authorizedAt': authorizedAt,
          'authProof': authProof,
        });
      } else if (mounted) {
        _failedAttempts++;
        if (_failedAttempts >= 3) {
          _isVerifying = false;
          _startLockout();
        } else {
          setState(() {
            _errorMessage =
                'PIN salah atau staf tidak memiliki hak otorisasi supervisi!';
            _inputPin = '';
            _isVerifying = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Terjadi kesalahan verifikasi: $e';
          _inputPin = '';
          _isVerifying = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final employeesAsync = ref.watch(employeeListProvider);
    employeesAsync.whenData((employees) {
      final eligible = employees.where(_isAuthorizedSupervisor).toList();
      _eligibleSupervisors = eligible;
      // Single supervisor: auto-select to go straight to PIN entry
      if (_selectedSupervisor == null && eligible.length == 1) {
        _selectedSupervisor = eligible.first;
      }
      if (_selectedSupervisorIndex >= eligible.length && eligible.isNotEmpty) {
        _selectedSupervisorIndex = eligible.length - 1;
      }
    });

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyDownEvent) return KeyEventResult.ignored;
        final key = event.logicalKey;

        // Step 1: Supervisor Selection mode
        if (_selectedSupervisor == null) {
          if (key == LogicalKeyboardKey.escape) {
            Navigator.of(context).pop();
            return KeyEventResult.handled;
          }

          if (key == LogicalKeyboardKey.arrowDown) {
            if (_eligibleSupervisors.isNotEmpty) {
              setState(() {
                _selectedSupervisorIndex =
                    (_selectedSupervisorIndex + 1) % _eligibleSupervisors.length;
              });
            }
            return KeyEventResult.handled;
          }

          if (key == LogicalKeyboardKey.arrowUp) {
            if (_eligibleSupervisors.isNotEmpty) {
              setState(() {
                _selectedSupervisorIndex =
                    (_selectedSupervisorIndex - 1 + _eligibleSupervisors.length) %
                        _eligibleSupervisors.length;
              });
            }
            return KeyEventResult.handled;
          }

          if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
            if (_eligibleSupervisors.isNotEmpty &&
                _selectedSupervisorIndex < _eligibleSupervisors.length) {
              setState(() {
                _selectedSupervisor = _eligibleSupervisors[_selectedSupervisorIndex];
                _inputPin = '';
                _errorMessage = '';
              });
            }
            return KeyEventResult.handled;
          }

          return KeyEventResult.ignored;
        }

        // Step 2: PIN Verification mode
        if (key == LogicalKeyboardKey.escape) {
          if (_eligibleSupervisors.length > 1) {
            setState(() {
              _selectedSupervisor = null;
              _inputPin = '';
              _errorMessage = '';
            });
          } else {
            Navigator.of(context).pop();
          }
          return KeyEventResult.handled;
        }

        if (key == LogicalKeyboardKey.backspace || key == LogicalKeyboardKey.delete) {
          _onBackspacePressed();
          return KeyEventResult.handled;
        }

        if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
          if (_inputPin.length == 6) {
            _verifySupervisorPin();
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

        return KeyEventResult.ignored;
      },
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: SolluColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SolluColors.neutral, width: 1.5),
            ),
            child: SingleChildScrollView(
              child: _selectedSupervisor == null
                  ? _buildSupervisorSelection()
                  : _buildPinVerification(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSupervisorSelection() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: SolluColors.warning.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.security,
                      color: SolluColors.warning,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pilih Supervisor',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        Text(
                          'Otorisasi Diperlukan',
                          style: TextStyle(
                            fontSize: 11,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              icon: const Icon(Icons.close, color: SolluColors.textMuted, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(
            color: SolluColors.background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: SolluColors.neutral),
          ),
          child: Text(
            'Aksi: ${widget.actionTitle}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: SolluColors.textDark,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Pilih supervisor yang menyetujui:',
          style: TextStyle(
            fontSize: 12,
            color: SolluColors.textMuted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 220),
          child: _eligibleSupervisors.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'Tidak ada staf supervisor yang terdaftar di outlet.',
                      style: TextStyle(color: SolluColors.danger, fontSize: 13),
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: _eligibleSupervisors.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final spv = _eligibleSupervisors[index];
                    final isHighlighted = index == _selectedSupervisorIndex;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _selectedSupervisorIndex = index;
                          _selectedSupervisor = spv;
                          _inputPin = '';
                          _errorMessage = '';
                        });
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isHighlighted
                              ? SolluColors.primary.withValues(alpha: 0.1)
                              : SolluColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isHighlighted
                                ? SolluColors.primary
                                : SolluColors.neutral,
                            width: isHighlighted ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: SolluColors.primary,
                              child: Text(
                                spv.name.isNotEmpty ? spv.name[0].toUpperCase() : 'S',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    spv.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: isHighlighted ? SolluColors.primary : SolluColors.textDark,
                                    ),
                                  ),
                                  Text(
                                    spv.role ?? 'Supervisor',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: SolluColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isHighlighted)
                              const Icon(
                                Icons.arrow_forward,
                                size: 18,
                                color: SolluColors.primary,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: SolluColors.neutral),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Batal (Esc)',
                  style: TextStyle(
                    color: SolluColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: SolluColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                onPressed: _eligibleSupervisors.isNotEmpty
                    ? () {
                        setState(() {
                          _selectedSupervisor = _eligibleSupervisors[_selectedSupervisorIndex];
                          _inputPin = '';
                          _errorMessage = '';
                        });
                      }
                    : null,
                child: const Text('Lanjut (Enter)'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPinVerification() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: SolluColors.warning.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.verified_user_outlined,
                      color: SolluColors.warning,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Otorisasi Supervisi',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: SolluColors.textDark,
                          ),
                        ),
                        Text(
                          'Masukkan PIN 6-Digit',
                          style: TextStyle(
                            fontSize: 11,
                            color: SolluColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              icon: const Icon(Icons.close, color: SolluColors.textMuted, size: 20),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
          decoration: BoxDecoration(
            color: SolluColors.background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: SolluColors.neutral),
          ),
          child: Text(
            'Aksi: ${widget.actionTitle}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: SolluColors.textDark,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        if (_selectedSupervisor != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: SolluColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SolluColors.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: SolluColors.primary,
                  child: Text(
                    _selectedSupervisor!.name.isNotEmpty
                        ? _selectedSupervisor!.name[0].toUpperCase()
                        : 'S',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedSupervisor!.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: SolluColors.textDark,
                        ),
                      ),
                      Text(
                        _selectedSupervisor!.role ?? 'Supervisor',
                        style: const TextStyle(
                          fontSize: 11,
                          color: SolluColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_eligibleSupervisors.length > 1)
                  InkWell(
                    onTap: () {
                      setState(() {
                        _selectedSupervisor = null;
                        _inputPin = '';
                        _errorMessage = '';
                      });
                    },
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: SolluColors.neutral),
                      ),
                      child: const Text(
                        'Ganti (Esc)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: SolluColors.primary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        // PIN Dots Display
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(6, (index) {
            final filled = index < _inputPin.length;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? SolluColors.primary : Colors.transparent,
                border: Border.all(
                  color: filled
                      ? SolluColors.primary
                      : SolluColors.neutralDark,
                  width: 2,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        if (_errorMessage.isNotEmpty)
          Text(
            _errorMessage,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: SolluColors.danger,
            ),
            textAlign: TextAlign.center,
          ),
        if (_isVerifying)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        const SizedBox(height: 20),
        // Virtual Numpad
        _buildNumpad(),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: SolluColors.neutral),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onPressed: () {
              if (_eligibleSupervisors.length > 1) {
                setState(() {
                  _selectedSupervisor = null;
                  _inputPin = '';
                  _errorMessage = '';
                });
              } else {
                Navigator.of(context).pop();
              }
            },
            child: Text(
              _eligibleSupervisors.length > 1 ? 'Kembali ke Pilih Supervisor (Esc)' : 'Batal (Esc)',
              style: const TextStyle(
                color: SolluColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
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
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _onDigitPressed(digit),
          child: Container(
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SolluColors.neutral, width: 1.2),
            ),
            child: Text(
              digit,
              style: const TextStyle(
                fontSize: 20,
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
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: Container(
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: SolluColors.neutral, width: 1.2),
            ),
            child: Icon(icon, color: SolluColors.neutralDark, size: 22),
          ),
        ),
      ),
    );
  }
}
