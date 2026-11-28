import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/database.dart';
import '../../data/models.dart';
import '../../services/auth_service.dart';
import '../../services/cycle_logic.dart';
import '../../services/day_guide.dart';
import '../secret/pin_gate.dart';

/// App "de fachada": tudo aqui é um acompanhador de ciclo de verdade.
class CycleShell extends StatefulWidget {
  const CycleShell({super.key});
  @override
  State<CycleShell> createState() => _CycleShellState();
}

class _CycleShellState extends State<CycleShell> {
  int _tab = 0;
  CycleInfo? _info;
  Timer? _hold;
  final _aboutTaps = <DateTime>[];

  @override
  void initState() {
    super.initState();
    _load();
    unawaited(AppDatabase.instance.db); // abre o banco em segundo plano: a área secreta já abre pronta
  }

  Future<void> _load() async {
    final i = await CycleInfo.load();
    if (mounted) setState(() => _info = i);
  }

  void _openSecret() {
    _hold?.cancel();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PinGate()));
  }

  /// 3 toques seguidos (em até 2 s) em "Sobre nós" abrem a área secreta.
  void _registerAboutTap() {
    final now = DateTime.now();
    _aboutTaps.removeWhere((t) => now.difference(t) > const Duration(seconds: 2));
    _aboutTaps.add(now);
    if (_aboutTaps.length >= 3) {
      _aboutTaps.clear();
      _openSecret();
    }
  }

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 20,
        toolbarHeight: 64,
        title: Row(children: [
          // Segurar 3 segundos no logo abre a área secreta.
          Listener(
            onPointerDown: (_) => _hold = Timer(const Duration(seconds: 3), _openSecret),
            onPointerUp: (_) => _hold?.cancel(),
            onPointerCancel: (_) => _hold?.cancel(),
            child: Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.roseSoft, AppColors.rose]),
                borderRadius: BorderRadius.circular(15),
                boxShadow: [BoxShadow(color: AppColors.rose.withValues(alpha: .35), blurRadius: 12, offset: const Offset(0, 4))],
              ),
              child: const Icon(Icons.water_drop_rounded, color: Colors.white, size: 22),
            ),
          ),
          const SizedBox(width: 12),
          const Text('Meu Ciclo'),
        ]),
      ),
      body: SafeArea(
        bottom: false,
        child: Responsive(
          child: info == null
              ? const SizedBox()
              // Mantém cada aba montada ao alternar, preservando a seleção e a rolagem.
              : IndexedStack(index: _tab, children: [
                  TodayTab(info: info, onChanged: _load),
                  CalendarTab(info: info),
                  AboutTab(onTitleTap: _registerAboutTap),
                ]),
        ),
      ),
      bottomNavigationBar: AppNavBar(
        index: _tab,
        onTap: (i) {
          if (i == 2 && _tab == 2) _registerAboutTap();
          setState(() => _tab = i);
        },
        items: const [
          NavItem(Icons.today_outlined, Icons.today_rounded, 'Hoje'),
          NavItem(Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Calendário'),
          NavItem(Icons.info_outline_rounded, Icons.info_rounded, 'Sobre nós'),
        ],
        background: Colors.white,
        activeBackground: AppColors.rose,
        activeForeground: Colors.white,
        inactiveForeground: AppColors.plum.withValues(alpha: .62),
        borderColor: AppColors.plum.withValues(alpha: .08),
      ),
    );
  }
}

// ---------------------------------------------------------------- HOJE
class TodayTab extends StatelessWidget {
  final CycleInfo info;
  final VoidCallback onChanged;
  const TodayTab({super.key, required this.info, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final name = context.read<AuthService>().userName.split(' ').first;
    final day = info.dayOfCycle();
    final guide = DayGuide.of(info, DateTime.now());
    final fmt = DateFormat("EEEE, d 'de' MMMM", 'pt_BR');
    return ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
      Text('Olá, $name', style: t.headlineMedium),
      const SizedBox(height: 2),
      Text(toBeginningOfSentenceCase(fmt.format(DateTime.now())) ?? '', style: t.bodyMedium),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.roseSoft, Color(0xFF9B2F8E), AppColors.plum],
          ),
          borderRadius: BorderRadius.circular(36),
          boxShadow: [BoxShadow(color: AppColors.rose.withValues(alpha: .35), blurRadius: 30, offset: const Offset(0, 14))],
        ),
        child: Column(children: [
          SizedBox(
            width: 200,
            height: 200,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: day / info.cycleLen,
                  strokeWidth: 14,
                  strokeCap: StrokeCap.round,
                  backgroundColor: Colors.white.withValues(alpha: .2),
                  color: Colors.white,
                ),
              ),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Text('DIA', style: TextStyle(color: Colors.white.withValues(alpha: .8), fontWeight: FontWeight.w800, letterSpacing: 2)),
                Text('$day', style: const TextStyle(color: Colors.white, fontSize: 64, fontWeight: FontWeight.w800, height: 1.05)),
                Text('de ${info.cycleLen}', style: TextStyle(color: Colors.white.withValues(alpha: .8))),
              ]),
            ]),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(30)),
            child: Text(guide.headline, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 12),
          Text(
            guide.summary,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: .92), height: 1.45, fontSize: 15),
          ),
        ]),
      ),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(child: _stat(context, Icons.hourglass_bottom_rounded, '${info.daysToNextPeriod} dias', 'até a próxima menstruação')),
        const SizedBox(width: 14),
        Expanded(child: _stat(context, Icons.event_available_rounded, DateFormat('d MMM', 'pt_BR').format(info.nextPeriod), 'previsão de início')),
      ]),
      const SizedBox(height: 14),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Hoje você pode sentir', style: t.titleMedium),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final f in guide.feelings)
                Chip(label: Text(f), backgroundColor: AppColors.blush, side: BorderSide.none),
            ]),
          ]),
        ),
      ),
      const SizedBox(height: 18),
      FilledButton.icon(
        onPressed: () async {
          await showLogSheet(context, DateTime.now());
          onChanged();
        },
        icon: const Icon(Icons.edit_note_rounded),
        label: const Text('Registrar como estou hoje'),
      ),
      const SizedBox(height: 6),
      TextButton(
        onPressed: () async {
          await _editCycle(context, info);
          onChanged();
        },
        child: const Text('Ajustar dados do ciclo'),
      ),
    ]);
  }

  Widget _stat(BuildContext c, IconData i, String big, String small) {
    final t = Theme.of(c).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: AppColors.blush, borderRadius: BorderRadius.circular(12)),
            child: Icon(i, color: AppColors.rose, size: 20),
          ),
          const SizedBox(height: 12),
          Text(big, style: t.titleLarge),
          const SizedBox(height: 2),
          Text(small, style: t.bodyMedium?.copyWith(fontSize: 13)),
        ]),
      ),
    );
  }
}

Future<void> _editCycle(BuildContext context, CycleInfo info) async {
  final d = await showDatePicker(
    context: context,
    initialDate: info.lastPeriod,
    firstDate: DateTime.now().subtract(const Duration(days: 120)),
    lastDate: DateTime.now(),
    helpText: 'Início da última menstruação',
  );
  if (d != null) await CycleInfo.save(d, info.cycleLen, info.periodLen);
}

// ---------------------------------------------------------- CALENDÁRIO
class CalendarTab extends StatefulWidget {
  final CycleInfo info;
  const CalendarTab({super.key, required this.info});
  @override
  State<CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends State<CalendarTab> {
  DateTime _focus = DateTime.now();
  DateTime _selected = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    final t = Theme.of(context).textTheme;
    final guide = DayGuide.of(info, _selected);
    final isToday = isSameDay(_selected, DateTime.now());
    return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
          child: TableCalendar(
            locale: 'pt_BR',
            firstDay: DateTime.now().subtract(const Duration(days: 365)),
            lastDay: DateTime.now().add(const Duration(days: 365)),
            focusedDay: _focus,
            selectedDayPredicate: (d) => isSameDay(d, _selected),
            startingDayOfWeek: StartingDayOfWeek.sunday,
            rowHeight: 46,
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: t.titleMedium!,
              titleTextFormatter: (d, l) => toBeginningOfSentenceCase(DateFormat('MMMM y', l).format(d))!,
            ),
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: t.bodyMedium!.copyWith(fontWeight: FontWeight.w700, fontSize: 12),
              weekendStyle: t.bodyMedium!.copyWith(fontWeight: FontWeight.w700, fontSize: 12),
            ),
            onPageChanged: (d) => _focus = d,
            onDaySelected: (day, focused) => setState(() {
              _selected = day;
              _focus = focused;
            }),
            calendarBuilders: CalendarBuilders(
              defaultBuilder: (c, day, _) => _cell(info, day, today: false, selected: false),
              todayBuilder: (c, day, _) => _cell(info, day, today: true, selected: isSameDay(day, _selected)),
              selectedBuilder: (c, day, _) => _cell(info, day, today: isSameDay(day, DateTime.now()), selected: true),
              outsideBuilder: (c, day, _) => const SizedBox(),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 16, runSpacing: 8, children: [
        _legend(AppColors.rose, 'Menstruação'),
        _legend(AppColors.mint, 'Janela fértil'),
        _legend(AppColors.plum, 'Dia selecionado'),
      ]),
      const SizedBox(height: 16),
      // ---- Informações do dia selecionado
      Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    isToday ? 'Hoje' : toBeginningOfSentenceCase(DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(_selected))!,
                    style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(guide.headline, style: t.titleLarge),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: AppColors.blush, borderRadius: BorderRadius.circular(16)),
                child: Text('Dia ${guide.day}', style: const TextStyle(color: AppColors.rose, fontWeight: FontWeight.w800)),
              ),
            ]),
            const SizedBox(height: 10),
            Text(guide.summary, style: t.bodyLarge),
            const SizedBox(height: 16),
            _fertilityBar(guide),
            const SizedBox(height: 20),
            _section(t, Icons.mood_rounded, 'Como você pode se sentir', null,
                chips: guide.feelings),
            _section(t, Icons.water_drop_outlined, 'Corrimento e fluxo', guide.discharge),
            _section(t, Icons.self_improvement_rounded, 'Corpo e pele', guide.body),
            _section(t, Icons.favorite_border_rounded, 'Cuidados para hoje', guide.care),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.lilac, borderRadius: BorderRadius.circular(16)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.plum),
                const SizedBox(width: 10),
                Expanded(child: Text(DayGuide.warning, style: t.bodyMedium?.copyWith(fontSize: 12.5))),
              ]),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: () => showLogSheet(context, _selected),
        icon: const Icon(Icons.edit_calendar_rounded),
        label: Text(isToday ? 'Registrar hoje' : 'Registrar este dia'),
      ),
    ]);
  }

  Widget _fertilityBar(DayGuide g) {
    final colors = [AppColors.plum.withValues(alpha: .35), AppColors.mint.withValues(alpha: .55), AppColors.mint, AppColors.rose];
    return Row(children: [
      Expanded(
        child: Row(children: [
          for (var i = 0; i < 4; i++)
            Expanded(
              child: Container(
                height: 8,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: i <= g.fertility ? colors[g.fertility] : AppColors.plum.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
        ]),
      ),
      const SizedBox(width: 10),
      Text(g.fertilityLabel, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
    ]);
  }

  Widget _section(TextTheme t, IconData icon, String title, String? text, {List<String>? chips}) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(color: AppColors.blush, borderRadius: BorderRadius.circular(13)),
            child: Icon(icon, size: 20, color: AppColors.rose),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: t.titleMedium),
              const SizedBox(height: 4),
              if (text != null) Text(text, style: t.bodyMedium),
              if (chips != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final c in chips)
                      Chip(
                        label: Text(c, style: const TextStyle(fontSize: 12.5)),
                        backgroundColor: AppColors.lilac,
                        side: BorderSide.none,
                        visualDensity: VisualDensity.compact,
                      ),
                  ]),
                ),
            ]),
          ),
        ]),
      );

  Widget _legend(Color c, String s) => Row(mainAxisSize: MainAxisSize.min, children: [
        CircleAvatar(radius: 6, backgroundColor: c),
        const SizedBox(width: 6),
        Text(s, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ]);

  Widget? _cell(CycleInfo info, DateTime day, {required bool today, required bool selected}) {
    final p = info.phaseOf(day);
    Color? bg;
    Color fg = AppColors.plum;
    if (p == Phase.menstrual) {
      bg = AppColors.rose;
      fg = Colors.white;
    } else if (p == Phase.ovulatoria) {
      bg = AppColors.mint.withValues(alpha: .25);
    }
    if (selected) {
      bg = AppColors.plum;
      fg = Colors.white;
    }
    return Container(
      margin: const EdgeInsets.all(4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: today && !selected ? Border.all(color: AppColors.plum, width: 2) : null,
      ),
      child: Text('${day.day}', style: TextStyle(color: fg, fontWeight: today || selected ? FontWeight.w800 : FontWeight.w600)),
    );
  }
}

// ----------------------------------------------------------- REGISTRO
Future<void> showLogSheet(BuildContext context, DateTime day) async {
  var flow = 'nenhum';
  var mood = '';
  final symptoms = <String>{};
  const flows = {'nenhum': 'Sem fluxo', 'leve': 'Leve', 'medio': 'Médio', 'intenso': 'Intenso'};
  const sx = ['Cólica', 'Dor de cabeça', 'Inchaço', 'Cansaço', 'Acne', 'Irritação'];
  const moods = ['Feliz', 'Calma', 'Ansiosa', 'Triste', 'Irritada'];
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, set) => Padding(
        padding: EdgeInsets.fromLTRB(22, 0, 22, 22 + MediaQuery.of(ctx).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(DateFormat("d 'de' MMMM", 'pt_BR').format(day), style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 18),
            const Text('Fluxo', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final e in flows.entries)
                ChoiceChip(label: Text(e.value), selected: flow == e.key, onSelected: (_) => set(() => flow = e.key)),
            ]),
            const SizedBox(height: 16),
            const Text('Sintomas', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in sx)
                FilterChip(
                  label: Text(s),
                  selected: symptoms.contains(s),
                  onSelected: (v) => set(() => v ? symptoms.add(s) : symptoms.remove(s)),
                ),
            ]),
            const SizedBox(height: 16),
            const Text('Humor', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final m in moods) ChoiceChip(label: Text(m), selected: mood == m, onSelected: (_) => set(() => mood = m)),
            ]),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: () async {
                await AppDatabase.instance
                    .saveCycleLog(CycleLog(date: day, flow: flow, symptoms: symptoms.toList(), mood: mood));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Salvar registro'),
            ),
          ]),
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------- SOBRE NÓS
class AboutTab extends StatelessWidget {
  final VoidCallback onTitleTap;
  const AboutTab({super.key, required this.onTitleTap});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 24), children: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTitleTap,
        child: Text('Sobre nós', style: t.headlineMedium),
      ),
      const SizedBox(height: 12),
      Text(
        'O Meu Ciclo nasceu para ajudar mulheres a entenderem o próprio corpo, '
        'com informação clara, previsões simples e privacidade em primeiro lugar.',
        style: t.bodyLarge,
      ),
      const SizedBox(height: 20),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.auto_awesome_rounded, color: AppColors.rose),
              const SizedBox(width: 10),
              Text('Quem criou', style: t.titleLarge),
            ]),
            const SizedBox(height: 16),
            _person(t, 'Alice Vitoria da Silva'),
            const SizedBox(height: 12),
            _person(t, 'Maria Eloisa da Silva Lima'),
            const SizedBox(height: 14),
            Text('Estudantes de Sistemas de Informação da Universidade de Franca.', style: t.bodyMedium),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      Card(
        child: Column(children: const [
          ListTile(leading: Icon(Icons.lock_outline_rounded), title: Text('Seus dados ficam só no seu aparelho')),
          Divider(height: 1),
          ListTile(leading: Icon(Icons.health_and_safety_outlined), title: Text('Informação em linguagem simples')),
          Divider(height: 1),
          ListTile(leading: Icon(Icons.tag_rounded), title: Text('Versão 1.0.0')),
        ]),
      ),
    ]);
  }

  Widget _person(TextTheme t, String name) => Row(children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: AppColors.blush,
          child: Text(name[0], style: const TextStyle(color: AppColors.rose, fontWeight: FontWeight.w800, fontSize: 18)),
        ),
        const SizedBox(width: 14),
        Expanded(child: Text(name, style: t.titleMedium)),
      ]);
}
