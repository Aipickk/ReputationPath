local _, ns = ...

if GetLocale() ~= "frFR" then return end

-- Textes français. Tout texte absent ici retombe sur l'anglais.
local L = ns.L
ns.LANG = "fr"

L["TITLE"] = "Chemin des réputations"
L["SUBTITLE"] = "Toutes les réputations de WoW: Forever : comment monter, ce qu'il reste, ce qu'elles donnent"
L["LOADING"] = "Chargement..."
L["CREDIT"] = "Données : base Wowhead de WoW: Forever (14 décembre 2026)"

-- Fanions
L["TAB_FACTIONS"] = "Factions"
L["TAB_GOALS"] = "Objectifs"
L["TAB_CHARS"] = "Personnages"

-- Groupes
L["GROUP_new"] = "Nouvelles de Forever"
L["GROUP_world"] = "Monde"
L["GROUP_city"] = "Villes"
L["GROUP_pvp"] = "Champs de bataille"

-- Liste des factions et en-tête
L["HIDE_EXALTED"] = "Masquer les exaltées"
L["NOT_MET"] = "pas encore rencontrée"
L["STANDING_LINE"] = "%s : %s / %s"
L["EXALTED_DONE"] = "Exalté : plus rien à gagner."
L["TO_NEXT"] = "%s de réputation jusqu'à %s"
L["TARGET"] = "Objectif :"
L["PIN"] = "Épingler"
L["UNPIN"] = "Désépingler"
L["PIN_FULL"] = "Tu peux épingler 3 factions au maximum."
L["NO_DATA"] = "Wowhead n'a encore aucune source ni récompense pour cette faction. Elle sera complétée dès que Wowhead les aura."
L["NEW_BADGE"] = "Forever"

-- Sections
L["SEC_QM"] = "Intendant"
L["SEC_HOW"] = "Comment monter (le plus rapide d'abord)"
L["SEC_REWARDS"] = "Récompenses"
L["SEC_LINKS"] = "Avec tes autres addons"
L["QM_NONE"] = "Aucun vendeur ne vend les récompenses de cette faction."
L["CLICK_WAYPOINT"] = "Clic : placer un repère sur la carte"
L["WAYPOINT_SET"] = "Repère : %s, %s (%.1f, %.1f)"
L["WAYPOINT_NONE"] = "%s : %s (%.1f, %.1f)"

L["HOW_QUESTS"] = "Quêtes uniques restantes : %d, %s de réputation"
L["HOW_QUESTS_DONE"] = "Toutes les quêtes uniques de cette faction sont faites."
L["HOW_QUESTS_ZONE"] = "%s : %d quêtes, %s"
L["HOW_TURNIN"] = "À rendre à %s (%s) : %s de réputation à chaque fois"
L["HOW_TURNIN_ONCE"] = "À rendre une fois à %s (%s) : %s de réputation"
L["ZONE_OTHER"] = "Sans zone"
L["HOW_TURNIN_ZONE"] = "À rendre (%s) : %s de réputation à chaque fois"
L["HOW_TURNIN_ZONE_ONCE"] = "À rendre une fois (%s) : %s de réputation"
L["HOW_TURNIN_ITEMS"] = "%d x %s (tu en as %d)"
L["HOW_TURNIN_NEED"] = "Jusqu'à %s : %d rendus, %d x %s. Il t'en manque %d"
L["HOW_TURNIN_COST"] = "Ceux qui manquent à l'hôtel des ventes : environ %s"
L["HOW_TURNIN_NOSTART"] = "un objet"
L["HOW_TURNIN_MORE"] = "Et %d autres objets à rendre du même genre."
L["HOW_KILL"] = "%s (niveau %s) : %s de réputation chacun"
L["HOW_KILL_CAP"] = "%s (niveau %s) : %s de réputation chacun, jusqu'à %s"
L["HOW_KILL_NEED"] = "environ %d monstres jusqu'à %s"
L["HOW_KILL_UNKNOWN"] = "%s (niveau %s) : donne de la réputation (montant pas encore relevé)"
L["HOW_KILL_MORE"] = "et %d autres"
L["HOW_COMMERCE"] = "Réputation du camp : Caisses égarées et quêtes du camp. Tes assistants de métier (onglet Camp et réputations) et Profession Path (onglet Camp) montrent les caisses les moins chères."
L["HOW_NOTHING"] = "Wowhead n'indique encore aucune source à répéter pour cette faction : seulement des quêtes."

L["REW_STANDING"] = "%s"
L["REW_REACHED"] = "atteint"
L["REW_MISSING"] = "il te manque %s"
L["REW_FROM"] = "%s, %s"
L["REW_QUEST"] = "récompense de quête"
L["REW_YOUR_PROF"] = "pour ton métier"
L["REW_OTHER_PROF"] = "autre métier"
L["REW_CLASS_ONLY"] = "Seulement ce que ma classe peut utiliser"
L["REW_HIDDEN"] = "%d récompenses masquées (pas pour ta classe)."
L["REW_NONE"] = "Cette faction n'a aucune récompense dans Wowhead."

L["LINK_RAIDPATH"] = "Les Guetteurs mènent aux Barrow Deeps : Raid Path montre le raid, son accès et son butin."
L["LINK_RAIDPATH_OPEN"] = "Ouvrir Raid Path"
L["LINK_RAIDPATH_GET"] = "Raid Path (par Aipickk) montre le raid, son accès et son butin."
L["LINK_RECIPES"] = "Les recettes de cette faction apparaissent aussi dans tes assistants de métier (onglet Camp et réputations)."

-- Notes reprises des assistants de métier
L["HOW_REPEAT_NEED"] = "%d fois jusqu'à %s"
L["NOTE_AD_COMMISSION"] = "Porte la Commission de l'Aube d'argent : le Fléau laisse alors des pierres du Fléau."
L["NOTE_AD_CAULDRON"] = "Chaudrons de peste de %s : 25 de réputation à chaque fois."
L["NOTE_TB_FLUX"] = "Thorium Point (%s) : écailles d'incendosaure, Sang-royal, barres de fer ou cuir épais, et charbon : 25 de réputation."
L["NOTE_ZG_COINS"] = "Zul'Gurub : trois pièces d'une même série : 25 de réputation ; un bijou hakkari : 150 de réputation (île de Yojamba, %s)."
L["NOTE_DUNGEON_ITEMS"] = "Quêtes uniques pour des objets de donjon : 300 de réputation chacune."
L["NOTE_HYJAL_TRASH"] = "%s : les autres monstres donnent 10 à 50 de réputation chacun, jusqu'à Amical."
L["NOTE_HYJAL_RUN"] = "Après Amical, un passage complet au %s rapporte environ 3 250 de réputation : 12 passages pour aller d'Amical à Exalté (11 avec le talent Legacy Diplomat)."
L["NOTE_HYJAL_PROF"] = "Aisarra Nightmeadow (auberge du sommet de l'Éternité, 71.0, 51.2) : à Amical, des quêtes de métier qui donnent une recette au choix (Alchimie : A Useful Concoction, Enchantement : Dust to Dust, Ingénierie : Choice Ammunition)."
L["REW_AFTER_96344"] = "après la quête Friendly Advice"

-- Objectifs
L["GOALS_HELP"] = "Épingle jusqu'à 3 factions avec le bouton Épingler d'une faction. Elles s'affichent ici et dans le petit suivi, et chaque gain de réputation te dit ce qu'il reste."
L["GOALS_EMPTY"] = "Aucune faction épinglée pour l'instant."
L["GOALS_TRACKER"] = "Afficher le suivi"
L["GOALS_NEXT"] = "Prochaine étape : %s"
L["GOALS_OPEN"] = "Ouvrir"
L["GAIN_LEFT"] = "%s : encore %s jusqu'à %s"
L["GAIN_REACHED"] = "%s : %s atteint !"

-- Personnages
L["CHARS_HELP"] = "Chaque personnage est enregistré quand il se connecte avec l'addon. Seules les factions rencontrées par au moins un personnage sont affichées."
L["CHARS_NONE"] = "Aucun personnage enregistré pour l'instant."
L["CHARS_ONLY_MET"] = "rencontrée par aucun personnage"

-- Minicarte, options, commandes
L["MINIMAP_LEFT"] = "Clic gauche : ouvrir ou fermer"
L["MINIMAP_RIGHT"] = "Clic droit : réglages"
L["MINIMAP_DRAG"] = "Glisser : déplacer ce bouton"
L["MINIMAP_SHOW"] = "Afficher le bouton de la minicarte"
L["SETTINGS_OPEN"] = "Ouvrir le Chemin des réputations"
L["OPT_GAIN_MSG"] = "Message dans le chat à chaque gain pour les factions épinglées"
L["OPT_CLASS_ONLY"] = "Récompenses : seulement ce que ma classe peut utiliser"
L["OPT_TRACKER"] = "Afficher le suivi des factions épinglées"
L["RESET_DONE"] = "Fenêtres remises à leur place de départ."
L["COMBAT_LOCKED"] = "Impossible en combat."
L["HELP"] = "/reppath ou /cheminrep : ouvrir ou fermer.  /reppath reset : remettre les fenêtres en place.  /reppath minicarte : afficher ou masquer le bouton de la minicarte.  /reppath nouveautes : les nouveautés."

-- Argent
L["GOLD_ABBR"] = "po"
L["SILVER_ABBR"] = "pa"
L["COPPER_ABBR"] = "pc"

-- Infobulles des objets
L["OPT_TOOLTIP"] = "Infobulles des objets : faction, réputation et PNJ des objets à rendre pour de la réputation"
L["TT_REP_EACH"] = "+%s de réputation par objet"
L["TT_REP_BATCH"] = "+%s de réputation par lot de %d"
L["TT_REP_COMBO"] = "+%s de réputation pour %d avec %d autres objets"
L["TT_ONCE"] = "(une fois)"
L["TT_TO_NPC"] = "À rendre à %s (%s)"
L["TT_TO_NPC_NOZONE"] = "À rendre à %s"
L["TT_TO_ZONE"] = "À rendre : %s"
L["TT_MINE"] = "Ta réputation : %s"
L["TT_NOT_MET"] = "faction pas encore rencontrée"
L["TT_MAX"] = "(plus rien à gagner)"
L["TT_CAN"] = "Tu en as assez pour %d rendus : +%s de réputation"
L["TT_OTHERS"] = "%d autres rendus avec cet objet : voir la fenêtre Chemin des réputations"
L["TT_REP_COMBO1"] = "+%s de réputation pour %d avec %d autre objet"
L["TT_OTHERS1"] = "%d autre rendu avec cet objet : voir la fenêtre Chemin des réputations"
L["TT_CAN1"] = "Tu en as assez pour %d rendu : +%s de réputation"
L["TT_REP_RANGE"] = "+%s de réputation pour %d à %d"
L["TT_REP_RANGE_COMBO1"] = "+%s de réputation pour %d à %d avec %d autre objet"
L["TT_REP_RANGE_COMBO"] = "+%s de réputation pour %d à %d avec %d autres objets"
L["TT_RANGE_NOTE"] = "Plus ta réputation est haute, moins il en faut."

-- Fenêtre des nouveautés
L["NEWS_VERSION"] = "Version %s"
L["NEWS_SUB"] = "Les nouveautés de la version %s"
L["NEWS_CLOSE"] = "Fermer"
L["NEWS_MUTE"] = "Ne plus afficher après les mises à jour"
L["OPT_NEWS"] = "Afficher les nouveautés une fois après chaque mise à jour"
