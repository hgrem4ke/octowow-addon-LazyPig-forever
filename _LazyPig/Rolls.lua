-- Automatic loot rolls.
local _, ns = ...
local LP = ns.LP

local NEED, GREED, PASS = 1, 2, 0
local WORD = {[NEED] = "Need", [GREED] = "Greed", [PASS] = "Pass"}
ns.WORD = WORD

local function set(list)
	local t = {}
	for name in list:gmatch("[^,]+") do t[strtrim(name)] = true end
	return t
end

-- Exact names: "Idol" or "Coin" alone would also catch OctoWoW relics and tokens.
local ZG = set("Zulian Coin,Razzashi Coin,Hakkari Coin,Gurubashi Coin,Vilebranch Coin,Witherbark Coin,Sandfury Coin,"
	.. "Skullsplitter Coin,Bloodscalp Coin,Red Hakkari Bijou,Blue Hakkari Bijou,Yellow Hakkari Bijou,Orange Hakkari Bijou,"
	.. "Green Hakkari Bijou,Purple Hakkari Bijou,Bronze Hakkari Bijou,Silver Hakkari Bijou,Gold Hakkari Bijou")
local MC = set("Fiery Core,Lava Core,Blood of the Mountain")
local BWL = set("Hourglass Sand,Elementium Ore")
local AQ = set("Stone Scarab,Gold Scarab,Silver Scarab,Bronze Scarab,Crystal Scarab,Clay Scarab,Bone Scarab,Ivory Scarab,"
	.. "Azure Idol,Onyx Idol,Lambent Idol,Amber Idol,Jasper Idol,Obsidian Idol,Vermillion Idol,Alabaster Idol,"
	.. "Idol of the Sun,Idol of Night,Idol of Death,Idol of the Sage,Idol of Rebirth,Idol of Life,Idol of Strife,Idol of War")
local KARA = set("Arcane Essence,Overcharged Ley Energy")

local MAP = {AV = 30, ZG = 309, MC = 409, BWL = 469, AQ20 = 509, AQ40 = 531, NAXX = 533, ES = 807}

-- In order; the first rule that matches and has a choice decides.
ns.rules = {
	{key = "AV", label = "Alterac Valley: everything", match = function(_, map) return map == MAP.AV end},
	{key = "ZG", label = "Zul'Gurub: coins and bijous", match = function(i) return ZG[i.name] end},
	{key = "MC", label = "Molten Core: cores, Blood of the Mountain", match = function(i) return MC[i.name] end},
	{key = "BWL", label = "Blackwing Lair: Hourglass Sand, Elementium Ore", match = function(i) return BWL[i.name] end},
	{key = "AQ", label = "Ahn'Qiraj: scarabs and idols", match = function(i) return AQ[i.name] end},
	{key = "AQMOUNT", label = "AQ40: blue, green and yellow mounts",
		match = function(i) return i.name:find("^Blue Qiraji Reson") or i.name:find("^Green Qiraji Reson") or i.name:find("^Yellow Qiraji Reson") end},
	{key = "NAXX", label = "Naxxramas: Wartorn scraps, Thawing items",
		match = function(i, map) return map == MAP.NAXX and (i.name:find("Wartorn") or i.name:find("Thawing")) end},
	{key = "RUNE", label = "Necrotic Rune", match = function(i) return i.name:find("Necrotic Rune") end},
	{key = "SAND", octo = true, label = "Black Morass: Corrupted Sand", match = function(i) return i.name:find("Corrupted Sand") end},
	{key = "KARA", octo = true, label = "Karazhan: Arcane Essence, Ley Energy", match = function(i) return KARA[i.name] end},
	{key = "ES", octo = true, label = "Emerald Sanctum: Dreamscale, dream shards",
		match = function(i, map) return map == MAP.ES and (i.name:find("Dreamscale") or i.name:find("Fading Dream Fragment") or i.name:find("Small Dream Shard")) end},
	{key = "CLOTH", label = "White cloth and silk",
		match = function(i) return i.quality == 1 and i.class == 7 and (i.name:find("[Cc]loth") or i.name:find("Silk")) end},
	{key = "FOOD", label = "White food and drink", match = function(i) return i.quality == 1 and i.class == 0 and i.subclass == 5 end},
}

-- Items chosen by the player, by name.
local function CustomKey(item)
	return strtrim((item:match("%[(.-)%]") or item)):lower()
end
function LP:SetCustom(item, choice)
	local name = strtrim(item:match("%[(.-)%]") or item)
	if name == "" then return end
	local key = CustomKey(item)
	if choice == false then
		self.db.custom[key] = nil
		self:Print(name .. ": removed from your list.")
	else
		self.db.custom[key] = {name = name, choice = choice}
		self:Print(name .. ": " .. WORD[choice] .. " every time.")
	end
	if ns.RefreshOptions then ns.RefreshOptions() end
end

local function Item(rollID)
	local _, name, _, quality, _, canNeed, canGreed = GetLootRollItemInfo(rollID)
	if not name then return end
	local link = GetLootRollItemLink(rollID)
	local class, subclass
	if link then class, subclass = select(6, C_Item.GetItemInfoInstant(link)) end
	return {name = name, quality = quality, link = link or name, class = class, subclass = subclass,
		canNeed = canNeed, canGreed = canGreed}
end

function ns.Decide(item, map, db)
	local custom = db.custom[item.name:lower()]
	if custom then return custom.choice end
	for _, rule in ipairs(ns.rules) do
		if db[rule.key] and rule.match(item, map) then return db[rule.key] end
	end
	return nil
end

local rolled = {}
local function Roll(rollID, item, choice)
	-- Need refused by the client for this class: greed instead. Greed refused: leave it to the player.
	if choice == NEED and not item.canNeed then choice = GREED end
	if choice == GREED and not item.canGreed then return false end
	rolled[rollID] = true
	if not LP:Call("RollOnLoot", rollID, choice) then
		rolled[rollID] = nil
		return false
	end
	if LP.db.ROLLMSG then LP:Print(WORD[choice] .. " on " .. item.link) end
	return true
end

local function TryRoll(rollID, attempt)
	local item = Item(rollID)
	if not item then
		-- the client has not received the item yet
		if attempt < 10 then C_Timer.After(0.3, function() TryRoll(rollID, attempt + 1) end) end
		return
	end
	local _, map = LP:Zone()
	local choice = ns.Decide(item, map, LP.db)
	if choice then Roll(rollID, item, choice) end
end

LP:On("START_LOOT_ROLL", function(rollID)
	rolled[rollID] = nil
	TryRoll(rollID, 1)
end)

-- "This item will bind to you": confirmed only for rolls made here.
LP:On("CONFIRM_LOOT_ROLL", function(rollID, rollType)
	if not rolled[rollID] then return end
	if LP:Call("ConfirmLootRoll", rollID, rollType) then LP:HidePopup("CONFIRM_LOOT_ROLL", rollID) end
end)

-- Ctrl+Alt: every green being rolled.
function LP:RollGreens()
	local choice, any = self.db.GREEN, false
	if not choice then return false end
	for _, rollID in ipairs(GetActiveLootRollIDs() or {}) do
		if not rolled[rollID] then
			local item = Item(rollID)
			if item and item.quality == 2 and Roll(rollID, item, choice) then any = true end
		end
	end
	return any
end
