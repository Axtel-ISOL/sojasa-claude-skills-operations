#!/usr/bin/env python3
"""
Un día del bot de Sojasa en cifras (solo lectura).

Dada una fecha (hora de México), baja de la API de Zoom todas las conversaciones del bot de ese día
(voz y chat), las cruza con las grabaciones (sede/flujo) y con los logs de la API de citas en Azure,
y calcula la estadística que se necesita para dimensionar un reporte:
cuántas llamadas y chats hubo, por sede, por agente y por canal; cuántas se resolvieron, se transfirieron
o se abandonaron; cuántos intentos de agendado y cuántas citas se crearon; cuántos errores hubo; y, si se
indican los engagements reportados, qué porcentaje del día representan.

Uso:
  python3 dia_en_cifras.py 2026-09-08
  python3 dia_en_cifras.py 2026-09-08 --engagement ovxSpIO5TIa15QA7U-B6Fg --engagement Tcal3SZZTGiSNOLluZMqIg
  python3 dia_en_cifras.py 2026-09-08 --sin-azure          # sin logs de Azure (más rápido)
  python3 dia_en_cifras.py 2026-09-08 --json salida.json   # guarda el detalle

Credenciales: ZOOM_CC_CLIENT_ID / ZOOM_CC_CLIENT_SECRET / ZOOM_CC_ACCOUNT_ID del .env del dashboard
(SOJASA_ENV_DASHBOARD). Nunca se imprimen. Azure: sesión de `az` ya iniciada.

Notas:
- Zoom entrega las horas en UTC; México es UTC-6 sin horario de verano. El día se filtra por hora de México.
- Los chats cierran 24 h después de iniciar: un día se puede analizar completo a partir del día siguiente.
- Las grabaciones de voz se conservan ~30 días; el reporte de engagements dura más. Sin grabación no hay sede
  de la llamada, pero sí el conteo.
"""
import argparse, base64, collections, datetime as dt, json, os, re, subprocess, sys, urllib.parse, urllib.request

ENV = os.environ.get("SOJASA_ENV_DASHBOARD", os.path.expanduser("~/Developer/axtel/axte-v2/sojasa-omnichannel-platform/.env"))
WORKSPACE_API = "78593cd4-83d9-4872-afc9-7490b844b6df"
APP_API = "app-zva-api-sojasa-production"
CDMX = dt.timezone(dt.timedelta(hours=-6))
SEDE_POR_FLUJO = {"MIX": "mixcoac", "SAT": "satelite", "GDL": "guadalajara", "MTY": "monterrey", "PUE": "puebla", "QRO": "queretaro"}


def leer_env():
    txt = open(ENV, encoding="utf-8").read()
    g = lambda k: (re.search(rf'^{k}=["\']?(.*?)["\']?\s*$', txt, re.M) or [None, None])[1]
    cid, sec, acc = g("ZOOM_CC_CLIENT_ID"), g("ZOOM_CC_CLIENT_SECRET"), g("ZOOM_CC_ACCOUNT_ID")
    if not (cid and sec and acc):
        sys.exit(f"ERROR: faltan ZOOM_CC_* en {ENV}")
    return cid, sec, acc


def token():
    cid, sec, acc = leer_env()
    req = urllib.request.Request(
        f"https://zoom.us/oauth/token?grant_type=account_credentials&account_id={acc}", method="POST",
        headers={"Authorization": "Basic " + base64.b64encode(f"{cid}:{sec}".encode()).decode()})
    return json.load(urllib.request.urlopen(req, timeout=30))["access_token"]


class Zoom:
    def __init__(self):
        self.tok = token()

    def get(self, path, **params):
        for intento in range(4):
            q = urllib.parse.urlencode(params)
            r = urllib.request.Request(f"https://api.zoom.us/v2{path}?{q}", headers={"Authorization": "Bearer " + self.tok})
            try:
                return json.load(urllib.request.urlopen(r, timeout=90))
            except urllib.error.HTTPError as e:
                if e.code == 401:
                    self.tok = token(); continue
                if e.code == 429:
                    import time; time.sleep(5 * (intento + 1)); continue
                body = e.read()[:200].decode(errors="ignore")
                sys.stderr.write(f"HTTP {e.code} en {path}: {body}\n")
                return {}
        return {}

    def paginar(self, path, clave, **params):
        out, tok = [], ""
        while True:
            p = dict(params, page_size=100)
            if tok:
                p["next_page_token"] = tok
            d = self.get(path, **p)
            out.extend(d.get(clave) or [])
            tok = d.get("next_page_token") or ""
            if not tok:
                break
        return out


def a_cdmx(iso):
    if not iso:
        return None
    return dt.datetime.fromisoformat(iso.replace("Z", "+00:00")).astimezone(CDMX)


def sede_de_flujo(flow):
    if not flow:
        return None
    if "OUTBOUND" in flow.upper():
        return "saliente"
    m = re.search(r"VOICE-AGENT-LOGIC-([A-Z]{3})", flow)
    if m:
        return SEDE_POR_FLUJO.get(m.group(1), m.group(1))
    if "MIXCOAC ENGLISH" in flow.upper():
        return "mixcoac"
    return flow


def pct(n, d):
    return f"{(100.0 * n / d):.0f}%" if d else "—"


def consulta_azure(fecha):
    """Conteos del día en los logs de la API (ventana en UTC equivalente al día de México)."""
    ini = dt.datetime.combine(fecha, dt.time(0, 0), CDMX).astimezone(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    fin = dt.datetime.combine(fecha + dt.timedelta(days=1), dt.time(0, 0), CDMX).astimezone(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    kql = (
        f"ContainerAppConsoleLogs_CL | where TimeGenerated between (datetime({ini}) .. datetime({fin})) "
        f"| where ContainerAppName_s == '{APP_API}' | summarize "
        "citas_creadas=countif(Log_s has 'Successfully created ALESTRA appointment'), "
        "reagendas=countif(Log_s has 'Successfully updated ALESTRA appointment'), "
        "intentos_smart_booking=countif(Log_s has 'smart-booking site_id resolution'), "
        "sin_disponibilidad=countif(Log_s has 'No availability in smart booking'), "
        "errores_agendado=countif(Log_s has 'Error creating smart appointment'), "
        "a_humano=countif(Log_s has 'requiere agente humano' or Log_s has 'INGRESO A TRATAMIENTO'), "
        "discrepancias_1a_2a=countif(Log_s has 'Discrepancia 1ra/2da vez'), "
        "guard_doble_agenda=countif(Log_s has 'Guard anti doble-agenda'), "
        "http_5xx=countif(Log_s matches regex '\" 5[0-9][0-9] '), "
        "tracebacks=countif(Log_s has 'Traceback'), "
        "whatsapp_ok=countif(Log_s has 'Zoom WhatsApp API response status: 200'), "
        "whatsapp_error=countif(Log_s has 'Zoom WhatsApp API response status' and not(Log_s has ': 200')), "
        "correo_fallido=countif(Log_s has 'Failed to send email'), "
        "cancelaciones=countif(Log_s has 'DELETE /appointments/phone/'), "
        "confirmaciones=countif(Log_s has '/confirm HTTP/1.1\" 200')"
    )
    try:
        out = subprocess.run(["az", "monitor", "log-analytics", "query", "-w", WORKSPACE_API, "--analytics-query", kql, "-o", "json"],
                             capture_output=True, text=True, timeout=180)
        rows = json.loads(out.stdout or "[]")
        if not rows:
            return {"error": (out.stderr or "sin filas")[:200]}
        r = rows[0]; r.pop("TableName", None)
        return {k: int(v) for k, v in r.items()}
    except Exception as e:
        return {"error": str(e)[:200]}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("fecha", help="YYYY-MM-DD, DD/MM/YYYY, 'ayer' u 'hoy' (hora de México)")
    ap.add_argument("--engagement", action="append", default=[], help="ID de conversación reportada (repetible)")
    ap.add_argument("--sin-azure", action="store_true")
    ap.add_argument("--json", help="ruta para guardar el detalle")
    a = ap.parse_args()
    hoy_cdmx = dt.datetime.now(CDMX).date()
    f = a.fecha.strip().lower()
    if f == "hoy":
        fecha = hoy_cdmx
    elif f == "ayer":
        fecha = hoy_cdmx - dt.timedelta(days=1)
    elif re.match(r"^\d{2}/\d{2}/\d{4}$", f):
        fecha = dt.datetime.strptime(f, "%d/%m/%Y").date()
    else:
        fecha = dt.date.fromisoformat(f)
    if fecha == hoy_cdmx:
        sys.stderr.write("Aviso: los chats de hoy aún no cierran en Zoom (cierran a las 24 h); el conteo de chat estará incompleto.\n")
    desde, hasta = (fecha - dt.timedelta(days=1)).isoformat(), (fecha + dt.timedelta(days=1)).isoformat()

    z = Zoom()
    engs = []
    for at in ("ai_voice", "ai_chat"):
        for e in z.paginar("/virtual_agent/report/engagements", "engagements", **{"from": desde, "to": hasta, "agent_types": at}):
            e["_tipo"] = "voz" if at == "ai_voice" else "chat"
            engs.append(e)
    # el día se define por la hora de inicio en México
    dia = [e for e in engs if (a_cdmx(e.get("start_time")) or dt.datetime.min.replace(tzinfo=CDMX)).date() == fecha]
    # quitar duplicados por id
    vistos, unicos = set(), []
    for e in dia:
        if e["engagement_id"] in vistos:
            continue
        vistos.add(e["engagement_id"]); unicos.append(e)
    dia = unicos

    # grabaciones → sede y teléfono por engagement (voz)
    grabs = z.paginar("/contact_center/recordings", "recordings", **{"from": desde, "to": hasta})
    por_eng = {}
    for g in grabs:
        por_eng.setdefault(g.get("engagement_id"), g)
    grabs_dia = [g for g in grabs if (a_cdmx(g.get("recording_start_time")) or dt.datetime.min.replace(tzinfo=CDMX)).date() == fecha]
    llamadas_totales = {}
    for g in grabs_dia:
        sd = sede_de_flujo(g.get("flow_name")) or "otro"
        llamadas_totales[sd] = llamadas_totales.get(sd, 0) + 1
    for e in dia:
        g = por_eng.get(e["engagement_id"]) or {}
        e["_flujo"] = g.get("flow_name")
        e["_sede"] = sede_de_flujo(g.get("flow_name"))
        e["_telefono"] = g.get("consumer_number")
        e["_agente"] = ", ".join(sorted({ag.get("agent_name", "?") for ag in e.get("agents") or []})) or "?"
        e["_canal"] = ("voz saliente" if e["_sede"] == "saliente" else "voz") if e["_tipo"] == "voz" else ", ".join(e.get("source_types") or ["chat"]).lower()
        e["_agendo"] = any(t.lower().startswith(("schedule_appointment", "agendar")) for t in e.get("tools") or [])
        e["_hora"] = a_cdmx(e.get("start_time")).strftime("%H:%M")

    voz = [e for e in dia if e["_tipo"] == "voz"]
    chat = [e for e in dia if e["_tipo"] == "chat"]
    C = collections.Counter

    def resumen(lista):
        n = len(lista)
        out = {"total": n}
        oc = C(e.get("outcome") or "?" for e in lista)
        out["desenlace"] = {k: f"{v} ({pct(v, n)})" for k, v in oc.most_common()}
        out["con_intento_de_agendar"] = sum(1 for e in lista if e["_agendo"])
        durs = [e.get("duration") or 0 for e in lista]
        out["duracion_promedio_s"] = round(sum(durs) / n) if n else 0
        turnos = [e.get("interaction_turns") or 0 for e in lista]
        out["turnos_promedio"] = round(sum(turnos) / n, 1) if n else 0
        out["por_agente"] = dict(C(e["_agente"] for e in lista).most_common())
        out["por_hora"] = dict(sorted(C(e["_hora"][:2] + "h" for e in lista).items()))
        return out

    r = {
        "fecha": a.fecha,
        "conversaciones": len(dia),
        "voz": resumen(voz),
        "chat": resumen(chat),
        "voz_por_sede": dict(C(e["_sede"] or "sin grabación" for e in voz).most_common()),
        "llamadas_totales_grabadas": len(grabs_dia),
        "llamadas_totales_por_sede": dict(sorted(llamadas_totales.items(), key=lambda kv: -kv[1])),
        "chat_por_canal": dict(C(e["_canal"] for e in chat).most_common()),
        "chat_sin_interaccion": sum(1 for e in chat if not e.get("interaction_turns")),
        "chat_resolucion_implicita": dict(C(e.get("implicit_resolution") or "?" for e in chat if e.get("interaction_turns")).most_common()),
        "guardrails_disparados": sum(1 for e in dia if e.get("guardrail_triggers")),
        "herramientas_mas_usadas": dict(C(t for e in dia for t in (e.get("tools") or [])).most_common(12)),
    }
    if not a.sin_azure:
        if (dt.date.today() - fecha).days > 30:
            r["api_logs"] = {"error": "fecha fuera de la retención de Log Analytics (~30 días); sin logs de la API"}
        else:
            r["api_logs"] = consulta_azure(fecha)
            if "error" not in r["api_logs"] and sum(r["api_logs"].values()) == 0:
                r["api_logs"] = {"error": "la consulta no devolvió registros (¿retención o sesión de az?)"}

    # reportados
    reportados = []
    for rid in a.engagement:
        e = next((x for x in dia if x["engagement_id"] == rid), None) or next((x for x in engs if x["engagement_id"] == rid), None)
        if not e:
            reportados.append({"engagement_id": rid, "encontrado": False})
            continue
        reportados.append({
            "engagement_id": rid, "encontrado": True, "en_el_dia": e in dia,
            "inicio_cdmx": a_cdmx(e.get("start_time")).strftime("%d/%m/%Y %H:%M"), "tipo": e["_tipo"], "canal": e.get("_canal"),
            "sede": e.get("_sede") or ("n/a (chat)" if e["_tipo"] == "chat" else "sin grabación"), "agente": e.get("_agente"), "desenlace": e.get("outcome"), "duracion_s": e.get("duration"),
            "turnos": e.get("interaction_turns"), "herramientas": e.get("tools"), "skills": e.get("skills"),
            "guardrails": e.get("guardrail_triggers"), "telefono_ultimos4": (e.get("_telefono") or "")[-4:],
        })
    r["reportados"] = reportados
    total = len(dia)
    n_rep = sum(1 for x in reportados if x.get("encontrado"))
    intentos = r["voz"]["con_intento_de_agendar"] + r["chat"]["con_intento_de_agendar"]
    r["tasas"] = {
        "reportes_del_dia": n_rep,
        "tasa_de_fallo_reportado_sobre_conversaciones": pct(n_rep, total),
        "tasa_de_fallo_reportado_sobre_intentos_de_agendar": pct(n_rep, intentos),
        "contencion_voz": r["voz"]["desenlace"].get("Containment", "—"),
        "contencion_chat": r["chat"]["desenlace"].get("Containment", "—"),
    }
    if a.json:
        json.dump({"resumen": r, "engagements": dia}, open(a.json, "w", encoding="utf-8"), ensure_ascii=False, indent=1, default=str)

    # salida en Markdown
    print(f"# El {fecha.strftime('%d/%m/%Y')} en cifras (hora de México)\n")
    print(f"- Conversaciones del bot: **{total}** ({len(voz)} de voz, {len(chat)} de chat)")
    print(f"- Voz por sede: " + ", ".join(f"{k} {v}" for k, v in r["voz_por_sede"].items()))
    print(f"- Chat por canal: " + ", ".join(f"{k} {v}" for k, v in r["chat_por_canal"].items()) + f"; sin interacción del paciente: {r['chat_sin_interaccion']}")
    print(f"- Desenlace voz: " + ", ".join(f"{k} {v}" for k, v in r["voz"]["desenlace"].items()))
    print(f"- Desenlace chat: " + ", ".join(f"{k} {v}" for k, v in r["chat"]["desenlace"].items()))
    print(f"- Con intento de agendar: {intentos} ({r['voz']['con_intento_de_agendar']} voz, {r['chat']['con_intento_de_agendar']} chat)")
    print(f"- Llamadas grabadas en los flujos de voz (bot + humanos): {r['llamadas_totales_grabadas']} → " + ", ".join(f"{k} {v}" for k, v in r["llamadas_totales_por_sede"].items()) + f"; atendidas por el bot: {len(voz)} ({pct(len(voz), r['llamadas_totales_grabadas'])})")
    print(f"- Duración promedio de llamada al bot: {r['voz']['duracion_promedio_s']} s; turnos promedio en chat: {r['chat']['turnos_promedio']} (los chats quedan abiertos 24 h, su duración no es comparable)")
    print(f"- Agentes voz: " + ", ".join(f"{k} {v}" for k, v in r["voz"]["por_agente"].items()))
    print(f"- Agentes chat: " + ", ".join(f"{k} {v}" for k, v in r["chat"]["por_agente"].items()))
    print(f"- Guardrails disparados: {r['guardrails_disparados']}")
    if "api_logs" in r:
        al = r["api_logs"]
        if "error" in al:
            print(f"- API (Azure): no disponible: {al['error']}")
        else:
            print(f"- API de citas ese día: {al['citas_creadas']} citas creadas, {al['reagendas']} reagendas, {al['intentos_smart_booking']} intentos de agendado, "
                  f"{al['sin_disponibilidad']} sin disponibilidad, {al['errores_agendado']} errores de agendado, {al['a_humano']} enviados a humano, "
                  f"{al['discrepancias_1a_2a']} discrepancias 1a/2a vez, {al['http_5xx']} respuestas 5xx, {al['tracebacks']} tracebacks, "
                  f"WhatsApp {al['whatsapp_ok']} ok / {al['whatsapp_error']} error, {al['cancelaciones']} cancelaciones, {al['confirmaciones']} confirmaciones")
    print("\n## Tasas")
    for k, v in r["tasas"].items():
        print(f"- {k.replace('_', ' ')}: {v}")
    if reportados:
        print("\n## Conversaciones reportadas")
        for x in reportados:
            if not x.get("encontrado"):
                print(f"- {x['engagement_id']}: no aparece en el reporte de Zoom (¿ID incorrecto o chat aún abierto?)"); continue
            print(f"- {x['engagement_id']}: {x['inicio_cdmx']}, {x['tipo']} ({x['canal']}), sede {x['sede']}, agente {x['agente']}, desenlace {x['desenlace']}, "
                  f"{x['duracion_s']} s, {x['turnos'] if x['turnos'] is not None else '-'} turnos, herramientas: {', '.join(x['herramientas'] or []) or 'ninguna'}" + (" ⚠ fuera del día" if not x["en_el_dia"] else ""))
    print("\nPara el transcript de una conversación: zoom-transcript-search (--engagement ID). Para el porqué: sojasa-diagnostico.")


if __name__ == "__main__":
    main()
