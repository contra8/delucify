import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../models/summarize_result.dart';
import '../services/delucify_api.dart';
import '../services/shared_audio_receiver.dart';
import '../services/ios_shared_audio_receiver.dart';
import 'result_screen.dart';

class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  static const _defaultBackendBaseUrl =
      'https://delucify-backend.delucify.workers.dev'; // http://100.116.80.83:8787';

  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _consumeSharedAudioIfAny();
  }

  Future<void> _consumeSharedAudioIfAny() async {
    if (kIsWeb) return;

    try {
      final String? path = defaultTargetPlatform == TargetPlatform.iOS
          ? await IosSharedAudioReceiver.consumeInitialSharedPath()
          : await SharedAudioReceiver.consumeInitialSharedPath();
      if (!mounted) return;
      if (path == null || path.isEmpty) return;

      final String filename =
          (defaultTargetPlatform == TargetPlatform.iOS
              ? await IosSharedAudioReceiver.consumeInitialSharedFilename()
              : await SharedAudioReceiver.consumeInitialSharedFilename()) ??
          'audio';

      await _summarizeFromPath(filename: filename, path: path);
    } catch (_) {
      // ignore
    }
  }

  Future<void> _summarizeFromPath({
    required String filename,
    required String path,
  }) async {
    debugPrint('----------------------------------- filename=$filename');
    debugPrint('----------------------------------- path=$path');
    // debugger(when: true);
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final api = DelucifyApi(baseUrl: _defaultBackendBaseUrl);
      final summary = await api.summarizeAudioPath(
        filename: filename,
        path: path,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => ResultScreen(result: summary)));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _pickAndSummarize() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        withData: kIsWeb,
        type: FileType.custom,
        allowedExtensions: const ['opus', 'ogg', 'm4a', 'mp3', 'wav'],
      );

      if (!mounted) return;

      if (result == null || result.files.isEmpty) {
        setState(() => _busy = false);
        return;
      }

      final file = result.files.single;
      final api = DelucifyApi(baseUrl: _defaultBackendBaseUrl);

      final SummarizeResult summary;
      if (kIsWeb) {
        final Uint8List? bytes = file.bytes;
        if (bytes == null) {
          throw Exception('No file bytes available');
        }

        summary = await api.summarizeAudio(filename: file.name, bytes: bytes);
      } else {
        final String? path = file.path;
        if (path == null || path.isEmpty) {
          throw Exception('No file path available');
        }

        summary = await api.summarizeAudioPath(filename: file.name, path: path);
      }
      if (!mounted) return;

      setState(() => _busy = false);

      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => ResultScreen(result: summary)));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Delucify')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Pick a voice note file, upload it to your backend, and get a summary.',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _pickAndSummarize,
              child: Text(_busy ? 'Working…' : 'Pick audio file'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
