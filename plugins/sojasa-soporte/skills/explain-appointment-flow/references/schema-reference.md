# Database Schema Reference

## Table of Contents
1. [HPAGENDACITAS](#hpagendacitas)
2. [ENCUESTA](#encuesta)
3. [CATEGORIAS_LLAMADAS](#categorias_llamadas)
4. [REFERIDORES](#referidores)
5. [HPCATMARKETING](#hpcatmarketing)
6. [CATALOGO_CITA](#catalogo_cita)
7. [HPMEDICO](#hpmedico)
8. [HPHORMEDICOS](#hphormedicos)
9. [HPBLOQUEO_CITAS](#hpbloqueo_citas)

---

## HPAGENDACITAS
**Database:** pruebas
**Purpose:** Main appointments table

| Column | Type | Description |
|--------|------|-------------|
| CVE_CITA | Integer (PK, IDENTITY) | Auto-generated appointment ID |
| CVE_MEDICO | Integer | FK to HPMEDICO |
| CVE_EQUIPO | Integer | FK to HPEQUIPOS |
| FEC_INI | DateTime | Appointment start time |
| FEC_FIN | DateTime | Appointment end time |
| NO_EXP_PAC | NVARCHAR(15) | Patient record number |
| DESC_PAC | NVARCHAR(30) | Patient first name |
| APE_PAT_PAC | NVARCHAR(20) | Patient paternal surname |
| APE_MAT_PAC | NVARCHAR(20) | Patient maternal surname |
| TEL_PAC | NVARCHAR(18) | Patient phone (indexed) |
| MAIL_PAC | NVARCHAR(100) | Patient email |
| EDAD | Integer | Patient age |
| CVE_MKT | Integer | FK to HPCATMARKETING |
| OBSERVACIONES | NVARCHAR(250) | Notes ([TEST] for test data) |
| STATUS | NVARCHAR(1) | A=Active, C=Cancelled |
| ESTUDIO_PAC | Integer (bit) | 1=Has studies, 0=No studies |
| CONFIRMA_CITA | Integer (bit) | 1=Confirmed |
| ACUDIO_PAC | Integer (bit) | 1=Patient attended |
| FEC_REG | DateTime (indexed) | Registration date |

---

## ENCUESTA
**Database:** formularios
**Purpose:** Call/lead tracking

| Column | Type | Description |
|--------|------|-------------|
| id | Integer (PK, IDENTITY) | Auto-generated ID |
| telefono | NVARCHAR(20) | Phone number (indexed) |
| correo | NVARCHAR(100) | Email |
| nombre | NVARCHAR(100) | Caller name |
| categoria_id | Integer | FK to CATEGORIAS_LLAMADAS.id |
| cve_mkt | Integer | FK to REFERIDORES.CVE_MKT |
| clinica_id | Integer | FK to CLINICAS.id |
| comentarios | NVARCHAR(500) | Call notes |
| agendado | Integer (bit) | 1=Scheduled, 0=Not scheduled |
| fec_registro | DateTime | Registration timestamp |

**Important:** cve_mkt must come from REFERIDORES table, NOT HPCATMARKETING!

---

## CATEGORIAS_LLAMADAS
**Database:** formularios
**Purpose:** Call classification categories (19 total)

| Column | Type | Description |
|--------|------|-------------|
| id | Integer (PK) | Category ID |
| categoria | NVARCHAR(100) | Category name |
| tipo | NVARCHAR(50) | "Columna", "Rodilla", or null |
| requiere_referidor | Integer (bit) | 1=Requires referidor |
| descripcion | NVARCHAR(500) | Category description |

### Categories List:
| ID | Category | Tipo | Req. Referidor |
|----|----------|------|----------------|
| 1 | Paciente nuevo | Columna | Yes |
| 2 | Paciente nuevo con estudios | Columna | Yes |
| 3 | Paciente nuevo | Rodilla | Yes |
| 4 | Paciente nuevo con estudios | Rodilla | Yes |
| 5 | Reagenda | Columna | No |
| 6 | Seguimiento | Columna | No |
| 7 | Seguimiento | Rodilla | No |
| 8 | Información general | null | No |
| 9 | Cancelación | null | No |
| 10 | Consulta de precios | null | No |
| 11 | Paciente existente | null | No |
| 12 | Llamada perdida | null | No |
| 13 | Número equivocado | null | No |
| 14 | Referido médico | null | Yes |
| 15 | Emergencia | null | No |
| 16 | Reclamo/Queja | null | No |
| 17 | Recursos Humanos | null | No |
| 18 | Proveedores | null | No |
| 19 | Otro | null | No |

---

## REFERIDORES
**Database:** formularios
**Purpose:** Marketing sources for call classification

| Column | Type | Description |
|--------|------|-------------|
| CVE_MKT | Integer (PK) | Marketing source ID |
| CLINICA | NVARCHAR(50) | Clinic name |
| DESC_MKT | NVARCHAR(200) | Source description |
| REVISION | NVARCHAR(2) | SI/NO |
| TROPICALIZACION | NVARCHAR(500) | Fuzzy search variations |
| MEDIO | NVARCHAR(50) | Channel: TV, RADIO, REDES, etc. |
| Referidores | Integer (bit) | Is referidor flag |
| Consulta_nombre | NVARCHAR(100) | Specialty name |

---

## HPCATMARKETING
**Database:** pruebas
**Purpose:** Marketing sources for appointments

| Column | Type | Description |
|--------|------|-------------|
| CVE_MKT | Integer (PK) | Marketing source ID |
| DESC_MKT | NVARCHAR(100) | Source description |
| ACTIVO | Integer (bit) | 1=Active |
| CVE_MKT_TIPO | Integer | Marketing type ID |

**Note:** HPCATMARKETING and REFERIDORES may have DIFFERENT CVE_MKT values!

---

## CATALOGO_CITA
**Database:** formularios
**Purpose:** Appointment type definitions

| Column | Type | Description |
|--------|------|-------------|
| ID | Integer (PK) | Catalog ID |
| Tipo_consulta | NVARCHAR(255) | Consultation type |
| Tipo_consulta_sihowin | Integer | FK to HPTIPO_CITA |
| Modalidad | NVARCHAR(50) | "Presencial" or "Online" |
| Estudios | Integer | 0=Sin, 1=Con, 3=N/A |
| Duracion | Integer | Duration in minutes |
| Costo_base | DECIMAL(10,2) | Base cost |
| Consulta_nombre | NVARCHAR(100) | Display name |

### Available Types:
| Consulta | Modalidad | Estudios | Duration |
|----------|-----------|----------|----------|
| Columna | Presencial | Sin | 40 min |
| Columna | Presencial | Con | 60 min |
| Columna | Online | Sin | 40 min |
| Columna | Online | Con | 60 min |
| Rodilla | Presencial | Sin | 40 min |
| Rodilla | Presencial | Con | 60 min |
| Ortopedia | Presencial | Sin | 30 min |
| Nutricion | Presencial | N/A | 30 min |

**Note:** Only Columna has Online modality.

---

## HPMEDICO
**Database:** pruebas
**Purpose:** Doctor registry

| Column | Type | Description |
|--------|------|-------------|
| CVE_MEDICO | Integer (PK) | Doctor ID |
| DESC_MEDICO | NVARCHAR(60) | Doctor name |
| STATUS | Integer (bit) | 1=Active |
| CVE_ESPEC | Integer | Specialty ID |
| TIEMPO_CITAS | Integer | Default appointment duration |

---

## HPHORMEDICOS
**Database:** pruebas
**Purpose:** Doctor schedules

| Column | Type | Description |
|--------|------|-------------|
| FOLIO_HORMED | Integer (PK) | Schedule ID |
| CVE_MEDICO | Integer | FK to HPMEDICO |
| DIA | Integer | Day of week (1=Mon, 7=Sun) |
| HORA_INICIO | Integer | Start time (HHMM format) |
| HORA_FIN | Integer | End time (HHMM format) |

---

## HPBLOQUEO_CITAS
**Database:** pruebas
**Purpose:** Blocked time slots

| Column | Type | Description |
|--------|------|-------------|
| ID_EVENTO | Integer (PK) | Block ID |
| CVE_MEDICO | Integer | Doctor ID |
| CVE_EQUIPO | Integer | Equipment ID |
| FECHA_INI | DateTime | Block start |
| FECHA_FIN | DateTime | Block end |
| MOTIVO | NVARCHAR(30) | Reason |
| STATUS | NVARCHAR(1) | A=Active |
