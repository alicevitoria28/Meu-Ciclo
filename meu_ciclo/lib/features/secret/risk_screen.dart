import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/database.dart';
import '../../data/models.dart';
import '../../services/risk_service.dart';

Color levelColor(String l) => switch (l) {
      'Crítico' => AppColors.alert,
      'Alto' => const Color(0xFFFF9248),
      'Moderado' => AppColors.sun,
      _ => AppColors.teal,
    };

class RiskScreen extends StatefulWidget {
  const RiskScreen({super.key});
  @override
  State<RiskScreen> createState() => _RiskScreenState();
}

class _RiskScreenState extends State<RiskScreen> {
  List<RiskAssessment> _history = [];
  List<String> _alerts = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final h = await AppDatabase.instance.assessments();
    if (mounted) setState(() => _history = h);
  }

  Future<void> _start() async {
    final res = await Navigator.of(context).push<RiskResult>(
      MaterialPageRoute(builder: (_) => Theme(data: secretTheme, child: const QuestionnaireScreen())),
    );
    if (res != null) {
      await AppDatabase.instance.addAssessment(res.assessment);
      _alerts = res.alerts;
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (_history.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.insights_rounded, size: 60, color: AppColors.teal),
            const SizedBox(height: 14),
            Text('Descubra seu nível de risco', style: t.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Responda algumas perguntas e a análise mostra sinais de comportamento abusivo e o risco atual. As respostas ficam só no seu aparelho.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _start, child: const Text('Iniciar avaliação')),
          ]),
        ),
      );
    }
    final last = _history.last;
    final color = levelColor(last.level);
    return ListView(padding: const EdgeInsets.all(20), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            SizedBox(
              width: 96,
              height: 96,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: last.score / 100,
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    color: color,
                    backgroundColor: color.withValues(alpha: .18),
                  ),
                ),
                Text('${last.score}', style: t.headlineMedium),
              ]),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Risco ${last.level.toLowerCase()}', style: t.titleLarge?.copyWith(color: color)),
                const SizedBox(height: 4),
                Text(RiskService.trend(_history)),
                const SizedBox(height: 4),
                Text('Avaliado em ${DateFormat('d/MM/y').format(last.date)}', style: t.bodyMedium),
              ]),
            ),
          ]),
        ),
      ),
      if (_alerts.isNotEmpty) ...[
        const SizedBox(height: 14),
        Card(
          color: AppColors.alert.withValues(alpha: .14),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.warning_amber_rounded, color: AppColors.alert),
                const SizedBox(width: 8),
                Text('Alertas', style: t.titleMedium),
              ]),
              const SizedBox(height: 10),
              for (final a in _alerts) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('• $a')),
            ]),
          ),
        ),
      ],
      const SizedBox(height: 14),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Mapa de comportamentos', style: t.titleMedium),
            const SizedBox(height: 8),
            SizedBox(height: 280, child: _radar(last)),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Evolução do risco', style: t.titleMedium),
            const SizedBox(height: 16),
            SizedBox(height: 200, child: _line()),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Por categoria', style: t.titleMedium),
            const SizedBox(height: 12),
            for (final c in riskCategories)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$c · ${last.byCategory[c] ?? 0}%'),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: (last.byCategory[c] ?? 0) / 100,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                    color: levelColor(RiskService.levelFor(last.byCategory[c] ?? 0)),
                    backgroundColor: Colors.white10,
                  ),
                ]),
              ),
          ]),
        ),
      ),
      const SizedBox(height: 18),
      FilledButton.icon(onPressed: _start, icon: const Icon(Icons.refresh_rounded), label: const Text('Nova avaliação')),
    ]);
  }

  Widget _radar(RiskAssessment a) => RadarChart(
        RadarChartData(
          radarShape: RadarShape.polygon,
          tickCount: 4,
          ticksTextStyle: const TextStyle(color: Colors.transparent),
          tickBorderData: const BorderSide(color: Colors.white12),
          gridBorderData: const BorderSide(color: Colors.white12),
          radarBorderData: const BorderSide(color: Colors.transparent),
          titleTextStyle: const TextStyle(fontSize: 11),
          getTitle: (i, _) => RadarChartTitle(text: riskCategories[i].split(' ').first),
          dataSets: [
            RadarDataSet(
              fillColor: AppColors.alert.withValues(alpha: .25),
              borderColor: AppColors.alert,
              entryRadius: 3,
              borderWidth: 2,
              dataEntries: [for (final c in riskCategories) RadarEntry(value: (a.byCategory[c] ?? 0).toDouble())],
            ),
            // Escala fixa 0–100
            RadarDataSet(
              fillColor: Colors.transparent,
              borderColor: Colors.transparent,
              entryRadius: 0,
              dataEntries: [for (final _ in riskCategories) const RadarEntry(value: 100)],
            ),
          ],
        ),
      );

  Widget _line() {
    final spots = [for (var i = 0; i < _history.length; i++) FlSpot(i.toDouble(), _history[i].score.toDouble())];
    return LineChart(
      LineChartData(
        minY: 0,
        maxY: 100,
        gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => const FlLine(color: Colors.white10, strokeWidth: 1)),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 32, interval: 25)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              getTitlesWidget: (v, _) {
                final i = v.toInt();
                if (i < 0 || i >= _history.length || v != i.toDouble()) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(DateFormat('d/MM').format(_history[i].date), style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            barWidth: 4,
            color: AppColors.teal,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(show: true, color: AppColors.teal.withValues(alpha: .12)),
          ),
        ],
      ),
    );
  }
}

class QuestionnaireScreen extends StatefulWidget {
  const QuestionnaireScreen({super.key});
  @override
  State<QuestionnaireScreen> createState() => _QuestionnaireScreenState();
}

class _QuestionnaireScreenState extends State<QuestionnaireScreen> {
  late final List<int?> _answers = List.filled(riskQuestions.length, null);
  int _i = 0;

  Future<void> _answer(int v) async {
    _answers[_i] = v;
    if (_i < riskQuestions.length - 1) {
      setState(() => _i++);
      return;
    }
    final month = DateTime.now().subtract(const Duration(days: 30));
    final occ = (await AppDatabase.instance.occurrences()).where((o) => o.date.isAfter(month)).toList();
    final res = RiskService.analyze(_answers.map((e) => e ?? 0).toList(), recentOccurrences: occ);
    if (mounted) Navigator.pop(context, res);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final q = riskQuestions[_i];
    return Scaffold(
      appBar: AppBar(
        title: Text('Pergunta ${_i + 1} de ${riskQuestions.length}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => _i == 0 ? Navigator.pop(context) : setState(() => _i--),
        ),
      ),
      body: SafeArea(
        child: Responsive(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              LinearProgressIndicator(value: (_i + 1) / riskQuestions.length, minHeight: 6, borderRadius: BorderRadius.circular(8)),
              const SizedBox(height: 32),
              Text(q.category, style: t.bodyMedium?.copyWith(color: AppColors.teal)),
              const SizedBox(height: 8),
              Text(q.text, style: t.headlineMedium?.copyWith(fontSize: 24)),
              const Spacer(),
              for (final o in const [(0, 'Nunca aconteceu'), (1, 'Às vezes'), (2, 'Acontece com frequência')])
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: _answers[_i] == o.$1 ? AppColors.teal : Colors.white24, width: 1.5),
                    ),
                    onPressed: () => _answer(o.$1),
                    child: Text(o.$2),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
