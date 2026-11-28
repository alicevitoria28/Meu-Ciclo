import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'features/cycle/cycle_shell.dart';
import 'features/onboarding/auth_screen.dart';
import 'features/onboarding/setup_screen.dart';
import 'services/auth_service.dart';

// Prepara localização, orientação da tela e autenticação antes de abrir a primeira página.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  final auth = AuthService();
  await auth.init();
  runApp(ChangeNotifierProvider.value(value: auth, child: const MeuCicloApp()));
}

class MeuCicloApp extends StatelessWidget {
  const MeuCicloApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // O nome visível do app é só "Meu Ciclo": nada denuncia a área secreta.
      title: 'Meu Ciclo',
      debugShowCheckedModeBanner: false,
      theme: disguiseTheme,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const RootGate(),
    );
  }
}

class RootGate extends StatelessWidget {
  const RootGate({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (!auth.loggedIn) return const AuthScreen();
    if (!auth.instructionsSeen) return const SetupScreen();
    return const CycleShell();
  }
}
