import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/database.dart';
import '../../data/models.dart';
import '../../services/auth_service.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _open(BuildContext c, Widget w) =>
      Navigator.of(c).push(MaterialPageRoute(builder: (_) => Theme(data: secretTheme, child: w)));

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthService>();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Card(
        child: Column(children: [
          ListTile(
            leading: const Icon(Icons.people_alt_rounded, color: AppColors.teal),
            title: const Text('Contatos de emergência'),
            subtitle: const Text('Quem recebe seu pedido de ajuda'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _open(context, const ContactsScreen()),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      Card(
        child: Column(children: [
          FutureBuilder<bool>(
            future: auth.biometricAvailable(),
            builder: (_, s) => StatefulBuilder(
              builder: (ctx, set) => SwitchListTile(
                secondary: const Icon(Icons.fingerprint_rounded, color: AppColors.teal),
                title: const Text('Entrar com biometria'),
                subtitle: Text(s.data == true ? 'Digital ou rosto, além do PIN' : 'Indisponível neste aparelho'),
                value: auth.biometricEnabled && s.data == true,
                onChanged: s.data == true ? (v) async { await auth.setBiometric(v); set(() {}); } : null,
              ),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.pin_rounded, color: AppColors.teal),
            title: const Text('Alterar PIN'),
            onTap: () async {
              final pin = await _askPin(context);
              if (pin != null && pin.length == 6) {
                await auth.setPin(pin);
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN alterado.')));
              }
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.delete_forever_rounded, color: AppColors.alert),
            title: const Text('Apagar todos os dados da área secreta', style: TextStyle(color: AppColors.alert)),
            onTap: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Apagar tudo?'),
                  content: const Text('Provas, contatos, ocorrências e avaliações serão apagados para sempre.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                    TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Apagar', style: TextStyle(color: AppColors.alert))),
                  ],
                ),
              );
              if (ok == true) {
                for (final e in await AppDatabase.instance.evidences()) {
                  try { await File(e.path).delete(); } catch (_) {}
                }
                await AppDatabase.instance.wipe();
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dados apagados.')));
              }
            },
          ),
        ]),
      ),
      const SizedBox(height: 14),
      Card(
        child: Column(children: const [
          ListTile(leading: Icon(Icons.call_rounded), title: Text('190 · Polícia Militar')),
          Divider(height: 1),
          ListTile(leading: Icon(Icons.support_agent_rounded), title: Text('180 · Central de Atendimento à Mulher (24h, gratuita)')),
          Divider(height: 1),
          ListTile(leading: Icon(Icons.local_hospital_rounded), title: Text('192 · SAMU')),
        ]),
      ),
    ]);
  }

  Future<String?> _askPin(BuildContext context) async {
    final c = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Novo PIN (6 números)'),
        content: TextField(controller: c, keyboardType: TextInputType.number, obscureText: true, maxLength: 6, autofocus: true),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('Salvar'))],
      ),
    );
  }
}

// ---------------------------------------------------------------- CONTATOS
class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});
  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  List<Contact> _list = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await AppDatabase.instance.contacts();
    if (mounted) setState(() => _list = l);
  }

  Future<void> _add() async {
    final n = TextEditingController(), p = TextEditingController(), r = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Novo contato'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: n, decoration: const InputDecoration(labelText: 'Nome'), textCapitalization: TextCapitalization.words),
          const SizedBox(height: 10),
          TextField(controller: p, decoration: const InputDecoration(labelText: 'Telefone com DDD'), keyboardType: TextInputType.phone),
          const SizedBox(height: 10),
          TextField(controller: r, decoration: const InputDecoration(labelText: 'Relação (ex.: irmã, amiga)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salvar')),
        ],
      ),
    );
    if (ok == true && n.text.trim().isNotEmpty && p.text.trim().length >= 8) {
      await AppDatabase.instance.addContact(Contact(name: n.text.trim(), phone: p.text.trim(), relation: r.text.trim()));
      _load();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Contatos de emergência')),
        floatingActionButton: FloatingActionButton.extended(onPressed: _add, icon: const Icon(Icons.person_add_alt_1_rounded), label: const Text('Adicionar')),
        body: SafeArea(
          child: Responsive(
            child: _list.isEmpty
                ? const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('Adicione pessoas de confiança. Elas receberão sua localização quando você pedir ajuda.', textAlign: TextAlign.center)))
                : ListView(padding: const EdgeInsets.all(16), children: [
                    for (final c in _list)
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(backgroundColor: AppColors.teal.withValues(alpha: .2), child: Text(c.name[0].toUpperCase())),
                          title: Text(c.name),
                          subtitle: Text('${c.phone}${c.relation.isEmpty ? '' : ' · ${c.relation}'}'),
                          trailing: IconButton(icon: const Icon(Icons.delete_outline_rounded), onPressed: () async { await AppDatabase.instance.deleteContact(c.id!); _load(); }),
                        ),
                      ),
                  ]),
          ),
        ),
      );
}
