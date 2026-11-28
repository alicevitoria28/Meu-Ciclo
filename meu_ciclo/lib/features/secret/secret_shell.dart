import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'assistant_screen.dart';
import 'evidence_screen.dart';
import 'more_screen.dart';
import 'risk_screen.dart';
import 'secret_home.dart';

/// Área secreta. Só sai quando a pessoa toca em "Sair rápido".
/// Abaixar a barra de notificações, trocar de app ou apertar "voltar" NÃO fecham a tela.
class SecretShell extends StatefulWidget {
  const SecretShell({super.key});
  @override
  State<SecretShell> createState() => _SecretShellState();
}

class _SecretShellState extends State<SecretShell> {
  int _tab = 0;

  // Fecha as telas da área protegida e retorna à tela principal do aplicativo.
  void quickExit() => Navigator.of(context).popUntil((r) => r.isFirst);

  @override
  Widget build(BuildContext context) {
    const titles = ['Proteção', 'Provas', 'Análise de risco', 'Assistente', 'Mais'];
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(const SnackBar(content: Text('Para sair, toque em "Sair rápido".')));
      },
      child: Theme(
        data: secretTheme,
        child: Scaffold(
          appBar: AppBar(
            toolbarHeight: 64,
            title: Text(titles[_tab]),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: FilledButton.icon(
                  onPressed: quickExit,
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Sair rápido'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    backgroundColor: AppColors.alert,
                    foregroundColor: Colors.white,
                    textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            bottom: false,
            child: Responsive(
              child: IndexedStack(index: _tab, children: [
                SecretHome(goTo: (i) => setState(() => _tab = i)),
                const EvidenceHub(),
                const RiskScreen(),
                const AssistantScreen(),
                const MoreScreen(),
              ]),
            ),
          ),
          bottomNavigationBar: AppNavBar(
            index: _tab,
            onTap: (i) => setState(() => _tab = i),
            items: const [
              NavItem(Icons.shield_outlined, Icons.shield_rounded, 'Proteção'),
              NavItem(Icons.folder_open_rounded, Icons.folder_rounded, 'Provas'),
              NavItem(Icons.insights_rounded, Icons.insights_rounded, 'Risco'),
              NavItem(Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'Assistente'),
              NavItem(Icons.more_horiz_rounded, Icons.more_horiz_rounded, 'Mais'),
            ],
            background: AppColors.inkSoft,
            activeBackground: AppColors.teal,
            activeForeground: AppColors.ink,
            inactiveForeground: const Color(0xFFD3CFE6),
            borderColor: AppColors.inkLine,
          ),
        ),
      ),
    );
  }
}
