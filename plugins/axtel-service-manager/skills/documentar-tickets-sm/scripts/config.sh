#!/bin/zsh
# Configuración de documentar-tickets-sm. Separa lo que cambia por PERSONA (usuario) de lo que cambia por PROYECTO (perfil).
#
#   source config.sh               # carga el usuario y el perfil por defecto (SM_PERFIL)
#   sm_config                      # muestra lo cargado
#   sm_cargar_perfil <proyecto>    # cambia de proyecto (la cola puede mezclar clientes)
#   sm_perfiles                    # lista los perfiles disponibles
#   perfil_contacto <correo|apellido>  # "Ficha del catálogo|correo|teléfono" del perfil cargado
#   ticket_pendientes / ticket_texto ID / ticket_marcar ID   # textos del ticket (Notas de la Mac o archivos)
#
# Usuario:  ~/.config/documentar-sm/usuario.env (o $SM_CONFIG). Molde: perfiles/usuario.ejemplo.env
# Perfiles: ~/.config/documentar-sm/perfiles/<p>.env (propios) o perfiles/<p>.env de la skill (compartidos en el kit).
#           Molde: perfiles/plantilla.env
SM_SKILL_DIR=${SM_SKILL_DIR:-"$(cd "$(dirname "${(%):-%x}")/.." 2>/dev/null && pwd)"}
SM_SCRIPTS="$SM_SKILL_DIR/scripts"
SM_CONFIG_DIR=${SM_CONFIG_DIR:-$HOME/.config/documentar-sm}
SM_CONFIG=${SM_CONFIG:-$SM_CONFIG_DIR/usuario.env}

# Variables que define un perfil; se limpian al cambiar de proyecto para que no se mezclen.
_SM_VARS_PERFIL=(SM_PROYECTO SM_CLIENTE_PATRON SM_TRAYECTORIA SM_ELEMENTO_AXTEL SM_ELEMENTO_CLIENTE SM_CAUSA_RAIZ
  SM_SOLUCION_AXTEL SM_SOLUCION_CLIENTE SM_CAUSA_AXTEL_AXTEL SM_CAUSA_AXTEL_CLIENTE SM_CONTACTO_DEFECTO SM_CONTACTOS
  SM_AVANCE_PLANTILLA SM_HORA_PROX)

# Valores del catálogo del SM que son iguales en todos los proyectos (el perfil puede cambiarlos).
_sm_defaults() {
  SM_CAUSA_RAIZ=${SM_CAUSA_RAIZ:-Incompatibilidad}
  SM_SOLUCION_AXTEL=${SM_SOLUCION_AXTEL:-"Rediseño / Ajuste configuración necesaria"}
  SM_SOLUCION_CLIENTE=${SM_SOLUCION_CLIENTE:-"Aclaración: explicación de funcionalidades/alcance"}
  SM_CAUSA_AXTEL_AXTEL=${SM_CAUSA_AXTEL_AXTEL:-"Error Humano"}
  SM_CAUSA_AXTEL_CLIENTE=${SM_CAUSA_AXTEL_CLIENTE:-"N/A Falla imputable a cliente"}
  SM_HORA_PROX=${SM_HORA_PROX:-19:00:00}
}

sm_cargar_usuario() {
  if [ ! -f "$SM_CONFIG" ]; then
    echo "AVISO: falta $SM_CONFIG (tu usuario del SM y de dónde salen los textos)." >&2
    echo "       Copia $SM_SKILL_DIR/perfiles/usuario.ejemplo.env a esa ruta y llénalo." >&2
    return 1
  fi
  local perfil_pedido=$SM_PERFIL   # SM_PERFIL=<proyecto> en el entorno manda sobre el de usuario.env
  source "$SM_CONFIG"
  [ -n "$perfil_pedido" ] && SM_PERFIL=$perfil_pedido
  SM_CAP=${SM_CAP:-/tmp/documentar-sm}; mkdir -p "$SM_CAP"
  [ -z "$SM_USUARIO" ] && { echo "AVISO: SM_USUARIO vacío en $SM_CONFIG" >&2; return 1; }
  return 0
}

sm_perfiles() {
  local f
  for f in "$SM_CONFIG_DIR"/perfiles/*.env(N) "$SM_SKILL_DIR"/perfiles/*.env(N); do
    case "${f:t}" in usuario.ejemplo.env|plantilla.env) continue;; esac
    echo "${f:t:r}  ($f)"
  done
}

sm_cargar_perfil() { # $1 = proyecto (nombre del archivo sin .env); sin argumento usa SM_PERFIL
  local p=${1:-$SM_PERFIL} f
  [ -z "$p" ] && { echo "AVISO: sin proyecto. Define SM_PERFIL en $SM_CONFIG o usa sm_cargar_perfil <proyecto>." >&2; return 1; }
  for f in "$SM_CONFIG_DIR/perfiles/$p.env" "$SM_SKILL_DIR/perfiles/$p.env"; do
    if [ -f "$f" ]; then
      unset ${_SM_VARS_PERFIL[@]}
      source "$f"; _sm_defaults
      SM_PERFIL=$p; SM_PERFIL_ARCHIVO=$f
      echo "perfil: $p — ${SM_PROYECTO:-sin nombre} ($f)"
      return 0
    fi
  done
  echo "AVISO: no existe el perfil '$p'. Perfiles disponibles:" >&2; sm_perfiles >&2
  echo "       Para uno nuevo, copia $SM_SKILL_DIR/perfiles/plantilla.env a $SM_CONFIG_DIR/perfiles/$p.env" >&2
  return 1
}

# Verifica que el perfil tenga lo que pide el asistente de resolución de un IM.
sm_perfil_completo() {
  local falta=() v
  for v in SM_TRAYECTORIA SM_ELEMENTO_AXTEL SM_ELEMENTO_CLIENTE SM_CAUSA_RAIZ; do [ -z "${(P)v}" ] && falta+=($v); done
  [ ${#falta} -gt 0 ] && { echo "ABORTO: el perfil '${SM_PERFIL:-ninguno}' no define: ${falta[*]}"; return 1; }
  return 0
}

sm_config() {
  echo "usuario SM:   ${SM_USUARIO:-<falta>}   (config: $SM_CONFIG)"
  echo "textos:       ${SM_FUENTE:-notas} $( [ "${SM_FUENTE:-notas}" = notas ] && echo "(Notas › ${NOTAS_CUENTA:-iCloud} › ${NOTAS_CARPETA:-Notes})" || echo "($SM_TICKETS_DIR)")"
  echo "capturas:     ${SM_CAP:-/tmp/documentar-sm}"
  echo "perfil:       ${SM_PERFIL:-<ninguno>} — ${SM_PROYECTO:-} (${SM_PERFIL_ARCHIVO:-})"
  echo "cliente:      ${SM_CLIENTE_PATRON:-<sin patrón>}"
  echo "trayectoria:  ${SM_TRAYECTORIA:-<falta>}"
  echo "elementos:    Axtel=${SM_ELEMENTO_AXTEL:-<falta>} · Cliente=${SM_ELEMENTO_CLIENTE:-<falta>}"
  echo "causa raíz:   ${SM_CAUSA_RAIZ:-}   próximo comentario: hoy ${SM_HORA_PROX:-}"
  echo "contactos:    $(echo "$SM_CONTACTOS" | grep -c '|') en el perfil"
}

# Contactos del perfil (SM_CONTACTOS: una línea "Ficha exacta del catálogo|correo|teléfono 10 dígitos|notas").
# Busca por correo exacto y, si no, por texto en la ficha (sin distinguir acentos ni mayúsculas).
# Imprime "Ficha|correo|teléfono" o nada (código 1).
perfil_contacto() {
  [ -z "$1" ] && return 1
  SM_CONTACTOS="$SM_CONTACTOS" python3 -I -c '
import os, sys, unicodedata
q = sys.argv[1].strip()
n = lambda s: "".join(c for c in unicodedata.normalize("NFD", s.lower()) if unicodedata.category(c) != "Mn")
filas = [[c.strip() for c in l.split("|")] for l in os.environ.get("SM_CONTACTOS", "").splitlines() if l.count("|") >= 2]
hit = [f for f in filas if "@" in q and n(f[1]) == n(q)] or [f for f in filas if n(q) in n(f[0])]
if not hit: sys.exit(1)
f = hit[0]; print("|".join(f[:3]))
' "$1"
}

# ---- Textos del ticket: Notas de la Mac (SM_FUENTE=notas) o un archivo por ticket (SM_FUENTE=archivos).
# Formato: título "IM… | SD…" y cuatro secciones numeradas (ver SKILL.md).
_ticket_archivo() { local f; for f in "$SM_TICKETS_DIR"/"$1"*(.N); do echo "$f"; return 0; done; return 1; }
ticket_texto() {
  case "${SM_FUENTE:-notas}" in
    notas)    nota_texto "$1" ;;
    archivos) local f; f=$(_ticket_archivo "$1") && cat "$f" ;;
    *)        echo "SM_FUENTE desconocida: $SM_FUENTE" >&2; return 1 ;;
  esac
}
ticket_marcar() { # agrega ✅ al título
  case "${SM_FUENTE:-notas}" in
    notas)    nota_marcar "$1" ;;
    archivos) local f; f=$(_ticket_archivo "$1") || return 1
              head -1 "$f" | grep -q "✅" || { { printf '%s ✅\n' "$(head -1 "$f")"; tail -n +2 "$f"; } > "$f.tmp" && mv "$f.tmp" "$f"; }
              head -1 "$f" ;;
  esac
}
ticket_pendientes() { # títulos de tickets (IM/RF/PM) que todavía no tienen ✅
  case "${SM_FUENTE:-notas}" in
    notas)    nota_pendientes ;;
    archivos) local f; for f in "$SM_TICKETS_DIR"/(IM|RF|PM)*(.N); do head -1 "$f" | grep -q "✅" || head -1 "$f"; done ;;
  esac
  return 0
}

source "$SM_SCRIPTS/notas.sh"
sm_cargar_usuario && sm_cargar_perfil >/dev/null
CAP=${SM_CAP:-/tmp/documentar-sm}; mkdir -p "$CAP"
true
