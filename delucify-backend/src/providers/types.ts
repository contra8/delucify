export type SummarizeResponse = {
	transcript: string;
	summary: string;
};

export interface AiProvider {
	transcribeAndSummarize(file: File): Promise<SummarizeResponse>;
}
