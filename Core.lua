local addonName, ns = ...
local L = ns.L

ns.VERSION = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(addonName, "Version"))
    or (GetAddOnMetadata and GetAddOnMetadata(addonName, "Version")) or "?"

function ns.Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffc9a15c" .. L["TITLE"] .. "|r : " .. tostring(msg))
end

local function Num(n)
    n = math.floor((n or 0) + 0.5)
    if BreakUpLargeNumbers then
        return BreakUpLargeNumbers(n)
    end
    return tostring(n)
end
ns.Num = Num

----------------------------------------------------------------------
-- Player
----------------------------------------------------------------------

function ns.PlayerClass()
    local _, class = UnitClass("player")
    return class
end

function ns.PlayerSide()
    local f = UnitFactionGroup and UnitFactionGroup("player")
    if f == "Alliance" then
        return "A"
    elseif f == "Horde" then
        return "H"
    end
end

function ns.CharKey()
    local name = UnitName("player") or "?"
    local realm = GetRealmName and GetRealmName() or ""
    return name .. "-" .. realm
end

-- A faction (or a source) of the other side is left out.
function ns.SideOK(side)
    if not side then
        return true
    end
    local mine = ns.PlayerSide()
    return not mine or mine == side
end

----------------------------------------------------------------------
-- Names in the player's language: zones, items, quests, standings.
----------------------------------------------------------------------

function ns.AreaName(area)
    if not area or area == 0 then
        return "?"
    end
    local name = C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)
    if name and name ~= "" then
        return name
    end
    return "?"
end

function ns.MapName(uiMapId)
    local info = uiMapId and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(uiMapId)
    return info and info.name or "?"
end

function ns.StandingName(standing)
    return _G["FACTION_STANDING_LABEL" .. tostring(standing)] or tostring(standing)
end

-- Lowest value of each standing (reputation counted from Neutral = 0).
local FLOOR = { [1] = -42000, [2] = -6000, [3] = -3000, [4] = 0, [5] = 3000, [6] = 9000, [7] = 21000, [8] = 42000 }
local TOP = 42999
ns.FLOOR = FLOOR

-- Items whose names are not known by the client yet. They are asked from
-- the server, the two "data loaded" events are listened to, and the
-- request is repeated every second for a while, so a name never stays
-- stuck on "Loading...".
local pending = {}
local retryTicker
local refreshQueued

local function QueueRefresh()
    if refreshQueued then
        return
    end
    refreshQueued = true
    C_Timer.After(0.2, function()
        refreshQueued = false
        if ns.RefreshUI then
            ns.RefreshUI()
        end
        if ns.RefreshTracker then
            ns.RefreshTracker()
        end
    end)
end
ns.QueueRefresh = QueueRefresh

local function StartRetry()
    if retryTicker then
        return
    end
    local tries = 0
    retryTicker = C_Timer.NewTicker(1, function()
        tries = tries + 1
        local left = false
        for id in pairs(pending) do
            if C_Item.GetItemNameByID(id) then
                pending[id] = nil
            else
                left = true
                C_Item.RequestLoadItemDataByID(id)
            end
        end
        if not left or tries >= 60 then
            retryTicker:Cancel()
            retryTicker = nil
        end
        QueueRefresh()
    end)
end

function ns.ItemName(id)
    local name = C_Item.GetItemNameByID(id)
    if name then
        return name
    end
    if not pending[id] then
        pending[id] = true
        C_Item.RequestLoadItemDataByID(id)
        StartRetry()
    end
    return L["LOADING"]
end

function ns.ItemIcon(id)
    return C_Item.GetItemIconByID(id) or 134400
end

function ns.ItemQualityColor(id)
    local q = C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id)
    if q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q] then
        local c = ITEM_QUALITY_COLORS[q]
        return c.r, c.g, c.b
    end
    return 0.9, 0.9, 0.9
end

function ns.ItemLink(id)
    local _, link = C_Item.GetItemInfo(id)
    return link
end

function ns.Count(id)
    return C_Item.GetItemCount(id, true) or 0
end

-- Quest titles come from the game (player's language) once loaded.
local questPending = {}
function ns.QuestTitle(id, fallback)
    local title = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)
    if title and title ~= "" then
        return title
    end
    if not questPending[id] and C_QuestLog and C_QuestLog.RequestLoadQuestByID then
        questPending[id] = true
        C_QuestLog.RequestLoadQuestByID(id)
    end
    return fallback or L["LOADING"]
end

function ns.QuestDone(id)
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        return C_QuestLog.IsQuestFlaggedCompleted(id)
    end
    return IsQuestFlaggedCompleted and IsQuestFlaggedCompleted(id) or false
end

----------------------------------------------------------------------
-- Reputation of the character
----------------------------------------------------------------------

-- name, standing (1-8), value (from Neutral = 0), or nil when unknown.
function ns.RepState(fid)
    if C_Reputation and C_Reputation.GetFactionDataByID then
        local ok, data = pcall(C_Reputation.GetFactionDataByID, fid)
        if ok and type(data) == "table" and data.name and data.name ~= "" then
            return data.name, data.reaction, data.currentStanding
        end
    end
    if GetFactionInfoByID then
        local ok, n, _, s, _, _, v = pcall(GetFactionInfoByID, fid)
        if ok and n and n ~= "" then
            return n, s, v
        end
    end
end

function ns.FactionName(fid)
    local name = ns.RepState(fid)
    if name then
        return name
    end
    local f = ns.FACTIONS[fid]
    return f and (ns.LANG == "fr" and f.fr or f.en) or tostring(fid)
end

-- Standing and value, counted from Neutral when the faction is unknown.
function ns.Standing(fid)
    local _, standing, value = ns.RepState(fid)
    if not standing or not value then
        return 4, 0, false
    end
    return standing, value, true
end

function ns.NextStanding(fid)
    local standing = ns.Standing(fid)
    if standing >= 8 then
        return nil
    end
    return standing + 1
end

-- Reputation still needed for a standing (4 Neutral ... 8 Exalted).
function ns.Missing(fid, target)
    local standing, value = ns.Standing(fid)
    if not target or standing >= target then
        return 0
    end
    return math.max(0, FLOOR[target] - value)
end

-- Progress inside the current standing: done, size.
function ns.Progress(fid)
    local standing, value = ns.Standing(fid)
    if standing >= 8 then
        return 1, 1
    end
    local low, high = FLOOR[standing], FLOOR[standing + 1] or TOP
    return value - low, high - low
end

-- Goal chosen for a faction, or the next standing.
function ns.Target(fid)
    local t = ns.charDB.targets[fid]
    local standing = ns.Standing(fid)
    if t and t > standing then
        return t
    end
    return ns.NextStanding(fid)
end

----------------------------------------------------------------------
-- Professions of the character (for "for your profession")
----------------------------------------------------------------------

-- Skill line -> profession spell (its name, in the player's language).
local PROF_SPELL = {
    [164] = 2018, [165] = 2108, [171] = 2259, [182] = 2366, [185] = 2550, [186] = 2575,
    [197] = 3908, [202] = 4036, [129] = 3273, [333] = 7411, [356] = 7620, [393] = 8613,
}

local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then
        return C_Spell.GetSpellName(id)
    end
    return GetSpellInfo and (GetSpellInfo(id))
end

local skills = {}
function ns.UpdateSkills()
    wipe(skills)
    if GetProfessions and GetProfessionInfo then
        local list = { GetProfessions() }
        for i = 1, select("#", GetProfessions()) do
            local index = list[i]
            if index then
                local _, _, _, _, _, _, line = GetProfessionInfo(index)
                if line then
                    skills[line] = true
                end
            end
        end
    end
    if GetNumSkillLines and GetSkillLineInfo then
        local byName = {}
        for line, spell in pairs(PROF_SPELL) do
            local name = SpellName(spell)
            if name then
                byName[name] = line
            end
        end
        for i = 1, GetNumSkillLines() do
            local name, isHeader = GetSkillLineInfo(i)
            if not isHeader and name and byName[name] then
                skills[byName[name]] = true
            end
        end
    end
end

-- true / false for a recipe's profession, nil when the item is no recipe.
function ns.HasProfession(line)
    if not line or not PROF_SPELL[line] then
        return nil
    end
    return skills[line] == true
end

----------------------------------------------------------------------
-- Can the player's class wear or wield it?
----------------------------------------------------------------------

local ARMOR = { [1] = "CLOTH", [2] = "LEATHER", [3] = "MAIL", [4] = "PLATE" }
local ARMOR_OK = {
    CLOTH = true,
    LEATHER = { WARRIOR = 1, PALADIN = 1, HUNTER = 1, ROGUE = 1, SHAMAN = 1, DRUID = 1 },
    MAIL = { WARRIOR = 1, PALADIN = 1, HUNTER = 1, SHAMAN = 1 },
    PLATE = { WARRIOR = 1, PALADIN = 1 },
}
local WEAPONS = {
    WARRIOR = { [0]=1, [1]=1, [4]=1, [5]=1, [6]=1, [7]=1, [8]=1, [10]=1, [13]=1, [15]=1, [2]=1, [3]=1, [18]=1, [16]=1 },
    PALADIN = { [0]=1, [1]=1, [4]=1, [5]=1, [6]=1, [7]=1, [8]=1 },
    HUNTER = { [0]=1, [1]=1, [6]=1, [7]=1, [8]=1, [10]=1, [13]=1, [15]=1, [2]=1, [3]=1, [18]=1, [16]=1 },
    ROGUE = { [4]=1, [7]=1, [13]=1, [15]=1, [2]=1, [3]=1, [18]=1, [16]=1 },
    PRIEST = { [4]=1, [10]=1, [15]=1, [19]=1 },
    SHAMAN = { [0]=1, [1]=1, [4]=1, [5]=1, [10]=1, [13]=1, [15]=1 },
    MAGE = { [7]=1, [10]=1, [15]=1, [19]=1 },
    WARLOCK = { [7]=1, [10]=1, [15]=1, [19]=1 },
    DRUID = { [4]=1, [5]=1, [10]=1, [13]=1, [15]=1 },
}
local SHIELD_OK = { WARRIOR = 1, PALADIN = 1, SHAMAN = 1 }
local RELIC_CLASS = { [7] = "PALADIN", [8] = "DRUID", [9] = "SHAMAN" }

function ns.Usable(id)
    local _, _, _, equipLoc, _, classID, subclassID = C_Item.GetItemInfoInstant(id)
    if not classID then
        return true
    end
    local class = ns.PlayerClass()
    if classID == 2 then
        local w = WEAPONS[class]
        return w == nil or w[subclassID] ~= nil
    elseif classID == 4 then
        if subclassID == 6 then
            return SHIELD_OK[class] ~= nil
        end
        if RELIC_CLASS[subclassID] then
            return RELIC_CLASS[subclassID] == class
        end
        local kind = ARMOR[subclassID]
        if not kind or equipLoc == "INVTYPE_CLOAK" then
            return true
        end
        local ok = ARMOR_OK[kind]
        return ok == true or (type(ok) == "table" and ok[class] ~= nil)
    end
    return true
end

----------------------------------------------------------------------
-- What is left to do for a faction
----------------------------------------------------------------------

-- One-time quests not done yet: count, reputation, { [zone] = { n, rep } }.
function ns.QuestsLeft(f)
    local n, rep, zones = 0, 0, {}
    local q = f.quests
    if not q then
        return 0, 0, zones
    end
    for i = 1, #q, 4 do
        local id, r, side, zone = q[i], q[i + 1], q[i + 2], q[i + 3]
        if r > 0 and (side == 0 or (side == 1 and ns.PlayerSide() ~= "H") or (side == 2 and ns.PlayerSide() ~= "A"))
            and not ns.QuestDone(id) then
            n, rep = n + 1, rep + r
            local z = zones[zone] or { 0, 0 }
            z[1], z[2] = z[1] + 1, z[2] + r
            zones[zone] = z
        end
    end
    return n, rep, zones
end

-- A hand-in: how many times to reach the goal, items needed and owned.
function ns.TurnInPlan(t, missing)
    local times = t.rep > 0 and math.ceil(missing / t.rep) or 0
    if t.once then
        times = math.min(times, ns.QuestDone(t.q or 0) and 0 or 1)
    end
    local items = {}
    for _, e in ipairs(t.items or {}) do
        local need = e[2] * times
        local have = ns.Count(e[1])
        items[#items + 1] = { id = e[1], per = e[2], need = need, have = have, missing = math.max(0, need - have) }
    end
    return times, items
end

----------------------------------------------------------------------
-- Map waypoint for an NPC
----------------------------------------------------------------------

function ns.Waypoint(npcID)
    local n = ns.NPCS[npcID]
    if not n or not n[2] then
        return
    end
    local name, map, x, y = n[1], n[2], n[3], n[4]
    local zone = ns.MapName(map)
    if TomTom and TomTom.AddWaypoint then
        pcall(TomTom.AddWaypoint, TomTom, map, x / 100, y / 100, { title = name })
    end
    if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates
        and C_Map.CanSetUserWaypointOnMap and C_Map.CanSetUserWaypointOnMap(map) then
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x / 100, y / 100))
        if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
            C_SuperTrack.SetSuperTrackedUserWaypoint(true)
        end
        ns.Print(string.format(L["WAYPOINT_SET"], name, zone, x, y))
    else
        ns.Print(string.format(L["WAYPOINT_NONE"], name, zone, x, y))
    end
end

function ns.NpcPlace(npcID)
    local n = ns.NPCS[npcID]
    if not n then
        return "?", nil
    end
    if n[2] then
        return n[1], string.format("%s %.0f, %.0f", ns.MapName(n[2]), n[3], n[4])
    end
    if n[5] and n[5] > 0 then
        return n[1], ns.AreaName(n[5])
    end
    return n[1], nil
end

----------------------------------------------------------------------
-- Saved data: settings, goals, characters
----------------------------------------------------------------------

local function InitDB()
    ns.wasInstalled = ReputationPathDB ~= nil
    ReputationPathDB = ReputationPathDB or {}
    ReputationPathCharDB = ReputationPathCharDB or {}
    ns.db, ns.charDB = ReputationPathDB, ReputationPathCharDB
    ns.db.chars = ns.db.chars or {}
    ns.charDB.targets = ns.charDB.targets or {}
    ns.charDB.pinned = ns.charDB.pinned or {}
    if ns.db.gainMsg == nil then ns.db.gainMsg = true end
    if ns.db.classOnly == nil then ns.db.classOnly = true end
    if ns.db.tracker == nil then ns.db.tracker = true end
    if ns.db.hideExalted == nil then ns.db.hideExalted = false end
    if ns.db.tooltip == nil then ns.db.tooltip = true end
end

-- Snapshot of this character's reputations, for the Characters page.
function ns.SaveSnapshot()
    local _, class = UnitClass("player")
    local reps = {}
    for fid in pairs(ns.FACTIONS) do
        local _, standing, value = ns.RepState(fid)
        if standing and value then
            reps[fid] = value
        end
    end
    ns.db.chars[ns.CharKey()] = { class = class, side = ns.PlayerSide(), reps = reps, t = time() }
end

function ns.IsPinned(fid)
    for _, p in ipairs(ns.charDB.pinned) do
        if p == fid then
            return true
        end
    end
    return false
end

function ns.TogglePin(fid)
    local list = ns.charDB.pinned
    for i, p in ipairs(list) do
        if p == fid then
            table.remove(list, i)
            QueueRefresh()
            return
        end
    end
    if #list >= 3 then
        ns.Print(L["PIN_FULL"])
        return
    end
    list[#list + 1] = fid
    QueueRefresh()
end

-- Chat message after a gain with a pinned faction.
local last = {}
local function CheckGains()
    for _, fid in ipairs(ns.charDB.pinned) do
        local standing, value, known = ns.Standing(fid)
        local before = last[fid]
        if known and before and value > before[2] and ns.db.gainMsg then
            local target = ns.Target(fid)
            if standing > before[1] then
                ns.Print(string.format(L["GAIN_REACHED"], ns.FactionName(fid), ns.StandingName(standing)))
            elseif target then
                ns.Print(string.format(L["GAIN_LEFT"], ns.FactionName(fid), Num(ns.Missing(fid, target)), ns.StandingName(target)))
            end
        end
        last[fid] = { standing, value }
    end
end

-- Factions in groups, sorted by name in the player's language.
local GROUP_ORDER = { new = 1, world = 2, city = 3, pvp = 4 }
function ns.SortFactions()
    ns.FACTION_ORDER = {}
    local names = {}
    for fid in pairs(ns.FACTIONS) do
        ns.FACTION_ORDER[#ns.FACTION_ORDER + 1] = fid
        names[fid] = ns.FactionName(fid)
    end
    table.sort(ns.FACTION_ORDER, function(a, b)
        local ga, gb = GROUP_ORDER[ns.FACTIONS[a].g] or 9, GROUP_ORDER[ns.FACTIONS[b].g] or 9
        if ga ~= gb then
            return ga < gb
        end
        return names[a] < names[b]
    end)
end

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------

local repTimer
local eventFrame = CreateFrame("Frame")
for _, event in ipairs({
    "ADDON_LOADED", "PLAYER_LOGIN", "UPDATE_FACTION", "QUEST_TURNED_IN", "BAG_UPDATE_DELAYED",
    "PLAYERBANKSLOTS_CHANGED", "SKILL_LINES_CHANGED", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT",
    "QUEST_DATA_LOAD_RESULT",
}) do
    pcall(eventFrame.RegisterEvent, eventFrame, event)
end

eventFrame:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "ADDON_LOADED" then
        if arg1 == addonName then
            InitDB()
        end
        return
    end
    if not ns.db then
        return
    end
    if event == "PLAYER_LOGIN" then
        ns.SortFactions()
        ns.UpdateSkills()
        if ns.HookTooltips then
            ns.HookTooltips()
        end
        C_Timer.After(3, function()
            ns.SaveSnapshot()
            CheckGains()
            if ns.UpdateTracker then
                ns.UpdateTracker()
            end
            if ns.CheckNews then
                ns.CheckNews()
            end
        end)
    elseif event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
        local id = tonumber(arg1)
        if id and pending[id] then
            if event == "GET_ITEM_INFO_RECEIVED" or arg2 then
                pending[id] = nil
            end
            QueueRefresh()
        end
    elseif event == "QUEST_DATA_LOAD_RESULT" then
        if arg1 and questPending[arg1] then
            questPending[arg1] = nil
            QueueRefresh()
        end
    elseif event == "SKILL_LINES_CHANGED" then
        ns.UpdateSkills()
        QueueRefresh()
    elseif event == "UPDATE_FACTION" then
        if repTimer then
            repTimer:Cancel()
        end
        repTimer = C_Timer.NewTimer(0.5, function()
            repTimer = nil
            CheckGains()
            ns.SaveSnapshot()
            QueueRefresh()
        end)
    else
        QueueRefresh()
    end
end)

----------------------------------------------------------------------
-- Slash commands and addon compartment
----------------------------------------------------------------------

SLASH_REPUTATIONPATH1 = "/reppath"
SLASH_REPUTATIONPATH2 = "/cheminrep"
SLASH_REPUTATIONPATH3 = "/reputationpath"
SlashCmdList["REPUTATIONPATH"] = function(msg)
    msg = strlower(strtrim(msg or ""))
    if msg == "reset" then
        ns.ResetPosition()
        if ns.ResetTrackerPosition then
            ns.ResetTrackerPosition()
        end
        if ns.ResetNewsPosition then
            ns.ResetNewsPosition()
        end
        ns.Print(L["RESET_DONE"])
    elseif msg == "minimap" or msg == "minicarte" then
        local m = ns.db.minimap or {}
        ns.SetMinimapButtonShown(m.hide == true)
    elseif msg == "news" or msg == "nouveautes" or msg == "nouveautés" then
        ns.ToggleNews()
    elseif msg == "help" or msg == "aide" or msg == "?" then
        ns.Print(L["HELP"])
    else
        ns.ToggleWindow()
    end
end

function ReputationPath_OnAddonCompartmentClick()
    ns.ToggleWindow()
end

----------------------------------------------------------------------
-- Minimap button and settings page (Options.lua)
----------------------------------------------------------------------

ns.OPTIONS = {
    logo = "Interface\\AddOns\\" .. addonName .. "\\Media\\Logo",
    angle = 165,
    checks = {
        { "OPT_GAIN_MSG", function() return ns.db.gainMsg end, function(v) ns.db.gainMsg = v end },
        { "OPT_CLASS_ONLY", function() return ns.db.classOnly end,
            function(v) ns.db.classOnly = v; QueueRefresh() end },
        { "OPT_TRACKER", function() return ns.db.tracker end,
            function(v) ns.db.tracker = v; if ns.UpdateTracker then ns.UpdateTracker() end end },
        { "OPT_TOOLTIP", function() return ns.db.tooltip end, function(v) ns.db.tooltip = v end },
        { "OPT_NEWS", function() return not ns.db.newsOff end, function(v) ns.db.newsOff = not v end },
    },
}
