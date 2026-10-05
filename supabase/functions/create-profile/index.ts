import { createSupabaseContext } from 'npm:@supabase/server@^1'
import { createClient } from 'npm:@supabase/supabase-js@2'
import { corsHeaders } from 'npm:@supabase/supabase-js@2/cors'

// ================================================================
// ENHANCEMENTS:
// - Centralized admin client creation
// - Input validation (name, phone, email)
// - Structured logging with request IDs
// - Consistent error responses
// - Environment variable check at startup
// ================================================================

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
  return /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(uuid)
}

Deno.serve(async (req: Request) => {
  const requestId = crypto.randomUUID()
  console.log(`[${requestId}] create-profile invoked`)

  if (req.method === 'OPTIONS') {
    return new Response(null, { status: 204, headers: corsHeaders })
  }

  const { data: ctx, error: authError } = await createSupabaseContext(req, { auth: 'user' })
  if (authError) {
    console.error(`[${requestId}] Authentication failed:`, { code: authError.code, message: authError.message })
    return jsonResponse({ error: 'Authentication required' }, authError.status ?? 401)
  }

  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed' }, 405)
  }

  try {
    const body = await req.json().catch(() => null)
    if (!body || typeof body !== 'object') {
      return jsonResponse({ error: 'Invalid request body' }, 400)
    }

    const authenticatedUserId = ctx.userClaims?.id
    const authenticatedEmail = ctx.userClaims?.email?.trim().toLowerCase()

    if (!authenticatedUserId || !authenticatedEmail) {
      return jsonResponse({ error: 'Authenticated user information unavailable' }, 401)
    }

    const requestedUserId = typeof body?.userId === 'string' ? body.userId.trim() : ''
    if (requestedUserId && requestedUserId !== authenticatedUserId) {
      return jsonResponse({ error: 'User ID does not match authenticated user' }, 403)
    }
    if (requestedUserId && !isValidUUID(requestedUserId)) {
      return jsonResponse({ error: 'Invalid userId format' }, 400)
    }

    // Validate and sanitize name/phone
    const name = typeof body?.name === 'string' ? body.name.trim().slice(0, 255) : ''
    const phone = typeof body?.phone === 'string' ? body.phone.trim().slice(0, 50) : ''

    // Validate email domain if needed (optional)
    // if (!authenticatedEmail.endsWith('@gmail.com')) { ... }

    let supabaseAdmin
    try {
      supabaseAdmin = createAdminClient()
    } catch (err) {
      console.error(`[${requestId}] Failed to create admin client:`, err)
      return jsonResponse({ error: 'Internal server error' }, 500)
    }

    // Check if profile already exists
    const { data: existing, error: existingError } = await supabaseAdmin
      .from('profiles')
      .select('role, display_name, avatar_url, email')
      .eq('id', authenticatedUserId)
      .maybeSingle()

    if (existingError) {
      console.error(`[${requestId}] Existing-profile query failed:`, {
        code: existingError.code,
        message: existingError.message,
        details: existingError.details,
        hint: existingError.hint,
      })
      return jsonResponse({ error: 'Failed to read profile' }, 500)
    }

    if (existing) {
      console.log(`[${requestId}] Profile already exists for ${authenticatedEmail}`)
      return jsonResponse(existing)
    }

    // Insert new profile
    const displayName = name || authenticatedEmail.split('@')[0]
    const { data, error } = await supabaseAdmin
      .from('profiles')
      .insert({
        id: authenticatedUserId,
        email: authenticatedEmail,
        display_name: displayName,
        phone: phone || null,
        role: 'pending',
      })
      .select('role, display_name, avatar_url, email')
      .maybeSingle()

    if (!error && data) {
      console.log(`[${requestId}] Profile created for ${authenticatedEmail}`)
      return jsonResponse(data)
    }

    // Handle unique constraint violation (race condition)
    if (error?.code === '23505') {
      const { data: concurrentProfile, error: rereadError } = await supabaseAdmin
        .from('profiles')
        .select('role, display_name, avatar_url, email')
        .eq('id', authenticatedUserId)
        .maybeSingle()
      if (!rereadError && concurrentProfile) {
        console.warn(`[${requestId}] Concurrent profile creation detected for ${authenticatedEmail}`)
        return jsonResponse(concurrentProfile)
      }
    }

    console.error(`[${requestId}] Insert failed:`, {
      code: error?.code,
      message: error?.message,
      details: error?.details,
      hint: error?.hint,
    })
    return jsonResponse({ error: 'Failed to create profile' }, 500)
  } catch (error) {
    console.error(`[${requestId}] Unexpected error:`, error)
    return jsonResponse({ error: 'Internal server error' }, 500)
  }
})