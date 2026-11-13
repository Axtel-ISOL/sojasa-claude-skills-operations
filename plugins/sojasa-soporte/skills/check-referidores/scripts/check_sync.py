"""
Check referidores sync between HPCATMARKETING and REFERIDORES tables.
Usage: python check_sync.py [site_id] [--all]
"""

from sqlalchemy import text
import sys
import os

# Add parent directory to path for imports
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(__file__))))))

from app.core.database import get_site_db_with_retry, get_site_formularios_db_with_retry


SITES = ['satelite', 'guadalajara', 'monterrey', 'puebla', 'mixcoac', 'queretaro']


def check_site_sync(site_id: str):
    """Check referidores sync for a single site."""

    print(f'\n{"="*70}')
    print(f'REFERIDORES SYNC CHECK: {site_id.upper()}')
    print(f'{"="*70}')

    results = {
        'hpcatmarketing_count': 0,
        'referidores_count': 0,
        'missing_in_referidores': [],
        'missing_in_hpcatmarketing': [],
        'fk_violations': 0,
        'description_mismatches': []
    }

    try:
        db_pruebas = next(get_site_db_with_retry(site_id))
        db_form = next(get_site_formularios_db_with_retry(site_id))

        # 1. Count entries
        mkt_count = db_pruebas.execute(
            text("SELECT COUNT(*) FROM HPCATMARKETING WHERE ACTIVO = 1")
        ).scalar()
        ref_count = db_form.execute(
            text("SELECT COUNT(*) FROM REFERIDORES")
        ).scalar()

        results['hpcatmarketing_count'] = mkt_count
        results['referidores_count'] = ref_count

        print(f'\nHPCATMARKETING entries: {mkt_count}')
        print(f'REFERIDORES entries: {ref_count}')

        # 2. Find missing in REFERIDORES
        # Get all CVE_MKT from HPCATMARKETING
        mkt_ids = db_pruebas.execute(
            text("SELECT CVE_MKT, DESC_MKT FROM HPCATMARKETING WHERE ACTIVO = 1")
        ).fetchall()

        # Get all CVE_MKT from REFERIDORES
        ref_ids = db_form.execute(
            text("SELECT CVE_MKT FROM REFERIDORES")
        ).fetchall()
        ref_id_set = {r[0] for r in ref_ids}

        missing_in_ref = [(m[0], m[1]) for m in mkt_ids if m[0] not in ref_id_set]
        results['missing_in_referidores'] = missing_in_ref

        if missing_in_ref:
            print(f'\nMissing in REFERIDORES: {len(missing_in_ref)}')
            for cve, desc in missing_in_ref[:10]:  # Show first 10
                print(f'  CVE_MKT={cve}: "{desc[:40]}"')
            if len(missing_in_ref) > 10:
                print(f'  ... and {len(missing_in_ref) - 10} more')
        else:
            print('\nMissing in REFERIDORES: 0')

        # 3. Find missing in HPCATMARKETING
        ref_all = db_form.execute(
            text("SELECT CVE_MKT, DESC_MKT FROM REFERIDORES")
        ).fetchall()
        mkt_id_set = {m[0] for m in mkt_ids}

        missing_in_mkt = [(r[0], r[1]) for r in ref_all if r[0] not in mkt_id_set]
        results['missing_in_hpcatmarketing'] = missing_in_mkt

        if missing_in_mkt:
            print(f'\nMissing in HPCATMARKETING: {len(missing_in_mkt)}')
            for cve, desc in missing_in_mkt[:10]:
                print(f'  CVE_MKT={cve}: "{desc[:40] if desc else "N/A"}"')
        else:
            print('\nMissing in HPCATMARKETING: 0')

        # 4. Check ENCUESTA FK violations
        fk_query = text('''
            SELECT COUNT(*)
            FROM ENCUESTA e
            WHERE e.cve_mkt IS NOT NULL
            AND e.cve_mkt NOT IN (SELECT CVE_MKT FROM REFERIDORES)
        ''')
        fk_violations = db_form.execute(fk_query).scalar()
        results['fk_violations'] = fk_violations
        print(f'\nENCUESTA FK violations: {fk_violations}')

        # 5. Check description mismatches (for entries in both)
        # This requires cross-database comparison, done in Python
        ref_dict = {r[0]: r[1] for r in ref_all}
        mkt_dict = {m[0]: m[1] for m in mkt_ids}

        common_ids = ref_id_set.intersection(mkt_id_set)
        mismatches = []
        for cve in common_ids:
            ref_desc = ref_dict.get(cve, '')
            mkt_desc = mkt_dict.get(cve, '')
            if ref_desc and mkt_desc and ref_desc.strip().upper() != mkt_desc.strip().upper():
                mismatches.append((cve, mkt_desc, ref_desc))

        results['description_mismatches'] = mismatches

        if mismatches:
            print(f'\nDescription mismatches: {len(mismatches)}')
            for cve, mkt_d, ref_d in mismatches[:5]:
                print(f'  CVE_MKT={cve}:')
                print(f'    HPCATMARKETING: "{mkt_d[:30]}"')
                print(f'    REFERIDORES:    "{ref_d[:30]}"')
        else:
            print('\nDescription mismatches: 0')

        # Summary
        total_issues = (len(missing_in_ref) + len(missing_in_mkt) +
                       fk_violations + len(mismatches))

        print(f'\n{"─"*40}')
        if total_issues == 0:
            print('SYNC STATUS: OK')
        else:
            print(f'SYNC STATUS: NEEDS ATTENTION ({total_issues} issues)')

        db_pruebas.close()
        db_form.close()

    except Exception as e:
        print(f'\nERROR: {str(e)[:100]}')
        import traceback
        traceback.print_exc()

    return results


def main():
    run_all = '--all' in sys.argv

    sites_to_run = SITES if run_all else []
    for arg in sys.argv[1:]:
        if arg in SITES:
            sites_to_run = [arg]
            break

    if not sites_to_run:
        sites_to_run = ['satelite']

    print(f'Checking sites: {", ".join(sites_to_run)}')

    all_results = {}
    for site in sites_to_run:
        all_results[site] = check_site_sync(site)

    # Overall summary
    if len(sites_to_run) > 1:
        print(f'\n{"="*70}')
        print('OVERALL SUMMARY')
        print(f'{"="*70}')

        total_missing_ref = sum(len(r['missing_in_referidores']) for r in all_results.values())
        total_missing_mkt = sum(len(r['missing_in_hpcatmarketing']) for r in all_results.values())
        total_fk = sum(r['fk_violations'] for r in all_results.values())

        print(f'Total missing in REFERIDORES: {total_missing_ref}')
        print(f'Total missing in HPCATMARKETING: {total_missing_mkt}')
        print(f'Total FK violations: {total_fk}')


if __name__ == "__main__":
    main()