# Call Categories Reference

## Complete Category List

| ID | categoria | tipo | requiere_referidor | descripcion |
|----|-----------|------|-------------------|-------------|
| 1 | Paciente nuevo | Columna | 1 (Yes) | Paciente nuevo de columna sin estudios previos. Requiere identificar fuente de marketing. |
| 2 | Paciente nuevo con estudios | Columna | 1 (Yes) | Paciente nuevo de columna que ya tiene estudios (resonancia, radiografías). Requiere identificar fuente de marketing. |
| 3 | Paciente nuevo | Rodilla | 1 (Yes) | Paciente nuevo de rodilla sin estudios previos. Requiere identificar fuente de marketing. |
| 4 | Paciente nuevo con estudios | Rodilla | 1 (Yes) | Paciente nuevo de rodilla que ya tiene estudios. Requiere identificar fuente de marketing. |
| 5 | Reagenda | Columna | 0 (No) | Paciente existente que reagenda su cita de columna. No requiere referidor porque ya fue registrado previamente. |
| 6 | Seguimiento | Columna | 0 (No) | Paciente de columna en seguimiento post-consulta o post-cirugía. |
| 7 | Seguimiento | Rodilla | 0 (No) | Paciente de rodilla en seguimiento post-consulta o post-cirugía. |
| 8 | Información general | NULL | 0 (No) | Llamadas pidiendo información general sobre la clínica, servicios, ubicación, horarios. |
| 9 | Cancelación | NULL | 0 (No) | Paciente que llama para cancelar su cita programada. |
| 10 | Consulta de precios | NULL | 0 (No) | Llamadas pidiendo información de costos de consultas o procedimientos. |
| 11 | Paciente existente | NULL | 0 (No) | Paciente que ya está en el sistema y llama por temas administrativos. |
| 12 | Llamada perdida | NULL | 0 (No) | Llamada que se cortó o no se pudo atender. |
| 13 | Número equivocado | NULL | 0 (No) | Persona que marcó por error a la clínica. |
| 14 | Referido médico | NULL | 1 (Yes) | Paciente referido por otro médico. Importante rastrear la fuente del referido. |
| 15 | Emergencia | NULL | 0 (No) | Situación de emergencia que requiere atención inmediata. |
| 16 | Reclamo/Queja | NULL | 0 (No) | Paciente con queja o reclamo sobre servicio. |
| 17 | Recursos Humanos | NULL | 0 (No) | Llamadas relacionadas con empleo o asuntos de personal. |
| 18 | Proveedores | NULL | 0 (No) | Llamadas de proveedores o vendedores. |
| 19 | Otro | NULL | 0 (No) | Cualquier otra llamada que no encaje en las categorías anteriores. |

## Category Groups

### Marketing-Trackable (requiere_referidor = 1)
These categories represent potential new revenue and require marketing attribution:
- **IDs 1-4**: New patients (by specialty and study status)
- **ID 14**: Medical referrals

### Specialty-Specific (tipo NOT NULL)
These categories are linked to a body part specialty:
- **Columna**: IDs 1, 2, 5, 6
- **Rodilla**: IDs 3, 4, 7

### Administrative (tipo = NULL, requiere_referidor = 0)
General operational categories:
- **IDs 8-13, 15-19**: Various administrative call types

## Usage Examples

### New Patient Booking (Columna, with studies)
```python
encuesta = {
    "telefono": "5512345678",
    "categoria_id": 2,  # Paciente nuevo con estudios - Columna
    "cve_mkt": 15,      # Required! e.g., Facebook
    "agendado": 1
}
```

### Follow-up Call (Rodilla)
```python
encuesta = {
    "telefono": "5512345678",
    "categoria_id": 7,  # Seguimiento - Rodilla
    "cve_mkt": None,    # Not required
    "agendado": 1
}
```

### Price Inquiry (No appointment)
```python
encuesta = {
    "telefono": "5598765432",
    "categoria_id": 10,  # Consulta de precios
    "cve_mkt": None,
    "agendado": 0  # No appointment scheduled
}
```

## SQL to Query Categories

```sql
-- Get all categories
SELECT id, categoria, tipo, requiere_referidor
FROM CATEGORIAS_LLAMADAS
ORDER BY id;

-- Get categories requiring referidor
SELECT id, categoria
FROM CATEGORIAS_LLAMADAS
WHERE requiere_referidor = 1;

-- Get Columna categories
SELECT id, categoria
FROM CATEGORIAS_LLAMADAS
WHERE tipo = 'Columna';
```