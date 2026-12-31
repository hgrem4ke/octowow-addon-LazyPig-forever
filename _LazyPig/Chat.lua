-- Chat filters. The client skips them by itself for messages it hides from addons.
local _, ns = ...
local LP = ns.LP

local REPEAT = 70 -- seconds during which the same message from the same player is hidden
local seen, cleaned = {}, 0

local function IsRepeat(text, lineID, guid, now)
	local key = tostring(guid) .. text
	local last = seen[key]
	-- one message reaches every chat window with the same line number
	if last and last.line == lineID then return last.hidden end
	local hidden = last ~= nil and now - last.at < REPEAT
	seen[key] = {at = hidden and last.at or now, line = lineID, hidden = hidden}
	if now - cleaned > REPEAT then
		cleaned = now
		for k, v in pairs(seen) do if now - v.at > REPEAT then seen[k] = nil end end
	end
	return hidden
end
ns.IsRepeat = IsRepeat

local function Players(_, event, text, _, _, _, _, _, _, _, channel, _, lineID, guid)
	local db = LP.db
	if event == "CHAT_MSG_CHANNEL" and type(channel) == "string" and channel:lower() == "world" then
		if db.WORLDALWAYS or (db.WORLDRAID and LP:InRaid()) or (db.WORLDDUNGEON and LP:InDungeon()) or (db.WORLDBG and LP:InBG()) then
			return true
		end
	end
	if db.SPAM and guid ~= UnitGUID("player") then
		if IsRepeat(text, lineID, guid, GetTime()) then return true end
	end
	return false
end

-- Hides other players' choices and dice; never what somebody wins or receives in green or better, nor your own lines.
function ns.HideLoot(text, db)
	local you = text:find("You ") or text:find(UnitName("player"), 1, true)
	local result = text:find(" [Ww]on") or text:find("receive")
	local quality = tonumber(text:match("|cnIQ(%d)")) or (text:find("1eff00") and 2) or (text:find("0070dd") and 3)
		or (text:find("9d9d9d") and 0) or (text:find("ffffff") and 1)
	if not you and not result and ((db.SPAM_UNCOMMON and quality == 2) or (db.SPAM_RARE and quality == 3)) then return true end
	if db.SPAM_LOOT and not you and (quality == 0 or quality == 1) then return true end
	return false
end

local function Loot(_, _, text)
	return ns.HideLoot(text, LP.db)
end
local function Money(_, _, text)
	return LP.db.SPAM_LOOT and text:find("share of the loot") ~= nil
end

for _, event in ipairs({"CHAT_MSG_CHANNEL", "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE"}) do
	ChatFrameUtil.AddMessageEventFilter(event, Players)
end
ChatFrameUtil.AddMessageEventFilter("CHAT_MSG_LOOT", Loot)
ChatFrameUtil.AddMessageEventFilter("CHAT_MSG_MONEY", Money)
