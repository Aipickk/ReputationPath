local addonName, ns = ...
local L = ns.L

----------------------------------------------------------------------
-- "What's new" window: after an update, the changelog of the new
-- version (and of up to 2 versions skipped before it) opens once at
-- login. Nothing opens on a fresh install. Never during combat or the
-- loading screen.
--
-- Shared queue for all Aipickk addons (_G.AipickkNews): with several
-- addons updated the same day, their windows open one after the other,
-- never stacked. Each addon keeps its own look.
----------------------------------------------------------------------

-- Same lines as the CurseForge changelog, newest first.
ns.NEWS = {
    {
        version = "1.2.0",
        en = {
            "Guardians of Hyjal, from Wowhead's new guide (16 December 2026): the 13 Hyjal Summit bosses give 250 reputation each up to Exalted, with the kills left to your goal; the other monsters give 10 to 50 up to Friendly; about 12 full runs from Friendly to Exalted (11 with the Diplomat Legacy talent).",
            "Guardians of Hyjal rewards: Aisarra Nightmeadow (Summit of Eternity inn, 71.0, 51.2) and her 18 leggings recipes for Blacksmithing, Leatherworking and Tailoring (Friendly, after the quest Friendly Advice), with the profession quests she gives at Friendly.",
            "The 8 quests of the faction (1,250 reputation) were already all listed.",
        },
        fr = {
            "Gardiens d'Hyjal, d'après le nouveau guide Wowhead (16 décembre 2026) : les 13 boss du Sommet d'Hyjal donnent 250 de réputation chacun jusqu'à Exalté, avec le nombre de victoires qu'il reste pour ton objectif ; les autres monstres donnent 10 à 50 jusqu'à Amical ; environ 12 passages complets d'Amical à Exalté (11 avec le talent Legacy Diplomat).",
            "Récompenses des Gardiens d'Hyjal : Aisarra Nightmeadow (auberge du sommet de l'Éternité, 71.0, 51.2) et ses 18 recettes de jambières pour la Forge, le Travail du cuir et la Couture (Amical, après la quête Friendly Advice), avec les quêtes de métier qu'elle donne à Amical.",
            "Les 8 quêtes de la faction (1 250 de réputation) étaient déjà toutes listées.",
        },
    },
    {
        version = "1.1.0",
        en = {
            "Item tooltips: an item handed in for reputation (bags, bank, auction house, chat links) now shows the faction, the reputation per item or per batch, the NPC and zone to hand it to, and your current standing.",
            "The tooltip also tells how many hand-ins your bags and bank already allow, and the reputation they bring.",
            "Argent Dawn insignia: the range of items needed, which drops as your standing rises.",
            "Hand-ins already done once are left out of the tooltip.",
            "New setting to turn these tooltip lines off. Nothing is added twice, and no price is added (Gold Rush already shows it).",
            "What's new window: after each update, the changes open once at login (never in combat, nothing on a fresh install). \"Don't show again\" box, and /reppath news opens it again.",
        },
        fr = {
            "Infobulles des objets : un objet à rendre pour de la réputation (sacs, banque, hôtel des ventes, liens du chat) affiche maintenant la faction, la réputation par objet ou par lot, le PNJ et la zone où le rendre, et ta réputation actuelle.",
            "L'infobulle dit aussi combien de rendus tes sacs et ta banque permettent déjà, et la réputation qu'ils rapportent.",
            "Insignes de l'Aube d'argent : le nombre d'objets demandé va de tant à tant, et baisse quand ta réputation monte.",
            "Les rendus qui ne se font qu'une fois et sont déjà faits ne s'affichent plus dans l'infobulle.",
            "Nouveau réglage pour désactiver ces lignes. Rien ne s'ajoute en double, et aucun prix n'est ajouté (Gold Rush l'affiche déjà).",
            "Fenêtre des nouveautés : après chaque mise à jour, les changements s'ouvrent une fois à la connexion (jamais en combat, rien sur une installation neuve). Case « Ne plus afficher », et /reppath nouveautes la rouvre.",
        },
    },
    {
        version = "1.0.0",
        en = {
            "First version: the 51 reputations of WoW: Forever in one window.",
            "How to climb each faction, fastest first: one-time quests left, hand-ins with your items and the auction house cost, monsters with the standing where they stop.",
            "Goal standing for each faction, with the hand-ins or kills left to reach it.",
            "Rewards by standing with vendor and zone (click for a map waypoint), recipes for your profession, filter for your class.",
            "Pin up to 3 factions: small movable tracker and a chat message on each gain.",
            "Reputations of all your characters side by side.",
        },
        fr = {
            "Première version : les 51 réputations de WoW: Forever dans une fenêtre.",
            "Comment monter chaque faction, le plus rapide d'abord : quêtes uniques restantes, objets à rendre avec ce que tu as et le prix à l'hôtel des ventes, monstres avec le niveau où ils s'arrêtent.",
            "Objectif pour chaque faction, avec les rendus ou les monstres qu'il reste pour l'atteindre.",
            "Récompenses par niveau avec vendeur et zone (clic pour un repère sur la carte), recettes pour ton métier, filtre pour ta classe.",
            "Épingle jusqu'à 3 factions : petit suivi déplaçable et message dans le chat à chaque gain.",
            "Réputations de tous tes personnages côte à côte.",
        },
    },
}

local MAX_VERSIONS = 3

-- "1.10.2" > "1.9.0"
local function Newer(a, b)
    local pa, pb = {}, {}
    for n in tostring(a):gmatch("%d+") do pa[#pa + 1] = tonumber(n) end
    for n in tostring(b):gmatch("%d+") do pb[#pb + 1] = tonumber(n) end
    for i = 1, math.max(#pa, #pb) do
        local x, y = pa[i] or 0, pb[i] or 0
        if x ~= y then
            return x > y
        end
    end
    return false
end
ns.VersionNewer = Newer

----------------------------------------------------------------------
-- Shared queue (same code in every Aipickk addon; the newest copy wins)
----------------------------------------------------------------------

local QUEUE_VERSION = 1
local Q = _G.AipickkNews
if type(Q) ~= "table" then
    Q = { list = {}, busy = false }
    _G.AipickkNews = Q
end
Q.list = Q.list or {}

if (Q.v or 0) < QUEUE_VERSION then
    Q.v = QUEUE_VERSION
    -- Open the next window when nothing is shown, out of combat.
    function Q.Next()
        if Q.busy or #Q.list == 0 then
            return
        end
        if InCombatLockdown and InCombatLockdown() then
            if not Q.waiter then
                Q.waiter = CreateFrame("Frame")
                Q.waiter:SetScript("OnEvent", function(self)
                    self:UnregisterEvent("PLAYER_REGEN_ENABLED")
                    C_Timer.After(1, Q.Next)
                end)
            end
            Q.waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
            return
        end
        local item = table.remove(Q.list, 1)
        Q.busy = true
        local done = false
        local ok = pcall(item.open, function()
            if not done then
                done = true
                Q.busy = false
                C_Timer.After(0.5, Q.Next)
            end
        end)
        if not ok and not done then
            done = true
            Q.busy = false
            C_Timer.After(0.5, Q.Next)
        end
    end
    function Q.Add(name, open)
        for _, e in ipairs(Q.list) do
            if e.name == name then
                return
            end
        end
        table.insert(Q.list, { name = name, open = open })
        -- Give every addon time to join before the first window opens.
        C_Timer.After(4, function()
            Q.Next()
        end)
    end
end

----------------------------------------------------------------------
-- Window, in the "Embassy seal" look of Reputation Path
----------------------------------------------------------------------

local frame, body, scroll, child, mute, onClosed

local function Lang()
    return ns.LANG == "fr" and "fr" or "en"
end

local function SavePos()
    local p, _, rp, x, y = frame:GetPoint()
    ns.db.newsPos = { p, rp, x, y }
end

local function Place()
    frame:ClearAllPoints()
    local pos = ns.db.newsPos
    if pos and pos[1] then
        frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    end
end

function ns.ResetNewsPosition()
    if ns.db then
        ns.db.newsPos = nil
    end
    if frame then
        Place()
    end
end

local function Create()
    local C = ns.COLORS
    frame = CreateFrame("Frame", "ReputationPathNewsFrame", UIParent, "BackdropTemplate")
    frame:SetSize(520, 440)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePos()
    end)
    ns.Backdrop(frame, C.bg, C.brassDim)
    tinsert(UISpecialFrames, "ReputationPathNewsFrame")

    local seal = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    seal:SetTexture("Interface\\AddOns\\" .. addonName .. "\\Media\\Seal")
    seal:SetSize(220, 220)
    seal:SetPoint("BOTTOMRIGHT", 40, -40)
    seal:SetAlpha(0.07)

    local band = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    band:SetPoint("TOPLEFT", 1, -1)
    band:SetPoint("TOPRIGHT", -1, -1)
    band:SetHeight(56)
    ns.Backdrop(band, C.band)
    local rule = band:CreateTexture(nil, "ARTWORK")
    rule:SetColorTexture(unpack(C.brass))
    rule:SetPoint("BOTTOMLEFT")
    rule:SetPoint("BOTTOMRIGHT")
    rule:SetHeight(2)
    local logo = band:CreateTexture(nil, "ARTWORK")
    logo:SetTexture("Interface\\AddOns\\" .. addonName .. "\\Media\\Logo")
    logo:SetSize(40, 40)
    logo:SetPoint("LEFT", 12, 0)
    local title = ns.NewText(band, 20, C.brass, true)
    title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -2)
    title:SetText(L["TITLE"])
    local sub = ns.NewText(band, 11, C.muted)
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    frame.sub = sub

    local close = CreateFrame("Button", nil, band)
    close:SetSize(26, 26)
    close:SetPoint("TOPRIGHT", -8, -6)
    local x = ns.NewText(close, 20, C.muted, true)
    x:SetPoint("CENTER", 0, 1)
    x:SetText("×")
    close:SetScript("OnEnter", function() x:SetTextColor(unpack(C.wax)) end)
    close:SetScript("OnLeave", function() x:SetTextColor(unpack(C.muted)) end)
    close:SetScript("OnClick", function() frame:Hide() end)

    scroll = CreateFrame("ScrollFrame", nil, frame)
    scroll:SetPoint("TOPLEFT", 18, -70)
    scroll:SetPoint("BOTTOMRIGHT", -18, 52)
    scroll:EnableMouseWheel(true)
    child = CreateFrame("Frame", nil, scroll)
    child:SetSize(484, 10)
    scroll:SetScrollChild(child)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local max = math.max(0, child:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 40)))
    end)
    body = {}

    -- "Don't show again" switch and Close button.
    mute = CreateFrame("Button", nil, frame, "BackdropTemplate")
    mute:SetSize(18, 18)
    mute:SetPoint("BOTTOMLEFT", 18, 18)
    mute.mark = mute:CreateTexture(nil, "OVERLAY")
    mute.mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    mute.mark:SetSize(20, 20)
    mute.mark:SetPoint("CENTER")
    local muteText = ns.NewText(frame, 11, C.text)
    muteText:SetPoint("LEFT", mute, "RIGHT", 8, 0)
    muteText:SetText(L["NEWS_MUTE"])
    local function Paint()
        ns.Backdrop(mute, ns.db.newsOff and C.wax or C.band, C.cardBorder)
        mute.mark:SetShown(ns.db.newsOff == true)
    end
    mute:SetScript("OnShow", Paint)
    mute:SetScript("OnClick", function()
        ns.db.newsOff = not ns.db.newsOff
        Paint()
    end)

    local ok = CreateFrame("Button", nil, frame, "BackdropTemplate")
    ok:SetSize(110, 26)
    ok:SetPoint("BOTTOMRIGHT", -18, 14)
    ns.Backdrop(ok, C.wax, C.brassDim)
    local okText = ns.NewText(ok, 12, C.ivory, true)
    okText:SetPoint("CENTER")
    okText:SetText(L["NEWS_CLOSE"])
    ok:SetScript("OnEnter", function() ns.Backdrop(ok, C.plum, C.brass) end)
    ok:SetScript("OnLeave", function() ns.Backdrop(ok, C.wax, C.brassDim) end)
    ok:SetScript("OnClick", function() frame:Hide() end)

    frame:SetScript("OnHide", function()
        local cb = onClosed
        onClosed = nil
        if cb then
            cb()
        end
    end)
    frame:Hide()
end

-- Fills the window with the versions after "since" (or the latest).
local function Fill(since)
    local C = ns.COLORS
    for _, pool in pairs(body) do
        for _, fs in ipairs(pool) do
            fs:Hide()
        end
    end
    local counts, y = {}, 0
    local function Text(size, color, title)
        local key = title and "head" or "line"
        local pool = body[key] or {}
        body[key] = pool
        counts[key] = (counts[key] or 0) + 1
        local fs = pool[counts[key]]
        if not fs then
            fs = ns.NewText(child, size, color, title)
            fs:SetWidth(476)
            fs:SetWordWrap(true)
            pool[counts[key]] = fs
        end
        fs:SetTextColor(unpack(color))
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y)
        fs:Show()
        return fs
    end
    local shown = 0
    for _, v in ipairs(ns.NEWS) do
        if shown >= MAX_VERSIONS or (since and not Newer(v.version, since)) then
            break
        end
        shown = shown + 1
        local head = Text(16, C.brass, true)
        head:SetText(string.format(L["NEWS_VERSION"], v.version))
        y = y + head:GetStringHeight() + 6
        for _, line in ipairs(v[Lang()] or v.en) do
            local fs = Text(12, C.text)
            fs:SetText("•  " .. line)
            y = y + fs:GetStringHeight() + 5
        end
        y = y + 12
    end
    child:SetHeight(math.max(10, y))
    scroll:SetVerticalScroll(0)
end

-- Opens the window. "since": last version seen (nil = latest only).
function ns.ShowNews(since, closed)
    if not frame then
        Create()
    end
    if frame:IsShown() then
        frame:Hide()
    end
    onClosed = closed
    frame.sub:SetText(string.format(L["NEWS_SUB"], ns.VERSION))
    Fill(since)
    Place()
    frame:Show()
    if ns.RedrawBurst then
        ns.RedrawBurst()
    end
end

function ns.ToggleNews()
    if frame and frame:IsShown() then
        frame:Hide()
    else
        ns.ShowNews(nil)
    end
end

-- At login: queue the window if this version was not seen yet.
function ns.CheckNews()
    local db = ns.db
    if not db or not ns.VERSION or ns.VERSION == "?" then
        return
    end
    local seen = db.newsSeen
    if not seen then
        -- Fresh install: nothing to show. 1.0.0 had no window, so a
        -- player coming from it gets the 1.1.0 news.
        seen = ns.wasInstalled and "1.0.0" or ns.VERSION
        db.newsSeen = seen
    end
    if not Newer(ns.VERSION, seen) then
        return
    end
    db.newsSeen = ns.VERSION
    if db.newsOff then
        return
    end
    Q.Add(addonName, function(done)
        ns.ShowNews(seen, done)
    end)
end
