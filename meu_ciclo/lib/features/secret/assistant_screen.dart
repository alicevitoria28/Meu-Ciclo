import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../data/database.dart';
import '../../services/sos_service.dart';

class _Msg {
  final String text;
  final bool mine;
  final bool action; // mostra botões de ajuda
  _Msg(this.text, this.mine, {this.action = false});
}

/// Assistente acolhedora. Só responde ao que a vítima escreve e, a partir disso,
/// pergunta se ela precisa de ajuda. Gera o rascunho de boletim com as provas do app.
/// Hoje roda 100% local (regras). Para usar um LLM de verdade, troque [_reply] por uma
/// chamada ao SEU back-end (nunca coloque a chave da API dentro do app).
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _c = TextEditingController();
  final _scroll = ScrollController();
  final _msgs = <_Msg>[
    _Msg('Oi. Eu estou aqui para te ouvir e ajudar, sem julgamentos. Pode me contar o que está acontecendo, no seu tempo.', false),
  ];
  bool _offeredHelp = false;

  static const _danger = ['matar', 'morte', 'arma', 'faca', 'estrangul', 'sufoc', 'socorro', 'perigo agora', 'vai me matar'];
  static const _abuse = ['bate', 'bateu', 'apanh', 'agred', 'soc', 'empurr', 'ameaç', 'ameac', 'medo', 'grita', 'humilha', 'xinga', 'controla', 'proíbe', 'proibe', 'ciúme', 'ciume', 'forçou', 'forcou', 'estupr', 'abus', 'violên', 'violen'];

  bool _has(String t, List<String> keys) => keys.any(t.contains);

  Future<void> _send() async {
    final text = _c.text.trim();
    if (text.isEmpty) return;
    _c.clear();
    setState(() => _msgs.add(_Msg(text, true)));
    _scrollDown();
    await Future.delayed(const Duration(milliseconds: 250));
    final r = await _reply(text.toLowerCase());
    if (mounted) setState(() => _msgs.add(r));
    _scrollDown();
  }

  Future<_Msg> _reply(String t) async {
    if (_has(t, ['boletim', 'b.o', 'registrar ocorrência', 'registrar ocorrencia', 'denunciar', 'delegacia'])) {
      return _Msg(await _boletim(), false);
    }
    if (_offeredHelp && _has(t, ['sim', 'preciso', 'quero', 'por favor'])) {
      _offeredHelp = false;
      return _Msg('Tudo bem. Posso te ajudar de duas formas agora. Se estiver em perigo imediato, ligue para a polícia. Se quiser, também monto um rascunho de boletim com as provas que você guardou.', false, action: true);
    }
    if (_has(t, _danger)) {
      _offeredHelp = true;
      return _Msg('Sinto muito que você esteja passando por isso. O que você descreveu é muito sério e a sua segurança vem primeiro. Se há perigo agora, ligue para o 190. Você precisa de ajuda agora?', false, action: true);
    }
    if (_has(t, _abuse)) {
      _offeredHelp = true;
      return _Msg('Obrigada por confiar em mim. Isso que você descreve não é culpa sua e é uma forma de violência. Você precisa de ajuda neste momento? Posso te orientar, acionar a polícia ou preparar um boletim com as provas guardadas.', false);
    }
    if (_has(t, ['obrigada', 'valeu'])) return _Msg('Estou aqui sempre que precisar. Cuide-se.', false);
    return _Msg('Entendi. Quer me contar mais sobre o que aconteceu? Se preferir, posso explicar seus direitos ou como registrar um boletim.', false);
  }

  Future<String> _boletim() async {
    final db = AppDatabase.instance;
    final occ = await db.occurrences();
    final ev = await db.evidences();
    final f = DateFormat('dd/MM/y HH:mm');
    final b = StringBuffer()
      ..writeln('RASCUNHO PARA BOLETIM DE OCORRÊNCIA (Lei Maria da Penha)')
      ..writeln('Gerado em ${f.format(DateTime.now())}\n')
      ..writeln('Fatos registrados:');
    if (occ.isEmpty) {
      b.writeln('- Nenhuma ocorrência registrada no app. Descreva com suas palavras: o que aconteceu, quando, onde e quem fez.');
    }
    for (final o in occ.reversed) {
      b.writeln('- ${f.format(o.date)} | ${o.kind} | gravidade ${o.severity}/5: ${o.description}');
    }
    b.writeln('\nProvas guardadas no aplicativo (${ev.length}):');
    for (final e in ev.reversed) {
      b.writeln('- ${e.type == 'foto' ? 'Foto' : 'Áudio'} "${e.title}" em ${f.format(e.createdAt)}'
          '${e.lat != null ? ' (local ${e.lat!.toStringAsFixed(4)}, ${e.lng!.toStringAsFixed(4)})' : ''}');
    }
    b.writeln('\nDica: leve este texto, documento com foto e as provas ao atender. Você pode pedir medidas protetivas de urgência.');
    return b.toString();
  }

  void _scrollDown() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.animateTo(_scroll.position.maxScrollExtent + 200, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      });

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Expanded(
        child: ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.all(16),
          itemCount: _msgs.length,
          itemBuilder: (_, i) {
            final m = _msgs[i];
            return Column(crossAxisAlignment: m.mine ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .8),
                decoration: BoxDecoration(
                  color: m.mine ? AppColors.teal : AppColors.inkCard,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: Radius.circular(m.mine ? 18 : 4),
                    bottomRight: Radius.circular(m.mine ? 4 : 18),
                  ),
                ),
                child: SelectableText(m.text, style: TextStyle(color: m.mine ? AppColors.ink : Colors.white, height: 1.4)),
              ),
              if (!m.mine && m.text.startsWith('RASCUNHO'))
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: m.text));
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Texto copiado.')));
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: const Text('Copiar texto'),
                ),
              if (m.action)
                Wrap(spacing: 8, children: [
                  ActionChip(avatar: const Icon(Icons.call_rounded, size: 18), label: const Text('Ligar 190'), onPressed: SosService.callPolice),
                  ActionChip(
                    avatar: const Icon(Icons.description_rounded, size: 18),
                    label: const Text('Gerar boletim'),
                    onPressed: () async {
                      final text = await _boletim();
                      if (mounted) setState(() => _msgs.add(_Msg(text, false)));
                      _scrollDown();
                    },
                  ),
                ]),
            ]);
          },
        ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _c,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Escreva aqui...'),
                onSubmitted: (_) => _send(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(onPressed: _send, icon: const Icon(Icons.send_rounded)),
          ]),
        ),
      ),
    ]);
  }
}
