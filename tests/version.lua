-- "A newer version is available" notice between guild mates.
local H = dofile("tests/harness.lua")
local check, said, count = H.check, H.said, H.count

local Old = H.NewClient("Olly Old", "1.8.1"); Old.inGuild = true
local New = H.NewClient("Nina New", "1.9.0"); New.inGuild = true
local Same = H.NewClient("Sam Same", "1.8.1"); Same.inGuild = true
H.clients = { Old, New, Same }
for _, c in ipairs(H.clients) do c.fire("PLAYER_ENTERING_WORLD", true, false) end
H.pump(15)
check(said(Old, "newer version (1.9.0)"), "old client told about 1.9.0 via guild")
check(said(Same, "newer version (1.9.0)"), "second old client told too")
check(not said(New, "newer version"), "newest client not told")
check(Old.db().newestVersion == "1.9.0", "newest version remembered")
New.fire("PLAYER_ENTERING_WORLD", false, true); H.pump(15)
check(count(Old, "newer version") == 1, "notice once per session")

local Late = H.NewClient("Lara Late", "1.7.0"); Late.inGuild = true; H.clients[#H.clients + 1] = Late
Late.fire("PLAYER_ENTERING_WORLD", true, false); H.pump(15)
check(said(Late, "newer version (1.9.0)"), "late old client hears about the newest via whisper replies")
check(count(Late, "newer version (1.9.0)") == 1, "told about 1.9.0 once despite several replies")

local Old2 = H.NewClient("Olly Old", "1.8.1")
Old2.db().newestVersion = Old.db().newestVersion
Old2.fire("PLAYER_ENTERING_WORLD", true, false)
check(said(Old2, "newer version (1.9.0)"), "notice repeats at the next login until updated")
local Up = H.NewClient("Olly Old", "1.9.0"); Up.db().newestVersion = "1.9.0"
Up.fire("PLAYER_ENTERING_WORLD", true, false)
check(not said(Up, "newer version") and Up.db().newestVersion == nil, "cleared after updating")

New.env.C_ChatInfo.SendAddonMessage("SnogMarryAvoid", "VER\t99|cffff0000x", "WHISPER", "Sam Same"); H.pump(1)
check(count(Same, "newer version") == 1, "junk version ignored")

return H.finish()
