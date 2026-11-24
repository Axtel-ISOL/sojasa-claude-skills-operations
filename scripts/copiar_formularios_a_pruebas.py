"""Copia la estructura de "formularios" a la base de pruebas de una sede, para que el sandbox no toque producción.

24/11/2026, sandbox de voz (plan 60+): la API del sandbox (app-zva-api-sojasa) usaba los formularios de producción.
Este script crea en la base de pruebas de la sede (pruebas / prueba / PRUEBA) las mismas tablas de formularios, con sus
llaves, índices, checks y valores por omisión, y copia SOLO los catálogos. Las tablas con datos de pacientes (ENCUESTA,
VIDEO_CONSULTA, whatsapp_confirmation_log) se crean vacías. Después se apunta <SEDE>_FORMULARIOS_DB del sandbox a esa base.

- La conexión a formularios es de solo lectura. Solo se escribe en una base cuyo nombre sea pruebas, prueba o PRUEBA.
- Si alguna tabla o restricción ya existe en la base de pruebas, se detiene sin escribir nada (usar --recrear para
  borrar y volver a crear las 11 tablas, por ejemplo para refrescar los catálogos).

Uso (túnel SQL abierto; credenciales en DBU / DBP, la contraseña tal como está en el secreto del Container App):
  python3 copiar_formularios_a_pruebas.py <sede> [--aplicar] [--recrear]
  Sin --aplicar solo muestra el plan (DDL y filas a copiar).
"""
import os
import sys
from urllib.parse import unquote

import pyodbc

SEDES = {"satelite": (1433, "pruebas"), "mixcoac": (1434, "pruebas"), "guadalajara": (1435, "prueba"),
         "monterrey": (1436, "pruebas"), "puebla": (1437, "PRUEBA"), "queretaro": (1438, "pruebas")}
BASES_DE_PRUEBAS = {"pruebas", "prueba", "PRUEBA"}
SIN_DATOS = {"ENCUESTA", "VIDEO_CONSULTA", "whatsapp_confirmation_log"}  # datos de pacientes: solo estructura


def conectar(puerto, base, solo_lectura):
    pwd = unquote(os.environ["DBP"]).replace("}", "}}")
    return pyodbc.connect("DRIVER={ODBC Driver 18 for SQL Server};SERVER=127.0.0.1,%d;DATABASE=%s;UID=%s;PWD={%s};"
                          "TrustServerCertificate=yes;Encrypt=yes" % (puerto, base, os.environ["DBU"], pwd),
                          timeout=20, readonly=solo_lectura, autocommit=False)


def q(nombre):
    return "[" + nombre.replace("]", "]]") + "]"


def tipo(t, largo, precision, escala, collation):
    if t in ("varchar", "char", "varbinary", "binary"):
        s = "%s(%s)" % (t, "max" if largo == -1 else largo)
    elif t in ("nvarchar", "nchar"):
        s = "%s(%s)" % (t, "max" if largo == -1 else largo // 2)
    elif t in ("decimal", "numeric"):
        s = "%s(%d,%d)" % (t, precision, escala)
    elif t in ("datetime2", "time", "datetimeoffset"):
        s = "%s(%d)" % (t, escala)
    else:
        s = t
    if collation and t in ("varchar", "char", "nvarchar", "nchar", "text", "ntext"):
        s += " COLLATE " + collation
    return s


def leer_estructura(c):
    tablas = [r[0] for r in c.execute("SELECT name FROM sys.tables WHERE is_ms_shipped=0 AND SCHEMA_NAME(schema_id)='dbo' ORDER BY name")]
    ddl_tablas, ddl_indices, ddl_fks, nombres_restricciones, identidad = {}, [], [], [], {}
    for t in tablas:
        cols = c.execute("""
            SELECT c.name, ty.name, c.max_length, c.precision, c.scale, c.is_nullable, c.collation_name,
                   CAST(ic.seed_value AS bigint), CAST(ic.increment_value AS bigint), dc.name, dc.definition
            FROM sys.columns c JOIN sys.types ty ON ty.user_type_id = c.user_type_id
            LEFT JOIN sys.identity_columns ic ON ic.object_id = c.object_id AND ic.column_id = c.column_id
            LEFT JOIN sys.default_constraints dc ON dc.parent_object_id = c.object_id AND dc.parent_column_id = c.column_id
            WHERE c.object_id = OBJECT_ID(?) ORDER BY c.column_id""", "dbo." + t).fetchall()
        partes = []
        for nom, ty, largo, prec, esc, nulo, coll, semilla, inc, dfn, dfdef in cols:
            s = "%s %s" % (q(nom), tipo(ty, largo, prec, esc, coll))
            if semilla is not None:
                s += " IDENTITY(%s,%s)" % (semilla, inc)
                identidad[t] = True
            s += " NULL" if nulo else " NOT NULL"
            if dfn:
                s += " CONSTRAINT %s DEFAULT %s" % (q(dfn), dfdef)
                nombres_restricciones.append(dfn)
            partes.append(s)
        for nom, defin in c.execute("SELECT name, definition FROM sys.check_constraints WHERE parent_object_id = OBJECT_ID(?)", "dbo." + t).fetchall():
            partes.append("CONSTRAINT %s CHECK %s" % (q(nom), defin))
            nombres_restricciones.append(nom)
        for idx_id, nom, unico, tipo_idx, es_pk, es_uq, filtro in c.execute("""
                SELECT index_id, name, is_unique, type_desc, is_primary_key, is_unique_constraint, filter_definition
                FROM sys.indexes WHERE object_id = OBJECT_ID(?) AND type > 0 ORDER BY index_id""", "dbo." + t).fetchall():
            cols_idx = c.execute("""
                SELECT c.name, ic.is_descending_key, ic.is_included_column FROM sys.index_columns ic
                JOIN sys.columns c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
                WHERE ic.object_id = OBJECT_ID(?) AND ic.index_id = ? ORDER BY ic.key_ordinal, ic.index_column_id""",
                                 "dbo." + t, idx_id).fetchall()
            llave = ", ".join(q(n) + (" DESC" if d else "") for n, d, inc in cols_idx if not inc)
            incluidas = [q(n) for n, d, inc in cols_idx if inc]
            clase = "CLUSTERED" if tipo_idx == "CLUSTERED" else "NONCLUSTERED"
            if es_pk or es_uq:
                partes.append("CONSTRAINT %s %s %s (%s)" % (q(nom), "PRIMARY KEY" if es_pk else "UNIQUE", clase, llave))
                nombres_restricciones.append(nom)
            else:
                s = "CREATE %sINDEX %s ON dbo.%s (%s)" % ("UNIQUE " if unico else "", q(nom), q(t), llave)
                s = s.replace("CREATE UNIQUE INDEX", "CREATE UNIQUE %s INDEX" % clase) if unico else s.replace("CREATE INDEX", "CREATE %s INDEX" % clase)
                if incluidas:
                    s += " INCLUDE (%s)" % ", ".join(incluidas)
                if filtro:
                    s += " WHERE " + filtro
                ddl_indices.append(s)
        ddl_tablas[t] = "CREATE TABLE dbo.%s (\n  %s\n)" % (q(t), ",\n  ".join(partes))
    for fk_id, nom, hija, padre, borrar, actualizar in c.execute("""
            SELECT object_id, name, OBJECT_NAME(parent_object_id), OBJECT_NAME(referenced_object_id),
                   delete_referential_action_desc, update_referential_action_desc FROM sys.foreign_keys""").fetchall():
        pares = c.execute("""
            SELECT pc.name, rc.name FROM sys.foreign_key_columns f
            JOIN sys.columns pc ON pc.object_id = f.parent_object_id AND pc.column_id = f.parent_column_id
            JOIN sys.columns rc ON rc.object_id = f.referenced_object_id AND rc.column_id = f.referenced_column_id
            WHERE f.constraint_object_id = ? ORDER BY f.constraint_column_id""", fk_id).fetchall()
        s = "ALTER TABLE dbo.%s ADD CONSTRAINT %s FOREIGN KEY (%s) REFERENCES dbo.%s (%s)" % (
            q(hija), q(nom), ", ".join(q(a) for a, b in pares), q(padre), ", ".join(q(b) for a, b in pares))
        if borrar != "NO_ACTION":
            s += " ON DELETE " + borrar.replace("_", " ")
        if actualizar != "NO_ACTION":
            s += " ON UPDATE " + actualizar.replace("_", " ")
        ddl_fks.append((hija, padre, s))
        nombres_restricciones.append(nom)
    return tablas, ddl_tablas, ddl_indices, ddl_fks, nombres_restricciones, identidad


def orden_por_dependencias(tablas, fks):
    padres = {t: {p for h, p, _ in fks if h == t and p != t} for t in tablas}
    orden = []
    while padres:
        listas = sorted(t for t, ps in padres.items() if not ps - set(orden))
        if not listas:
            raise SystemExit("ciclo de llaves foráneas: " + str(padres))
        orden += listas
        for t in listas:
            del padres[t]
    return orden


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    aplicar, recrear = "--aplicar" in sys.argv, "--recrear" in sys.argv
    if len(args) != 1 or args[0] not in SEDES:
        raise SystemExit(__doc__)
    sede = args[0]
    puerto, destino = SEDES[sede]
    assert destino in BASES_DE_PRUEBAS, destino

    origen = conectar(puerto, "formularios", solo_lectura=True)
    co = origen.cursor()
    tablas, ddl_tablas, ddl_indices, ddl_fks, restricciones, identidad = leer_estructura(co)
    orden = orden_por_dependencias(tablas, ddl_fks)

    dest = conectar(puerto, destino, solo_lectura=not aplicar)
    cd = dest.cursor()
    base_real = cd.execute("SELECT DB_NAME()").fetchone()[0]
    if base_real not in BASES_DE_PRUEBAS:
        raise SystemExit("ABORTO: la base destino es %r, no una base de pruebas" % base_real)
    existentes = {r[0].lower() for r in cd.execute("SELECT name FROM sys.objects WHERE SCHEMA_NAME(schema_id)='dbo'")}
    tablas_existentes = [t for t in tablas if t.lower() in existentes]
    choques = [n for n in restricciones if n.lower() in existentes]

    print("== %s: formularios -> %s (puerto %d)" % (sede, base_real, puerto))
    filas = {}
    for t in orden:
        n = co.execute("SELECT COUNT(*) FROM dbo.%s" % q(t)).fetchone()[0]
        filas[t] = 0 if t in SIN_DATOS else n
        print("  %-28s %s" % (t, "vacía (datos de pacientes; en producción %d filas)" % n if t in SIN_DATOS else "%d filas a copiar" % n))
    if tablas_existentes or choques:
        print("  ya existen en %s: tablas %s; restricciones %s" % (base_real, tablas_existentes, [n for n in choques if n not in tablas_existentes]))
        if not recrear:
            raise SystemExit("ABORTO: ya existen objetos con esos nombres; usar --recrear para borrarlos y crearlos de nuevo")
        if [n for n in choques if n.lower() not in {x.lower() for x in tablas}] and not tablas_existentes:
            raise SystemExit("ABORTO: hay restricciones con esos nombres en tablas que no son de formularios")
    if not aplicar:
        print("\n-- DDL (no se ejecutó nada; correr con --aplicar)")
        for t in orden:
            print(ddl_tablas[t] + ";")
        for s in ddl_indices:
            print(s + ";")
        for _, _, s in ddl_fks:
            print(s + ";")
        return

    try:
        if recrear:
            for h, p, s in ddl_fks:
                nom = s.split(" ADD CONSTRAINT ")[1].split(" ")[0]
                cd.execute("IF OBJECT_ID('dbo.%s') IS NOT NULL AND EXISTS (SELECT 1 FROM sys.foreign_keys WHERE name=%s) "
                           "ALTER TABLE dbo.%s DROP CONSTRAINT %s" % (h, "'" + nom.strip("[]") + "'", q(h), nom))
            for t in reversed(orden):
                cd.execute("IF OBJECT_ID('dbo.%s','U') IS NOT NULL DROP TABLE dbo.%s" % (t, q(t)))
        for t in orden:
            cd.execute(ddl_tablas[t])
        for s in ddl_indices:
            cd.execute(s)
        for _, _, s in ddl_fks:
            cd.execute(s)
        for t in orden:
            if t in SIN_DATOS:
                continue
            cols = [r[0] for r in co.execute("SELECT name FROM sys.columns WHERE object_id = OBJECT_ID(?) ORDER BY column_id", "dbo." + t)]
            datos = co.execute("SELECT %s FROM dbo.%s" % (", ".join(q(x) for x in cols), q(t))).fetchall()
            if not datos:
                continue
            if t in identidad:
                cd.execute("SET IDENTITY_INSERT dbo.%s ON" % q(t))
            cd.fast_executemany = True
            cd.executemany("INSERT INTO dbo.%s (%s) VALUES (%s)" % (q(t), ", ".join(q(x) for x in cols), ", ".join("?" * len(cols))),
                           [tuple(r) for r in datos])
            if t in identidad:
                cd.execute("SET IDENTITY_INSERT dbo.%s OFF" % q(t))
        dest.commit()
    except Exception:
        dest.rollback()
        raise
    for t in orden:
        n = cd.execute("SELECT COUNT(*) FROM dbo.%s" % q(t)).fetchone()[0]
        print("  %-28s %d filas en %s %s" % (t, n, base_real, "OK" if n == filas[t] else "<- DIFERENTE (esperaba %d)" % filas[t]))


if __name__ == "__main__":
    main()
