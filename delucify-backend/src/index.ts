/**
 * Welcome to Cloudflare Workers! This is your first worker.
 *
 * - Run `npm run dev` in your terminal to start a development server
 * - Open a browser tab at http://localhost:8787/ to see your worker in action
 * - Run `npm run deploy` to publish your worker
 *
 * Bind resources to your worker in `wrangler.jsonc`. After adding bindings, a type definition for the
 * `Env` object can be regenerated with `npm run cf-typegen`.
 *
 * Learn more at https://developers.cloudflare.com/workers/
 */

import { MockProvider } from './providers/mock_provider';
import { OpenAiProvider } from './providers/openai_provider';
import type { AiProvider } from './providers/types';

export default {
	async fetch(request, env, ctx): Promise<Response> {
		const url = new URL(request.url);

		if (url.pathname === '/transcribe-and-summarize' && request.method === 'POST') {
			try {
				const contentType = request.headers.get('content-type') ?? '';
				if (!contentType.toLowerCase().includes('multipart/form-data')) {
					return new Response('Expected multipart/form-data', { status: 400 });
				}

				const form = await request.formData();
				const file = form.get('file');
				if (!(file instanceof File)) {
					return new Response('Missing field "file"', { status: 400 });
				}
				const filenameField = form.get('filename');
				const preferredFilename = typeof filenameField === 'string' ? filenameField : undefined;
				const finalFile = preferredFilename
					? new File([file], preferredFilename, { type: file.type })
					: file;

				const provider = getProvider(env);
				const result = await provider.transcribeAndSummarize(finalFile);
				return Response.json(result);
			} catch (err) {
				console.error('[transcribe-and-summarize] unhandled error', err);
				const message = err instanceof Error ? err.message : String(err);
				return new Response(`Backend error: ${message}`, { status: 500 });
			}
		}

		return new Response('Hello World!');
	},
} satisfies ExportedHandler<Env>;

function getProvider(env: Env): AiProvider {
	// Modular: switch provider via env vars later.
	// For now: if OPENAI_API_KEY exists use OpenAI, otherwise use mock.
	if (typeof env.OPENAI_API_KEY === 'string' && env.OPENAI_API_KEY.length > 0) {
		return new OpenAiProvider({
			OPENAI_API_KEY: env.OPENAI_API_KEY,
			OPENAI_BASE_URL: env.OPENAI_BASE_URL,
			OPENAI_TRANSCRIBE_MODEL: env.OPENAI_TRANSCRIBE_MODEL,
			OPENAI_SUMMARY_MODEL: env.OPENAI_SUMMARY_MODEL,
		});
	}

	return new MockProvider();
}
