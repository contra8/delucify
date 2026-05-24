import type { AiProvider, SummarizeResponse } from './types';

type OpenAIEnv = {
	OPENAI_API_KEY: string;
	OPENAI_BASE_URL?: string;
	OPENAI_TRANSCRIBE_MODEL?: string;
	OPENAI_SUMMARY_MODEL?: string;
};

export class OpenAiProvider implements AiProvider {
	constructor(private readonly env: OpenAIEnv) {
		if (!env.OPENAI_API_KEY) {
			throw new Error('Missing OPENAI_API_KEY');
		}
	}

	async transcribeAndSummarize(file: File): Promise<SummarizeResponse> {
		const transcript = await this.transcribe(file);
		const summary = await this.summarize(transcript);
		return { transcript, summary };
	}

	private get baseUrl(): string {
		return this.env.OPENAI_BASE_URL ?? 'https://api.openai.com/v1';
	}

	private get transcribeModel(): string {
		return this.env.OPENAI_TRANSCRIBE_MODEL ?? 'whisper-1';
	}

	private get summaryModel(): string {
		return this.env.OPENAI_SUMMARY_MODEL ?? 'gpt-4o-mini';
	}

	private async transcribe(file: File): Promise<string> {
		const url = `${this.baseUrl}/audio/transcriptions`;
		const uploadName = normalizeAudioFilename(file.name || 'audio', file.type);
		const uploadType = guessSupportedMimeType(uploadName, file.type);
		await assertLikelySupportedContainer(uploadName, file);

		// Wrangler/Miniflare may surface uploads with a generic type; force a useful one.
		const hasUsefulType =
			file.type && file.type.length > 0 && file.type !== 'application/octet-stream';
		const uploadFile = hasUsefulType
			? file
			: new File([file], uploadName, { type: uploadType });

		console.log(
			`[openai] upload name=${uploadName} type=${uploadFile.type || '(none)'} size=${uploadFile.size}`,
		);

		const form = new FormData();
		form.set('model', this.transcribeModel);
		form.set('file', uploadFile, uploadName);
		form.set('response_format', 'text');

		const res = await fetch(url, {
			method: 'POST',
			headers: {
				Authorization: `Bearer ${this.env.OPENAI_API_KEY}`,
			},
			body: form,
		});

		if (!res.ok) {
			throw new Error(`OpenAI transcription failed: ${res.status} ${await res.text()}`);
		}

		return (await res.text()).trim();
	}

	private async summarize(transcript: string): Promise<string> {
		const url = `${this.baseUrl}/chat/completions`;

		const payload = {
			model: this.summaryModel,
			messages: [
				{
					role: 'system',
					content:
						'Du fasst Sprachnachrichten auf Deutsch kurz und strukturiert zusammen. Antworte ohne Einleitung.',
				},
				{
					role: 'user',
					content:
						["Fasse die folgende Transkription zusammen:",
						 "- 5 wichtigste Punkte",
						 "- To-dos (mit Verantwortlichen falls genannt)",
						 "- Termine/Zahlen/Namen separat",
						 "\nText:\n" + transcript,
						].join('\n'),
				},
			],
			temperature: 0.2,
		};

		const res = await fetch(url, {
			method: 'POST',
			headers: {
				Authorization: `Bearer ${this.env.OPENAI_API_KEY}`,
				'Content-Type': 'application/json',
			},
			body: JSON.stringify(payload),
		});

		if (!res.ok) {
			throw new Error(`OpenAI summary failed: ${res.status} ${await res.text()}`);
		}

		const data = (await res.json()) as any;
		const content = data?.choices?.[0]?.message?.content;
		if (typeof content !== 'string') {
			throw new Error('OpenAI summary: unexpected response');
		}
		return content.trim();
	}
}

function normalizeAudioFilename(name: string, mimeType?: string): string {
	const lower = name.toLowerCase();

	// WhatsApp voice notes are commonly stored as OPUS; OpenAI expects OGG container extensions.
	if (lower.endsWith('.opus')) {
		return name.replace(/\.opus$/i, '.ogg');
	}

	if (mimeType) {
		const mt = mimeType.toLowerCase();
		if ((mt.includes('ogg') || mt.includes('opus')) &&
			!(lower.endsWith('.ogg') || lower.endsWith('.oga'))) {
			return `${name}.ogg`;
		}
	}

	return name;
}

function guessSupportedMimeType(name: string, fallback?: string): string {
	const lower = name.toLowerCase();

	if (lower.endsWith('.ogg') || lower.endsWith('.oga') || lower.endsWith('.opus')) {
		return 'audio/ogg';
	}
	if (lower.endsWith('.wav')) return 'audio/wav';
	if (lower.endsWith('.mp3')) return 'audio/mpeg';
	if (lower.endsWith('.m4a') || lower.endsWith('.mp4')) return 'audio/mp4';
	if (lower.endsWith('.webm')) return 'audio/webm';
	if (fallback && fallback.length > 0) return fallback;
	return 'application/octet-stream';
}

async function assertLikelySupportedContainer(name: string, file: File): Promise<void> {
	const lower = name.toLowerCase();
	if (!lower.endsWith('.ogg') && !lower.endsWith('.oga') && !lower.endsWith('.opus')) {
		return;
	}

	// OpenAI accepts OGG containers. Some "*.opus" files are raw OPUS (no OGG header).
	// We check for the "OggS" magic bytes.
	const head = await file.slice(0, 4).arrayBuffer();
	const bytes = new Uint8Array(head);
	const isOgg = bytes.length === 4 &&
		bytes[0] === 0x4f && // O
		bytes[1] === 0x67 && // g
		bytes[2] === 0x67 && // g
		bytes[3] === 0x53;   // S

	if (!isOgg) {
		throw new Error(
			'Audio format not supported by OpenAI: file is not an OGG container. ' +
			'Please convert the WhatsApp .opus to .ogg/.m4a/.wav before upload (transcoding needed).',
		);
	}

	// If it is OGG, check if it likely contains Opus.
	const head2 = await file.slice(0, 128).arrayBuffer();
	const bytes2 = new Uint8Array(head2);
	const asString = new TextDecoder().decode(bytes2);
	if (!asString.includes('OpusHead')) {
		console.log('[openai] OGG container detected but OpusHead not found in first 128 bytes');
	}
}
