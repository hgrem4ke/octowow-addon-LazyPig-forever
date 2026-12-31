-- Invitations, summons, resurrections, duels, battlegrounds, unwanted buffs.
local _, ns = ...
local LP = ns.LP

-- Invitations -------------------------------------------------------------------
local function InQueueOrBG()
	if LP:InBG() then return true end
	for i = 1, GetMaxBattlefieldID() do
		local status = GetBattlefieldStatus(i)
		if status == "confirm" or status == "active" then return true end
	end
	return false
end
LP:On("PARTY_INVITE_REQUEST", function(name, _, _, _, _, _, _, guid)
	local db = LP.db
	if db.DINV and InQueueOrBG() then return end
	local guildie = guid and IsGuildMember(guid)
	local friend = guid and C_FriendList.IsFriend(guid)
	if (db.GINV and guildie) or (db.FINV and friend) or (db.SINV and not guildie and not friend) then
		if not LP:Call("AcceptGroup") then return end
		LP:Notice("LazyPig: joined the group of " .. tostring(name))
		-- without this mark the client's window declines the invitation when it closes
		LP:HidePopup("PARTY_INVITE", nil, function(dialog) dialog.inviteAccepted = 1 end)
	end
end)

-- Summons: accepted at the last moment, so there is time to finish ----------------
LP:On("CONFIRM_SUMMON", function()
	if not LP.db.SUMM then return end
	local left = C_SummonInfo.GetSummonConfirmTimeLeft()
	if left <= 0 then return end
	LP:Print("summon accepted in " .. math.max(math.floor(left - 3), 0) .. " s (Ctrl+Alt: now)")
	C_Timer.NewTicker(1, function(self)
		local now = C_SummonInfo.GetSummonConfirmTimeLeft()
		if now <= 0 or not StaticPopup_FindVisible("CONFIRM_SUMMON") then
			self:Cancel()
		elseif now <= 4 and not UnitAffectingCombat("player") and PlayerCanTeleport() then
			self:Cancel()
			C_SummonInfo.ConfirmSummon()
			LP:HidePopup("CONFIRM_SUMMON")
		end
	end)
end)

-- Resurrection: in an instance, when the caster is out of combat -------------------
local function CasterInCombat(name)
	if issecretvalue(name) or type(name) ~= "string" then return true end
	local prefix, n = "party", GetNumGroupMembers()
	if IsInRaid() then prefix = "raid" end
	for i = 1, n do
		local unit = prefix .. i
		if UnitExists(unit) then
			local full = GetUnitName(unit, true)
			if not issecretvalue(full) and full and full:gsub("[%s%-]+$", "") == name:gsub("[%s%-]+$", "") then
				local combat = UnitAffectingCombat(unit)
				return issecretvalue(combat) or combat
			end
		end
	end
	return true -- not in our group: the player decides
end
LP:On("RESURRECT_REQUEST", function(name)
	if not LP.db.REZ or not IsInInstance() or GetCorpseRecoveryDelay() > 0 or CasterInCombat(name) then return end
	if not LP:Call("AcceptResurrect") then return end
	for _, which in ipairs({"RESURRECT", "RESURRECT_NO_SICKNESS", "RESURRECT_NO_TIMER"}) do LP:HidePopup(which) end
end)

-- Duels ---------------------------------------------------------------------------
local dueling = false
LP:On("DUEL_REQUESTED", function(name)
	dueling = true
	if LP.db.DUEL and not IsShiftKeyDown() then
		dueling = false
		CancelDuel()
		LP:HidePopup("DUEL_REQUESTED")
		LP:Notice(tostring(name) .. ": duel declined")
	end
end)
LP:On("DUEL_FINISHED", function() dueling = false end)
function LP:Duel()
	if dueling or StaticPopup_FindVisible("DUEL_REQUESTED") then
		dueling = false
		CancelDuel()
	elseif UnitIsPlayer("target") and UnitIsFriend("player", "target") then
		self:Call("StartDuel", "target", true)
	end
end

-- Battlegrounds -------------------------------------------------------------------
LP:On("PLAYER_DEAD", function()
	if not LP.db.RBG or not LP:InBG() then return end
	C_Timer.After(0.5, function()
		local soulstone = C_DeathInfo.GetSelfResurrectOptions()
		if UnitIsDead("player") and not (soulstone and #soulstone > 0) then LP:Call("RepopMe") end
	end)
end)
local leaving = false
local function CheckEnd()
	if leaving or not LP.db.LBG or not LP:InBG() or not GetBattlefieldWinner() then return end
	leaving = true
	LP:Print("leaving the battleground in 5 s")
	C_Timer.After(5, function()
		leaving = false
		if LP:InBG() and GetBattlefieldWinner() then LP:Call("LeaveBattlefield") end
	end)
end
LP:On("UPDATE_BATTLEFIELD_STATUS", CheckEnd)
LP:On("PVP_MATCH_COMPLETE", CheckEnd)
LP:On("QUEST_ACCEPT_CONFIRM", function()
	if LP.db.SBG and LP:InBG() then LP:HidePopup("QUEST_ACCEPT") end
end)

-- Unwanted buffs --------------------------------------------------------------------
-- The client lets an addon remove a buff only out of combat. In combat, use the key binding.
local function set(...)
	local t = {}
	for _, name in ipairs({...}) do t[name] = true end
	return t
end
local SALVATION = set("Blessing of Salvation", "Greater Blessing of Salvation")
local MANA = set("Blessing of Wisdom", "Greater Blessing of Wisdom", "Arcane Intellect", "Arcane Brilliance",
	"Divine Spirit", "Prayer of Spirit")
local ASPECT = set("Aspect of the Wolf")

local function PlayerBuffs()
	local list = {}
	for i = 1, 60 do
		local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
		if not ok or issecretvalue(aura) or not aura then break end
		list[i] = not issecretvalue(aura.name) and aura.name or ""
	end
	return list
end

local function Tanking(buffs)
	local class = UnitClassBase("player")
	if class == "WARRIOR" then
		local shield = GetInventoryItemID("player", 17)
		if not shield then return false end
		local _, _, _, _, _, itemClass, itemSubclass = C_Item.GetItemInfoInstant(shield)
		return itemClass == 4 and itemSubclass == 6
	elseif class == "DRUID" then
		local form = GetShapeshiftFormID()
		return form == 5 or form == 8
	elseif class == "PALADIN" then
		for _, name in ipairs(buffs) do if name == "Righteous Fury" then return true end end
	end
	return false
end

local queued = false
local function CheckBuffs()
	queued = false
	local db = LP.db
	if not (db.SALVA or db.MANA) or InCombatLockdown() or LP.db.blocked.CancelUnitBuff then return end
	local buffs = PlayerBuffs()
	local salvation = db.SALVA == 1 or (db.SALVA == 2 and Tanking(buffs))
	for i, name in ipairs(buffs) do
		if (salvation and SALVATION[name]) or (db.MANA and MANA[name]) then
			if LP:Call("CancelUnitBuff", "player", i, "HELPFUL") then LP:Notice("LazyPig: " .. name .. " removed") end
			return -- positions have changed; the aura event brings us back for the next one
		end
	end
end
function LP:QueueBuffCheck()
	if queued then return end
	queued = true
	C_Timer.After(0.3, CheckBuffs)
end
local function Queue() LP:QueueBuffCheck() end
LP:On("UNIT_AURA", function(unit) if unit == "player" and (LP.db.SALVA or LP.db.MANA) then Queue() end end)
LP:On("PLAYER_REGEN_ENABLED", Queue)
LP:On("PLAYER_EQUIPMENT_CHANGED", Queue)
LP:On("UPDATE_SHAPESHIFT_FORM", Queue)

LP:On("UI_ERROR_MESSAGE", function(_, message)
	if not LP.db.ASPECT or InCombatLockdown() or issecretvalue(message) or type(message) ~= "string" then return end
	if not message:find("this [Aa]spect") then return end
	for i, name in ipairs(PlayerBuffs()) do
		if ASPECT[name] then return LP:Call("CancelUnitBuff", "player", i, "HELPFUL") end
	end
end)

-- Protected buttons for the two key bindings that also work in combat.
local function MacroButton(name, text)
	local button = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
	button:RegisterForClicks("AnyUp", "AnyDown")
	button:SetAttribute("type", "macro")
	button:SetAttribute("macrotext", text)
	return button
end
MacroButton("LazyPigSalvationButton", "/cancelaura Greater Blessing of Salvation\n/cancelaura Blessing of Salvation")
MacroButton("LazyPigDropButton", "/cancelaura Warsong Flag\n/cancelaura Silverwing Flag\n/cancelaura Slow Fall\n/cancelaura Noggenfogger Elixir")
