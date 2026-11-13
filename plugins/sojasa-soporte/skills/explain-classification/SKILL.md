---
name: explain-classification
description: Explains the call classification system with 19 categories in CATEGORIAS_LLAMADAS table. Documents the tipo field (Columna/Rodilla/null), requiere_referidor logic, and how categories link to ENCUESTA records. Use when user asks "what are the call categories?", "how does classification work?", "explain requiere_referidor", "what tipos exist?", "list all categories", or needs to understand call tracking.
---

# Explain Classification

This skill explains the 19-category call classification system used for tracking leads and calls.

## Overview

The call classification system categorizes incoming calls/leads into 19 distinct categories. Each category has:

- **categoria**: Display name
- **tipo**: Body part specialty ("Columna", "Rodilla", or null)
- **requiere_referidor**: Whether a marketing source (referidor) is required

## The 19 Categories

### New Patients (require referidor)

| ID | Category | Tipo | Description |
|----|----------|------|-------------|
| 1 | Paciente nuevo | Columna | New spine patient without studies |
| 2 | Paciente nuevo con estudios | Columna | New spine patient with MRI/X-ray |
| 3 | Paciente nuevo | Rodilla | New knee patient without studies |
| 4 | Paciente nuevo con estudios | Rodilla | New knee patient with studies |

These categories **require a referidor** (cve_mkt) to track marketing attribution.

### Follow-ups (no referidor needed)

| ID | Category | Tipo | Description |
|----|----------|------|-------------|
| 5 | Reagenda | Columna | Rescheduling spine appointment |
| 6 | Seguimiento | Columna | Spine follow-up visit |
| 7 | Seguimiento | Rodilla | Knee follow-up visit |

### General Categories (no referidor needed)

| ID | Category | Description |
|----|----------|-------------|
| 8 | Información general | General inquiries |
| 9 | Cancelación | Appointment cancellations |
| 10 | Consulta de precios | Price inquiries |
| 11 | Paciente existente | Existing patient calls |
| 12 | Llamada perdida | Missed/dropped calls |
| 13 | Número equivocado | Wrong number |

### Special Categories

| ID | Category | Req. Ref | Description |
|----|----------|----------|-------------|
| 14 | Referido médico | Yes | Doctor referral (requires attribution) |
| 15 | Emergencia | No | Emergency situations |
| 16 | Reclamo/Queja | No | Complaints |
| 17 | Recursos Humanos | No | HR inquiries |
| 18 | Proveedores | No | Supplier calls |
| 19 | Otro | No | Other/miscellaneous |

## The `tipo` Field

The `tipo` field links a category to a body part specialty:

| Tipo | Meaning | Applies to |
|------|---------|------------|
| `"Columna"` | Spine/back issues | IDs 1, 2, 5, 6 |
| `"Rodilla"` | Knee issues | IDs 3, 4, 7 |
| `null` | Not specialty-specific | IDs 8-19 |

**Usage:** When creating ENCUESTA records, the tipo should match the appointment's consulta type.

## The `requiere_referidor` Rule

Categories with `requiere_referidor = 1` **must** have a valid `cve_mkt` in the ENCUESTA record.

**Why?** New patients represent marketing-driven leads. Tracking the referidor (Facebook, TV, Radio, etc.) enables ROI analysis.

### Categories Requiring Referidor:
- ID 1-4: All new patient categories
- ID 14: Referido médico (doctor referrals)

### Validation Rule:
```python
if categoria.requiere_referidor == 1:
    assert encuesta.cve_mkt is not None, "Referidor required!"
```

## Linking to ENCUESTA

When a call is classified:

```sql
INSERT INTO ENCUESTA (
    telefono,
    nombre,
    categoria_id,      -- FK to CATEGORIAS_LLAMADAS.id
    cve_mkt,           -- FK to REFERIDORES.CVE_MKT (if required)
    clinica_id,        -- FK to CLINICAS.id
    agendado,          -- 1 if appointment was scheduled
    fec_registro
) VALUES (...)
```

## Reference Files

For the complete category list with descriptions, see [references/categories.md](references/categories.md).

> **Nota Sojasa (Martin):** documentación de referencia; para consultar producción usa `sojasa-prod-audit` (`scripts/prod_db.py`), solo lectura.
