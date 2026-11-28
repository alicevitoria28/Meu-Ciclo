import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';

enum Phase { menstrual, folicular, ovulatoria, lutea }

extension PhaseInfo on Phase {
  String get label => switch (this) {
        Phase.menstrual => 'Fase menstrual',
        Phase.folicular => 'Fase folicular',
        Phase.ovulatoria => 'Janela fértil',
        Phase.lutea => 'Fase lútea',
      };
  String get tip => switch (this) {
        Phase.menstrual => 'Descanse, hidrate-se e respeite o seu ritmo. Compressa morna ajuda nas cólicas.',
        Phase.folicular => 'A energia costuma subir. Bom momento para atividades novas e exercícios.',
        Phase.ovulatoria => 'Período de maior fertilidade. A disposição costuma estar em alta.',
        Phase.lutea => 'Sintomas de TPM podem aparecer. Priorize sono e uma alimentação leve.',
      };
}

class CycleInfo {
  final DateTime lastPeriod;
  final int cycleLen;
  final int periodLen;
  CycleInfo(this.lastPeriod, this.cycleLen, this.periodLen);

  static Future<CycleInfo> load() async {
    final p = await SharedPreferences.getInstance();
    final last = DateTime.tryParse(p.getString(Keys.lastPeriod) ?? '') ??
        DateTime.now().subtract(const Duration(days: 7));
    return CycleInfo(last, p.getInt(Keys.cycleLen) ?? 28, p.getInt(Keys.periodLen) ?? 5);
  }

  static Future<void> save(DateTime last, int cycleLen, int periodLen) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(Keys.lastPeriod, last.toIso8601String());
    await p.setInt(Keys.cycleLen, cycleLen);
    await p.setInt(Keys.periodLen, periodLen);
  }

  // Remove a hora para a contagem do ciclo usar dias de calendário completos.
  static DateTime _d(DateTime x) => DateTime(x.year, x.month, x.day);

  /// Dia do ciclo (1 = primeiro dia da menstruação).
  int dayOfCycle([DateTime? ref]) {
    final diff = _d(ref ?? DateTime.now()).difference(_d(lastPeriod)).inDays;
    return (diff % cycleLen) + 1;
  }

  DateTime get nextPeriod {
    final today = _d(DateTime.now());
    var n = _d(lastPeriod).add(Duration(days: cycleLen));
    while (n.isBefore(today) || n.isAtSameMomentAs(today)) {
      n = n.add(Duration(days: cycleLen));
    }
    return n;
  }

  int get daysToNextPeriod => nextPeriod.difference(_d(DateTime.now())).inDays;

  int get ovulationDay => cycleLen - 14;

  Phase phaseOf([DateTime? ref]) {
    final d = dayOfCycle(ref);
    if (d <= periodLen) return Phase.menstrual;
    if (d >= ovulationDay - 4 && d <= ovulationDay + 1) return Phase.ovulatoria;
    if (d < ovulationDay - 4) return Phase.folicular;
    return Phase.lutea;
  }
}
