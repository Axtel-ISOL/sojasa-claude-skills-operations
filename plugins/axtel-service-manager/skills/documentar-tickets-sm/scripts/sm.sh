#!/bin/zsh
# Ayudantes para el Service Manager de Axtel en el navegador de cmux (sirven para cualquier proyecto).
# Uso: export SURF=surface:N ; source config.sh ; source sm.sh
SURF=${SURF:-surface:2}
B() { cmux browser "$SURF" "$@"; }

# id del iframe que contiene un elemento con cierto id
sm_iframe_con() {
  B frame main >/dev/null
  # Prefiere el iframe VISIBLE (pestaña activa); las pestañas ocultas también contienen X46/X535/X11 y antes se tomaba la primera del DOM (19/10/2026).
  B eval --script "(() => { let oculto=''; for (const f of document.querySelectorAll('iframe')) { try { if (f.contentDocument && f.contentDocument.getElementById('$1')) { if (f.getBoundingClientRect().width>50) return f.id; if (!oculto) oculto=f.id; } } catch(e){} } return oculto; })()" | tr -d '"'
}
# entra al iframe que contiene el elemento
sm_frame() { local fr=$(sm_iframe_con "$1"); [ -n "$fr" ] && B frame selector --selector "#$fr" >/dev/null; echo "$fr"; }

# botón de la barra superior (documento principal) por texto exacto
sm_boton_barra() {
  B frame main >/dev/null
  local id=$(B eval --script "(() => { const b=[...document.querySelectorAll('button.x-btn-text')].find(e=>e.innerText.trim()==='$1' && e.getBoundingClientRect().width>0); return b?b.id:''; })()" | tr -d '"')
  if [ -z "$id" ]; then
    # Ventana angosta (19/10/2026): la barra esconde botones tras el "»" (x-toolbar-more). Abrirlo y buscar el botón en el menú.
    local more=$(B eval --script '(() => { const m=[...document.querySelectorAll(".x-toolbar-more, .x-toolbar-more-icon, button.x-toolbar-more-icon, [class*=toolbar-more]")].find(e=>e.getBoundingClientRect().width>0); if(!m) return ""; const b=m.closest("button, td, div")||m; if(!b.id) b.id="tmpToolbarMore"; return b.id; })()' | tr -d '"')
    if [ -n "$more" ]; then
      B click --selector "#$more" >/dev/null; sleep 1.2
      id=$(B eval --script "(() => { const it=[...document.querySelectorAll('.x-menu-item, .x-menu-item-text, a.x-menu-item, button')].find(e=>e.getBoundingClientRect().width>0 && (e.innerText||'').trim()==='$1'); if(!it) return ''; if(!it.id) it.id='tmpMenu_'+Date.now(); return it.id; })()" | tr -d '"')
      [ -z "$id" ] && B press Escape >/dev/null
    fi
  fi
  [ -n "$id" ] && B click --selector "#$id" >/dev/null && echo "clic en '$1'" || echo "no hallé el botón '$1'"
}
# botón dentro de un iframe por texto (p. ej. Siguiente >)
sm_boton_frame() { # $1=texto regex $2=id de un elemento del iframe
  local fr=$(sm_frame "$2")
  local id=$(B eval --script "(() => { const b=[...document.querySelectorAll('button')].find(e=>/$1/.test(e.innerText.trim()) && e.getBoundingClientRect().width>0); return b?b.id:''; })()" | tr -d '"')
  [ -n "$id" ] && B click --selector "#$id" >/dev/null && echo "clic en /$1/" || echo "no hallé /$1/"
}
# mensaje de confirmación del SM
sm_mensaje() { B frame main >/dev/null; B eval --script '(() => (document.body.innerText.match(/Registro de [^\n]*|Error[^\n]*/)||[""])[0])()'; }

# valor de un campo (dentro del iframe actual)
sm_val() { B eval --script "(() => { const e=document.getElementById('$1'); return e?e.value:null; })()"; }

# combo (flecha): abrir con flecha abajo y elegir por texto exacto con teclado
sm_combo() { # $1=id $2=texto
  B click --selector "#$1" >/dev/null; sleep 0.3; B press ArrowDown >/dev/null; sleep 0.5
  local info=$(B eval --script "(() => { const p=document.getElementById('$1Popup_div'); const it=[...p.querySelectorAll('.x-combo-list-item')].map(e=>e.innerText.trim()); const cur=it.findIndex(e=>/over|select/i.test(p.querySelectorAll('.x-combo-list-item')[it.indexOf(e)].className)); const sel=[...p.querySelectorAll('.x-combo-list-item')].findIndex(e=>/x-combo-list-item-over|x-combo-selected/.test(e.className)); return JSON.stringify({sel, idx: it.indexOf('$2')}); })()")
  local sel=$(echo "$info" | python3 -c 'import sys,json; print(json.load(sys.stdin)["sel"])')
  local idx=$(echo "$info" | python3 -c 'import sys,json; print(json.load(sys.stdin)["idx"])')
  if [ "$idx" -lt 0 ]; then echo "combo $1: no existe '$2'"; B press Escape >/dev/null; return 1; fi
  [ "$sel" -lt 0 ] && sel=0
  local d=$((idx - sel))
  if [ $d -gt 0 ]; then for i in $(seq 1 $d); do B press ArrowDown >/dev/null; sleep 0.12; done; fi
  if [ $d -lt 0 ]; then for i in $(seq 1 $((-d))); do B press ArrowUp >/dev/null; sleep 0.12; done; fi
  B press Enter >/dev/null; sleep 0.8
  echo "combo $1 = $(sm_val $1)"
}

# comfill (botón de relleno): vacía el campo, abre la ventana y hace clic en la fila con ese texto
sm_buscar() { # $1=id $2=texto exacto de la fila
  B click --selector "#$1" >/dev/null; B fill --selector "#$1" --text "" >/dev/null; sleep 0.3
  B click --selector "#$1FillButton" >/dev/null; sleep 3
  B frame main >/dev/null
  local lid=$(B eval --script "(() => { const p=document.getElementById('popupFrame'); const d=p&&p.contentDocument; if(!d) return ''; const a=[...d.querySelectorAll('a.firstColumnColor')].find(x=>x.innerText.trim()==='$2'); return a?a.id:''; })()" | tr -d '"')
  if [ -z "$lid" ]; then echo "buscar $1: no hallé la fila '$2'"; return 1; fi
  B frame selector --selector "#popupFrame" >/dev/null; B click --selector "#$lid" >/dev/null; sleep 3
  echo "buscar $1 -> '$2'"
}
# opciones de una ventana de búsqueda
sm_buscar_opciones() { # $1=id
  B click --selector "#$1" >/dev/null; B fill --selector "#$1" --text "" >/dev/null; sleep 0.3
  B click --selector "#$1FillButton" >/dev/null; sleep 3
  B frame main >/dev/null
  B eval --script "(() => { const d=document.getElementById('popupFrame').contentDocument; return [...d.querySelectorAll('a.firstColumnColor')].map(a=>a.innerText.trim()).join(' | '); })()"
}
sm_cerrar_popup() {
  B frame main >/dev/null
  local id=$(B eval --script '(() => { const e=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Cancelar" && x.getBoundingClientRect().width>0 && x.getBoundingClientRect().y>300); return e?e.id:""; })()' | tr -d '"')
  [ -n "$id" ] && B click --selector "#$id" >/dev/null; sleep 1
}

# área de texto con vista (textareaView): clic en la vista, escribir, Tab
sm_texto() { # $1=id $2=archivo con el texto
  B scroll-into-view --selector "#$1View" >/dev/null 2>&1; B click --selector "#$1View" >/dev/null 2>&1 || B click --selector "#$1" >/dev/null
  sleep 0.5; B fill --selector "#$1" --text "$(cat "$2")" >/dev/null; B press Tab >/dev/null; sleep 0.5
  echo "texto $1: $(B eval --script "(() => document.getElementById('$1').value.length)()") caracteres"
}

sm_captura() { local d=${SM_CAP:-/tmp/documentar-sm}; mkdir -p "$d"; B frame main >/dev/null; B screenshot --out "$d/$1.png" >/dev/null; echo "$d/$1.png"; }

# Título del ticket de la pestaña visible (instance/brief.description). Vacío si no se encuentra.
sm_titulo() { B frame main >/dev/null; B eval --script '(() => { for (const f of document.querySelectorAll("iframe")) { try { const d=f.contentDocument; if (d && f.getBoundingClientRect().width>50) { const i=d.querySelector("input[name=\"instance/brief.description\"]"); if (i) return i.value; } } catch(e){} } return ""; })()' | tr -d '"'; }
# Avisa si el Título no trae el cliente del perfil cargado (SM_CLIENTE_PATRON): evita resolver con el perfil equivocado.
sm_verificar_cliente() {
  [ -z "$SM_CLIENTE_PATRON" ] && return 0
  local t=$(sm_titulo); [ -z "$t" ] && return 0
  if echo "$t" | grep -qiE "$SM_CLIENTE_PATRON"; then echo "cliente: $t (perfil $SM_PERFIL)"
  else echo "AVISO: el Título «$t» no coincide con el perfil $SM_PERFIL ($SM_CLIENTE_PATRON). Carga el perfil correcto (sm_cargar_perfil …) antes de resolver."; fi
}

# --- versiones con espera ---
sm_popup_visible() { B frame main >/dev/null; B eval --script '(() => [...document.querySelectorAll("button")].some(x=>x.innerText.trim()==="Cancelar" && x.getBoundingClientRect().width>0 && x.getBoundingClientRect().y>300))()'; }
sm_espera_popup() { # espera hasta 20 s a que la ventana esté visible y tenga filas
  for i in $(seq 1 20); do
    local ok=$(B eval --script '(() => { const vis=[...document.querySelectorAll("button")].some(x=>x.innerText.trim()==="Cancelar" && x.getBoundingClientRect().width>0 && x.getBoundingClientRect().y>300); const p=document.getElementById("popupFrame"); const n=p&&p.contentDocument?p.contentDocument.querySelectorAll("a.firstColumnColor").length:0; return vis && n>0 ? "ok" : "no"; })()' | tr -d '"')
    [ "$ok" = "ok" ] && return 0; sleep 1
  done; return 1
}
sm_espera_sin_popup() { for i in $(seq 1 20); do [ "$(sm_popup_visible)" = "false" ] && return 0; sleep 1; done; return 1; }
sm_buscar2() { # $1=id $2=texto exacto ; el campo debe estar en el iframe actual
  B click --selector "#$1" >/dev/null; B fill --selector "#$1" --text "" >/dev/null; sleep 0.3
  B click --selector "#$1FillButton" >/dev/null
  if ! sm_espera_popup; then echo "buscar2 $1: la ventana no apareció"; return 1; fi
  B frame main >/dev/null
  local lid=$(B eval --script "(() => { const d=document.getElementById('popupFrame').contentDocument; const a=[...d.querySelectorAll('a.firstColumnColor')].find(x=>x.innerText.trim()==='$2'); return a?a.id:''; })()" | tr -d '"')
  if [ -z "$lid" ]; then echo "buscar2 $1: no hallé la fila '$2'"; return 1; fi
  B frame selector --selector "#popupFrame" >/dev/null; B click --selector "#$lid" >/dev/null
  sm_espera_sin_popup; sleep 1.5
  echo "buscar2 $1 -> '$2'"
}
sm_guardar() { # Guardar y esperar el mensaje
  # Salvaguarda (19/10/2026): si la ficha visible tiene el campo Título (instance/brief.description) y está vacío, no guardar.
  local tit=$(B eval --script '(() => { for (const f of document.querySelectorAll("iframe")) { try { const d=f.contentDocument; if (d && f.getBoundingClientRect().width>50) { const i=d.querySelector("input[name=\"instance/brief.description\"]"); if (i) return i.value.trim()===""?"VACIO":"ok"; } } catch(e){} } return "ok"; })()' | tr -d '"')
  [ "$tit" = "VACIO" ] && { echo "ABORTO: el Título de la ficha está vacío; no se guarda (revisar qué lo borró)"; return 1; }
  sm_boton_barra "Guardar" >/dev/null
  for i in $(seq 1 25); do
    local m=$(sm_mensaje | tr -d '"')
    [ -n "$m" ] && { echo "$m"; return 0; }
    sleep 1
  done; echo "sin mensaje tras guardar"; return 1
}
sm_actividades() { sm_frame X535 >/dev/null; B eval --script '(() => { const rows=[...document.querySelectorAll("tr")].map(r=>[...r.querySelectorAll("td")].map(td=>td.innerText.replace(/\s+/g," ").trim())).filter(c=>c.length>=4 && /^\d{2}\/\d{2}\/\d{4}/.test(c[0])).map(c=>c.slice(0,3).join(" | ")).slice(0,'"${1:-3}"'); return rows.join("\n"); })()'; }
# detección de ventana por geometría del iframe popupFrame
sm_popup_visible() { B frame main >/dev/null; B eval --script '(() => { const p=document.getElementById("popupFrame"); if(!p) return false; const r=p.getBoundingClientRect(); const vis=r.width>200 && r.height>200 && getComputedStyle(p).visibility!=="hidden"; let anc=p; while(anc){ if(getComputedStyle(anc).display==="none"||getComputedStyle(anc).visibility==="hidden") return false; anc=anc.parentElement; } return vis; })()'; }
sm_espera_popup() { for i in $(seq 1 25); do local v=$(sm_popup_visible | tr -d '"'); if [ "$v" = "true" ]; then local n=$(B eval --script '(() => { const p=document.getElementById("popupFrame"); return p&&p.contentDocument?p.contentDocument.querySelectorAll("a.firstColumnColor").length:0; })()'); [ "$n" -gt 0 ] && return 0; fi; sleep 1; done; return 1; }
# combo: abrir con el botón y hacer clic en la opción por texto exacto
sm_combo2() { # $1=id $2=texto
  B scroll-into-view --selector "#$1" >/dev/null 2>&1; B click --selector "#$1Button" >/dev/null; sleep 1.2
  local it=$(B eval --script "(() => { const p=document.getElementById('$1Popup_div'); if(!p) return ''; const e=[...p.querySelectorAll('.x-combo-list-item')].find(x=>x.innerText.trim()==='$2'); return e?e.id:''; })()" | tr -d '"')
  if [ -z "$it" ]; then echo "combo2 $1: no hallé '$2'"; B press Escape >/dev/null; return 1; fi
  B click --selector "#$it" >/dev/null; sleep 0.8
  echo "combo2 $1 = $(sm_val $1)"
}
# contacto: formulario de búsqueda por apellido y clic en la fila
sm_contacto() { # (navegador) $1=apellido a buscar $2=texto exacto de la fila. No confundir con perfil_contacto de config.sh
  B click --selector "#X101FillButton" >/dev/null
  for i in $(seq 1 20); do [ "$(sm_popup_visible | tr -d '"')" = "true" ] && break; sleep 1; done
  B frame selector --selector "#popupFrame" >/dev/null; B fill --selector "#X5" --text "$1" >/dev/null
  B frame main >/dev/null
  local bid=$(B eval --script '(() => { const b=[...document.querySelectorAll("button")].find(e=>e.innerText.trim()==="Buscar" && e.getBoundingClientRect().width>0); return b?b.id:""; })()' | tr -d '"')
  B click --selector "#$bid" >/dev/null; sleep 4
  local lid=$(B eval --script "(() => { const d=document.getElementById('popupFrame').contentDocument; const a=[...d.querySelectorAll('a.firstColumnColor')].find(x=>x.innerText.trim()==='$2'); return a?a.id:''; })()" | tr -d '"')
  if [ -z "$lid" ]; then echo "contacto: filas: $(B eval --script '(() => [...document.getElementById("popupFrame").contentDocument.querySelectorAll("a.firstColumnColor")].map(a=>a.innerText.trim()).join(" | "))()')"; return 1; fi
  B frame selector --selector "#popupFrame" >/dev/null; B click --selector "#$lid" >/dev/null; sm_espera_sin_popup; sleep 2
  echo "contacto -> '$2'"
}
# solo iframes visibles (la pestaña activa)
sm_iframe_con() {
  B frame main >/dev/null
  B eval --script "(() => { const vis=f=>{ let n=f; while(n){ const s=getComputedStyle(n); if(s.display==='none'||s.visibility==='hidden') return false; n=n.parentElement; } const r=f.getBoundingClientRect(); return r.width>50 && r.height>50; }; for (const f of document.querySelectorAll('iframe')) { try { if (vis(f) && f.contentDocument && f.contentDocument.getElementById('$1')) return f.id; } catch(e){} } return ''; })()" | tr -d '"'
}
# combo2 con espera a que aparezca la lista
sm_combo2() { # $1=id $2=texto
  B scroll-into-view --selector "#$1" >/dev/null 2>&1; B click --selector "#$1Button" >/dev/null
  local it=""
  for i in $(seq 1 10); do
    it=$(B eval --script "(() => { const p=document.getElementById('$1Popup_div'); if(!p || p.getBoundingClientRect().width===0) return ''; const e=[...p.querySelectorAll('.x-combo-list-item')].find(x=>x.innerText.trim()==='$2'); return e?e.id:''; })()" | tr -d '"')
    [ -n "$it" ] && break; sleep 0.7
  done
  if [ -z "$it" ]; then echo "combo2 $1: no hallé '$2' (lista: $(B eval --script "(() => { const p=document.getElementById('$1Popup_div'); return p?[...p.querySelectorAll('.x-combo-list-item')].map(x=>x.innerText.trim()).join('|'):'sin popup'; })()"))"; B press Escape >/dev/null; return 1; fi
  B click --selector "#$it" >/dev/null; sleep 0.8
  echo "combo2 $1 = $(sm_val $1)"
}

# --- Pestañas de tickets (regla de Martin, 16/10/2026): al terminar con un ticket se cierra su pestaña con la ×.
# Las pestañas abiertas saturan el servidor del SM y deja de abrir más tickets.
sm_cerrar_pestana() { # $1=ID del ticket (IM…/RF…). Imprime cerrada|no estaba|ABORTO
  B frame main >/dev/null
  local cid=$(B eval --script "(() => { const li=[...document.querySelectorAll('ul.x-tab-strip li, .x-tab-strip li')].find(t=>(t.innerText||'').includes('$1')); if(!li) return ''; const x=li.querySelector('.x-tab-strip-close, a[class*=close]'); if(!x) return 'sin-x'; if(!x.id) x.id='tmpClose_$1'; return x.id; })()" | tr -d '"')
  [ -z "$cid" ] && { echo "no estaba"; return 0; }
  [ "$cid" = "sin-x" ] && { echo "ABORTO: la pestaña de $1 no tiene ×"; return 1; }
  B click --selector "#$cid" >/dev/null; sleep 1.5
  # si el SM pregunta por cambios sin guardar, no tocar nada: avisar
  if [ "$(sm_popup_visible | tr -d '"')" = "true" ] || [ "$(B eval --script '(() => [...document.querySelectorAll(".x-window, [role=dialog]")].some(e=>e.getBoundingClientRect().width>0 && /guardar|cambios|Sí|No/i.test(e.innerText||"")))()' | tr -d '"')" = "true" ]; then echo "ABORTO: el SM pide confirmar cambios en $1; revisar a mano"; return 1; fi
  local n=$(B eval --script "(() => [...document.querySelectorAll('ul.x-tab-strip li, .x-tab-strip li')].filter(t=>(t.innerText||'').includes('$1')).length)()" | tr -d '"')
  [ "$n" = "0" ] && echo "cerrada" || { echo "ABORTO: la pestaña de $1 sigue abierta"; return 1; }
}
sm_cerrar_pestanas_tickets() { # cierra todas las pestañas IM…/RF… (deja la cola). Imprime una línea por pestaña
  B frame main >/dev/null
  local ids=$(B eval --script '(() => [...document.querySelectorAll("ul.x-tab-strip li, .x-tab-strip li")].map(t=>((t.innerText||"").match(/\b(IM|RF)\d{10}\b/)||[""])[0]).filter(Boolean).join(" "))()' | tr -d '"')
  [ -z "$ids" ] && { echo "sin pestañas de tickets"; return 0; }
  local id; for id in ${=ids}; do echo "$id: $(sm_cerrar_pestana $id)"; done
}
