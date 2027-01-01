import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:skillbox/ui/core/constants.dart';
import 'package:skillbox/ui/core/widgets/pin_pad_dialog.dart';
import 'package:skillbox/ui/features/lock/lock_controller.dart';

/// Full-screen Persian PIN & Biometric unlock screen.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _pin = '';
  String? _error;
  bool _triedAutoBio = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_triedAutoBio) {
      _triedAutoBio = true;
      final ctrl = context.read<LockController>();
      if (ctrl.isBiometricEnabled && ctrl.biometricAvailable) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) ctrl.unlockWithBiometrics();
        });
      }
    }
  }

  Future<void> _onDigit(String digit) async {
    if (_pin.length >= 4) return;
    setState(() {
      _error = null;
      _pin += digit;
    });
    if (_pin.length == 4) {
      final ctrl = context.read<LockController>();
      final ok = await ctrl.unlockWithPin(_pin);
      if (!ok && mounted) {
        setState(() {
          _pin = '';
          _error = 'رمز اشتباه است، دوباره تلاش کنید';
        });
      }
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<LockController>();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final pendingWidget = ctrl.pendingWidgetPromptId != null;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: AppConstants.gradientAt(0),
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Icon(Icons.lock_rounded, color: Colors.white, size: 32),
                ),
                const SizedBox(height: 18),
                Text(
                  AppConstants.appName,
                  style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  pendingWidget
                      ? 'برای کپی پرامپت از ویجت، ابتدا قفل را باز کنید'
                      : 'برای ادامه، رمز ۴ رقمی یا اثر انگشت را وارد کنید',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 32),
                PinPad(
                  enteredLength: _pin.length,
                  maxLength: 4,
                  errorText: _error,
                  onDigit: _onDigit,
                  onBackspace: _onBackspace,
                  onBiometricTap: (ctrl.isBiometricEnabled && ctrl.biometricAvailable)
                      ? () => ctrl.unlockWithBiometrics()
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
