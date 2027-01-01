import 'package:material_ui/material_ui.dart';

/// Reusable numeric PIN entry pad used in both app lock screen and PIN setup dialog.
class PinPad extends StatelessWidget {
  const PinPad({
    super.key,
    required this.enteredLength,
    required this.maxLength,
    required this.onDigit,
    required this.onBackspace,
    this.errorText,
    this.onBiometricTap,
  });

  final int enteredLength;
  final int maxLength;
  final void Function(String digit) onDigit;
  final VoidCallback onBackspace;
  final String? errorText;
  final VoidCallback? onBiometricTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(maxLength, (i) {
            final filled = i < enteredLength;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              margin: const EdgeInsets.symmetric(horizontal: 8),
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: filled ? scheme.primary : Colors.transparent,
                border: Border.all(
                  color: errorText != null
                      ? scheme.error
                      : (filled ? scheme.primary : scheme.outline),
                  width: 1.8,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 22,
          child: errorText != null
              ? Text(
                  errorText!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 16),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              for (final row in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final digit in row)
                        _PinKey(
                          label: digit,
                          onTap: () => onDigit(digit),
                        ),
                    ],
                  ),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 72,
                    height: 64,
                    child: onBiometricTap != null
                        ? IconButton(
                            onPressed: onBiometricTap,
                            tooltip: 'اثر انگشت',
                            icon: Icon(
                              Icons.fingerprint_rounded,
                              size: 32,
                              color: scheme.primary,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(width: 12),
                  _PinKey(label: '0', onTap: () => onDigit('0')),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 72,
                    height: 64,
                    child: IconButton(
                      onPressed: onBackspace,
                      tooltip: 'پاک کردن',
                      icon: const Icon(Icons.backspace_outlined),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PinKey extends StatelessWidget {
  const _PinKey({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Material(
        color: scheme.surfaceContainerLow,
        shape: CircleBorder(side: BorderSide(color: scheme.outlineVariant)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 68,
            height: 64,
            child: Center(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      fontFamily: 'JetBrainsMono',
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Modal dialog prompting the user to create a new 4-digit PIN.
Future<String?> showPinSetupDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => const _PinSetupDialog(),
  );
}

class _PinSetupDialog extends StatefulWidget {
  const _PinSetupDialog();

  @override
  State<_PinSetupDialog> createState() => _PinSetupDialogState();
}

class _PinSetupDialogState extends State<_PinSetupDialog> {
  String _first = '';
  String _current = '';
  bool _confirmStage = false;
  String? _error;

  void _onDigit(String digit) {
    if (_current.length >= 4) return;
    setState(() {
      _error = null;
      _current += digit;
    });
    if (_current.length == 4) {
      Future.delayed(const Duration(milliseconds: 120), () {
        if (!mounted) return;
        if (!_confirmStage) {
          setState(() {
            _first = _current;
            _current = '';
            _confirmStage = true;
          });
        } else if (_current == _first) {
          Navigator.of(context).pop(_current);
        } else {
          setState(() {
            _current = '';
            _first = '';
            _confirmStage = false;
            _error = 'رمزها یکسان نیستند، دوباره تلاش کنید';
          });
        }
      });
    }
  }

  void _onBackspace() {
    if (_current.isEmpty) return;
    setState(() {
      _current = _current.substring(0, _current.length - 1);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        _confirmStage ? 'تایید رمز ۴ رقمی' : 'تعیین رمز ۴ رقمی',
        textAlign: TextAlign.center,
      ),
      content: PinPad(
        enteredLength: _current.length,
        maxLength: 4,
        onDigit: _onDigit,
        onBackspace: _onBackspace,
        errorText: _error,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('انصراف'),
        ),
      ],
    );
  }
}
