#!/bin/zsh
cd /tmp/sojasa-cap && source sm.sh && source documentar_im.sh && source notas.sh
# RF | contacto catálogo | teléfono | correo
LOTE="
RF0001612019|Garcia Martinez, Hector Ivan|5553396430|callcenter@centrodelacolumnavertebral.com.mx
RF0001612320|Hernandez Nava, Carlos Eduardo|5553396430|sist2.mex@centrodelacolumnavertebral.com.mx
RF0001613060|Hernandez Nava, Carlos Eduardo|5553396430|sist2.mex@centrodelacolumnavertebral.com.mx
RF0001613488|Santoyo Nuñez, Eduardo|5553441000|cmanager@centrodelacolumnavertebral.com.mx
RF0001613642|Hernandez Nava, Carlos Eduardo|5553396430|sist2.mex@centrodelacolumnavertebral.com.mx
RF0001613726|Hernandez Nava, Carlos Eduardo|5553396430|sist2.mex@centrodelacolumnavertebral.com.mx
RF0001614077|Nieto, Alejandro|5553396430|sist.mex@centrodelacolumnavertebral.com.mx
RF0001614737|Santoyo Nuñez, Eduardo|5553441000|cmanager@centrodelacolumnavertebral.com.mx
RF0001614803|Hernandez Nava, Carlos Eduardo|5553396430|sist2.mex@centrodelacolumnavertebral.com.mx
RF0001615152|Hernandez Nava, Carlos Eduardo|5553396430|sist2.mex@centrodelacolumnavertebral.com.mx
"
echo "$LOTE" | while IFS='|' read -r RF CON TEL MAIL; do
  [ -z "$RF" ] && continue
  echo "################ $RF ($(date +%H:%M:%S))"
  if im_abrir "$RF" && rf_actividades "$RF" && rf_resolver "$RF" "$CON" "$TEL" "$MAIL" && rf_validacion; then
    nota_marcar "$RF" >/dev/null && echo "NOTA MARCADA $RF"
  else
    echo "FALLÓ $RF: me detengo"; exit 1
  fi
done
echo "LOTE TERMINADO"
