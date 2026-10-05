import { createSupabaseContext } from 'npm:@supabase/server@^1'
import { createClient } from 'npm:@supabase/supabase-js@2'
import { corsHeaders } from 'npm:@supabase/supabase-js@2/cors'

// ================================================================
// ENHANCEMENTS:
// - Centralized admin client creation
// - Structured logging with request IDs
// - Input validation (userId format)
// - Consistent error responses
// - Environment variable check at startup
// ================================================================

// Validate required env vars at startup
const SUPABASE_URL = Deno.env.get('SUPABASE_URL')
if (!SUPABASE_URL) {
  console.error('FATAL: SUPABASE_URL environment variable is not set')
  Deno.exit(1)
}

function createAdminClient() {
  const serviceRoleKey = Deno.env.get('SERVICE_ROLE_KEY')
  if (!serviceRoleKey) {
    throw new Error('SERVICE_ROLE_KEY environment variable is not set')
  }
  return createClient(SUPABASE_URL, serviceRoleKey, {
    auth: { persistSession: false },
  })
}

function jsonResponse(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'no-store',
    },
  })
}

function isValidUUID(uuid: string): boolean {
  const uuidRegex = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i
  return uuidRegex.test(uuid)
}

Deno.serve(async (req: Request) => {
  const requestId = crypto.randomUUID()
  console.log(`[${requestId}] get-profile invoked`)

  // CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response(null, { status: 204, headers: corsHeaders })
  }

  // Validate user JWT
  const { data: ctx, error: authError } = await createSupabaseContext(req, { auth: 'user' })
  if (authError) {
    console.error(`[${requestId}] Authentication failed:`, { code: authError.code, message: authError.message })
    return jsonResponse({ error: 'Authentication required' }, authError.status ?? 401)
  }

  // Only POST allowed
  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed' }, 405)
  }

  try {
    const body = await req.json().catch(() => null)
    if (!body || typeof body !== 'object') {
      return jsonResponse({ error: 'Invalid request body' }, 400)
    }

    const authenticatedUserId = ctx.userClaims?.id
    const requestedUserId = typeof body?.userId === 'string' ? body.userId.trim() : ''

    if (!authenticatedUserId) {
      return jsonResponse({ error: 'Authentication required' }, 401)
    }
    if (!requestedUserId) {
      return jsonResponse({ error: 'userId is required' }, 400)
    }
    if (!isValidUUID(requestedUserId)) {
      return jsonResponse({ error: 'Invalid userId format' }, 400)
    }
    if (requestedUserId !== authenticatedUserId) {
      return jsonResponse({ error: 'Forbidden' }, 403)
    }

    // Create admin client
    let supabaseAdmin
    try {
      supabaseAdmin = createAdminClient()
    } catch (err) {
      console.error(`[${requestId}] Failed to create admin client:`, err)
      return jsonResponse({ error: 'Internal server error' }, 500)
    }

    const { data, error } = await supabaseAdmin
      .from('profiles')
      .select('role, display_name, avatar_url, email')
      .eq('id', authenticatedUserId)
      .maybeSingle()

    if (error) {
      console.error(`[${requestId}] Query failed:`, {
        code: error.code,
        message: error.message,
        details: error.details,
        hint: error.hint,
      })
      return jsonResponse({ error: 'Failed to read profile' }, 500)
    }

    if (!data) {
      console.warn(`[${requestId}] Profile not found for user ${authenticatedUserId}`)
      return jsonResponse({ error: 'Profile not found' }, 404)
    }

    console.log(`[${requestId}] Profile retrieved successfully for ${data.email}`)
    return jsonResponse(data)
  } catch (error) {
    console.error(`[${requestId}] Unexpected error:`, error)
    return jsonResponse({ error: 'Internal server error' }, 500)
  }
})