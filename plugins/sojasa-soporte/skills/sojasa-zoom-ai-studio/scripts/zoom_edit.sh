# Funciones para editar skills en Zoom AI Studio (editor Lexical) desde el navegador de cmux.
# Uso: source zoom_edit.sh; ZS=surface:N   (pestaña del agente en Zoom AI Studio, subcuenta SOJASA MEXICO SC)
# Editor Lexical (26/10/2026). Nunca "Depurar" ni prender/apagar skills ni publicar.
Z_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-${(%):-%x}}")" && pwd)"
B() { cmux browser $ZS "$@"; }
z_abrir_agente() { B goto "https://alestra-mx.zoom.us/ai-studio/virtual-agent/unified/$1" >/dev/null 2>&1; sleep 12; }
z_skills() { B eval --script "$(cat $Z_DIR/zoom_skills.js)"; }
z_abrir_skill() { # $1 nombre exacto de la skill
  B eval --script "(() => { document.querySelectorAll('#editar_tmp,#ed_skill_tmp').forEach(e=>e.removeAttribute('id')); const tr=[...document.querySelectorAll('tr')].find(t=>t.innerText.split('\n').some(l=>l.trim()==='$1')); if(!tr) return 'no'; const b=[...tr.querySelectorAll('button')].find(x=>x.getAttribute('aria-label')==='Editar'); b.id='editar_tmp'; return 'ok'; })()" | tr -d '"'
  B click --selector '#editar_tmp' >/dev/null 2>&1; sleep 8
  B eval --script "(() => { document.querySelectorAll('#ed_skill_tmp').forEach(e=>e.removeAttribute('id')); const d=[...document.querySelectorAll('[role=dialog]')].find(x=>/Editar habilidad/.test(x.innerText) && x.offsetParent); const e=d && d.querySelector('.prism-TextEditor-contentEditable'); if(!e) return 'sin editor'; e.id='ed_skill_tmp'; return 'editor ' + e.innerText.length + ' chips ' + e.querySelectorAll('[data-lexical-decorator]').length; })()" | tr -d '"'
}
z_texto_skill() { B eval --script "(() => document.querySelector('#ed_skill_tmp').innerText)()"; }
z_contar() { B eval --script "(() => document.querySelector('#ed_skill_tmp').innerText.split($(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$1")).length-1)()" | tr -d '"'; }
z_reemplazar_instr() { # $1 viejo $2 nuevo ; reemplaza todas las apariciones
  local VJ=$(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$1")
  for k in 1 2 3 4; do
    local n=$(z_contar "$1"); [ "$n" = "0" ] && { echo "instr: sin apariciones pendientes"; return 0; }
    B focus-webview >/dev/null 2>&1
    B eval --script "$(cat $Z_DIR/lexical_sel.js)($VJ)" | tr -d '"'
    B type --selector '#ed_skill_tmp' --text "$2" >/dev/null 2>&1; sleep 1.5
  done
  echo "instr: quedan $(z_contar "$1")"
}
z_guardar_dialogo() { # $1 texto del diálogo ("Editar habilidad" | "Herramienta de edición")
  B eval --script "(() => { document.querySelectorAll('#guardar_tmp').forEach(e=>e.removeAttribute('id')); const d=[...document.querySelectorAll('[role=dialog]')].find(x=>x.innerText.includes('$1') && x.offsetParent); if(!d) return 'sin dialogo'; const b=[...d.querySelectorAll('button')].filter(b=>(b.innerText||'').trim()==='Guardar').pop(); b.id='guardar_tmp'; return 'ok'; })()" | tr -d '"'
  B click --selector '#guardar_tmp' >/dev/null 2>&1; sleep 4
  B eval --script "(() => (document.body.innerText.match(/correctamente|conflicto[^\n]{0,80}|error[^\n]{0,80}/i)||['sin aviso'])[0])()" | tr -d '"'
}
z_cancelar_dialogo() {
  B eval --script "(() => { document.querySelectorAll('#cancelar_tmp').forEach(e=>e.removeAttribute('id')); const d=[...document.querySelectorAll('[role=dialog]')].find(x=>x.innerText.includes('$1') && x.offsetParent); if(!d) return 'no'; const b=[...d.querySelectorAll('button')].filter(b=>(b.innerText||'').trim()==='Cancelar').pop(); b.id='cancelar_tmp'; return 'ok'; })()" >/dev/null
  B click --selector '#cancelar_tmp' >/dev/null 2>&1; sleep 2
}
z_abrir_tool() { # $1 nombre de la herramienta (chip)
  B eval --script "(() => { document.querySelectorAll('#chip_tmp').forEach(e=>e.removeAttribute('id')); const d=[...document.querySelectorAll('[role=dialog]')].find(x=>/Editar habilidad/.test(x.innerText) && x.offsetParent); const c=[...d.querySelectorAll('[data-lexical-decorator]')].find(x=>x.innerText.trim()==='$1'); if(!c) return 'sin chip'; c.scrollIntoView({block:'center'}); c.querySelector('[role=button]').id='chip_tmp'; return 'ok'; })()" | tr -d '"'
  B click --selector '#chip_tmp' >/dev/null 2>&1; sleep 5
}
z_param_desc() { # $1 parametro -> imprime descripción
  B eval --script "(() => { const d=[...document.querySelectorAll('[role=dialog]')].find(x=>/Herramienta de edición/.test(x.innerText) && x.offsetParent); if(!d) return 'sin editor de herramienta'; const cs=[...d.querySelectorAll('textarea, input')]; const i=cs.findIndex(c=>c.value==='$1'); return i<0 ? 'sin parametro' : cs[i+1].value; })()"
}
z_reemplazar_param() { # $1 parametro $2 viejo $3 nuevo
  local VJ=$(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$2") NJ=$(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$3")
  B eval --script "(() => { const d=[...document.querySelectorAll('[role=dialog]')].find(x=>/Herramienta de edición/.test(x.innerText) && x.offsetParent); const cs=[...d.querySelectorAll('textarea, input')]; const i=cs.findIndex(c=>c.value==='$1'); if(i<0) return 'sin parametro'; const ta=cs[i+1]; if(!ta.value.includes($VJ)) return 'sin texto viejo'; const set=Object.getOwnPropertyDescriptor(Object.getPrototypeOf(ta),'value').set; ta.focus(); set.call(ta, ta.value.replace($VJ, $NJ)); ta.dispatchEvent(new Event('input',{bubbles:true})); ta.dispatchEvent(new Event('change',{bubbles:true})); ta.blur(); return 'ok'; })()" | tr -d '"'
  sleep 1; z_param_desc "$1"
}

# --- Orientación del agente (Lexical) y reemplazos con verificación (26/10/2026) ---
# z_texto_orientacion > ${Z_TMP:-/tmp}/or_<nombre>.txt antes de z_aplicar_orientacion (compara contra ese volcado).
# Pares: archivo TSV, una línea por reemplazo: viejo<TAB>nuevo.
z_texto_orientacion() {
  B eval --script "(() => { document.querySelectorAll('#editar_or_tmp').forEach(e=>e.removeAttribute('id')); const h=[...document.querySelectorAll('*')].find(e=>e.children.length===0 && (e.innerText||'').trim()==='Orientación del agente'); if(!h) return 'sin titulo'; let n=h; for(let k=0;k<6 && n;k++){ const b=[...n.parentElement.querySelectorAll('button')].find(x=>(x.innerText||'').trim()==='Editar'); if(b){ b.id='editar_or_tmp'; return 'ok'; } n=n.parentElement; } return 'sin boton'; })()" >/dev/null
  B click --selector '#editar_or_tmp' >/dev/null 2>&1; sleep 6
  B eval --script "(() => { const d=[...document.querySelectorAll('[role=dialog]')].find(x=>x.offsetParent && x.querySelector('.prism-TextEditor-contentEditable')); if(!d) return 'SIN DIALOGO'; return d.querySelector('.prism-TextEditor-contentEditable').innerText; })()" | python3 -c 'import json,sys; t=sys.stdin.read(); print(json.loads(t) if t.startswith("\"") else t)'
  B eval --script "(() => { document.querySelectorAll('#cancelar_tmp').forEach(e=>e.removeAttribute('id')); const d=[...document.querySelectorAll('[role=dialog]')].find(x=>x.offsetParent && x.querySelector('.prism-TextEditor-contentEditable')); if(!d) return 'no'; const b=[...d.querySelectorAll('button')].filter(b=>['Cancelar','Cerrar'].includes((b.innerText||'').trim()) || b.getAttribute('aria-label')==='Cerrar').pop(); if(!b) return 'sin cancelar'; b.id='cancelar_tmp'; return 'ok'; })()" >/dev/null
  B click --selector '#cancelar_tmp' >/dev/null 2>&1; sleep 2
}
z_abrir_orientacion() { # abre "Orientación del agente" y deja el editor como #ed_skill_tmp para z_contar / z_reemplazar_instr
  B eval --script "(() => { document.querySelectorAll('#editar_or_tmp,#ed_skill_tmp').forEach(e=>e.removeAttribute('id')); const h=[...document.querySelectorAll('*')].find(e=>e.children.length===0 && (e.innerText||'').trim()==='Orientación del agente'); if(!h) return 'sin titulo'; let n=h; for(let k=0;k<6 && n;k++){ const b=[...n.parentElement.querySelectorAll('button')].find(x=>(x.innerText||'').trim()==='Editar'); if(b){ b.id='editar_or_tmp'; return 'ok'; } n=n.parentElement; } return 'sin boton'; })()" >/dev/null
  B click --selector '#editar_or_tmp' >/dev/null 2>&1; sleep 6
  B eval --script "(() => { const d=[...document.querySelectorAll('[role=dialog]')].find(x=>x.offsetParent && x.querySelector('.prism-TextEditor-contentEditable')); if(!d) return 'SIN DIALOGO'; const e=d.querySelector('.prism-TextEditor-contentEditable'); e.id='ed_skill_tmp'; return 'orientacion ' + e.innerText.length + ' | dialogo: ' + d.innerText.slice(0,60).replace(/\n/g,' / ') + ' | botones: ' + [...d.querySelectorAll('button')].map(b=>(b.innerText||b.getAttribute('aria-label')||'').trim()).filter(Boolean).join(','); })()" | tr -d '"'
}
# z_aplicar_orientacion <agentId> <nombre para archivos> <archivo con pares: viejo\tnuevo por línea>
z_aplicar_orientacion() {
  local ag="$1" nom="$2" pares="$3" ok=1 v n
  z_abrir_agente "$ag"; z_abrir_orientacion >/dev/null
  while IFS=$'\t' read -r v n; do
    [ -z "$v" ] && continue
    z_reemplazar_instr "$v" "$n" >/dev/null
    local cv=$(z_contar "$v") cn=$(z_contar "$n")
    echo "  viejo=$cv nuevo=$cn | ${v:0:60}"
    [ "$cv" = "0" ] && [ "$cn" -ge 1 ] 2>/dev/null || ok=0
  done < "$pares"
  if [ $ok = 1 ]; then z_guardar_dialogo "Editar instrucciones del agente" >/dev/null; sleep 3
    z_abrir_agente "$ag"; z_texto_orientacion > "${Z_TMP:-/tmp}/or_${nom}.nuevo.txt"
    diff <(grep -v '^\s*$' "${Z_TMP:-/tmp}/or_${nom}.txt") <(grep -v '^\s*$' "${Z_TMP:-/tmp}/or_${nom}.nuevo.txt") | grep -c '^[<>]' | sed 's/^/  líneas cambiadas tras recargar: /'
  else echo "  NO GUARDADO"; z_cancelar_dialogo "Editar instrucciones del agente"; fi
}
# z_aplicar_skill <agentId> <skill> <pares.tsv>: reemplaza en las instrucciones, verifica chips, guarda y revisa tras recargar
z_aplicar_skill() {
  local ag="$1" sk="$2" pares="$3" ok=1 v n
  z_abrir_agente "$ag"; local r=$(z_abrir_skill "$sk" | tail -1); local ch0=$(echo "$r" | sed 's/.*chips //'); echo "  $sk: $r"
  while IFS=$'\t' read -r v n; do
    [ -z "$v" ] && continue
    z_reemplazar_instr "$v" "$n" >/dev/null
    local cv=$(z_contar "$v") cn=$(z_contar "$n"); echo "  viejo=$cv nuevo=$cn | ${v:0:60}"
    [ "$cv" = "0" ] && [ "$cn" -ge 1 ] 2>/dev/null || ok=0
  done < "$pares"
  local ch1=$(B eval --script "(() => document.querySelector('#ed_skill_tmp').querySelectorAll('[data-lexical-decorator]').length)()" | tr -d '"')
  [ "$ch0" = "$ch1" ] || { ok=0; echo "  chips cambiaron $ch0 -> $ch1"; }
  if [ $ok = 1 ]; then z_guardar_dialogo "Editar habilidad" >/dev/null; sleep 3
    z_abrir_agente "$ag"; z_abrir_skill "$sk" >/dev/null
    local bad=0; while IFS=$'\t' read -r v n; do [ -z "$v" ] && continue; [ "$(z_contar "$v")" = "0" ] && [ "$(z_contar "$n")" -ge 1 ] 2>/dev/null || bad=1; done < "$pares"
    echo "  recargado: $([ $bad = 0 ] && echo OK || echo FALTA) chips=$(B eval --script "(() => document.querySelector('#ed_skill_tmp').querySelectorAll('[data-lexical-decorator]').length)()" | tr -d '"')"
    z_cancelar_dialogo "Editar habilidad"
  else echo "  NO GUARDADO"; z_cancelar_dialogo "Editar habilidad"; fi
}

# --- Disparador (triggerDesc) de una skill de flujo, p. ej. Transferir a Humano (27/10/2026) ---
z_trigger_flujo() {
  local ag="$1" txt="$2"
  z_abrir_agente "$ag"
  B eval --script "(() => { document.querySelectorAll('#editar_tmp').forEach(e=>e.removeAttribute('id')); const tr=[...document.querySelectorAll('tr')].find(t=>t.innerText.split('\n').some(l=>l.trim()==='Transferir a Humano')); if(!tr) return 'sin fila'; [...tr.querySelectorAll('button')].find(x=>x.getAttribute('aria-label')==='Editar').id='editar_tmp'; return 'ok'; })()" >/dev/null
  B click --selector '#editar_tmp' >/dev/null 2>&1
  for i in 1 2 3 4 5 6 7 8; do sleep 4; B eval --script "(() => location.href.includes('hybrid-flow') && document.querySelector('[class^=description--]') ? 'ok' : 'no')()" 2>/dev/null | grep -q ok && break; done
  B eval --script "(() => { document.querySelectorAll('#lapiz_tmp').forEach(e=>e.removeAttribute('id')); const d=document.querySelector('[class^=description--]'); const b=d && [...d.parentElement.querySelectorAll('button')].find(x=>x.getBoundingClientRect().width>0 && !(x.innerText||'').trim()); if(!b) return 'sin lapiz'; b.id='lapiz_tmp'; return 'ok'; })()" | tail -1
  B click --selector '#lapiz_tmp' >/dev/null 2>&1; sleep 3
  B eval --script "(() => { document.querySelectorAll('#trigger_tmp').forEach(e=>e.removeAttribute('id')); const d=[...document.querySelectorAll('[role=dialog]')].find(x=>/Editar habilidad/.test(x.innerText||'')); const t=d&&d.querySelector('textarea'); if(!t) return 'sin textarea'; t.id='trigger_tmp'; return 'actual(' + t.value.length + '), max ' + t.maxLength; })()" | tail -1
  B fill --selector '#trigger_tmp' --text "$txt" >/dev/null 2>&1; sleep 1
  B eval --script "(() => { document.querySelectorAll('#guardar_tmp').forEach(e=>e.removeAttribute('id')); const d=[...document.querySelectorAll('[role=dialog]')].find(x=>/Editar habilidad/.test(x.innerText||'')); const b=[...d.querySelectorAll('button')].filter(b=>/^(Guardar|Actualizar)$/.test((b.innerText||'').trim())).pop(); if(!b) return 'sin guardar'; b.id='guardar_tmp'; return 'valor=' + d.querySelector('textarea').value.length; })()" | tail -1
  B click --selector '#guardar_tmp' >/dev/null 2>&1; sleep 4
  B reload >/dev/null 2>&1
  for i in 1 2 3 4 5 6 7 8; do sleep 5; B eval --script "(() => document.querySelector('[class^=description--]') ? 'ok' : 'no')()" 2>/dev/null | grep -q ok && break; done
  B eval --script "(() => { const d=document.querySelector('[class^=description--]'); return d ? (d.innerText.trim() === $(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$txt") ? 'GUARDADO OK' : 'DIFERENTE: ' + d.innerText.slice(0,120)) : 'sin desc'; })()" | tail -1
}

# --- Importar una skill y reemplazar bloques de varias líneas (27/10/2026) ---
z_esperar_filas() { for i in $(seq 1 10); do local n=$(B eval --script "(() => document.body ? document.querySelectorAll('tr').length : -1)()" 2>/dev/null | tr -d '"'); [ "${n:-0}" -gt 3 ] 2>/dev/null && return 0; sleep 4; done; echo "SIN FILAS (pestaña en blanco: abrir otra con 'cmux browser <surf> tab new <url>')"; return 1; }
# z_importar_skill <agentId> <ruta json> <nombre>: Crear habilidad → "importar una habilidad" → soltar archivo → Añadir; verifica recargando.
z_importar_skill() {
  local ag="$1" f="$2" nom="$3" carga="${Z_TMP:-/tmp}/carga_skill.js"
  z_abrir_agente "$ag"; z_esperar_filas || return 1
  if z_skills | grep -q "| $nom "; then echo "  ya existe $nom"; return 0; fi
  B eval --script "(() => { document.querySelectorAll('#crear_tmp').forEach(e=>e.removeAttribute('id')); const b=[...document.querySelectorAll('button')].find(b=>/^Crear habilidad$/.test((b.innerText||'').trim())); if(!b) return 'no'; b.id='crear_tmp'; return 'ok'; })()" >/dev/null
  B click --selector '#crear_tmp' >/dev/null 2>&1; sleep 4
  B eval --script "(() => { const d=[...document.querySelectorAll('[role=dialog]')].filter(x=>x.offsetParent).pop(); document.querySelectorAll('#imp_tmp').forEach(e=>e.removeAttribute('id')); const a=d && [...d.querySelectorAll('a')].find(e=>/importar una habilidad/i.test(e.textContent||'')); if(!a) return 'no'; a.id='imp_tmp'; return 'ok'; })()" >/dev/null
  B click --selector '#imp_tmp' >/dev/null 2>&1; sleep 4
  B eval --script "$(cat $Z_DIR/zoom_helpers.js)" >/dev/null 2>&1
  python3 -I -c "import json,sys; t=open(sys.argv[1]).read(); print('(() => { window.__importText = ' + json.dumps(t) + '; return window.__importText.length; })()')" "$f" > "$carga"
  B eval --script "$(cat "$carga")" >/dev/null
  B eval --script "(async () => await window.__soltarArchivo('$nom.json'))()" >/dev/null 2>&1; sleep 2
  local nombre=$(B eval --script "(() => { const d=[...document.querySelectorAll('[role=dialog]')].find(x=>x.innerText.includes('Importar habilidad')); const i=d && d.querySelector('input[type=text], input:not([type])'); return i ? i.value : 'sin input'; })()" | tr -d '"')
  [ "$nombre" = "$nom" ] || { echo "  nombre inesperado: $nombre"; return 1; }
  B eval --script "(() => { document.querySelectorAll('#anadir_tmp').forEach(e=>e.removeAttribute('id')); const d=[...document.querySelectorAll('[role=dialog]')].find(x=>x.innerText.includes('Importar habilidad')); const b=[...d.querySelectorAll('button')].find(b=>(b.innerText||'').trim()==='Añadir'); b.id='anadir_tmp'; return 'ok'; })()" >/dev/null
  B click --selector '#anadir_tmp' >/dev/null 2>&1; sleep 6
  z_abrir_agente "$ag"; z_esperar_filas || return 1
  echo "  $(z_skills | tr ',' '\n' | grep -F "$nom" | head -1) | $(z_abrir_skill "$nom" | tail -1)"
  z_cancelar_dialogo "Editar habilidad"
}
# z_reemplazar_bloque_or <agentId> <nombre> <inicio> <fin> <nuevo> [texto que debe desaparecer]: bloque de varias líneas en la Orientación
z_reemplazar_bloque_or() {
  local ag="$1" nom="$2" ini="$3" fin="$4" nuevo="$5" fuera="${6:-$3}" d="${Z_TMP:-/tmp}"
  local J='import json,sys;print(json.dumps(sys.argv[1]))'
  z_abrir_agente "$ag"; z_esperar_filas || return 1
  z_texto_orientacion > "$d/or_${nom}.antes.txt"
  z_abrir_orientacion >/dev/null; B focus-webview >/dev/null 2>&1
  B eval --script "$(cat $Z_DIR/lexical_bloque.js)($(python3 -c "$J" "$ini"), $(python3 -c "$J" "$fin"))" | tr -d '"' | cut -c1-160
  B type --selector '#ed_skill_tmp' --text "$nuevo" >/dev/null 2>&1; sleep 2
  local cf=$(z_contar "$fuera") cn=$(z_contar "${nuevo:0:50}")
  if [ "$cf" = "0" ] && [ "$cn" = "1" ]; then
    z_guardar_dialogo "Editar instrucciones del agente" >/dev/null; sleep 3
    z_abrir_agente "$ag"; z_esperar_filas; z_texto_orientacion > "$d/or_${nom}.nuevo.txt"
    echo "  tras recargar: '$fuera'=$(grep -c -F -- "$fuera" "$d/or_${nom}.nuevo.txt") nuevo=$(grep -c -F -- "${nuevo:0:50}" "$d/or_${nom}.nuevo.txt")"
  else echo "  NO GUARDADO (quedan $cf, nuevo $cn)"; z_cancelar_dialogo "Editar instrucciones del agente"; fi
}
