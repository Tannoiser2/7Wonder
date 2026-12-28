# Espansione Leaders: 36 leader, 4 gilde, la meraviglia di Roma.
# Effetti dei leader (oltre a quelli del gioco base):
#   ["sconto", colore|"fasi"]     costruisce quelle carte (o le fasi) con una risorsa in meno
#   ["gratis_col", colore]       costruisce gratis quelle carte (Ramses: gilde)
#   ["capi_gratis"]              recluta i leader senza pagare (Mecenate)
#   ["banca"]                    una volta per turno compra una risorsa dalla banca per 1 moneta (Bilkis)
#   ["su_catena", n]             n monete per ogni costruzione gratuita con la catena (Vitruvio)
#   ["su_colore", colore, n]     n monete per ogni carta di quel colore costruita dopo (Senofonte)
#   ["su_commercio", n]          n monete per ogni vicino da cui compri in un turno (Hatshepsut)
#   ["su_vittoria", n]           n monete per ogni segnalino di vittoria (Nerone)
#   ["tomiri"]                   le sue sconfitte vanno a chi l'ha battuta
#   ["pv_set", "sci"|"rbv"|"sette", n]   n punti per serie (Aristotele, Giustiniano, Platone)
#   ["pv_monete", n]             1 punto ogni n monete (Mida)
#   ["copia_capo"]               copia un leader di un vicino (Gilda delle cortigiane)
#   cosa per pv_per: anche "vittorie" (segnalini di vittoria) e "bianco" (leader)
from dati_base import carta, meraviglia, CARTE

SL = 'j8I7R5t'
def capo(id, nome, en, costo, eff, cella):
    carta(id, nome, en, 0, 'bianco', str(costo), eff, img=(SL, 8, 6, cella))
    CARTE[id]['esp'] = 'leaders'

capo('l_vitruvio', 'Vitruvio', 'Vitruvius', 1, [['su_catena', 2]], 0)
capo('l_creso', 'Creso', 'Croesus', 1, [['monete', 6]], 1)
capo('l_leonida', 'Leonida', 'Leonidas', 2, [['sconto', 'rosso']], 2)
capo('l_imhotep', 'Imhotep', 'Imhotep', 3, [['sconto', 'fasi']], 4)
capo('l_platone', 'Platone', 'Plato', 4, [['pv_set', 'sette', 7]], 6)
capo('l_ipazia', 'Ipazia', 'Hypatia', 4, [['pv_per', 'verde', ['io'], 1]], 7)
capo('l_mecenate', 'Mecenate', 'Maecenas', 1, [['capi_gratis']], 8)
capo('l_hiram', 'Hiram', 'Hiram', 3, [['pv_per', 'viola', ['io'], 2]], 9)
capo('l_aristotele', 'Aristotele', 'Aristotle', 3, [['pv_set', 'sci', 3]], 10)
capo('l_bilkis', 'Bilkis', 'Bilkis', 4, [['banca']], 11)
capo('l_giustiniano', 'Giustiniano', 'Justinian', 3, [['pv_set', 'rbv', 3]], 12)
capo('l_tomiri', 'Tomiri', 'Tomyris', 4, [['tomiri']], 13)
capo('l_annibale', 'Annibale', 'Hannibal', 2, [['scudi', 1]], 16)
capo('l_mida', 'Mida', 'Midas', 3, [['pv_monete', 3]], 17)
capo('l_ramses', 'Ramses', 'Ramses', 5, [['gratis_col', 'viola']], 19)
capo('l_cesare', 'Cesare', 'Caesar', 5, [['scudi', 2]], 20)
capo('l_cleopatra', 'Cleopatra', 'Cleopatra', 4, [['pv', 5]], 21)
capo('l_salomone', 'Salomone', 'Solomon', 3, [['scarti']], 22)
capo('l_tolomeo', 'Tolomeo', 'Ptolemy', 5, [['sci', 'ta']], 23)
capo('l_pitagora', 'Pitagora', 'Pythagoras', 5, [['sci', 'in']], 24)
capo('l_hammurabi', 'Hammurabi', 'Hammurabi', 2, [['sconto', 'blu']], 26)
capo('l_fidia', 'Fidia', 'Phidias', 3, [['pv_per', 'marrone', ['io'], 1]], 27)
capo('l_amytis', 'Amytis', 'Amytis', 4, [['pv_per', 'fasi', ['io'], 2]], 28)
capo('l_prassitele', 'Prassitele', 'Praxiteles', 3, [['pv_per', 'grigio', ['io'], 2]], 29)
capo('l_hatshepsut', 'Hatshepsut', 'Hatshepsut', 2, [['su_commercio', 1]], 30)
capo('l_varrone', 'Varrone', 'Varro', 3, [['pv_per', 'giallo', ['io'], 1]], 31)
capo('l_alessandro', 'Alessandro', 'Alexander', 3, [['pv_per', 'vittorie', ['io'], 1]], 32)
capo('l_pericle', 'Pericle', 'Pericles', 6, [['pv_per', 'rosso', ['io'], 2]], 33)
capo('l_archimede', 'Archimede', 'Archimedes', 4, [['sconto', 'verde']], 34)
capo('l_nabucodonosor', 'Nabucodonosor', 'Nebuchadnezzar', 4, [['pv_per', 'blu', ['io'], 1]], 36)
capo('l_nefertiti', 'Nefertiti', 'Nefertiti', 3, [['pv', 4]], 37)
capo('l_zenobia', 'Zenobia', 'Zenobia', 2, [['pv', 3]], 38)
capo('l_euclide', 'Euclide', 'Euclid', 5, [['sci', 'co']], 39)
capo('l_senofonte', 'Senofonte', 'Xenophon', 2, [['su_colore', 'giallo', 2]], 40)
capo('l_saffo', 'Saffo', 'Sappho', 1, [['pv', 2]], 41)
capo('l_nerone', 'Nerone', 'Nero', 1, [['su_vittoria', 2]], 42)

SG = 'CaPvtXY'
NV = ['sx', 'dx']
for id, nome, en, costo, eff, cella in [
        ('g_architetti', 'Gilda degli architetti', 'Architects Guild', 'OOOCPL', [['pv_per', 'viola', NV, 3]], 13),
        ('g_cortigiane', 'Gilda delle cortigiane', 'Courtesans Guild', 'WCGL', [['copia_capo']], 14),
        ('g_giocatori', 'Gilda dei giocatori', 'Gamers Guild', 'SCWO', [['pv_monete', 3]], 15),
        ('g_diplomatici', 'Gilda dei diplomatici', 'Diplomats Guild', 'SWGP', [['pv_per', 'bianco', NV, 1]], 16)]:
    carta(id, nome, en, 3, 'viola', costo, eff, img=(SG, 5, 4, cella))
    CARTE[id]['esp'] = 'leaders'

# Roma: lato A i leader sono gratis; lato B costano 2 in meno a Roma e 1 in meno ai vicini
meraviglia('roma', 'Roma', 'Roma', '', ('sHqRqVs', 'qdRcDNv'),
    [['CWO', [['pv', 4]]], ['SSCL', [['pv', 6]]]],
    [['CW', [['monete', 5], ['pesca_capi', 4]]], ['LSC', [['pv', 3], ['recluta']]], ['PSS', [['pv', 3], ['recluta']]]], esp='leaders',
    base=[[['capi_gratis']], [['sconto_capi', 2], ['sconto_capi_vicini', 1]]])
