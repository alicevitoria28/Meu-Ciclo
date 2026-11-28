import 'cycle_logic.dart';

/// Texto informativo de cada dia do ciclo (orientação geral, não é diagnóstico).
class DayGuide {
  final int day;
  final Phase phase;
  final String headline;
  final String summary;
  final List<String> feelings;
  final String discharge;
  final String body;
  final String care;
  final int fertility; // 0 baixa, 1 subindo, 2 alta, 3 pico
  const DayGuide({
    required this.day,
    required this.phase,
    required this.headline,
    required this.summary,
    required this.feelings,
    required this.discharge,
    required this.body,
    required this.care,
    required this.fertility,
  });

  String get fertilityLabel => switch (fertility) {
        3 => 'Pico de fertilidade',
        2 => 'Fertilidade alta',
        1 => 'Fertilidade subindo',
        _ => 'Fertilidade baixa',
      };

  static const warning =
      'Procure atendimento se o corrimento tiver cheiro forte, cor amarelada ou esverdeada, coceira, ardência, '
      'ou se a cólica for tão forte que atrapalha sua rotina. Cada corpo é diferente: use estas informações como guia, não como diagnóstico.';

  static DayGuide of(CycleInfo info, DateTime date) {
    final d = info.dayOfCycle(date);
    final phase = info.phaseOf(date);
    final ov = info.ovulationDay;
    final len = info.cycleLen;

    switch (phase) {
      case Phase.menstrual:
        final early = d <= 2;
        return DayGuide(
          day: d,
          phase: phase,
          headline: early ? 'Início da menstruação' : 'Final da menstruação',
          summary: early
              ? 'O útero se contrai para eliminar o endométrio. Os hormônios estão no nível mais baixo do ciclo.'
              : 'O fluxo vai diminuindo e a energia começa a voltar aos poucos.',
          feelings: early
              ? ['Cólicas', 'Cansaço', 'Dor lombar', 'Sensibilidade', 'Vontade de descansar']
              : ['Mais disposição', 'Alívio das cólicas', 'Humor mais leve'],
          discharge: early
              ? 'Sangramento mais intenso, vermelho vivo ou escuro, às vezes com pequenos coágulos. É normal.'
              : 'Fluxo mais fraco, de vermelho para marrom-escuro. Essa cor no final é comum.',
          body: early
              ? 'Inchaço na barriga, seios sensíveis e dor de cabeça podem aparecer.'
              : 'O inchaço diminui e a pele costuma começar a melhorar.',
          care: early
              ? 'Compressa morna na barriga, hidratação, alimentos com ferro e descanso. Troque o absorvente a cada 4 a 6 horas.'
              : 'Mantenha a hidratação e retome atividades leves, como caminhar.',
          fertility: 0,
        );
      case Phase.folicular:
        final advanced = d >= ov - 8;
        return DayGuide(
          day: d,
          phase: phase,
          headline: advanced ? 'Energia em alta' : 'Fase folicular',
          summary: 'O estrogênio sobe aos poucos e o corpo se prepara para ovular.',
          feelings: advanced
              ? ['Disposição', 'Autoconfiança', 'Sociabilidade', 'Mais libido']
              : ['Energia voltando', 'Humor estável', 'Mais foco'],
          discharge: advanced
              ? 'Cremoso e esbranquiçado, ficando mais úmido e transparente perto da ovulação.'
              : 'Pouco corrimento ou sensação de região mais seca nos primeiros dias depois da menstruação.',
          body: 'A pele costuma ficar mais uniforme e o cabelo mais forte. A tolerância ao exercício é maior.',
          care: 'Bom momento para treinar, começar projetos e socializar. Continue se hidratando.',
          fertility: advanced ? 1 : 0,
        );
      case Phase.ovulatoria:
        final peak = d >= ov - 1 && d <= ov;
        return DayGuide(
          day: d,
          phase: phase,
          headline: peak ? 'Provável dia da ovulação' : 'Janela fértil',
          summary: 'O ovário libera o óvulo, que vive cerca de 24 horas. Os espermatozoides sobrevivem até 5 dias.',
          feelings: ['Libido em alta', 'Energia', 'Sociabilidade', 'Autoestima elevada'],
          discharge:
              'Transparente, escorregadio e elástico, parecido com clara de ovo crua. É o sinal clássico de fertilidade.',
          body: 'Pode surgir uma leve dor ou pontada em um dos lados da barriga, e os seios ficam mais sensíveis.',
          care: 'Se não quer engravidar, use método contraceptivo. Se quer, estes são os dias mais favoráveis.',
          fertility: peak ? 3 : 2,
        );
      case Phase.lutea:
        final pms = d >= len - 5;
        return DayGuide(
          day: d,
          phase: phase,
          headline: pms ? 'Fase pré-menstrual (TPM)' : 'Início da fase lútea',
          summary: pms
              ? 'Os hormônios caem e a menstruação se aproxima. Os sintomas de TPM costumam aparecer agora.'
              : 'A progesterona sobe e o corpo se prepara para uma possível gravidez.',
          feelings: pms
              ? ['Irritação', 'Ansiedade', 'Choro fácil', 'Cansaço', 'Vontade de doce', 'Sono alterado']
              : ['Calma', 'Mais apetite', 'Vontade de ficar em casa'],
          discharge: pms
              ? 'Mais espesso, esbranquiçado ou até seco. Pode haver um pequeno escape marrom pouco antes de menstruar.'
              : 'Cremoso e esbranquiçado, mais grosso que na ovulação.',
          body: pms
              ? 'Inchaço, retenção de líquido, seios doloridos, acne e dor de cabeça são comuns.'
              : 'A temperatura corporal fica um pouco mais alta e o intestino pode ficar mais lento.',
          care: pms
              ? 'Priorize sono, reduza cafeína e sal, faça atividade física leve e deixe absorventes à mão.'
              : 'Alimentação com fibras, boa hidratação e pausas ao longo do dia ajudam.',
          fertility: 0,
        );
    }
  }
}
