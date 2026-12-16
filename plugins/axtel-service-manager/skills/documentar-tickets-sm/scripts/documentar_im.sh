#!/bin/zsh
# Flujo completo para documentar un IM o RF resuelto en el Service Manager (navegador de cmux). Sirve para cualquier
# proyecto: trayectoria, elementos, causa raíz y contactos salen del perfil cargado con config.sh.
# Uso: source config.sh; source sm.sh; source documentar_im.sh
#   im_abrir IM0000000000
#   im_actividades IM0000000000
#   im_resolver IM0000000000 axtel|cliente "<Ficha exacta del catálogo>" <tel 10 dígitos> <correo> ["<Solución>"]
#   im_validacion
# Cada fase imprime verificaciones; si algo no cuadra, se detiene.
CAP=${SM_CAP:-/tmp/documentar-sm}; mkdir -p "$CAP"
HOY=$(date +%d/%m/%Y)
SM_HORA_PROX=${SM_HORA_PROX:-19:00:00}

_clic_fila() { # $1=texto exacto; espera ventana, clic, espera cierre
  if ! sm_espera_popup; then echo "sin ventana para '$1'"; return 1; fi
  B frame main >/dev/null
  local lid=$(B eval --script "(() => { const d=document.getElementById('popupFrame').contentDocument; const a=[...d.querySelectorAll('a.firstColumnColor')].find(x=>x.innerText.trim()==='$1'); return a?a.id:''; })()" | tr -d '"')
  if [ -z "$lid" ]; then echo "no hallé la fila '$1'"; return 1; fi
  B frame selector --selector "#popupFrame" >/dev/null; B click --selector "#$lid" >/dev/null; sm_espera_sin_popup; sleep 2; echo "fila -> '$1'"
}
# primera fila de la página actual de la ventana de búsqueda ("101 a 120 de 120" → 101)
_pagina_primera() { B frame main >/dev/null; B eval --script '(() => (document.getElementById("popupFrame").contentDocument.body.innerText.match(/(\d+) a \d+ de \d+/)||["",""])[1])()' | tr -d '"'; }
_pagina_siguiente() { # avanza una página; 0 si cambió, 1 si no hay más o no cambió en 15 s
  local antes=$(_pagina_primera)
  B frame main >/dev/null
  local nid=$(B eval --script '(() => { const d=document.getElementById("popupFrame").contentDocument; const e=d.querySelector(".x-tbar-page-next"); if(!e) return ""; const t=e.closest("button")||e; if(!t.id) t.id="tmpPagNext"; return t.id; })()' | tr -d '"')
  [ -z "$nid" ] && return 1
  B frame selector --selector "#popupFrame" >/dev/null; B click --selector "#$nid" >/dev/null
  local pag; for i in $(seq 1 15); do pag=$(_pagina_primera); [ -n "$pag" ] && [ "$pag" != "$antes" ] && return 0; sleep 1; done
  return 1
}
# clic en la fila con ese texto, recorriendo páginas (las listas largas vienen de 100 en 100)
_clic_fila_paginas() {
  local p; for p in 1 2 3 4 5; do
    _clic_fila "$1" && return 0
    _pagina_siguiente || { _clic_fila "$1"; return $?; }
  done
  return 1
}
_errores_pantalla() {
  B frame main >/dev/null
  B eval --script '(() => { const out=[]; const scan=(d)=>{ [...d.querySelectorAll("*")].forEach(e=>{ if (e.children.length===0 && e.getBoundingClientRect().width>0 && /^Error$|Indique|Ingrese|obligator|requerid|correcto/i.test((e.innerText||"").trim())) out.push(e.innerText.trim().slice(0,120)); }); d.querySelectorAll("iframe").forEach(f=>{ try{ if(f.contentDocument) scan(f.contentDocument); }catch(e){} }); }; scan(document); return [...new Set(out)].join(" || ") || "sin mensajes de error"; })()'
}

# ---- Fase 1: abrir el ticket desde la cola y verificar IM, SD y contacto
im_abrir() {
  local IM=$1
  B focus-webview >/dev/null 2>&1; B frame main >/dev/null
  local tab=$(B eval --script '(() => { const e=[...document.querySelectorAll("span, a, div")].find(x=>x.children.length===0 && /^Pendiente Cola/.test((x.innerText||"").trim()) && x.getBoundingClientRect().width>0); if(!e) return ""; if(!e.id) e.id="tmpTabCola"; return e.id; })()' | tr -d '"')
  B click --selector "#$tab" >/dev/null; sleep 3
  local fr=$(B eval --script "(() => { for (const f of document.querySelectorAll('iframe')) { try { const d=f.contentDocument; if (d && f.getBoundingClientRect().width>50 && [...d.querySelectorAll('a')].some(a=>a.innerText.trim()==='$IM')) return f.id; } catch(e){} } return ''; })()" | tr -d '"')
  [ -z "$fr" ] && { echo "no encontré $IM en la cola"; return 1; }
  B frame selector --selector "#$fr" >/dev/null
  local lid=$(B eval --script "(() => { const a=[...document.querySelectorAll('a')].find(x=>x.innerText.trim()==='$IM'); return a?a.id:''; })()" | tr -d '"')
  B scroll-into-view --selector "#$lid" >/dev/null; B click --selector "#$lid" >/dev/null
  local T; for i in $(seq 1 25); do T=$(B get title); case "$T" in *"$IM"*) break;; esac; sleep 1; done; echo "título: $T"
  sleep 2; sm_frame X195 >/dev/null
  B eval --script "(() => { const g=id=>{const e=document.getElementById(id); return e?e.value:null}; const rel=[...document.querySelectorAll('input')].find(i=>/SD\d{10}/.test(i.value)); const idinc=[...document.querySelectorAll('input')].find(i=>/^IM\d{10}\$/.test(i.value)); const pc=[...document.querySelectorAll('input')].filter(i=>/contact/i.test(i.name||'')).map(i=>i.name+'='+i.value); return JSON.stringify({im: idinc&&idinc.value, relacionado: rel&&rel.value, estado:g('X46'), personaContacto: pc, datosContacto:(g('X195')||'').split('Datos de contacto:')[1]}, null, 1); })()"
  sm_verificar_cliente
}

# ---- Fase 2: las tres actividades
_actividad() { # $1=tipo $2=archivo $3=prox opcional
  sm_frame X524 >/dev/null; B scroll-into-view --selector "#X524" >/dev/null
  sm_buscar2 X524 "$1" || return 1
  sm_frame X529 >/dev/null
  local tipo; for i in $(seq 1 10); do tipo=$(sm_val X524 | tr -d '"'); [ "$tipo" = "$1" ] && break; sleep 1; done
  [ "$tipo" = "$1" ] || { echo "tipo no quedó: '$tipo' (no se guarda)"; return 1; }
  sm_texto X529 "$2"
  if [ -n "$3" ]; then B fill --selector "#X537" --text "$3" >/dev/null; B press Tab >/dev/null; sleep 0.5; fi
  echo "tipo=$(sm_val X524) visible=$(B eval --script '(() => document.getElementById("X526").checked)()') prox=$(sm_val X537)"
  B focus-webview >/dev/null 2>&1; sm_guardar || return 1
}
im_actividades() {
  local IM=$1
  sm_frame X515_t >/dev/null; B scroll-into-view --selector "#X515_t" >/dev/null; B click --selector "#X515_t" >/dev/null; sleep 2
  echo "== Comunicación con Cliente"; _actividad "Comunicación con Cliente" $CAP/$IM-cliente.txt "$HOY $SM_HORA_PROX" || return 1
  echo "== Log Técnico"; _actividad "Log Técnico" $CAP/$IM-log.txt || return 1
  echo "== Validación y Cierre"; _actividad "Comunicación de Validación y Cierre" $CAP/$IM-cierre.txt "$HOY $SM_HORA_PROX" || return 1
  echo "== actividades"; sm_actividades 4
  echo "== errores navegador"; B errors list 2>&1 | tail -2
}

# ---- Fase 3: Resuelto + asistente + Siguiente + Guardar
_im_tel_limpio() { # deja X105 con exactamente los 10 dígitos de $1 (el SM rechaza "5553441000,")
  local v=$(sm_val X105 | tr -d '"'); local d=$(echo "$v" | tr -cd '0-9')
  if [ "$v" != "$d" ] || [ ${#d} -ne 10 ]; then B fill --selector "#X105" --text "" >/dev/null; B type --selector "#X105" --text "$1" >/dev/null; B press Tab >/dev/null; sleep 1; echo "teléfono corregido: '$v' -> $(sm_val X105)"; fi
}
im_resolver() { # $1=IM $2=axtel|cliente $3=contacto exacto del catálogo $4=teléfono $5=correo [$6=Solución]
  local IM=$1 CRIT=$2 CONTACTO=$3 TEL=$4 MAIL=$5 SOL_OVERRIDE=$6
  case "$CRIT" in axtel|cliente) ;; *) echo "ABORTO: el criterio debe ser axtel o cliente (llegó '$CRIT')"; return 1;; esac
  sm_perfil_completo || return 1
  [ -f "$CAP/$IM-comentarios.txt" ] || { echo "ABORTO: falta $CAP/$IM-comentarios.txt (correr nota_a_archivos.py)"; return 1; }
  echo "perfil $SM_PERFIL: trayectoria=$SM_TRAYECTORIA elemento=$( [ "$CRIT" = cliente ] && echo "$SM_ELEMENTO_CLIENTE" || echo "$SM_ELEMENTO_AXTEL") causa raíz=$SM_CAUSA_RAIZ"
  B focus-webview >/dev/null 2>&1
  sm_frame X46 >/dev/null; B scroll-into-view --selector "#X46" >/dev/null; B click --selector "#X46Button" >/dev/null; sleep 1.5
  local it=$(B eval --script '(() => { const p=document.getElementById("X46Popup_div"); const it=[...p.querySelectorAll(".x-combo-list-item")].find(e=>e.innerText.trim()==="Resuelto"); return it?it.id:""; })()' | tr -d '"')
  B click --selector "#$it" >/dev/null; sleep 1
  local est=$(sm_val X46 | tr -d '"'); echo "estado=$est"; [ "$est" = "Resuelto" ] || { echo "ABORTO: estado '$est'"; B press Escape; return 1; }
  B focus-webview >/dev/null 2>&1; sm_boton_barra "Guardar" >/dev/null
  local T; for i in $(seq 1 30); do T=$(B get title); case "$T" in Asistente*) break;; esac; sleep 1; done; echo "título: $T"
  case "$T" in Asistente*) ;; *) echo "ABORTO: no abrió el asistente"; return 1;; esac
  # contacto
  sm_frame X101 >/dev/null; B scroll-into-view --selector "#X101" >/dev/null; B click --selector "#X101" >/dev/null; B fill --selector "#X101" --text "" >/dev/null; B click --selector "#X101FillButton" >/dev/null
  B frame main >/dev/null
  for i in $(seq 1 20); do local ok=$(B eval --script '(() => { const p=document.getElementById("popupFrame"); return !!(p && p.getBoundingClientRect().width>200 && p.contentDocument && p.contentDocument.getElementById("X5")); })()'); [ "$ok" = "true" ] && break; sleep 1; done
  local apellido=${CONTACTO%%,*}
  B frame selector --selector "#popupFrame" >/dev/null; B fill --selector "#X5" --text "$apellido" >/dev/null; B frame main >/dev/null
  local bid; for i in $(seq 1 10); do bid=$(B eval --script '(() => { const b=[...document.querySelectorAll("button")].find(e=>e.innerText.trim()==="Buscar" && e.getBoundingClientRect().width>0); return b?b.id:""; })()' | tr -d '"'); [ -n "$bid" ] && break; sleep 1; done
  B click --selector "#$bid" >/dev/null; sleep 3
  if [ "$(sm_popup_visible | tr -d '"')" = "true" ]; then _clic_fila "$CONTACTO" || return 1; fi
  sm_frame X101 >/dev/null; echo "contacto=$(sm_val X101) correo=$(sm_val X103)"
  # responsabilidad → trayectoria → elemento (→ problemática automática)
  local RESP ELEM CAUSA_AXTEL SOLUCION
  if [ "$CRIT" = "cliente" ]; then RESP="Cliente"; ELEM="$SM_ELEMENTO_CLIENTE"; CAUSA_AXTEL="$SM_CAUSA_AXTEL_CLIENTE"; SOLUCION="$SM_SOLUCION_CLIENTE";
  else RESP="Axtel"; ELEM="$SM_ELEMENTO_AXTEL"; CAUSA_AXTEL="$SM_CAUSA_AXTEL_AXTEL"; SOLUCION="$SM_SOLUCION_AXTEL"; fi
  [ -n "$SOL_OVERRIDE" ] && SOLUCION="$SOL_OVERRIDE"
  sm_frame X33 >/dev/null; B scroll-into-view --selector "#X33" >/dev/null; B click --selector "#X33FillButton" >/dev/null
  _clic_fila "$RESP" || return 1
  _clic_fila_paginas "$SM_TRAYECTORIA" || return 1
  _clic_fila_paginas "$ELEM" || return 1
  sleep 2
  sm_frame X51 >/dev/null; sm_buscar2 X51 "$SM_CAUSA_RAIZ" || return 1
  sm_frame X11 >/dev/null
  sm_combo2 X11 "SI"; sm_combo2 X27 "Resuelto satisfactoriamente"; sm_combo2 X15 "Permanente"; sm_combo2 X79 "Sin desvío"
  sm_combo2 X53 "$SOLUCION"; sm_combo2 X62 "$CAUSA_AXTEL"
  sm_texto X55 $CAP/$IM-comentarios.txt
  [ -n "$MAIL" ] && { B fill --selector "#X103" --text "$MAIL" >/dev/null; B press Tab >/dev/null; }
  B fill --selector "#X105" --text "$TEL" >/dev/null; B press Tab >/dev/null; sleep 1
  _im_tel_limpio "$TEL"
  B eval --script '(() => { const g=id=>{const e=document.getElementById(id); return e?e.value:null}; const v={ci:g("X11"), codigo:g("X27"), resp:g("X33"), tray:g("X37"), elem:g("X58"), prob:g("X60"), causaAxtel:g("X62"), desvio:g("X79"), tipoSol:g("X15"), causaRaiz:g("X51"), solucion:g("X53"), comentariosLen:(g("X55")||"").length, contacto:g("X101"), correo:g("X103"), tel:g("X105")}; return JSON.stringify(v, null, 1); })()'
  local vac=$(B eval --script '(() => { const ids=["X11","X27","X33","X37","X58","X60","X62","X79","X15","X51","X53","X55","X101","X103","X105"]; return ids.filter(id=>!document.getElementById(id).value).join(","); })()' | tr -d '"')
  [ -n "$vac" ] && { echo "ABORTO: faltan $vac"; return 1; }
  sm_captura $IM-asistente >/dev/null
  local intento
  for intento in 1 2 3; do
    B focus-webview >/dev/null 2>&1; sm_boton_frame "^Siguiente" X11 >/dev/null
    for i in $(seq 1 30); do T=$(B get title); case "$T" in Incidente*) break;; esac; sleep 1; done; echo "título: $T"
    local err=$(_errores_pantalla | tr -d '"'); echo "errores: $err"
    case "$T" in Incidente*) break;; esac
    # aviso del servidor: cerrarlo, reponer lo que se vació y reintentar
    B frame main >/dev/null
    local ac=$(B eval --script '(() => { const b=[...document.querySelectorAll("button")].find(e=>e.innerText.trim()==="Aceptar" && e.getBoundingClientRect().width>0); if(!b) return ""; if(!b.id) b.id="tmpAceptar"; return b.id; })()' | tr -d '"')
    [ -n "$ac" ] && { B click --selector "#$ac" >/dev/null; sleep 1; }
    sm_frame X11 >/dev/null
    local par id txt v
    for par in "X11|SI" "X27|Resuelto satisfactoriamente" "X15|Permanente" "X79|Sin desvío" "X53|$SOLUCION" "X62|$CAUSA_AXTEL"; do id=${par%%|*}; txt=${par#*|}; v=$(sm_val $id | tr -d '"'); [ "$v" = "$txt" ] || sm_combo2 $id "$txt"; done
    [ -z "$(sm_val X51 | tr -d '"')" ] && sm_buscar2 X51 "$SM_CAUSA_RAIZ"
    [ "$(B eval --script '(() => document.getElementById("X55").value.length)()')" = "0" ] && sm_texto X55 $CAP/$IM-comentarios.txt
    [ -z "$(sm_val X103 | tr -d '"')" ] && { B fill --selector "#X103" --text "$MAIL" >/dev/null; B press Tab >/dev/null; }
    [ -z "$(sm_val X105 | tr -d '"')" ] && { B fill --selector "#X105" --text "$TEL" >/dev/null; B press Tab >/dev/null; }
    _im_tel_limpio "$TEL"
    # el combo que nombra el aviso se vuelve a elegir con clic + Tab + espera (19/10/2026: así entró al 3er intento)
    local campo=""; case "$err" in *"código de cierre"*) campo=X27;; *"CI Afectado"*) campo=X11;; *"temporal o permanente"*) campo=X15;; *"esvío"*) campo=X79;; *"Causa Raíz Axtel"*|*"causa raíz axtel"*) campo=X62;; *"olución:"*|*"la solución"*) campo=X53;; esac
    if [ -n "$campo" ]; then for par in "X11|SI" "X27|Resuelto satisfactoriamente" "X15|Permanente" "X79|Sin desvío" "X53|$SOLUCION" "X62|$CAUSA_AXTEL"; do id=${par%%|*}; txt=${par#*|}; [ "$id" = "$campo" ] && { sm_combo2 $id "$txt" >/dev/null; sleep 1; B press Tab >/dev/null; sleep 2.5; echo "repuesto $id=$(sm_val $id)"; }; done; fi
    sleep 1
    vac=$(B eval --script '(() => { const ids=["X11","X27","X33","X37","X58","X60","X62","X79","X15","X51","X53","X55","X101","X103","X105"]; return ids.filter(id=>!document.getElementById(id).value).join(","); })()' | tr -d '"')
    echo "reintento $intento, vacíos: '$vac'"; [ -n "$vac" ] && { echo "ABORTO: faltan $vac"; return 1; }
  done
  case "$T" in Incidente*) ;; *) echo "ABORTO: no regresó a la ficha"; return 1;; esac
  sm_frame X46 >/dev/null; echo "estado tras asistente: $(sm_val X46)"
  sm_guardar
}

# ---- Fase 4: En validación por cliente + Guardar
im_validacion() {
  B focus-webview >/dev/null 2>&1
  sm_frame X46 >/dev/null; B scroll-into-view --selector "#X46" >/dev/null; B click --selector "#X46Button" >/dev/null; sleep 1.5
  local it=$(B eval --script '(() => { const p=document.getElementById("X46Popup_div"); const it=[...p.querySelectorAll(".x-combo-list-item")].find(e=>e.innerText.trim()==="En validación por cliente"); return it?it.id:""; })()' | tr -d '"')
  B click --selector "#$it" >/dev/null; sleep 1
  local est=$(sm_val X46 | tr -d '"'); echo "estado elegido: $est"
  [ "$est" = "En validación por cliente" ] || { echo "ABORTO: estado '$est'"; B press Escape; return 1; }
  B focus-webview >/dev/null 2>&1; sm_guardar
  sleep 2; sm_frame X46 >/dev/null; echo "estado final: $(sm_val X46)"
  sm_frame X535 >/dev/null; B eval --script "(() => { const rows=[...document.querySelectorAll('tr')].map(r=>[...r.querySelectorAll('td')].map(td=>td.innerText.replace(/\s+/g,' ').trim())).filter(c=>c.length>=4 && c[0].startsWith('$HOY')).map(c=>c[0]+' | '+c[1]+' | '+c[3].slice(0,70)); return rows.join('\n'); })()"
}

# ---- RF: actividades (ids distintos: tipo X232, texto X238 (aparece al elegir tipo), visible X233, próximo X245)
_rf_actividad() { # $1=tipo $2=archivo $3=prox opcional
  local fr=$(sm_iframe_con X232); B frame selector --selector "#$fr" >/dev/null
  B scroll-into-view --selector "#X232" >/dev/null; B click --selector "#X232" >/dev/null; B fill --selector "#X232" --text "" >/dev/null; B click --selector "#X232FillButton" >/dev/null
  sm_espera_popup || { echo "sin ventana de tipos"; return 1; }
  B frame main >/dev/null
  local lid=$(B eval --script "(() => { const d=document.getElementById('popupFrame').contentDocument; const a=[...d.querySelectorAll('a.firstColumnColor')].find(x=>x.innerText.trim()==='$1'); return a?a.id:''; })()" | tr -d '"')
  [ -z "$lid" ] && { echo "no hallé el tipo '$1'"; return 1; }
  B frame selector --selector "#popupFrame" >/dev/null; B click --selector "#$lid" >/dev/null; sm_espera_sin_popup; sleep 2
  fr=$(sm_iframe_con X232); B frame selector --selector "#$fr" >/dev/null
  local tipo=$(sm_val X232 | tr -d '"'); [ "$tipo" = "$1" ] || { echo "tipo no quedó: '$tipo'"; return 1; }
  for i in $(seq 1 10); do [ "$(B eval --script '(() => !!document.getElementById("X238"))()')" = "true" ] && break; sleep 1; done
  sm_texto X238 "$2"
  if [ -n "$3" ]; then B fill --selector "#X245" --text "$3" >/dev/null; B press Tab >/dev/null; sleep 0.5; fi
  echo "tipo=$(sm_val X232) visible=$(B eval --script '(() => document.getElementById("X233").checked)()') prox=$(sm_val X245)"
  B focus-webview >/dev/null 2>&1; sm_guardar || return 1
}
rf_actividades() {
  local RF=$1
  local fr=$(sm_iframe_con X46); B frame selector --selector "#$fr" >/dev/null
  local tabid=$(B eval --script '(() => { const a=[...document.querySelectorAll("a.notebookTab, a.notebookTabSelected")].find(x=>x.innerText.trim()==="Actividades"); return a?a.id:""; })()' | tr -d '"')
  B scroll-into-view --selector "#$tabid" >/dev/null; B click --selector "#$tabid" >/dev/null; sleep 2
  echo "== Comunicación con Cliente"; _rf_actividad "Comunicación con Cliente" $CAP/$RF-cliente.txt "$HOY $SM_HORA_PROX" || return 1
  echo "== Log Técnico"; _rf_actividad "Log Técnico" $CAP/$RF-log.txt || return 1
  echo "== Validación y Cierre"; _rf_actividad "Comunicación de Validación y Cierre" $CAP/$RF-cierre.txt "$HOY $SM_HORA_PROX" || return 1
  fr=$(sm_iframe_con X243); B frame selector --selector "#$fr" >/dev/null
  echo "== historial"; B eval --script '(() => document.getElementById("X243").value.split("\n").filter(l=>/^\d{2}\/\d{2}\/\d{4}/.test(l)).slice(0,4).join("\n"))()'
  echo "== errores navegador"; B errors list 2>&1 | tail -2
}

# ---- RF: Cumplido + asistente corto + Guardar. $1=RF $2=contacto catálogo $3=tel $4=correo
_id_por_label() { B eval --script "(() => { const l=[...document.querySelectorAll('label')].find(x=>x.innerText.trim().startsWith('$1')); return l?l.getAttribute('for'):''; })()" | tr -d '"'; }
_frame_con_name() { # iframe visible que tenga un input con ese name
  B frame main >/dev/null
  local fr=$(B eval --script "(() => { const vis=f=>{ let n=f; while(n){ const s=getComputedStyle(n); if(s.display==='none'||s.visibility==='hidden') return false; n=n.parentElement; } return f.getBoundingClientRect().width>50; }; for (const f of document.querySelectorAll('iframe')) { try { if (vis(f) && f.contentDocument && f.contentDocument.querySelector('input[name=\"$1\"]')) return f.id; } catch(e){} } return ''; })()" | tr -d '"')
  [ -n "$fr" ] && B frame selector --selector "#$fr" >/dev/null; echo "$fr"
}
rf_resolver() {
  local RF=$1 CONTACTO=$2 TEL=$3 MAIL=$4
  B focus-webview >/dev/null 2>&1; B frame main >/dev/null
  local T=$(B get title)
  case "$T" in Asistente*) echo "ya en el asistente; salto estado/guardar";; *) rf_cumplido || return 1;; esac
  _rf_asistente "$RF" "$CONTACTO" "$TEL" "$MAIL"
}
rf_cumplido() {
  local T
  # 1) Enviar para aprobación si existe
  local hay=$(B eval --script '(() => [...document.querySelectorAll("button.x-btn-text")].some(b=>b.innerText.trim()==="Enviar para aprobación" && b.getBoundingClientRect().width>0))()')
  if [ "$hay" = "true" ]; then sm_boton_barra "Enviar para aprobación"; sleep 6; echo "mensaje: $(sm_mensaje)"; fi
  # 2) Estado Cumplido
  _frame_con_name "instance/status" >/dev/null
  local ST=$(B eval --script '(() => document.querySelector("input[name=\"instance/status\"]").id)()' | tr -d '"'); echo "estado actual: $(sm_val $ST) (id $ST)"
  B scroll-into-view --selector "#$ST" >/dev/null; B click --selector "#${ST}Button" >/dev/null; sleep 1.5
  local it=$(B eval --script "(() => { const p=document.getElementById('${ST}Popup_div'); const it=p&&[...p.querySelectorAll('.x-combo-list-item')].find(e=>e.innerText.trim()==='Cumplido'); return it?it.id:''; })()" | tr -d '"')
  [ -z "$it" ] && { echo "ABORTO: no hay 'Cumplido' (opciones: $(B eval --script "(() => { const p=document.getElementById('${ST}Popup_div'); return p?[...p.querySelectorAll('.x-combo-list-item')].map(e=>e.innerText.trim()).join(' | '):'sin popup'; })()"))"; B press Escape >/dev/null; return 1; }
  B click --selector "#$it" >/dev/null; sleep 1
  local est=$(sm_val $ST | tr -d '"'); echo "estado elegido: $est"; [ "$est" = "Cumplido" ] || { echo "ABORTO"; return 1; }
  B focus-webview >/dev/null 2>&1; sm_boton_barra "Guardar" >/dev/null
  local T; for i in $(seq 1 30); do T=$(B get title); case "$T" in Asistente*) break;; esac; sleep 1; done; sleep 2; echo "título: $T"
  case "$T" in Asistente*) ;; *) echo "ABORTO: no abrió el asistente; mensaje: $(sm_mensaje)"; return 1;; esac
}
_rf_asistente() {
  local RF=$1 CONTACTO=$2 TEL=$3 MAIL=$4 T
  # 3) asistente corto, ids por etiqueta
  B frame main >/dev/null
  local fr=$(B eval --script '(() => { const vis=f=>{ let n=f; while(n){ const s=getComputedStyle(n); if(s.display==="none"||s.visibility==="hidden") return false; n=n.parentElement; } return f.getBoundingClientRect().width>50; }; for (const f of document.querySelectorAll("iframe")) { try { if (vis(f) && f.contentDocument && [...f.contentDocument.querySelectorAll("label")].some(l=>/CI Afectado Correcto/.test(l.innerText))) return f.id; } catch(e){} } return ""; })()' | tr -d '"'); B frame selector --selector "#$fr" >/dev/null
  local CI=$(_id_por_label "¿CI Afectado") COD=$(_id_por_label "Código de cierre") COM=$(_id_por_label "Comentarios de cierre") CON=$(_id_por_label "Contacto") MAILID=$(_id_por_label "Correo electrónico") TELID=$(_id_por_label "Teléfono")
  [ -z "$COM" ] && COM=$(B eval --script '(() => { const t=[...document.querySelectorAll("textarea")].find(x=>/closing|comment|cierre/i.test(x.name||"")); return t?t.id:""; })()' | tr -d '"')
  echo "ids: ci=$CI cod=$COD com=$COM con=$CON mail=$MAILID tel=$TELID"
  # contacto: nombre exacto del catálogo + botón de relleno (lo valida y trae el correo); si abre lista, clic en la fila
  B click --selector "#$CON" >/dev/null; B fill --selector "#$CON" --text "$CONTACTO" >/dev/null; B click --selector "#${CON}FillButton" >/dev/null; sleep 4
  if [ "$(sm_popup_visible | tr -d '"')" = "true" ]; then
    B frame main >/dev/null
    if [ "$(B eval --script '(() => document.getElementById("popupFrame").contentDocument.querySelectorAll("a.firstColumnColor").length)()')" -gt 0 ]; then _clic_fila "$CONTACTO" || return 1; else
      local ab=$(B eval --script '(() => { const b=[...document.querySelectorAll("button")].find(e=>e.innerText.trim()==="Atrás" && e.getBoundingClientRect().width>0); return b?b.id:""; })()' | tr -d '"'); [ -n "$ab" ] && B click --selector "#$ab" >/dev/null; sleep 2; echo "ABORTO: el contacto no se resolvió"; return 1; fi
  fi
  sleep 1; B frame main >/dev/null
  B frame selector --selector "#$fr" >/dev/null 2>/dev/null || { fr=$(B eval --script '(() => { for (const f of document.querySelectorAll("iframe")) { try { if (f.getBoundingClientRect().width>50 && f.contentDocument && [...f.contentDocument.querySelectorAll("label")].some(l=>/CI Afectado Correcto/.test(l.innerText))) return f.id; } catch(e){} } return ""; })()' | tr -d '"'); B frame selector --selector "#$fr" >/dev/null; }
  local cval=$(sm_val $CON | tr -d '"'); echo "contacto=$cval"; [ "$cval" = "$CONTACTO" ] || { echo "ABORTO: contacto '$cval' ≠ '$CONTACTO'"; return 1; }
  sm_combo2 $CI "SI"; sm_combo2 $COD "1 - Satisfactorio"
  sm_texto $COM $CAP/$RF-comentarios.txt
  [ -z "$(sm_val $MAILID | tr -d '"')" ] && { B fill --selector "#$MAILID" --text "$MAIL" >/dev/null; B press Tab >/dev/null; }
  B click --selector "#$TELID" >/dev/null; B fill --selector "#$TELID" --text "$TEL" >/dev/null; B press Tab >/dev/null; sleep 1
  B eval --script "(() => { const g=id=>{const e=document.getElementById(id); return e?e.value:null}; return JSON.stringify({ci:g('$CI'), codigo:g('$COD'), comentariosLen:(g('$COM')||'').length, contacto:g('$CON'), correo:g('$MAILID'), tel:g('$TELID')}); })()"
  local vac=$(B eval --script "(() => ['$CI','$COD','$COM','$CON','$MAILID','$TELID'].filter(id=>!document.getElementById(id).value).join(','))()" | tr -d '"'); [ -n "$vac" ] && { echo "ABORTO: faltan $vac"; return 1; }
  B focus-webview >/dev/null 2>&1; sm_boton_frame "^Siguiente" $CI >/dev/null
  for i in $(seq 1 30); do T=$(B get title); case "$T" in Requerimiento*) break;; esac; sleep 1; done; echo "título: $T"; echo "errores: $(_errores_pantalla)"
  case "$T" in Requerimiento*) ;; *) echo "ABORTO: no regresó a la ficha"; return 1;; esac
  sm_guardar
  _frame_con_name "instance/status" >/dev/null; ST=$(B eval --script '(() => document.querySelector("input[name=\"instance/status\"]").id)()' | tr -d '"'); echo "estado final: $(sm_val $ST)"
}
# ---- RF: En validación por cliente + Guardar
rf_validacion() {
  B focus-webview >/dev/null 2>&1
  _frame_con_name "instance/status" >/dev/null
  local ST=$(B eval --script '(() => document.querySelector("input[name=\"instance/status\"]").id)()' | tr -d '"')
  B scroll-into-view --selector "#$ST" >/dev/null; B click --selector "#${ST}Button" >/dev/null; sleep 1.5
  local it=$(B eval --script "(() => { const p=document.getElementById('${ST}Popup_div'); const it=p&&[...p.querySelectorAll('.x-combo-list-item')].find(e=>e.innerText.trim()==='En validación por cliente'); return it?it.id:''; })()" | tr -d '"')
  [ -z "$it" ] && { echo "ABORTO: no hay 'En validación por cliente'"; B press Escape >/dev/null; return 1; }
  B click --selector "#$it" >/dev/null; sleep 1
  local est=$(sm_val $ST | tr -d '"'); echo "estado elegido: $est"; [ "$est" = "En validación por cliente" ] || { echo "ABORTO"; return 1; }
  B focus-webview >/dev/null 2>&1; sm_guardar
  _frame_con_name "instance/status" >/dev/null; ST=$(B eval --script '(() => document.querySelector("input[name=\"instance/status\"]").id)()' | tr -d '"'); echo "estado final: $(sm_val $ST)"
  local H=$(B eval --script '(() => { const t=[...document.querySelectorAll("textarea")].find(x=>x.readOnly && /\d{2}\/\d{2}\/\d{4} \d{2}:\d{2}/.test(x.value)); return t?t.id:""; })()' | tr -d '"')
  echo "historial: $(B eval --script "(() => document.getElementById('$H').value.split('\n').filter(l=>/^\d{2}\/\d{2}\/\d{4}/.test(l)).slice(0,4).join(' || '))()")"
}

# ---- Cierre definitivo (botón "Cerrar"). $1=IM $2=inicio "DD/MM/YYYY HH:MM:SS" (opcional: se lee de la ficha) $3=fin (hora del correo enviado)
im_cerrar() {
  local IM=$1 INI=$2 FIN=$3
  [ -z "$FIN" ] && { echo "uso: im_cerrar IM… [inicio] fin"; return 1; }
  B focus-webview >/dev/null 2>&1; B frame main >/dev/null
  local T=$(B get title); case "$T" in *"$IM"*) ;; *) echo "ABORTO: la pestaña activa no es $IM ($T)"; return 1;; esac
  local n=$(B eval --script "(() => [...document.querySelectorAll('li')].filter(t=>new RegExp('$IM').test(t.innerText||'') && t.getBoundingClientRect().width>0).length)()")
  [ "$n" -gt 1 ] && { echo "ABORTO: hay $n pestañas de $IM; cerrar las repetidas (bloquean el registro)"; return 1; }
  if [ -z "$INI" ]; then sm_frame X175 >/dev/null; INI=$(sm_val X175 | tr -d '"'); fi
  echo "inicio=$INI fin=$FIN"
  [ -z "$INI" ] && { echo "ABORTO: sin fecha de inicio de la interrupción"; return 1; }
  sm_boton_barra "Cerrar" >/dev/null
  for i in $(seq 1 20); do [ "$(sm_popup_visible | tr -d '"')" = "true" ] && break; sleep 1; done
  [ "$(sm_popup_visible | tr -d '"')" = "true" ] || { echo "ABORTO: no apareció el cuadro de interrupción"; return 1; }
  local ini="" fin=""
  for i in $(seq 1 30); do  # el cuadro a veces tarda en dibujar sus campos (10/11/2026)
    B frame main >/dev/null; B frame selector --selector "#popupFrame" >/dev/null 2>&1
    ini=$(B eval --script '(() => { const l=[...document.querySelectorAll("label")].find(l=>/inicio de la interrupci/i.test(l.innerText||"")); return l?l.getAttribute("for"):""; })()' 2>/dev/null | tr -d '"')
    fin=$(B eval --script '(() => { const l=[...document.querySelectorAll("label")].find(l=>/finalizaci/i.test(l.innerText||"")); return l?l.getAttribute("for"):""; })()' 2>/dev/null | tr -d '"')
    [ -n "$ini" ] && [ -n "$fin" ] && break; sleep 1
  done
  [ -z "$ini" ] || [ -z "$fin" ] && { echo "ABORTO: no hallé los campos del cuadro"; return 1; }
  B click --selector "#$ini" >/dev/null; B fill --selector "#$ini" --text "$INI" >/dev/null; B press Tab >/dev/null; sleep 0.5
  B click --selector "#$fin" >/dev/null; B fill --selector "#$fin" --text "$FIN" >/dev/null; B press Tab >/dev/null; sleep 0.5
  echo "cuadro: inicio=$(sm_val $ini) fin=$(sm_val $fin)"
  B frame main >/dev/null
  B eval --script '(() => { const bs=[...document.querySelectorAll("button")].filter(e=>e.innerText.trim()==="Aceptar" && e.getBoundingClientRect().width>0); const b=bs[bs.length-1]; if(!b) return "sin Aceptar"; b.click(); return "Aceptar"; })()' >/dev/null
  local m; for i in $(seq 1 25); do m=$(sm_mensaje | tr -d '"'); [ -n "$m" ] && break; sleep 1; done; echo "mensaje: $m"
  case "$m" in *Error*) echo "ABORTO: $(_errores_pantalla)"; return 1;; esac
  B frame main >/dev/null
  B eval --script '(() => { for (const f of document.querySelectorAll("iframe")) { try { const d=f.contentDocument; if(!d||f.getBoundingClientRect().width<50) continue; const g=t=>{ const l=[...d.querySelectorAll("label")].find(l=>new RegExp(t).test(l.innerText||"")); const e=l&&d.getElementById(l.getAttribute("for")); return e?e.value:null; }; const est=g("^Estado:"); if(est!==null) return JSON.stringify({estado:est, fase:g("^Fase"), cierre:g("Fecha/hora de cierre"), titulo:g("^T[íi]tulo")}); } catch(e){} } return "sin datos"; })()'
}
