import { Image } from 'https://deno.land/x/imagescript@1.3.0/mod.ts'
import { canonicalPhoto, jpegSize } from './photo.ts'
import { readJson, clients } from '../_shared/place-suggestions.ts'

function assert(value: unknown, message = 'assertion failed'): asserts value {
  if (!value) throw new Error(message)
}
const base64 = (bytes: Uint8Array) => btoa(Array.from(bytes, (b) => String.fromCharCode(b)).join(''))
Deno.test('canonical image has validated dimensions and repeatable hash', async () => {
  const image = new Image(900, 800)
  image.fill(0xff0000ff)
  const bytes = await image.encodeJPEG(90)
  const one = await canonicalPhoto(base64(bytes))
  const two = await canonicalPhoto(base64(bytes))
  assert(one.width === 900 && one.height === 800 && one.hash === two.hash)
  assert(jpegSize(one.thumb).width === 480)
  // JPEG APP1 EXIF/XMP marker must not be copied through encoding.
  assert(!one.full.some((b, i) => b === 255 && one.full[i + 1] === 225))
})
Deno.test('malformed, tiny and decompression-bomb images are refused', async () => {
  for (const [w,h] of [[799,600],[1601,800]]) {
    const bytes = await new Image(w,h).encodeJPEG(75)
    let failed = false
    try { await canonicalPhoto(base64(bytes)) } catch { failed = true }
    assert(failed)
  }
  let failed = false
  try { jpegSize(new Uint8Array([0,1,2])) } catch { failed = true }
  assert(failed)
})
Deno.test('streamed body limit and missing authentication fail closed', async () => {
  let failed = false
  try { await readJson(new Request('https://test', { method:'POST', body:'{"large":true}' }), 5) } catch { failed = true }
  assert(failed)
  failed = false
  try { await clients(new Request('https://test')) } catch { failed = true }
  assert(failed)
})
