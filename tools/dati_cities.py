"""Espansione Cities: 27 carte nere, 3 gilde, 6 leader (con Leaders), Petra e Bisanzio.
Effetti nuovi:
  ["debito_altri", n]          tutti gli altri pagano n monete o prendono debiti
  ["debito_per", cosa, n]      tutti gli altri pagano n monete per ogni loro vittoria/fase
  ["diplomazia"]               al prossimo conflitto non partecipi
  ["maschera"]                 copia un simbolo di una carta verde di un vicino
  ["prod_doppia"]              una risorsa fra quelle che già produci (carte marroni e grigie, plancia)
  ["prod_manca"]               una risorsa fra quelle che non produci
  ["molo", lato]               1 moneta in meno sulla prima risorsa comprata ogni turno da quel vicino
  ["fasi_senza_risorse"]       le fasi della meraviglia non costano risorse
  ["monete_vicini", n]         anche i vicini ricevono n monete
  ["bonus_banca", n]           ogni volta che prendi monete dalla banca, n in più (una volta per turno)
  ["nera_gratis"]              una carta nera gratis per era
  ["semiramide"]               le prossime sconfitte contano come scudi
"""
from dati_base import carta, meraviglia, CARTE
NV = ['sx', 'dx']
IO = ['io']
N1, N2, N3 = 'mnILs0f', 'YyTPFdH', 'C7aKmAR'
def nera(id, nome, en, era, costo, eff, cella):
    carta(id, nome, en, era, 'nero', costo, eff, img=({1: N1, 2: N2, 3: N3}[era], 5, 2, cella))
    CARTE[id]['esp'] = 'cities'
# --- Era I
nera('magazzino_segreto', 'Magazzino segreto', 'Secret Warehouse', 1, '2', [['prod_doppia']], 0)
nera('molo_est', 'Molo clandestino est', 'Clandestine Dock East', 1, '1', [['molo', 'dx']], 1)
nera('milizia', 'Milizia', 'Militia', 1, '3', [['scudi', 2]], 2)
nera('bisca', 'Bisca', 'Gambling Den', 1, '', [['monete', 6], ['monete_vicini', 1]], 3)
nera('molo_ovest', 'Molo clandestino ovest', 'Clandestine Dock West', 1, '1', [['molo', 'sx']], 4)
nera('piccionaia', 'Piccionaia', 'Pigeon Loft', 1, '1O', [['maschera']], 5)
nera('residenza', 'Residenza', 'Residence', 1, 'C', [['pv', 1], ['diplomazia']], 6)
nera('porte_citta', 'Porte della città', 'Gates of the City', 1, '1W', [['pv', 4]], 7)
nera('nascondiglio', 'Nascondiglio', 'Hideout', 1, '', [['pv', 2], ['debito_altri', 1]], 8)
# --- Era II
nera('mercato_nero', 'Mercato nero', 'Black Market', 2, 'OL', [['prod_manca']], 0)
nera('studio_architetti', 'Studio di architetti', 'Architect Cabinet', 2, '1P', [['pv', 2], ['fasi_senza_risorse']], 1)
nera('rete_spie', 'Rete di spie', 'Spy Ring', 2, '2SC', [['maschera']], 2)
nera('covo', 'Covo', 'Lair', 2, 'WG', [['pv', 3], ['debito_altri', 2]], 3)
nera('sepolcro', 'Sepolcro', 'Sepulcher', 2, 'SGL', [['pv', 4], ['debito_per', 'vittorie', 1]], 4)
nera('casa_gioco', 'Casa da gioco', 'Gambling House', 2, '1', [['monete', 9], ['monete_vicini', 2]], 5)
nera('tabularium', 'Tabularium', 'Tabularium', 2, '2OWL', [['pv', 6]], 6)
nera('mercenari', 'Mercenari', 'Mercenaries', 2, '4P', [['scudi', 3]], 7)
nera('consolato', 'Consolato', 'Consulate', 2, 'CP', [['pv', 2], ['diplomazia']], 8)
# --- Era III
nera('societa_segreta', 'Società segreta', 'Secret Society', 3, 'SP', [['monete_per', 'nero', IO, 1], ['pv_per', 'nero', IO, 1]], 0)
nera('mercato_schiavi', 'Mercato degli schiavi', 'Slave Market', 3, 'OOWW', [['monete_per', 'vittorie', IO, 1], ['pv_per', 'vittorie', IO, 1]], 1)
nera('confraternita', 'Confraternita', 'Brotherhood', 3, 'WWOL', [['pv', 4], ['debito_altri', 3]], 2)
nera('ambasciata', 'Ambasciata', 'Embassy', 3, 'SLP', [['pv', 3], ['diplomazia']], 3)
nera('cenotafio', 'Cenotafio', 'Cenotaph', 3, 'CCSLG', [['pv', 5], ['debito_per', 'vittorie', 1]], 4)
nera('unione_costruttori', 'Unione dei costruttori', "Builders' Union", 3, 'CWPG', [['pv', 4], ['debito_per', 'fasi', 1]], 5)
nera('camera_tortura', 'Camera della tortura', 'Torture Chamber', 3, '3OOG', [['maschera']], 6)
nera('campidoglio', 'Campidoglio', 'Capitol', 3, '2CCSSGP', [['pv', 8]], 7)
nera('contingente', 'Contingente', 'Contingent', 3, '5L', [['scudi', 5]], 8)
# --- Gilde
for id, nome, en, costo, eff, cella in [
        ('g_ombre', 'Gilda delle ombre', 'Guild of Shadows', 'SSWP', [['pv_per', 'nero', NV, 1]], 10),
        ('g_prefiche', 'Gilda delle prefiche', 'Mourners Guild', 'CCWGL', [['pv_per', 'vittorie', NV, 1]], 11),
        ('g_falsari', 'Gilda dei falsari', 'Counterfeiters Guild', 'OOOGL', [['pv', 5], ['debito_altri', 3]], 12)]:
    carta(id, nome, en, 3, 'viola', costo, eff, img=('CaPvtXY', 5, 4, cella))
    CARTE[id]['esp'] = 'cities'
# --- Leader (servono Leaders e Cities)
for id, nome, en, costo, eff, cella in [
        ('l_berenice', 'Berenice', 'Berenice', 2, [['bonus_banca', 1]], 5),
        ('l_semiramide', 'Semiramide', 'Semiramis', 2, [['semiramide']], 3),
        ('l_caligola', 'Caligola', 'Caligula', 3, [['nera_gratis']], 14),
        ('l_aspasia', 'Aspasia', 'Aspasia', 3, [['pv', 2], ['diplomazia']], 35),
        ('l_diocleziano', 'Diocleziano', 'Diocletian', 2, [['su_colore', 'nero', 2]], 25),
        ('l_dario', 'Dario', 'Darius', 4, [['pv_per', 'nero', IO, 1]], 18)]:
    carta(id, nome, en, 0, 'bianco', str(costo), eff, img=('j8I7R5t', 8, 6, cella))
    CARTE[id]['esp'] = 'cities'
    CARTE[id]['serve'] = 'leaders'
# --- Meraviglie (le fasi con monete: "m" nel costo, es. '7' = 7 monete)
meraviglia('petra', 'Petra', 'Petra', 'C', ('QmZgtsY', 'twspljW'),
    [['WS', [['pv', 3]]], ['7', [['pv', 7]]], ['PWSS', [['pv', 7]]]],
    [['CCOO', [['pv', 3], ['debito_altri', 2]]], ['14', [['pv', 14]]]], esp='cities')
meraviglia('bisanzio', 'Bisanzio', 'Byzantium', 'S', ('jtvFNqh', 'urCyI4P'),
    [['OC', [['pv', 3]]], ['PWW', [['pv', 2], ['diplomazia']]], ['GLCC', [['pv', 7]]]],
    [['GPOW', [['pv', 3], ['diplomazia']]], ['CLO', [['pv', 4], ['diplomazia']]]], esp='cities')
