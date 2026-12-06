import { createClient } from 'npm:@supabase/supabase-js@2'
import { remove, reply } from '../_shared/place-suggestions.ts'

function sameSecret(a: string, b: string) {
  const x = new TextEncoder().encode(a), y = new TextEncoder().encode(b)
  let diff = x.length ^ y.length
  for (let i = 0; i < Math.max(x.length, y.length); i++) diff |= (x[i] ?? 0) ^ (y[i] ?? 0)
  return diff === 0
}

// Invoke from the scheduler with a dedicated cleanup secret. This endpoint
// bypasses gateway JWT checks but always checks this server-only credential.
Deno.serve(async (request) => {
  const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')
  const secret = Deno.env.get('PLACE_SUGGESTION_CLEANUP_SECRET')
  if (request.method !== 'POST') return reply({ error: 'Method not allowed' }, 405)
  if (!key || !secret || !sameSecret(request.headers.get('x-cleanup-secret') ?? '', secret)) {
    return reply({ error: 'Forbidden' }, 403)
  }
  const service = createClient(Deno.env.get('SUPABASE_URL')!, key)
  const result = await service.rpc('place_suggestion_cleanup_candidates')
  if (result.error) return reply({ error: 'Cleanup lookup failed' }, 500)
  // Published copies stay in place; only their outbox rows are retired.
  const settled = await service.rpc('place_suggestion_cleanup_settle')
  if (settled.error) return reply({ error: 'Cleanup settle failed' }, 500)
  for (const row of result.data ?? []) await remove(service, row.bucket, [row.path])
  return reply({ processed: result.data?.length ?? 0 })
})
