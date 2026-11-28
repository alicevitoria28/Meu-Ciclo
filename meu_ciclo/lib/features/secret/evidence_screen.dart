import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../data/database.dart';
import '../../data/models.dart';
import '../../services/evidence_service.dart';
import 'occurrences_view.dart';

/// "Provas": fotos e áudios criptografados + diário de ocorrências, na mesma tela.
class EvidenceHub extends StatelessWidget {
  const EvidenceHub({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(color: AppColors.inkSoft, borderRadius: BorderRadius.circular(18)),
          child: TabBar(
            dividerColor: Colors.transparent,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(color: AppColors.teal, borderRadius: BorderRadius.circular(14)),
            labelColor: AppColors.ink,
            unselectedLabelColor: const Color(0xFFD3CFE6),
            labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
            splashBorderRadius: BorderRadius.circular(14),
            tabs: const [
              Tab(height: 42, icon: null, text: 'Fotos e áudios'),
              Tab(height: 42, text: 'Diário'),
            ],
          ),
        ),
        const Expanded(child: TabBarView(children: [MediaTab(), OccurrencesView()])),
      ]),
    );
  }
}

class MediaTab extends StatefulWidget {
  const MediaTab({super.key});
  @override
  State<MediaTab> createState() => _MediaTabState();
}

class _MediaTabState extends State<MediaTab> with AutomaticKeepAliveClientMixin {
  final _svc = EvidenceService();
  final _cache = <int, Future<Uint8List>>{}; // miniaturas: decifra uma vez só
  List<Evidence> _items = [];
  bool _recording = false;
  bool _busy = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _svc.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final l = await AppDatabase.instance.evidences();
    if (mounted) setState(() => _items = l);
  }

  void _msg(String s) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(s)));
  }

  Future<String> _askTitle(String hint) async {
    final c = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Descreva a prova'),
        content: TextField(controller: c, decoration: InputDecoration(hintText: hint), autofocus: true),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Salvar'))],
      ),
    );
    return c.text.trim();
  }

  Future<void> _photo(bool camera) async {
    if (_busy) return;
    final title = await _askTitle('Ex.: hematoma no braço, mensagem de ameaça');
    setState(() => _busy = true);
    try {
      final ev = camera ? await _svc.takePhoto(title) : await _svc.pickPhoto(title);
      if (ev != null) {
        _msg('Foto guardada com criptografia.');
        await _load();
      }
    } catch (e) {
      _msg('Não consegui guardar a foto: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleRecord() async {
    try {
      if (!_recording) {
        final ok = await _svc.startRecording();
        if (!ok) return _msg('Permita o uso do microfone para gravar.');
        setState(() => _recording = true);
      } else {
        setState(() => _busy = true);
        final ev = await _svc.stopRecording('Gravação de áudio');
        setState(() {
          _recording = false;
          _busy = false;
        });
        if (ev != null) {
          _msg('Áudio guardado com criptografia.');
          _load();
        }
      }
    } catch (e) {
      if (mounted) setState(() {
        _recording = false;
        _busy = false;
      });
      _msg('Erro na gravação: $e');
    }
  }

  Future<void> _open(Evidence e) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Theme(
        data: secretTheme,
        child: EvidenceViewer(evidence: e, svc: _svc, bytes: _cache.putIfAbsent(e.id!, () => _svc.read(e))),
      ),
    ));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final t = Theme.of(context).textTheme;
    return Stack(children: [
      _items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: AppColors.teal.withValues(alpha: .12), shape: BoxShape.circle),
                    child: const Icon(Icons.lock_rounded, size: 44, color: AppColors.teal),
                  ),
                  const SizedBox(height: 18),
                  Text('Nenhuma prova guardada', style: t.titleLarge),
                  const SizedBox(height: 8),
                  Text('Fotos e áudios ficam criptografados dentro do app e nunca aparecem na galeria.',
                      textAlign: TextAlign.center, style: t.bodyMedium),
                ]),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 200, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: .9),
              itemCount: _items.length,
              itemBuilder: (_, i) => _tile(_items[i]),
            ),
      Positioned(
        left: 16,
        right: 16,
        bottom: 12,
        child: Row(children: [
          Expanded(child: _action(Icons.photo_camera_rounded, 'Câmera', () => _photo(true))),
          const SizedBox(width: 10),
          Expanded(child: _action(Icons.photo_library_rounded, 'Galeria', () => _photo(false))),
          const SizedBox(width: 10),
          Expanded(
            child: _action(
              _recording ? Icons.stop_rounded : Icons.mic_rounded,
              _recording ? 'Parar' : 'Gravar',
              _toggleRecord,
              danger: _recording,
            ),
          ),
        ]),
      ),
      if (_busy)
        const Positioned(top: 8, left: 0, right: 0, child: LinearProgressIndicator(minHeight: 3)),
    ]);
  }

  Widget _action(IconData i, String label, VoidCallback onTap, {bool danger = false}) => FilledButton.icon(
        onPressed: _busy && label != 'Parar' ? null : onTap,
        icon: Icon(i, size: 20),
        label: Text(label),
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          backgroundColor: danger ? AppColors.alert : AppColors.teal,
          foregroundColor: danger ? Colors.white : AppColors.ink,
        ),
      );

  Widget _tile(Evidence e) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(e),
        child: Stack(fit: StackFit.expand, children: [
          if (e.type == 'foto')
            FutureBuilder<Uint8List>(
              future: _cache.putIfAbsent(e.id!, () => _svc.read(e)),
              builder: (_, s) {
                if (s.hasData) return Image.memory(s.data!, fit: BoxFit.cover, cacheWidth: 420, gaplessPlayback: true);
                if (s.hasError) return const Center(child: Icon(Icons.broken_image_rounded, color: AppColors.alert, size: 34));
                return const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)));
              },
            )
          else
            Container(
              color: AppColors.teal.withValues(alpha: .10),
              child: const Center(child: Icon(Icons.graphic_eq_rounded, size: 48, color: AppColors.teal)),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 18, 12, 10),
              decoration: const BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(e.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                Text(DateFormat('d/MM/y HH:mm').format(e.createdAt),
                    style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Tela cheia: foto com zoom (pinça) ou player do áudio.
class EvidenceViewer extends StatefulWidget {
  final Evidence evidence;
  final EvidenceService svc;
  final Future<Uint8List> bytes;
  const EvidenceViewer({super.key, required this.evidence, required this.svc, required this.bytes});
  @override
  State<EvidenceViewer> createState() => _EvidenceViewerState();
}

class _EvidenceViewerState extends State<EvidenceViewer> {
  final _player = AudioPlayer();
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playing = false);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apagar esta prova?'),
        content: const Text('Ela será removida para sempre.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Apagar', style: TextStyle(color: AppColors.alert))),
        ],
      ),
    );
    if (ok == true) {
      await widget.svc.remove(widget.evidence);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.evidence;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(e.title, style: const TextStyle(fontSize: 18, color: Colors.white)),
        actions: [IconButton(onPressed: _delete, icon: const Icon(Icons.delete_outline_rounded, color: AppColors.alert))],
      ),
      body: FutureBuilder<Uint8List>(
        future: widget.bytes,
        builder: (_, s) {
          if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (s.hasError || s.data == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Text('Não consegui abrir esta prova.\n\n${s.error}',
                    textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
              ),
            );
          }
          final bytes = s.data!;
          return Column(children: [
            Expanded(
              child: e.type == 'foto'
                  ? InteractiveViewer(minScale: 1, maxScale: 5, child: Center(child: Image.memory(bytes, fit: BoxFit.contain)))
                  : Center(
                      child: GestureDetector(
                        onTap: () async {
                          if (_playing) {
                            await _player.pause();
                          } else {
                            await _player.play(BytesSource(bytes));
                          }
                          setState(() => _playing = !_playing);
                        },
                        child: Container(
                          width: 150,
                          height: 150,
                          decoration: const BoxDecoration(color: AppColors.teal, shape: BoxShape.circle),
                          child: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 84, color: AppColors.ink),
                        ),
                      ),
                    ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(children: [
                  Text(DateFormat("d 'de' MMMM 'de' y 'às' HH:mm", 'pt_BR').format(e.createdAt),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  if (e.lat != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('Local: ${e.lat!.toStringAsFixed(5)}, ${e.lng!.toStringAsFixed(5)}',
                          style: const TextStyle(color: Colors.white60, fontSize: 12.5)),
                    ),
                ]),
              ),
            ),
          ]);
        },
      ),
    );
  }
}
