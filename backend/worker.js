/**
 * DivyaDrishti AI — Option A Backend Proxy (Cloudflare Worker)
 * Handles 1-Click Google Browser Login -> divyadrishti://callback
 * and routes Gemini (auto-model discovery) + optional freemium AI providers.
 */
export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === 'OPTIONS') {
      return new Response(null, {
        headers: corsHeaders(),
      });
    }

    if (url.pathname === '/api/auth/google') {
      const redirectUri = `${url.origin}/api/auth/google/callback`;
      const appCallback =
        url.searchParams.get('redirect_uri') || 'divyadrishti://callback';
      const googleAuthUrl = new URL('https://accounts.google.com/o/oauth2/v2/auth');
      googleAuthUrl.searchParams.set('client_id', env.GOOGLE_CLIENT_ID);
      googleAuthUrl.searchParams.set('redirect_uri', redirectUri);
      googleAuthUrl.searchParams.set('response_type', 'code');
      googleAuthUrl.searchParams.set('scope', 'openid email profile');
      googleAuthUrl.searchParams.set('state', appCallback);
      return Response.redirect(googleAuthUrl.toString(), 302);
    }

    if (url.pathname === '/api/auth/google/callback') {
      const code = url.searchParams.get('code');
      const appCallback =
        url.searchParams.get('state') || 'divyadrishti://callback';
      if (!code) {
        return new Response('Missing OAuth code', { status: 400 });
      }

      const tokenRes = await fetch('https://oauth2.googleapis.com/token', {
        method: 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams({
          code,
          client_id: env.GOOGLE_CLIENT_ID,
          client_secret: env.GOOGLE_CLIENT_SECRET,
          redirect_uri: `${url.origin}/api/auth/google/callback`,
          grant_type: 'authorization_code',
        }),
      });
      const tokenData = await tokenRes.json();
      if (!tokenData.access_token) {
        return new Response('Google token exchange failed', { status: 401 });
      }

      const userRes = await fetch('https://www.googleapis.com/oauth2/v3/userinfo', {
        headers: { Authorization: `Bearer ${tokenData.access_token}` },
      });
      const user = await userRes.json();

      const sessionToken = await signSessionToken(
        { email: user.email, name: user.name, exp: Date.now() + 30 * 86400 * 1000 },
        env.SESSION_SECRET,
      );

      const target = new URL(appCallback);
      target.searchParams.set('email', user.email || '');
      target.searchParams.set('name', user.name || '');
      target.searchParams.set('session_token', sessionToken);
      target.searchParams.set('provider', 'gemini');
      return Response.redirect(target.toString(), 302);
    }

    if (url.pathname === '/api/ai/generate' && request.method === 'POST') {
      const auth = request.headers.get('Authorization') || '';
      const token = auth.replace(/^Bearer\s+/i, '').trim();
      const verified = await verifySessionToken(token, env.SESSION_SECRET);
      if (!verified) {
        return jsonResponse({ error: 'Unauthorized session' }, 401);
      }

      const body = await request.json();
      const provider = body.provider || 'gemini';
      const model = body.model || 'auto';
      const systemPrompt = body.systemPrompt || '';
      const userPrompt = body.userPrompt || '';
      const images = body.images || [];

      try {
        const text = await callProvider(
          provider,
          model,
          systemPrompt,
          userPrompt,
          images,
          env,
        );
        return jsonResponse({ text, provider });
      } catch (err) {
        // Automatic fallback to compulsory Gemini
        if (provider !== 'gemini' && env.GEMINI_API_KEY) {
          const text = await callGeminiAuto(
            systemPrompt,
            userPrompt,
            images,
            env.GEMINI_API_KEY,
          );
          return jsonResponse({
            text,
            provider: 'gemini',
            fallbackFrom: provider,
          });
        }
        return jsonResponse({ error: String(err) }, 502);
      }
    }

    return jsonResponse({ status: 'DivyaDrishti AI Proxy Ready' }, 200);
  },
};

async function discoverGeminiModel(apiKey) {
  const res = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models?key=${apiKey}`,
  );
  if (res.ok) {
    const data = await res.json();
    const candidates = (data.models || []).filter(
      (m) =>
        (m.supportedGenerationMethods || []).includes('generateContent') &&
        (m.name || '').includes('gemini') &&
        !(m.name || '').includes('embedding'),
    );
    if (candidates.length > 0) {
      const preferred =
        candidates.find((m) => m.name.includes('flash')) || candidates[0];
      return preferred.name.replace('models/', '');
    }
  }
  return 'gemini-flash-latest';
}

async function callGeminiAuto(systemPrompt, userPrompt, images, apiKey) {
  const model = await discoverGeminiModel(apiKey);
  const parts = [{ text: `${systemPrompt}\n\n${userPrompt}` }];
  for (const img of images) {
    parts.push({ text: `Image [${img.label}]:` });
    parts.push({
      inlineData: {
        mimeType: img.mimeType || 'image/jpeg',
        data: img.data,
      },
    });
  }

  const res = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${apiKey}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ contents: [{ role: 'user', parts }] }),
    },
  );
  if (!res.ok) throw new Error(`Gemini ${res.status}: ${await res.text()}`);
  const data = await res.json();
  return (data.candidates?.[0]?.content?.parts || [])
    .map((p) => p.text || '')
    .join('\n')
    .trim();
}

async function callProvider(provider, model, systemPrompt, userPrompt, images, env) {
  if (provider === 'gemini') {
    return callGeminiAuto(systemPrompt, userPrompt, images, env.GEMINI_API_KEY);
  }

  const endpoints = {
    openrouter: ['https://openrouter.ai/api/v1/chat/completions', env.OPENROUTER_API_KEY],
    groq: ['https://api.groq.com/openai/v1/chat/completions', env.GROQ_API_KEY],
    deepseek: ['https://api.deepseek.com/chat/completions', env.DEEPSEEK_API_KEY],
    cerebras: ['https://api.cerebras.ai/v1/chat/completions', env.CEREBRAS_API_KEY],
    mistral: ['https://api.mistral.ai/v1/chat/completions', env.MISTRAL_API_KEY],
    huggingface: ['https://router.huggingface.co/v1/chat/completions', env.HUGGINGFACE_API_KEY],
  };

  const target = endpoints[provider];
  if (!target || !target[1]) {
    throw new Error(`Provider ${provider} not configured on proxy`);
  }

  const [endpointUrl, apiKey] = target;
  const userContent =
    images.length > 0 && (provider === 'openrouter' || provider === 'groq' || provider === 'mistral')
      ? [
          { type: 'text', text: userPrompt },
          ...images.map((img) => ({
            type: 'image_url',
            image_url: { url: `data:${img.mimeType || 'image/jpeg'};base64,${img.data}` },
          })),
        ]
      : userPrompt;

  const res = await fetch(endpointUrl, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${apiKey}`,
    },
    body: JSON.stringify({
      model,
      messages: [
        { role: 'system', content: systemPrompt },
        { role: 'user', content: userContent },
      ],
    }),
  });
  if (!res.ok) throw new Error(`${provider} ${res.status}: ${await res.text()}`);
  const data = await res.json();
  return data.choices[0].message.content.trim();
}

async function signSessionToken(payload, secret) {
  const data = btoa(JSON.stringify(payload));
  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(secret || 'dev-secret'),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const sig = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(data));
  const sigHex = Array.from(new Uint8Array(sig))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
  return `${data}.${sigHex}`;
}

async function verifySessionToken(token, secret) {
  if (!token || !token.includes('.')) return null;
  const [data, sigHex] = token.split('.');
  const expected = await signSessionToken(JSON.parse(atob(data)), secret);
  if (expected.split('.')[1] !== sigHex) return null;
  const parsed = JSON.parse(atob(data));
  if (parsed.exp && Date.now() > parsed.exp) return null;
  return parsed;
}

function corsHeaders() {
  return {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
  };
}

function jsonResponse(obj, status = 200) {
  return new Response(JSON.stringify(obj), {
    status,
    headers: { 'Content-Type': 'application/json', ...corsHeaders() },
  });
}
