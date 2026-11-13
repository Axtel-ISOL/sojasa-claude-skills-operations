#!/bin/bash
set -e
IMP="$(cd "$(dirname "$0")" && pwd)"
SUB=2b0be4b6-87a3-4d40-b94d-db8820cfb318
APP=app-zva-api-sojasa-production; RG=rg-sojasa-prod
REV=$(az containerapp show -n $APP -g $RG --subscription $SUB --query properties.latestRevisionName -o tsv)
REPLICA=$(az containerapp replica list -n $APP -g $RG --subscription $SUB --revision "$REV" --query "[0].name" -o tsv)
echo "revision=$REV replica=$REPLICA"
B64=$(base64 -i "$IMP/sat_query.py" | tr -d '\n')
az containerapp exec -n $APP -g $RG --subscription $SUB \
  --revision "$REV" --replica "$REPLICA" --container api \
  --command "sh -c 'P=\$(command -v python3 || command -v python); \$P -c \"import base64;exec(base64.b64decode(str('\''$B64'\'')))\"'" \
  > "$IMP/sat_raw.log" 2>&1 || true
python3 - "$IMP" <<'PY'
import sys, re, base64, json
imp = sys.argv[1]
raw = open(f"{imp}/sat_raw.log", "rb").read().decode("utf-8", "replace")
raw = re.sub(r"\x1b\[[0-9;?]*[A-Za-z]", "", raw).replace("\r", "")
chunks = re.findall(r"SATB64:([A-Za-z0-9+/=\s]+?)(?=\n|SATB64|$)", raw)
enc = "".join(c.strip() for c in chunks)
if "SATB64_FIN" not in raw or not enc:
    print("NO se capturó el payload. Últimas líneas del log crudo:")
    print("\n".join(raw.strip().splitlines()[-15:]))
    sys.exit(1)
data = json.loads(base64.b64decode(enc))
json.dump(data, open(f"{imp}/satelite_data.json", "w"))
print("OK satelite_data.json:", {k: (len(v) if isinstance(v, list) else v) for k, v in data.items()})
PY
