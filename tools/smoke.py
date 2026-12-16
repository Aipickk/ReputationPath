# Exécute l'addon avec une fausse API WoW minimale et ouvre chaque page.
import sys, glob
from lupa import lua51 as lupa
lua = lupa.LuaRuntime(unpack_returned_tuples=True)
root = sys.argv[1]
locale = sys.argv[2] if len(sys.argv) > 2 else "frFR"
lua.execute(r'''
local function obj()
  local o = {}
  local mt = {}
  mt.__index = function(t, k)
    local num = { GetWidth=600, GetHeight=400, GetStringHeight=14, GetStringWidth=60, GetVerticalScroll=0,
      GetLeft=100, GetTop=500, GetFrameLevel=1, GetEffectiveScale=1 }
    if num[k] then return function() return num[k] end end
    if k == "GetFont" then return function() return "f", 12, "" end end
    if k == "GetText" then return function(s) return rawget(s, "_text") end end
    if k == "SetText" then return function(s, v) rawset(s, "_text", v) end end
    if k == "SetFont" then return function() return true end end
    if k == "IsShown" then return function(s) return rawget(s, "_shown") ~= false end end
    if k == "Hide" then return function(s) rawset(s, "_shown", false) end end
    if k == "Show" then return function(s) rawset(s, "_shown", true) end end
    if k == "SetShown" then return function(s, v) rawset(s, "_shown", v and true or false) end end
    if k == "SetScript" then return function(s, n, f) rawset(s, "_" .. n, f) end end
    if k == "GetScript" then return function(s, n) return rawget(s, "_" .. n) end end
    if k:match("^Create") then return function() return obj() end end
    return function() end
  end
  return setmetatable(o, mt)
end
function CreateFrame(_, name) local f = obj(); f._shown = true; if name then _G[name] = f end; return f end
UIParent = obj(); Minimap = obj(); GameTooltip = obj(); DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) print("CHAT", m) end }
UISpecialFrames = {}
SlashCmdList = {}
STANDARD_TEXT_FONT = "x"
function GetLocale() return LOCALE end
function UnitClass() return "Chasseur", "HUNTER" end
function UnitFactionGroup() return "Alliance" end
function UnitName() return "Aipickk" end
function GetRealmName() return "Forever" end
function BreakUpLargeNumbers(n) return tostring(n) end
function time() return 1000 end
function strlower(s) return string.lower(s) end
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function tinsert(t, v) table.insert(t, v) end
function Mixin(o) return o end
BackdropTemplateMixin = {}
function IsModifiedClick() return false end
function GameTooltip_Hide() end
function GetProfessions() return 1 end
function GetProfessionInfo() return "Travail du cuir", nil, 200, 300, nil, nil, 165 end
for i = 1, 8 do _G["FACTION_STANDING_LABEL" .. i] = "Rang" .. i end
FACTION_BAR_COLORS = setmetatable({}, { __index = function() return { r = 1, g = 0.5, b = 0 } end })
RAID_CLASS_COLORS = { HUNTER = { r = 0.6, g = 0.8, b = 0.4 } }
ITEM_QUALITY_COLORS = setmetatable({}, { __index = function() return { r = 1, g = 1, b = 1 } end })
C_Timer = { After = function(t, f) if t == 0 then f() end end, NewTimer = function(t, f) return { Cancel = function() end } end,
  NewTicker = function() return { Cancel = function() end } end }
C_Item = { GetItemNameByID = function(id) if id % 3 == 0 then return nil end return "Objet" .. id end,
  RequestLoadItemDataByID = function() end, GetItemIconByID = function() return 1 end,
  GetItemQualityByID = function() return 3 end, GetItemInfo = function() return nil end,
  GetItemCount = function() return 2 end, GetItemInfoInstant = function(id) return id, nil, nil, "INVTYPE_CHEST", nil, 4, id % 5 end }
C_QuestLog = { GetTitleForQuestID = function() return nil end, RequestLoadQuestByID = function() end,
  IsQuestFlaggedCompleted = function(id) return id % 2 == 0 end }
C_Map = { GetAreaInfo = function(a) return "Zone" .. a end, GetMapInfo = function(m) return { name = "Carte" .. m } end,
  CanSetUserWaypointOnMap = function() return true end, SetUserWaypoint = function() end }
UiMapPoint = { CreateFromCoordinates = function() return {} end }
C_Reputation = { GetFactionDataByID = function(id)
  if id % 4 == 0 then return nil end
  local v = (id * 137) % 45000 - 2000
  local r = 4; local fl = { -42000, -6000, -3000, 0, 3000, 9000, 21000, 42000 }
  for i = 8, 1, -1 do if v >= fl[i] then r = i break end end
  return { name = "Faction" .. id, reaction = r, currentStanding = v } end }
C_AddOns = { GetAddOnMetadata = function() return "1.0.0" end, IsAddOnLoaded = function() return true end }
function RaidPath_OnAddonCompartmentClick() print("RaidPath ouvert") end
Settings = { RegisterCanvasLayoutCategory = function() return { GetID = function() return 1 end } end, RegisterAddOnCategory = function() end }
EVENT_FRAMES = {}
''')
lua.globals().LOCALE = locale
ns = lua.table()
order = ["Locales/enUS.lua", "Locales/frFR.lua", "Data/Factions.lua", "Data/Npcs.lua", "Core.lua", "Prices.lua", "Tooltip.lua", "UI.lua", "Tracker.lua", "News.lua", "Options.lua"]
for f in order:
    chunk = lua.execute("return function(src, name) return assert(loadstring(src, name)) end")(open(root + "/" + f, encoding="utf-8").read(), "@" + f)
    chunk("ReputationPath", ns)
lua.globals().ns = ns
lua.execute(r'''
-- Simuler ADDON_LOADED puis PLAYER_LOGIN : on appelle directement les fonctions
ReputationPathDB = nil
''')
# Trouver le cadre d'événements : on rejoue l'init via SlashCmdList et fonctions publiques
lua.execute(r'''
ReputationPathDB = {}; ReputationPathCharDB = {}
ns.db, ns.charDB = ReputationPathDB, ReputationPathCharDB
ns.db.chars = {}; ns.charDB.targets = {}; ns.charDB.pinned = {}
ns.db.gainMsg = true; ns.db.classOnly = true; ns.db.tracker = true; ns.db.hideExalted = false
ns.SortFactions(); ns.UpdateSkills(); ns.SaveSnapshot()
ns.CreateUI()
ReputationPathFrame_show = true
ns.ToggleWindow()
local frameShow = nil
local count = 0
for _, fid in ipairs(ns.FACTION_ORDER) do
  ns.charDB.selected = fid
  -- sélection : passer par ShowPage après avoir fixé selected via la liste
end
''')
# Parcourir toutes les factions : on force la sélection par la fonction interne via charDB + recréation
lua.execute(r'''
local n = 0
for _, fid in ipairs(ns.FACTION_ORDER) do
  ns.TogglePin(fid); ns.TogglePin(fid)
  ns.SelectFaction(fid)
  n = n + 1
end
ns.TogglePin(2819); ns.TogglePin(576); ns.TogglePin(529); ns.TogglePin(59)
ns.ShowPage("goals"); ns.ShowPage("chars"); ns.ShowPage("factions")
ns.RefreshTracker()
for fid in pairs(ns.FACTIONS) do ns.NextAction(fid); ns.Waypoint((ns.FACTIONS[fid].qm or {})[1] or 0) end
SlashCmdList["REPUTATIONPATH"]("reset"); SlashCmdList["REPUTATIONPATH"]("aide")
print("OK", n, "factions parcourues")
''')
# Infobulles : un faux GameTooltip qui garde les lignes ajoutées.
lua.execute(r'''
local function Tip()
  local t = { lines = {} }
  function t:AddLine(a) table.insert(self.lines, a) end
  function t:AddDoubleLine(a, b) table.insert(self.lines, a .. "  ||  " .. b) end
  function t:HookScript(n, f) self["_" .. n] = f end
  function t:IsShown() return true end
  return t
end
ns.db.tooltip = true
for _, id in ipairs({ 14047, 12840, 20858, 22523, 17124, 8643, 273050, 258771, 2589 }) do
  local t = Tip()
  ns.AddTooltipLines(t, { id = id })
  ns.AddTooltipLines(t, { id = id })  -- deuxième appel : rien en double
  print("== objet", id, #t.lines, "lignes")
  for _, l in ipairs(t.lines) do print("   ", l) end
  if t._OnTooltipCleared then t:_OnTooltipCleared(); assert(t.aipickkLines == nil) end
end
local t = Tip(); t.aipickkLines = { reputation = "AutreAddon" }
ns.AddTooltipLines(t, { id = 14047 }); assert(#t.lines == 0, "ligne en double")
ns.db.tooltip = false
local t2 = Tip(); ns.AddTooltipLines(t2, { id = 14047 }); assert(#t2.lines == 0)
print("Infobulles OK")
''')
# Fenêtre des nouveautés
lua.execute(r'''
ns.VERSION = "1.1.0"
-- installation neuve : rien
ns.wasInstalled = false; ns.db.newsSeen = nil; ns.CheckNews()
assert(ns.db.newsSeen == "1.1.0" and #AipickkNews.list == 0, "neuve")
-- joueur venant de la 1.0.0 : la fenêtre passe dans la file
ns.wasInstalled = true; ns.db.newsSeen = nil; ns.CheckNews()
assert(#AipickkNews.list == 1, "file")
local closed = false
AipickkNews.list[1].open = (function(o) return function(done) o(function() closed = true; done() end) end end)(AipickkNews.list[1].open)
AipickkNews.Next()
assert(AipickkNews.busy, "ouverte")
assert(ReputationPathNewsFrame:IsShown())
ReputationPathNewsFrame:Hide(); ReputationPathNewsFrame:GetScript("OnHide")()
assert(closed and not AipickkNews.busy, "fermée")
-- déjà vue : rien
ns.CheckNews(); assert(#AipickkNews.list == 0)
-- deux addons : une seule fenêtre à la fois
AipickkNews.Add("A", function(done) print("fenêtre A"); AipickkNews._doneA = done end)
AipickkNews.Add("B", function(done) print("fenêtre B") end)
AipickkNews.Next(); AipickkNews.Next()
assert(#AipickkNews.list == 1, "B attend")
SlashCmdList["REPUTATIONPATH"]("nouveautes")
print("Nouveautés OK")
''')
