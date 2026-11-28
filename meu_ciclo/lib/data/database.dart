import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';

import '../services/crypto_service.dart';
import 'models.dart';

/// Banco SQLite criptografado com SQLCipher. A senha é gerada no 1º uso e fica no cofre do sistema.
class AppDatabase {
  AppDatabase._();
  static final instance = AppDatabase._();
  Database? _db;

  // Reutiliza a conexão já aberta; a primeira chamada cria e configura o banco.
  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    final password = await CryptoService.instance.databasePassword();
    return openDatabase(
      p.join(dir, 'meu_ciclo.db'),
      password: password,
      version: 1,
      onCreate: (d, v) async {
        await d.execute('''CREATE TABLE cycle_logs(
          id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT UNIQUE NOT NULL,
          flow TEXT NOT NULL, symptoms TEXT NOT NULL, mood TEXT)''');
        await d.execute('''CREATE TABLE contacts(
          id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
          phone TEXT NOT NULL, relation TEXT)''');
        await d.execute('''CREATE TABLE evidences(
          id INTEGER PRIMARY KEY AUTOINCREMENT, type TEXT NOT NULL, title TEXT NOT NULL,
          path TEXT NOT NULL, created_at TEXT NOT NULL, lat REAL, lng REAL)''');
        await d.execute('''CREATE TABLE occurrences(
          id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT NOT NULL, kind TEXT NOT NULL,
          description TEXT NOT NULL, severity INTEGER NOT NULL)''');
        await d.execute('''CREATE TABLE risk_assessments(
          id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT NOT NULL, score INTEGER NOT NULL,
          level TEXT NOT NULL, by_category TEXT NOT NULL)''');
      },
    );
  }

  // ---------- Ciclo ----------
  Future<void> saveCycleLog(CycleLog l) async =>
      (await db).insert('cycle_logs', l.toMap()..remove('id'), conflictAlgorithm: ConflictAlgorithm.replace);
  Future<List<CycleLog>> cycleLogs() async =>
      (await (await db).query('cycle_logs', orderBy: 'date DESC')).map(CycleLog.fromMap).toList();

  // ---------- Contatos ----------
  Future<void> addContact(Contact c) async => (await db).insert('contacts', c.toMap()..remove('id'));
  Future<void> deleteContact(int id) async => (await db).delete('contacts', where: 'id=?', whereArgs: [id]);
  Future<List<Contact>> contacts() async =>
      (await (await db).query('contacts', orderBy: 'name')).map(Contact.fromMap).toList();

  // ---------- Provas ----------
  Future<void> addEvidence(Evidence e) async => (await db).insert('evidences', e.toMap()..remove('id'));
  Future<void> deleteEvidence(int id) async => (await db).delete('evidences', where: 'id=?', whereArgs: [id]);
  Future<List<Evidence>> evidences() async =>
      (await (await db).query('evidences', orderBy: 'created_at DESC')).map(Evidence.fromMap).toList();

  // ---------- Ocorrências ----------
  Future<void> addOccurrence(Occurrence o) async => (await db).insert('occurrences', o.toMap()..remove('id'));
  Future<void> deleteOccurrence(int id) async => (await db).delete('occurrences', where: 'id=?', whereArgs: [id]);
  Future<List<Occurrence>> occurrences() async =>
      (await (await db).query('occurrences', orderBy: 'date DESC')).map(Occurrence.fromMap).toList();

  // ---------- Avaliações de risco ----------
  Future<void> addAssessment(RiskAssessment r) async => (await db).insert('risk_assessments', r.toMap()..remove('id'));
  Future<List<RiskAssessment>> assessments() async =>
      (await (await db).query('risk_assessments', orderBy: 'date ASC')).map(RiskAssessment.fromMap).toList();

  /// Apaga tudo (botão "apagar dados" na área secreta).
  Future<void> wipe() async {
    final d = await db;
    for (final t in ['cycle_logs', 'contacts', 'evidences', 'occurrences', 'risk_assessments']) {
      await d.delete(t);
    }
  }
}
