import type { AiProvider, SummarizeResponse } from './types';

export class MockProvider implements AiProvider {
	async transcribeAndSummarize(file: File): Promise<SummarizeResponse> {
		return {
			transcript: `(mock transcript) file=${file.name} size=${file.size}`,
			summary: '(mock summary)',
		};
	}
}
