import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../data/database.dart';
import '../../services/sos_service.dart';

class SecretHome extends StatefulWidget {
  final ValueChanged<int> goTo;
  const SecretHome({super.key, required this.goTo});
  @override
  State<SecretHome> createState() => _SecretHomeState();
}

class _SecretHomeState extends State<SecretHome> with SingleTickerProviderStateMixin {
  late final AnimationController _hold =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))..addStatusListener(_status);
  int _evidences = 0, _contacts = 0;
  String _level = '—';

  @override
  void initState() {
    super.initState();
    _stats();
  }

  Future<void> _stats() async {
    final db = AppDatabase.instance;
    final e = await db.evidences();
    final c = await db.contacts();
    final a = await db.assessments();
    if (mounted) {
      setState(() {
        _evidences = e.length;
        _contacts = c.length;
        _level = a.isEmpty ? 'Sem avaliação' : a.last.level;
      });
    }
  }

  void _status(AnimationStatus s) async {
    if (s == AnimationStatus.completed) {
      HapticFeedback.heavyImpact();
      _hold.reset();
      await SosService.callPolice();
    }
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Center(
        child: GestureDetector(
          onLongPressStart: (_) => _hold.forward(),
          onLongPressEnd: (_) => _hold.reset(),
          onTap: () => ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Segure o botão SOS por 2 segundos para ligar para a polícia (190).'))),
          child: AnimatedBuilder(
            animation: _hold,
            builder: (_, __) => SizedBox(
              width: 220,
              height: 220,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: _hold.value,
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    backgroundColor: AppColors.alert.withValues(alpha: .2),
                    color: Colors.white,
                  ),
                ),
                Container(
                  width: 190,
                  height: 190,
                  decoration: BoxDecoration(
                    color: AppColors.alert,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: AppColors.alert.withValues(alpha: .45), blurRadius: 36, spreadRadius: 2)],
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.sos_rounded, size: 64, color: Colors.white),
                    Text('Segure para\nligar 190', textAlign: TextAlign.center, style: t.titleMedium?.copyWith(color: Colors.white)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
      const SizedBox(height: 22),
      Row(children: [
        Expanded(
          child: FilledButton.tonalIcon(
            onPressed: () async {
              final ok = await SosService.alertContacts();
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Cadastre um contato de emergência em Mais > Contatos.')));
              }
            },
            icon: const Icon(Icons.sms_rounded),
            label: const Text('Avisar contatos'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.tonalIcon(
            onPressed: SosService.callWomenLine,
            icon: const Icon(Icons.support_agent_rounded),
            label: const Text('Ligar 180'),
          ),
        ),
      ]),
      const SizedBox(height: 22),
      Row(children: [
        Expanded(child: _stat(Icons.folder_rounded, '$_evidences', 'provas', () => widget.goTo(1))),
        const SizedBox(width: 12),
        Expanded(child: _stat(Icons.insights_rounded, _level, 'risco atual', () => widget.goTo(2))),
        const SizedBox(width: 12),
        Expanded(child: _stat(Icons.people_alt_rounded, '$_contacts', 'contatos', () => widget.goTo(4))),
      ]),
      const SizedBox(height: 22),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Plano de segurança rápido', style: t.titleLarge),
            const SizedBox(height: 12),
            for (final s in const [
              'Deixe uma bolsa pronta com documentos, chaves, remédios e dinheiro com alguém de confiança.',
              'Combine uma palavra-código com uma pessoa próxima para pedir ajuda sem levantar suspeita.',
              'Saiba o caminho até a delegacia ou o lugar seguro mais próximo.',
              'Evite discussões em cômodos sem saída ou com objetos cortantes (cozinha).',
              'Se puder, registre tudo: datas, ameaças, prints, fotos de lesões.',
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.check_circle_rounded, size: 20, color: AppColors.teal),
                  const SizedBox(width: 10),
                  Expanded(child: Text(s)),
                ]),
              ),
          ]),
        ),
      ),
    ]);
  }

  Widget _stat(IconData i, String big, String small, VoidCallback onTap) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(i, color: AppColors.teal),
              const SizedBox(height: 8),
              Text(big, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              Text(small, style: const TextStyle(fontSize: 12)),
            ]),
          ),
        ),
      );
}
