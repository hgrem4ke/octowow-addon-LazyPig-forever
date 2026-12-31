-- Gossip windows, repeatable quests, vendors, mounts.
local _, ns = ...
local LP = ns.LP

-- Gossip ----------------------------------------------------------------------
-- The modern client gives an icon instead of the option's type.
local KIND = {[132050] = "banker", [132051] = "battlemaster", [132052] = "binder", [132053] = "gossip", [132054] = "healer",
	[132055] = "petition", [132056] = "tabard", [132057] = "taxi", [132058] = "trainer", [132059] = "unlearn", [132060] = "vendor"}
local AUTO = {banker = true, battlemaster = true, gossip = true, taxi = true, trainer = true, vendor = true}

local function BoundHere()
	local home = GetBindLocation()
	return home and (home == GetSubZoneText() or home == GetZoneText() or home == GetRealZoneText() or home == GetMinimapZoneText())
end

-- The only useful choice of the window, or nil when there is something to decide.
function ns.PickGossip(options, boundHere, inInstance)
	local pick, kind
	for _, option in ipairs(options) do
		local k = KIND[option.overrideIconID or option.icon] or "gossip"
		if k == "unlearn" or option.name:find("[Tt]alent") or (k == "binder" and boundHere) then
			-- never chosen, never in the way
		elseif pick then
			return nil
		else
			pick, kind = option, k
		end
	end
	-- In a dungeon or raid a plain sentence often starts an event or a boss: leave it to the player.
	if not pick or not AUTO[kind] or (inInstance and kind == "gossip") then return nil end
	return pick, kind
end

local chain = {at = 0, n = 0}
local function AutoGossip()
	if not LP.db.GOSSIP or IsShiftKeyDown() then return end
	if C_GossipInfo.GetNumAvailableQuests() > 0 or C_GossipInfo.GetNumActiveQuests() > 0 then return end
	local pick, kind = ns.PickGossip(C_GossipInfo.GetOptions(), BoundHere(), LP:InRaid() or LP:InDungeon())
	if not pick then return end
	-- a conversation that loops must not run forever
	if GetTime() - chain.at > 5 then chain.at, chain.n = GetTime(), 0 end
	chain.n = chain.n + 1
	if chain.n > 8 then return end
	if kind == "taxi" and IsMounted() then LP:Call("Dismount") end
	C_GossipInfo.SelectOptionByIndex(pick.orderIndex)
end

-- Quests ----------------------------------------------------------------------
-- Shift held: takes and hands in quests, and remembers the first one to repeat it (scourgestones, coins...).
local record, picking = {}, false
local function Record(questID)
	-- only a quest the player clicks is repeated; those chosen here just follow one another
	if picking or not LP.db.QUEST or not IsShiftKeyDown() or not questID or questID == 0 or record.id then return end
	record.id = questID
	LP:Notice("LazyPig: repeating this quest while Shift is held")
end
hooksecurefunc(C_GossipInfo, "SelectActiveQuest", function(id) Record(id) end)
hooksecurefunc(C_GossipInfo, "SelectAvailableQuest", function(id) Record(id) end)
hooksecurefunc("SelectActiveQuest", function(i) Record(GetActiveQuestID(i)) end)
hooksecurefunc("SelectAvailableQuest", function(i) Record((select(5, GetAvailableQuestInfo(i)))) end)
hooksecurefunc("GetQuestReward", function(choice)
	if record.id and choice and choice > 0 and GetNumQuestChoices() > 1 then record.reward = choice end
end)

-- active/available: lists of {id, complete}. Returns "active" or "available", and the position in the list.
function ns.PickQuest(active, available, wanted)
	if wanted then
		for i, q in ipairs(active) do if q.id == wanted then return "active", i end end
		for i, q in ipairs(available) do if q.id == wanted then return "available", i end end
		return nil
	end
	if available[1] then return "available", 1 end
	for i, q in ipairs(active) do if q.complete then return "active", i end end
end

local function QuestKeys()
	return LP.db.QUEST and IsShiftKeyDown()
end

LP:On("GOSSIP_SHOW", function()
	if QuestKeys() then
		local active, available = {}, {}
		for i, q in ipairs(C_GossipInfo.GetActiveQuests()) do active[i] = {id = q.questID, complete = q.isComplete} end
		for i, q in ipairs(C_GossipInfo.GetAvailableQuests()) do available[i] = {id = q.questID} end
		local kind, i = ns.PickQuest(active, available, record.id)
		if kind then
			picking = true
			if kind == "active" then
				C_GossipInfo.SelectActiveQuest(active[i].id)
			else
				C_GossipInfo.SelectAvailableQuest(available[i].id)
			end
			picking = false
			return
		end
	end
	AutoGossip()
end)

LP:On("QUEST_GREETING", function()
	if not QuestKeys() then return end
	local active, available = {}, {}
	for i = 1, GetNumActiveQuests() do active[i] = {id = GetActiveQuestID(i), complete = select(2, GetActiveTitle(i))} end
	for i = 1, GetNumAvailableQuests() do available[i] = {id = (select(5, GetAvailableQuestInfo(i)))} end
	local kind, i = ns.PickQuest(active, available, record.id)
	picking = true
	if kind == "active" then SelectActiveQuest(i) elseif kind == "available" then SelectAvailableQuest(i) end
	picking = false
end)

local function Accept()
	if QuestGetAutoAccept and QuestGetAutoAccept() then
		AcknowledgeAutoAcceptQuest()
	else
		LP:Call("AcceptQuest")
	end
end
LP:On("QUEST_DETAIL", function()
	if LP.db.QUEST and (IsShiftKeyDown() or IsAltKeyDown()) then Accept() end
end)
LP:On("QUEST_PROGRESS", function()
	-- a quest that asks for gold is left to the player
	if QuestKeys() and IsQuestCompletable() and (GetQuestMoneyToGet() or 0) == 0 then LP:Call("CompleteQuest") end
end)
LP:On("QUEST_COMPLETE", function()
	if not QuestKeys() then return end
	local choices = GetNumQuestChoices()
	if choices <= 1 then
		LP:Call("GetQuestReward", choices)
	elseif record.reward and record.id == GetQuestID() then
		LP:Call("GetQuestReward", record.reward)
	end
end)
LP:On("MODIFIER_STATE_CHANGED", function(_, down)
	if not IsShiftKeyDown() then record = {} end
	if down == 1 and LP.db.QUEST and (IsShiftKeyDown() or IsAltKeyDown()) and QuestFrameDetailPanel:IsVisible() then Accept() end
end)

-- Vendor: Alt sells the grey items and repairs --------------------------------
local ticker
local function StopVendor()
	if ticker then ticker:Cancel() ticker = nil end
end
local function NextGrey(tried)
	for bag = 0, NUM_BAG_SLOTS or 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.quality == 0 and not info.hasNoValue and not info.isLocked and not tried[bag .. ":" .. slot] then
				return bag, slot, info
			end
		end
	end
end
local function StartVendor()
	if ticker or not LP.db.MERCHANT then return end
	local tried, count, value = {}, 0, 0
	ticker = C_Timer.NewTicker(0.15, function()
		local bag, slot, info = NextGrey(tried)
		if bag then
			tried[bag .. ":" .. slot] = true
			count = count + 1
			value = value + (select(11, C_Item.GetItemInfo(info.hyperlink)) or 0) * (info.stackCount or 1)
			C_Container.UseContainerItem(bag, slot)
			return
		end
		StopVendor()
		if count > 0 then
			LP:Print(count .. " grey item(s) sold" .. (value > 0 and ": " .. C_CurrencyInfo.GetCoinTextureString(value) or ""))
		end
		if CanMerchantRepair() then
			local cost, needed = GetRepairAllCost()
			if needed and cost > 0 then
				if cost > GetMoney() then
					LP:Print("not enough money to repair (" .. C_CurrencyInfo.GetCoinTextureString(cost) .. ")")
				else
					RepairAllItems()
					LP:Print("repaired: " .. C_CurrencyInfo.GetCoinTextureString(cost))
				end
			end
		end
	end)
end
LP:On("MERCHANT_SHOW", function()
	if IsAltKeyDown() then StartVendor() end
end)
LP:On("MERCHANT_CLOSED", StopVendor)
LP:On("MODIFIER_STATE_CHANGED", function(key, down)
	if down == 1 and key:find("ALT") and not IsControlKeyDown() and MerchantFrame:IsShown() and not GetCurrentKeyBoardFocus() then
		StartVendor()
	end
end)

-- Mounts ----------------------------------------------------------------------
-- The client dismounts by itself for most actions (its autoDismount setting); this catches the refusals.
LP:On("UI_ERROR_MESSAGE", function(_, message)
	if not LP.db.DISMOUNT or not IsMounted() or type(message) ~= "string" or issecretvalue(message) then return end
	if message == ERR_ATTACK_MOUNTED or message == ERR_NOT_WHILE_MOUNTED or message == ERR_TAXIPLAYERALREADYMOUNTED
		or message == SPELL_FAILED_NOT_MOUNTED or message:find("mounted") then
		LP:Call("Dismount")
	end
end)
