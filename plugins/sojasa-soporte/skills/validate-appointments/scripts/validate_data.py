"""
Validation script for appointment and ENCUESTA data integrity.
Usage: python validate_data.py [site_id] [--all] [--test-only]
"""

from sqlalchemy import text
import sys
import os

# Add parent directory to path for imports
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(__file__))))))

from app.core.database import get_site_db_with_retry, get_site_formularios_db_with_retry


SITES = ['satelite', 'guadalajara', 'monterrey', 'puebla', 'mixcoac', 'queretaro']


def validate_site(site_id: str, test_only: bool = False):
    """Run all validations for a single site."""

    print(f'\n{"="*70}')
    print(f'VALIDATING: {site_id.upper()}')
    print(f'{"="*70}')

    results = {
        'total': 0,
        'orphan_encuestas': 0,
        'referidor_errors': 0,
        'type_mismatches': 0,
        'fk_violations': 0
    }

    try:
        db_form = next(get_site_formularios_db_with_retry(site_id))
        db_pruebas = next(get_site_db_with_retry(site_id))

        # Build filter for test data only
        test_filter = "AND e.comentarios LIKE '%[TEST]%'" if test_only else ""

        # 1. Get ENCUESTA records with category info
        enc_query = text(f'''
            SELECT e.id, e.telefono, e.categoria_id, e.cve_mkt, e.agendado,
                   c.categoria, c.tipo, c.requiere_referidor
            FROM ENCUESTA e
            LEFT JOIN CATEGORIAS_LLAMADAS c ON e.categoria_id = c.id
            WHERE e.agendado = 1
            {test_filter}
        ''')
        encuestas = db_form.execute(enc_query).fetchall()

        for enc in encuestas:
            results['total'] += 1
            enc_id, telefono, categoria_id, cve_mkt, agendado, categoria_name, tipo, requiere_ref = enc

            # 2. Check for matching appointment
            apt_query = text('''
                SELECT CVE_CITA, CVE_MKT, OBSERVACIONES
                FROM HPAGENDACITAS
                WHERE TEL_PAC LIKE :telefono
            ''')
            apt = db_pruebas.execute(apt_query, {'telefono': f'%{telefono}%'}).fetchone()

            if not apt:
                results['orphan_encuestas'] += 1
                print(f'  ORPHAN: {telefono} - ENCUESTA exists but no appointment')
                continue

            # 3. Check referidor compliance
            if requiere_ref == 1 and cve_mkt is None:
                results['referidor_errors'] += 1
                print(f'  REFERIDOR ERROR: {telefono} - Category {categoria_id} requires referidor')

            # 4. Check type consistency
            obs = apt[2].upper() if apt[2] else ''
            apt_tipo = None
            if 'COLUMNA' in obs:
                apt_tipo = 'Columna'
            elif 'RODILLA' in obs:
                apt_tipo = 'Rodilla'

            if tipo and apt_tipo and tipo != apt_tipo:
                results['type_mismatches'] += 1
                print(f'  TYPE MISMATCH: {telefono} - ENCUESTA={tipo}, Appointment={apt_tipo}')

        # 5. Check FK integrity for cve_mkt
        fk_query = text(f'''
            SELECT e.telefono, e.cve_mkt
            FROM ENCUESTA e
            WHERE e.cve_mkt IS NOT NULL
            AND e.cve_mkt NOT IN (SELECT CVE_MKT FROM REFERIDORES)
            {test_filter}
        ''')
        fk_violations = db_form.execute(fk_query).fetchall()
        results['fk_violations'] = len(fk_violations)

        for v in fk_violations:
            print(f'  FK VIOLATION: {v[0]} - cve_mkt {v[1]} not in REFERIDORES')

        db_form.close()
        db_pruebas.close()

    except Exception as e:
        print(f'  ERROR: {str(e)[:100]}')

    return results


def print_summary(all_results: dict):
    """Print validation summary."""

    print(f'\n{"="*70}')
    print('VALIDATION SUMMARY')
    print(f'{"="*70}')

    totals = {
        'total': 0,
        'orphan_encuestas': 0,
        'referidor_errors': 0,
        'type_mismatches': 0,
        'fk_violations': 0
    }

    for site, results in all_results.items():
        for key in totals:
            totals[key] += results.get(key, 0)

    print(f'Records validated: {totals["total"]}')
    print(f'Orphan ENCUESTA: {totals["orphan_encuestas"]}')
    print(f'Referidor errors: {totals["referidor_errors"]}')
    print(f'Type mismatches: {totals["type_mismatches"]}')
    print(f'FK violations: {totals["fk_violations"]}')

    total_errors = (totals['orphan_encuestas'] + totals['referidor_errors'] +
                   totals['type_mismatches'] + totals['fk_violations'])

    if total_errors == 0:
        print('\nALL VALIDATIONS PASSED!')
    else:
        print(f'\nTOTAL ISSUES: {total_errors}')


def main():
    test_only = '--test-only' in sys.argv
    run_all = '--all' in sys.argv

    # Get site from args
    sites_to_run = SITES if run_all else []
    for arg in sys.argv[1:]:
        if arg in SITES:
            sites_to_run = [arg]
            break

    if not sites_to_run:
        sites_to_run = ['satelite']  # Default

    print(f'Validating sites: {", ".join(sites_to_run)}')
    print(f'Test data only: {test_only}')

    all_results = {}
    for site in sites_to_run:
        all_results[site] = validate_site(site, test_only)

    print_summary(all_results)


if __name__ == "__main__":
    main()