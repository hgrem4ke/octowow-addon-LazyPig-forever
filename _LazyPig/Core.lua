-- LazyPig for World of Warcraft: Forever, with the OctoWoW raids and items.
-- Rewritten from the 1.12 addon (Ogrisch, mrmr, Lexie, TrumpetX, Obsideus): the modern client has none of
-- the functions the original replaces, and replacing them would break protected buttons in combat.
local ADDON, ns = ...

LazyPig = {}
local LP = LazyPig
ns.LP = LP

LAZYPIG_KEYCAT = "LazyPig"
BINDING_NAME_LAZYPIG_MENU = "Open the LazyPig window"
BINDING_NAME_LAZYPIG_LOGOUT = "Logout"
BINDING_NAME_LAZYPIG_RELOAD = "Reload UI"
BINDING_NAME_LAZYPIG_STUCK = "Unstuck"
BINDING_NAME_LAZYPIG_DUEL = "Duel: request / cancel"
_G["BINDING_NAME_CLICK LazyPigSalvationButton:LeftButton"] = "Remove Salvation (works in combat)"
_G["BINDING_NAME_CLICK LazyPigDropButton:LeftButton"] = "Drop flag / remove Slow Fall (works in combat)"

-- Settings ------------------------------------------------------------------
-- Rolls: 1 need, 2 greed, 0 pass, false = roll by hand. Only personal tokens roll by themselves at first:
-- a roll cannot be taken back, so everything else waits for a choice in /lp.
local defaults = {
	SAND = 1, RUNE = 1, GREEN = 2,
	ZG = false, MC = false, BWL = false, AQ = false, AQMOUNT = false, NAXX = false, KARA = false, ES = false,
	CLOTH = false, FOOD = false, AV = false,
	ROLLMSG = true,
	GINV = true, FINV = true, SINV = false, DINV = true,
	SUMM = true, REZ = true, DUEL = false,
	RBG = true, LBG = true, SBG = false,
	GOSSIP = true, QUEST = true, MERCHANT = true, DISMOUNT = true, SPECIALKEY = true,
	SALVA = false, MANA = false, ASPECT = false,
	WORLDDUNGEON = false, WORLDRAID = false, WORLDBG = false, WORLDALWAYS = false,
	SPAM = false, SPAM_UNCOMMON = false, SPAM_RARE = false, SPAM_LOOT = false,
}

function LP:Print(text)
	DEFAULT_CHAT_FRAME:AddMessage("|cffeda55fLazyPig:|r " .. text)
end

function LP:Notice(text)
	UIErrorsFrame:AddMessage(text, 1, 0.82, 0)
end

-- The client may keep a function for its own interface. Calling it then shows an error box, so it is called
-- only until the first refusal; the refusal is remembered and said once.
function LP:Call(name, ...)
	local fn = _G[name]
	if type(fn) ~= "function" or self.db.blocked[name] then return false end
	fn(...)
	-- a refusal is announced during the call itself
	return not self.db.blocked[name]
end

local function OnBlocked(addon, name)
	if addon ~= ADDON then return end
	name = tostring(name):gsub("[%(%)]", "")
	if LP.db.blocked[name] then return end
	LP.db.blocked[name] = true
	LP:Print("the client keeps |cffffffff" .. name .. "|r for its own buttons, so LazyPig will not use it any more.")
end

-- Places --------------------------------------------------------------------
function LP:Zone()
	local _, kind, _, _, _, _, _, map = GetInstanceInfo()
	return kind, map
end
function LP:InRaid() return (self:Zone()) == "raid" end
function LP:InDungeon() return (self:Zone()) == "party" end
function LP:InBG() return (self:Zone()) == "pvp" end

-- Popups --------------------------------------------------------------------
-- The client's own window opens after our event, hence the short delay.
function LP:HidePopup(which, data, before)
	C_Timer.After(0.1, function()
		local dialog = StaticPopup_FindVisible(which, data)
		if not dialog then return end
		if before then before(dialog) end
		StaticPopup_Hide(which, data)
	end)
end

-- Events --------------------------------------------------------------------
local frame = CreateFrame("Frame")
local handlers = {}
function LP:On(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		frame:RegisterEvent(event)
	end
	table.insert(handlers[event], fn)
end
frame:SetScript("OnEvent", function(_, event, ...)
	for _, fn in ipairs(handlers[event]) do fn(...) end
end)

LP:On("ADDON_LOADED", function(name)
	if name ~= ADDON then return end
	LPCONFIG = type(LPCONFIG) == "table" and LPCONFIG or {}
	for key, value in pairs(defaults) do
		if LPCONFIG[key] == nil then LPCONFIG[key] = value end
	end
	LPCONFIG.custom = LPCONFIG.custom or {}
	LPCONFIG.blocked = {}
	LP.db = LPCONFIG
end)
LP:On("ADDON_ACTION_BLOCKED", OnBlocked)
LP:On("ADDON_ACTION_FORBIDDEN", OnBlocked)
LP:On("PLAYER_LOGIN", function()
	LP:Print("type |cff00eeee/lp|r for the options.")
end)

function LP:Toggle()
	local window = self:Window()
	window:SetShown(not window:IsShown())
end

SLASH_LAZYPIG1, SLASH_LAZYPIG2 = "/lp", "/lazypig"
SlashCmdList.LAZYPIG = function(msg)
	-- /lp need|greed|pass|remove <item>
	local verb, item = strtrim(msg or ""):match("^(%a+)%s+(.+)$")
	local choice = verb and ({need = 1, greed = 2, pass = 0, remove = false})[verb:lower()]
	if choice ~= nil then
		LP:SetCustom(item, choice)
	else
		LP:Toggle()
	end
end
