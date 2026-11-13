---
name: validate-appointments
description: Validates appointment data integrity across the system. Checks for orphan ENCUESTA records without matching appointments, verifies referidor compliance (requiere_referidor rule), validates type consistency between Columna/Rodilla appointments and ENCUESTA categories. Use when user asks "validate my test data", "check for data issues", "are there orphan records?", "verify referidor compliance", or "run data validation".
---

# Validate Appointments

This skill validates appointment and ENCUESTA data integrity across the multi-site system.

## Validation Checks

### 1. Orphan ENCUESTA Records
ENCUESTA records that have no matching appointment in HPAGENDACITAS.

**Query pattern:**
```sql
SELECT e.telefono, e.categoria_id, e.agendado
FROM ENCUESTA e
WHERE e.agendado = 1
AND NOT EXISTS (
    SELECT 1 FROM pruebas.HPAGENDACITAS a
    WHERE a.TEL_PAC LIKE '%' + e.telefono + '%'
)
```

**Expected:** 0 orphan records for properly linked data

### 2. Referidor Compliance
Categories with `requiere_referidor = 1` must have a valid `cve_mkt`.

**Categories requiring referidor:**
- ID 1: Paciente nuevo (Columna)
- ID 2: Paciente nuevo con estudios (Columna)
- ID 3: Paciente nuevo (Rodilla)
- ID 4: Paciente nuevo con estudios (Rodilla)
- ID 14: Referido médico

**Query pattern:**
```sql
SELECT e.telefono, e.categoria_id, c.categoria, c.requiere_referidor
FROM ENCUESTA e
JOIN CATEGORIAS_LLAMADAS c ON e.categoria_id = c.id
WHERE c.requiere_referidor = 1 AND e.cve_mkt IS NULL
```

**Expected:** 0 violations

### 3. Type Consistency
ENCUESTA tipo should match appointment type (Columna vs Rodilla).

**Validation logic:**
```python
# Get tipo from ENCUESTA's categoria
encuesta_tipo = categorias_llamadas.tipo  # "Columna", "Rodilla", or null

# Infer tipo from appointment OBSERVACIONES
if "COLUMNA" in observaciones.upper():
    appointment_tipo = "Columna"
elif "RODILLA" in observaciones.upper():
    appointment_tipo = "Rodilla"

# Compare (only if both have tipo)
if encuesta_tipo and appointment_tipo:
    assert encuesta_tipo == appointment_tipo
```

### 4. CVE_MKT FK Integrity
ENCUESTA.cve_mkt must exist in REFERIDORES table.

**Query pattern:**
```sql
SELECT e.telefono, e.cve_mkt
FROM ENCUESTA e
WHERE e.cve_mkt IS NOT NULL
AND e.cve_mkt NOT IN (SELECT CVE_MKT FROM REFERIDORES)
```

**Expected:** 0 violations

## Running Validation

### Quick Validation (Single Site)
```bash
python scripts/validate_data.py satelite
```

### Full Validation (All Sites)
```bash
python scripts/validate_data.py --all
```

### Test Data Only
```bash
python scripts/validate_data.py satelite --test-only
```
This filters for records with `[TEST]` in comments/observations.

## Interpreting Results

```
VALIDATION SUMMARY
==================
Records validated: 30
Orphan ENCUESTA: 0      # Good
Referidor errors: 0     # Good
Type mismatches: 2      # Review these
FK violations: 0        # Good
```

### Common Issues

| Issue | Cause | Solution |
|-------|-------|----------|
| Orphan ENCUESTA | Appointment deleted or phone mismatch | Check phone format |
| Referidor error | Missing cve_mkt on required category | Add referidor to ENCUESTA |
| Type mismatch | Wrong categoria_id assigned | Update categoria_id |
| FK violation | cve_mkt from wrong table | Use REFERIDORES, not HPCATMARKETING |

## Scripts

The validation script is available at [scripts/validate_data.py](scripts/validate_data.py).

> **Nota Sojasa (Martin):** los scripts de esta skill importan `app.core.database` del clon `~/Developer/axtel/axte-v2/db_sojasa` y usan **su `.env`** (nombres de base por sede). Solo lectura. Si falla la importación, correrlos con `python3.11` y las dependencias de `db_sojasa` instaladas.
