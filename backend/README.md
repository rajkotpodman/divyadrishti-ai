# DivyaDrishti AI — Option A Backend Proxy (Cloudflare Worker)

This lightweight Cloudflare Worker powers **Option A (1-Click Google Browser Login + Backend Proxy)** so Play Store users never need to paste API keys.

## Features
- `GET /api/auth/google` & `GET /api/auth/google/callback`: Google OAuth 2.0 browser sign-in redirecting to `divyadrishti://callback`.
- `POST /api/ai/generate`:
  - **Google Gemini (Default & Compulsory)**: Dynamically discovers available `generateContent` models via `/v1beta/models` (no hardcoded Gemini model).
  - **Optional Freemium Providers**: OpenRouter, Groq, DeepSeek, Cerebras, Mistral, Hugging Face with automatic fallback to Gemini.

## Deploy Commands

```bash
cd backend
npx wrangler login
npx wrangler secret put GOOGLE_CLIENT_ID
npx wrangler secret put GOOGLE_CLIENT_SECRET
npx wrangler secret put SESSION_SECRET
npx wrangler secret put GEMINI_API_KEY
# Optional providers:
npx wrangler secret put OPENROUTER_API_KEY
npx wrangler secret put GROQ_API_KEY
npx wrangler secret put DEEPSEEK_API_KEY
npx wrangler secret put CEREBRAS_API_KEY
npx wrangler secret put MISTRAL_API_KEY
npx wrangler secret put HUGGINGFACE_API_KEY

npx wrangler deploy
```
