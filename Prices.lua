local _, ns = ...
local L = ns.L

----------------------------------------------------------------------
-- Auction house price of the items to hand in.
--
-- An addon can't read prices on the Internet, so this reads what other
-- addons recorded on the player's realm and faction: Gold Rush and
-- Profession Path (by Aipickk), then Auctionator or TradeSkillMaster.
-- The most recent recorded price wins.
----------------------------------------------------------------------

local function RealmKey()
    local realm = GetRealmName and GetRealmName() or ""
    local faction = UnitFactionGroup and UnitFactionGroup("player") or ""
    return realm .. "|" .. faction
end

local function FromBook(db, itemID)
    local book = type(db) == "table" and type(db.prices) == "table" and db.prices[RealmKey()]
    local e = type(book) == "table" and book[itemID]
    if type(e) == "table" and type(e.p) == "number" and e.p > 0 then
        return e.p, e.t or 0
    end
end

function ns.AuctionPrice(itemID)
    local best, stamp
    for _, db in ipairs({ GoldRushDB, ProfessionPathDB }) do
        local p, t = FromBook(db, itemID)
        if p and (not stamp or t > stamp) then
            best, stamp = p, t
        end
    end
    if best then
        return best
    end
    if Auctionator and Auctionator.API and Auctionator.API.v1 and Auctionator.API.v1.GetAuctionPriceByItemID then
        local ok, price = pcall(Auctionator.API.v1.GetAuctionPriceByItemID, "Reputation Path", itemID)
        if ok and type(price) == "number" and price > 0 then
            return price
        end
    end
    if TSM_API and TSM_API.GetCustomPriceValue then
        local ok, price = pcall(TSM_API.GetCustomPriceValue, "dbminbuyout", "i:" .. itemID)
        if ok and type(price) == "number" and price > 0 then
            return price
        end
    end
end

-- Money as text: gold and silver (copper only under one gold).
function ns.Money(copper)
    copper = math.floor(copper + 0.5)
    if copper >= 10000 then
        copper = copper - copper % 100
    end
    if GetCoinTextureString then
        local ok, text = pcall(GetCoinTextureString, copper)
        if ok and text then
            return text
        end
    end
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. L["GOLD_ABBR"] end
    if s > 0 then parts[#parts + 1] = s .. L["SILVER_ABBR"] end
    if c > 0 or #parts == 0 then parts[#parts + 1] = c .. L["COPPER_ABBR"] end
    return table.concat(parts, " ")
end
