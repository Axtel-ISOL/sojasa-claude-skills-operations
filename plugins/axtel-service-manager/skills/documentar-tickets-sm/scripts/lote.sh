#!/bin/zsh
# Documenta en lote tickets ya resueltos, uno tras otro; se detiene en el primer error.
# Cada ticket tarda 1.5–4 min: correrlo en segundo plano y leer la salida.
#
#   export SURF=surface:N                      # pestaña del SM en el navegador de cmux
#   zsh lote.sh RF0001612019 RF0001612320 IM0005458484:axtel IM0005459914:cliente
#
# - Cada ID necesita su texto (nota o archivo) con las cuatro secciones.
# - Los IM llevan el criterio (:axtel o :cliente); los RF no.
# - El contacto sale del correo de la sección 1 ("Para: Nombre — correo") buscado en SM_CONTACTOS del perfil;
#   si no está en el perfil, el ticket no se toca. LOTE_CONTACTO="Ficha|correo|tel" fuerza uno para todos.
# - SM_PERFIL=<proyecto> elige el perfil (por defecto, el de ~/.config/documentar-sm/usuario.env).
# - Antes de lanzarlo, comparar cada texto con la Descripción de su ticket (una nota puede venir copiada de otro).
DIR="$(cd "$(dirname "$0")" && pwd)"
source "$DIR/config.sh"
[ -n "$SM_USUARIO" ] && [ -n "$SM_PERFIL_ARCHIVO" ] || { echo "Falta la configuración del usuario o el perfil (ver avisos arriba)"; exit 1; }
source "$DIR/sm.sh"; source "$DIR/documentar_im.sh"
[ $# -eq 0 ] && { sed -n '2,14p' "$0"; exit 1; }

for item in "$@"; do
  ID=${item%%:*}; CRIT=""; [ "$item" != "$ID" ] && CRIT=${item#*:}
  echo "################ $ID ($(date +%H:%M:%S)) perfil=$SM_PERFIL"
  case "$ID" in
    IM*) case "$CRIT" in axtel|cliente) ;; *) echo "FALLÓ $ID: falta el criterio (IM…:axtel o IM…:cliente)"; exit 1;; esac ;;
    RF*) ;;
    *)   echo "FALLÓ $ID: el lote solo hace IM y RF (los PM van a mano, ver la guía)"; exit 1 ;;
  esac
  ticket_texto "$ID" | python3 -I "$DIR/nota_a_archivos.py" "$ID" "$CAP" > "$CAP/$ID-revision.json"
  rc=$?; cat "$CAP/$ID-revision.json"
  [ $rc -ne 0 ] && { echo "FALLÓ $ID: el texto está vacío o incompleto"; exit 1; }
  python3 -I -c 'import json,sys; d=json.load(open(sys.argv[1])); sys.exit(1 if d["sql_sospechoso"] or d["avisos"] else 0)' "$CAP/$ID-revision.json" \
    || { echo "FALLÓ $ID: revisar avisos o SQL del texto antes de documentar"; exit 1; }
  correo=$(python3 -I -c 'import json,sys; print(json.load(open(sys.argv[1]))["email"])' "$CAP/$ID-revision.json")
  contacto=${LOTE_CONTACTO:-$(perfil_contacto "$correo")}
  [ -z "$contacto" ] && { echo "FALLÓ $ID: el correo '$correo' no está en los contactos del perfil $SM_PERFIL"; exit 1; }
  CON=${contacto%%|*}; resto=${contacto#*|}; MAIL=${resto%%|*}; TEL=${resto#*|}
  echo "contacto: $CON | $MAIL | $TEL"
  case "$ID" in
    IM*) im_abrir "$ID" && im_actividades "$ID" && im_resolver "$ID" "$CRIT" "$CON" "$TEL" "$MAIL" && im_validacion ;;
    RF*) im_abrir "$ID" && rf_actividades "$ID" && rf_resolver "$ID" "$CON" "$TEL" "$MAIL" && rf_validacion ;;
  esac
  if [ $? -eq 0 ]; then
    ticket_marcar "$ID" >/dev/null && echo "MARCADO ✅ $ID"
    echo "pestaña: $(sm_cerrar_pestana "$ID")"
  else
    echo "FALLÓ $ID: me detengo"; exit 1
  fi
done
echo "LOTE TERMINADO"
