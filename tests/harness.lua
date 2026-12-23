-- Offline test harness: loads SnogMarryAvoid.lua into one or more fake WoW clients with a stubbed
-- API, so the logic (sharing protocol, guild rules, names, version check, /who) can be checked
-- outside the game. It can't check frames, nameplates or tooltips.
--
-- Run all tests from the repo root:   lua tests/run.lua
-- A single test:                      lua tests/<name>.lua
--
-- Unknown globals return a callable dummy, so code that only touches the UI still runs. Stub
-- anything a test depends on explicitly (UnitName, GetGuildInfo, IsInGroup, C_FriendList...).

local H = {}
H.ADDON_FILE = "SnogMarryAvoid.lua"
H.clients = {}
H.now = 0

local function dummy()
	local d = {}
	setmetatable(d, { __index = function() return dummy() end, __call = function() return dummy() end })
	return d
end

local function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
local function strsplit(sep, s, n)
	local out, start = {}, 1
	while true do
		if n and #out == n - 1 then out[#out + 1] = s:sub(start); break end
		local i = s:find(sep, start, true)
		if not i then out[#out + 1] = s:sub(start); break end
		out[#out + 1] = s:sub(start, i - 1)
		start = i + #sep
	end
	return unpack(out)
end

-- Globals that must read as nil rather than a dummy.
local NIL_GLOBALS = { SnogMarryAvoidDB = true, LFGInvitePopup = true, canaccessvalue = true, UnitNameUnmodified = true }

-- name is "First Surname"; ver is the addon version this client reports (default "1.0.0").
-- opts.consent = false leaves sharing consent unanswered.
function H.NewClient(name, ver, opts)
	opts = opts or {}
	local c = { name = name, timers = {}, popups = {}, log = {}, inbox = {} }
	local env = {}
	local onEvent
	c.env = env
	local frameCount = 0
	env.C_AddOns = { GetAddOnMetadata = function() return ver or "1.0.0" end }
	env.CreateFrame = function()
		frameCount = frameCount + 1
		local f = dummy()
		rawset(f, "SetScript", function(_, script, fn) if script == "OnEvent" and frameCount == 1 then onEvent = fn end end)
		return f
	end
	env.print = function(msg) c.log[#c.log + 1] = msg; if H.verbose then print("  [" .. name .. "] " .. msg) end end
	env.strtrim, env.strsplit, env.strlower = strtrim, strsplit, string.lower
	env.pairs, env.ipairs, env.type, env.select, env.tonumber, env.tostring = pairs, ipairs, type, select, tonumber, tostring
	env.string, env.table, env.math, env.unpack, env.next, env.pcall = string, table, math, unpack, next, pcall
	env.setmetatable = setmetatable
	env.tinsert = table.insert
	env.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
	env.time = function() return H.now end
	env.GetTime = function() return H.now end
	env.Enum = { SendAddonMessageResult = { Success = 0, AddonMessageThrottle = 3 }, SocialWhoOrigin = { Social = 1 } }
	env.Constants = { CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " ", CHARACTERNAME_REALMNAME_SEPARATOR = "-" } }
	env.RegionalUniqueNamesEnabled = function() return true end
	env.UnitExists = function(u) return u == "player" end
	env.UnitIsPlayer = function() return true end
	env.UnitIsVisible = function() return true end
	env.UnitName = function(u) if u == "player" then return name, name:match("(%S+)$") end end
	env.UnitGUID = function() return nil end
	env.GetGuildInfo = function() return nil end
	env.IsInGuild = function() return c.inGuild end
	env.IsInGroup = function() return false end
	env.IsInRaid = function() return false end
	env.WHO_TAG_GUILD = "g-"
	env.StaticPopupDialogs = {}
	env.StaticPopup_Show = function(which, a1, a2, data) c.popups[#c.popups + 1] = { which = which, a1 = a1, a2 = a2, data = data } end
	env.C_Timer = {
		After = function(d, fn) c.timers[#c.timers + 1] = { at = H.now + d, fn = fn } end,
		NewTimer = function(d, fn) local t = { at = H.now + d, fn = fn }; c.timers[#c.timers + 1] = t; return { Cancel = function() t.cancelled = true end } end,
		NewTicker = function(d, fn) local t = { every = d, at = H.now + d, fn = fn }; c.timers[#c.timers + 1] = t; return { Cancel = function() t.cancelled = true end } end,
	}
	env.C_ChatInfo = {
		RegisterAddonMessagePrefix = function() end,
		SendAddonMessage = function(prefix, msg, chatType, target)
			for _, other in ipairs(H.clients) do
				if other ~= c then
					if (chatType == "GUILD" and other.inGuild and c.inGuild)
						or (chatType == "WHISPER" and other.name:lower() == target:lower()) then
						other.inbox[#other.inbox + 1] = { prefix, msg, chatType, c.name }
					end
				end
			end
			return 0
		end,
	}
	env.C_PartyInfo = {}
	env.C_NamePlate = { GetNamePlateForUnit = function() return nil end, GetNamePlates = function() return {} end }
	env.SlashCmdList = {}
	env.CreateAtlasMarkup = function() return "" end
	env.CreateDataProvider = function(t) return { ForEach = function(_, fn) for _, v in ipairs(t) do fn(v) end end } end
	env.BNGetNumFriends = function() return 0 end
	env.BNGetInfo = function() return 1, opts.battleTag or (name:gsub(" ", "") .. "#1234") end
	env.C_BattleNet = { GetGameAccountInfoByGUID = function() end }
	env.Minimap = { GetWidth = function() return 140 end }
	setmetatable(env, { __index = function(_, k) if NIL_GLOBALS[k] then return nil end return dummy() end })
	env._G = env
	local chunk = assert(loadfile(H.ADDON_FILE))
	setfenv(chunk, env)
	chunk("SnogMarryAvoid")
	c.fire = function(event, ...) onEvent(dummy(), event, ...) end
	c.fire("ADDON_LOADED", "SnogMarryAvoid")
	if opts.consent ~= false then env.SnogMarryAvoidDB.consent = true end
	c.db = function() return env.SnogMarryAvoidDB end
	c.slash = function(msg) env.SlashCmdList.SNOGMARRYAVOID(msg) end
	return c
end

-- Advance time, run due timers, deliver addon messages.
function H.pump(seconds)
	local stop = H.now + seconds
	repeat
		H.now = H.now + 0.1
		for _, c in ipairs(H.clients) do
			for _, t in ipairs(c.timers) do
				if not t.cancelled and not t.done and t.at <= H.now then
					t.fn()
					if t.every then t.at = H.now + t.every else t.done = true end
				end
			end
		end
		for _, c in ipairs(H.clients) do
			local msgs = c.inbox; c.inbox = {}
			for _, m in ipairs(msgs) do c.fire("CHAT_MSG_ADDON", m[1], m[2], m[3], m[4], "", 0, 0, "", 0) end
		end
	until H.now >= stop
end

-- The first chat line of client c containing s, or nil.
function H.said(c, s)
	for _, l in ipairs(c.log) do if l:find(s, 1, true) then return l end end
end

function H.count(c, s)
	local n = 0
	for _, l in ipairs(c.log) do if l:find(s, 1, true) then n = n + 1 end end
	return n
end

H.fails = 0
function H.check(ok, msg)
	print((ok and "PASS " or "FAIL ") .. msg)
	if not ok then H.fails = H.fails + 1 end
end

-- Call at the end of a test file. Exits non-zero on failure when run on its own.
function H.finish()
	print(H.fails == 0 and "ALL PASS" or (H.fails .. " FAILED"))
	if H.fails > 0 and not H.inRunner then os.exit(1) end
	return H.fails
end

return H
