-- Forever names: UnitName returns (name, surname) where name may or may not already hold the surname.
local H = dofile("tests/harness.lua")
local check = H.check

local A = H.NewClient("Me Myself"); H.clients = { A }
local units = {}
A.env.UnitExists = function(u) return u == "player" or units[u] ~= nil end
A.env.UnitName = function(u) if u == "player" then return "Me", "Myself" end local x = units[u]; if x then return x[1], x[2] end end
A.env.GetGuildInfo = function(u) if u == "player" then return "My Guild" end local x = units[u]; return x and x[3] end
local db = A.db

-- an entry saved by 1.8.0 without the surname
db().players["baron"] = { name = "Baron", face = 3, note = "Auto: guild <Olympus EU>", auto = "Olympus EU", guild = "Olympus EU", mine = "x" }
units.mouseover = { "Baron", "Bloggs", "Olympus EU" }
A.fire("UPDATE_MOUSEOVER_UNIT")
check(db().players["baron bloggs"] and db().players["baron bloggs"].name == "Baron Bloggs" and db().players["baron bloggs"].mine == "x", "old first-name entry moved to the full name")
check(db().players["baron"] == nil, "first-name entry gone")
units.target = { "Zeus", "Thunder", "Olympus I" }
A.fire("PLAYER_TARGET_CHANGED")
check(db().players["zeus thunder"] and db().players["zeus thunder"].name == "Zeus Thunder", "(first, surname) -> First Surname")
units.target = { "Hera Queen", "Queen", "Olympus I" }
A.fire("PLAYER_TARGET_CHANGED")
check(db().players["hera queen"] and db().players["hera queen"].name == "Hera Queen", "(full, surname) isn't doubled")
units.target = { "Ares-War", "War", "Olympus I" }
A.fire("PLAYER_TARGET_CHANGED")
check(db().players["ares war"] and db().players["ares war"].name == "Ares War", "(First-Surname, surname) folded")
units.target = { "Me", "Myself", "Olympus I" }
A.fire("PLAYER_TARGET_CHANGED")
check(db().players["me myself"] == nil, "never adds yourself")
db().players["max"] = { name = "Max", face = 3, note = "mine" }
units.target = { "Max", "Power", "Olympus I" }
A.fire("PLAYER_TARGET_CHANGED")
check(db().players["max"] and db().players["max"].note == "mine", "a hand-made first-name entry is left alone")

return H.finish()
