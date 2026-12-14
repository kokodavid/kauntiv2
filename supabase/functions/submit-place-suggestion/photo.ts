import { Image } from 'https://deno.land/x/imagescript@1.3.0/mod.ts'

// Read JPEG dimensions BEFORE decoding to reject decompression bombs. The app
// sends an oriented JPEG <=1600 px; originals are never needed by the server.
export function jpegSize(bytes: Uint8Array): { width: number; height: number } {
  if (bytes[0] !== 255 || bytes[1] !== 216) throw new Error('unreadable_photo')
  let offset = 2
  while (offset + 8 < bytes.length) {
    if (bytes[offset++] !== 255) throw new Error('unreadable_photo')
    while (bytes[offset] === 255) offset++
    const marker = bytes[offset++]
    if (marker === 218 || marker === 217) break
    const length = (bytes[offset] << 8) | bytes[offset + 1]
    if (length < 2 || offset + length > bytes.length) break
    if ([192, 193, 194].includes(marker)) {
      return { height: (bytes[offset + 3] << 8) | bytes[offset + 4], width: (bytes[offset + 5] << 8) | bytes[offset + 6] }
    }
    offset += length
  }
  throw new Error('unreadable_photo')
}
export async function canonicalPhoto(base64: unknown) {
  if (typeof base64 !== 'string' || base64.length > 5_600_000) throw new Error('image_too_large')
  const bytes = Uint8Array.from(atob(base64), (c) => c.charCodeAt(0))
  const size = jpegSize(bytes)
  if (size.width < 1 || size.height < 1 || Math.max(size.width, size.height) > 1600) throw new Error('image_too_large')
  if (Math.max(size.width, size.height) < 800) throw new Error('image_too_small')
  const decoded = await Image.decode(bytes)
  // Copy pixels into a new image. No EXIF or other uploaded metadata survives.
  const clean = new Image(decoded.width, decoded.height)
  clean.bitmap.set(decoded.bitmap)
  const full = await clean.encodeJPEG(85)
  const ratio = 480 / Math.max(clean.width, clean.height)
  clean.resize(Math.max(1, Math.round(clean.width * ratio)), Math.max(1, Math.round(clean.height * ratio)))
  const thumb = await clean.encodeJPEG(75)
  const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', new Uint8Array(full)))
  const hash = [...digest].map((b) => b.toString(16).padStart(2, '0')).join('')
  return { full, thumb, hash, ...size }
}
