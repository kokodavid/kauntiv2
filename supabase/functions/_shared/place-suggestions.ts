import { createClient } from 'npm:@supabase/supabase-js@2'

export const PRIVATE = 'place-suggestion-photos'
export const PUBLIC = 'place-images'
export const cors = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers': 'authorization, x-client-info, apikey, content-type',
  'access-control-allow-methods': 'POST, OPTIONS',
}
export const reply = (body: unknown, status = 200) => new Response(JSON.stringify(body), {
  status, headers: { ...cors, 'content-type': 'application/json', 'cache-control': 'no-store' },
})
export async function clients(request: Request, reviewer = false) {
  const authorization = request.headers.get('authorization')
  if (!authorization) throw new Error('Unauthorized')
  const url = Deno.env.get('SUPABASE_URL')!
  const client = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!, {
    global: { headers: { Authorization: authorization } },
  })
  const { data, error } = await client.auth.getUser()
  if (error || !data.user) throw new Error('Unauthorized')
  if (reviewer) {
    const role = await client.rpc('current_admin_role')
    if (role.error || !['owner', 'admin', 'editor'].includes(role.data)) throw new Error('Forbidden')
  }
  const service = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, {
    auth: { persistSession: false, autoRefreshToken: false },
  })
  return { client, service, user: data.user }
}
export type Service = Awaited<ReturnType<typeof clients>>['service']

// Every upload gets an attempt-specific path. Failed attempts never delete a
// concurrent winner's object. The outbox survives crashes/account deletion.
export async function upload(service: Service, bucket: string, path: string, bytes: Uint8Array) {
  const queued = await service.from('place_suggestion_file_cleanup').insert({ bucket, path })
  if (queued.error) throw queued.error
  const saved = await service.storage.from(bucket).upload(path, bytes, { contentType: 'image/jpeg', upsert: false })
  if (saved.error) throw saved.error
}
export async function remove(service: Service, bucket: string, paths: string[]) {
  if (!paths.length) return
  const deleted = await service.storage.from(bucket).remove(paths)
  if (!deleted.error) await service.from('place_suggestion_file_cleanup').delete().eq('bucket', bucket).in('path', paths)
}
export async function readJson(request: Request, maximum = 6_000_000) {
  // Bound streamed bodies too, not just Content-Length (which is optional).
  const reader = request.body?.getReader()
  if (!reader) throw new Error('invalid_input')
  const chunks: Uint8Array[] = []
  let length = 0
  for (;;) {
    const { done, value } = await reader.read()
    if (done) break
    length += value.length
    if (length > maximum) { await reader.cancel(); throw new Error('image_too_large') }
    chunks.push(value)
  }
  const bytes = new Uint8Array(length)
  let offset = 0
  for (const chunk of chunks) { bytes.set(chunk, offset); offset += chunk.length }
  return JSON.parse(new TextDecoder().decode(bytes))
}
export function failure(error: unknown) {
  const message = error instanceof Error ? error.message : 'request_failed'
  const allowed = ['Unauthorized', 'Forbidden', 'invalid_input', 'image_too_large', 'image_too_small', 'unreadable_photo']
  return reply({ error: allowed.includes(message) ? message : 'request_failed' },
    message === 'Unauthorized' ? 401 : message === 'Forbidden' ? 403 : 400)
}
