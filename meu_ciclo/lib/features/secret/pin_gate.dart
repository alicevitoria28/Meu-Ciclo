import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../services/auth_service.dart';
import 'secret_shell.dart';

/// Porta da área secreta. 1º acesso: cria o PIN. Depois: PIN ou biometria.
/// Depois de 5 erros seguidos o teclado trava por 30 segundos.
class PinGate extends StatefulWidget {
  const PinGate({super.key});
  @override
  State<PinGate> createState() => _PinGateState();
}

class _PinGateState extends State<PinGate> with SingleTickerProviderStateMixin {
  static const _len = 6;
  String _pin = '';
  String? _first; // 1ª digitação na criação
  bool? _hasPin;
  bool _bioOk = false;
  bool _error = false;
  String _message = '';
  int _fails = 0;
  int _lock = 0;
  Timer? _timer;
  late final AnimationController _shake =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _shake.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final auth = context.read<AuthService>();
    final has = await auth.hasPin();
    final bio = await auth.biometricAvailable() && auth.biometricEnabled;
    if (!mounted) return;
    setState(() {
      _hasPin = has;
      _bioOk = bio;
    });
    if (has && bio) _bio();
  }

  Future<void> _bio() async {
    if (await context.read<AuthService>().authenticateBiometric()) _enter();
  }

  void _enter() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const SecretShell()));
  }

  void _startLock() {
    _fails = 0;
    setState(() => _lock = 30);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _lock--);
      if (_lock <= 0) {
        t.cancel();
        setState(() {
          _message = '';
          _error = false;
        });
      }
    });
  }

  Future<void> _digit(String d) async {
    if (_lock > 0 || _hasPin == null || _pin.length >= _len) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin += d;
      _error = false;
      _message = '';
    });
    if (_pin.length == _len) await _submit();
  }

  void _back() {
    if (_pin.isEmpty || _lock > 0) return;
    HapticFeedback.selectionClick();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _wrong(String msg) async {
    HapticFeedback.heavyImpact();
    setState(() {
      _error = true;
      _message = msg;
    });
    await _shake.forward(from: 0);
    if (mounted) setState(() => _pin = '');
  }

  Future<void> _submit() async {
    final auth = context.read<AuthService>();
    if (_hasPin == false) {
      if (_first == null) {
        await Future.delayed(const Duration(milliseconds: 120));
        if (mounted) setState(() {
          _first = _pin;
          _pin = '';
        });
      } else if (_first == _pin) {
        await auth.setPin(_pin);
        if (await auth.biometricAvailable()) await auth.setBiometric(true);
        _enter();
      } else {
        _first = null;
        await _wrong('Os PINs não são iguais. Comece de novo.');
      }
    } else if (await auth.checkPin(_pin)) {
      _enter();
    } else {
      _fails++;
      await _wrong('PIN incorreto.');
      if (_fails >= 5) _startLock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = secretTheme.textTheme;
    final creating = _hasPin == false;
    final title = creating ? (_first == null ? 'Crie seu PIN' : 'Confirme o PIN') : 'Digite seu PIN';
    final subtitle = _lock > 0
        ? 'Muitas tentativas. Aguarde ${_lock}s.'
        : _message.isNotEmpty
            ? _message
            : creating
                ? (_first == null ? 'Escolha $_len números que só você conhece.' : 'Digite o mesmo PIN mais uma vez.')
                : 'Digite seu PIN para entrar.';

    return Theme(
      data: secretTheme,
      child: Scaffold(
        body: Stack(children: [
          // brilho turquesa suave no topo
          Positioned(
            top: -160,
            left: -80,
            right: -80,
            child: Container(
              height: 420,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [AppColors.teal.withValues(alpha: .22), Colors.transparent]),
              ),
            ),
          ),
          SafeArea(
            child: Responsive(
              maxWidth: 420,
              child: Column(children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 0, 0),
                    child: IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.teal.withValues(alpha: .12),
                    border: Border.all(color: AppColors.teal.withValues(alpha: .45), width: 1.5),
                    boxShadow: [BoxShadow(color: AppColors.teal.withValues(alpha: .25), blurRadius: 30)],
                  ),
                  child: const Icon(Icons.lock_rounded, size: 38, color: AppColors.teal),
                ),
                const SizedBox(height: 22),
                Text(title, style: t.headlineMedium),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: (_error || _lock > 0) ? AppColors.alert : const Color(0xFFB9B5D0),
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                AnimatedBuilder(
                  animation: _shake,
                  builder: (_, child) => Transform.translate(
                    offset: Offset(math.sin(_shake.value * math.pi * 6) * 12 * (1 - _shake.value), 0),
                    child: child,
                  ),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (var i = 0; i < _len; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        curve: Curves.easeOut,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        width: i < _pin.length ? 18 : 14,
                        height: i < _pin.length ? 18 : 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < _pin.length ? (_error ? AppColors.alert : AppColors.teal) : Colors.transparent,
                          border: Border.all(
                            color: _error ? AppColors.alert : (i < _pin.length ? AppColors.teal : const Color(0xFF6C6890)),
                            width: 2,
                          ),
                        ),
                      ),
                  ]),
                ),
                Expanded(child: LayoutBuilder(builder: (context, c) {
                  final size = math.min(84.0, math.min((c.maxHeight - 40) / 4 - 10, (c.maxWidth - 80) / 3 - 10));
                  Widget row(List<Widget> kids) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          for (final k in kids) Padding(padding: const EdgeInsets.symmetric(horizontal: 9), child: k),
                        ]),
                      );
                  Widget n(String d) => _key(size, label: d, onTap: () => _digit(d));
                  return Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      row([n('1'), n('2'), n('3')]),
                      row([n('4'), n('5'), n('6')]),
                      row([n('7'), n('8'), n('9')]),
                      row([
                        (!creating && _bioOk)
                            ? _key(size, icon: Icons.fingerprint_rounded, onTap: _bio, ghost: true)
                            : SizedBox(width: size, height: size),
                        n('0'),
                        _key(size,
                            icon: Icons.backspace_outlined,
                            onTap: _back,
                            onLong: () => setState(() => _pin = ''),
                            ghost: true),
                      ]),
                    ]),
                  );
                })),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _key(double size, {String? label, IconData? icon, VoidCallback? onTap, VoidCallback? onLong, bool ghost = false}) {
    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: ghost ? Colors.transparent : Colors.white.withValues(alpha: .07),
        shape: const CircleBorder(),
        child: InkResponse(
          onTap: _lock > 0 ? null : onTap,
          onLongPress: _lock > 0 ? null : onLong,
          customBorder: const CircleBorder(),
          highlightColor: AppColors.teal.withValues(alpha: .22),
          splashColor: AppColors.teal.withValues(alpha: .25),
          child: Center(
            child: icon != null
                ? Icon(icon, size: size * .34, color: const Color(0xFFE6E3F5))
                : Text(label!, style: TextStyle(fontSize: size * .40, fontWeight: FontWeight.w600, color: Colors.white)),
          ),
        ),
      ),
    );
  }
}