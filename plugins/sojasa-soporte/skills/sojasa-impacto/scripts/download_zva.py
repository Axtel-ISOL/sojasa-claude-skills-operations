#!/usr/bin/env python3
import json, time, urllib.request, urllib.parse, base64, re, os
SCRATCH = os.path.dirname(os.path.abspath(__file__))
ENV = "/Users/cesarvazquez/PycharmProjects/sojasa-omnichannel-platform/.env"
FROM, TO = "2026-07-01", "2026-09-28"
env = open(ENV).read()
g = lambda k: re.search(rf'^{k}=(.*)$', env, re.M).group(1).strip()
def new_token():
    req = urllib.request.Request(
        f"https://zoom.us/oauth/token?grant_type=account_credentials&account_id={g('ZOOM_CC_ACCOUNT_ID')}",
        method="POST",
        headers={"Authorization": "Basic " + base64.b64encode(f"{g('ZOOM_CC_CLIENT_ID')}:{g('ZOOM_CC_CLIENT_SECRET')}".encode()).decode()})
    return json.load(urllib.request.urlopen(req))["access_token"]
TOKEN = new_token()
def get(path, **params):
    global TOKEN
    for attempt in range(4):
        q = urllib.parse.urlencode(params)
        r = urllib.request.Request(f"https://api.zoom.us/v2{path}?{q}", headers={"Authorization": "Bearer " + TOKEN})
        try:
            return json.load(urllib.request.urlopen(r))
        except urllib.error.HTTPError as e:
            if e.code == 401: TOKEN = new_token(); continue
            if e.code == 429: time.sleep(5 * (attempt + 1)); continue
            print(f"HTTP {e.code}", flush=True); time.sleep(2)
        except Exception as ex:
            print("net err:", ex, flush=True); time.sleep(3)
    return {}
def windows(frm, to, days=7):
    from datetime import date, timedelta
    a = date.fromisoformat(frm); end = date.fromisoformat(to)
    while a <= end:
        b = min(a + timedelta(days=days - 1), end)
        yield a.isoformat(), b.isoformat()
        a = b + timedelta(days=1)
def download(agent_type):
    out = open(f"{SCRATCH}/engagements_{agent_type}.jsonl", "w")
    n = 0
    for wfrom, wto in windows(FROM, TO):
        tok = ""
        while True:
            params = {"from": wfrom, "to": wto, "page_size": 100, "agent_types": agent_type}
            if tok: params["next_page_token"] = tok
            d = get("/virtual_agent/report/engagements", **params)
            for r in d.get("engagements", []):
                out.write(json.dumps(r, ensure_ascii=False) + "\n"); n += 1
            tok = d.get("next_page_token", "")
            if not tok: break
    out.close(); print(f"{agent_type}: DONE {n}", flush=True); return n
# chat: solo conteo de mensajes
def download_chat_msgs():
    out = open(f"{SCRATCH}/chat_msgs.jsonl", "w"); te, tm = 0, 0
    for wfrom, wto in windows(FROM, TO):
        tok = ""
        while True:
            params = {"from": wfrom, "to": wto, "page_size": 100, "agent_types": "ai_chat"}
            if tok: params["next_page_token"] = tok
            d = get("/virtual_agent/report/transcripts", **params)
            for t in d.get("transcripts", []):
                msgs = t.get("messages") or []
                pq = {}
                for m in msgs:
                    w = (m.get("role") or m.get("sender") or "?"); pq[w] = pq.get(w, 0) + 1
                out.write(json.dumps({"start_time": t.get("start_time"), "n_msgs": len(msgs), "por_quien": pq}) + "\n")
                te += 1; tm += len(msgs)
            tok = d.get("next_page_token", "")
            if not tok: break
    out.close(); print(f"chat msgs DONE {te}/{tm}", flush=True)
for at in ("ai_voice", "ai_chat"): download(at)
download_chat_msgs()
print("ALL_DONE", flush=True)
