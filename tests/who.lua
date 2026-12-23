-- /sma who: searching, adding, rule rotation, the 50-result cap, restoring the who-to-UI setting.
local H = dofile("tests/harness.lua")
local check, said = H.check, H.said

local A = H.NewClient("Me Myself"); H.clients = { A }
A.env.UnitName = function(u) if u == "player" then return "Me", "Myself" end end
A.env.GetGuildInfo = function(u) if u == "player" then return "My Guild" end end
A.env.WhoFrame = { IsShown = function() return false end }
local db = A.db
local sent, toUi = {}, false
local results, total = {}, nil
A.env.C_FriendList = {
	SendWho = function(f) sent[#sent + 1] = f end,
	SetWhoToUi = function(v) toUi = v end,
	GetNumWhoResults = function() return #results, total or #results end,
	GetWhoInfo = function(i) return results[i] end,
}

A.slash("who")
check(sent[1] == 'g-"Olympus"', "searches g-\"Olympus\"")
check(toUi == true, "who results routed to the UI during the search")
results = {
	{ fullName = "Baron-Bloggs", fullGuildName = "Olympus EU" },
	{ fullName = "Zeus Thunder", fullGuildName = "Olympus I" },
	{ fullName = "Nice Person", fullGuildName = "Nice Guild" },
	{ fullName = "Me-Myself", fullGuildName = "Olympus EU" },
}
total = 60
A.fire("WHO_LIST_UPDATE")
check(db().players["baron bloggs"] and db().players["baron bloggs"].name == "Baron Bloggs" and db().players["baron bloggs"].face == 3, "who result added with the full name")
check(db().players["zeus thunder"] ~= nil, "second Olympus guild added")
check(db().players["nice person"] == nil, "a non-matching guild isn't added")
check(db().players["me myself"] == nil, "never adds yourself")
check(toUi == false, "who-to-UI setting restored")
local l = said(A, "2 online in avoided guilds, 2 new")
check(l and l:find("4 of 60", 1, true), "summary mentions the result cap")
check(not said(A, "Added Baron"), "no chat line per player")

A.slash("avoidguild Titans")
A.slash("who")
check(sent[2] == 'g-"Titans"', "the next search uses the next rule")
results = { { fullName = "Baron-Bloggs", fullGuildName = "Olympus EU" } }; total = nil
A.fire("WHO_LIST_UPDATE")
check(said(A, '"Titans": 1 online in avoided guilds, 0 new'), "already known players aren't added again")
A.slash("who")
check(sent[3] == 'g-"Olympus"', "the rules wrap around")

db().autoSkip["zeus thunder"] = true; db().players["zeus thunder"] = nil
results = { { fullName = "Zeus Thunder", fullGuildName = "Olympus I" } }
A.fire("WHO_LIST_UPDATE")
check(db().players["zeus thunder"] == nil, "a deleted auto entry isn't added again")

results = { { fullName = "Hera-Queen", fullGuildName = "Olympus Rising" } }
A.fire("WHO_LIST_UPDATE")
check(db().players["hera queen"] ~= nil and said(A, "Added 1 players"), "your own /who is checked too")

A.slash("who"); check(toUi == true, "set to UI for the search")
H.pump(16)
check(toUi == false and said(A, "didn't answer"), "a search with no answer puts the setting back")

return H.finish()
