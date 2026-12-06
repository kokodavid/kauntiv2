import { clients, cors, failure, PRIVATE, PUBLIC, readJson, remove, reply, upload } from '../_shared/place-suggestions.ts'

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') return new Response('ok', { headers: cors })
  if (request.method !== 'POST') return reply({ error: 'Method not allowed' }, 405)
  try {
    const { service, user } = await clients(request, true)
    const body = await readJson(request, 30_000)
    if (!['approve', 'reject', 'needs_location'].includes(body.action)) throw new Error('invalid_input')
    const found = await service.from('place_suggestions').select('*').eq('id', body.id).single()
    if (found.error) return reply({ error: 'Suggestion unavailable' }, 404)
    const row = found.data
    if (row.status === 'approved' && body.action === 'approve') return reply({ id: row.published_place_id })
    if (!['pending', 'needs_location'].includes(row.status)) return reply({ error: 'Already reviewed. Refresh the queue.' }, 409)
    let image: string | null = null
    let thumb: string | null = null
    const paths: string[] = []
    if (body.action === 'approve') {
      const base = `user-suggestions/${row.id}/${crypto.randomUUID()}`
      for (const [source, target] of [[row.photo_path, `${base}.jpg`], [row.thumb_path, `${base}_thumb.jpg`]]) {
        const file = await service.storage.from(PRIVATE).download(source)
        if (file.error || !file.data) throw new Error('Photo unavailable')
        await upload(service, PUBLIC, target, new Uint8Array(await file.data.arrayBuffer()))
        paths.push(target)
      }
      image = service.storage.from(PUBLIC).getPublicUrl(paths[0]).data.publicUrl
      thumb = service.storage.from(PUBLIC).getPublicUrl(paths[1]).data.publicUrl
    }
    const result = await service.rpc('review_place_suggestion', {
      p_id: row.id, p_reviewer: user.id, p_action: body.action, p_place: body.place ?? {},
      p_image_url: image, p_thumbnail_url: thumb, p_reason: body.reason ?? null,
    })
    if (result.error) {
      // Deterministic DB refusal is rolled back; transport failures are cleaned
      // later only after checking whether these URLs were committed.
      if (result.error.code === 'P0001' || result.error.code?.startsWith('23')) await remove(service, PUBLIC, paths)
      return reply({ error: result.error.message }, 409)
    }
    if (body.action === 'approve' && result.data.image_url !== image) await remove(service, PUBLIC, paths)
    if (body.action !== 'needs_location') await remove(service, PRIVATE, [row.photo_path, row.thumb_path])
    return reply(result.data)
  } catch (error) { return failure(error) }
})
