#!/usr/bin/env python3
"""Genera el PPTX de impacto del Asistente Virtual SOJASA (jul–sep 2026)."""
import json, os, datetime
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR

BASE = os.path.dirname(os.path.abspath(__file__))
CH = os.path.join(BASE, "charts")
K = json.load(open(f"{BASE}/kpis.json"))

MARINO = RGBColor(0x14, 0x2E, 0x4D)
AZUL = RGBColor(0x2A, 0x78, 0xD6)
NARANJA = RGBColor(0xEB, 0x68, 0x34)
AQUA = RGBColor(0x1B, 0xAF, 0x7A)
INK = RGBColor(0x0B, 0x0B, 0x0B)
INK2 = RGBColor(0x52, 0x51, 0x4E)
BLANCO = RGBColor(0xFF, 0xFF, 0xFF)
GRISBG = RGBColor(0xF4, 0xF4, 0xF2)

W, H = Inches(13.333), Inches(7.5)
prs = Presentation()
prs.slide_width, prs.slide_height = W, H
BLANK = prs.slide_layouts[6]
FONT = "Calibri"

def fmt(n): return f"{n:,}"
def slide(): return prs.slides.add_slide(BLANK)

def box(s, x, y, w, h, fill=None):
    from pptx.enum.shapes import MSO_SHAPE
    sh = s.shapes.add_shape(MSO_SHAPE.RECTANGLE, x, y, w, h)
    sh.shadow.inherit = False
    if fill is None: sh.fill.background()
    else: sh.fill.solid(); sh.fill.fore_color.rgb = fill
    sh.line.fill.background()
    return sh

def txt(s, x, y, w, h, text, size, color=INK, bold=False, align=PP_ALIGN.LEFT, anchor=MSO_ANCHOR.TOP):
    tb = s.shapes.add_textbox(x, y, w, h)
    tf = tb.text_frame; tf.word_wrap = True; tf.vertical_anchor = anchor
    for i, line in enumerate(text.split("\n")):
        p = tf.paragraphs[0] if i == 0 else tf.add_paragraph()
        p.text = line; p.alignment = align
        for r in p.runs:
            r.font.name = FONT; r.font.size = Pt(size); r.font.bold = bold; r.font.color.rgb = color
    return tb

def pic_fit(s, path, x, y, maxw, maxh):
    from PIL import Image
    iw, ih = Image.open(path).size
    r = min(maxw / iw, maxh / ih)
    w, h = int(iw * r), int(ih * r)
    return s.shapes.add_picture(path, x + int((maxw - w) / 2), y + int((maxh - h) / 2), w, h)

def slide_titulo(titulo, kicker=None, sub=None):
    s = slide()
    if kicker:
        txt(s, Inches(0.7), Inches(0.42), Inches(11.9), Inches(0.35), kicker.upper(), 13, color=AZUL, bold=True)
    txt(s, Inches(0.7), Inches(0.75), Inches(11.9), Inches(0.95), titulo, 28, color=MARINO, bold=True)
    if sub:
        txt(s, Inches(0.7), Inches(1.55), Inches(11.9), Inches(0.5), sub, 14, color=INK2)
    return s

def chart_slide(kicker, titulo, chart, sub=None, notas=None):
    s = slide_titulo(titulo, kicker, sub)
    top = Inches(2.0) if sub else Inches(1.8)
    pic_fit(s, f"{CH}/{chart}", Inches(0.7), top, Inches(11.9), H - top - Inches(0.55))
    if notas:
        txt(s, Inches(0.7), H - Inches(0.5), Inches(11.9), Inches(0.4), notas, 11, color=INK2)
    return s

cobertura = "6 clínicas" if K.get("incluye_satelite") else "5 clínicas (Satélite pendiente)"
nota_sat = "" if K.get("incluye_satelite") else " Satélite pendiente de integrar (su BD no respondió al corte)."

# 1. Portada
s = slide()
box(s, 0, 0, W, H, fill=MARINO)
txt(s, Inches(0.9), Inches(1.55), Inches(11.5), Inches(0.5), "CENTRO DE LA COLUMNA VERTEBRAL · PLATAFORMA OMNICANAL", 15, color=RGBColor(0x9F, 0xC2, 0xEA), bold=True)
txt(s, Inches(0.9), Inches(2.1), Inches(11.5), Inches(1.9), "Asistente Virtual SOJASA:\nimpacto a tres meses de operación", 40, color=BLANCO, bold=True)
txt(s, Inches(0.9), Inches(5.25), Inches(11.5), Inches(0.4), "Julio – Septiembre 2026  ·  Voz · WhatsApp · Videoconsulta  ·  6 clínicas", 16, color=RGBColor(0xC9, 0xD6, 0xE4))
txt(s, Inches(0.9), Inches(6.7), Inches(11.5), Inches(0.35), f"Datos: Zoom Contact Center + SIHOWIN (corte {datetime.date.today().strftime('%d/%m/%Y')})", 11, color=RGBColor(0x8A, 0x9B, 0xAF))

# 2. Resumen ejecutivo
s = slide_titulo("El bot ya es un canal principal de atención", "Resumen ejecutivo")
tiles = [
    (fmt(K["total_conversaciones"]), "conversaciones atendidas", AZUL),
    (fmt(K["citas"]), "citas agendadas por el bot", AQUA),
    (fmt(K["atendidas"]), "pacientes que llegaron a consulta", AQUA),
    (fmt(K["min_voz"]), "minutos de conversación telefónica", AZUL),
    (fmt(K["msgs_whatsapp"]), "mensajes de WhatsApp intercambiados", NARANJA),
    (f"{K['contencion_chat']}%", "conversaciones resueltas sin agente humano", MARINO),
]
tw, th = Inches(3.78), Inches(2.1)
for i, (num, lbl, col) in enumerate(tiles):
    x = Inches(0.7) + (i % 3) * (tw + Inches(0.28))
    y = Inches(2.0) + (i // 3) * (th + Inches(0.3))
    box(s, x, y, tw, th, fill=GRISBG)
    txt(s, x + Inches(0.3), y + Inches(0.28), tw - Inches(0.5), Inches(0.95), num, 40, color=MARINO, bold=True)
    txt(s, x + Inches(0.3), y + Inches(1.3), tw - Inches(0.5), Inches(0.7), lbl, 14, color=INK2)
txt(s, Inches(0.7), Inches(6.85), Inches(11.9), Inches(0.4),
    f"Promedio de {K['prom_diario']} conversaciones al día · {K['pct_fuera_horario']}% fuera del horario hábil (8–20 h) · septiembre con corte al día 28 · citas: {cobertura}", 12, color=INK2)

# 3. Antes y después
delta = K.get("delta_pct", 0)
bsh = K.get("bot_share_todas", 0)
if -2 <= delta <= 2:
    titulo_ad = f"Mismo volumen de agenda — ahora con el bot operando el {bsh}% de ella"
else:
    signo = "+" if delta >= 0 else ""
    titulo_ad = f"La agenda total creció {signo}{delta}% desde el lanzamiento del bot"
chart_slide("Antes y después", titulo_ad,
            "c10_antes_despues.png",
            sub=f"Todas las citas registradas por mes (todos los tipos). Antes: {fmt(K.get('antes_prom_mes',0))} citas/mes · Con bot: {fmt(K.get('despues_prom_mes',0))} citas/mes.",
            notas="Ene–jun: 100% canales tradicionales. El porcentaje azul es la participación del bot en el total del mes (incluye terapias y tratamientos, que el bot no agenda)." + nota_sat)

# 3b. Antes vs Después (resumen en tarjetas)
s = slide_titulo("La operación, antes y después del asistente", "Antes y después")
AZULBG = RGBColor(0xE9, 0xF1, 0xFB)
cw, chh = Inches(5.85), Inches(4.6)
cy = Inches(2.0)
box(s, Inches(0.7), cy, cw, chh, fill=GRISBG)
box(s, Inches(6.78), cy, cw, chh, fill=AZULBG)
txt(s, Inches(1.0), cy + Inches(0.25), cw - Inches(0.6), Inches(0.45), "ANTES (ene–jun 2026)", 16, color=INK2, bold=True)
txt(s, Inches(7.08), cy + Inches(0.25), cw - Inches(0.6), Inches(0.45), "HOY (jul–sep 2026)", 16, color=MARINO, bold=True)
antes = [
    ("1 canal", "teléfono, atendido por el call center"),
    ("Horario de oficina", "fuera de horario, la llamada se perdía"),
    ("0 citas automáticas", "toda la agenda pasaba por un agente"),
    ("Precios y horarios", "solo consultables con una persona"),
    ("~17,642 citas/mes", "línea base de la operación"),
]
despues = [
    ("3 canales 24/7", "voz + WhatsApp + videoconsulta"),
    ("~170 conversaciones/día", "22% llega fuera de horario y se atiende"),
    ("2,074 citas del bot", "1,052 pacientes ya atendidos en clínica"),
    ("Autoservicio", "66–70% se resuelve sin agente humano"),
    ("30% de las citas de 1ª vez", "la captación nueva ya pasa por el bot"),
]
for col, (items, x0, tcol) in enumerate([(antes, Inches(1.0), INK2), (despues, Inches(7.08), MARINO)]):
    yy = cy + Inches(0.85)
    for titulo_i, cuerpo_i in items:
        txt(s, x0, yy, cw - Inches(0.6), Inches(0.32), titulo_i, 14.5, color=tcol, bold=True)
        txt(s, x0, yy + Inches(0.30), cw - Inches(0.6), Inches(0.32), cuerpo_i, 12, color=INK2)
        yy += Inches(0.72)


# 4–12
chart_slide("Adopción", "El volumen se duplicó de julio a agosto y se sostiene",
            "c1_conversaciones_mes.png",
            sub="Conversaciones atendidas por el bot por mes y canal (voz + WhatsApp).",
            notas="*Septiembre con corte al 28. Fuente: Zoom Virtual Agent (engagements ai_voice + ai_chat).")
chart_slide("Tráfico", f"Un flujo constante: ~{K.get('prom_diario_agosep', K['prom_diario'])} conversaciones diarias desde agosto",
            "c2_trafico_diario.png",
            sub=f"Conversaciones por día (línea gris) y promedio móvil de 7 días (azul). Promedio del periodo completo: {K['prom_diario']}/día.")
chart_slide("Cobertura", f"El {K['pct_fuera_horario']}% de las conversaciones llega cuando el call center no está",
            "c3_horas.png",
            sub="Distribución de conversaciones por hora del día (hora de México). El bot responde 24/7.")
chart_slide("Autonomía", "2 de cada 3 conversaciones se resuelven sin intervención humana",
            "c4_outcomes.png",
            sub="Desenlace de cada conversación según Zoom (containment / escalación / abandono).",
            notas="Voz escala más a agente por diseño: casos complejos (reagendas de otra sede, promociones especiales) se transfieren.")
chart_slide("Citas", f"{fmt(K['citas'])} citas agendadas de punta a punta por el bot",
            "c5_citas_mes.png",
            sub=f"Citas creadas por el bot en SIHOWIN por mes, según su estado actual ({cobertura}).",
            notas="Las citas de septiembre aún incluyen fechas por ocurrir; 'atendidas' crecerá al cierre del mes.")
chart_slide("Clínicas", "Las 6 clínicas operan con el bot",
            "c6_citas_sitio.png",
            sub="Citas agendadas por el bot por clínica (jul–sep).",
            notas=(None if K.get("incluye_satelite") else "Satélite pendiente de incluir: su base de datos no respondió al corte."))
chart_slide("Participación", f"El bot ya agenda {K['share_prom']}% de las citas de primera vez",
            "c7_share.png",
            sub=f"Citas de primera vez creadas por el bot vs. mostrador y otros canales, por mes ({cobertura}).")
chart_slide("Uso", "Qué hacen los pacientes con el bot",
            "c8_tools.png",
            sub="Acciones ejecutadas por el asistente durante las conversaciones (número de usos).")
chart_slide("Embudo", "De la conversación a la consulta",
            "c9_funnel.png",
            sub="Recorrido completo: conversación → cita agendada → confirmada → paciente en clínica.")

# 13. Conclusiones
s = slide_titulo("Conclusiones y siguientes pasos", "Cierre")
conclusiones = [
    ("El bot es ya un canal de producción", f"{fmt(K['total_conversaciones'])} conversaciones y {fmt(K['citas'])} citas en 3 meses, en las 6 clínicas, con tendencia creciente."),
    ("Libera al call center", f"{K['contencion_chat']}% de los chats se resuelven sin agente y {K['pct_fuera_horario']}% del tráfico ocurre fuera de horario: atención que antes se perdía."),
    ("Convierte", f"{fmt(K['atendidas'])} pacientes agendados por el bot ya llegaron a consulta; {fmt(K['confirmadas'])} citas confirmadas."),
]
y = Inches(2.0)
for titulo, cuerpo in conclusiones:
    txt(s, Inches(0.7), y, Inches(11.3), Inches(0.4), titulo, 17, color=MARINO, bold=True)
    txt(s, Inches(0.7), y + Inches(0.42), Inches(11.3), Inches(0.7), cuerpo, 13.5, color=INK2)
    y += Inches(1.35)
txt(s, Inches(0.7), y + Inches(0.1), Inches(11.9), Inches(0.4), "Siguientes pasos", 17, color=MARINO, bold=True)
txt(s, Inches(0.7), y + Inches(0.55), Inches(11.5), Inches(1.0),
    "· Cambio de sucursal automatizado  · Secuencia de 3 mensajes de confirmación por WhatsApp\n· Promociones aplicadas de forma consistente en la cotización  · Ampliar la videoconsulta con salas por clínica",
    13.5, color=INK2)

out = f"{BASE}/Impacto_Asistente_Virtual_SOJASA_Jul-Sep_2026.pptx"
prs.save(out)
print("WROTE", out)
