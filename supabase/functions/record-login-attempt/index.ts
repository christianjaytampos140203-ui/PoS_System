import { createSupabaseContext } from 'npm:@supabase/server@^1'
import { createClient } from 'npm:@supabase/supabase-js@2'
import { corsHeaders } from 'npm:@supabase/supabase-js@2/cors'

// ================================================================
// ENHANCEMENTS:
// - Centralized admin client creation
// - Stricter email validation
// - Structured logging
// - Consistent response shape
// ================================================================

const SUPABASE_URL = Deno.env.get('SUPABASE_URL')
if (!SUPABASE_URL) {
  console.error('FATAL: SUPABASE_URL environment variable is not set')
  Deno.exit(1)
}

const MAX_EMAIL_LENGTH = 320
const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/
const FAILURE_THRESHOLD = 5
const LOCK_DURATION_MINUTES = 15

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

function normalizeEmail(value: unknown): string {
  if (typeof value !== 'string') return ''
  return value.trim().toLowerCase()
}

Deno.serve(async (req: Request) => {
  const requestId = crypto.randomUUID()
  console.log(`[${requestId}] record-login-attempt invoked`)

  if (req.method === 'OPTIONS') {
    return new Response(null, { status: 204, headers: corsHeaders })
  }

  const { data: ctx, error: authError } = await createSupabaseContext(req, { auth: 'publishable' })
  if (authError) {
    console.error(`[${requestId}] Publishable authentication failed:`, {
      code: authError.code,
      message: authError.message,
    })
    return jsonResponse({ error: 'Invalid client authentication' }, authError.status ?? 401)
  }

  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed' }, 405)
  }

  try {
    const body = await req.json().catch(() => null)
    if (!body || typeof body !== 'object') {
      return jsonResponse({ error: 'Invalid request body' }, 400)
    }

    const email = normalizeEmail(body?.email)
    const success = body?.success === true

    if (!email) {
      return jsonResponse({ error: 'Email required' }, 400)
    }
    if (email.length > MAX_EMAIL_LENGTH || !EMAIL_REGEX.test(email)) {
      return jsonResponse({ error: 'Invalid email format' }, 400)
    }

    let supabaseAdmin
    try {
      supabaseAdmin = createAdminClient()
    } catch (err) {
      console.error(`[${requestId}] Failed to create admin client:`, err)
      return jsonResponse({ success: false, recorded: false, reason: 'service_key_missing' }, 500)
    }

    // Check if profile exists
    const { data: profiles, error: profileError } = await supabaseAdmin
      .from('profiles')
      .select('id')
      .eq('email', email)
      .limit(50)

    if (profileError) {
      console.error(`[${requestId}] Profile lookup failed:`, {
        code: profileError.code,
        message: profileError.message,
        details: profileError.details,
        hint: profileError.hint,
      })
      return jsonResponse({ success: false, recorded: false, reason: 'profile_lookup_failed' }, 500)
    }

    if (!profiles || profiles.length === 0) {
      console.warn(`[${requestId}] No profile found for ${email}, skipping record`)
      return jsonResponse({ success: true, recorded: false, reason: 'profile_not_found' })
    }

    // Call appropriate RPC
    const rpcName = success ? 'reset_failed_login_attempts' : 'increment_failed_login_attempts'
    const rpcParams = success
      ? { p_email: email }
      : { p_email: email, p_threshold: FAILURE_THRESHOLD, p_lock_minutes: LOCK_DURATION_MINUTES }

    const { error } = await supabaseAdmin.rpc(rpcName, rpcParams)

    if (error) {
      console.error(`[${requestId}] ${rpcName} failed:`, {
        code: error.code,
        message: error.message,
        details: error.details,
        hint: error.hint,
      })
      return jsonResponse({ success: false, recorded: false, reason: `${rpcName}_failed` }, 500)
    }

    console.log(`[${requestId}] Login ${success ? 'success' : 'failure'} recorded for ${email}`)
    return jsonResponse({
      success: true,
      recorded: true,
      ...(success ? { locked: false, failed_attempts: 0 } : {}),
    })
  } catch (error) {
    console.error(`[${requestId}] Unexpected error:`, error)
    return jsonResponse({ success: false, recorded: false, reason: 'internal_error' }, 500)
  }
})