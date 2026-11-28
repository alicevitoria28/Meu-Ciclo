import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../services/auth_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  late bool _register;
  bool _hide = true;

  @override
  void initState() {
    super.initState();
    _register = !context.read<AuthService>().hasAccount;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final auth = context.read<AuthService>();
    // O mesmo formulário atende ao cadastro inicial e aos acessos seguintes.
    if (_register) {
      await auth.register(_name.text.trim(), _email.text, _pass.text);
    } else {
      final ok = await auth.login(_email.text, _pass.text);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('E-mail ou senha incorretos.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Responsive(
            maxWidth: 460,
            child: Form(
              key: _form,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SizedBox(height: 24),
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(color: AppColors.blush, borderRadius: BorderRadius.circular(24)),
                  child: const Icon(Icons.water_drop_rounded, size: 38, color: AppColors.rose),
                ),
                const SizedBox(height: 24),
                Text(_register ? 'Bem-vinda ao\nMeu Ciclo' : 'Que bom te ver\nde novo', style: t.headlineLarge),
                const SizedBox(height: 8),
                Text(
                  _register
                      ? 'Entenda seu corpo, acompanhe suas fases e se prepare para a próxima menstruação.'
                      : 'Entre para continuar acompanhando seu ciclo.',
                  style: t.bodyLarge,
                ),
                const SizedBox(height: 28),
                if (_register) ...[
                  TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Seu nome'),
                    validator: (v) => (v == null || v.trim().length < 2) ? 'Informe seu nome' : null,
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'E-mail'),
                  validator: (v) => (v == null || !v.contains('@')) ? 'Informe um e-mail válido' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _pass,
                  obscureText: _hide,
                  decoration: InputDecoration(
                    labelText: 'Senha',
                    suffixIcon: IconButton(
                      icon: Icon(_hide ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                      onPressed: () => setState(() => _hide = !_hide),
                    ),
                  ),
                  validator: (v) => (v == null || v.length < 6) ? 'Use pelo menos 6 caracteres' : null,
                ),
                const SizedBox(height: 24),
                FilledButton(onPressed: _submit, child: Text(_register ? 'Criar conta' : 'Entrar')),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Login com Google será ativado com o Firebase (veja o README).')),
                  ),
                  icon: const Icon(Icons.g_mobiledata_rounded, size: 30),
                  label: const Text('Continuar com Google'),
                ),
                const SizedBox(height: 8),
                if (context.read<AuthService>().hasAccount)
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() => _register = !_register),
                      child: Text(_register ? 'Já tenho conta' : 'Criar uma nova conta'),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
