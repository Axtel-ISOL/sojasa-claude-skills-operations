#!/bin/bash
# Uso: S=surface:N enviar_borrador.sh "<texto único del asunto>" [revisar]   — abre el borrador, aplica Externos y lo envía.
# Con "revisar" solo abre y muestra estado (no envía).
[ -z "$S" ] && { echo "falta S=surface:N (pestaña de Outlook)"; exit 1; }; K="$1"; MODO="$2"
B() { cmux browser $S "$@"; }
subj() { B eval --script '(() => [...document.querySelectorAll("input[aria-label=\"Subject\"]")].map(i=>i.value).join(" || "))()'; }
cur=$(subj)
if [[ "$cur" != *"$K"* ]]; then
  KJ=$(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$K")
  id=$(B eval --script "(() => { const r=[...document.querySelectorAll('[role=option]')].find(o=>(o.getAttribute('aria-label')||o.innerText).includes($KJ)); if(!r) return ''; r.scrollIntoView({block:'center'}); return r.id; })()" | tr -d '"')
  [ -z "$id" ] && { echo "$K | ERROR: no encontré la fila"; exit 1; }
  B click --selector "[id=\"$id\"]" >/dev/null
  for i in $(seq 1 10); do sleep 1; cur=$(subj); [[ "$cur" == *"$K"* ]] && break; done
fi
[[ "$cur" == *"$K"* ]] || { echo "$K | ERROR: el compose no abrió (asunto: $cur)"; exit 1; }
[[ "$cur" == *"||"* ]] && { echo "$K | ERROR: hay más de un compose abierto"; exit 1; }
est=$(B eval --script "$(cat $(dirname "$0")/estado_compose.js)")
if [ "$MODO" = "revisar" ]; then echo "$est"; exit 0; fi
# etiqueta Externos
lab=$(B eval --script '(() => (document.querySelector("button[aria-label=\"Set your sensitivity\"]")||{}).textContent||"")()' | tr -d '"')
if [[ "$lab" != *Externos* ]]; then
  B click --selector 'button[aria-label="Set your sensitivity"]' >/dev/null; sleep 1.5
  ok=$(B eval --script '(() => { const it=[...document.querySelectorAll(".fui-MenuList [role=menuitemcheckbox]")].find(e=>e.textContent.includes("Externos")); if(!it) return "no"; it.id="item_externos_tmp"; return "ok"; })()' | tr -d '"')
  [ "$ok" != "ok" ] && { echo "$K | ERROR: no abrió el menú de etiquetas"; exit 1; }
  B click --selector '#item_externos_tmp' >/dev/null; sleep 1.5
  lab=$(B eval --script '(() => (document.querySelector("button[aria-label=\"Set your sensitivity\"]")||{}).textContent||"")()' | tr -d '"')
  [[ "$lab" != *Externos* ]] && { echo "$K | ERROR: la etiqueta no quedó (\"$lab\")"; exit 1; }
fi
# confirmar de nuevo que el compose es el correcto antes de enviar
cur=$(subj); [[ "$cur" == *"$K"* && "$cur" != *"||"* ]] || { echo "$K | ERROR: cambió el compose antes de enviar"; exit 1; }
B click --selector 'button[aria-label="Send"]' >/dev/null
KJ=$(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$K")
for i in $(seq 1 12); do sleep 1.5
  r=$(B eval --script "(() => { const f=[...document.querySelectorAll('[role=option]')].some(o=>(o.getAttribute('aria-label')||o.innerText).includes($KJ)); const s=[...document.querySelectorAll('input[aria-label=\"Subject\"]')].some(i=>i.value.includes($KJ)); return (f||s)?'sigue':'fuera'; })()" | tr -d '"')
  [ "$r" = "fuera" ] && break
done
if [ "$r" = "fuera" ]; then echo "$K | ENVIADO $(date +%H:%M) | Externos"; else echo "$K | ERROR: sigue en Borradores tras Enviar"; exit 1; fi
