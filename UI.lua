local addonName, ns = ...
local L = ns.L

----------------------------------------------------------------------
-- Look: "Embassy seal". Deep plum velvet, brass trim and red wax. The
-- pages are pennants hanging from the top band, the factions a ledger on
-- the left. Title font: Alegreya SC (SIL Open Font License, see
-- Media\Fonts). If the font can't be loaded, the game's font is kept.
----------------------------------------------------------------------

local MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local TITLE_FONT = MEDIA .. "Fonts\\AlegreyaSC-Bold.ttf"
local BODY_FONT = STANDARD_TEXT_FONT

local C = {
    bg = { 0.067, 0.039, 0.067, 0.97 },
    band = { 0.110, 0.063, 0.098, 1.0 },
    ledger = { 0.051, 0.031, 0.051, 1.0 },
    card = { 0.125, 0.075, 0.110, 0.80 },
    cardBorder = { 0.36, 0.25, 0.22, 0.70 },
    brass = { 0.86, 0.69, 0.40, 1.0 },
    brassDim = { 0.55, 0.43, 0.26, 1.0 },
    ivory = { 0.95, 0.91, 0.82, 1.0 },
    text = { 0.86, 0.81, 0.74, 1.0 },
    muted = { 0.60, 0.54, 0.52, 1.0 },
    wax = { 0.70, 0.13, 0.20, 1.0 },
    plum = { 0.30, 0.15, 0.26, 1.0 },
    ok = { 0.52, 0.86, 0.52, 1.0 },
    warn = { 1.0, 0.74, 0.36, 1.0 },
    hover = { 1, 1, 1, 0.05 },
}
ns.COLORS = C

local WIDTH, HEIGHT = 900, 620
local HEADER_H = 62
local PENNANT_H = 54
local LIST_W = 250

local function Hex(c)
    return string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
end
ns.Hex = Hex

local function StandingColor(standing)
    local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[standing]
    if c then
        return { c.r, c.g, c.b, 1 }
    end
    return C.brass
end
ns.StandingColor = StandingColor

----------------------------------------------------------------------
-- Fonts. The game loads an addon font file in the background the first
-- time it is used: a text written before that can stay empty until
-- /reload. The file is loaded at once in a hidden text, and title texts
-- are switched to the game's font and back after the window opens (same
-- fix as the other Aipickk addons).
----------------------------------------------------------------------

local themed = setmetatable({}, { __mode = "k" })
local function SetFont(fs, size, title)
    local ok, done = pcall(fs.SetFont, fs, title and TITLE_FONT or BODY_FONT, size, "")
    if not ok or done == false then
        fs:SetFont(BODY_FONT, size, "")
        themed[fs] = nil
    elseif title then
        themed[fs] = size
    else
        themed[fs] = nil
    end
end

do
    local holder = CreateFrame("Frame", nil, UIParent)
    holder:SetSize(1, 1)
    holder:SetPoint("BOTTOMRIGHT", UIParent, "TOPLEFT", -200, 200)
    local fs = holder:CreateFontString(nil, "ARTWORK")
    local ok, done = pcall(fs.SetFont, fs, TITLE_FONT, 12, "")
    if ok and done ~= false then
        fs:SetText("Aa Éé 0123")
    end
end

local function Redraw()
    for fs, size in pairs(themed) do
        local text = fs:GetText()
        fs:SetFont(BODY_FONT, size, "")
        fs:SetText(text)
        pcall(fs.SetFont, fs, TITLE_FONT, size, "")
        fs:SetText(text)
    end
end

local function RedrawBurst()
    for _, t in ipairs({ 0, 0.5, 2, 5 }) do
        C_Timer.After(t, Redraw)
    end
end

ns.RedrawBurst = RedrawBurst

function ns.ThemeFont(fs, template)
    local _, size = fs:GetFont()
    SetFont(fs, size or 12, template == "GameFontNormalLarge")
end

local function Backdrop(f, bg, border)
    if not f.SetBackdrop then
        Mixin(f, BackdropTemplateMixin)
    end
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(unpack(bg))
    f:SetBackdropBorderColor(unpack(border or bg))
end
ns.Backdrop = Backdrop

local function NewText(parent, size, color, title, layer)
    local fs = parent:CreateFontString(nil, layer or "OVERLAY")
    SetFont(fs, size, title)
    fs:SetTextColor(unpack(color or C.text))
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    return fs
end
ns.NewText = NewText

----------------------------------------------------------------------
-- Window parts
----------------------------------------------------------------------

local frame, listScroll, listChild, detail, detailChild, emptyText
local pennants = {}
local listRows = {}
local page = "factions"
local selected

-- Pooled pieces of the detail pane, laid out from top to bottom.
local pools = {}
local used = {}
local y = 0
local CW -- width of the detail content

local function Acquire(kind, create)
    pools[kind] = pools[kind] or {}
    local f = table.remove(pools[kind])
    if not f then
        f = create()
        f.kind = kind
    end
    f:ClearAllPoints()
    f:Show()
    used[#used + 1] = f
    return f
end

local function ReleaseAll()
    for _, f in ipairs(used) do
        f:Hide()
        if f.SetScript and f.kind ~= "text" and f.kind ~= "tex" then
            f:SetScript("OnClick", nil)
        end
        table.insert(pools[f.kind], f)
    end
    wipe(used)
    y = 0
end

local function Gap(h)
    y = y + h
end

-- A line of text; returns the font string.
local function Line(text, size, color, x, w, title)
    local fs = Acquire("text", function() return NewText(detailChild, 12, C.text) end)
    SetFont(fs, size or 12, title)
    fs:SetTextColor(unpack(color or C.text))
    fs:SetWidth(w or (CW - (x or 0)))
    fs:SetWordWrap(true)
    fs:SetPoint("TOPLEFT", detailChild, "TOPLEFT", x or 0, -y)
    fs:SetText(text)
    y = y + fs:GetStringHeight() + 4
    return fs
end

local function Tex(x, w, h, color)
    local t = Acquire("tex", function() return detailChild:CreateTexture(nil, "ARTWORK") end)
    t:SetColorTexture(unpack(color))
    t:SetSize(w, h)
    t:SetPoint("TOPLEFT", detailChild, "TOPLEFT", x, -y)
    return t
end

-- Section title: a wax seal dot and a brass rule.
local function Section(text)
    Gap(10)
    local dot = Tex(0, 8, 8, C.wax)
    dot:SetPoint("TOPLEFT", detailChild, "TOPLEFT", 0, -(y + 5))
    Line(text, 15, C.brass, 14, nil, true)
    Tex(0, CW, 1, C.cardBorder)
    Gap(6)
end

local function Bar(x, w, done, size, color)
    Tex(x, w, 8, { 0, 0, 0, 0.45 })
    local frac = size > 0 and math.min(1, done / size) or 0
    if frac > 0 then
        Tex(x, math.max(1, w * frac), 8, color)
    end
    Gap(12)
end

local function ItemTooltip(self)
    if self.itemID then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(self.itemID)
        GameTooltip:Show()
    end
end

local function ItemClick(self)
    if self.itemID and IsModifiedClick("CHATLINK") then
        local link = ns.ItemLink(self.itemID)
        if link then
            ChatEdit_InsertLink(link)
        end
    elseif self.npc then
        ns.Waypoint(self.npc)
    end
end

local function NewItem()
    local b = CreateFrame("Button", nil, detailChild)
    b:SetHeight(34)
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints()
    b.hl:SetColorTexture(unpack(C.hover))
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(28, 28)
    b.icon:SetPoint("LEFT", 2, 0)
    b.name = NewText(b, 12, C.ivory)
    b.name:SetPoint("TOPLEFT", b.icon, "TOPRIGHT", 8, -1)
    b.name:SetWordWrap(false)
    b.sub = NewText(b, 10, C.muted)
    b.sub:SetPoint("TOPLEFT", b.name, "BOTTOMLEFT", 0, -3)
    b.sub:SetWordWrap(false)
    b.right = NewText(b, 11, C.muted)
    b.right:SetPoint("TOPRIGHT", -6, -3)
    b.right:SetJustifyH("RIGHT")
    b:SetScript("OnEnter", ItemTooltip)
    b:SetScript("OnLeave", GameTooltip_Hide)
    return b
end

-- Item with icon, name, a muted line under it and a tag on the right.
-- npc: clicking puts a waypoint on that NPC.
local function ItemRow(id, x, sub, right, dim, npc)
    local b = Acquire("item", NewItem)
    b:SetPoint("TOPLEFT", detailChild, "TOPLEFT", x, -y)
    b:SetWidth(CW - x)
    b.itemID, b.npc = id, npc
    b.icon:SetTexture(ns.ItemIcon(id))
    b.icon:SetDesaturated(dim and true or false)
    b.name:SetText(ns.ItemName(id))
    b.name:SetTextColor(ns.ItemQualityColor(id))
    b.name:SetWidth(CW - x - 150)
    b.sub:SetText(sub or "")
    b.sub:SetWidth(CW - x - 50)
    b.right:SetText(right or "")
    b:SetAlpha(dim and 0.55 or 1)
    b:SetScript("OnClick", ItemClick)
    y = y + 36
    return b
end

local function NewButton()
    local b = CreateFrame("Button", nil, detailChild, "BackdropTemplate")
    b:SetHeight(20)
    b.label = NewText(b, 11, C.text)
    b.label:SetPoint("CENTER", 0, 0)
    b.label:SetJustifyH("CENTER")
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints()
    b.hl:SetColorTexture(unpack(C.hover))
    return b
end

-- Small brass-edged button; on = filled with wax red. Doesn't move y.
local function Pill(text, x, yy, w, on, onClick, tip)
    local b = Acquire("pill", NewButton)
    b:SetPoint("TOPLEFT", detailChild, "TOPLEFT", x, -yy)
    b:SetWidth(w)
    Backdrop(b, on and C.wax or C.band, on and C.brass or C.cardBorder)
    b.label:SetText(text)
    b.label:SetTextColor(unpack(on and C.ivory or C.text))
    b:SetScript("OnClick", onClick)
    if tip then
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(tip, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", GameTooltip_Hide)
    else
        b:SetScript("OnEnter", nil)
        b:SetScript("OnLeave", nil)
    end
    return b
end

-- Clickable NPC name: a waypoint on the map.
local function NpcLine(npc, text, x, color)
    local b = Acquire("npc", function()
        local f = CreateFrame("Button", nil, detailChild)
        f.label = NewText(f, 12, C.text)
        f.label:SetPoint("TOPLEFT")
        f.hl = f:CreateTexture(nil, "HIGHLIGHT")
        f.hl:SetAllPoints()
        f.hl:SetColorTexture(unpack(C.hover))
        f:SetScript("OnEnter", function(self)
            local n = ns.NPCS[self.npc]
            if n and n[2] then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(L["CLICK_WAYPOINT"], 1, 1, 1)
                GameTooltip:Show()
            end
        end)
        f:SetScript("OnLeave", GameTooltip_Hide)
        return f
    end)
    b.label:SetWidth(CW - x)
    b.label:SetText(text)
    b.label:SetTextColor(unpack(color or C.text))
    local h = b.label:GetStringHeight()
    b:SetSize(math.min(CW - x, b.label:GetStringWidth() + 4), h)
    b:SetPoint("TOPLEFT", detailChild, "TOPLEFT", x, -y)
    b.npc = npc
    b:SetScript("OnClick", function() ns.Waypoint(npc) end)
    y = y + h + 4
end

----------------------------------------------------------------------
-- Faction page
----------------------------------------------------------------------

local function NpcText(npc)
    local name, place = ns.NpcPlace(npc)
    if place then
        return name .. Hex(C.muted) .. "  (" .. place .. ")|r"
    end
    return name
end

local function HeaderBlock(fid, f)
    local name = ns.FactionName(fid)
    local standing, value, known = ns.Standing(fid)
    local title = Line(name, 20, C.ivory, 0, CW - 120, true)
    if f.new then
        Line(Hex(C.wax) .. L["NEW_BADGE"] .. "|r  " .. Hex(C.muted) .. L["GROUP_" .. f.g] .. "|r", 10, C.muted)
    else
        Line(L["GROUP_" .. f.g], 10, C.muted)
    end
    local pinned = ns.IsPinned(fid)
    Pill(pinned and L["UNPIN"] or L["PIN"], CW - 110, 2, 110, pinned, function() ns.TogglePin(fid) end)
    Gap(4)
    if not known then
        Line(L["NOT_MET"], 12, C.muted)
    else
        local done, size = ns.Progress(fid)
        Line(string.format(L["STANDING_LINE"], ns.StandingName(standing), ns.Num(done), ns.Num(size)), 12,
            StandingColor(standing))
        Bar(0, CW, done, size, StandingColor(standing))
    end
    local target = ns.Target(fid)
    if not target then
        Line(L["EXALTED_DONE"], 12, C.ok)
        return nil
    end
    -- Goal: one pill per standing above the current one.
    local yy = y
    local t = Line(L["TARGET"], 12, C.text)
    local x = t:GetStringWidth() + 10
    for s = standing + 1, 8 do
        local on = s == target
        Pill(ns.StandingName(s), x, yy - 2, 86, on, function()
            ns.charDB.targets[fid] = s
            ns.RefreshUI()
        end)
        x = x + 90
    end
    y = math.max(y, yy + 22)
    Line(string.format(L["TO_NEXT"], Hex(C.ivory) .. ns.Num(ns.Missing(fid, target)) .. "|r", ns.StandingName(target)), 12,
        C.text)
    return target
end

local function QuartermasterBlock(f)
    Section(L["SEC_QM"])
    if not f.qm or #f.qm == 0 then
        Line(L["QM_NONE"], 12, C.muted)
        return
    end
    for _, npc in ipairs(f.qm) do
        NpcLine(npc, NpcText(npc), 0, C.ivory)
    end
end

local function HowBlock(fid, f, target)
    Section(L["SEC_HOW"])
    local missing = target and ns.Missing(fid, target) or 0
    local standing = ns.Standing(fid)
    local any = false

    -- 1. One-time quests (usually the fastest).
    local n, rep, zones = ns.QuestsLeft(f)
    if f.quests and #f.quests > 0 then
        any = true
        if n == 0 then
            Line(L["HOW_QUESTS_DONE"], 12, C.ok)
        else
            Line(string.format(L["HOW_QUESTS"], n, ns.Num(rep)), 12, C.ivory)
            local list = {}
            for zone, z in pairs(zones) do
                list[#list + 1] = { zone, z[1], z[2] }
            end
            table.sort(list, function(a, b) return a[3] > b[3] end)
            for i = 1, math.min(4, #list) do
                local e = list[i]
                local zoneName = e[1] == 0 and L["ZONE_OTHER"] or ns.AreaName(e[1])
                Line(string.format(L["HOW_QUESTS_ZONE"], zoneName, e[2], ns.Num(e[3])), 11, C.muted, 14)
            end
        end
        Gap(4)
    end

    -- 2. Hand-ins, best reputation first (10 shown, the others counted).
    local turnShown, turnMore = 0, 0
    for _, t in ipairs(f.turn or {}) do
        local open = ns.SideOK(t.side) and not (t.once and t.q and ns.QuestDone(t.q))
        if open then
            any = true
            turnShown = turnShown + 1
            if turnShown > 10 then
                turnMore = turnMore + 1
                open = false
            end
        end
        if open then
            local who, where = L["HOW_TURNIN_NOSTART"], "?"
            if t.npc then
                who, where = ns.NpcPlace(t.npc)
                where = where or ns.AreaName(t.zone)
            elseif t.zone then
                where = ns.AreaName(t.zone)
            end
            local head
            if t.npc then
                head = string.format(t.once and L["HOW_TURNIN_ONCE"] or L["HOW_TURNIN"], who, where, ns.Num(t.rep))
            else
                head = string.format(t.once and L["HOW_TURNIN_ZONE_ONCE"] or L["HOW_TURNIN_ZONE"], where, ns.Num(t.rep))
            end
            if t.npc then
                NpcLine(t.npc, head, 0, C.ivory)
            else
                Line(head, 12, C.ivory)
            end
            local times, items = ns.TurnInPlan(t, missing)
            if #items == 0 and target and times > 0 then
                Line(string.format(L["HOW_REPEAT_NEED"], times, ns.StandingName(target)), 11, C.muted, 14)
            end
            for _, it in ipairs(items) do
                local sub
                if target and times > 0 then
                    sub = string.format(L["HOW_TURNIN_NEED"], ns.StandingName(target), times, it.need,
                        ns.ItemName(it.id), it.missing)
                end
                ItemRow(it.id, 14, sub, "x" .. it.per, false)
            end
            if target and times > 0 then
                local cost, priced = 0, true
                for _, it in ipairs(items) do
                    if it.missing > 0 then
                        local p = ns.AuctionPrice(it.id)
                        if p then
                            cost = cost + p * it.missing
                        else
                            priced = false
                        end
                    end
                end
                if cost > 0 and priced then
                    Line(string.format(L["HOW_TURNIN_COST"], ns.Money(cost)), 11, C.warn, 14)
                end
            end
            Gap(4)
        end
    end

    if turnMore > 0 then
        Line(string.format(L["HOW_TURNIN_MORE"], turnMore), 11, C.muted)
        Gap(4)
    end

    -- 3. Monsters, best reputation first, only while they still give some.
    local shown = 0
    for _, k in ipairs(f.kills or {}) do
        if not k.cap or standing < k.cap then
            any = true
            shown = shown + 1
            if shown <= 6 then
                local names = {}
                for i = 1, math.min(2, #k.npcs) do
                    names[#names + 1] = (ns.NPCS[k.npcs[i]] or { "?" })[1]
                end
                local who = table.concat(names, ", ")
                local more = k.more or (#k.npcs - 2)
                if more > 0 then
                    who = who .. " " .. string.format(L["HOW_KILL_MORE"], more)
                end
                who = ns.AreaName(k.z) .. " : " .. who
                local text
                if k.rep == 0 then
                    text = string.format(L["HOW_KILL_UNKNOWN"], who, k.lv)
                elseif k.cap then
                    text = string.format(L["HOW_KILL_CAP"], who, k.lv, ns.Num(k.rep), ns.StandingName(k.cap))
                else
                    text = string.format(L["HOW_KILL"], who, k.lv, ns.Num(k.rep))
                end
                Line(text, 12, C.text)
                if target and missing > 0 and k.rep > 0 then
                    local upTo = k.cap and math.min(target, k.cap) or target
                    local need = math.ceil(ns.Missing(fid, upTo) / k.rep)
                    Line(string.format(L["HOW_KILL_NEED"], need, ns.StandingName(upTo)), 11, C.muted, 14)
                end
            end
        end
    end

    -- 4. Notes kept from the profession assistants.
    for _, note in ipairs(f.notes or {}) do
        any = true
        local zones = {}
        for i, z in ipairs(note.z or {}) do
            zones[i] = ns.AreaName(z)
        end
        Line(string.format(L["NOTE_" .. note.k], unpack(zones)), 12, C.text)
    end
    if f.commerce then
        any = true
        Line(L["HOW_COMMERCE"], 12, C.text)
    end
    if not any then
        Line(L["HOW_NOTHING"], 12, C.muted)
    end
end

local function RewardSub(r)
    local parts = {}
    if r.v then
        local name, place = ns.NpcPlace(r.v)
        parts[#parts + 1] = place and string.format(L["REW_FROM"], name, place) or name
        if r.after then
            parts[#parts + 1] = L["REW_AFTER_" .. r.after] or L["REW_QUEST"]
        end
    elseif r.q then
        parts[#parts + 1] = L["REW_QUEST"]
    end
    local has = ns.HasProfession(r.skill)
    if has == true then
        parts[#parts + 1] = Hex(C.ok) .. L["REW_YOUR_PROF"] .. "|r"
    elseif has == false then
        parts[#parts + 1] = L["REW_OTHER_PROF"]
    end
    return table.concat(parts, "  ·  ")
end

local function RewardsBlock(fid, f)
    Section(L["SEC_REWARDS"])
    if not f.rewards or #f.rewards == 0 then
        Line(L["REW_NONE"], 12, C.muted)
        return
    end
    local standing = ns.Standing(fid)
    local hidden = 0
    for s = 4, 8 do
        local first = true
        for _, r in ipairs(f.rewards) do
            if r.st == s then
                local usable = ns.Usable(r.id)
                if ns.db.classOnly and not usable then
                    hidden = hidden + 1
                else
                    if first then
                        first = false
                        Gap(4)
                        local state
                        if standing >= s then
                            state = Hex(C.ok) .. L["REW_REACHED"] .. "|r"
                        else
                            state = Hex(C.muted) .. string.format(L["REW_MISSING"], ns.Num(ns.Missing(fid, s))) .. "|r"
                        end
                        Line(Hex(StandingColor(s)) .. ns.StandingName(s) .. "|r   " .. state, 13, C.ivory, 0, nil, true)
                    end
                    local dim = ns.HasProfession(r.skill) == false or not usable
                    ItemRow(r.id, 0, RewardSub(r), nil, dim, r.v)
                end
            end
        end
    end
    if hidden > 0 then
        Gap(4)
        Line(string.format(L["REW_HIDDEN"], hidden), 11, C.muted)
    end
end

local function LinksBlock(fid, f)
    local hasRecipe = false
    for _, r in ipairs(f.rewards or {}) do
        if r.skill then
            hasRecipe = true
        end
    end
    if fid ~= 2819 and not hasRecipe then
        return
    end
    Section(L["SEC_LINKS"])
    if fid == 2819 then
        local loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("RaidPath")
        if loaded and RaidPath_OnAddonCompartmentClick then
            Line(L["LINK_RAIDPATH"], 12, C.text)
            Pill(L["LINK_RAIDPATH_OPEN"], 0, y, 160, false, function() RaidPath_OnAddonCompartmentClick() end)
            Gap(26)
        else
            Line(L["LINK_RAIDPATH_GET"], 12, C.text)
        end
    end
    if hasRecipe then
        Line(L["LINK_RECIPES"], 12, C.text)
    end
end

local function FactionPage()
    local fid = selected
    local f = fid and ns.FACTIONS[fid]
    if not f then
        return
    end
    local target = HeaderBlock(fid, f)
    if f.empty then
        Gap(8)
        Line(L["NO_DATA"], 12, C.muted)
        return
    end
    QuartermasterBlock(f)
    if target then
        HowBlock(fid, f, target)
    end
    RewardsBlock(fid, f)
    LinksBlock(fid, f)
end

----------------------------------------------------------------------
-- Goals page
----------------------------------------------------------------------

-- First thing to do for a faction, as a short text.
function ns.NextAction(fid)
    local f = ns.FACTIONS[fid]
    if not f then
        return nil
    end
    local n, rep, zones = ns.QuestsLeft(f)
    if n > 0 then
        local best, bestRep = nil, 0
        for zone, z in pairs(zones) do
            if z[2] > bestRep then
                best, bestRep = zone, z[2]
            end
        end
        return string.format(L["HOW_QUESTS_ZONE"], best == 0 and L["ZONE_OTHER"] or ns.AreaName(best), zones[best][1],
            ns.Num(bestRep))
    end
    for _, t in ipairs(f.turn or {}) do
        if ns.SideOK(t.side) and not (t.once and t.q and ns.QuestDone(t.q)) and t.items and t.items[1] then
            return string.format(L["HOW_TURNIN_ITEMS"], t.items[1][2], ns.ItemName(t.items[1][1]), ns.Count(t.items[1][1]))
        end
    end
    local standing = ns.Standing(fid)
    for _, k in ipairs(f.kills or {}) do
        if not k.cap or standing < k.cap then
            return ns.AreaName(k.z) .. " : " .. (ns.NPCS[k.npcs[1]] or { "?" })[1]
        end
    end
end

local function GoalsPage()
    Line(L["GOALS_HELP"], 12, C.text)
    Gap(6)
    local list = ns.charDB.pinned
    if #list == 0 then
        Line(L["GOALS_EMPTY"], 12, C.muted)
    end
    for _, fid in ipairs(list) do
        Gap(8)
        local standing, _, known = ns.Standing(fid)
        local yy = y
        Line(ns.FactionName(fid), 16, C.ivory, 0, CW - 200, true)
        Pill(L["GOALS_OPEN"], CW - 190, yy, 90, false, function()
            selected = fid
            ns.ShowPage("factions")
        end)
        Pill(L["UNPIN"], CW - 95, yy, 95, false, function() ns.TogglePin(fid) end)
        y = math.max(y, yy + 24)
        if known then
            local done, size = ns.Progress(fid)
            Line(string.format(L["STANDING_LINE"], ns.StandingName(standing), ns.Num(done), ns.Num(size)), 12,
                StandingColor(standing))
            Bar(0, CW, done, size, StandingColor(standing))
        else
            Line(L["NOT_MET"], 12, C.muted)
        end
        local target = ns.Target(fid)
        if target then
            Line(string.format(L["TO_NEXT"], ns.Num(ns.Missing(fid, target)), ns.StandingName(target)), 12, C.text)
            local nextText = ns.NextAction(fid)
            if nextText then
                Line(string.format(L["GOALS_NEXT"], nextText), 11, C.muted)
            end
        else
            Line(L["EXALTED_DONE"], 12, C.ok)
        end
    end
    Gap(14)
    Pill(L["GOALS_TRACKER"], 0, y, 180, ns.db.tracker, function()
        ns.db.tracker = not ns.db.tracker
        if ns.UpdateTracker then
            ns.UpdateTracker()
        end
        ns.RefreshUI()
    end)
    Gap(26)
end

----------------------------------------------------------------------
-- Characters page
----------------------------------------------------------------------

local function ShortStanding(value)
    local s = 1
    for i = 8, 1, -1 do
        if value >= ns.FLOOR[i] then
            s = i
            break
        end
    end
    return s
end

local function CharsPage()
    Line(L["CHARS_HELP"], 12, C.text)
    Gap(6)
    local chars = {}
    for key, c in pairs(ns.db.chars) do
        chars[#chars + 1] = { key = key, c = c }
    end
    if #chars == 0 then
        Line(L["CHARS_NONE"], 12, C.muted)
        return
    end
    table.sort(chars, function(a, b) return (a.c.t or 0) > (b.c.t or 0) end)
    while #chars > 6 do
        table.remove(chars)
    end
    local nameW = 200
    local colW = math.floor((CW - nameW) / #chars)
    local yy = y
    for i, e in ipairs(chars) do
        local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[e.c.class]
        local fs = Line(e.key:match("^[^-]+") or e.key, 11, cc and { cc.r, cc.g, cc.b, 1 } or C.ivory,
            nameW + (i - 1) * colW, colW - 4)
        y = yy
        fs:SetWordWrap(false)
    end
    y = yy + 18
    Tex(0, CW, 1, C.cardBorder)
    Gap(4)
    for _, fid in ipairs(ns.FACTION_ORDER) do
        local any = false
        for _, e in ipairs(chars) do
            if e.c.reps and e.c.reps[fid] then
                any = true
            end
        end
        if any then
            local row = y
            local fs = Line(ns.FactionName(fid), 11, C.text, 0, nameW - 6)
            fs:SetWordWrap(false)
            for i, e in ipairs(chars) do
                local v = e.c.reps and e.c.reps[fid]
                y = row
                if v then
                    local s = ShortStanding(v)
                    Line(ns.StandingName(s), 11, StandingColor(s), nameW + (i - 1) * colW, colW - 4)
                else
                    Line("-", 11, C.muted, nameW + (i - 1) * colW, colW - 4)
                end
            end
            y = row + 17
        end
    end
end

----------------------------------------------------------------------
-- Faction ledger (left list)
----------------------------------------------------------------------

local function ShownFactions()
    local list = {}
    local lastGroup
    for _, fid in ipairs(ns.FACTION_ORDER) do
        local f = ns.FACTIONS[fid]
        if ns.SideOK(f.side) then
            local standing = ns.Standing(fid)
            if not (ns.db.hideExalted and standing >= 8) then
                if f.g ~= lastGroup then
                    list[#list + 1] = { header = f.g }
                    lastGroup = f.g
                end
                list[#list + 1] = { fid = fid }
            end
        end
    end
    return list
end

local function ListRow(i)
    local b = listRows[i]
    if b then
        return b
    end
    b = CreateFrame("Button", nil, listChild)
    b:SetSize(LIST_W - 18, 30)
    b:SetPoint("TOPLEFT", 4, -(i - 1) * 30)
    b.sel = b:CreateTexture(nil, "BACKGROUND")
    b.sel:SetAllPoints()
    b.sel:SetColorTexture(C.wax[1], C.wax[2], C.wax[3], 0.22)
    b.mark = b:CreateTexture(nil, "ARTWORK")
    b.mark:SetPoint("TOPLEFT")
    b.mark:SetPoint("BOTTOMLEFT")
    b.mark:SetWidth(3)
    b.mark:SetColorTexture(unpack(C.wax))
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints()
    b.hl:SetColorTexture(unpack(C.hover))
    b.name = NewText(b, 12, C.text)
    b.name:SetPoint("TOPLEFT", 10, -4)
    b.name:SetWidth(LIST_W - 100)
    b.name:SetWordWrap(false)
    b.state = NewText(b, 10, C.muted)
    b.state:SetPoint("TOPRIGHT", -6, -5)
    b.state:SetJustifyH("RIGHT")
    b.barBg = b:CreateTexture(nil, "ARTWORK")
    b.barBg:SetPoint("BOTTOMLEFT", 10, 5)
    b.barBg:SetSize(LIST_W - 40, 3)
    b.barBg:SetColorTexture(0, 0, 0, 0.5)
    b.bar = b:CreateTexture(nil, "OVERLAY")
    b.bar:SetPoint("BOTTOMLEFT", 10, 5)
    b.bar:SetHeight(3)
    b.head = NewText(b, 12, C.brass, true)
    b.head:SetPoint("BOTTOMLEFT", 6, 5)
    b.rule = b:CreateTexture(nil, "ARTWORK")
    b.rule:SetPoint("BOTTOMLEFT", 6, 2)
    b.rule:SetSize(LIST_W - 30, 1)
    b.rule:SetColorTexture(unpack(C.brassDim))
    b:SetScript("OnClick", function(self)
        if self.fid then
            selected = self.fid
            ns.charDB.selected = self.fid
            if detail then
                detail:SetVerticalScroll(0)
            end
            ns.ShowPage("factions")
        end
    end)
    listRows[i] = b
    return b
end

local function RefreshList()
    local list = ShownFactions()
    for i, e in ipairs(list) do
        local b = ListRow(i)
        b:Show()
        b.fid = e.fid
        local isHead = e.header ~= nil
        b.head:SetShown(isHead)
        b.rule:SetShown(isHead)
        b.name:SetShown(not isHead)
        b.state:SetShown(not isHead)
        b.barBg:SetShown(not isHead)
        b.bar:SetShown(not isHead)
        b:EnableMouse(not isHead)
        b.sel:SetShown(not isHead and e.fid == selected)
        b.mark:SetShown(not isHead and e.fid == selected)
        if isHead then
            b.head:SetText(L["GROUP_" .. e.header])
        else
            local f = ns.FACTIONS[e.fid]
            local standing, _, known = ns.Standing(e.fid)
            b.name:SetText((ns.IsPinned(e.fid) and (Hex(C.wax) .. "• |r") or "") .. ns.FactionName(e.fid))
            b.name:SetTextColor(unpack(f.empty and C.muted or C.text))
            if known then
                b.state:SetText(ns.StandingName(standing))
                b.state:SetTextColor(unpack(StandingColor(standing)))
                local done, size = ns.Progress(e.fid)
                b.bar:SetWidth(math.max(1, (LIST_W - 40) * math.min(1, done / math.max(1, size))))
                b.bar:SetColorTexture(unpack(StandingColor(standing)))
            else
                b.state:SetText("-")
                b.state:SetTextColor(unpack(C.muted))
                b.bar:SetWidth(1)
                b.bar:SetColorTexture(0, 0, 0, 0)
            end
        end
    end
    for i = #list + 1, #listRows do
        listRows[i]:Hide()
    end
    listChild:SetHeight(math.max(10, #list * 30))
end

----------------------------------------------------------------------
-- Refresh, pages, position
----------------------------------------------------------------------

local thumb
local function UpdateScroll()
    if not detail then
        return
    end
    local h, view = detailChild:GetHeight(), detail:GetHeight()
    if h <= view + 1 then
        thumb:Hide()
        return
    end
    local th = math.max(30, view * view / h)
    local pos = detail:GetVerticalScroll() / (h - view)
    thumb:ClearAllPoints()
    thumb:SetPoint("TOPRIGHT", detail, "TOPRIGHT", 12, -pos * (view - th))
    thumb:SetHeight(th)
    thumb:Show()
end

local function Layout()
    local isFactions = page == "factions"
    listScroll:SetShown(isFactions)
    detail:ClearAllPoints()
    if isFactions then
        detail:SetPoint("TOPLEFT", listScroll, "TOPRIGHT", 24, 0)
    else
        detail:SetPoint("TOPLEFT", frame, "TOPLEFT", 24, -(HEADER_H + PENNANT_H + 10))
    end
    detail:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -24, 30)
    CW = math.floor(detail:GetWidth() > 0 and detail:GetWidth() or (isFactions and (WIDTH - LIST_W - 70) or (WIDTH - 48)))
    detailChild:SetWidth(CW)
end

function ns.RefreshUI()
    if not frame or not frame:IsShown() then
        return
    end
    Layout()
    for _, p in ipairs(pennants) do
        p:SetSelected(p.key == page)
    end
    ReleaseAll()
    if page == "factions" then
        RefreshList()
        FactionPage()
    elseif page == "goals" then
        GoalsPage()
    else
        CharsPage()
    end
    detailChild:SetHeight(math.max(10, y + 20))
    local max = math.max(0, detailChild:GetHeight() - detail:GetHeight())
    if detail:GetVerticalScroll() > max then
        detail:SetVerticalScroll(max)
    end
    UpdateScroll()
end

function ns.SelectFaction(fid)
    if ns.FACTIONS[fid] then
        selected = fid
        ns.charDB.selected = fid
        if detail then
            detail:SetVerticalScroll(0)
        end
        ns.ShowPage("factions")
    end
end

function ns.ShowPage(key)
    page = key
    ns.charDB.page = key
    if frame and frame:IsShown() then
        ns.RefreshUI()
    end
end

local function SavePosition()
    ns.db.position = { frame:GetLeft(), frame:GetTop() }
end

local function RestorePosition()
    frame:ClearAllPoints()
    local p = ns.db.position
    if p and p[1] and p[2] then
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2])
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    end
end

function ns.ResetPosition()
    ns.db.position = nil
    if frame then
        RestorePosition()
    end
end

-- A pennant hanging from the band: cloth with a notched tail.
local function Pennant(key, text, index)
    local b = CreateFrame("Button", nil, frame)
    b:SetSize(128, PENNANT_H)
    b:SetPoint("TOPLEFT", frame, "TOPLEFT", 24 + (index - 1) * 136, -HEADER_H + 1)
    b.key = key
    b.cloth = b:CreateTexture(nil, "ARTWORK")
    b.cloth:SetAllPoints()
    b.cloth:SetTexture(MEDIA .. "Pennant")
    b.trim = b:CreateTexture(nil, "OVERLAY")
    b.trim:SetAllPoints()
    b.trim:SetTexture(MEDIA .. "PennantTrim")
    b.label = NewText(b, 13, C.ivory, true)
    b.label:SetPoint("TOP", 0, -10)
    b.label:SetJustifyH("CENTER")
    b.label:SetText(text)
    b.text = text
    b.hl = b:CreateTexture(nil, "HIGHLIGHT")
    b.hl:SetAllPoints()
    b.hl:SetTexture(MEDIA .. "Pennant")
    b.hl:SetVertexColor(1, 1, 1, 0.08)
    function b:SetSelected(on)
        self.label:SetText(self.text)
        if on then
            self.cloth:SetVertexColor(C.wax[1], C.wax[2], C.wax[3])
            self.trim:SetVertexColor(unpack(C.brass))
            self.label:SetTextColor(unpack(C.ivory))
            self:SetHeight(PENNANT_H)
        else
            self.cloth:SetVertexColor(C.plum[1], C.plum[2], C.plum[3])
            self.trim:SetVertexColor(unpack(C.brassDim))
            self.label:SetTextColor(unpack(C.text))
            self:SetHeight(PENNANT_H - 10)
        end
    end
    b:SetScript("OnClick", function() ns.ShowPage(key) end)
    pennants[#pennants + 1] = b
end

function ns.CreateUI()
    if frame then
        return
    end
    frame = CreateFrame("Frame", "ReputationPathFrame", UIParent, "BackdropTemplate")
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetFrameStrata("HIGH")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition()
    end)
    Backdrop(frame, C.bg, C.brassDim)
    local fill = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", -1, 1)
    fill:SetColorTexture(C.bg[1], C.bg[2], C.bg[3], 1)
    frame:Hide()
    tinsert(UISpecialFrames, "ReputationPathFrame")

    -- Velvet grain and a seal watermark in the lower right.
    local seal = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    seal:SetTexture(MEDIA .. "Seal")
    seal:SetSize(300, 300)
    seal:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 40, -40)
    seal:SetAlpha(0.07)

    local band = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    band:SetPoint("TOPLEFT", 1, -1)
    band:SetPoint("TOPRIGHT", -1, -1)
    band:SetHeight(HEADER_H)
    Backdrop(band, C.band)
    local rule = band:CreateTexture(nil, "ARTWORK")
    rule:SetColorTexture(unpack(C.brass))
    rule:SetPoint("BOTTOMLEFT")
    rule:SetPoint("BOTTOMRIGHT")
    rule:SetHeight(2)

    local logo = band:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(MEDIA .. "Logo")
    logo:SetSize(46, 46)
    logo:SetPoint("RIGHT", band, "RIGHT", -52, 0)
    local title = NewText(band, 24, C.brass, true)
    title:SetPoint("TOPLEFT", 24, -10)
    title:SetText(L["TITLE"])
    local sub = NewText(band, 11, C.muted)
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    sub:SetText(L["SUBTITLE"])

    local close = CreateFrame("Button", nil, band)
    close:SetSize(26, 26)
    close:SetPoint("TOPRIGHT", -10, -8)
    local x = NewText(close, 20, C.muted, true)
    x:SetPoint("CENTER", 0, 1)
    x:SetText("×")
    close:SetScript("OnEnter", function() x:SetTextColor(unpack(C.wax)) end)
    close:SetScript("OnLeave", function() x:SetTextColor(unpack(C.muted)) end)
    close:SetScript("OnClick", function() frame:Hide() end)

    Pennant("factions", L["TAB_FACTIONS"], 1)
    Pennant("goals", L["TAB_GOALS"], 2)
    Pennant("chars", L["TAB_CHARS"], 3)

    -- "Hide Exalted" switch at the right of the pennants.
    local hide = CreateFrame("Button", nil, frame, "BackdropTemplate")
    hide:SetSize(170, 22)
    hide:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -24, -(HEADER_H + 14))
    hide.label = NewText(hide, 11, C.text)
    hide.label:SetPoint("CENTER")
    hide:SetScript("OnShow", function(self)
        Backdrop(self, ns.db.hideExalted and C.wax or C.band, C.cardBorder)
    end)
    hide.label:SetText(L["HIDE_EXALTED"])
    hide:SetScript("OnClick", function(self)
        ns.db.hideExalted = not ns.db.hideExalted
        Backdrop(self, ns.db.hideExalted and C.wax or C.band, C.cardBorder)
        ns.RefreshUI()
    end)

    -- Ledger of factions.
    listScroll = CreateFrame("ScrollFrame", nil, frame, "BackdropTemplate")
    listScroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 14, -(HEADER_H + PENNANT_H + 10))
    listScroll:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 14, 30)
    listScroll:SetWidth(LIST_W)
    Backdrop(listScroll, C.ledger, C.cardBorder)
    listScroll:EnableMouseWheel(true)
    listChild = CreateFrame("Frame", nil, listScroll)
    listChild:SetSize(LIST_W, 10)
    listScroll:SetScrollChild(listChild)
    listScroll:SetScript("OnMouseWheel", function(self, delta)
        local max = math.max(0, listChild:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 60)))
    end)

    detail = CreateFrame("ScrollFrame", nil, frame)
    detail:EnableMouseWheel(true)
    detailChild = CreateFrame("Frame", nil, detail)
    detailChild:SetSize(WIDTH - LIST_W - 70, 10)
    detail:SetScrollChild(detailChild)
    detail:SetScript("OnMouseWheel", function(self, delta)
        local max = math.max(0, detailChild:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 50)))
        UpdateScroll()
    end)
    thumb = frame:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(C.brass[1], C.brass[2], C.brass[3], 0.5)
    thumb:SetWidth(3)

    local credit = NewText(frame, 9, C.muted)
    credit:SetPoint("BOTTOMLEFT", 16, 10)
    credit:SetText(L["CREDIT"] .. "   v" .. ns.VERSION .. "   Aipickk")

    frame:SetScript("OnShow", function()
        RestorePosition()
        ns.SortFactions()
        ns.SaveSnapshot()
        ns.RefreshUI()
        RedrawBurst()
    end)
    C_Timer.After(2, Redraw)

    page = ns.charDB.page or "factions"
    if page ~= "factions" and page ~= "goals" and page ~= "chars" then
        page = "factions"
    end
    selected = ns.charDB.selected
    if not (selected and ns.FACTIONS[selected]) then
        selected = ns.FACTION_ORDER[1]
    end
end

function ns.ToggleWindow()
    if not frame then
        ns.CreateUI()
    end
    if frame:IsShown() then
        frame:Hide()
    else
        frame:Show()
    end
end
