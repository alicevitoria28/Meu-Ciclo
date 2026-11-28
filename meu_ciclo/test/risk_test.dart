import 'package:flutter_test/flutter_test.dart';
import 'package:meu_ciclo/services/risk_service.dart';
import 'package:meu_ciclo/services/cycle_logic.dart';

void main() {
  test('sem sinais = risco baixo', () {
    final r = RiskService.analyze(List.filled(riskQuestions.length, 0));
    expect(r.assessment.level, 'Baixo');
  });
  test('ameaça de morte = risco crítico e alerta', () {
    final a = List.filled(riskQuestions.length, 0);
    a[10] = 2;
    a[12] = 2;
    a[14] = 2;
    final r = RiskService.analyze(a);
    expect(r.assessment.level, anyOf('Alto', 'Crítico'));
    expect(r.alerts, isNotEmpty);
  });
  test('ciclo: dia 1 é menstrual', () {
    final i = CycleInfo(DateTime(2026, 1, 1), 28, 5);
    expect(i.phaseOf(DateTime(2026, 1, 1)), Phase.menstrual);
    expect(i.dayOfCycle(DateTime(2026, 1, 29)), 1);
  });
}
