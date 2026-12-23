-- Built-in Olympus rule, your own guild rules, match modes, roles from the group, own guild mates.
local H = dofile("tests/harness.lua")
local check = H.check

local A = H.NewClient("Me Myself"); H.clients = { A }
local units = {
	target = { "Zeus Thunder", "Olympus Rising" },
	mouseover = { "Hera Queen", "Nice Guild" },
	party1 = { "Mate Guildy", "My Guild" },
	party2 = { "Ares War", "OLYMPUS" },
}
A.env.UnitExists = function(u) return u == "player" or units[u] ~= nil end
A.env.UnitName = function(u)
	if u == "player" then return "Me Myself", "Myself" end
	local x = units[u]; if x then return x[1], x[1]:match("(%S+)$") end
end
A.env.GetGuildInfo = function(u) if u == "player" then return "My Guild" end local x = units[u]; return x and x[2] end
A.env.UnitGroupRolesAssigned = function(u) return u == "party2" and "TANK" or "NONE" end
local db = A.db

A.fire("PLAYER_TARGET_CHANGED")
check(db().players["zeus thunder"] ~= nil, "built-in Olympus rule adds the target")
A.slash("avoidguild Olympus")
A.slash("avoidguild remove Olympus")
check(#db().avoidGuilds == 0, "the built-in rule can't be added or removed")
A.env.IsInGroup = function() return true end
A.fire("GROUP_ROSTER_UPDATE")
check(db().players["ares war"] and db().players["ares war"].role == "TANK", "party member in OLYMPUS added with their role")
check(db().players["mate guildy"] == nil, "own guild mates never added")
A.fire("UPDATE_MOUSEOVER_UNIT")
check(db().players["hera queen"] == nil, "a guild without Olympus in its name isn't matched")

-- Olympus anywhere in the name
units.target = { "Apollo Sun", "The Olympus Crew" }
A.fire("PLAYER_TARGET_CHANGED")
check(db().players["apollo sun"] ~= nil, "built-in rule matches Olympus anywhere in the name")

-- Your own rules: starts with (default), contains, exact
A.slash("avoidguild Knights")
units.target = { "Kay One", "Knights II" }; A.fire("PLAYER_TARGET_CHANGED")
check(db().players["kay one"] ~= nil, "starts-with rule matches Knights II")
units.target = { "Kay Two", "The Knights" }; A.fire("PLAYER_TARGET_CHANGED")
check(db().players["kay two"] == nil, "starts-with rule doesn't match The Knights")
A.slash("avoidguild contains Knights")
check(db().guildMatch["knights"] == "contains", "adding again with contains changes the rule")
A.fire("PLAYER_TARGET_CHANGED")
check(db().players["kay two"] ~= nil, "contains rule matches The Knights")
A.slash("avoidguild exact Rogues")
units.target = { "Rae One", "Rogues Inc" }; A.fire("PLAYER_TARGET_CHANGED")
check(db().players["rae one"] == nil, "exact rule doesn't match Rogues Inc")
units.target = { "Rae Two", "rogues" }; A.fire("PLAYER_TARGET_CHANGED")
check(db().players["rae two"] ~= nil, "exact rule matches rogues (case ignored)")

-- Removing a rule drops the untouched entries it added, keeps edited ones
db().players["kay one"].face = 1
A.slash("avoidguild remove Knights")
check(db().players["kay two"] == nil, "removing a rule drops its untouched entries")
check(db().players["kay one"] ~= nil, "removing a rule keeps entries you changed")
check(db().players["zeus thunder"] ~= nil, "removing your rule keeps built-in entries")

-- A deleted auto entry stays deleted
db().autoSkip["zeus thunder"] = true; db().players["zeus thunder"] = nil
units.target = { "Zeus Thunder", "Olympus Rising" }; A.fire("PLAYER_TARGET_CHANGED")
check(db().players["zeus thunder"] == nil, "a deleted auto entry isn't added again")

return H.finish()
