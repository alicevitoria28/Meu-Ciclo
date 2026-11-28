import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../services/auth_service.dart';
import '../../services/cycle_logic.dart';

/// Perguntas iniciais do ciclo + instruções finais (mostradas uma única vez).
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _pc = PageController();
  int _page = 0;
  DateTime _last = DateTime.now().subtract(const Duration(days: 10));
  double _cycle = 28;
  double _period = 5;
  final _symptoms = <String>{};

  static const _all = ['Cólica', 'Dor de cabeça', 'Inchaço', 'Cansaço', 'Acne', 'Irritação', 'Sensibilidade nos seios', 'Mudança de humor'];
  static const _pages = 5;

  void _next() {
    if (_page < _pages - 1) {
      _pc.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  // Salva as durações informadas antes de marcar a configuração como concluída.
  Future<void> _finish() async {
    await CycleInfo.save(_last, _cycle.round(), _period.round());
    await context.read<AuthService>().markInstructionsSeen();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final name = context.read<AuthService>().userName.split(' ').first;
    return Scaffold(
      body: SafeArea(
        child: Responsive(
          maxWidth: 520,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: LinearProgressIndicator(
                value: (_page + 1) / _pages,
                minHeight: 6,
                borderRadius: BorderRadius.circular(8),
                backgroundColor: AppColors.blush,
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pc,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _step(t, 'Olá, $name!', 'Vamos configurar o seu ciclo. Quando começou a sua última menstruação?', [
                    Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: const Icon(Icons.event_rounded, color: AppColors.rose),
                        title: Text(DateFormat("d 'de' MMMM 'de' y", 'pt_BR').format(_last), style: t.titleMedium),
                        subtitle: const Text('Toque para alterar'),
                        onTap: () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate: _last,
                            firstDate: DateTime.now().subtract(const Duration(days: 120)),
                            lastDate: DateTime.now(),
                          );
                          if (d != null) setState(() => _last = d);
                        },
                      ),
                    ),
                  ]),
                  _step(t, 'Duração do ciclo', 'Quantos dias costuma durar, do primeiro dia de uma menstruação até o primeiro da próxima? Se não souber, 28 é a média.', [
                    _sliderCard(t, '${_cycle.round()} dias', _cycle, 21, 40, (v) => setState(() => _cycle = v)),
                  ]),
                  _step(t, 'Duração da menstruação', 'Por quantos dias você costuma menstruar?', [
                    _sliderCard(t, '${_period.round()} dias', _period, 2, 10, (v) => setState(() => _period = v)),
                  ]),
                  _step(t, 'Sintomas frequentes', 'Marque o que você costuma sentir. Isso ajuda nas dicas de cada fase.', [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _all
                          .map((s) => FilterChip(
                                label: Text(s),
                                selected: _symptoms.contains(s),
                                onSelected: (v) => setState(() => v ? _symptoms.add(s) : _symptoms.remove(s)),
                              ))
                          .toList(),
                    ),
                  ]),
                  _instructions(t),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: FilledButton(
                onPressed: _page == _pages - 1 ? _finish : _next,
                child: Text(_page == _pages - 1 ? 'Entendi, começar' : 'Continuar'),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _sliderCard(TextTheme t, String label, double v, double min, double max, ValueChanged<double> on) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            Text(label, style: t.headlineMedium?.copyWith(color: AppColors.rose)),
            Slider(value: v, min: min, max: max, divisions: (max - min).round(), onChanged: on),
          ]),
        ),
      );

  Widget _step(TextTheme t, String title, String body, List<Widget> children) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 24),
          Text(title, style: t.headlineMedium),
          const SizedBox(height: 10),
          Text(body, style: t.bodyLarge),
          const SizedBox(height: 28),
          ...children,
        ],
      );

  Widget _instructions(TextTheme t) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 24),
          Text('Como usar o app', style: t.headlineMedium),
          const SizedBox(height: 16),
          _tip(Icons.today_rounded, 'Hoje', 'Veja o dia do ciclo, a fase atual e quantos dias faltam para a próxima menstruação.'),
          _tip(Icons.calendar_month_rounded, 'Calendário', 'Toque em um dia para registrar fluxo, sintomas e humor.'),
          const SizedBox(height: 8),
          Card(
            color: AppColors.plum,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.favorite_rounded, color: AppColors.blush),
                  const SizedBox(width: 10),
                  Text('Você não está sozinha', style: t.titleLarge?.copyWith(color: Colors.white)),
                ]),
                const SizedBox(height: 12),
                Text(
                  'Se você sofre ou conhece alguém que sofre violência, este app tem um espaço seguro e escondido '
                  'para guardar provas, pedir ajuda e entender seu nível de risco.\n\n'
                  'Para acessar:\n'
                  '• Segure o ícone da gota, no topo da tela inicial, por 3 segundos; ou\n'
                  '• Toque 3 vezes seguidas em "Sobre nós".\n\n'
                  'No primeiro acesso você cria um PIN. Depois, ele (ou sua biometria) será sempre pedido.\n\n'
                  'Esta mensagem aparece uma única vez. Memorize como entrar.',
                  style: t.bodyMedium?.copyWith(color: Colors.white, height: 1.5),
                ),
                const SizedBox(height: 12),
                Text('Emergência: 190 (Polícia) · 180 (Central da Mulher)',
                    style: t.titleMedium?.copyWith(color: AppColors.blush)),
              ]),
            ),
          ),
        ],
      );

  Widget _tip(IconData i, String title, String body) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CircleAvatar(backgroundColor: AppColors.blush, child: Icon(i, color: AppColors.rose)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              Text(body),
            ]),
          ),
        ]),
      );
}
