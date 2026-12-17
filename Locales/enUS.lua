local _, ns = ...

-- English texts. frFR.lua replaces them on a French client.
local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L
ns.LANG = "en"

L["TITLE"] = "Reputation Path"
L["SUBTITLE"] = "Every WoW: Forever reputation: how to climb it, what is left, what it gives"
L["LOADING"] = "Loading..."
L["CREDIT"] = "Data: Wowhead WoW: Forever database (14 December 2026)"

-- Pennants
L["TAB_FACTIONS"] = "Factions"
L["TAB_GOALS"] = "Goals"
L["TAB_CHARS"] = "Characters"

-- Groups
L["GROUP_new"] = "New in Forever"
L["GROUP_world"] = "World"
L["GROUP_city"] = "Cities"
L["GROUP_pvp"] = "Battlegrounds"

-- Faction list and header
L["HIDE_EXALTED"] = "Hide Exalted"
L["NOT_MET"] = "not met yet"
L["STANDING_LINE"] = "%s: %s / %s"
L["EXALTED_DONE"] = "Exalted: nothing left to earn."
L["TO_NEXT"] = "%s reputation to %s"
L["TARGET"] = "Goal:"
L["PIN"] = "Pin"
L["UNPIN"] = "Unpin"
L["PIN_FULL"] = "You can pin 3 factions at most."
L["NO_DATA"] = "Wowhead has no source and no reward for this faction yet. It will be filled as soon as Wowhead has them."
L["NEW_BADGE"] = "Forever"

-- Sections
L["SEC_QM"] = "Quartermaster"
L["SEC_HOW"] = "How to climb (fastest first)"
L["SEC_REWARDS"] = "Rewards"
L["SEC_LINKS"] = "With your other addons"
L["QM_NONE"] = "No vendor sells this faction's rewards."
L["CLICK_WAYPOINT"] = "Click: put a waypoint on the map"
L["WAYPOINT_SET"] = "Waypoint: %s, %s (%.1f, %.1f)"
L["WAYPOINT_NONE"] = "%s: %s (%.1f, %.1f)"

L["HOW_QUESTS"] = "One-time quests left: %d, %s reputation"
L["HOW_QUESTS_DONE"] = "Every one-time quest of this faction is done."
L["HOW_QUESTS_ZONE"] = "%s: %d quests, %s"
L["HOW_TURNIN"] = "Hand in at %s (%s): %s reputation each time"
L["HOW_TURNIN_ONCE"] = "Hand in once at %s (%s): %s reputation"
L["ZONE_OTHER"] = "No zone"
L["HOW_TURNIN_ZONE"] = "Hand in (%s): %s reputation each time"
L["HOW_TURNIN_ZONE_ONCE"] = "Hand in once (%s): %s reputation"
L["HOW_TURNIN_ITEMS"] = "%d x %s (you have %d)"
L["HOW_TURNIN_NEED"] = "To reach %s: %d hand-ins, %d x %s. Missing: %d"
L["HOW_TURNIN_COST"] = "Missing ones at the auction house: about %s"
L["HOW_TURNIN_NOSTART"] = "an item"
L["HOW_TURNIN_MORE"] = "And %d other hand-ins of the same kind."
L["HOW_KILL"] = "%s (level %s): %s reputation each"
L["HOW_KILL_CAP"] = "%s (level %s): %s reputation each, up to %s"
L["HOW_KILL_NEED"] = "about %d kills to %s"
L["HOW_KILL_UNKNOWN"] = "%s (level %s): gives reputation (amount not read yet)"
L["HOW_KILL_MORE"] = "and %d more"
L["HOW_COMMERCE"] = "Camp reputation: Waylaid Crates and the camp quests. Your profession assistants (Camp and reputations tab) and Profession Path (Camp tab) show the cheapest crates."
L["HOW_NOTHING"] = "Wowhead lists no repeatable source for this faction yet: only quests."

L["REW_STANDING"] = "%s"
L["REW_REACHED"] = "reached"
L["REW_MISSING"] = "%s to go"
L["REW_FROM"] = "%s, %s"
L["REW_QUEST"] = "quest reward"
L["REW_YOUR_PROF"] = "for your profession"
L["REW_OTHER_PROF"] = "other profession"
L["REW_CLASS_ONLY"] = "Only what my class can use"
L["REW_HIDDEN"] = "%d rewards hidden (not for your class)."
L["REW_NONE"] = "This faction has no reward in Wowhead."

L["LINK_RAIDPATH"] = "The Watchers lead to The Barrow Deeps: Raid Path shows the raid, its access and its loot."
L["LINK_RAIDPATH_OPEN"] = "Open Raid Path"
L["LINK_RAIDPATH_GET"] = "Raid Path (by Aipickk) shows the raid, its access and its loot."
L["LINK_RECIPES"] = "Recipes of this faction also appear in your profession assistants (Camp and reputations tab)."

-- Notes reprises des assistants de métier
L["HOW_REPEAT_NEED"] = "%d times to %s"
L["NOTE_AD_COMMISSION"] = "Wear the Argent Dawn Commission: the Scourge then drops Scourgestones."
L["NOTE_AD_CAULDRON"] = "Plague cauldrons of %s: 25 reputation each time."
L["NOTE_TB_FLUX"] = "Thorium Point (%s): Incendosaur Scales, Kingsblood, Iron Bars or Heavy Leather, and Coal: 25 reputation."
L["NOTE_ZG_COINS"] = "Zul'Gurub: three coins of the same set: 25 reputation; a Hakkari Bijou: 150 reputation (Yojamba Isle, %s)."
L["NOTE_DUNGEON_ITEMS"] = "One-time quests for dungeon items: 300 reputation each."
L["NOTE_HYJAL_TRASH"] = "%s: the other monsters give 10 to 50 reputation per kill, up to Friendly."
L["NOTE_HYJAL_RUN"] = "After Friendly, a full %s run gives about 3,250 reputation: 12 runs to go from Friendly to Exalted (11 with the Diplomat Legacy talent)."
L["NOTE_HYJAL_PROF"] = "Aisarra Nightmeadow (Summit of Eternity inn, 71.0, 51.2): at Friendly, profession quests that give a recipe of your choice (Alchemy: A Useful Concoction, Enchanting: Dust to Dust, Engineering: Choice Ammunition)."
L["REW_AFTER_96344"] = "after the quest Friendly Advice"

-- Goals
L["GOALS_HELP"] = "Pin up to 3 factions with the Pin button of a faction. They show here and in the small tracker, and every reputation gain tells you how much is left."
L["GOALS_EMPTY"] = "No faction pinned yet."
L["GOALS_TRACKER"] = "Show the tracker"
L["GOALS_NEXT"] = "Next: %s"
L["GOALS_OPEN"] = "Open"
L["GAIN_LEFT"] = "%s: %s to %s"
L["GAIN_REACHED"] = "%s: %s reached!"

-- Characters
L["CHARS_HELP"] = "Each character is saved when it logs in with the addon. Only factions at least one character has met are shown."
L["CHARS_NONE"] = "No character saved yet."
L["CHARS_ONLY_MET"] = "met by no character"

-- Minimap, options, commands
L["MINIMAP_LEFT"] = "Left click: open or close"
L["MINIMAP_RIGHT"] = "Right click: settings"
L["MINIMAP_DRAG"] = "Drag: move this button"
L["MINIMAP_SHOW"] = "Show the minimap button"
L["SETTINGS_OPEN"] = "Open Reputation Path"
L["OPT_GAIN_MSG"] = "Chat message on each gain for pinned factions"
L["OPT_CLASS_ONLY"] = "Rewards: only what my class can use"
L["OPT_TRACKER"] = "Show the tracker of pinned factions"
L["RESET_DONE"] = "Windows put back at their starting place."
L["COMBAT_LOCKED"] = "Not possible in combat."
L["HELP"] = "/reppath: open or close.  /reppath reset: put the windows back.  /reppath minimap: show or hide the minimap button.  /reppath news: what's new."

-- Money
L["GOLD_ABBR"] = "g"
L["SILVER_ABBR"] = "s"
L["COPPER_ABBR"] = "c"

-- Item tooltips
L["OPT_TOOLTIP"] = "Item tooltips: faction, reputation and NPC for items handed in for reputation"
L["TT_REP_EACH"] = "+%s reputation each"
L["TT_REP_BATCH"] = "+%s reputation per %d"
L["TT_REP_COMBO"] = "+%s reputation for %d with %d other items"
L["TT_ONCE"] = "(once)"
L["TT_TO_NPC"] = "Hand in to %s (%s)"
L["TT_TO_NPC_NOZONE"] = "Hand in to %s"
L["TT_TO_ZONE"] = "Hand in: %s"
L["TT_MINE"] = "Your reputation: %s"
L["TT_NOT_MET"] = "faction not met yet"
L["TT_MAX"] = "(nothing more to gain)"
L["TT_CAN"] = "You have enough for %d hand-ins: +%s reputation"
L["TT_OTHERS"] = "%d other hand-ins with this item: see the Reputation Path window"
L["TT_REP_COMBO1"] = "+%s reputation for %d with %d other item"
L["TT_OTHERS1"] = "%d other hand-in with this item: see the Reputation Path window"
L["TT_CAN1"] = "You have enough for %d hand-in: +%s reputation"
L["TT_REP_RANGE"] = "+%s reputation for %d to %d"
L["TT_REP_RANGE_COMBO1"] = "+%s reputation for %d to %d with %d other item"
L["TT_REP_RANGE_COMBO"] = "+%s reputation for %d to %d with %d other items"
L["TT_RANGE_NOTE"] = "The higher your standing, the fewer items it takes."

-- What's new window
L["NEWS_VERSION"] = "Version %s"
L["NEWS_SUB"] = "What's new in version %s"
L["NEWS_CLOSE"] = "Close"
L["NEWS_MUTE"] = "Don't show again after updates"
L["OPT_NEWS"] = "Show what's new once after each update"
