---
name: explain-appointment-flow
description: Explains the appointment booking system architecture, data flow from API to database, and relationships between HPAGENDACITAS, ENCUESTA, and REFERIDORES tables. Use when user asks "how does appointment booking work?", "explain the smart-booking endpoint", "what tables are involved in appointments?", "trace the appointment flow", or needs to understand the multi-site database architecture.
---

# Explain Appointment Flow

This skill helps you understand the appointment booking system in db_sojasa.

## System Architecture

The system uses a **multi-site architecture** with 6 clinics:
- satelite, guadalajara, monterrey, puebla, mixcoac, queretaro

Each site has **two databases**:
1. **pruebas** - Appointments, doctors, patients, marketing (HPAGENDACITAS, HPCATMARKETING)
2. **formularios** - Call classification, referidores, categories (ENCUESTA, REFERIDORES, CATEGORIAS_LLAMADAS)

## Data Flow: Smart Booking Endpoint

When a user calls `POST /appointments/smart-booking`:

```
1. API receives request
   └── SmartAppointmentCreate schema validates input
       ├── telefono, nombre, apellido_paterno, apellido_materno
       ├── consulta_nombre (Columna, Rodilla, etc.)
       ├── tiene_estudios (boolean)
       └── referidor_hubspot (marketing source)

2. Service layer processes
   └── alestra_service.create_smart_appointment()
       ├── Sanitize patient name fields (remove duplicate surnames)
       ├── Find available slot based on consulta_nombre + tiene_estudios
       ├── Match referidor_hubspot to CVE_MKT in HPCATMARKETING
       └── Calculate appointment duration (40min sin estudios, 60min con)

3. Database operations
   └── INSERT into HPAGENDACITAS (pruebas DB)
       ├── CVE_CITA auto-generates (IDENTITY column)
       ├── CVE_MKT links to marketing source
       └── Uses OUTPUT clause to get generated ID

4. ENCUESTA record created
   └── INSERT into ENCUESTA (formularios DB)
       ├── categoria_id links to CATEGORIAS_LLAMADAS
       ├── cve_mkt must exist in REFERIDORES (not HPCATMARKETING!)
       └── agendado = 1 (appointment was scheduled)

5. Notifications sent
   └── WhatsApp + Email confirmations
       └── Names are re-sanitized before sending
```

## Key Tables

### HPAGENDACITAS (pruebas DB)
Main appointments table. Key fields:
- `CVE_CITA` - Primary key (auto-increment IDENTITY)
- `CVE_MEDICO` - Doctor ID
- `CVE_EQUIPO` - Equipment/room ID (FK to HPEQUIPOS)
- `FEC_INI`, `FEC_FIN` - Appointment start/end times
- `DESC_PAC`, `APE_PAT_PAC`, `APE_MAT_PAC` - Patient name fields
- `TEL_PAC` - Patient phone
- `CVE_MKT` - Marketing source (FK to HPCATMARKETING)
- `OBSERVACIONES` - Notes (use [TEST] marker for test data)

### ENCUESTA (formularios DB)
Call/lead tracking table. Key fields:
- `id` - Primary key (auto-increment)
- `telefono` - Phone number
- `categoria_id` - FK to CATEGORIAS_LLAMADAS
- `cve_mkt` - FK to REFERIDORES (NOT HPCATMARKETING!)
- `clinica_id` - FK to CLINICAS
- `agendado` - 1 if appointment was scheduled, 0 if not

### REFERIDORES (formularios DB)
Marketing sources for call classification:
- `CVE_MKT` - Primary key
- `DESC_MKT` - Description (e.g., "FACEBOOK CLIENTES POTENCIALES")
- `CLINICA` - Clinic name
- `MEDIO` - Channel (TV, RADIO, REDES, etc.)

## Common Issues

### FK Constraint Error on ENCUESTA.cve_mkt
**Problem:** `fk_encuesta_cve_mkt` constraint fails when inserting ENCUESTA
**Cause:** Using CVE_MKT from HPCATMARKETING (pruebas) instead of REFERIDORES (formularios)
**Solution:** Query REFERIDORES table to get valid cve_mkt values

### IDENTITY_INSERT Error
**Problem:** "Cannot insert explicit value for identity column"
**Cause:** Trying to specify CVE_CITA value on insert
**Solution:** Omit CVE_CITA from INSERT, use OUTPUT clause to get generated value

### CVE_EQUIPO FK Error
**Problem:** `FK_HPAGENDACITAS_HPEQUIPOS` constraint fails
**Cause:** Using CVE_EQUIPO = 0 or invalid value
**Solution:** Query HPEQUIPOS for valid CVE_EQUIPO before insert

## Reference Files

For detailed table schemas, see [references/schema-reference.md](references/schema-reference.md).

> **Nota Sojasa (Martin):** documentación de referencia; para consultar producción usa `sojasa-prod-audit` (`scripts/prod_db.py`), solo lectura.
