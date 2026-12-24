"""Prepara los ejemplos oficiales de FHIR R4 para probar el constructor.

Uso: python3 data-raw/ejemplos_r4.py [examples-json.zip] [salida.ndjson.gz] [--todos]
Fuente: https://hl7.org/fhir/R4/examples-json.zip (CC0)
Cada linea tiene los destinos y valores de un ejemplo y el JSON que debe
reconstruirse. Se quitan la narrativa (text) y las extensiones de primitivos (_campo),
que el constructor no admite. Sin --todos elige hasta dos ejemplos por recurso.
"""
import collections
import gzip
import json
import re
import sys
import urllib.request
import zipfile
from pathlib import Path

raiz = Path(__file__).resolve().parents[1]
url = 'https://hl7.org/fhir/R4/examples-json.zip'
args = [a for a in sys.argv[1:] if a != '--todos']
todos = '--todos' in sys.argv
archivo = Path(args[0] if args else '/tmp/fhirviews-r4-ejemplos.zip')
salida = Path(args[1]) if len(args) > 1 else raiz / 'tests/testthat/ejemplos-r4.ndjson.gz'
if not archivo.exists():
    urllib.request.urlretrieve(url, archivo)
esquema = json.loads((raiz / 'inst/schema/mapeo-r4.json').read_text(encoding='utf-8'))
MARCA = '\u0001'
# Ejemplos que incumplen la propia especificacion R4 y el constructor rechaza
rechazados = set((raiz / 'data-raw/ejemplos-r4-rechazados.txt').read_text().split())


def limpiar(o):
    if isinstance(o, dict):
        o = {k: limpiar(v) for k, v in o.items() if not k.startswith('_') and k != 'fhir_comments'}
        if 'resourceType' in o and isinstance(o.get('text'), dict) and 'div' in o['text']:
            del o['text']
        return {k: v for k, v in o.items() if v not in ({}, [], None)}
    if isinstance(o, list):
        return [x for x in map(limpiar, o) if x not in ({}, [], None)]
    return o


def aplanar(o, ruta, hojas):
    if isinstance(o, dict):
        for k, v in o.items():
            if not (k == 'resourceType' and not ruta):
                aplanar(v, ruta + ('.' if ruta else '') + k, hojas)
    elif isinstance(o, list):
        for i, v in enumerate(o):
            aplanar(v, f'{ruta}[{i}]', hojas)
    else:
        if isinstance(o, str) and o.startswith(MARCA):
            o = o[1:]
        elif isinstance(o, int) and not isinstance(o, bool) and abs(o) > 2147483647:
            o = str(o)
        hojas.append((ruta, o))


def compacto(o):
    texto = json.dumps(o, ensure_ascii=False, separators=(',', ':'))
    return re.sub(r'"\\u0001([^"]*)"', r'\1', texto)


por_tipo = collections.defaultdict(list)
with zipfile.ZipFile(archivo) as z:
    for nombre in sorted(z.namelist()):
        if not nombre.endswith('.json') or nombre in rechazados:
            continue
        try:
            d = json.loads(z.read(nombre), parse_float=lambda s: MARCA + s)
        except ValueError:
            continue
        if d.get('resourceType') not in esquema['recursos']:
            continue
        d = limpiar(d)
        hojas = []
        aplanar(d, '', hojas)
        if len(hojas) < 2 or 'id' not in d:
            continue
        j = compacto(d)
        por_tipo[d['resourceType']].append(dict(archivo=nombre, recurso=d['resourceType'],
            destinos=[h[0] for h in hojas], valores=[h[1] for h in hojas], json=j))
elegidos = []
for tipo, ejemplos in sorted(por_tipo.items()):
    if todos:
        elegidos += [e for e in ejemplos if len(e['destinos']) <= 1500][:25]
        continue
    # El mas completo de hasta 5 KB y, si lo hay, otro con recursos contained
    ejemplos.sort(key=lambda e: (len(e['json']) > 5000, abs(5000 - len(e['json']))))
    grupo = ejemplos[:1]
    if '"contained":' not in grupo[0]['json']:
        grupo += [e for e in ejemplos if '"contained":' in e['json'] and len(e['json']) <= 5000][:1]
    elegidos += grupo
with open(salida, 'wb') as f, gzip.GzipFile(fileobj=f, mode='wb', mtime=0, filename='') as g:
    for e in elegidos:
        g.write((json.dumps(e, ensure_ascii=False, separators=(',', ':')) + '\n').encode())
print(len(elegidos), 'ejemplos de', len(por_tipo), 'recursos;', salida.stat().st_size, 'bytes; sin ejemplo:',
      sorted(set(esquema['recursos']) - set(por_tipo)))
