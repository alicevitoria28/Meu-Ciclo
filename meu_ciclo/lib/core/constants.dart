class Phones {
  static const police = '190';
  static const womenLine = '180'; // Central de Atendimento à Mulher
}

class Keys {
  static const dbKey = 'db_key';
  static const fileKey = 'file_key';
  static const pinHash = 'pin_hash';
  static const pinSalt = 'pin_salt';
  static const biometric = 'use_biometric';
  static const lastPeriod = 'last_period';
  static const cycleLen = 'cycle_len';
  static const periodLen = 'period_len';
  static const instructionsSeen = 'instructions_seen';
  static const userName = 'user_name';
  static const userEmail = 'user_email';
  static const userHash = 'user_hash';
  static const userSalt = 'user_salt';
  static const loggedIn = 'logged_in';
}

/// Categorias do "violentômetro" usadas pela análise de risco.
const riskCategories = <String>[
  'Controle e ciúme',
  'Isolamento',
  'Violência psicológica',
  'Controle financeiro',
  'Ameaças',
  'Violência física',
  'Violência sexual',
];
