# Database Tables Reference

## Table of Contents
1. [pruebas Database](#pruebas-database)
2. [formularios Database](#formularios-database)
3. [Cross-Database Relationships](#cross-database-relationships)

---

## pruebas Database

### HPAGENDACITAS
**Purpose:** Main appointments table
**Record count:** ~10,000+ per site

| Column | Type | Key | Notes |
|--------|------|-----|-------|
| CVE_CITA | Integer | PK (IDENTITY) | Auto-generated |
| CVE_MEDICO | Integer | FK | → HPMEDICO |
| CVE_EQUIPO | Integer | FK | → HPEQUIPOS |
| FEC_INI | DateTime | | Start time |
| FEC_FIN | DateTime | | End time |
| DESC_PAC | NVARCHAR(30) | | First name |
| APE_PAT_PAC | NVARCHAR(20) | | Paternal surname |
| APE_MAT_PAC | NVARCHAR(20) | | Maternal surname |
| TEL_PAC | NVARCHAR(18) | Index | Phone |
| CVE_MKT | Integer | FK | → HPCATMARKETING |
| STATUS | NVARCHAR(1) | | A=Active, C=Cancelled |
| ESTUDIO_PAC | Integer | | 0=No, 1=Yes |
| FEC_REG | DateTime | Index | Registration date |

### HPMEDICO
**Purpose:** Doctor registry
**Record count:** ~20-50 per site

| Column | Type | Key | Notes |
|--------|------|-----|-------|
| CVE_MEDICO | Integer | PK | Doctor ID |
| DESC_MEDICO | NVARCHAR(60) | | Full name |
| STATUS | Integer | | 1=Active |
| CVE_ESPEC | Integer | | Specialty ID |
| TIEMPO_CITAS | Integer | | Default duration (minutes) |

### HPHORMEDICOS
**Purpose:** Doctor schedules (weekly recurring)
**Record count:** ~100-200 per site

| Column | Type | Key | Notes |
|--------|------|-----|-------|
| FOLIO_HORMED | Integer | PK | Schedule ID |
| CVE_MEDICO | Integer | FK | → HPMEDICO |
| DIA | Integer | | 1=Mon, 2=Tue, ..., 7=Sun |
| HORA_INICIO | Integer | | HHMM format (e.g., 800) |
| HORA_FIN | Integer | | HHMM format (e.g., 1400) |

### HPBLOQUEO_CITAS
**Purpose:** Blocked time slots (vacations, breaks)

| Column | Type | Key | Notes |
|--------|------|-----|-------|
| ID_EVENTO | Integer | PK | Block ID |
| CVE_MEDICO | Integer | FK | → HPMEDICO |
| CVE_EQUIPO | Integer | FK | → HPEQUIPOS |
| FECHA_INI | DateTime | | Block start |
| FECHA_FIN | DateTime | | Block end |
| STATUS | NVARCHAR(1) | | A=Active |

### HPEQUIPOS
**Purpose:** Equipment and room registry

| Column | Type | Key | Notes |
|--------|------|-----|-------|
| CVE_EQUIPO | Integer | PK | Equipment ID |
| DESC_EQUIPO | NVARCHAR(50) | | Description |
| STATUS | Integer | | 1=Active |

### HPCATMARKETING
**Purpose:** Marketing sources for appointments

| Column | Type | Key | Notes |
|--------|------|-----|-------|
| CVE_MKT | Integer | PK | Marketing ID |
| DESC_MKT | NVARCHAR(100) | | Description |
| ACTIVO | Integer | | 1=Active |

### HPREG05
**Purpose:** Patient master registry

| Column | Type | Key | Notes |
|--------|------|-----|-------|
| FOLIO_PAC | Float | PK | Patient ID |
| NO_EXP_PAC | NVARCHAR(50) | | Medical record # |
| DESC_PAC | NVARCHAR(50) | | First name |
| APE_PAT_PAC | NVARCHAR(50) | | Paternal surname |
| TEL_PAC | NVARCHAR(50) | | Phone |

---

## formularios Database

### ENCUESTA
**Purpose:** Call/lead tracking
**Record count:** Growing (new entries daily)

| Column | Type | Key | Notes |
|--------|------|-----|-------|
| id | Integer | PK (IDENTITY) | Auto-generated |
| telefono | NVARCHAR(20) | Index | Phone |
| nombre | NVARCHAR(100) | | Caller name |
| categoria_id | Integer | FK | → CATEGORIAS_LLAMADAS |
| cve_mkt | Integer | FK | → REFERIDORES |
| clinica_id | Integer | FK | → CLINICAS |
| agendado | Integer | | 1=Scheduled |
| fec_registro | DateTime | | Timestamp |

### CATEGORIAS_LLAMADAS
**Purpose:** Call classification categories
**Record count:** 19 (fixed)

| Column | Type | Key | Notes |
|--------|------|-----|-------|
| id | Integer | PK | Category ID |
| categoria | NVARCHAR(100) | | Display name |
| tipo | NVARCHAR(50) | | Columna/Rodilla/null |
| requiere_referidor | Integer | | 1=Required |

### REFERIDORES
**Purpose:** Marketing sources for ENCUESTA

| Column | Type | Key | Notes |
|--------|------|-----|-------|
| CVE_MKT | Integer | PK | Marketing ID |
| CLINICA | NVARCHAR(50) | | Clinic name |
| DESC_MKT | NVARCHAR(200) | | Description |
| MEDIO | NVARCHAR(50) | | TV/RADIO/REDES/etc |
| TROPICALIZACION | NVARCHAR(500) | | Search variations |

### CLINICAS
**Purpose:** Clinic definitions
**Record count:** 6

| Column | Type | Key | Notes |
|--------|------|-----|-------|
| id | Integer | PK | Clinic ID |
| nombre | NVARCHAR(50) | | Display name |

### CATALOGO_CITA
**Purpose:** Appointment type definitions

| Column | Type | Key | Notes |
|--------|------|-----|-------|
| ID | Integer | PK | Catalog ID |
| Consulta_nombre | NVARCHAR(100) | | Display name |
| Modalidad | NVARCHAR(50) | | Presencial/Online |
| Estudios | Integer | | 0=Sin, 1=Con |
| Duracion | Integer | | Minutes |

---

## Cross-Database Relationships

```
pruebas.HPAGENDACITAS
├── CVE_MEDICO → pruebas.HPMEDICO.CVE_MEDICO
├── CVE_EQUIPO → pruebas.HPEQUIPOS.CVE_EQUIPO
└── CVE_MKT → pruebas.HPCATMARKETING.CVE_MKT

formularios.ENCUESTA
├── categoria_id → formularios.CATEGORIAS_LLAMADAS.id
├── cve_mkt → formularios.REFERIDORES.CVE_MKT  ⚠️ NOT HPCATMARKETING!
└── clinica_id → formularios.CLINICAS.id

pruebas.HPHORMEDICOS
└── CVE_MEDICO → pruebas.HPMEDICO.CVE_MEDICO

pruebas.HPBLOQUEO_CITAS
└── CVE_MEDICO → pruebas.HPMEDICO.CVE_MEDICO
```

## Important Notes

1. **IDENTITY Columns**: CVE_CITA and ENCUESTA.id auto-generate. Never specify values on INSERT.

2. **CVE_MKT Dual Tables**: HPCATMARKETING (pruebas) and REFERIDORES (formularios) may have DIFFERENT values!

3. **Day Numbering**: HPHORMEDICOS.DIA uses 1=Monday, 7=Sunday.

4. **Time Format**: HORA_INICIO/HORA_FIN use HHMM integers (e.g., 830 = 8:30 AM).