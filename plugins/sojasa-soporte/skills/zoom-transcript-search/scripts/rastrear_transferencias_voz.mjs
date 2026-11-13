#!/usr/bin/env node
/**
 * Rastrea las transferencias del agente virtual de voz a recepción o call center (solo lectura, 27/10/2026).
 *
 * Responde "el bot dijo que me comunicaba y nadie me contestó" con datos de Zoom Contact Center: si el bot entregó la
 * llamada, a qué cola entró, a cuántos agentes les sonó, si contestaron, la rechazaron o no, si desbordó y cuánto esperó
 * el paciente.
 *
 *   node rastrear_transferencias_voz.mjs --engagement <id> [--nombres]
 *   node rastrear_transferencias_voz.mjs --from 2026-10-01 --to 2026-10-26 [--cola QRO] [--csv salida.csv]
 *
 * - Llamadas del bot = las que entraron a una cola cuyo nombre termina en "_BOT" (Q_S_VOZ_<sede>_RX_BOT / _CC_BOT):
 *   son las colas a las que el flujo manda la llamada cuando el VoiceBot sale por transferTo.
 * - Hora de CDMX (UTC−6). Sin --nombres, los agentes salen como "agente 1, agente 2".
 * - Credenciales: ZOOM_CC_* del .env del dashboard (o --env). Permisos: contact_center:read:list_engagements,
 *   read:engagement, read:list_queues (agregados a la app "Whatsapp outbound connector" el 27/10/2026).
 */
import fs from 'node:fs'
import os from 'node:os'

const args = process.argv.slice(2)
const opt = {}
for (let i = 0; i < args.length; i++) {
  if (!args[i].startsWith('--')) continue
  const k = args[i].slice(2), v = args[i + 1] && !args[i + 1].startsWith('--') ? args[++i] : true
  opt[k] = v
}
const ENV_PATH = opt.env || `${os.homedir()}/Developer/axtel/axte-v2/sojasa-omnichannel-platform/.env`
const env = {}
for (const l of fs.readFileSync(ENV_PATH, 'utf8').split('\n')) {
  const m = l.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*)\s*$/); if (m) env[m[1]] = m[2].replace(/^["']|["']$/g, '')
}
const API = 'https://api.zoom.us/v2/contact_center'
let H = null
async function token() {
  const r = await fetch(`https://zoom.us/oauth/token?grant_type=account_credentials&account_id=${env.ZOOM_CC_ACCOUNT_ID}`, {
    method: 'POST', headers: { Authorization: 'Basic ' + Buffer.from(`${env.ZOOM_CC_CLIENT_ID}:${env.ZOOM_CC_CLIENT_SECRET}`).toString('base64') } })
  if (!r.ok) throw new Error(`token ${r.status}`)
  H = { Authorization: `Bearer ${(await r.json()).access_token}` }
}
async function get(ruta) {
  if (!H) await token()
  let refrescado = false
  for (let k = 0; k < 8; k++) {
    let r
    try { r = await fetch(API + ruta, { headers: H, signal: AbortSignal.timeout(30000) }) }
    catch { await new Promise(s => setTimeout(s, 2000 * (k + 1))); continue }
    if (r.status === 401 && !refrescado) { await token(); refrescado = true; continue }
    if (r.status === 429) { await new Promise(s => setTimeout(s, 2000 * (k + 1))); continue }
    const j = await r.json()
    if (!r.ok) throw new Error(`${r.status} ${ruta.split('?')[0]}: ${j.message || ''}`)
    return j
  }
  throw new Error('Zoom no respondió: ' + ruta.split('?')[0])
}

const cdmx = iso => new Date(new Date(iso).getTime() - 6 * 3600e3).toISOString().replace('T', ' ').slice(0, 19)
const seg = (a, b) => Math.round((new Date(b) - new Date(a)) / 1000)
const contenido = e => { try { return JSON.parse(e.event_content || '{}') } catch { return {} } }
const esColaBot = q => /_BOT$/.test(q?.queue_name || '')

async function eventos(id) { return (await get(`/engagements/${id}/events?page_size=300`)).events || [] }

// Qué pasó en recepción, a partir de los eventos posteriores a la salida del bot.
function clasificar(ev) {
  const i0 = ev.map(e => e.event_name).lastIndexOf('Handled by Bot')
  const tras = i0 >= 0 ? ev.slice(i0) : ev
  const n = nom => tras.filter(e => e.event_name === nom)
  const ruta = n('Route To')[0], fin = n('Consumer Hangup')[0]
  const timbres = n('Agent Ringing'), acepta = n('Agent Accept').length
  const tipo = acepta ? 'Atendida'
    : !timbres.length ? (n('Overflowed').length ? 'Nadie disponible; desbordó y terminó' : 'Nadie disponible; el paciente colgó esperando')
    : n('Agent Reject').length ? 'Le sonó a un agente y la rechazó'
    : n('Agent Miss').length ? 'Le sonó a un agente y no contestó'
    : 'Estaba sonando cuando el paciente colgó'
  return { bot: i0 >= 0, tipo, tras, ruta, fin, timbres,
           espera_s: ruta && fin ? seg(ruta.start_time, fin.start_time) : null,
           agentes: new Set(timbres.map(e => contenido(e).user_id)).size }
}

async function unaLlamada(id) {
  const [d, ev] = [await get(`/engagements/${id}`), await eventos(id)]
  const colas = (d.queues || []).filter(q => q.queue_id !== 'none').map(q => q.queue_name)
  const c = clasificar(ev)
  console.log(`Engagement ${id}`)
  console.log(`  Inicio ${cdmx(d.start_time)} (CDMX) · flujo ${(d.flows || []).map(f => f.flow_name).join(', ')} · cola: ${colas.join(', ') || 'ninguna'}`)
  console.log(`  El bot ${c.bot ? 'atendió y salió para transferir (Handled by Bot)' : 'no aparece en los eventos'}`)
  const alias = new Map()
  const quien = e => { const x = contenido(e); if (opt.nombres) return x.user_display_name || x.user_id; if (!alias.has(x.user_id)) alias.set(x.user_id, `agente ${alias.size + 1}`); return alias.get(x.user_id) }
  const t0 = c.ruta?.start_time
  for (const e of c.tras) {
    const x = contenido(e)
    const extra = /Agent/.test(e.event_name) ? ` (${quien(e)})` : x.queue_name ? ` (${x.queue_name})` : x.flow_name ? ` (flujo ${x.flow_name})` : ''
    const rel = t0 ? seg(t0, e.start_time) : null
    console.log(`  ${cdmx(e.start_time).slice(11)}${rel !== null ? `  ${(rel < 0 ? '−' : '+') + String(Math.abs(rel)).padStart(4)} s` : ''}  ${e.event_name}${extra}`)
  }
  console.log(`  Resultado: ${c.tipo}${c.espera_s !== null ? ` · el paciente estuvo ${c.espera_s} s desde que entró a la cola` : ''} · agentes a los que sonó: ${c.agentes}`)
}

async function periodo() {
  const colasInfo = new Map()
  for (let pt = ''; ;) {
    const j = await get(`/queues?page_size=100${pt ? `&next_page_token=${pt}` : ''}`)
    for (const q of j.queues || []) colasInfo.set(q.queue_name, q.agents_count)
    pt = j.next_page_token; if (!pt) break
  }
  const llamadas = []
  for (let pt = ''; ;) {
    const j = await get(`/engagements?channel=voice&from=${opt.from}&to=${opt.to}&page_size=100${pt ? `&next_page_token=${pt}` : ''}`)
    for (const e of j.engagements || []) {
      const cola = (e.queues || []).find(esColaBot)
      if (!cola || (opt.cola && !cola.queue_name.includes(opt.cola))) continue
      llamadas.push({ e, cola: cola.queue_name })
    }
    pt = j.next_page_token; if (!pt) break
  }
  const filas = []
  for (const { e, cola } of llamadas) {
    const atendida = (e.handling_duration || 0) > 0 || (e.talk_duration || 0) > 0
    let f = { engagement: e.engagement_id, inicio_cdmx: cdmx(e.start_time), cola, agentes_en_cola: colasInfo.get(cola) ?? '',
              resultado: 'Atendida', espera_s: e.waiting_duration ?? '', agentes_que_sonaron: '' }
    if (!atendida) {
      const c = clasificar(await eventos(e.engagement_id))
      f = { ...f, resultado: c.tipo === 'Atendida' ? 'Atendida' : c.tipo, espera_s: c.espera_s ?? f.espera_s, agentes_que_sonaron: c.agentes }
    }
    filas.push(f)
  }
  const porCola = {}
  for (const f of filas) {
    const p = (porCola[f.cola] ??= { agentes: f.agentes_en_cola, total: 0, atendidas: 0, tipos: {} })
    p.total++; if (f.resultado === 'Atendida') p.atendidas++; else p.tipos[f.resultado] = (p.tipos[f.resultado] || 0) + 1
  }
  const tot = filas.length, at = filas.filter(f => f.resultado === 'Atendida').length
  console.log(`Transferencias del bot a recepción/call center, ${opt.from} a ${opt.to}: ${tot} · atendidas ${at} (${tot ? Math.round(100 * at / tot) : 0}%) · sin atender ${tot - at}`)
  const tipos = {}; for (const f of filas) if (f.resultado !== 'Atendida') tipos[f.resultado] = (tipos[f.resultado] || 0) + 1
  for (const [t, n] of Object.entries(tipos).sort((a, b) => b[1] - a[1])) console.log(`   ${String(n).padStart(4)}  ${t}`)
  console.log('\nPor cola (agentes asignados · transferidas · atendidas · sin atender):')
  for (const [cola, p] of Object.entries(porCola).sort((a, b) => (b[1].total - b[1].atendidas) - (a[1].total - a[1].atendidas)))
    console.log(`   ${cola.padEnd(26)} ${String(p.agentes).padStart(3)} · ${String(p.total).padStart(4)} · ${String(p.atendidas).padStart(4)} · ${String(p.total - p.atendidas).padStart(3)}  ${Object.entries(p.tipos).map(([t, n]) => `${n} ${t.toLowerCase()}`).join('; ')}`)
  if (opt.csv) {
    const cols = Object.keys(filas[0] || { engagement: '' })
    fs.writeFileSync(opt.csv, [cols.join(','), ...filas.map(f => cols.map(c => `"${String(f[c]).replace(/"/g, '""')}"`).join(','))].join('\n'))
    console.log(`\nDetalle por llamada (sin nombres): ${opt.csv}`)
  }
}

if (opt.engagement) await unaLlamada(opt.engagement)
else if (opt.from && opt.to) await periodo()
else { console.error('Uso: --engagement <id> [--nombres]  |  --from AAAA-MM-DD --to AAAA-MM-DD [--cola texto] [--csv archivo]'); process.exit(2) }
