import { clients, cors, failure, PRIVATE, readJson, remove, reply, upload } from '../_shared/place-suggestions.ts'
import { canonicalPhoto } from './photo.ts'

const UUID = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i
const photoCodes = ['invalid_input', 'duplicate_photo', 'too_many_photos', 'image_too_small', 'upload_missing']

Deno.serve(async (request) => {
  if (request.method === 'OPTIONS') return new Response('ok', { headers: cors })
  if (request.method !== 'POST') return reply({ error: 'Method not allowed' }, 405)
  try {
    const { client, service, user } = await clients(request)
    const body = await readJson(request)
    if (body.action === 'withdraw') {
      const row = await service.from('place_suggestions').select('photo_path,thumb_path,status')
        .eq('id', body.id).eq('user_id', user.id).single()
      if (row.error) return reply({ error: 'Suggestion unavailable' }, 404)
      if (row.data.status !== 'withdrawn') {
        const result = await client.rpc('manage_my_place_suggestion', { p_id: body.id, p_action: 'withdraw' })
        if (result.error) return reply({ error: result.error.message }, 409)
      }
      const extras = await service.from('place_suggestion_photos').select('photo_path,thumb_path').eq('suggestion_id', body.id)
      const files = [row.data.photo_path, row.data.thumb_path,
        ...(extras.data ?? []).flatMap((x: { photo_path: string; thumb_path: string }) => [x.photo_path, x.thumb_path])]
      await remove(service, PRIVATE, files)
      return reply({ id: body.id })
    }
    if (body.action === 'add_photo') {
      // One extra photo per request keeps each decode small. The suggestion must
      // already exist, belong to the caller and still be open.
      if (!UUID.test(body.id ?? '')) throw new Error('invalid_input')
      const owned = await service.from('place_suggestions').select('id').eq('id', body.id).eq('user_id', user.id).maybeSingle()
      if (owned.error || !owned.data) return reply({ error: 'Suggestion unavailable' }, 404)
      const extra = await canonicalPhoto(body.photo)
      const stem = `${user.id}/${body.id}/${crypto.randomUUID()}`
      const files = [`${stem}.jpg`, `${stem}_thumb.jpg`]
      await upload(service, PRIVATE, files[0], extra.full)
      await upload(service, PRIVATE, files[1], extra.thumb)
      const added = await service.rpc('add_place_suggestion_photo', {
        p_user: user.id, p_id: body.id,
        p_data: { photo_path: files[0], thumb_path: files[1], width: extra.width, height: extra.height, content_hash: extra.hash },
      })
      if (added.error) {
        if (added.error.code === 'P0001' || added.error.code?.startsWith('23')) await remove(service, PRIVATE, files)
        if (!photoCodes.includes(added.error.message)) {
          console.error('add_place_suggestion_photo failed', added.error.code)
          return reply({ error: 'request_failed' }, 500)
        }
        return reply({ error: added.error.message }, 409)
      }
      if (added.data.photo_path !== files[0]) await remove(service, PRIVATE, files)
      return reply({ id: added.data.id, attached: true })
    }
    if (!/^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/i.test(body.id ?? '') || body.consent_version !== '2026-12-05')
      throw new Error('invalid_input')
    // Retry after a lost response returns the existing result, without reupload.
    const existing = await service.from('place_suggestions').select('id,user_id').eq('id', body.id).maybeSingle()
    if (existing.error) throw existing.error
    if (existing.data) {
      if (existing.data.user_id !== user.id) throw new Error('Forbidden')
      return reply({ id: existing.data.id })
    }
    const flag = await client.from('app_feature_flags').select('enabled').eq('feature_key', 'place_suggestions').maybeSingle()
    if (flag.error || !flag.data?.enabled) return reply({ error: 'feature_off' }, 409)
    const username = await client.rpc('has_chosen_username', { p_user_id: user.id })
    if (username.error || !username.data) return reply({ error: 'username_required' }, 409)
    const recent = await service.from('place_suggestions').select('status')
      .eq('user_id', user.id).gte('created_at', new Date(Date.now() - 86400000).toISOString())
    const pending = await service.from('place_suggestions').select('id', { count: 'exact', head: true })
      .eq('user_id', user.id).in('status', ['pending', 'needs_location'])
    if (recent.error || pending.error) throw new Error('request_failed')
    if ((pending.count ?? 0) >= 3) return reply({ error: 'too_many_pending' }, 429)
    if ((recent.data?.length ?? 0) >= 5) return reply({ error: 'daily_limit' }, 429)
    const photo = await canonicalPhoto(body.photo)
    const base = `${user.id}/${body.id}/${crypto.randomUUID()}`
    const paths = [`${base}.jpg`, `${base}_thumb.jpg`]
    await upload(service, PRIVATE, paths[0], photo.full)
    await upload(service, PRIVATE, paths[1], photo.thumb)
    const { data, error } = await service.rpc('submit_place_suggestion', {
      p_user: user.id, p_id: body.id,
      p_data: {
        name: body.name, type: body.type, county_id: body.county_id, note: body.note,
        location_help: body.location_help, map_link: typeof body.map_link === 'string' ? body.map_link : null,
        consent_version: body.consent_version,
        submit_lat: body.submit_lat, submit_lng: body.submit_lng, submit_accuracy: body.submit_accuracy,
        exif_lat: body.exif_lat, exif_lng: body.exif_lng, exif_taken_at: body.exif_taken_at,
        photo_path: paths[0], thumb_path: paths[1], width: photo.width, height: photo.height, content_hash: photo.hash,
      },
    })
    if (error) {
      // On an uncertain transport failure, retain files for the outbox worker:
      // the DB may have committed even if the response did not arrive.
      if (error.code === 'P0001' || error.code?.startsWith('23')) await remove(service, PRIVATE, paths)
      const codes = ['feature_off', 'username_required', 'invalid_input', 'too_many_pending', 'daily_limit', 'duplicate_photo', 'too_many_photos', 'already_listed', 'image_too_small', 'upload_missing']
      if (!codes.includes(error.message)) {
        console.error('submit_place_suggestion failed', error.code)
        return reply({ error: 'request_failed' }, 500)
      }
      return reply({ error: error.message,
        place_id: error.message === 'already_listed' ? error.details : undefined }, 409)
    }
    if (data.photo_path !== paths[0]) await remove(service, PRIVATE, paths)
    return reply({ id: data.id })
  } catch (error) { return failure(error) }
})
