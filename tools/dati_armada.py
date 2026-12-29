"""Espansione Armada: 24 carte, 27 isole, 8 cantieri navali, Siracusa.
Effetti nuovi delle carte:
  ["nave_libera"]            una flotta a scelta avanza di uno spazio, gratis
  ["incursione", lato]       conflitto terrestre in più con il vicino del vicino (sx o dx)
  ["navale", n]              n scudi navali
  ["pirati", n]              gli altri perdono n monete per ogni loro livello commerciale
  ["emporio_lontano", lato, volte]  compri risorse dal vicino del vicino per 1 moneta
  ["pv_livello", n]          a fine partita n punti per livello commerciale
  ["isola", liv]             prendi la prima isola di quel livello
  ["sci_frequente"]          un simbolo scientifico uguale a quello che hai di più
"""
from dati_base import carta, meraviglia, CARTE
A1, A2, A3 = '32tIlq0', 'tCZRfez', '9qed7ye'
def arm(id, nome, en, era, col, costo, eff, cella):
    carta(id, nome, en, era, col, costo, eff, img=({1: A1, 2: A2, 3: A3}[era], 3, 3, cella))
    CARTE[id]['esp'] = 'armada'
arm('cantiere_navale', 'Cantiere navale', 'Shipyard', 1, 'blu', '', [['nave_libera']], 0)
arm('scalo', 'Scalo di costruzione', 'Construction Yard', 1, 'blu', '', [['nave_libera']], 1)
arm('approdo', 'Approdo', 'Dock', 1, 'rosso', 'P', [['scudi', 1], ['incursione', 'dx']], 2)
arm('difese_costiere', 'Difese costiere', 'Coastal Defenses', 1, 'rosso', 'G', [['navale', 1]], 3)
arm('tesoro_pirati', 'Tesoro dei pirati', 'Pirate Cache', 1, 'giallo', '', [['monete', 3], ['pirati', 1]], 4)
arm('emporio_oriente', "Emporio d'Oriente", 'Eastern Emporium', 1, 'giallo', 'L', [['emporio_lontano', 'dx', 1]], 5)
arm('ufficio_esploratori', 'Ufficio degli esploratori', "Explorer's Office", 1, 'verde', 'C', [['sci_frequente']], 6)
arm('accademia_timonieri', 'Accademia dei timonieri', "Steersmen's Academy", 1, 'verde', 'S', [['isola', 1]], 7)
arm('bacino', 'Bacino di carenaggio', 'Dry Dock', 2, 'blu', 'OG', [['nave_libera'], ['pv', 2]], 0)
arm('rimessa', 'Rimessa', 'Hangar', 2, 'blu', 'WWL', [['nave_libera'], ['pv', 3]], 1)
arm('banchina', 'Banchina', 'Quay', 2, 'rosso', 'CGL', [['scudi', 2], ['incursione', 'sx']], 2)
arm('porto_fortificato', 'Porto fortificato', 'Fortified Port', 2, 'rosso', 'CP', [['navale', 2]], 3)
arm('covo_pirati', 'Covo dei pirati', 'Pirate Lair', 2, 'giallo', '', [['monete', 6], ['pirati', 1]], 4)
arm('emporio_occidente', "Emporio d'Occidente", 'Western Emporium', 2, 'giallo', 'OP', [['emporio_lontano', 'sx', 2]], 5)
arm('societa_navigatori', 'Società dei navigatori', 'Society of Navigators', 2, 'verde', 'SOG', [['sci_frequente']], 6)
arm('sala_mappe', 'Sala delle mappe', 'Map Room', 2, 'verde', 'WC', [['isola', 2]], 7)
arm('capitaneria', 'Capitaneria', 'Captaincy', 3, 'blu', 'SOWL', [['nave_libera'], ['pv', 4]], 0)
arm('ministero_marina', 'Ministero della marina', 'Naval Ministry', 3, 'blu', 'SSCWP', [['nave_libera'], ['pv', 5]], 1)
arm('pontile', 'Pontile', 'Jetty', 3, 'rosso', 'WWWPL', [['scudi', 3], ['incursione', 'dx']], 2)
arm('fortificazioni_costiere', 'Fortificazioni costiere', 'Coastal Fortifications', 3, 'rosso', 'SSCG', [['navale', 3]], 3)
arm('confraternita_pirati', 'Confraternita dei pirati', 'Pirate Brotherhood', 3, 'giallo', 'WG', [['pv', 4], ['pirati', 1]], 4)
arm('dogana', 'Dogana', 'Customs Office', 3, 'giallo', 'OOSC', [['pv_livello', 2]], 5)
arm('circolo_capitani', 'Circolo dei capitani', "Captain's Circle", 3, 'verde', 'CCOSL', [['sci_frequente']], 6)
arm('archivi_navali', 'Archivi navali', 'Naval Archives', 3, 'verde', 'OOWP', [['isola', 3]], 7)
meraviglia('siracusa', 'Siracusa', 'Siracusa', 'G', ('cSIFac6', 'QaaW0Tt'),
    [['OSS', [['nave_libera'], ['navale', 1]]], ['LOO', [['nave_libera'], ['pv', 3]]], ['PWW', [['nave_libera'], ['scudi', 1]]]],
    [['OC', [['monete', 6], ['pirati', 1]]], ['WSS', [['navi_diverse', 2]]], ['LWW', [['scudi', 1], ['navale', 1]]]], esp='armada')
