// Isolated PostgreSQL; no Supabase connections/secrets. Set PGLITE_MODULE to an
// installed @electric-sql/pglite module when running without a local dependency.
import assert from 'node:assert/strict'
import { readFile } from 'node:fs/promises'
const { PGlite } = await import(process.env.PGLITE_MODULE || '@electric-sql/pglite')
const db = new PGlite()
const sql = (text, args = []) => db.query(text, args)
const uid = (n) => `00000000-0000-4000-8000-${String(n).padStart(12, '0')}`
let checks = 0
async function refuses(fn, message) { await assert.rejects(fn, message); checks++ }
const scalar = async (q, args) => Object.values((await sql(q,args)).rows[0])[0]
try {
  await db.exec(await readFile(new URL('./fixtures/place_suggestions.sql', import.meta.url), 'utf8'))
  const migration = await readFile(new URL('../migrations/20261205100000_place_suggestions.sql', import.meta.url), 'utf8')
  await db.exec(migration)
  await db.exec(migration)
  assert.equal(await scalar("select enabled from app_feature_flags where feature_key='place_photos'"), true)
  assert.equal(await scalar("select enabled from app_feature_flags where feature_key='place_suggestions'"), false)
  checks += 2
  const payload = (id, hash = String(id).padStart(64,'a')) => ({
    name: `Garden ${id}`, type:'park',county_id:1,width:1000,height:800,content_hash:hash,
    photo_path:`${uid(1)}/${uid(id)}/attempt.jpg`,thumb_path:`${uid(1)}/${uid(id)}/attempt_thumb.jpg`,
    consent_version:'2026-12-05', exif_lat:-1,exif_lng:36,
  })
  async function submit(id, user=uid(1), data=payload(id)) {
    await sql("insert into storage.objects(bucket_id,name) values('place-suggestion-photos',$1),('place-suggestion-photos',$2)", [data.photo_path,data.thumb_path])
    return scalar('select submit_place_suggestion($1,$2,$3)',[user,uid(id),data])
  }
  const extraData = (id, n, over = {}) => ({
    photo_path:`${uid(1)}/${uid(id)}/extra${n}.jpg`,thumb_path:`${uid(1)}/${uid(id)}/extra${n}_thumb.jpg`,
    width:1000,height:800,content_hash:String(900+n).padStart(64,'b'),...over })
  async function addExtra(id, n, user=uid(1), data=extraData(id,n)) {
    await sql("insert into storage.objects(bucket_id,name) values('place-suggestion-photos',$1),('place-suggestion-photos',$2) on conflict do nothing", [data.photo_path,data.thumb_path])
    await sql("insert into place_suggestion_file_cleanup(bucket,path) values('place-suggestion-photos',$1),('place-suggestion-photos',$2) on conflict do nothing", [data.photo_path,data.thumb_path])
    return scalar('select add_place_suggestion_photo($1,$2,$3)',[user,uid(id),data])
  }
  await refuses(() => submit(101), /feature_off/)
  await sql("select set_config('app.uid',$1,false)",[uid(3)])
  await refuses(() => sql('select set_place_suggestions_enabled_dashboard(true)'), /Admin access/)
  await sql("select set_config('app.uid',$1,false)",[uid(4)])
  await sql('select set_place_suggestions_enabled_dashboard(true)')
  await refuses(() => submit(102,uid(4)), /username_required/)
  await refuses(() => submit(102,uid(1),{...payload(102),type:'closed_type'}), /invalid_input/)
  await refuses(() => submit(102,uid(1),{...payload(102),width:400,height:300}), /image_too_small/)
  await refuses(() => submit(102,uid(1),{...payload(102),map_link:'https://evil.example/maps'}), /invalid_input/)
  assert.equal((await submit(103)).id,uid(103)); checks++
  assert.equal((await submit(103)).id,uid(103)); checks++
  await refuses(() => submit(104,uid(1),payload(104,payload(103).content_hash)), /duplicate_photo/)
  await sql("select set_config('app.uid',$1,false)",[uid(1)])
  await db.exec('set role authenticated')
  await refuses(() => sql('select * from place_suggestions'), /permission denied/)
  await refuses(() => sql('select submit_place_suggestion($1,$2,$3)',[uid(1),uid(105),payload(105)]), /permission denied/)
  await refuses(() => sql("select review_place_suggestion($1,$2,'approve')",[uid(103),uid(3)]), /permission denied/)
  await refuses(() => sql('select list_place_suggestions_dashboard(null)'), /Reviewer access/)
  const mine = await scalar('select my_place_suggestions()')
  assert.equal(mine.length,1)
  for (const key of ['signals','exif_lat','submit_lat','user_id','photo_path']) assert.ok(!(key in mine[0]))
  assert.ok('thumb_path' in mine[0] && 'image_url' in mine[0] && 'map_link' in mine[0] && Array.isArray(mine[0].extra_thumbs))
  checks++
  await sql("select set_config('app.uid',$1,false)",[uid(2)])
  assert.deepEqual(await scalar('select my_place_suggestions()'),[]); checks++
  await refuses(() => sql("select manage_my_place_suggestion($1,'withdraw')",[uid(103)]), /unavailable/)
  await db.exec('reset role')
  const place = { name:'Verified Garden',type:'park',county_id:1,lat:-1,lng:36,
    summary:'A verified public garden.',description:'A test listing.',
    verification_source:'https://example.org/garden',verified_public_place:true }
  const approve = (id, p=place, actor=uid(3)) => scalar("select review_place_suggestion($1,$2,'approve',$3,$4,$5)",
    [uid(id),actor,p,`https://test/place-images/user-suggestions/${id}.jpg`,`https://test/place-images/user-suggestions/${id}_thumb.jpg`])
  await refuses(() => approve(103,place,uid(1)), /Reviewer access/)
  await refuses(() => approve(103,{...place,verified_public_place:false}), /Verify place/)
  await refuses(() => approve(103,{...place,county_id:2}), /Verify place/)
  await refuses(() => approve(103,{...place,lat:null}), /Verify place/)
  const approved = await approve(103)
  assert.equal((await approve(103)).id,approved.id); checks++
  assert.equal(await scalar('select count(*)::int from places'),1)
  assert.equal(await scalar('select attribution from place_images'),'@traveller'); checks+=2
  await submit(106, uid(1), {...payload(106), map_link:'https://maps.app.goo.gl/abc123'})
  assert.equal(await scalar('select map_link from place_suggestions where id=$1',[uid(106)]),'https://maps.app.goo.gl/abc123'); checks++
  const first = await addExtra(106,1)
  assert.equal((await addExtra(106,1)).id,first.id); checks++
  await refuses(() => addExtra(106,9,uid(1),extraData(106,9,{content_hash:payload(106).content_hash})), /duplicate_photo/)
  await refuses(() => addExtra(106,8,uid(1),extraData(106,8,{width:300,height:300,content_hash:'c'.repeat(64)})), /image_too_small/)
  await refuses(() => addExtra(106,7,uid(2)), /unavailable/)
  for (const n of [2,3,4]) await addExtra(106,n)
  await refuses(() => addExtra(106,5), /too_many_photos/)
  assert.deepEqual((await sql('select slot from place_suggestion_photos where suggestion_id=$1 order by slot',[uid(106)])).rows.map((r)=>r.slot),[2,3,4,5]); checks++
  await refuses(() => approve(106), /already_listed/)
  await refuses(() => sql("select review_place_suggestion($1,$2,'reject')",[uid(106),uid(3)]), /Reason required/)
  await sql("select review_place_suggestion($1,$2,'needs_location','{}',null,null,'Need a reliable pin')",[uid(106),uid(3)])
  await submit(107); await submit(108)
  await refuses(() => submit(109), /too_many_pending/)
  await sql("select set_config('app.uid',$1,false)",[uid(1)])
  await sql("select manage_my_place_suggestion($1,'withdraw')",[uid(108)])
  await submit(109)
  await sql("select manage_my_place_suggestion($1,'withdraw')",[uid(109)])
  await refuses(() => submit(110), /daily_limit/)
  assert.equal(await scalar("select count(*)::int from place_suggestions where status='withdrawn'"),2); checks++
  const extras = [await addExtra(107,1), await addExtra(107,2)]
  const approveWithExtras = scalar("select review_place_suggestion($1,$2,'approve',$3,$4,$5,null,$6)",
    [uid(107),uid(3),{...place,name:'Zebra Crossing Falls'},'https://test/place-images/user-suggestions/107.jpg','https://test/place-images/user-suggestions/107_thumb.jpg',
      JSON.stringify([{id:extras[0].id,image_url:'https://test/place-images/user-suggestions/107_x1.jpg',thumbnail_url:'https://test/place-images/user-suggestions/107_x1_thumb.jpg'}])])
  const published = await approveWithExtras
  assert.deepEqual((await sql('select sort_order from place_images where place_id=$1 order by sort_order',[published.id])).rows.map((r)=>r.sort_order),[0,1]); checks++
  assert.ok((await sql("select 1 from place_suggestion_file_cleanup where path=$1 and eligible_at<=now()",[extraData(107,2).photo_path])).rows.length===1); checks++
  await sql("insert into place_suggestion_file_cleanup(bucket,path,eligible_at) values ('place-images','user-suggestions/103.jpg',now()-interval '2 days'),('place-suggestion-photos','orphan.jpg',now()-interval '2 days')")
  const due = (await sql('select * from place_suggestion_cleanup_candidates()')).rows.map((r)=>r.path)
  assert.ok(due.includes('orphan.jpg') && due.includes(extraData(107,2).photo_path)); checks++
  // Photos of a suggestion still waiting on the reviewer are never cleaned up.
  assert.ok(!due.includes(extraData(106,1).photo_path) && !due.includes('user-suggestions/103.jpg')); checks++
  assert.equal(await scalar('select place_suggestion_cleanup_settle()'),1)
  assert.equal(await scalar("select count(*)::int from place_suggestion_file_cleanup where bucket='place-images'"),0); checks++
  console.log(`PASS: ${checks} place suggestion database checks (spatial helpers stubbed)`)
} catch (error) {
  console.error(error.message)
  process.exitCode = 1
} finally { await db.close() }
