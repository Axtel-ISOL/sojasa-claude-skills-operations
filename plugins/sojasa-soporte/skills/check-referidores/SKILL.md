---
name: check-referidores
description: Checks referidor (marketing source) configuration across the pruebas and formularios databases. Compares REFERIDORES table with HPCATMARKETING, identifies missing entries, verifies FK integrity for ENCUESTA.cve_mkt. Use when user asks "check referidores setup", "are referidores synced?", "why is there an FK error on cve_mkt?", "compare marketing tables", or encounters referidor-related errors.
---

# Check Referidores

This skill validates referidor (marketing source) configuration across the multi-database system.

## The Problem

The system has **two marketing source tables** in different databases:

| Table | Database | Used By |
|-------|----------|---------|
| HPCATMARKETING | pruebas | HPAGENDACITAS.CVE_MKT |
| REFERIDORES | formularios | ENCUESTA.cve_mkt |

**Critical:** These tables may have DIFFERENT CVE_MKT values!

## Common Error

```
fk_encuesta_cve_mkt constraint violation
```

**Cause:** Trying to insert a CVE_MKT from HPCATMARKETING into ENCUESTA (which references REFERIDORES).

**Solution:** Always query REFERIDORES for valid CVE_MKT values when inserting into ENCUESTA.

## Validation Checks

### 1. Compare Tables
Find CVE_MKT values that exist in one table but not the other:

```sql
-- In HPCATMARKETING but not REFERIDORES
SELECT m.CVE_MKT, m.DESC_MKT
FROM pruebas.HPCATMARKETING m
WHERE m.CVE_MKT NOT IN (SELECT CVE_MKT FROM formularios.REFERIDORES)
AND m.ACTIVO = 1;

-- In REFERIDORES but not HPCATMARKETING
SELECT r.CVE_MKT, r.DESC_MKT
FROM formularios.REFERIDORES r
WHERE r.CVE_MKT NOT IN (SELECT CVE_MKT FROM pruebas.HPCATMARKETING);
```

### 2. Check FK Integrity
Find ENCUESTA records with invalid cve_mkt:

```sql
SELECT e.telefono, e.cve_mkt
FROM ENCUESTA e
WHERE e.cve_mkt IS NOT NULL
AND e.cve_mkt NOT IN (SELECT CVE_MKT FROM REFERIDORES);
```

### 3. Description Mismatches
Find same CVE_MKT with different descriptions:

```sql
SELECT m.CVE_MKT, m.DESC_MKT as mkt_desc, r.DESC_MKT as ref_desc
FROM pruebas.HPCATMARKETING m
JOIN formularios.REFERIDORES r ON m.CVE_MKT = r.CVE_MKT
WHERE m.DESC_MKT != r.DESC_MKT;
```

## Running the Check

```bash
python scripts/check_sync.py satelite
```

Or for all sites:
```bash
python scripts/check_sync.py --all
```

## Expected Output

```
REFERIDORES SYNC CHECK: SATELITE
================================
HPCATMARKETING entries: 45
REFERIDORES entries: 42

Missing in REFERIDORES: 3
  CVE_MKT=101: "NUEVO CANAL TV"
  CVE_MKT=102: "PODCAST SALUD"
  CVE_MKT=103: "TIKTOK ADS"

Missing in HPCATMARKETING: 0

ENCUESTA FK violations: 0

SYNC STATUS: NEEDS ATTENTION
```

## Fixing Sync Issues

### Option 1: Add to REFERIDORES
```sql
INSERT INTO REFERIDORES (CVE_MKT, CLINICA, DESC_MKT, MEDIO)
VALUES (101, 'SATELITE', 'NUEVO CANAL TV', 'TV');
```

### Option 2: Map to Existing
If the marketing source already exists with a different ID, update ENCUESTA to use the correct CVE_MKT.

## Best Practices

1. **Always query REFERIDORES** when populating ENCUESTA.cve_mkt
2. **Before inserting**, verify the CVE_MKT exists:
   ```python
   ref_check = db_form.execute(
       text("SELECT 1 FROM REFERIDORES WHERE CVE_MKT = :id"),
       {"id": cve_mkt}
   ).fetchone()
   if not ref_check:
       raise ValueError(f"CVE_MKT {cve_mkt} not in REFERIDORES")
   ```
3. **Sync regularly** - run check_sync.py weekly

## Scripts

The sync check script is at [scripts/check_sync.py](scripts/check_sync.py).

> **Nota Sojasa (Martin):** los scripts de esta skill importan `app.core.database` del clon `~/Developer/axtel/axte-v2/db_sojasa` y usan **su `.env`** (nombres de base por sede). Solo lectura. Si falla la importación, correrlos con `python3.11` y las dependencias de `db_sojasa` instaladas.
