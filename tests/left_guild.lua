-- Players auto-added for a guild rule are removed once seen outside every avoided guild.
local H = dofile("tests/harness.lua")
local check, said = H.check, H.said

local A = H.NewClient("Me Myself"); H.clients = { A }
local units, visible = {}, {}
A.env.UnitExists = function(u) return u == "player" or units[u] ~= nil end
A.env.UnitName = function(u) if u == "player" then return "Me", "Myself" end local x = units[u]; if x then return x[1], x[2] end end
A.env.GetGuildInfo = function(u) if u == "player" then return "My Guild" end local x = units[u]; return x and x[3] end
A.env.UnitIsVisible = function(u) return visible[u] ~= false end
local db = A.db
local function see(event, unit, first, sur, guild) units[unit] = { first, sur, guild }; A.fire(event, unit) end

see("PLAYER_TARGET_CHANGED", "target", "Baron", "Bloggs", "Olympus EU")
check(db().players["baron bloggs"] ~= nil, "added from Olympus EU")
see("PLAYER_TARGET_CHANGED", "target", "Baron", "Bloggs", "Olympus I")
local e = db().players["baron bloggs"]
check(e and e.auto == "Olympus I" and e.note == "Auto: guild <Olympus I>", "moved to another avoided guild: kept, guild updated")
see("UPDATE_MOUSEOVER_UNIT", "mouseover", "Baron", "Bloggs", "Nice Guild")
check(db().players["baron bloggs"] == nil, "left for another guild: removed")
check(said(A, "left <Olympus I>, now in <Nice Guild>"), "removal message")
check(not db().autoSkip["baron bloggs"], "not blocked from being added again")
see("PLAYER_TARGET_CHANGED", "target", "Baron", "Bloggs", "Olympus EU")
check(db().players["baron bloggs"] ~= nil, "rejoined: added again")
see("PLAYER_TARGET_CHANGED", "target", "Baron", "Bloggs", nil)
check(db().players["baron bloggs"] == nil and said(A, "now in no guild"), "no guild on a visible target: removed")

see("PLAYER_TARGET_CHANGED", "target", "Zeus", "Thunder", "Olympus EU")
units.nameplate3 = { "Zeus", "Thunder", nil }; A.fire("NAME_PLATE_UNIT_ADDED", "nameplate3")
check(db().players["zeus thunder"] ~= nil, "nameplate with no guild info: kept")
visible.party1 = false
units.party1 = { "Zeus", "Thunder", nil }
A.env.IsInGroup = function() return true end
A.fire("GROUP_ROSTER_UPDATE")
A.env.IsInGroup = function() return false end
check(db().players["zeus thunder"] ~= nil, "far-away party member with no guild info: kept")

db().players["zeus thunder"].note = "ninja looter"
see("PLAYER_TARGET_CHANGED", "target", "Zeus", "Thunder", "Nice Guild")
check(db().players["zeus thunder"] ~= nil, "edited note: kept after leaving")
see("PLAYER_TARGET_CHANGED", "target", "Hera", "Queen", "Olympus EU")
db().players["hera queen"].face = 2
see("PLAYER_TARGET_CHANGED", "target", "Hera", "Queen", "Nice Guild")
check(db().players["hera queen"] ~= nil, "changed face: kept after leaving")
db().players["max power"] = { name = "Max Power", face = 3, note = "rude" }
see("PLAYER_TARGET_CHANGED", "target", "Max", "Power", "Nice Guild")
check(db().players["max power"] ~= nil, "a hand-made avoid entry is never removed")

see("PLAYER_TARGET_CHANGED", "target", "Ares", "War", "Olympus EU")
A.env.C_FriendList = {
	GetNumWhoResults = function() return 1, 1 end,
	GetWhoInfo = function() return { fullName = "Ares-War", fullGuildName = "" } end,
}
A.fire("WHO_LIST_UPDATE")
check(db().players["ares war"] == nil and said(A, "Removed 1 players from /who"), "/who with no guild: removed, with a summary")

return H.finish()
