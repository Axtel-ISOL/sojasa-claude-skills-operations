---
name: zoom-transcript-search
description: Searches Zoom Contact Center / ZVA call transcripts (voice WebVTT + WhatsApp ai_chat) by phone number, patient name, free text, date range, time window, or engagement_id. Use when the user asks "why was this appointment/call booked like this?", "find the call/transcript for phone X", "what did the bot say on date Y", "show me the conversation for patient Z", "pull the ZVA transcript", or needs to audit what an ALESTRA voice/WhatsApp bot actually said vs what landed in the DB.
---

# Zoom Transcript Search

Find and dump the actual ALESTRA bot conversation behind an appointment or call. Voice calls come back as parsed WebVTT; WhatsApp chats as message lists.

## Notas para Sojasa (Martin)
- Credenciales: las lee del `.env` del dashboard; no hay que pasar `--env`.
- Facebook/Instagram/chat web también salen como `ai_chat` (agente `chat_agent`); el reporte de chats trae ~24 h de rezago, así que para un chat de hoy usa `--to` mañana.
- Solo lectura: este script no escribe nada en Zoom.

## Rastrear transferencias de voz a recepción (27/10/2026)

Para tickets de "el bot dijo que me comunicaba y nadie contestó". Solo lectura, hora de CDMX, sin nombres de agentes
(salvo `--nombres`):

```bash
node scripts/rastrear_transferencias_voz.mjs --engagement <id>          # línea de tiempo de una llamada
node scripts/rastrear_transferencias_voz.mjs --from 2026-10-01 --to 2026-10-26 [--cola QRO] [--csv salida.csv]
```

- Toma las llamadas que entraron a una cola `…_BOT` (a donde el flujo manda lo que sale del VoiceBot por transferencia o
  por silencio) y dice si las atendieron o qué pasó: le sonó a un agente y no contestó, la rechazó, el paciente colgó
  mientras sonaba, nadie disponible o desbordó (a los 608 s la cola termina la llamada).
- Eventos de Zoom: `Handled by Bot` → `Route To` (cola) → `Agent Ringing` / `Agent Miss` / `Agent Reject` / `Agent Accept`
  → `Overflowed` → `Consumer Hangup`.
- Permisos agregados el 27/10/2026 a la app "Whatsapp outbound connector" (la de `ZOOM_CC_CLIENT_ID`):
  `contact_center:read:list_engagements`, `list_queues`, `list_users`, `engagement_log`, `engagement_report`, entre otros.
- Quién contesta las colas es operación de Sojasa (fuera de alcance): esto sirve como evidencia, no para corregir.



- Auditing why a booking went wrong (wrong clinic, wrong doctor, wrong modality) — compare what the bot *said/confirmed* vs what got written to `HPAGENDACITAS`.
- Locating the call/chat for a given phone, patient name, or `cve_cita` time.
- Confirming whether a flow was voice or WhatsApp, and which `flow_name`/site it ran.

## Prerequisites

- **Node 18+** (uses global `fetch`).
- **Zoom S2S credentials** in an `.env` file. By default the script reads the omnichannel platform's env:
  `~/Developer/axtel/axte-v2/sojasa-omnichannel-platform/.env`
  Keys used: `ZOOM_CC_CLIENT_ID`, `ZOOM_CC_CLIENT_SECRET`, `ZOOM_CC_ACCOUNT_ID` (the same `Sistema ALESTRA` S2S app db_sojasa uses). Override with `--env <path>`.
- Required Zoom scopes (already granted on that app): `contact_center:read:list_recordings:admin`, `zva:read:list_transcripts:admin`, `conversation:read:transcript:admin`.

## How transcripts are stored (important)

There are **no local transcript files or DB tables** — transcripts are fetched on demand from Zoom:

| Channel | Zoom endpoint | Coverage |
|---------|---------------|----------|
| Voice   | `/contact_center/recordings` → `transcript_url` (WebVTT) + audio | ~100% |
| WhatsApp/chat | `/virtual_agent/report/transcripts?agent_types=ai_chat` | full message list |

Zoom only retains recordings/transcripts for ~30 days — act promptly on old calls.

## Usage

```bash
node scripts/search_transcripts.mjs [options]
```

Options:
- `--phone <digits>` — match by consumer phone (last 10 digits) and by digits appearing in the transcript text.
- `--name "<text>"` / `--text "<text>"` — case-insensitive substring searched inside messages (patient name, a word the bot said, etc.).
- `--engagement <id>` — pull one specific engagement.
- `--from <YYYY-MM-DD>` / `--to <YYYY-MM-DD>` — UTC window (default: last 7 days).
- `--channel voice|chat|both` — default `both`.
- `--time <ISO>` — center a ±3h voice window on a UTC instant (use when the caller ID differs from the patient phone).
- `--env <path>` — alternate `.env` with Zoom creds.
- `--list` — just enumerate engagements in the window (metadata only, no filtering).

Provide at least one of `--phone/--name/--text/--engagement/--time`, or use `--list`.

## Recipes

Find the call for a phone over a few days:
```bash
node scripts/search_transcripts.mjs \
  --phone 5512345678 --from 2026-06-18 --to 2026-06-21
```

Caller ID differs from the patient phone (common when someone books "for a relative") — search by **patient name** instead, narrowed to the booking day:
```bash
node scripts/search_transcripts.mjs \
  --name "JUAN ALBERTO TORRES" --from 2026-06-19 --to 2026-06-20
```

Tie a booking to its call: get `FEC_REG` (creation time, Mexico Central = UTC−6) from `HPAGENDACITAS`, convert to UTC, then:
```bash
node scripts/search_transcripts.mjs \
  --time 2026-06-19T21:48:00Z --channel voice --from 2026-06-19 --to 2026-06-20
```

Scan everything in a window (triage):
```bash
node scripts/search_transcripts.mjs \
  --list --from 2026-06-19 --to 2026-06-20
```

## Tips & gotchas

- **Caller ID ≠ patient phone.** A patient's `TEL_PAC`/WhatsApp may differ from the line they called from (e.g. a relative booking). If `--phone` finds nothing, search `--name` or `--time`.
- **`cve_medico` is per-site.** When auditing a doctor mismatch, remember the same `cve_medico` number maps to different doctors in different clinics — see the `project_cross_site_cve_medico_collision` memory.
- **Times:** Zoom `recording_start_time` is UTC (ISO). `HPAGENDACITAS.FEC_REG` is Mexico Central (UTC−6). Add 6h to FEC_REG to get the UTC instant for `--time`.
- If you get a `scope` error, the S2S app is missing a Zoom scope — check the app config in the Zoom marketplace.
