#!/usr/bin/env python3
"""Scrive assets/dati/carte.json (carte e meraviglie) dai dati in Python."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dati_base as D
import dati_leaders
import dati_wonderpack
import dati_cities
import dati_armada
import re
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
carte = {}
for id, c in D.CARTE.items():
    costo = c['costo']
    mm = re.match(r'^(\d*)(.*)$', costo)
    monete = int(mm.group(1)) if mm.group(1) else 0
    ris = mm.group(2)
    carte[id] = {'nome': c['nome'], 'en': c['en'], 'era': c['era'], 'col': c['col'], 'm': monete, 'r': ris, 'eff': c['eff'], 'da': c['da'], 'gioc': c['gioc'], 'esp': c.get('esp', 'base')}
    if 'serve' in c: carte[id]['serve'] = c['serve']
mer = {}
for id, w in D.MERAVIGLIE.items():
    mer[id] = {'nome': w['nome'], 'en': w['en'], 'ris': w['risorsa'], 'esp': w['esp'], 'base': w['base'],
               'lati': [[({'r': '', 'm': int(f[0]), 'eff': f[1]} if f[0].isdigit() else {'r': f[0], 'eff': f[1]}) for f in lato] for lato in w['lati']]}
    for k in ('ordine_libero', 'serve', 'extra'):
        if k in w: mer[id][k] = w[k]
json.dump({'carte': carte, 'meraviglie': mer}, open(R + '/assets/dati/carte.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
print(len(carte), 'carte,', len(mer), 'meraviglie')
