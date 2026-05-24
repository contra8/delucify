import 'package:flutter/material.dart';

import '../models/summarize_result.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.result});

  final SummarizeResult result;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Result'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            const Text('Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SelectableText(result.summary.isEmpty ? '(empty)' : result.summary),
            const SizedBox(height: 24),
            const Text('Transcript', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SelectableText(result.transcript.isEmpty ? '(empty)' : result.transcript),
          ],
        ),
      ),
    );
  }
}
