#!/usr/bin/env python3
import json, collections, datetime, statistics, os
BASE = os.path.dirname(os.path.abspath(__file__))
agg = {}
for at in ("ai_voice","ai_chat"):
    rows = [json.loads(l) for l in open(f"{BASE}/engagements_{at}.jsonl")]
    mes=collections.Counter(); dia=collections.Counter(); hora=collections.Counter()
    dow=collections.Counter(); outcome=collections.Counter(); tools=collections.Counter()
    dur_total=0; durs=[]; consumers=set(); mes_dur=collections.Counter(); inter_total=0
    for r in rows:
        d = datetime.datetime.fromisoformat(r["start_time"].replace("Z","+00:00")) - datetime.timedelta(hours=6)
        mk = d.strftime("%Y-%m")
        mes[mk]+=1; dia[d.strftime("%Y-%m-%d")]+=1; hora[d.hour]+=1; dow[d.weekday()]+=1
        outcome[r.get("outcome") or "?"]+=1
        dur = r.get("duration") or 0
        dur_total+=dur; durs.append(dur); mes_dur[mk]+=dur
        inter_total += r.get("interaction_duration") or 0
        if r.get("consumer_id"): consumers.add(r["consumer_id"])
        for t in (r.get("tools") or []):
            tools[t.get("name") if isinstance(t,dict) else str(t)]+=1
    agg[at] = {"n":len(rows),"consumers":len(consumers),
      "dur_min":round(dur_total/60),"dur_prom_s":round(dur_total/max(len(rows),1)),
      "dur_mediana_s":statistics.median(durs) if durs else 0,"inter_min":round(inter_total/60),
      "por_mes":dict(sorted(mes.items())),"dur_mes_min":{k:round(v/60) for k,v in sorted(mes_dur.items())},
      "por_dia":dict(sorted(dia.items())),"por_hora":{str(k):hora[k] for k in sorted(hora)},
      "por_dow":{str(k):dow[k] for k in sorted(dow)},
      "outcomes":dict(outcome.most_common()),"top_tools":dict(tools.most_common(25))}
json.dump(agg, open(f"{BASE}/zva_aggregates.json","w"), ensure_ascii=False)
# chat msgs
def parse(s):
    if "/" in s:
        return datetime.datetime.strptime(":".join(s.split(":")[:3]), "%d/%m/%Y %H:%M:%S") - datetime.timedelta(hours=6)
    return datetime.datetime.fromisoformat(s.replace("Z","+00:00")).replace(tzinfo=None) - datetime.timedelta(hours=6)
mes=collections.Counter(); quien=collections.Counter()
for l in open(f"{BASE}/chat_msgs.jsonl"):
    r=json.loads(l); d=parse(r["start_time"])
    mes[d.strftime("%Y-%m")]+=r["n_msgs"]
    for k,v in (r.get("por_quien") or {}).items(): quien[k]+=v
json.dump({"msgs_por_mes":dict(sorted(mes.items())),"por_quien":dict(quien.most_common(5))},
          open(f"{BASE}/chat_msgs_agg.json","w"))
print("aggregates OK:", {at:agg[at]["n"] for at in agg}, "msgs:", sum(mes.values()))
