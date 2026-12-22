import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../vault/vault_passcode.dart';
import '../../widgets/widgets.dart';

/// Title, four dots and a number pad. Calls [onComplete] once 4 digits are typed,
/// then clears itself. [onFingerprint] adds a fingerprint key at the bottom left.
class PasscodePad extends StatefulWidget {
  const PasscodePad({
    super.key,
    required this.title,
    required this.onComplete,
    this.message,
    this.problem = false,
    this.dark = false,
    this.onFingerprint,
    this.enabled = true,
  });
  final String title;
  final String? message;

  /// Shows [message] as a warning.
  final bool problem;
  final bool dark;
  final bool enabled;
  final Future<void> Function(String code) onComplete;
  final VoidCallback? onFingerprint;

  @override
  State<PasscodePad> createState() => _PasscodePadState();
}

class _PasscodePadState extends State<PasscodePad> {
  String _code = '';
  bool _busy = false;

  Future<void> _key(String k) async {
    if (_busy || !widget.enabled) return;
    if (k == '⌫') {
      if (_code.isNotEmpty) setState(() => _code = _code.substring(0, _code.length - 1));
      return;
    }
    if (_code.length >= VaultPasscode.length) return;
    setState(() => _code += k);
    if (_code.length < VaultPasscode.length) return;
    _busy = true;
    try {
      await widget.onComplete(_code);
    } finally {
      _busy = false;
      if (mounted) setState(() => _code = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = widget.dark ? Colors.white : c.text;
    final soft = widget.dark ? Colors.white70 : c.subText;
    final keyBg = widget.dark ? const Color(0xFF1C2544) : c.raised;
    final warn = widget.dark ? kYellow : kDangerText;

    Widget keyButton(String k) {
      final isFinger = k == 'finger';
      if (k.isEmpty || (isFinger && widget.onFingerprint == null)) return const SizedBox.shrink();
      return Semantics(
        button: true,
        label: k == '⌫' ? 'Delete' : isFinger ? 'Use fingerprint' : k,
        child: Material(
          color: keyBg,
          borderRadius: BorderRadius.circular(kRadiusCard),
          child: InkWell(
            borderRadius: BorderRadius.circular(kRadiusCard),
            onTap: isFinger ? widget.onFingerprint : () => _key(k),
            child: Center(
              child: k == '⌫'
                  ? Icon(Icons.backspace_outlined, color: text, size: 26)
                  : isFinger
                      ? Icon(Icons.fingerprint, color: text, size: 32)
                      : AppText(k, size: 28, weight: FontWeight.w700, color: text),
            ),
          ),
        ),
      );
    }

    return Column(mainAxisSize: MainAxisSize.min, children: [
      AppText(widget.title, size: TextSizes.sectionTitle + 2, weight: FontWeight.w700, color: text, align: TextAlign.center, maxLines: 2),
      const SizedBox(height: 18),
      Semantics(
        label: '${_code.length} of ${VaultPasscode.length} digits typed',
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < VaultPasscode.length; i++)
            Container(
              width: 18,
              height: 18,
              margin: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < _code.length ? text : Colors.transparent,
                border: Border.all(color: text, width: 2),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 14),
      SizedBox(
        height: 48,
        child: widget.message == null
            ? null
            : AppText.body(widget.message!, color: widget.problem ? warn : soft, align: TextAlign.center, maxLines: 2),
      ),
      const SizedBox(height: 8),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 1.9,
        children: [for (final k in const ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'finger', '0', '⌫']) keyButton(k)],
      ),
    ]);
  }
}

/// Make a new passcode: type it, then type it again. With [askCurrent], the old one comes first.
class PasscodeSetup extends StatefulWidget {
  const PasscodeSetup({super.key, required this.onDone, this.askCurrent, this.dark = false, this.firstMessage});

  /// Checks the current passcode. Returns null when right, or the problem to show.
  final Future<String?> Function(String code)? askCurrent;
  final Future<void> Function(String code) onDone;
  final bool dark;
  final String? firstMessage;

  @override
  State<PasscodeSetup> createState() => _PasscodeSetupState();
}

enum _Step { current, fresh, again }

class _PasscodeSetupState extends State<PasscodeSetup> {
  late _Step _step = widget.askCurrent == null ? _Step.fresh : _Step.current;
  String _first = '';
  String? _message;
  bool _problem = false;

  @override
  void initState() {
    super.initState();
    _message = widget.firstMessage;
  }

  Future<void> _complete(String code) async {
    switch (_step) {
      case _Step.current:
        final problem = await widget.askCurrent!(code);
        if (!mounted) return;
        setState(() {
          if (problem == null) {
            _step = _Step.fresh;
            _message = null;
            _problem = false;
          } else {
            _message = problem;
            _problem = true;
          }
        });
      case _Step.fresh:
        setState(() {
          _first = code;
          _step = _Step.again;
          _message = null;
          _problem = false;
        });
      case _Step.again:
        if (code == _first) {
          await widget.onDone(code);
          return;
        }
        setState(() {
          _step = _Step.fresh;
          _message = 'The two passcodes were not the same. Please start again.';
          _problem = true;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PasscodePad(
      key: ValueKey(_step),
      title: switch (_step) {
        _Step.current => 'Type your current passcode',
        _Step.fresh => 'Make a 4-digit passcode',
        _Step.again => 'Type it again',
      },
      message: _message,
      problem: _problem,
      dark: widget.dark,
      onComplete: _complete,
    );
  }
}
