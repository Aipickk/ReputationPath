# Génère Data/Factions.lua et Data/Npcs.lua à partir des données Wowhead collectées.
import json, sys, math
A = json.load(open(sys.argv[1]))
B = json.load(open(sys.argv[2])) if len(sys.argv) > 2 else {"quests": {}, "npcs": {}}
OUT = sys.argv[3] if len(sys.argv) > 3 else "/home/claude/ReputationPath/Data"

# Seule la lecture corrigée (qfix, 14/12/2026 soir) donne les bonnes quantités d'objets à rendre.
quests = dict(B.get("qfix") or {})
if not quests:
    quests = {k: v for k, v in A["quests"].items() if v["gains"]}
    quests.update(B["quests"])
npcinfo = B["npcs"]
repeat = set(A["repeat"])
EXCLUDE = {574, 629, 789, 70, 169}
PVP = {509, 510, 729, 730, 889, 890, 2798, 2799}
CAP = {"Neutral": 4, "Friendly": 5, "Honored": 6, "Revered": 7, "Exalted": 8}
RECIPE_LINE = {1: 165, 2: 197, 3: 202, 4: 164, 5: 185, 6: 171, 7: 129, 8: 333, 9: 356}
FR = {  # noms français de secours (le jeu donne le vrai nom dès que la faction est connue)
    2819: "Les Guetteurs", 2765: "Gardiens d'Hyjal", 2758: "Druides et druidesses de la Noctegriffe",
    2740: "Kirin Tor", 2787: "Le Cercle terrestre", 2747: "Terrier des Peau-d'écorce",
    2586: "Autorité commerciale d'Azeroth", 2587: "Transports logistiques Durotar",
    576: "Les Grumegueules", 529: "L'Aube d'argent", 59: "Confrérie du thorium", 270: "Tribu Zandalar",
    609: "Cercle cénarien", 910: "Progéniture de Nozdormu", 749: "Les Hydraxiens", 809: "Shen'dralar",
    21: "Baie-du-Butin", 369: "Gadgetzan", 470: "Cabestan", 577: "Long-guet", 87: "La Voile sanglante",
    92: "Centaures (Gelkis)", 93: "Centaures (Magram)", 349: "Ravenholdt", 471: "Clan Marteau-hardi",
    589: "Éleveurs de sabres-d'hiver", 630: "Dresseurs de ravasaures", 909: "Foire de Sombrelune",
    729: "Clan Loup-de-givre", 730: "Garde Foudrepique", 889: "Voltigeurs Chanteguerre",
    890: "Sentinelles d'Aile-argent", 509: "La Ligue d'Arathor", 510: "Les Profanateurs",
    69: "Darnassus", 72: "Hurlevent", 47: "Forgefer", 54: "Exilés de Gnomeregan", 68: "Fossoyeuse",
    76: "Orgrimmar", 81: "Les Pitons-du-Tonnerre", 530: "Trolls Sombrelance", 2641: "Gardiens d'émeraude",
}
# Données vérifiées des assistants de métier (Reputation.lua, 10/12/2026).
EXTRA_TURN = {
    576: [([[21377, 5]], 50, 361, False), ([[21383, 5]], 50, 361, False), ([[273050, 5]], 100, 16, False)],
    529: [([[12840, 20]], 25, 139, False), ([[12841, 10]], 25, 139, False), ([[12843, 1]], 25, 139, False)],
    59: [([[18945, 4]], 25, 51, False), ([[11370, 10]], 50, 1584, False), ([[17012, 2]], 150, 1584, False),
         ([[17010, 1]], 200, 1584, False), ([[17011, 1]], 200, 1584, False), ([[11382, 1]], 200, 1584, False)],
    609: [([[20404, 10]], 100, 1377, False), ([[20513, 3]], 50, 1377, False), ([[20514, 3]], 100, 1377, False),
          ([[20515, 3]], 150, 1377, False)],
    2758: [([[258771, 5]], 1000, 16593, True), ([[258771, 5]], 200, 16593, False)],
    2787: [([[274964, 5]], 150, 215, False)],
    2740: [([[274964, 5]], 150, 16560, False)],
    2747: [([[263439, 8]], 150, 361, False)],
}
NOTES = {
    529: [("AD_COMMISSION", []), ("AD_CAULDRON", [28])],
    59: [("TB_FLUX", [51])],
    270: [("ZG_COINS", [33])],
    2787: [("DUNGEON_ITEMS", [])],
    2740: [("DUNGEON_ITEMS", [])],
}

def side_of(fid, f):
    if fid == 2586: return "A"  # Azeroth Commerce Authority (Alliance)
    if fid == 2587: return "H"  # Durotar Supply and Logistics (Horde)
    if f["side"] == 1: return "A"
    if f["side"] == 2: return "H"
    if f["cat"] == 891: return "A"
    if f["cat"] == 892: return "H"
    return None

def group_of(fid, f):
    if fid in PVP or f["cat"] in (891, 892): return "pvp"
    if f["cat"] in (469, 67) or fid == 530: return "city"
    if fid >= 2700 or fid in (2586, 2587): return "new"
    return "world"

used_npcs = {}
area_of = {}
def use_npc(i, fallback=None):
    i = int(i)
    if i not in used_npcs:
        used_npcs[i] = fallback
    elif fallback and not used_npcs[i]:
        used_npcs[i] = fallback

def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'

stats = {}
factions = {}
for sfid, f in A["factions"].items():
    fid = int(sfid)
    if fid in EXCLUDE: continue
    e = {"en": f["name"], "fr": FR.get(fid, f["name"]), "g": group_of(fid, f), "side": side_of(fid, f),
         "new": fid >= 2700 or fid in (2586, 2587), "turn": [], "kills": [], "quests": [], "rewards": [], "qm": []}
    # Quêtes
    for q in f["quests"]:
        amt = next((r[1] for r in (q.get("rep") or []) if r[0] == fid), q.get("r") or 0)
        if not amt or amt <= 0: continue
        qside = {1: 1, 2: 2}.get(q.get("side"), 0)
        if q["id"] in repeat:
            info = quests.get(str(q["id"]))
            if not info: continue
            t = {"q": q["id"], "rep": amt, "items": info["req"]}
            if info["start"]:
                t["npc"] = info["start"]; use_npc(info["start"])
                if q.get("z", 0) > 0: area_of.setdefault(info["start"], q["z"])
            if q.get("z", 0) > 0: t["zone"] = q["z"]
            if qside: t["side"] = "A" if qside == 1 else "H"
            e["turn"].append(t)
        else:
            e["quests"] += [q["id"], amt, qside, max(0, q.get("z") or 0)]
    # Objets à rendre des assistants absents de Wowhead
    have = {it[0] for t in e["turn"] for it in t["items"]}
    for items, rep, zone, once in EXTRA_TURN.get(fid, []):
        if items[0][0] in have and not once: continue
        t = {"rep": rep, "items": items, "zone": zone}
        if once: t["once"] = True
        e["turn"].append(t)
    e["turn"].sort(key=lambda t: (-1 if t.get("once") else 0, -t["rep"]))
    # Monstres
    groups = {}
    missing = 0
    for n in A["kills"].get(sfid, []):
        info = npcinfo.get(str(n["id"]))
        if not info:
            missing += 1
            g = [fid, 0, None]  # fiche pas encore relevée : montant inconnu
        else:
            g = next((x for x in info["gains"] if x[0] == fid), None)
            if not g or g[1] <= 0: continue
        cap = CAP.get(g[2]) if g[2] else None
        zone = (n.get("loc") or [0])[0]
        key = (zone, g[1], cap)
        gr = groups.setdefault(key, {"npcs": [], "min": 999, "max": 0})
        gr["npcs"].append(n["id"]); use_npc(n["id"], n["name"]); area_of.setdefault(n["id"], zone)
        gr["min"] = min(gr["min"], n.get("min") or 0); gr["max"] = max(gr["max"], n.get("max") or 0)
    for (zone, rep, cap), gr in sorted(groups.items(), key=lambda x: (-x[0][1], -len(x[1]["npcs"]))):
        lv = str(gr["min"]) if gr["min"] == gr["max"] else "%d-%d" % (gr["min"], gr["max"])
        k = {"npcs": gr["npcs"], "rep": rep, "z": zone, "lv": lv}
        if cap: k["cap"] = cap
        e["kills"].append(k)
    # Récompenses
    for it in f["items"]:
        r = {"id": it["id"], "st": (it.get("st") or 3) + 1}
        if it.get("c") == 9 and it.get("sc") in RECIPE_LINE: r["skill"] = RECIPE_LINE[it["sc"]]
        for s in it.get("sm") or []:
            if s.get("t") == 1 and "v" not in r:
                r["v"] = s["ti"]; use_npc(s["ti"], s.get("n"))
                if s.get("z"): area_of.setdefault(s["ti"], s["z"])
            if s.get("t") == 5 and "q" not in r:
                r["q"] = s["ti"]
        if "v" in r and r["v"] not in e["qm"]: e["qm"].append(r["v"])
        e["rewards"].append((r, -(it.get("q") or 0)))
    e["rewards"] = [r for r, _ in sorted(e["rewards"], key=lambda x: (x[0]["st"], x[1]))]
    e["notes"] = NOTES.get(fid, [])
    e["commerce"] = fid in (2586, 2587)
    e["empty"] = not (e["turn"] or e["kills"] or e["quests"] or e["rewards"] or e["commerce"])
    factions[fid] = e
    stats[fid] = (len(e["turn"]), len(e["kills"]), len(e["quests"]) // 4, len(e["rewards"]), missing)

def lua_list(v):
    return "{ " + ", ".join(str(x) for x in v) + " }"

out = ["local _, ns = ...", "",
       "-- Généré par tools/gen.py depuis la base Wowhead de WoW: Forever (14/12/2026).",
       "-- quests = { id, réputation, camp (0 les deux, 1 Alliance, 2 Horde), zone, ... }",
       "ns.FACTIONS = {"]
for fid in sorted(factions):
    e = factions[fid]
    p = ["    [%d] = {" % fid, "        en = %s, fr = %s, g = %s," % (lua_str(e["en"]), lua_str(e["fr"]), lua_str(e["g"]))]
    flags = []
    if e["side"]: flags.append("side = %s" % lua_str(e["side"]))
    if e["new"]: flags.append("new = true")
    if e["commerce"]: flags.append("commerce = true")
    if e["empty"]: flags.append("empty = true")
    if flags: p.append("        " + ", ".join(flags) + ",")
    if e["qm"]: p.append("        qm = %s," % lua_list(e["qm"]))
    if e["turn"]:
        p.append("        turn = {")
        for t in e["turn"]:
            parts = []
            if "q" in t: parts.append("q = %d" % t["q"])
            if "npc" in t: parts.append("npc = %d" % t["npc"])
            if "zone" in t: parts.append("zone = %d" % t["zone"])
            if t.get("side"): parts.append("side = %s" % lua_str(t["side"]))
            if t.get("once"): parts.append("once = true")
            parts.append("rep = %d" % t["rep"])
            parts.append("items = { %s }" % ", ".join("{ %d, %d }" % (a, b) for a, b in t["items"]))
            p.append("            { %s }," % ", ".join(parts))
        p.append("        },")
    if e["kills"]:
        p.append("        kills = {")
        for k in e["kills"]:
            cap = ", cap = %d" % k["cap"] if "cap" in k else ""
            p.append("            { rep = %d, z = %d, lv = %s%s, npcs = %s }," % (k["rep"], k["z"], lua_str(k["lv"]), cap, lua_list(k["npcs"])))
        p.append("        },")
    if e["quests"]:
        q = e["quests"]
        p.append("        quests = {")
        for i in range(0, len(q), 32):
            p.append("            " + ", ".join(str(x) for x in q[i:i + 32]) + ",")
        p.append("        },")
    if e["rewards"]:
        p.append("        rewards = {")
        for r in e["rewards"]:
            parts = ["id = %d" % r["id"], "st = %d" % r["st"]]
            for key in ("v", "q", "skill"):
                if key in r: parts.append("%s = %d" % (key, r[key]))
            p.append("            { %s }," % ", ".join(parts))
        p.append("        },")
    if e["notes"]:
        p.append("        notes = { %s }," % ", ".join("{ k = %s, z = %s }" % (lua_str(k), lua_list(z)) for k, z in e["notes"]))
    p.append("    },")
    out += p
out += ["}", ""]
open(OUT + "/Factions.lua", "w", encoding="utf-8").write("\n".join(out))

# PNJ : nom anglais (Wowhead Forever n'a pas de version française), carte et coordonnées.
names = {}
for sfid, ks in A["kills"].items():
    for n in ks: names[n["id"]] = n["name"]
np = ["local _, ns = ...", "", "-- { nom, carte (uiMapID), x, y, zone (areaID) si pas de coordonnées } (Wowhead WoW: Forever, 14/12/2026)", "ns.NPCS = {"]
nocoord = 0
for i in sorted(used_npcs):
    info = npcinfo.get(str(i)) or {}
    name = info.get("name") or used_npcs[i] or names.get(i) or "?"
    import re
    name = re.sub(r"\s*&lt;.*?&gt;", "", name)
    name = name.replace("&#039;", "'").replace("&quot;", '"').replace("&amp;", "&")
    m = x = yv = None
    for z, lst in (info.get("coords") or {}).items():
        ok = next((e for e in (lst or []) if e.get("m") and e.get("c")), None)
        if ok:
            m, (x, yv) = ok["m"], ok["c"][0]
            break
    if m:
        np.append("    [%d] = { %s, %d, %.1f, %.1f }," % (i, lua_str(name), m, x, yv))
    else:
        nocoord += 1
        np.append("    [%d] = { %s, nil, nil, nil, %d }," % (i, lua_str(name), area_of.get(i) or 0))
np += ["}", ""]
open(OUT + "/Npcs.lua", "w", encoding="utf-8").write("\n".join(np))
print("factions", len(factions), "pnj", len(used_npcs), "sans coords", nocoord)
for fid in sorted(stats): print(fid, factions[fid]["en"][:26], "turn/kills/quests/rew/pnj manquants", stats[fid])
