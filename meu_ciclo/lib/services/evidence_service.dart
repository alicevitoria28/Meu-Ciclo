import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

import '../data/database.dart';
import '../data/models.dart';
import 'crypto_service.dart';
import 'sos_service.dart';

/// Fotos e áudios são criptografados e guardados na pasta privada do app.
/// Nunca vão para a galeria. O arquivo original (temporário) é apagado logo depois.
class EvidenceService {
  final _picker = ImagePicker();
  final _recorder = AudioRecorder();
  String? _recordingPath;

  Future<String> _vault() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'vault'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  Future<Evidence?> takePhoto(String title) async {
    final x = await _picker.pickImage(source: ImageSource.camera, imageQuality: 72, maxWidth: 1600);
    if (x == null) return null;
    return _store(await x.readAsBytes(), 'foto', title, originalPath: x.path);
  }

  Future<Evidence?> pickPhoto(String title) async {
    final x = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 72, maxWidth: 1600);
    if (x == null) return null;
    return _store(await x.readAsBytes(), 'foto', title);
  }

  Future<bool> startRecording() async {
    if (!await _recorder.hasPermission()) return false;
    final tmp = await getTemporaryDirectory();
    _recordingPath = p.join(tmp.path, '${const Uuid().v4()}.m4a');
    await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: _recordingPath!);
    return true;
  }

  Future<bool> get isRecording => _recorder.isRecording();

  Future<Evidence?> stopRecording(String title) async {
    final path = await _recorder.stop();
    if (path == null) return null;
    final bytes = await File(path).readAsBytes();
    return _store(bytes, 'audio', title, originalPath: path);
  }

  // Guarda o conteúdo cifrado e seus metadados; o original temporário é removido após a cifra.
  Future<Evidence> _store(Uint8List bytes, String type, String title, {String? originalPath}) async {
    final pos = await SosService.currentPosition();
    final dest = p.join(await _vault(), '${const Uuid().v4()}.enc');
    await CryptoService.instance.encryptToFile(bytes, dest);
    if (originalPath != null) {
      try {
        await File(originalPath).delete();
      } catch (_) {}
    }
    final ev = Evidence(
      type: type,
      title: title.isEmpty ? (type == 'foto' ? 'Foto' : 'Áudio') : title,
      path: dest,
      createdAt: DateTime.now(),
      lat: pos?.latitude,
      lng: pos?.longitude,
    );
    await AppDatabase.instance.addEvidence(ev);
    return ev;
  }

  Future<Uint8List> read(Evidence e) => CryptoService.instance.decryptFile(e.path);

  Future<void> remove(Evidence e) async {
    try {
      await File(e.path).delete();
    } catch (_) {}
    await AppDatabase.instance.deleteEvidence(e.id!);
  }

  void dispose() => _recorder.dispose();
}
