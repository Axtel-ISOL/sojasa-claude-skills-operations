#!/usr/bin/env node
/**
 * Zoom Contact Center / ZVA transcript searcher.
 *
 * Searches VOICE recordings (WebVTT transcripts via /contact_center/recordings)
 * and WhatsApp/CHAT transcripts (via /virtual_agent/report/transcripts?agent_types=ai_chat)
 * by phone, patient name, free text, time window, or engagement_id.
 *
 * Auth: Zoom Server-to-Server OAuth (account_credentials). Credentials are read
 * from an .env file (default: the sojasa-omnichannel-platform .env, which holds
 * the same ALESTRA S2S app used by db_sojasa):
 *   ZOOM_CC_CLIENT_ID / ZOOM_CC_CLIENT_SECRET / ZOOM_CC_ACCOUNT_ID
 *
 * Usage:
 *   node search_transcripts.mjs [options]
 *
 * Options:
 *   --phone <digits>        Match by consumer phone (last 10 digits) AND in message text.
 *   --name "<text>"         Case-insensitive substring to find in transcript text (e.g. patient name).
 *   --text "<text>"         Alias of --name (any free text to search inside messages).
 *   --engagement <id>       Match a specific engagement_id.
 *   --from <YYYY-MM-DD>     Window start (default: 7 days before --to).
 *   --to <YYYY-MM-DD>       Window end (default: today UTC).
 *   --channel voice|chat|both   Default: both.
 *   --time <ISO>            Center a ±3h voice window on this UTC instant (helps when phone is masked).
 *   --env <path>            Path to .env with Zoom creds (default: omnichannel platform .env).
 *   --full                  Print full transcript text for every match (default: prints for matches).
 *   --list                  Don't filter — just list all engagements in the window (metadata only).
 *
 * At least one of --phone/--name/--text/--engagement/--time is required unless --list.
 *
 * Examples:
 *   node search_transcripts.mjs --phone 5512345678 --from 2026-06-18 --to 2026-06-21
 *   node search_transcripts.mjs --name "JUAN ALBERTO TORRES" --from 2026-06-19 --to 2026-06-20
 *   node search_transcripts.mjs --engagement H8moPZdWTamd6dVroOhEDg --time 2026-06-19T21:45:00Z
 *   node search_transcripts.mjs --list --channel voice --from 2026-06-19 --to 2026-06-20
 */
import fs from 'node:fs'

// ---------- arg parsing ----------
const argv = process.argv.slice(2)
const opt = {}
for (let i = 0; i < argv.length; i++) {
  const a = argv[i]
  if (a.startsWith('--')) {
    const key = a.slice(2)
    const next = argv[i + 1]
    if (next === undefined || next.startsWith('--')) { opt[key] = true }
    else { opt[key] = next; i++ }
  }
}

const DEFAULT_ENV = '/Users/martin/Developer/axtel/axte-v2/sojasa-omnichannel-platform/.env'
const ENV_PATH = opt.env || DEFAULT_ENV
const CHANNEL = (opt.channel || 'both').toLowerCase()
const PHONE10 = opt.phone ? String(opt.phone).replace(/\D/g, '').slice(-10) : null
const NEEDLE = (opt.name || opt.text) ? String(opt.name || opt.text) : null
const ENGAGEMENT = opt.engagement || null
const LIST = !!opt.list
const FULL = !!opt.full

function isoDate(d) { return d.toISOString().split('T')[0] }
function addDays(iso, n) { const d = new Date(iso + 'T00:00:00Z'); d.setUTCDate(d.getUTCDate() + n); return isoDate(d) }
const TO = opt.to || isoDate(new Date())
const FROM = opt.from || addDays(TO, -7)

if (!LIST && !PHONE10 && !NEEDLE && !ENGAGEMENT && !opt.time) {
  console.error('ERROR: provide at least one of --phone / --name / --text / --engagement / --time (or use --list).')
  process.exit(2)
}

// ---------- env / creds ----------
if (!fs.existsSync(ENV_PATH)) { console.error(`ERROR: env file not found: ${ENV_PATH} (use --env <path>)`); process.exit(2) }
const env = {}
for (const line of fs.readFileSync(ENV_PATH, 'utf8').split('\n')) {
  const m = line.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*)\s*$/)
  if (m) env[m[1]] = m[2].replace(/^["']|["']$/g, '')
}
const CID = env.ZOOM_CC_CLIENT_ID, CSEC = env.ZOOM_CC_CLIENT_SECRET, AID = env.ZOOM_CC_ACCOUNT_ID
if (!CID || !CSEC || !AID) { console.error('ERROR: ZOOM_CC_CLIENT_ID/SECRET/ACCOUNT_ID missing in env file.'); process.exit(2) }

const last10 = s => (s || '').replace(/\D/g, '').slice(-10)

async function getToken() {
  const creds = Buffer.from(`${CID}:${CSEC}`).toString('base64')
  const body = new URLSearchParams({ grant_type: 'account_credentials', account_id: AID })
  const r = await fetch('https://zoom.us/oauth/token', {
    method: 'POST',
    headers: { Authorization: `Basic ${creds}`, 'Content-Type': 'application/x-www-form-urlencoded' },
    body: body.toString()
  })
  if (!r.ok) throw new Error(`token ${r.status}: ${await r.text()}`)
  return (await r.json()).access_token
}

async function pageAll(token, path, key, extra = {}, maxPages = 30) {
  let pageToken, page = 0
  const all = []
  while (page < maxPages) {
    const q = new URLSearchParams({ from: FROM, to: TO, page_size: '100', ...extra })
    if (pageToken) q.set('next_page_token', pageToken)
    const r = await fetch(`https://api.zoom.us/v2${path}?${q}`, { headers: { Authorization: `Bearer ${token}` } })
    if (!r.ok) { console.error(`WARN ${path} ${r.status}: ${(await r.text()).slice(0, 200)}`); break }
    const j = await r.json()
    page++
    all.push(...(j[key] || []))
    pageToken = j.next_page_token
    if (!pageToken) break
  }
  return all
}

// WebVTT cue parser → array of {start,end,sender,text}
function parseVtt(vtt) {
  const out = []
  if (!vtt) return out
  for (const block of vtt.replace(/\r\n/g, '\n').split(/\n\n+/)) {
    const lines = block.split('\n').filter(l => l.trim() && !l.startsWith('WEBVTT') && !l.startsWith('NOTE'))
    const ti = lines.findIndex(l => l.includes('-->'))
    if (ti === -1) continue
    const [start, end] = lines[ti].split('-->').map(s => s.trim().split(' ')[0])
    const joined = lines.slice(ti + 1).join(' ').trim()
    if (!joined) continue
    const m = joined.match(/^(.+?):\s+(.*)$/)
    out.push(m ? { start, end, sender: m[1].trim(), text: m[2].trim() } : { start, end, sender: 'Speaker', text: joined })
  }
  return out
}

function timeWindowMatch(startTimeIso) {
  if (!opt.time) return true
  const c = Date.parse(opt.time), t = Date.parse(startTimeIso)
  if (Number.isNaN(c) || Number.isNaN(t)) return true
  return Math.abs(t - c) <= 3 * 3600 * 1000
}

const token = await getToken()
console.error(`# Zoom transcript search  window=${FROM}..${TO}  channel=${CHANNEL}`)
console.error(`# filters: ${[PHONE10 && `phone…${PHONE10}`, NEEDLE && `text="${NEEDLE}"`, ENGAGEMENT && `eng=${ENGAGEMENT}`, opt.time && `time≈${opt.time}`].filter(Boolean).join('  ') || '(list mode)'}\n`)

let matchCount = 0

// ---------- VOICE ----------
if (CHANNEL === 'voice' || CHANNEL === 'both') {
  const recs = await pageAll(token, '/contact_center/recordings', 'recordings')
  console.error(`voice recordings in window: ${recs.length}`)
  for (const r of recs) {
    if (ENGAGEMENT && r.engagement_id !== ENGAGEMENT) continue
    if (!timeWindowMatch(r.recording_start_time)) continue
    const phoneHit = PHONE10 ? last10(r.consumer_number) === PHONE10 : false
    // For name/text or phone-in-text, we need the VTT — fetch lazily.
    let vtt = null, cues = null
    const needText = NEEDLE || (PHONE10 && !phoneHit)
    if (LIST) { console.log(`VOICE  ${r.recording_start_time}  ${r.consumer_number}  eng=${r.engagement_id}  flow=${r.flow_name}  dur=${r.recording_duration}s`); continue }
    if (needText && r.transcript_url) {
      const tr = await fetch(r.transcript_url, { headers: { Authorization: `Bearer ${token}` } })
      vtt = tr.ok ? await tr.text() : ''
      cues = parseVtt(vtt)
    }
    const textHit = NEEDLE ? (vtt || '').toUpperCase().includes(NEEDLE.toUpperCase()) : false
    const phoneTextHit = (PHONE10 && !phoneHit && vtt) ? vtt.replace(/\D/g, '').includes(PHONE10) : false
    const hit = phoneHit || textHit || phoneTextHit || (ENGAGEMENT && r.engagement_id === ENGAGEMENT) || (opt.time && !PHONE10 && !NEEDLE)
    if (!hit) continue
    matchCount++
    console.log('\n================ VOICE MATCH ================')
    console.log(`engagement_id : ${r.engagement_id}`)
    console.log(`start_time    : ${r.recording_start_time}   dur=${r.recording_duration}s   dir=${r.direction}`)
    console.log(`consumer      : ${r.consumer_name || ''}  ${r.consumer_number}`)
    console.log(`flow          : ${r.flow_name}`)
    if (!cues && r.transcript_url) {
      const tr = await fetch(r.transcript_url, { headers: { Authorization: `Bearer ${token}` } })
      cues = parseVtt(tr.ok ? await tr.text() : '')
    }
    console.log('--- transcript ---')
    for (const c of (cues || [])) console.log(`[${c.start}] ${c.sender}: ${c.text}`)
  }
}

// ---------- CHAT (WhatsApp ai_chat) ----------
if (CHANNEL === 'chat' || CHANNEL === 'both') {
  const chats = await pageAll(token, '/virtual_agent/report/transcripts', 'transcripts', { agent_types: 'ai_chat' })
  console.error(`ai_chat transcripts in window: ${chats.length}`)
  for (const c of chats) {
    if (ENGAGEMENT && c.engagement_id !== ENGAGEMENT) continue
    const blob = JSON.stringify(c.messages || [])
    if (LIST) { console.log(`CHAT   ${c.start_time}  eng=${c.engagement_id}  ch=${c.channel}  msgs=${(c.messages || []).length}`); continue }
    const phoneHit = PHONE10 ? (blob.replace(/\D/g, '').includes(PHONE10) || last10(c.consumer_number || '') === PHONE10) : false
    const textHit = NEEDLE ? blob.toUpperCase().includes(NEEDLE.toUpperCase()) : false
    const hit = phoneHit || textHit || (ENGAGEMENT && c.engagement_id === ENGAGEMENT)
    if (!hit) continue
    matchCount++
    console.log('\n================ CHAT MATCH ================')
    console.log(`engagement_id : ${c.engagement_id}   channel=${c.channel}   start=${c.start_time}`)
    console.log('--- transcript ---')
    for (const m of (c.messages || [])) console.log(`[${m.timestamp}] ${m.sender}: ${m.text}`)
  }
}

console.error(`\n# done. matches: ${matchCount}`)
if (matchCount === 0 && !LIST) console.error('# No matches. Tips: widen --from/--to, the phone (caller ID) may differ from the patient phone — try --name, or --list to scan the window. Zoom retains recordings ~30 days.')
