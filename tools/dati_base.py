# Dati del gioco base di 7 Wonders (prima edizione): carte, copie per numero di giocatori, meraviglie.
# Effetti (liste):
#   ["prod", "W"] / ["prod", "W/C"]          produce una risorsa (o una a scelta); le carte marroni e grigie si possono vendere ai vicini
#   ["pv", n]                                   punti vittoria
#   ["scudi", n]                                forza militare
#   ["sci", "co"|"in"|"ta"|"jolly"]             simbolo scientifico (compasso, ingranaggio, tavoletta, a scelta)
#   ["comm", "grezze"|"lavorate", "sx"|"dx"|"sd"]   le risorse dei vicini costano 1 moneta
#   ["monete", n]
#   ["monete_per", cosa, chi, n]                monete subito per ogni carta/fase (chi: lista fra "sx","io","dx")
#   ["pv_per", cosa, chi, n]                    punti a fine partita
#   cosa: colore ("marrone","grigio","blu","giallo","rosso","verde","viola","nero","bianco"), "fasi", "sconfitte"
# Risorse: W legno, S pietra, C argilla, O minerale, G vetro, L tessuto, P papiro.

GRANDI = 'MKk4syW lrHbyZj sNOsuTa'.split()

CARTE = {}
def carta(id, nome, en, era, col, costo, eff, da=(), img=None, gioc=()):
    CARTE[id] = dict(id=id, nome=nome, en=en, era=era, col=col, costo=costo, eff=eff, da=list(da), img=img, gioc=list(gioc))

S1, S2, S3, SG = 'A3jJBGn', 'oeJcoUZ', '0b9ZUdz', 'CaPvtXY'
# --- Era I
carta('deposito', 'Deposito di legname', 'Lumber Yard', 1, 'marrone', '', [['prod', 'W']], img=(S1, 10, 5, 34), gioc=[3, 4])
carta('cavapietra', 'Cava di pietra', 'Stone Pit', 1, 'marrone', '', [['prod', 'S']], img=(S1, 10, 5, 29), gioc=[3, 5])
carta('pozza', "Pozza d'argilla", 'Clay Pool', 1, 'marrone', '', [['prod', 'C']], img=(S1, 10, 5, 0), gioc=[3, 5])
carta('filone', 'Filone', 'Ore Vein', 1, 'marrone', '', [['prod', 'O']], img=(S1, 10, 5, 23), gioc=[3, 4])
carta('piantagione', 'Piantagione', 'Tree Farm', 1, 'marrone', '1', [['prod', 'W/C']], img=(S1, 10, 5, 38), gioc=[6])
carta('scavo', 'Scavo', 'Excavation', 1, 'marrone', '1', [['prod', 'S/C']], img=(S1, 10, 5, 5), gioc=[4])
carta('fossa', "Fossa d'argilla", 'Clay Pit', 1, 'marrone', '1', [['prod', 'C/O']], img=(S1, 10, 5, 12), gioc=[3])
carta('legnaia', 'Legnaia', 'Timber Yard', 1, 'marrone', '1', [['prod', 'S/W']], img=(S1, 10, 5, 25), gioc=[3])
carta('grotta', 'Grotta nel bosco', 'Forest Cave', 1, 'marrone', '1', [['prod', 'W/O']], img=(S1, 10, 5, 3), gioc=[5])
carta('miniera', 'Miniera', 'Mine', 1, 'marrone', '1', [['prod', 'S/O']], img=(S1, 10, 5, 36), gioc=[6])
carta('telaio', 'Telaio', 'Loom', 1, 'grigio', '', [['prod', 'L']], img=(S1, 10, 5, 18), gioc=[3, 6])
carta('vetreria', 'Vetreria', 'Glassworks', 1, 'grigio', '', [['prod', 'G']], img=(S1, 10, 5, 16), gioc=[3, 6])
carta('torchio', 'Torchio', 'Press', 1, 'grigio', '', [['prod', 'P']], img=(S1, 10, 5, 17), gioc=[3, 6])
carta('pegni', 'Banco dei pegni', 'Pawnshop', 1, 'blu', '', [['pv', 3]], img=(S1, 10, 5, 13), gioc=[4, 7])
carta('terme', 'Terme', 'Baths', 1, 'blu', 'S', [['pv', 3]], img=(S1, 10, 5, 21), gioc=[3, 7])
carta('altare', 'Altare', 'Altar', 1, 'blu', '', [['pv', 2]], img=(S1, 10, 5, 28), gioc=[3, 5])
carta('teatro', 'Teatro', 'Theater', 1, 'blu', '', [['pv', 2]], img=(S1, 10, 5, 11), gioc=[3, 6])
carta('taverna', 'Taverna', 'Tavern', 1, 'giallo', '', [['monete', 5]], img=(S1, 10, 5, 10), gioc=[4, 5, 7])
carta('emporio_est', 'Emporio orientale', 'East Trading Post', 1, 'giallo', '', [['comm', 'grezze', 'dx']], img=(S1, 10, 5, 7), gioc=[3, 7])
carta('emporio_ovest', 'Emporio occidentale', 'West Trading Post', 1, 'giallo', '', [['comm', 'grezze', 'sx']], img=(S1, 10, 5, 6), gioc=[3, 7])
carta('mercato', 'Mercato', 'Marketplace', 1, 'giallo', '', [['comm', 'lavorate', 'sd']], img=(S1, 10, 5, 20), gioc=[3, 6])
carta('palizzata', 'Palizzata', 'Stockade', 1, 'rosso', 'W', [['scudi', 1]], img=(S1, 10, 5, 31), gioc=[3, 7])
carta('caserma', 'Caserma', 'Barracks', 1, 'rosso', 'O', [['scudi', 1]], img=(S1, 10, 5, 24), gioc=[3, 5])
carta('torre', 'Torre di guardia', 'Guard Tower', 1, 'rosso', 'C', [['scudi', 1]], img=(S1, 10, 5, 1), gioc=[3, 4])
carta('speziale', 'Speziale', 'Apothecary', 1, 'verde', 'L', [['sci', 'co']], img=(S1, 10, 5, 9), gioc=[3, 5])
carta('officina', 'Officina', 'Workshop', 1, 'verde', 'G', [['sci', 'in']], img=(S1, 10, 5, 27), gioc=[3, 7])
carta('scrittoio', 'Scrittoio', 'Scriptorium', 1, 'verde', 'P', [['sci', 'ta']], img=(S1, 10, 5, 19), gioc=[3, 4])
# --- Era II
carta('segheria', 'Segheria', 'Sawmill', 2, 'marrone', '1', [['prod', 'W'], ['prod', 'W']], img=(S2, 10, 5, 48), gioc=[3, 4])
carta('cava', 'Cava', 'Quarry', 2, 'marrone', '1', [['prod', 'S'], ['prod', 'S']], img=(S2, 10, 5, 21), gioc=[3, 4])
carta('fornace', 'Fornace', 'Brickyard', 2, 'marrone', '1', [['prod', 'C'], ['prod', 'C']], img=(S2, 10, 5, 6), gioc=[3, 4])
carta('fonderia', 'Fonderia', 'Foundry', 2, 'marrone', '1', [['prod', 'O'], ['prod', 'O']], img=(S2, 10, 5, 24), gioc=[3, 4])
carta('telaio2', 'Telaio', 'Loom', 2, 'grigio', '', [['prod', 'L']], img=(S2, 10, 5, 47), gioc=[3, 5])
carta('vetreria2', 'Vetreria', 'Glassworks', 2, 'grigio', '', [['prod', 'G']], img=(S2, 10, 5, 7), gioc=[3, 5])
carta('torchio2', 'Torchio', 'Press', 2, 'grigio', '', [['prod', 'P']], img=(S2, 10, 5, 8), gioc=[3, 5])
carta('acquedotto', 'Acquedotto', 'Aqueduct', 2, 'blu', 'SSS', [['pv', 5]], da=['terme'], img=(S2, 10, 5, 13), gioc=[3, 7])
carta('tempio', 'Tempio', 'Temple', 2, 'blu', 'WCG', [['pv', 3]], da=['altare'], img=(S2, 10, 5, 45), gioc=[3, 6])
carta('statua', 'Statua', 'Statue', 2, 'blu', 'WOO', [['pv', 4]], da=['teatro'], img=(S2, 10, 5, 2), gioc=[3, 7])
carta('tribunale', 'Tribunale', 'Courthouse', 2, 'blu', 'CCL', [['pv', 4]], da=['scrittoio'], img=(S2, 10, 5, 44), gioc=[3, 5])
carta('foro', 'Foro', 'Forum', 2, 'giallo', 'CC', [['prod', 'G/L/P', 'no']], da=['emporio_est', 'emporio_ovest'], img=(S2, 10, 5, 3), gioc=[3, 6, 7])
carta('caravanserraglio', 'Caravanserraglio', 'Caravansery', 2, 'giallo', 'WW', [['prod', 'W/S/O/C', 'no']], da=['mercato'], img=(S2, 10, 5, 23), gioc=[3, 5, 6])
carta('vigneto', 'Vigneto', 'Vineyard', 2, 'giallo', '', [['monete_per', 'marrone', ['sx', 'io', 'dx'], 1]], img=(S2, 10, 5, 0), gioc=[3, 6])
carta('bazar', 'Bazar', 'Bazar', 2, 'giallo', '', [['monete_per', 'grigio', ['sx', 'io', 'dx'], 2]], img=(S2, 10, 5, 46), gioc=[4, 7])
carta('mura', 'Mura', 'Walls', 2, 'rosso', 'SSS', [['scudi', 2]], img=(S2, 10, 5, 18), gioc=[3, 7])
carta('addestramento', "Campo d'addestramento", 'Training Ground', 2, 'rosso', 'WOO', [['scudi', 2]], img=(S2, 10, 5, 22), gioc=[4, 6, 7])
carta('scuderie', 'Scuderie', 'Stables', 2, 'rosso', 'WCO', [['scudi', 2]], da=['speziale'], img=(S2, 10, 5, 10), gioc=[3, 5])
carta('poligono', 'Poligono di tiro', 'Archery Range', 2, 'rosso', 'WWO', [['scudi', 2]], da=['officina'], img=(S2, 10, 5, 14), gioc=[3, 6])
carta('dispensario', 'Dispensario', 'Dispensary', 2, 'verde', 'OOG', [['sci', 'co']], da=['speziale'], img=(S2, 10, 5, 16), gioc=[3, 4])
carta('laboratorio', 'Laboratorio', 'Laboratory', 2, 'verde', 'CCP', [['sci', 'in']], da=['officina'], img=(S2, 10, 5, 43), gioc=[3, 5])
carta('biblioteca', 'Biblioteca', 'Library', 2, 'verde', 'SSL', [['sci', 'ta']], da=['scrittoio'], img=(S2, 10, 5, 12), gioc=[3, 6])
carta('scuola', 'Scuola', 'School', 2, 'verde', 'WP', [['sci', 'ta']], img=(S2, 10, 5, 11), gioc=[3, 7])
# --- Era III
carta('pantheon', 'Pantheon', 'Pantheon', 3, 'blu', 'CCOGPL', [['pv', 7]], da=['tempio'], img=(S3, 7, 6, 16), gioc=[3, 6])
carta('giardini', 'Giardini', 'Gardens', 3, 'blu', 'CCW', [['pv', 5]], da=['statua'], img=(S3, 7, 6, 18), gioc=[3, 4])
carta('municipio', 'Municipio', 'Town Hall', 3, 'blu', 'SSOG', [['pv', 6]], img=(S3, 7, 6, 21), gioc=[3, 5, 6])
carta('palazzo', 'Palazzo', 'Palace', 3, 'blu', 'WSOCGPL', [['pv', 8]], img=(S3, 7, 6, 7), gioc=[3, 7])
carta('senato', 'Senato', 'Senate', 3, 'blu', 'WWSO', [['pv', 6]], da=['biblioteca'], img=(S3, 7, 6, 0), gioc=[3, 5])
carta('porto', 'Porto', 'Haven', 3, 'giallo', 'WOL', [['monete_per', 'marrone', ['io'], 1], ['pv_per', 'marrone', ['io'], 1]], da=['foro'], img=(S3, 7, 6, 12), gioc=[3, 4])
carta('faro', 'Faro', 'Lighthouse', 3, 'giallo', 'SG', [['monete_per', 'giallo', ['io'], 1], ['pv_per', 'giallo', ['io'], 1]], da=['caravanserraglio'], img=(S3, 7, 6, 17), gioc=[3, 6])
carta('camera', 'Camera di commercio', 'Chamber of Commerce', 3, 'giallo', 'CCP', [['monete_per', 'grigio', ['io'], 2], ['pv_per', 'grigio', ['io'], 2]], img=(S3, 7, 6, 8), gioc=[4, 6])
carta('arena', 'Arena', 'Arena', 3, 'giallo', 'SSO', [['monete_per', 'fasi', ['io'], 3], ['pv_per', 'fasi', ['io'], 1]], da=['dispensario'], img=(S3, 7, 6, 25), gioc=[3, 5, 7])
carta('fortificazioni', 'Fortificazioni', 'Fortifications', 3, 'rosso', 'OOOS', [['scudi', 3]], da=['mura'], img=(S3, 7, 6, 20), gioc=[3, 7])
carta('circo', 'Circo', 'Circus', 3, 'rosso', 'SSSO', [['scudi', 3]], da=['addestramento'], img=(S3, 7, 6, 14), gioc=[4, 5, 6])
carta('arsenale', 'Arsenale', 'Arsenal', 3, 'rosso', 'WWOL', [['scudi', 3]], img=(S3, 7, 6, 9), gioc=[3, 4, 7])
carta('assedio', "Officina d'assedio", 'Siege Workshop', 3, 'rosso', 'CCCW', [['scudi', 3]], da=['laboratorio'], img=(S3, 7, 6, 22), gioc=[3, 5])
carta('loggia', 'Loggia', 'Lodge', 3, 'verde', 'CCLP', [['sci', 'co']], da=['dispensario'], img=(S3, 7, 6, 19), gioc=[3, 6])
carta('osservatorio', 'Osservatorio', 'Observatory', 3, 'verde', 'OOGL', [['sci', 'in']], da=['laboratorio'], img=(S3, 7, 6, 11), gioc=[3, 7])
carta('universita', 'Università', 'University', 3, 'verde', 'WWGP', [['sci', 'ta']], da=['biblioteca'], img=(S3, 7, 6, 10), gioc=[3, 4])
carta('accademia', 'Accademia', 'Academy', 3, 'verde', 'SSSG', [['sci', 'co']], da=['scuola'], img=(S3, 7, 6, 23), gioc=[3, 7])
carta('studio', 'Studio', 'Study', 3, 'verde', 'WPL', [['sci', 'in']], da=['scuola'], img=(S3, 7, 6, 15), gioc=[3, 5])
# --- Gilde (Era III): se ne usano tante quanti i giocatori più 2
NV = ['sx', 'dx']
carta('g_lavoratori', 'Gilda dei lavoratori', 'Workers Guild', 3, 'viola', 'OOCSW', [['pv_per', 'marrone', NV, 1]], img=(SG, 5, 4, 4))
carta('g_artigiani', 'Gilda degli artigiani', 'Craftsmens Guild', 3, 'viola', 'OOSS', [['pv_per', 'grigio', NV, 2]], img=(SG, 5, 4, 8))
carta('g_mercanti', 'Gilda dei mercanti', 'Traders Guild', 3, 'viola', 'GLP', [['pv_per', 'giallo', NV, 1]], img=(SG, 5, 4, 3))
carta('g_filosofi', 'Gilda dei filosofi', 'Philosophers Guild', 3, 'viola', 'CCCLP', [['pv_per', 'verde', NV, 1]], img=(SG, 5, 4, 0))
carta('g_spie', 'Gilda delle spie', 'Spies Guild', 3, 'viola', 'CCCG', [['pv_per', 'rosso', NV, 1]], img=(SG, 5, 4, 1))
carta('g_strateghi', 'Gilda degli strateghi', 'Strategists Guild', 3, 'viola', 'OOSL', [['pv_per', 'sconfitte', NV, 1]], img=(SG, 5, 4, 6))
carta('g_armatori', 'Gilda degli armatori', 'Shipowners Guild', 3, 'viola', 'WWWGP', [['pv_per', 'marrone', ['io'], 1], ['pv_per', 'grigio', ['io'], 1], ['pv_per', 'viola', ['io'], 1]], img=(SG, 5, 4, 7))
carta('g_scienziati', 'Gilda degli scienziati', 'Scientists Guild', 3, 'viola', 'WWOOP', [['sci', 'jolly']], img=(SG, 5, 4, 9))
carta('g_magistrati', 'Gilda dei magistrati', 'Magistrates Guild', 3, 'viola', 'WWWSL', [['pv_per', 'blu', NV, 1]], img=(SG, 5, 4, 2))
carta('g_costruttori', 'Gilda dei costruttori', 'Builders Guild', 3, 'viola', 'SSCCG', [['pv_per', 'fasi', ['sx', 'io', 'dx'], 1]], img=(SG, 5, 4, 5))

# --- Meraviglie: lato A e B; ogni fase ha costo ed effetti
MERAVIGLIE = {}
def meraviglia(id, nome, en, risorsa, img, A, B, esp='base', base=None):
    MERAVIGLIE[id] = dict(id=id, nome=nome, en=en, risorsa=risorsa, img=list(img), lati=[A, B], esp=esp, base=base or [[], []])

meraviglia('rodi', 'Rodi', 'Rhodos', 'O', ('KscYA12', 'wO1CG5F'),
    [['WW', [['pv', 3]]], ['CCC', [['scudi', 2]]], ['OOOO', [['pv', 7]]]],
    [['SSS', [['scudi', 1], ['pv', 3], ['monete', 3]]], ['OOOO', [['scudi', 1], ['pv', 4], ['monete', 4]]]])
meraviglia('alessandria', 'Alessandria', 'Alexandria', 'G', ('225EFtS', 'a5Nvikh'),
    [['SS', [['pv', 3]]], ['OO', [['prod', 'W/S/O/C', 'no']]], ['GG', [['pv', 7]]]],
    [['CC', [['prod', 'W/S/O/C', 'no']]], ['WW', [['prod', 'G/L/P', 'no']]], ['SSS', [['pv', 7]]]])
meraviglia('efeso', 'Efeso', 'Ephesos', 'P', ('uzd6a6M', 'qwFtvBq'),
    [['SS', [['pv', 3]]], ['WW', [['monete', 9]]], ['PP', [['pv', 7]]]],
    [['SS', [['pv', 2], ['monete', 4]]], ['WW', [['pv', 3], ['monete', 4]]], ['GLP', [['pv', 5], ['monete', 4]]]])
meraviglia('babilonia', 'Babilonia', 'Babylon', 'C', ('JNxCnk5', 'YjHpNkP'),
    [['CC', [['pv', 3]]], ['WWW', [['sci', 'jolly']]], ['CCCC', [['pv', 7]]]],
    [['LC', [['pv', 3]]], ['GWW', [['settima']]], ['PCCC', [['sci', 'jolly']]]])
meraviglia('olimpia', 'Olimpia', 'Olympia', 'W', ('XZLHtDl', '00BgHgr'),
    [['WW', [['pv', 3]]], ['SS', [['gratis_era']]], ['OO', [['pv', 7]]]],
    [['WW', [['comm', 'grezze', 'sd']]], ['SS', [['pv', 5]]], ['LOO', [['copia_gilda']]]])
meraviglia('alicarnasso', 'Alicarnasso', 'Halikarnassos', 'L', ('MJjl3vn', 'njv3jjj'),
    [['CC', [['pv', 3]]], ['OOO', [['scarti']]], ['LL', [['pv', 7]]]],
    [['OO', [['pv', 2], ['scarti']]], ['CCC', [['pv', 1], ['scarti']]], ['GPL', [['scarti']]]])
meraviglia('giza', 'Giza', 'Gizah', 'S', ('YyYi5Zd', 'REaRQcN'),
    [['SS', [['pv', 3]]], ['WWW', [['pv', 5]]], ['SSSS', [['pv', 7]]]],
    [['WW', [['pv', 3]]], ['SSS', [['pv', 5]]], ['CCC', [['pv', 5]]], ['PSSSS', [['pv', 7]]]])

# Cartigli delle catene come appaiono sulle carte: in basso a destra (da sinistra a destra) e in alto
VERSO = {
    'terme': ['Acquedotto'], 'altare': ['Tempio'], 'teatro': ['Statua'], 'emporio_est': ['Foro'], 'emporio_ovest': ['Foro'],
    'mercato': ['Caravanserraglio'], 'speziale': ['Scuderie', 'Dispensario'], 'officina': ['Laboratorio', 'Poligono di tiro'],
    'scrittoio': ['Tribunale', 'Biblioteca'], 'tempio': ['Pantheon'], 'statua': ['Giardini'], 'foro': ['Porto'],
    'caravanserraglio': ['Faro'], 'mura': ['Fortificazioni'], 'addestramento': ['Circo'], 'dispensario': ['Loggia', 'Arena'],
    'laboratorio': ['Osservatorio', "Officina d'assedio"], 'biblioteca': ['Senato', 'Università'], 'scuola': ['Accademia', 'Studio'],
}
ETICHETTA_DA = {'foro': 'Emporio'}
