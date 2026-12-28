"""Wonder Pack: Grande Muraglia, Abu Simbel, Stonehenge, Manneken Pis."""
from dati_base import meraviglia, MERAVIGLIE

# La Grande Muraglia: le fasi si costruiscono in qualsiasi ordine
meraviglia('muraglia', 'La Grande Muraglia', 'The Great Wall', 'L', ('UbmvSS0', 'x6UEK87'),
    [['WW', [['monete', 8]]], ['PGC', [['sci', 'jolly']]], ['SSS', [['scudi', 2]]], ['OOO', [['scarti']]]],
    [['PW', [['monete', 8], ['monete_vicini', 2]]], ['OCC', [['maschera']]], ['PCW', [['diplomazia'], ['debito_altri', 2]]], ['SS', [['prod_manca']]]],
    esp='wonderpack')
MERAVIGLIE['muraglia']['ordine_libero'] = True
# Abu Simbel: si mummificano i leader (serve Leaders)
meraviglia('abusimbel', 'Abu Simbel', 'Abu Simbel', 'P', ('7HnGclu', 'Jgsz2oe'),
    [['SC', [['pv', 3]]], ['WO', [['pv', 5]]], ['SGLS', [['mummia']]]],
    [['LCC', [['mummia']]], ['GWW', [['mummia']]]], esp='wonderpack')
MERAVIGLIE['abusimbel']['serve'] = 'leaders'
# Stonehenge: la pietra vale punti
meraviglia('stonehenge', 'Stonehenge', 'Stonehenge', 'W', ('UUiOc5l', 'PrNyTWB'),
    [['OC', [['pv', 3]]], ['PCC', [['pv', 5]]], ['WWWL', [['pv_pietra', 2]]]],
    [['OOO', [['monete_pietra', 1], ['pv_pietra', 1]]], ['PCCC', [['pv_colore_carta']]]], esp='wonderpack')
# Manneken Pis: nessuna risorsa ma 4 monete in più; lato A copia le fasi dei vicini
meraviglia('manneken', 'Manneken Pis', 'Manneken Pis', '', ('u3Y0ogv', '8qdIj6L'),
    [['', [['copia_fase', 'sx', 0]]], ['', [['copia_fase', 'dx', 1]]], ['', [['copia_fase', 'sx', -1]]]],
    [['WSCOGLP', [['monete', 7], ['scudi', 1], ['pv', 7]]]], esp='wonderpack')
MERAVIGLIE['manneken']['extra'] = 4
