import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/summarize_result.dart';

class DelucifyApi {
  DelucifyApi({required this.baseUrl, http.Client? client})
    : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  Future<SummarizeResult> summarizeAudioPath({
    required String filename,
    required String path,
  }) async {
    final uri = Uri.parse(baseUrl).resolve('/transcribe-and-summarize');

    final request = http.MultipartRequest('POST', uri)
      ..fields['filename'] = filename
      ..files.add(
        await http.MultipartFile.fromPath('file', path, filename: filename),
      );

    final streamed = await _client.send(request);
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Backend error ${response.statusCode}: ${response.body}');
    }

    final jsonBody = jsonDecode(response.body) as Map<String, dynamic>;
    return SummarizeResult.fromJson(jsonBody);
  }

  Future<SummarizeResult> summarizeAudio({
    required String filename,
    required Uint8List bytes,
  }) async {
    final uri = Uri.parse(baseUrl).resolve('/transcribe-and-summarize');

    final request = http.MultipartRequest('POST', uri)
      ..fields['filename'] = filename
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: filename),
      );

    final streamed = await _client.send(request);
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Backend error ${response.statusCode}: ${response.body}');
    }

    final jsonBody = jsonDecode(response.body) as Map<String, dynamic>;
    return SummarizeResult.fromJson(jsonBody);
  }
}
