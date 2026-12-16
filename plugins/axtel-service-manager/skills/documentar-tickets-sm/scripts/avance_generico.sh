#!/bin/zsh
# Avance al Cliente genérico ("seguimos trabajando…") para los tickets asignados a tu usuario del SM (SM_USUARIO)
# que están en Diagnosticando (IM) o Análisis (RF). No depende del proyecto: recorre toda tu cola.
# Rutina nacida en Sojasa (16/10/2026): al inicio del día, 16:00 y 19:00, de lunes a viernes; cada proyecto acuerda
# la suya. Navegador integrado de cmux con el SM ya con sesión.
#
# Uso (zsh):
#   export SURF=surface:N            # pestaña de smportal.axtel.mx
#   source config.sh; source sm.sh; source documentar_im.sh; source avance_generico.sh
#   avance_candidatos                                  # ID|Estado|Descripción (solo lectura)
#   avance_lote "16/10/2026 16:00:00" "17/10/2026 19:00" IM… RF…   # prox. comentario, fecha estimada, tickets
#   avance_lote "…" "…" $(avance_candidatos | cut -d'|' -f1)       # todos los candidatos
# Variables: AV_USUARIO (= SM_USUARIO), AV_ESTADOS (Diagnosticando|Análisis), AV_OMITIR="IM… RF…" (no tocar),
#            AV_DESDE="HH:MM" (si ya hay un Avance al Cliente de hoy a esa hora o después, se omite el ticket),
#            SM_AVANCE_PLANTILLA (texto propio; por defecto avance_generico.txt),
#            SM_COL_ESTADO/SM_COL_ASIGNADO/SM_COL_DESC (columnas de la cola contadas desde el ID: 3/4/5 en la
#            vista "Servicios Colaboración"; cambiarlas si tu vista tiene otro orden).
AV_DIR=${AV_DIR:-${SM_SCRIPTS:-"$(cd "$(dirname "${(%):-%x}")" 2>/dev/null && pwd)"}}
AV_PLANTILLA=${SM_AVANCE_PLANTILLA:-"$AV_DIR/avance_generico.txt"}
AV_USUARIO=${AV_USUARIO:-$SM_USUARIO}
AV_ESTADOS=${AV_ESTADOS:-"Diagnosticando|Análisis"}
CAP=${CAP:-${SM_CAP:-/tmp/documentar-sm}}; mkdir -p "$CAP"
HOY=${HOY:-$(date +%d/%m/%Y)}

# cmux eval imprime cadenas tal cual; si el resultado es JSON lo normaliza, si no lo deja igual
_av_json() { python3 -c 'import sys,json
s=sys.stdin.read().strip()
try: v=json.loads(s)
except Exception: v=s
print(v if isinstance(v,str) else json.dumps(v,ensure_ascii=False))'; }

# siguiente día hábil (dd/mm/aaaa) a partir de hoy
avance_sig_habil() { python3 -c 'import datetime as d; t=d.date.today()+d.timedelta(1)
while t.weekday()>4: t+=d.timedelta(1)
print(t.strftime("%d/%m/%Y"))'; }

# pestaña de la cola + Actualizar
sm_cola_tab() {
  B focus-webview >/dev/null 2>&1; B frame main >/dev/null
  local tab=$(B eval --script '(() => { const e=[...document.querySelectorAll("span, a, div")].find(x=>x.children.length===0 && /^Pendiente Cola/.test((x.innerText||"").trim()) && x.getBoundingClientRect().width>0); if(!e) return ""; if(!e.id) e.id="tmpTabCola"; return e.id; })()' | tr -d '"')
  [ -n "$tab" ] && B click --selector "#$tab" >/dev/null; sleep 2
  sm_boton_barra "Actualizar" >/dev/null 2>&1; sleep 4
}

# tickets de la cola asignados a AV_USUARIO en AV_ESTADOS: ID|Estado|Descripción
avance_candidatos() {
  [ -z "$AV_USUARIO" ] && { echo "ABORTO: sin usuario del SM (SM_USUARIO en ~/.config/documentar-sm/usuario.env o AV_USUARIO)"; return 1; }
  sm_cola_tab
  B frame main >/dev/null
  B eval --script "(() => { const out=[]; for (const f of document.querySelectorAll('iframe')) { try { const d=f.contentDocument; if(!d || f.getBoundingClientRect().width<50) continue; for (const r of d.querySelectorAll('tr')) { const c=[...r.querySelectorAll('td')].map(td=>td.innerText.replace(/\s+/g,' ').trim()).filter(Boolean); const i=c.findIndex(x=>/^(IM|RF)\d{10}$/.test(x)); if(i<0) continue; const id=c[i], estado=c[i+${SM_COL_ESTADO:-3}]||'', asig=c[i+${SM_COL_ASIGNADO:-4}]||'', desc=c[i+${SM_COL_DESC:-5}]||''; if(asig==='$AV_USUARIO' && /^($AV_ESTADOS)$/.test(estado)) out.push(id+'|'+estado+'|'+desc); } } catch(e){} } return [...new Set(out)].join('\n'); })()" | _av_json
}

# activa la pestaña del SM cuyo título contenga el ID (si existe). Imprime ok|no
sm_pestana() {
  B frame main >/dev/null
  local id=$(B eval --script "(() => { const e=[...document.querySelectorAll('span, a, li, div')].find(x=>x.children.length===0 && (x.innerText||'').includes('$1') && x.getBoundingClientRect().width>0); if(!e) return ''; if(!e.id) e.id='tmpTab_$1'; return e.id; })()" | tr -d '"')
  [ -z "$id" ] && { echo no; return 1; }
  B click --selector "#$id" >/dev/null; sleep 2; echo ok
}

# abre el ticket (reutiliza su pestaña si ya está abierta) y espera el título
avance_abrir() {
  local ID=$1
  if [ "$(sm_pestana $ID)" != "ok" ]; then
    sm_cola_tab
    local fr=$(B eval --script "(() => { for (const f of document.querySelectorAll('iframe')) { try { const d=f.contentDocument; if (d && f.getBoundingClientRect().width>50 && [...d.querySelectorAll('a')].some(a=>a.innerText.trim()==='$ID')) return f.id; } catch(e){} } return ''; })()" | tr -d '"')
    [ -z "$fr" ] && { echo "no encontré $ID en la cola"; return 1; }
    B frame selector --selector "#$fr" >/dev/null
    local lid=$(B eval --script "(() => { const a=[...document.querySelectorAll('a')].find(x=>x.innerText.trim()==='$ID'); if(!a) return ''; if(!a.id) a.id='tmpLink_$ID'; return a.id; })()" | tr -d '"')
    B scroll-into-view --selector "#$lid" >/dev/null; B click --selector "#$lid" >/dev/null
  fi
  local T; for i in $(seq 1 25); do T=$(B get title); case "$T" in *"$ID"*) break;; esac; sleep 1; done
  case "$T" in *"$ID"*) echo "abierto: $T";; *) echo "no abrió $ID (título: $T)"; return 1;; esac
  sleep 2
}

# datos del ticket abierto (JSON): sd, estado, nombre, correo, fuente.
# El contacto va al final de la Descripción (nombre / correo / Tel.); respaldo: "*** Datos del contacto del cliente ***" del diario.
avance_datos() {
  B frame main >/dev/null
  B eval --script '(() => { const vis=f=>{ let n=f; while(n){ const s=getComputedStyle(n); if(s.display==="none"||s.visibility==="hidden") return false; n=n.parentElement; } const r=f.getBoundingClientRect(); return r.width>50 && r.height>50; };
    let sd="", estado="", desc="", diario="";
    for (const f of document.querySelectorAll("iframe")) { try { if(!vis(f)) continue; const d=f.contentDocument; if(!d) continue;
      for (const e of d.querySelectorAll("input, textarea")) { const v=e.value||""; const nm=e.name||"";
        if(!sd){ const m=v.match(/SD\d{10}/); if(m) sd=m[0]; }
        if(/problem\.status$|^instance\/status$/.test(nm) && v) estado=v;
        if(/^instance\/(action\/action|description(\/description)?)$/.test(nm) && v.length>desc.length) desc=v;
        if(/Datos del? contacto/i.test(v) && v.length>diario.length) diario=v;
      } } catch(e){} }
    const limpia = l => l.replace(/^(Datos de(l)? contacto|Nombre|Contacto|Persona de contacto|Atn|Atención)\s*:?\s*/i,"").replace(/<[^>]*>?/g,"").replace(/[\*"“”\x27‘’«»<>]/g,"").replace(/[\s,;:.-]+$/,"").trim();
    const esNombre = l => l && !/@/.test(l) && !/\d{5,}/.test(l) && !/^(Datos|Tel|Cel|Correo|Ext|Cuenta|Llave|ID\b|Departamento|Saludos|Quedo|Descripci|Buen|Hola|Adjunto)/i.test(l) && !/^\d{2}\/\d{2}\/\d{4}/.test(l) && !/Mexico \(/.test(l) && !/\d[\d\s().-]{6,}\d/.test(l) && !/^0?1-?800/i.test(l) && l.split(/\s+/).length <= 6 && /[A-Za-zÁÉÍÓÚÑáéíóúñ]{2,}/.test(l);
    const porCorreo = (txt) => { if(!txt) return null; const ls = txt.split(/\r?\n/).map(s=>s.trim()); let ultimo=null;
      for (let i=0;i<ls.length;i++){ const m = ls[i].match(/[\w.+-]+@[\w.-]+\.\w+/); if(!m) continue; let nombre=""; for (let j=i-1;j>=0 && j>=i-5;j--){ if(/Datos de(l)? contacto/i.test(ls[j])) break; const c=limpia(ls[j]); if(!c) continue; if(esNombre(c)){ nombre=c; break; } if(/@/.test(c) || /^(Cuenta|Llave|ID\b|Engagement|Referidor)/i.test(c)) break; } if(!nombre){ const c=limpia(ls[i].replace(m[0],"").replace(/[,;|-]\s*$/,"")); if(esNombre(c)) nombre=c; } ultimo={nombre, correo:m[0]}; }
      return ultimo && ultimo.nombre ? ultimo : null; };
    const porMarcador = (txt) => { if(!txt) return null; const m = txt.match(/Datos del? contacto(?: del cliente)?\s*\**\s*:?\s*/i); if(!m) return null; const resto = txt.slice(m.index+m[0].length, m.index+m[0].length+400); const ls = resto.split(/\r?\n/).map(s=>limpia(s)).filter(Boolean); const correo=(resto.match(/[\w.+-]+@[\w.-]+\.\w+/)||[""])[0]; const nombre = ls.find(esNombre) || ""; return nombre ? {nombre, correo} : null; };
    let a = porCorreo(desc), fuente = "descripcion";
    if(!a){ a = porMarcador(diario) || porMarcador(desc); fuente = a ? "diario" : "ninguna"; }
    a = a || {nombre:"", correo:""};
    return JSON.stringify({sd, estado, nombre:a.nombre, correo:a.correo, fuente, desc_ini: desc.slice(0,120).replace(/\s+/g," ")}); })()' | _av_json
}

# abre la pestaña Actividades del ticket (IM: X515_t; RF: notebookTab "Actividades")
avance_tab_actividades() {
  case "$1" in
    IM*) sm_frame X515_t >/dev/null || { echo "sin pestaña Actividades (X515_t)"; return 1; }
         B scroll-into-view --selector "#X515_t" >/dev/null; B click --selector "#X515_t" >/dev/null; sleep 2 ;;
    RF*) local fr=$(sm_iframe_con X46); [ -n "$fr" ] && B frame selector --selector "#$fr" >/dev/null
         local tabid=$(B eval --script '(() => { const a=[...document.querySelectorAll("a.notebookTab, a.notebookTabSelected")].find(x=>x.innerText.trim()==="Actividades"); if(!a) return ""; if(!a.id) a.id="tmpTabAct"; return a.id; })()' | tr -d '"')
         [ -z "$tabid" ] && { echo "sin pestaña Actividades (RF)"; return 1; }
         B scroll-into-view --selector "#$tabid" >/dev/null; B click --selector "#$tabid" >/dev/null; sleep 2 ;;
  esac
}

# "Avance al Cliente" de hoy en el ticket abierto (tabla de actividades y diario). Imprime "fecha hora ; …"
# En RF el historial va 2 h adelantado respecto a CDMX.
avance_hoy() {
  B frame main >/dev/null
  B eval --script "(() => { const vis=f=>{ let n=f; while(n){ const s=getComputedStyle(n); if(s.display==='none'||s.visibility==='hidden') return false; n=n.parentElement; } return f.getBoundingClientRect().width>50; }; const out=[]; for (const f of document.querySelectorAll('iframe')) { try { if(!vis(f)) continue; const d=f.contentDocument; if(!d) continue; for (const r of d.querySelectorAll('tr')) { const c=[...r.querySelectorAll('td')].map(td=>td.innerText.replace(/\s+/g,' ').trim()); if(c.length>=3 && c[0].startsWith('$HOY') && /Avance al Cliente/.test(c.join(' '))) out.push(c[0].slice(0,19)); } for (const t of d.querySelectorAll('textarea')) { const v=t.value||''; const re=new RegExp('($HOY \\\\d{2}:\\\\d{2}:\\\\d{2})[^\\\\n]*\\\\n(?:[^\\\\n]*\\\\n)?\\\\*\\\\*\\\\* Situaci','g'); let m; while((m=re.exec(v))) out.push(m[1]); } } catch(e){} } return [...new Set(out)].join(' ; '); })()" | _av_json
}

# arma el texto: avance_texto <archivo> <nombre> <correo> <fecha_solucion> <fecha_prox>
avance_texto() {
  python3 - "$AV_PLANTILLA" "$@" <<'PY'
import sys
plantilla, salida, nombre, correo, fsol, fprox = sys.argv[1:7]
t = open(plantilla, encoding="utf-8").read()
for k, v in {"{{NOMBRE}}": nombre, "{{CORREO}}": correo, "{{FECHA_SOLUCION}}": fsol, "{{FECHA_PROX}}": fprox}.items():
    t = t.replace(k, v)
t = "\n".join(l for l in t.split("\n") if l.strip() != "") if False else t
if not nombre.strip():
    t = t.replace("\n\n" + correo + "\n", "\n" + correo + "\n").replace("*** Nombre de la persona contactada ***\n\n", "*** Nombre de la persona contactada ***\n")
open(salida, "w", encoding="utf-8").write(t)
PY
}

# marca "Visible al cliente" si no lo está (IM: X526, RF: X233); el avance lo ve el cliente
_av_visible() { # $1=id del checkbox
  local v=$(B eval --script "(() => { const e=document.getElementById('$1'); return e?e.checked:null; })()" | tr -d '"')
  if [ "$v" = "false" ]; then B click --selector "#$1" >/dev/null; sleep 0.4; v=$(B eval --script "(() => document.getElementById('$1').checked)()" | tr -d '"'); fi
  echo "$v"
}
# igual que _actividad / _rf_actividad, pero verifica "Visible al cliente" antes de Guardar
_av_actividad_im() { # $1=archivo $2=prox
  sm_frame X524 >/dev/null; B scroll-into-view --selector "#X524" >/dev/null
  sm_buscar2 X524 "Avance al Cliente" || return 1
  sm_frame X529 >/dev/null
  local tipo=$(sm_val X524 | tr -d '"'); [ "$tipo" = "Avance al Cliente" ] || { echo "tipo no quedó: '$tipo'"; return 1; }
  sm_texto X529 "$1"
  B fill --selector "#X537" --text "$2" >/dev/null; B press Tab >/dev/null; sleep 0.5
  local vis=$(_av_visible X526)
  local len=$(B eval --script '(() => document.getElementById("X529").value.length)()' | tr -d '"')
  echo "tipo=$(sm_val X524) visible=$vis prox=$(sm_val X537) texto=$len"
  [ "$vis" = "true" ] || { echo "ABORTO: 'Visible al cliente' no quedó marcado"; return 1; }
  [ "$len" -gt 100 ] || { echo "ABORTO: el texto no quedó en el campo"; return 1; }
  B focus-webview >/dev/null 2>&1; sm_guardar || return 1
}
_av_actividad_rf() { # $1=archivo $2=prox
  local fr=$(sm_iframe_con X232); B frame selector --selector "#$fr" >/dev/null
  B scroll-into-view --selector "#X232" >/dev/null; B click --selector "#X232" >/dev/null; B fill --selector "#X232" --text "" >/dev/null; B click --selector "#X232FillButton" >/dev/null
  sm_espera_popup || { echo "sin ventana de tipos"; return 1; }
  B frame main >/dev/null
  local lid=$(B eval --script "(() => { const d=document.getElementById('popupFrame').contentDocument; const a=[...d.querySelectorAll('a.firstColumnColor')].find(x=>x.innerText.trim()==='Avance al Cliente'); return a?a.id:''; })()" | tr -d '"')
  [ -z "$lid" ] && { echo "no hallé el tipo 'Avance al Cliente'"; return 1; }
  B frame selector --selector "#popupFrame" >/dev/null; B click --selector "#$lid" >/dev/null; sm_espera_sin_popup; sleep 2
  fr=$(sm_iframe_con X232); B frame selector --selector "#$fr" >/dev/null
  local tipo=$(sm_val X232 | tr -d '"'); [ "$tipo" = "Avance al Cliente" ] || { echo "tipo no quedó: '$tipo'"; return 1; }
  for i in $(seq 1 10); do [ "$(B eval --script '(() => !!document.getElementById("X238"))()')" = "true" ] && break; sleep 1; done
  sm_texto X238 "$1"
  B fill --selector "#X245" --text "$2" >/dev/null; B press Tab >/dev/null; sleep 0.5
  local vis=$(_av_visible X233)
  local len=$(B eval --script '(() => document.getElementById("X238").value.length)()' | tr -d '"')
  echo "tipo=$(sm_val X232) visible=$vis prox=$(sm_val X245) texto=$len"
  [ "$vis" = "true" ] || { echo "ABORTO: 'Visible al cliente' no quedó marcado"; return 1; }
  [ "$len" -gt 100 ] || { echo "ABORTO: el texto no quedó en el campo"; return 1; }
  B focus-webview >/dev/null 2>&1; sm_guardar || return 1
}

# pone el avance en el ticket abierto: avance_poner <ID> <archivo> <prox dd/mm/aaaa hh:mm:ss>
avance_poner() {
  local ID=$1 ARCH=$2 PROX=$3
  avance_tab_actividades "$ID" || return 1
  case "$ID" in
    IM*) _av_actividad_im "$ARCH" "$PROX" || return 1
         echo "== actividades"; sm_actividades 2 ;;
    RF*) _av_actividad_rf "$ARCH" "$PROX" || return 1
         local fr=$(sm_iframe_con X243); [ -n "$fr" ] && B frame selector --selector "#$fr" >/dev/null
         echo "== historial"; B eval --script '(() => document.getElementById("X243").value.split("\n").filter(l=>/^\d{2}\/\d{2}\/\d{4}/.test(l)).slice(0,2).join("\n"))()' ;;
  esac
}

# lote: avance_lote <prox "dd/mm/aaaa hh:mm:ss"> <fecha_solucion "dd/mm/aaaa hh:mm"> <IDs…>
avance_lote() {
  local PROX=$1 FSOL=$2; shift 2
  local FPROX=${PROX%:*}        # sin segundos para el texto
  for ID in "$@"; do
    case " $AV_OMITIR " in *" $ID "*) echo "$ID | omitido (AV_OMITIR)"; continue;; esac
    echo "=================== $ID"
    avance_abrir "$ID" || { echo "$ID | ERROR: no se pudo abrir"; continue; }
    local datos=$(avance_datos); echo "datos: $datos"
    local sd=$(echo "$datos" | python3 -c 'import sys,json; print(json.load(sys.stdin).get("sd",""))')
    local correo=$(echo "$datos" | python3 -c 'import sys,json; print(json.load(sys.stdin).get("correo",""))')
    local nombre=$(echo "$datos" | python3 -c 'import sys,json; print(json.load(sys.stdin).get("nombre",""))')
    avance_tab_actividades "$ID" >/dev/null
    local hoy=$(avance_hoy); echo "avances de hoy: ${hoy:-ninguno}"
    if [ -n "$AV_DESDE" ] && [ -n "$hoy" ]; then
      local tope="$AV_DESDE"; case "$ID" in RF*) tope=$(python3 -c "h,m='$AV_DESDE'.split(':');print(f'{(int(h)+2)%24:02d}:{m}')");; esac
      if echo "$hoy" | python3 -c "import sys,re; hs=re.findall(r'\d{2}/\d{2}/\d{4} (\d{2}:\d{2})', sys.stdin.read()); sys.exit(0 if any(h>='$tope' for h in hs) else 1)"; then
        echo "$ID | omitido: ya tiene Avance al Cliente de hoy desde las $tope ($hoy)"; sm_cerrar_pestana "$ID" >/dev/null; continue; fi
    fi
    [ -z "$nombre" ] && [ -z "$correo" ] && { echo "$ID | ERROR: sin contacto en la descripción; revisar a mano"; continue; }
    [ -z "$nombre" ] && echo "AVISO: sin nombre de contacto; el avance lleva solo el correo $correo"
    local ARCH="$CAP/$ID-avance.txt"; avance_texto "$ARCH" "$nombre" "$correo" "$FSOL" "$FPROX"
    echo "--- texto ($nombre / $correo / SD $sd):"; sed -n 1,4p "$ARCH"
    if avance_poner "$ID" "$ARCH" "$PROX"; then echo "$ID | $sd | OK | $(date +%H:%M) | $nombre"; else echo "$ID | $sd | ERROR al guardar"; fi
    echo "pestaña: $(sm_cerrar_pestana "$ID")"      # regla del 16/10: cerrar la pestaña al terminar con el ticket
  done
}
