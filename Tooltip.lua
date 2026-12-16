local addonName, ns = ...
local L = ns.L

----------------------------------------------------------------------
-- Item tooltips: an item handed in for reputation shows the faction,
-- the reputation it brings (per item or per batch), the NPC and zone to
-- hand it to, and the character's standing with that faction.
--
-- Bags, bank, auction house, chat links and comparison tooltips all go
-- through the same hook. Nothing is added twice to one tooltip, and no
-- price is shown (Gold Rush already adds it to the same tooltip).
----------------------------------------------------------------------

local GOLD = { 0.86, 0.69, 0.40 }
local MUTED = { 0.70, 0.70, 0.72 }
local GREEN = { 0.50, 0.83, 0.42 }
local LOGO = "|TInterface\\AddOns\\" .. addonName .. "\\Media\\Logo:14:14|t "

-- itemID -> { { fid, turn }, ... }, built on first use.
local index

local function BuildIndex()
    index = {}
    for fid, f in pairs(ns.FACTIONS) do
        for _, t in ipairs(f.turn or {}) do
            local seen = {}
            for _, e in ipairs(t.items or {}) do
                local id = e[1]
                if id and not seen[id] then
                    seen[id] = true
                    index[id] = index[id] or {}
                    table.insert(index[id], { fid = fid, t = t })
                end
            end
        end
    end
end

function ns.TurnInsForItem(itemID)
    if not index then
        BuildIndex()
    end
    return index[itemID]
end

-- How many of this item one hand-in takes.
local function PerTurn(t, itemID)
    for _, e in ipairs(t.items) do
        if e[1] == itemID then
            return e[2]
        end
    end
    return 1
end

-- Hand-ins the character can still do (right side, quest not done).
local function Open(fid, t)
    local f = ns.FACTIONS[fid]
    if not ns.SideOK(f.side) or not ns.SideOK(t.side) then
        return false
    end
    -- A quest flagged as done cannot be handed in again (repeatable
    -- quests are never flagged).
    if t.q and ns.QuestDone(t.q) then
        return false
    end
    return true
end

-- How many times the items in the bags and bank allow this hand-in.
local function Possible(t)
    local n
    for _, e in ipairs(t.items) do
        local k = math.floor(ns.Count(e[1]) / math.max(1, e[2]))
        n = n and math.min(n, k) or k
    end
    return n or 0
end

-- Best hand-in of a faction for this item: the item alone first, then
-- the most reputation.
local function Better(a, b, itemID)
    local aloneA, aloneB = #a.items == 1, #b.items == 1
    if aloneA ~= aloneB then
        return aloneA
    end
    local ra = a.rep / PerTurn(a, itemID)
    local rb = b.rep / PerTurn(b, itemID)
    if ra ~= rb then
        return ra > rb
    end
    return a.rep > b.rep
end

local function RepText(t, itemID, span)
    local per = PerTurn(t, itemID)
    local rep = ns.Num(t.rep)
    local text
    if span then
        local n = #t.items - 1
        local key = n == 0 and "TT_REP_RANGE" or (n == 1 and "TT_REP_RANGE_COMBO1" or "TT_REP_RANGE_COMBO")
        text = string.format(L[key], rep, span[1], span[2], n)
    elseif #t.items > 1 then
        local n = #t.items - 1
        text = string.format(n == 1 and L["TT_REP_COMBO1"] or L["TT_REP_COMBO"], rep, per, n)
    elseif per > 1 then
        text = string.format(L["TT_REP_BATCH"], rep, per)
    else
        text = string.format(L["TT_REP_EACH"], rep)
    end
    if t.once then
        text = text .. " " .. L["TT_ONCE"]
    end
    return text
end

local function WhereText(t)
    if t.npc then
        local who, where = ns.NpcPlace(t.npc)
        where = where or (t.zone and ns.AreaName(t.zone))
        if where then
            return string.format(L["TT_TO_NPC"], who, where)
        end
        return string.format(L["TT_TO_NPC_NOZONE"], who)
    elseif t.zone then
        return string.format(L["TT_TO_ZONE"], ns.AreaName(t.zone))
    end
end

local function StandingColor(standing)
    local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[standing]
    if c then
        return c.r, c.g, c.b
    end
    return 1, 1, 1
end

local function AddFaction(tooltip, fid, t, others, itemID, span)
    local standing, value, known = ns.Standing(fid)
    local r, g, b = StandingColor(known and standing or 4)
    tooltip:AddDoubleLine(ns.FactionName(fid), RepText(t, itemID, span), r, g, b, 1, 1, 1)

    local where = WhereText(t)
    if where then
        tooltip:AddLine("   " .. where, MUTED[1], MUTED[2], MUTED[3])
    end

    local mine
    if not known then
        mine = L["TT_NOT_MET"]
    elseif standing >= 8 then
        mine = ns.StandingName(8) .. " " .. L["TT_MAX"]
    else
        local done, size = ns.Progress(fid)
        mine = string.format(L["STANDING_LINE"], ns.StandingName(standing), ns.Num(done), ns.Num(size))
    end
    tooltip:AddLine("   " .. string.format(L["TT_MINE"], mine), r, g, b)

    if span then
        tooltip:AddLine("   " .. L["TT_RANGE_NOTE"], MUTED[1], MUTED[2], MUTED[3])
    end
    if known and standing >= 8 then
        return
    end
    local times = span and 0 or Possible(t)
    if times > 0 then
        if t.once then
            times = 1
        end
        tooltip:AddLine("   " .. string.format(times == 1 and L["TT_CAN1"] or L["TT_CAN"], times, ns.Num(times * t.rep)), GREEN[1], GREEN[2], GREEN[3])
    end
    if others > 0 then
        tooltip:AddLine("   " .. string.format(others == 1 and L["TT_OTHERS1"] or L["TT_OTHERS"], others), MUTED[1], MUTED[2], MUTED[3])
    end
end

-- Lines already added to a tooltip, shared by all Aipickk addons:
-- tooltip.aipickkLines.reputation is set by whichever addon writes the
-- reputation lines first.
local cleared = {}

local function Mark(tooltip)
    if not cleared[tooltip] and tooltip.HookScript then
        cleared[tooltip] = true
        tooltip:HookScript("OnTooltipCleared", function(self)
            self.aipickkLines = nil
        end)
    end
    tooltip.aipickkLines = tooltip.aipickkLines or {}
    tooltip.aipickkLines.reputation = addonName
end

local function ItemIDFromTooltip(tooltip, data)
    if data and type(data.id) == "number" then
        return data.id
    end
    if tooltip.GetItem then
        local ok, _, link = pcall(tooltip.GetItem, tooltip)
        if ok and type(link) == "string" then
            return tonumber(link:match("item:(%d+)"))
        end
    end
end

function ns.AddTooltipLines(tooltip, data)
    if not ns.db or ns.db.tooltip == false or not tooltip then
        return
    end
    if tooltip.aipickkLines and tooltip.aipickkLines.reputation then
        return
    end
    local itemID = ItemIDFromTooltip(tooltip, data)
    local list = itemID and ns.TurnInsForItem(itemID)
    if not list then
        return
    end

    -- One block per faction: its best hand-in, the others counted.
    local best, all, order = {}, {}, {}
    for _, e in ipairs(list) do
        if Open(e.fid, e.t) then
            if not best[e.fid] then
                order[#order + 1] = e.fid
                best[e.fid], all[e.fid] = e.t, {}
            elseif Better(e.t, best[e.fid], itemID) then
                best[e.fid] = e.t
            end
            table.insert(all[e.fid], e.t)
        end
    end
    -- The same hand-in asking for more or fewer of the item depending on
    -- the standing (Argent Dawn insignia) is shown as a range.
    local range, count = {}, {}
    for _, fid in ipairs(order) do
        local b, lo, hi, same = best[fid], nil, nil, 0
        for _, t in ipairs(all[fid]) do
            if t.rep == b.rep and #t.items == #b.items then
                local per = PerTurn(t, itemID)
                lo, hi = math.min(lo or per, per), math.max(hi or per, per)
                same = same + 1
            end
        end
        if lo and hi and lo ~= hi then
            range[fid] = { lo, hi }
            count[fid] = #all[fid] - same
        else
            count[fid] = #all[fid] - 1
        end
    end
    if #order == 0 then
        return
    end
    Mark(tooltip)
    table.sort(order, function(a, b)
        local aloneA, aloneB = #best[a].items == 1, #best[b].items == 1
        if aloneA ~= aloneB then
            return aloneA
        end
        local ra, rb = best[a].rep / PerTurn(best[a], itemID), best[b].rep / PerTurn(best[b], itemID)
        if ra ~= rb then
            return ra > rb
        end
        return ns.FactionName(a) < ns.FactionName(b)
    end)

    tooltip:AddLine(" ")
    tooltip:AddLine(LOGO .. L["TITLE"], GOLD[1], GOLD[2], GOLD[3])
    for _, fid in ipairs(order) do
        AddFaction(tooltip, fid, best[fid], count[fid], itemID, range[fid])
    end
end

function ns.HookTooltips()
    local function Post(tooltip, data)
        local ok, err = pcall(ns.AddTooltipLines, tooltip, data)
        if not ok and geterrorhandler then
            geterrorhandler()(err)
        end
    end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, Post)
    else
        for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2 }) do
            if tooltip and tooltip.HookScript then
                tooltip:HookScript("OnTooltipSetItem", Post)
            end
        end
    end
end
