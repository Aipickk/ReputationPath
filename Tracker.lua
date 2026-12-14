local _, ns = ...
local L = ns.L

----------------------------------------------------------------------
-- Small tracker of the pinned factions (up to 3). Movable; it comes back
-- where the player left it. /reppath reset puts it back.
----------------------------------------------------------------------

local tracker
local rows = {}
local W = 230

local function SavePosition()
    ns.db.trackerPos = { tracker:GetLeft(), tracker:GetTop() }
end

local function RestorePosition()
    tracker:ClearAllPoints()
    local p = ns.db.trackerPos
    if p and p[1] and p[2] then
        tracker:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2])
    else
        tracker:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -260, -240)
    end
end

function ns.ResetTrackerPosition()
    ns.db.trackerPos = nil
    if tracker then
        RestorePosition()
    end
end

local function Create()
    local C = ns.COLORS
    tracker = CreateFrame("Frame", "ReputationPathTracker", UIParent, "BackdropTemplate")
    tracker:SetSize(W, 30)
    tracker:SetFrameStrata("MEDIUM")
    tracker:SetClampedToScreen(true)
    tracker:SetMovable(true)
    tracker:EnableMouse(true)
    tracker:RegisterForDrag("LeftButton")
    tracker:SetScript("OnDragStart", tracker.StartMoving)
    tracker:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition()
    end)
    tracker:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then
            ns.ToggleWindow()
        end
    end)
    ns.Backdrop(tracker, { C.bg[1], C.bg[2], C.bg[3], 0.85 }, C.brassDim)
    local fill = tracker:CreateTexture(nil, "BACKGROUND", nil, -8)
    fill:SetPoint("TOPLEFT", 1, -1)
    fill:SetPoint("BOTTOMRIGHT", -1, 1)
    fill:SetColorTexture(C.bg[1], C.bg[2], C.bg[3], 0.92)
    local top = tracker:CreateTexture(nil, "ARTWORK")
    top:SetColorTexture(unpack(C.wax))
    top:SetPoint("TOPLEFT", 1, -1)
    top:SetPoint("TOPRIGHT", -1, -1)
    top:SetHeight(2)
    for i = 1, 3 do
        local r = CreateFrame("Frame", nil, tracker)
        r:SetSize(W - 16, 34)
        r:SetPoint("TOPLEFT", 8, -6 - (i - 1) * 36)
        r.name = ns.NewText(r, 11, C.ivory)
        r.name:SetPoint("TOPLEFT")
        r.name:SetWidth(W - 90)
        r.name:SetWordWrap(false)
        r.state = ns.NewText(r, 10, C.muted)
        r.state:SetPoint("TOPRIGHT")
        r.state:SetJustifyH("RIGHT")
        r.bg = r:CreateTexture(nil, "ARTWORK")
        r.bg:SetPoint("TOPLEFT", 0, -15)
        r.bg:SetSize(W - 16, 5)
        r.bg:SetColorTexture(0, 0, 0, 0.5)
        r.bar = r:CreateTexture(nil, "OVERLAY")
        r.bar:SetPoint("TOPLEFT", 0, -15)
        r.bar:SetHeight(5)
        r.left = ns.NewText(r, 10, C.muted)
        r.left:SetPoint("TOPLEFT", 0, -22)
        r.left:SetWidth(W - 16)
        r.left:SetWordWrap(false)
        rows[i] = r
    end
    RestorePosition()
end

function ns.RefreshTracker()
    if not tracker or not tracker:IsShown() then
        return
    end
    local list = ns.charDB.pinned
    for i = 1, 3 do
        local r, fid = rows[i], list[i]
        if fid then
            r:Show()
            local standing, _, known = ns.Standing(fid)
            local done, size = ns.Progress(fid)
            local color = ns.StandingColor(standing)
            r.name:SetText(ns.FactionName(fid))
            r.state:SetText(known and ns.StandingName(standing) or "-")
            r.state:SetTextColor(unpack(color))
            r.bar:SetWidth(math.max(1, (W - 16) * math.min(1, done / math.max(1, size))))
            r.bar:SetColorTexture(unpack(color))
            local target = ns.Target(fid)
            if target then
                r.left:SetText(string.format(L["TO_NEXT"], ns.Num(ns.Missing(fid, target)), ns.StandingName(target)))
            else
                r.left:SetText(L["EXALTED_DONE"])
            end
        else
            r:Hide()
        end
    end
    tracker:SetHeight(10 + #list * 36)
end

function ns.UpdateTracker()
    local show = ns.db.tracker and #ns.charDB.pinned > 0
    if show and not tracker then
        Create()
    end
    if tracker then
        tracker:SetShown(show)
        if show then
            RestorePosition()
            ns.RefreshTracker()
        end
    end
end

-- Pinning or unpinning updates the tracker too.
local toggle = ns.TogglePin
ns.TogglePin = function(fid)
    toggle(fid)
    ns.UpdateTracker()
end
