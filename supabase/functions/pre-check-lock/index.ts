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
  console.log(`[${requestId}] pre-check-lock invoked`)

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
      return jsonResponse({ locked: false, exists: false, failed_attempts: 0, check_available: false }, 500)
    }

    const { data: profiles, error } = await supabaseAdmin
      .from('profiles')
      .select('locked_until, failed_login_attempts')
      .eq('email', email)
      .limit(50)

    if (error) {
      console.error(`[${requestId}] Query failed:`, {
        code: error.code,
        message: error.message,
        details: error.details,
        hint: error.hint,
      })
      // Fail open: allow login attempt but mark check as unavailable
      return jsonResponse({ locked: false, exists: false, failed_attempts: 0, check_available: false })
    }

    const profile = profiles?.[0]
    if (!profile) {
      return jsonResponse({ locked: false, exists: false, failed_attempts: 0, check_available: true })
    }

    const lockedUntil = typeof profile.locked_until === 'string' ? new Date(profile.locked_until) : null
    const validLockedUntil = lockedUntil && !isNaN(lockedUntil.getTime()) ? lockedUntil : null
    const isLocked = validLockedUntil !== null && validLockedUntil.getTime() > Date.now()

    const failedAttempts = Number(profile.failed_login_attempts ?? 0)
    console.log(`[${requestId}] Lock check for ${email}: locked=${isLocked}, attempts=${failedAttempts}`)

    return jsonResponse({
      locked: isLocked,
      locked_until: validLockedUntil?.toISOString() ?? null,
      failed_attempts: failedAttempts,
      exists: true,
      check_available: true,
    })
  } catch (error) {
    console.error(`[${requestId}] Unexpected error:`, error)
    return jsonResponse({ locked: false, exists: false, failed_attempts: 0, check_available: false }, 500)
  }
})