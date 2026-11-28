import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../data/database.dart';
import '../../data/models.dart';

/// Diário de ocorrências (fica dentro de "Provas").
class OccurrencesView extends StatefulWidget {
  const OccurrencesView({super.key});
  @override
  State<OccurrencesView> createState() => _OccurrencesViewState();
}

class _OccurrencesViewState extends State<OccurrencesView> with AutomaticKeepAliveClientMixin {
  List<Occurrence> _list = [];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await AppDatabase.instance.occurrences();
    if (mounted) setState(() => _list = l);
  }

  Future<void> _add() async {
    final d = TextEditingController();
    var kind = 'Violência psicológica';
    var sev = 3.0;
    const kinds = ['Violência psicológica', 'Ameaça', 'Violência física', 'Violência sexual', 'Violência patrimonial', 'Perseguição'];
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => Theme(
          data: secretTheme,
          child: Padding(
            padding: EdgeInsets.fromLTRB(22, 0, 22, 22 + MediaQuery.of(ctx).viewInsets.bottom),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Registrar ocorrência', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 16),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final k in kinds)
                    ChoiceChip(label: Text(k), selected: kind == k, onSelected: (_) => set(() => kind = k)),
                ]),
                const SizedBox(height: 16),
                TextField(controller: d, maxLines: 4, decoration: const InputDecoration(hintText: 'O que aconteceu? Quando e onde?')),
                const SizedBox(height: 14),
                Text('Gravidade: ${sev.round()} de 5', style: const TextStyle(fontWeight: FontWeight.w700)),
                Slider(value: sev, min: 1, max: 5, divisions: 4, onChanged: (v) => set(() => sev = v)),
                const SizedBox(height: 8),
                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Salvar no diário')),
              ]),
            ),
          ),
        ),
      ),
    );
    if (ok == true && d.text.trim().isNotEmpty) {
      await AppDatabase.instance.addOccurrence(
          Occurrence(date: DateTime.now(), kind: kind, description: d.text.trim(), severity: sev.round()));
      _load();
    }
  }

  Color _sev(int s) => s >= 4 ? AppColors.alert : (s == 3 ? AppColors.sun : AppColors.teal);

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final t = Theme.of(context).textTheme;
    return Stack(children: [
      _list.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: AppColors.teal.withValues(alpha: .12), shape: BoxShape.circle),
                    child: const Icon(Icons.edit_note_rounded, size: 44, color: AppColors.teal),
                  ),
                  const SizedBox(height: 18),
                  Text('Diário vazio', style: t.titleLarge),
                  const SizedBox(height: 8),
                  Text('Anotar datas e detalhes ajuda em um boletim de ocorrência e na análise de risco.',
                      textAlign: TextAlign.center, style: t.bodyMedium),
                ]),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              itemCount: _list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final o = _list[i];
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(width: 10, height: 10, decoration: BoxDecoration(color: _sev(o.severity), shape: BoxShape.circle)),
                        const SizedBox(width: 10),
                        Expanded(child: Text(o.kind, style: t.titleMedium)),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.delete_outline_rounded, size: 22),
                          onPressed: () async {
                            await AppDatabase.instance.deleteOccurrence(o.id!);
                            _load();
                          },
                        ),
                      ]),
                      Text('${DateFormat("d/MM/y 'às' HH:mm").format(o.date)} · gravidade ${o.severity}/5', style: t.bodyMedium?.copyWith(fontSize: 12.5)),
                      const SizedBox(height: 8),
                      Text(o.description, style: t.bodyLarge),
                    ]),
                  ),
                );
              },
            ),
      Positioned(
        left: 16,
        right: 16,
        bottom: 12,
        child: FilledButton.icon(onPressed: _add, icon: const Icon(Icons.add_rounded), label: const Text('Registrar ocorrência')),
      ),
    ]);
  }
}
