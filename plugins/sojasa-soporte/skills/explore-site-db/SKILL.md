---
name: explore-site-db
description: Explores database schema for a specific site (satelite, guadalajara, monterrey, puebla, mixcoac, queretaro). Lists all tables, shows key relationships, displays sample data from core tables, identifies FK constraints. Use when user asks "what tables exist?", "show me the schema", "explore the database", "list all tables for [site]", or needs to understand database structure.
argument-hint: site_id (e.g., satelite, guadalajara)
---

# Explore Site Database

This skill helps explore the database schema for any of the 6 clinic sites.

## Available Sites

| Site ID | Location |
|---------|----------|
| satelite | Ciudad Satélite, CDMX |
| guadalajara | Guadalajara, Jalisco |
| monterrey | Monterrey, Nuevo León |
| puebla | Puebla, Puebla |
| mixcoac | Mixcoac, CDMX |
| queretaro | Querétaro, Querétaro |

## Database Structure

Each site has **two databases**:

### 1. pruebas (Appointments)
Core operational tables:
- `HPAGENDACITAS` - Appointments
- `HPMEDICO` - Doctors
- `HPHORMEDICOS` - Doctor schedules
- `HPBLOQUEO_CITAS` - Blocked time slots
- `HPEQUIPOS` - Equipment/rooms
- `HPCATMARKETING` - Marketing sources
- `HPREG05` - Patient registry
- `HPUSERS` - System users

### 2. formularios (Classification)
Call tracking and configuration:
- `ENCUESTA` - Call/lead records
- `CATEGORIAS_LLAMADAS` - 19 call categories
- `REFERIDORES` - Marketing sources (for ENCUESTA)
- `CLINICAS` - Clinic definitions
- `CATALOGO_CITA` - Appointment type catalog

## Exploration Commands

### List All Tables
```sql
SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;
```

### Get Table Structure
```sql
SELECT
    COLUMN_NAME,
    DATA_TYPE,
    CHARACTER_MAXIMUM_LENGTH,
    IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'HPAGENDACITAS'
ORDER BY ORDINAL_POSITION;
```

### Find Foreign Keys
```sql
SELECT
    fk.name AS FK_Name,
    tp.name AS Parent_Table,
    cp.name AS Parent_Column,
    tr.name AS Referenced_Table,
    cr.name AS Referenced_Column
FROM sys.foreign_keys fk
INNER JOIN sys.tables tp ON fk.parent_object_id = tp.object_id
INNER JOIN sys.tables tr ON fk.referenced_object_id = tr.object_id
INNER JOIN sys.foreign_key_columns fkc ON fkc.constraint_object_id = fk.object_id
INNER JOIN sys.columns cp ON fkc.parent_column_id = cp.column_id AND fkc.parent_object_id = cp.object_id
INNER JOIN sys.columns cr ON fkc.referenced_column_id = cr.column_id AND fkc.referenced_object_id = cr.object_id;
```

### Sample Data from Core Tables
```sql
-- Appointments
SELECT TOP 5 CVE_CITA, CVE_MEDICO, FEC_INI, DESC_PAC, STATUS
FROM HPAGENDACITAS
ORDER BY FEC_INI DESC;

-- Doctors
SELECT CVE_MEDICO, DESC_MEDICO, STATUS
FROM HPMEDICO
WHERE STATUS = 1;

-- Categories
SELECT id, categoria, tipo, requiere_referidor
FROM CATEGORIAS_LLAMADAS
ORDER BY id;
```

## Usage

When exploring a site, specify the site_id:

```
/explore-site-db satelite
```

This will:
1. Connect to both pruebas and formularios databases
2. List all tables in each database
3. Show record counts for key tables
4. Display sample data from core tables
5. Identify any FK constraints

## Known Table Relationships

```
HPAGENDACITAS
├── CVE_MEDICO → HPMEDICO.CVE_MEDICO
├── CVE_EQUIPO → HPEQUIPOS.CVE_EQUIPO
└── CVE_MKT → HPCATMARKETING.CVE_MKT

ENCUESTA
├── categoria_id → CATEGORIAS_LLAMADAS.id
├── cve_mkt → REFERIDORES.CVE_MKT
└── clinica_id → CLINICAS.id

HPHORMEDICOS
└── CVE_MEDICO → HPMEDICO.CVE_MEDICO
```

## Reference Files

For detailed table documentation, see [references/tables.md](references/tables.md).

> **Nota Sojasa (Martin):** documentación de referencia; para consultar producción usa `sojasa-prod-audit` (`scripts/prod_db.py`), solo lectura.
