-- The /lp window.
local _, ns = ...
local LP = ns.LP

local OCTO = "|cffeda55f"
local refreshers = {}
local window

function ns.RefreshOptions()
	if window and window:IsShown() then
		for _, fn in ipairs(refreshers) do fn() end
	end
end

local function Text(parent, text, x, y, font)
	local fs = parent:CreateFontString(nil, "ARTWORK", font or "GameFontHighlightSmall")
	fs:SetPoint("TOPLEFT", x, y)
	fs:SetJustifyH("LEFT")
	fs:SetText(text)
	return fs
end

local function Tooltip(widget, title, text)
	widget:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(title, 1, 0.82, 0)
		if text then GameTooltip:AddLine(text, 1, 1, 1, true) end
		GameTooltip:Show()
	end)
	widget:SetScript("OnLeave", GameTooltip_Hide)
end

-- Rolls: one line per rule, one column per choice
local COLUMNS = {{1, "Need"}, {2, "Greed"}, {0, "Pass"}, {false, "By hand"}}
local COLUMN_X, COLUMN_W = 300, 46
local function RollRow(parent, y, key, label, octo)
	Text(parent, (octo and OCTO or "") .. label, 16, y - 4)
	local buttons = {}
	for i, column in ipairs(COLUMNS) do
		local radio = CreateFrame("CheckButton", nil, parent, "UIRadioButtonTemplate")
		radio:SetPoint("TOPLEFT", COLUMN_X + (i - 1) * COLUMN_W + 12, y - 1)
		radio:SetHitRectInsets(-12, -12, -2, -2)
		radio:SetScript("OnClick", function()
			LP.db[key] = column[1]
			ns.RefreshOptions()
		end)
		Tooltip(radio, label, column[2])
		buttons[i] = radio
	end
	table.insert(refreshers, function()
		for i, column in ipairs(COLUMNS) do buttons[i]:SetChecked(LP.db[key] == column[1]) end
	end)
end

local function Check(parent, x, y, label, tooltip, get, toggle)
	local box = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	box:SetSize(22, 22)
	box:SetPoint("TOPLEFT", x, y)
	local text = Text(box, label, 0, 0)
	text:ClearAllPoints()
	text:SetPoint("LEFT", box, "RIGHT", 2, 0)
	box:SetHitRectInsets(0, -text:GetStringWidth() - 4, 0, 0)
	box:SetScript("OnClick", function(self)
		toggle(self:GetChecked() and true or false)
		ns.RefreshOptions()
	end)
	Tooltip(box, label, tooltip)
	table.insert(refreshers, function() box:SetChecked(get() and true or false) end)
end

local function Option(key, label, tooltip, value)
	return {label, tooltip,
		function() if value then return LP.db[key] == value end return LP.db[key] end,
		function(on) LP.db[key] = on and (value or true) or false LP:QueueBuffCheck() end}
end
-- settings the client already has: read and written directly, so both windows always agree
local function Client(cvar, label, tooltip, on, off)
	return {label, tooltip,
		function() return tonumber(C_CVar.GetCVar(cvar) or 0) == on end,
		function(checked)
			if InCombatLockdown() then return LP:Print("this setting cannot be changed in combat.") end
			C_CVar.SetCVar(cvar, checked and on or off)
		end}
end

local GROUPS = {
	{520, -34, "Group", {
		Option("GINV", "Accept invitations: guild"),
		Option("FINV", "Accept invitations: friends"),
		Option("SINV", "Accept invitations: strangers"),
		Option("DINV", "...but not in a battleground"),
		Option("SUMM", "Accept summons before they expire", "Accepted about 4 seconds before the end. Ctrl+Alt accepts at once."),
		Option("REZ", "Accept resurrections in instances", "Only when the caster is in your group and out of combat."),
		Option("DUEL", "Decline duels", "Hold Shift to let one through."),
	}},
	{520, -218, "Remove buffs (out of combat)", {
		Option("SALVA", "Salvation: always", "In combat, use the key binding: the client does not let an addon do it.", 1),
		Option("SALVA", "Salvation: when tanking", "Warrior with a shield, druid in bear form, paladin with Righteous Fury.", 2),
		Option("MANA", "Wisdom, Intellect and Spirit"),
		Option("ASPECT", "Aspect of the Wolf when it blocks a shot"),
	}},
	{520, -336, "Battlegrounds", {
		Option("RBG", "Release at once", "Not with a soulstone ready."),
		Option("LBG", "Leave 5 s after the end"),
		Option("SBG", "Block shared quests"),
	}},
	{760, -34, "NPCs and travel", {
		Option("GOSSIP", "Skip useless conversations", "When an NPC has a single choice. Hold Shift to read. In a dungeon or raid, plain sentences are never chosen: they often start an event or a boss."),
		Option("QUEST", "Quests with Shift", "Hold Shift to take and hand in quests, and to repeat the same one. Alt accepts the quest on screen."),
		Option("MERCHANT", "Alt at a vendor: sell greys, repair"),
		Option("DISMOUNT", "Dismount when needed"),
		Option("SPECIALKEY", "Key combinations", "Ctrl+Alt: roll greens, confirm a window, accept or start a trade, send the mail.\nCtrl+Shift: follow.\nAlt+Shift: inspect.\nCtrl+Alt+Shift held: logout."),
	}},
	{760, -174, "Chat", {
		Option("WORLDDUNGEON", "Hide /world in dungeons"),
		Option("WORLDRAID", "Hide /world in raids"),
		Option("WORLDBG", "Hide /world in battlegrounds"),
		Option("WORLDALWAYS", "Hide /world everywhere"),
		Option("SPAM", "Hide repeated messages", "The same message from the same player within 70 seconds."),
		Option("SPAM_UNCOMMON", "Hide others' rolls: green items"),
		Option("SPAM_RARE", "Hide others' rolls: blue items"),
		Option("SPAM_LOOT", "Hide grey and white loot, shared money"),
		Option("ROLLMSG", "Say what LazyPig rolls"),
	}},
	{760, -402, "Display", {
		Client("lootUnderMouse", "Loot window under the cursor", nil, 1, 0),
		Client("cameraDistanceMaxZoomFactor", "Far camera", nil, 2.6, 1),
		Client("nameplateShowEnemies", "Nameplates: enemies", nil, 1, 0),
		Client("nameplateShowFriendlyPlayers", "Nameplates: friendly players", nil, 1, 0),
	}},
}

local MAX_CUSTOM = 6
local function CustomList(parent, top)
	Text(parent, "Your own items", 16, top, "GameFontNormal")
	Text(parent, "Drag an item into the box or type its exact name, then choose. Useful for any OctoWoW raid.", 16, top - 18)
	local box = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
	box:SetSize(268, 20)
	box:SetPoint("TOPLEFT", 22, top - 36)
	box:SetAutoFocus(false)
	box:SetScript("OnEscapePressed", box.ClearFocus)
	local function FromCursor(self)
		local kind, _, link = GetCursorInfo()
		if kind == "item" and link then
			self:SetText(link:match("%[(.-)%]") or "")
			ClearCursor()
		end
	end
	box:SetScript("OnReceiveDrag", FromCursor)
	box:HookScript("OnMouseDown", FromCursor)
	for i = 1, 3 do
		local choice, word = COLUMNS[i][1], COLUMNS[i][2]
		local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
		button:SetSize(56, 22)
		button:SetPoint("TOPLEFT", 298 + (i - 1) * 60, top - 35)
		button:SetText(word)
		button:SetScript("OnClick", function()
			if strtrim(box:GetText()) == "" then return end
			LP:SetCustom(box:GetText(), choice)
			box:SetText("")
			box:ClearFocus()
		end)
	end
	local rows, page = {}, 0
	local more = Text(parent, "", 16, top - 62 - MAX_CUSTOM * 18)
	local function Refresh()
		local list = {}
		for key, entry in pairs(LP.db.custom) do table.insert(list, {key = key, name = entry.name, choice = entry.choice}) end
		table.sort(list, function(a, b) return a.name < b.name end)
		page = math.max(0, math.min(page, #list - MAX_CUSTOM))
		for i, row in ipairs(rows) do
			local entry = list[i + page]
			row:SetShown(entry ~= nil)
			row.key = entry and entry.key
			if entry then row.text:SetText(ns.WORD[entry.choice] .. "  |cffffffff" .. entry.name .. "|r") end
		end
		more:SetText(#list > MAX_CUSTOM and ("Mouse wheel for the others (" .. #list .. " items)") or "")
	end
	for i = 1, MAX_CUSTOM do
		local row = CreateFrame("Frame", nil, parent)
		row:SetSize(460, 18)
		row:SetPoint("TOPLEFT", 16, top - 60 - (i - 1) * 18)
		local remove = CreateFrame("Button", nil, row, "UIPanelCloseButton")
		remove:SetSize(18, 18)
		remove:SetPoint("LEFT")
		remove:SetScript("OnClick", function() if row.key then LP:SetCustom(LP.db.custom[row.key].name, false) end end)
		row.text = Text(row, "", 24, -3, "GameFontNormalSmall")
		row:EnableMouseWheel(true)
		row:SetScript("OnMouseWheel", function(_, delta) page = page - delta Refresh() end)
		rows[i] = row
	end
	table.insert(refreshers, Refresh)
end

function LP:Window()
	if window then return window end
	window = CreateFrame("Frame", "LazyPigOptionsFrame", UIParent, "BasicFrameTemplateWithInset")
	window:Hide()
	window:SetSize(1010, 620)
	window:SetPoint("CENTER")
	window:SetFrameStrata("DIALOG")
	window:SetToplevel(true)
	window:SetClampedToScreen(true)
	window:SetMovable(true)
	window:EnableMouse(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", window.StartMoving)
	window:SetScript("OnDragStop", window.StopMovingOrSizing)
	window.TitleText:SetText("LazyPig for OctoWoW")
	table.insert(UISpecialFrames, "LazyPigOptionsFrame")

	Text(window, "Automatic rolls", 16, -34, "GameFontNormal")
	for i, column in ipairs(COLUMNS) do
		local head = Text(window, column[2], 0, 0)
		head:ClearAllPoints()
		head:SetPoint("TOP", window, "TOPLEFT", COLUMN_X + (i - 1) * COLUMN_W + 20, -36)
	end
	local y = -52
	for _, rule in ipairs(ns.rules) do
		RollRow(window, y, rule.key, rule.label, rule.octo)
		y = y - 20
	end
	RollRow(window, y - 6, "GREEN", "Green items, with Ctrl+Alt")
	CustomList(window, y - 44)

	for _, group in ipairs(GROUPS) do
		local x, top, title, options = unpack(group)
		Text(window, title, x, top, "GameFontNormal")
		for i, option in ipairs(options) do
			Check(window, x, top - 16 - (i - 1) * 21, unpack(option))
		end
	end
	Text(window, "Keys for logout, reload, duel, removing Salvation and dropping the flag: game menu, Options, Keybindings, LazyPig.", 16, -594)
	window:SetScript("OnShow", ns.RefreshOptions)
	return window
end
