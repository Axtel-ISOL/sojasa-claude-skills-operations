#!/usr/bin/env python3
"""Gráficas del deck — v2 pulida. Reglas dataviz: paleta validada, una escala,
marcas delgadas con separadores, etiquetas directas selectivas, grid recesivo,
texto en tinta. Acentos: azul=volumen, naranja=WhatsApp/fuera de horario,
aqua=conversión (citas atendidas / resuelto por bot)."""
import json, os, datetime, collections
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.dates as mdates
from matplotlib.ticker import MaxNLocator, FuncFormatter
from matplotlib.patches import Patch, FancyArrowPatch

BASE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(BASE, "charts"); os.makedirs(OUT, exist_ok=True)
AZUL, NARANJA, AQUA = "#2a78d6", "#eb6834", "#1baf7a"
AZUL_SUAVE = "#bcd5f2"
GRIS, GRISC = "#9a9994", "#dddddb"
SURFACE, INK, INK2, GRID = "#ffffff", "#0b0b0b", "#52514e", "#ececea"
plt.rcParams.update({
    "figure.facecolor": SURFACE, "axes.facecolor": SURFACE,
    "font.family": "Helvetica Neue", "text.color": INK,
    "axes.edgecolor": GRID, "axes.labelcolor": INK2,
    "xtick.color": INK2, "ytick.color": INK2,
    "axes.grid": True, "grid.color": GRID, "grid.linewidth": 0.9,
    "axes.spines.top": False, "axes.spines.right": False,
    "axes.spines.left": False, "font.size": 14,
})
MES_LBL = {"2026-07": "Julio", "2026-08": "Agosto", "2026-09": "Septiembre*"}
MESES = ["2026-07", "2026-08", "2026-09"]
miles = FuncFormatter(lambda v, _: f"{v:,.0f}")

zva = json.load(open(f"{BASE}/zva_aggregates.json"))
dbj = json.load(open(f"{BASE}/db_aggregates.json"))
chat_msgs = json.load(open(f"{BASE}/chat_msgs_agg.json"))
sites = dict(dbj["sites"])
SAT = f"{BASE}/satelite_data.json"
if os.path.exists(SAT) and os.path.getsize(SAT) > 10:
    sites["satelite"] = json.load(open(SAT)); print("satélite INCLUIDO")

def fmt(n): return f"{n:,}"
def save(fig, name):
    fig.savefig(f"{OUT}/{name}", dpi=200, bbox_inches="tight", facecolor=SURFACE)
    plt.close(fig); print("chart:", name)

voz_mes = {m: zva["ai_voice"]["por_mes"].get(m, 0) for m in MESES}
voz_mes["2026-07"] += zva["ai_voice"]["por_mes"].get("2026-06", 0)
chat_mes = {m: zva["ai_chat"]["por_mes"].get(m, 0) for m in MESES}

# ---------------- C1: conversaciones por mes (con etiquetas por segmento y % crecimiento)
fig, ax = plt.subplots(figsize=(9.0, 4.6))
x = range(3)
v = [voz_mes[m] for m in MESES]; c = [chat_mes[m] for m in MESES]
tot = [ci + vi for ci, vi in zip(c, v)]
ax.bar(x, c, 0.5, color=NARANJA, label="WhatsApp", edgecolor=SURFACE, linewidth=2)
ax.bar(x, v, 0.5, bottom=c, color=AZUL, label="Voz", edgecolor=SURFACE, linewidth=2)
for i in x:
    ax.text(i, tot[i] + tot[1] * 0.03, fmt(tot[i]), ha="center", fontsize=17, fontweight="bold", color=INK)
    ax.text(i, c[i] / 2, fmt(c[i]), ha="center", va="center", fontsize=12.5, fontweight="bold", color="#ffffff")
    ax.text(i, c[i] + v[i] / 2, fmt(v[i]), ha="center", va="center", fontsize=12.5, fontweight="bold", color="#ffffff")
g = (tot[1] / tot[0] - 1) * 100
ax.text(1, tot[1] + tot[1] * 0.115, f"+{g:.0f}% vs julio", ha="center", fontsize=13.5,
        fontweight="bold", color=AQUA)
ax.set_xticks(x); ax.set_xticklabels([MES_LBL[m] for m in MESES], fontsize=14)
ax.set_ylim(0, max(tot) * 1.26)
ax.yaxis.set_major_locator(MaxNLocator(5)); ax.yaxis.set_major_formatter(miles)
ax.tick_params(length=0)
ax.legend(frameon=False, loc="upper left", fontsize=13)
ax.set_axisbelow(True); ax.grid(axis="x", visible=False)
save(fig, "c1_conversaciones_mes.png")

# ---------------- C2: tráfico diario (área suave + pico anotado)
dias = collections.Counter()
for at in ("ai_voice", "ai_chat"):
    for k, n in zva[at]["por_dia"].items():
        if k >= "2026-07-01": dias[k] += n
fechas = sorted(dias); ys = [dias[f] for f in fechas]
xs = [datetime.date.fromisoformat(f) for f in fechas]
roll = [sum(ys[max(0, i - 6):i + 1]) / len(ys[max(0, i - 6):i + 1]) for i in range(len(ys))]
fig, ax = plt.subplots(figsize=(10.2, 4.4))
ax.fill_between(xs, roll, color=AZUL_SUAVE, alpha=0.45, linewidth=0)
ax.plot(xs, ys, color=GRISC, linewidth=1.1)
ax.plot(xs, roll, color=AZUL, linewidth=2.6, label="Promedio móvil 7 días")
imax = ys.index(max(ys))
ax.plot([xs[imax]], [ys[imax]], "o", color=NARANJA, markersize=8, markeredgecolor=SURFACE, markeredgewidth=1.5)
ax.annotate(f"pico: {fmt(ys[imax])} el {xs[imax].strftime('%d %b')}",
            xy=(xs[imax], ys[imax]), xytext=(xs[imax] - datetime.timedelta(days=26), ys[imax] * 0.99),
            fontsize=12.5, color=INK2, arrowprops=dict(arrowstyle="-", color=INK2, lw=0.9))
prom = sum(ys) / len(ys)
ax.axhline(prom, color=INK2, linewidth=1, linestyle=(0, (4, 4)))
ax.text(xs[2], prom + 8, f"promedio {prom:.0f}/día", fontsize=12.5, color=INK2)
ax.legend(frameon=False, loc="upper left", fontsize=13)
ax.set_ylim(0, max(ys) * 1.12)
ax.yaxis.set_major_locator(MaxNLocator(5)); ax.tick_params(length=0)
ax.set_axisbelow(True); ax.grid(axis="x", visible=False)
ax.xaxis.set_major_formatter(mdates.DateFormatter("%d %b"))
ax.xaxis.set_major_locator(mdates.WeekdayLocator(byweekday=0, interval=2))
save(fig, "c2_trafico_diario.png")

# ---------------- C3: por hora (bloques nocturnos sombreados + % por franja)
horas = collections.Counter()
for at in ("ai_voice", "ai_chat"):
    for h, n in zva[at]["por_hora"].items(): horas[int(h)] += n
total_eng = sum(horas.values())
fuera = sum(n for h, n in horas.items() if h < 8 or h >= 20)
fig, ax = plt.subplots(figsize=(10.2, 4.2))
vals = [horas.get(h, 0) for h in range(24)]
cols = [AZUL if 8 <= h < 20 else NARANJA for h in range(24)]
ax.axvspan(-0.6, 7.5, color="#faf3ef", zorder=0)
ax.axvspan(19.5, 23.6, color="#faf3ef", zorder=0)
ax.bar(range(24), vals, 0.72, color=cols, edgecolor=SURFACE, linewidth=1.5, zorder=2)
hmax = vals.index(max(vals))
ax.text(hmax, vals[hmax] + max(vals) * 0.04, f"pico {hmax}:00", ha="center", fontsize=12.5, color=INK2)
ax.set_xticks(range(0, 24, 2)); ax.set_xticklabels([f"{h}h" for h in range(0, 24, 2)], fontsize=12)
ax.set_xlim(-0.8, 23.8); ax.set_ylim(0, max(vals) * 1.14)
ax.yaxis.set_major_locator(MaxNLocator(4)); ax.tick_params(length=0)
ax.set_axisbelow(True); ax.grid(axis="x", visible=False)
ax.legend(handles=[Patch(color=AZUL, label=f"Horario hábil 8–20 h · {100 - fuera/total_eng*100:.0f}%"),
                   Patch(color=NARANJA, label=f"Fuera de horario · {fuera/total_eng*100:.0f}% ({fmt(fuera)} conversaciones)")],
          frameon=False, loc="upper center", bbox_to_anchor=(0.5, -0.08), ncol=2, fontsize=12.5)
save(fig, "c3_horas.png")

# ---------------- C4: outcomes por canal (con n por canal)
fig, ax = plt.subplots(figsize=(9.4, 3.6))
labels = {"Containment": "Resuelto por el bot", "Escalation": "Transferido a agente", "nonEngagedDropOff": "Abandono sin interacción"}
colors = {"Containment": AQUA, "Escalation": AZUL, "nonEngagedDropOff": GRISC}
tcolor = {"Containment": "#ffffff", "Escalation": "#ffffff", "nonEngagedDropOff": INK2}
canales = [("ai_voice", "Voz"), ("ai_chat", "WhatsApp")]
for j, (at, nombre) in enumerate(canales):
    o = zva[at]["outcomes"]; tot_o = sum(o.values()); left = 0
    for k in ("Containment", "Escalation", "nonEngagedDropOff"):
        w = o.get(k, 0) / tot_o * 100
        ax.barh(1 - j, w, 0.52, left=left, color=colors[k], edgecolor=SURFACE, linewidth=2)
        if w > 8:
            ax.text(left + w / 2, 1 - j, f"{w:.0f}%", ha="center", va="center", fontsize=13.5,
                    color=tcolor[k], fontweight="bold")
        left += w
ax.set_yticks([1, 0])
ax.set_yticklabels([f"Voz\n{fmt(sum(zva['ai_voice']['outcomes'].values()))} conv.",
                    f"WhatsApp\n{fmt(sum(zva['ai_chat']['outcomes'].values()))} conv."], fontsize=12.5)
ax.set_xlim(0, 100); ax.set_xticks([]); ax.grid(visible=False)
ax.legend(handles=[Patch(color=colors[k], label=v) for k, v in labels.items()],
          frameon=False, loc="upper center", bbox_to_anchor=(0.5, -0.05), ncol=3, fontsize=12)
save(fig, "c4_outcomes.png")

# ---------------- C5: citas por mes (con tasa de asistencia)
tot_mes = {m: {"total": 0, "canceladas": 0, "atendidas": 0, "confirmadas": 0} for m in MESES}
for s in sites.values():
    for r in s.get("bot_mes", []):
        if r["mes"] in tot_mes:
            for f in ("total", "canceladas", "atendidas", "confirmadas"):
                tot_mes[r["mes"]][f] += r.get(f, 0)
fig, ax = plt.subplots(figsize=(9.0, 4.6))
at_ = [tot_mes[m]["atendidas"] for m in MESES]
ca = [tot_mes[m]["canceladas"] for m in MESES]
vg = [tot_mes[m]["total"] - tot_mes[m]["atendidas"] - tot_mes[m]["canceladas"] for m in MESES]
tt = [tot_mes[m]["total"] for m in MESES]
ax.bar(x, at_, 0.5, color=AQUA, label="Atendidas en clínica", edgecolor=SURFACE, linewidth=2)
ax.bar(x, vg, 0.5, bottom=at_, color=AZUL, label="Agendadas (por ocurrir / no asistió)", edgecolor=SURFACE, linewidth=2)
ax.bar(x, ca, 0.5, bottom=[a + b for a, b in zip(at_, vg)], color=GRISC, label="Canceladas", edgecolor=SURFACE, linewidth=2)
for i in x:
    ax.text(i, tt[i] + max(tt) * 0.03, fmt(tt[i]), ha="center", fontsize=17, fontweight="bold", color=INK)
    if at_[i] > 60:
        ax.text(i, at_[i] / 2, fmt(at_[i]), ha="center", va="center", fontsize=12.5, fontweight="bold", color="#ffffff")
ax.set_xticks(x); ax.set_xticklabels([MES_LBL[m] for m in MESES], fontsize=14)
ax.yaxis.set_major_locator(MaxNLocator(5)); ax.tick_params(length=0)
ax.set_ylim(0, max(tt) * 1.2)
ax.legend(frameon=False, loc="upper left", fontsize=12)
ax.set_axisbelow(True); ax.grid(axis="x", visible=False)
save(fig, "c5_citas_mes.png")

# ---------------- C6: por clínica (con % del total)
SITE_LBL = {"satelite": "Satélite", "mixcoac": "Mixcoac", "monterrey": "Monterrey",
            "guadalajara": "Guadalajara", "puebla": "Puebla", "queretaro": "Querétaro"}
per_site = {k: sum(r["total"] for r in s.get("bot_mes", [])) for k, s in sites.items()}
orden = [s for s in sorted(per_site, key=per_site.get, reverse=True) if per_site[s] > 0]
tot_sites = sum(per_site[s] for s in orden)
fig, ax = plt.subplots(figsize=(9.0, 4.4))
ypos = range(len(orden) - 1, -1, -1)
ax.barh(list(ypos), [per_site[s] for s in orden], 0.58, color=AZUL, edgecolor=SURFACE, linewidth=1.5)
for i, s_ in enumerate(orden):
    n = per_site[s_]
    ax.text(n + tot_sites * 0.006, len(orden) - 1 - i, f"{fmt(n)}  ·  {n/tot_sites*100:.0f}%",
            va="center", fontsize=13, color=INK)
ax.set_yticks(list(ypos)); ax.set_yticklabels([SITE_LBL[s_] for s_ in orden], fontsize=13.5)
ax.set_xticks([]); ax.grid(visible=False)
ax.set_xlim(0, max(per_site[s] for s in orden) * 1.24)
save(fig, "c6_citas_sitio.png")

# ---------------- C7: participación 1ª vez (con conteos)
share = {m: {"bot": 0, "otros": 0} for m in MESES}
for s in sites.values():
    for r in s.get("share_1ravez_mes", []):
        if r["mes"] in share: share[r["mes"]][r["quien"]] += r["n"]
fig, ax = plt.subplots(figsize=(9.0, 4.4))
pct = [share[m]["bot"] / max(share[m]["bot"] + share[m]["otros"], 1) * 100 for m in MESES]
ax.bar(x, pct, 0.48, color=AZUL, edgecolor=SURFACE, linewidth=2)
ax.bar(x, [100 - p for p in pct], 0.48, bottom=pct, color=GRISC, edgecolor=SURFACE, linewidth=2)
for i, m in enumerate(MESES):
    ax.text(i, pct[i] / 2, f"{pct[i]:.0f}%", ha="center", va="center", fontsize=19, fontweight="bold", color="#ffffff")
    ax.text(i, pct[i] + 4.5, f"{fmt(share[m]['bot'])} de {fmt(share[m]['bot'] + share[m]['otros'])} citas",
            ha="center", fontsize=11.5, color=INK2)
ax.set_xticks(x); ax.set_xticklabels([MES_LBL[m] for m in MESES], fontsize=14)
ax.set_ylim(0, 100); ax.set_yticks([0, 50, 100]); ax.set_yticklabels(["0%", "50%", "100%"])
ax.tick_params(length=0); ax.set_axisbelow(True); ax.grid(axis="x", visible=False)
ax.legend(handles=[Patch(color=AZUL, label="Agendadas por el bot"), Patch(color=GRISC, label="Mostrador y otros canales")],
          frameon=False, loc="upper center", bbox_to_anchor=(0.5, -0.1), ncol=2, fontsize=12.5)
save(fig, "c7_share.png")

# ---------------- C8: qué usan los pacientes (agendar destacado en aqua)
fam = collections.Counter()
FAMILIA = [("Consultar_precios", "Consultar precios y promociones"), ("Available_space", "Ver horarios disponibles"),
           ("Validar_fecha", "Validar fechas"), ("Schedule_appointment", "Agendar cita"),
           ("Encuesta", "Encuesta / tipificación"), ("Buscar_referidor", "Referidor (cómo nos conoció)"),
           ("Client_History", "Historial del paciente"), ("Patient_PreCall", "Contexto pre-llamada"),
           ("Cancelar", "Cancelar cita"), ("Reagendar", "Reagendar cita"), ("Cambiar_modalidad", "Cambiar modalidad")]
for at in ("ai_voice", "ai_chat"):
    for tool, n in zva[at]["top_tools"].items():
        for pref, nombre in FAMILIA:
            if tool.lower().startswith(pref.lower()):
                fam[nombre] += n; break
top = fam.most_common(8)[::-1]
fig, ax = plt.subplots(figsize=(9.6, 4.8))
cols = [AQUA if nombre == "Agendar cita" else AZUL for nombre, _ in top]
ax.barh(range(len(top)), [n for _, n in top], 0.58, color=cols, edgecolor=SURFACE, linewidth=1.5)
mx = max(n for _, n in top)
for i, (nombre, n) in enumerate(top):
    ax.text(n + mx * 0.012, i, fmt(n), va="center", fontsize=13, color=INK,
            fontweight="bold" if nombre == "Agendar cita" else "normal")
ax.set_yticks(range(len(top))); ax.set_yticklabels([n for n, _ in top], fontsize=13)
ax.set_xticks([]); ax.grid(visible=False)
ax.set_xlim(0, mx * 1.12)
save(fig, "c8_tools.png")

# ---------------- C9: embudo con conversiones entre etapas
total_conv = sum(voz_mes.values()) + sum(chat_mes.values())
citas = sum(tot_mes[m]["total"] for m in MESES)
conf = sum(tot_mes[m]["confirmadas"] for m in MESES)
aten = sum(tot_mes[m]["atendidas"] for m in MESES)
steps = [("Conversaciones atendidas", total_conv, GRISC, INK2),
         ("Citas agendadas por el bot", citas, AZUL, "#ffffff"),
         ("Citas confirmadas", conf, NARANJA, "#ffffff"),
         ("Pacientes atendidos en clínica", aten, AQUA, "#ffffff")]
fig, ax = plt.subplots(figsize=(10.0, 4.6))
nsteps = len(steps)
for i, (lbl, n, col, _tc) in enumerate(steps):
    y = nsteps - 1 - i
    ax.barh(y, n, 0.6, color=col, edgecolor=SURFACE, linewidth=1.5)
    ax.text(n + total_conv * 0.012, y, fmt(n), va="center", fontsize=15, fontweight="bold", color=INK)
    ax.text(-total_conv * 0.015, y, lbl, va="center", ha="right", fontsize=13.5, color=INK)
    if i > 0:
        prev = steps[i - 1][1]
        ax.annotate(f"·  {n/prev*100:.0f}% del paso anterior",
                    xy=(n + total_conv * 0.012, y), xytext=(58, 0), textcoords="offset points",
                    va="center", fontsize=11.5, color=INK2)
ax.set_yticks([]); ax.set_xticks([]); ax.grid(visible=False)
ax.set_xlim(-total_conv * 0.40, total_conv * 1.12)
for sp in ax.spines.values(): sp.set_visible(False)
save(fig, "c9_funnel.png")

# ---------------- C10: antes/después
meses_ad = [f"2026-{m:02d}" for m in range(1, 10)]
bot_m = {m: 0 for m in meses_ad}; otros_m = {m: 0 for m in meses_ad}
for s in sites.values():
    for r in s.get("todas_mes", []):
        if r["mes"] in bot_m:
            (bot_m if r["quien"] == "bot" else otros_m)[r["mes"]] += r["n"]
tops = [bot_m[m] + otros_m[m] for m in meses_ad]
ymax = max(tops) * 1.30
fig, ax = plt.subplots(figsize=(10.8, 4.9))
xs_ = range(9)
ax.axvspan(5.5, 8.6, color="#f2f7fd", zorder=0)
ax.bar(xs_, [otros_m[m] for m in meses_ad], 0.6, color=GRISC, label="Mostrador y otros canales", edgecolor=SURFACE, linewidth=1.5, zorder=2)
ax.bar(xs_, [bot_m[m] for m in meses_ad], 0.6, bottom=[otros_m[m] for m in meses_ad], color=AZUL, label="Agendadas por el bot", edgecolor=SURFACE, linewidth=1.5, zorder=2)
for i, m in enumerate(meses_ad):
    t_ = tops[i]
    ax.text(i, t_ + ymax * 0.018, fmt(t_), ha="center", fontsize=11.5, color=INK2)
    if bot_m[m] / max(t_, 1) >= 0.01:
        ax.text(i, t_ + ymax * 0.062, f"{bot_m[m]/t_*100:.0f}% bot", ha="center", fontsize=11.5, fontweight="bold", color=AZUL)
ax.axvline(5.5, color=INK2, linewidth=1.2, linestyle=(0, (4, 3)))
ax.text(5.42, ymax * 0.985, "lanzamiento del bot", fontsize=12.5, color=INK2, va="top", ha="right")
ax.set_xticks(list(xs_)); ax.set_xticklabels(["Ene", "Feb", "Mar", "Abr", "May", "Jun", "Jul", "Ago", "Sep*"], fontsize=12.5)
ax.set_ylim(0, ymax); ax.set_xlim(-0.6, 8.6)
ax.yaxis.set_major_locator(MaxNLocator(5)); ax.yaxis.set_major_formatter(miles)
ax.tick_params(length=0)
ax.legend(frameon=False, loc="upper center", bbox_to_anchor=(0.5, -0.09), ncol=2, fontsize=12.5)
ax.set_axisbelow(True); ax.grid(axis="x", visible=False)
save(fig, "c10_antes_despues.png")
antes_prom = sum(tops[:6]) / 6
despues_prom = sum(tops[6:]) / 3

kpis = {
    "total_conversaciones": total_conv, "voz": sum(voz_mes.values()), "chat": sum(chat_mes.values()),
    "min_voz": zva["ai_voice"]["dur_min"],
    "msgs_whatsapp": sum(chat_msgs["msgs_por_mes"].values()),
    "citas": citas, "atendidas": aten, "confirmadas": conf,
    "canceladas": sum(tot_mes[m]["canceladas"] for m in MESES),
    "prom_diario": round(prom),
    "prom_diario_agosep": round(sum(n for f, n in dias.items() if f >= "2026-08-01") / max(len([f for f in dias if f >= "2026-08-01"]), 1)),
    "pct_fuera_horario": round(fuera / total_eng * 100),
    "contencion_voz": round(zva["ai_voice"]["outcomes"].get("Containment", 0) / max(sum(zva["ai_voice"]["outcomes"].values()), 1) * 100),
    "contencion_chat": round(zva["ai_chat"]["outcomes"].get("Containment", 0) / max(sum(zva["ai_chat"]["outcomes"].values()), 1) * 100),
    "share_prom": round(sum(pct) / 3),
    "antes_prom_mes": round(antes_prom), "despues_prom_mes": round(despues_prom),
    "delta_pct": round((despues_prom - antes_prom) / antes_prom * 100),
    "bot_share_todas": round(sum(bot_m[m] for m in meses_ad[6:]) / max(sum(tops[6:]), 1) * 100),
    "incluye_satelite": "satelite" in sites,
    "dur_prom_voz_s": zva["ai_voice"]["dur_prom_s"],
}
json.dump(kpis, open(f"{BASE}/kpis.json", "w"))
print("KPIs OK")
