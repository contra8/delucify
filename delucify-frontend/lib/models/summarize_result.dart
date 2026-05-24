class SummarizeResult {
  const SummarizeResult({
    required this.transcript,
    required this.summary,
  });

  final String transcript;
  final String summary;

  factory SummarizeResult.fromJson(Map<String, dynamic> json) {
    return SummarizeResult(
      transcript: (json['transcript'] as String?) ?? '',
      summary: (json['summary'] as String?) ?? '',
    );
  }
}
