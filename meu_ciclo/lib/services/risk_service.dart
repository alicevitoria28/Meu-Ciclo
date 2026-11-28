import '../core/constants.dart';
import '../data/models.dart';

class RiskQuestion {
  final String text;
  final String category;
  final int weight; // gravidade: 1..3
  const RiskQuestion(this.text, this.category, this.weight);
}

/// Questionário inspirado no "Violentômetro" e em instrumentos de avaliação de risco.
/// Respostas: 0 = nunca, 1 = às vezes, 2 = com frequência.
const riskQuestions = <RiskQuestion>[
  RiskQuestion('Ele fica com ciúme excessivo ou te acusa de traição sem motivo?', 'Controle e ciúme', 1),
  RiskQuestion('Ele controla seu celular, suas redes sociais ou com quem você fala?', 'Controle e ciúme', 2),
  RiskQuestion('Ele decide como você deve se vestir ou aonde pode ir?', 'Controle e ciúme', 2),
  RiskQuestion('Ele tenta te afastar de familiares e amigas?', 'Isolamento', 2),
  RiskQuestion('Ele proíbe ou dificulta que você estude ou trabalhe?', 'Isolamento', 2),
  RiskQuestion('Ele te humilha, xinga ou faz você se sentir culpada o tempo todo?', 'Violência psicológica', 2),
  RiskQuestion('Ele nega coisas que disse ou fez e faz você duvidar da sua memória?', 'Violência psicológica', 1),
  RiskQuestion('Ele controla seu dinheiro ou esconde informações financeiras?', 'Controle financeiro', 2),
  RiskQuestion('Ele quebra objetos, bate portas ou grita para te intimidar?', 'Ameaças', 2),
  RiskQuestion('Ele já ameaçou te machucar, machucar alguém que você ama ou se machucar?', 'Ameaças', 3),
  RiskQuestion('Ele já ameaçou te matar ou disse que você não vai sair viva da relação?', 'Ameaças', 3),
  RiskQuestion('Ele tem ou já ameaçou usar arma?', 'Ameaças', 3),
  RiskQuestion('Ele já te empurrou, segurou à força, bateu ou machucou?', 'Violência física', 3),
  RiskQuestion('Ele já tentou te sufocar ou estrangular?', 'Violência física', 3),
  RiskQuestion('As agressões estão ficando mais frequentes ou mais graves?', 'Violência física', 3),
  RiskQuestion('Ele já te forçou a ter relações ou atos sexuais sem você querer?', 'Violência sexual', 3),
  RiskQuestion('Você tem medo dele ou sente que corre perigo quando ele está bravo?', 'Violência psicológica', 3),
];

class RiskResult {
  final RiskAssessment assessment;
  final List<String> alerts;
  RiskResult(this.assessment, this.alerts);
}

class RiskService {
  static String levelFor(int score, {bool critical = false}) {
    if (critical || score >= 75) return 'Crítico';
    if (score >= 50) return 'Alto';
    if (score >= 25) return 'Moderado';
    return 'Baixo';
  }

  /// [answers] tem o mesmo tamanho de [riskQuestions] (0, 1 ou 2).
  /// [recentOccurrences] = ocorrências registradas nos últimos 30 dias (aumenta o peso).
  /// Calcula um indicador educativo a partir das respostas e registros recentes; não é diagnóstico.
  static RiskResult analyze(List<int> answers, {List<Occurrence> recentOccurrences = const []}) {
    final got = <String, double>{};
    final max = <String, double>{};
    var criticalFlag = false;
    final alerts = <String>[];

    for (var i = 0; i < riskQuestions.length; i++) {
      final q = riskQuestions[i];
      final a = answers[i];
      got[q.category] = (got[q.category] ?? 0) + a * q.weight;
      max[q.category] = (max[q.category] ?? 0) + 2 * q.weight;
      if (q.weight == 3 && a >= 1 && q.category != 'Violência psicológica') criticalFlag = true;
    }

    final by = <String, int>{
      for (final c in riskCategories) c: max[c] == null ? 0 : ((got[c]! / max[c]!) * 100).round()
    };

    var total = got.values.fold<double>(0, (s, v) => s + v);
    final totalMax = max.values.fold<double>(0, (s, v) => s + v);
    var score = (total / totalMax * 100).round();

    // Ocorrências recentes graves empurram o risco para cima.
    final heavy = recentOccurrences.where((o) => o.severity >= 4).length;
    score = (score + (recentOccurrences.length * 2) + (heavy * 3)).clamp(0, 100);

    final level = levelFor(score, critical: criticalFlag && score >= 40);

    by.forEach((cat, v) {
      if (v >= 50) alerts.add(_alertFor(cat));
    });
    if (answers[10] >= 1) alerts.add('Ameaça de morte é um dos sinais mais sérios. Procure ajuda agora: ligue 190 ou 180.');
    if (answers[13] >= 1) alerts.add('Tentativa de estrangulamento aumenta muito o risco de feminicídio. Busque atendimento de urgência.');
    if (answers[14] >= 1) alerts.add('Agressões que escalam em frequência ou gravidade pedem um plano de segurança imediato.');

    return RiskResult(
      RiskAssessment(date: DateTime.now(), score: score, level: level, byCategory: by),
      alerts.toSet().toList(),
    );
  }

  static String _alertFor(String cat) => switch (cat) {
        'Controle e ciúme' => 'Controle e ciúme excessivo são sinais de abuso, mesmo quando parecem "cuidado".',
        'Isolamento' => 'O isolamento de amigas, família e trabalho é uma tática comum de abusadores.',
        'Violência psicológica' => 'Humilhação e manipulação são violência psicológica, prevista na Lei Maria da Penha.',
        'Controle financeiro' => 'Controle do seu dinheiro é violência patrimonial e dificulta a saída da relação.',
        'Ameaças' => 'Ameaças e intimidação são crime e costumam anteceder agressões físicas.',
        'Violência física' => 'Agressões físicas tendem a se repetir e a piorar com o tempo.',
        _ => 'Qualquer ato sexual sem consentimento é violência, mesmo dentro de um relacionamento.',
      };

  /// Tendência entre as duas últimas avaliações.
  static String trend(List<RiskAssessment> history) {
    if (history.length < 2) return 'Faça novas avaliações ao longo do tempo para ver a tendência.';
    final d = history.last.score - history[history.length - 2].score;
    if (d >= 8) return 'O risco aumentou desde a última avaliação.';
    if (d <= -8) return 'O risco diminuiu desde a última avaliação.';
    return 'O risco está estável desde a última avaliação.';
  }
}
