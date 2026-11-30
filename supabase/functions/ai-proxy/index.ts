import { withSupabase } from 'npm:@supabase/server@1.9.2';

const upstreamUrl = (Deno.env.get('AI_UPSTREAM_URL') ?? '').replace(/\/+$/, '');
const upstreamKey = Deno.env.get('AI_UPSTREAM_KEY') ?? '';
const upstreamModel = Deno.env.get('AI_UPSTREAM_MODEL') ?? '';
const maxOutputTokens = Number(Deno.env.get('AI_MAX_OUTPUT_TOKENS') ?? '4096');
const maxRequestBytes = 200_000;
const requiredPermission = 'reports';

function errorResponse(status: number, message: string) {
  return Response.json({ error: { message } }, { status });
}

function upstreamHeaders() {
  return {
    'Content-Type': 'application/json',
    ...(upstreamKey ? { Authorization: `Bearer ${upstreamKey}` } : {}),
  };
}

function listModels() {
  return Response.json({
    object: 'list',
    data: [{ id: upstreamModel, object: 'model', owned_by: 'psico-doc' }],
  });
}

async function chatCompletions(req: Request) {
  const raw = await req.text();
  if (raw.length > maxRequestBytes) {
    return errorResponse(413, 'requisição grande demais');
  }

  let body: Record<string, unknown>;
  try {
    body = JSON.parse(raw);
  } catch {
    return errorResponse(400, 'JSON inválido');
  }

  const requestedTokens = Number(body.max_tokens ?? body.max_completion_tokens);
  const upstreamBody = {
    ...body,
    model: upstreamModel,
    stream: false,
    max_tokens: Number.isFinite(requestedTokens)
      ? Math.min(requestedTokens, maxOutputTokens)
      : maxOutputTokens,
  };
  delete upstreamBody.max_completion_tokens;

  const upstream = await fetch(`${upstreamUrl}/chat/completions`, {
    method: 'POST',
    headers: upstreamHeaders(),
    body: JSON.stringify(upstreamBody),
  });

  return new Response(upstream.body, {
    status: upstream.status,
    headers: { 'Content-Type': 'application/json' },
  });
}

export default {
  fetch: withSupabase({ auth: 'user' }, async (req, ctx) => {
    if (!upstreamUrl || !upstreamModel) {
      return errorResponse(500, 'proxy da IA não configurado');
    }
    if (ctx.jwtClaims?.is_anonymous) {
      return errorResponse(403, 'faça login para usar a IA');
    }

    const { data: role, error } = await ctx.supabase
      .from('roles')
      .select('permissions')
      .eq('id', ctx.userClaims!.id)
      .maybeSingle();
    if (error) return errorResponse(500, 'não foi possível ler as permissões');
    if (!role?.permissions?.includes(requiredPermission)) {
      return errorResponse(403, 'sem permissão para usar a IA');
    }

    const path = new URL(req.url).pathname;
    if (req.method === 'GET' && path.endsWith('/models')) return listModels();
    if (req.method === 'POST' && path.endsWith('/chat/completions')) {
      return chatCompletions(req);
    }
    return errorResponse(404, 'rota não encontrada');
  }),
};
