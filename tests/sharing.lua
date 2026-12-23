-- Sharing protocol between three clients: direct swaps, guild opt-in, unsolicited data, review on invite.
local H = dofile("tests/harness.lua")
local check = H.check

local A = H.NewClient("Alice Smith"); A.inGuild = true
local B = H.NewClient("Bob Jones"); B.inGuild = true
local C = H.NewClient("Carol Ray"); C.inGuild = true -- guild mate who never opts in
H.clients = { A, B, C }

local function addAvoid(c, who, note)
	c.db().players[who:lower()] = { name = who, face = 3, note = note, role = "TANK" }
end
local function sharedKeys(c)
	local out = {}
	for sender, box in pairs(c.db().inbox) do
		for k in pairs(box.entries) do out[#out + 1] = sender .. ">" .. k .. "(" .. box.via .. ")" end
	end
	table.sort(out)
	return table.concat(out, ", ")
end

addAvoid(A, "Idiot One", "ninja looter")
addAvoid(B, "Idiot Two", "afk in dungeon")
addAvoid(C, "Idiot Three", "carol private")

-- Direct swap, declined
A.slash("share Bob Jones")
H.pump(1)
check(#B.popups == 1 and B.popups[1].which == "SNOGMARRYAVOID_OFFER", "B got the offer popup")
B.env.StaticPopupDialogs.SNOGMARRYAVOID_OFFER.OnCancel(nil, B.popups[1].data, "clicked")
H.pump(2)
check(sharedKeys(A) == "" and sharedKeys(B) == "", "nothing exchanged after decline")

-- Direct swap, accepted
A.slash("share Bob Jones")
H.pump(1)
B.env.StaticPopupDialogs.SNOGMARRYAVOID_OFFER.OnAccept(nil, B.popups[2].data)
H.pump(3)
check(sharedKeys(A) == "bob jones>idiot two(direct)", "A received B's list")
check(sharedKeys(B) == "alice smith>idiot one(direct)", "B received A's list")
check(sharedKeys(C) == "", "C received nothing")

-- Unsolicited data rejected
C.env.C_ChatInfo.SendAddonMessage("SnogMarryAvoid", "BEGIN\tdirect", "WHISPER", "Alice Smith")
C.env.C_ChatInfo.SendAddonMessage("SnogMarryAvoid", "E\tSpam Guy\t\tfake", "WHISPER", "Alice Smith")
C.env.C_ChatInfo.SendAddonMessage("SnogMarryAvoid", "END", "WHISPER", "Alice Smith")
H.pump(1)
check(not sharedKeys(A):find("spam"), "A ignored an unsolicited transfer")

-- Guild: only A opts in
A.slash("guild")
H.pump(3)
check(sharedKeys(B) == "alice smith>idiot one(direct)", "B (not opted in) got no guild data")
check(sharedKeys(C) == "", "C got nothing")

-- Guild: B opts in too
B.slash("guild")
H.pump(5)
check(sharedKeys(A) == "bob jones>idiot two(guild)", "A has B's list via guild")
check(sharedKeys(B) == "alice smith>idiot one(guild)", "B has A's list via guild")
check(sharedKeys(C) == "", "C (not opted in) still got nothing")

-- B changes the list, opts out and in again
B.db().players["idiot two"] = nil
addAvoid(B, "Idiot Four", "new")
B.slash("guild") -- off
H.pump(3)
check(sharedKeys(A) == "", "A dropped B's guild list after B opted out")
check(sharedKeys(B) == "", "B dropped guild lists after opting out")
B.slash("guild") -- on again
H.pump(5)
check(sharedKeys(A) == "bob jones>idiot four(guild)", "A got B's updated list (deletion carried over)")

-- A player with one report is under review: not declined, but warned
local declined = false
A.env.DeclineGroup = function() declined = true end
A.fire("PARTY_INVITE_REQUEST", "Idiot Four", false, false, false, true, false, nil, false)
check(not declined, "invite from a 1-report player is not declined (review)")
check(H.said(A, "proceed with care") ~= nil, "review warning printed")

local leaked = false
for _, c in ipairs({ A, B }) do
	for _, box in pairs(c.db().inbox) do for _, e in pairs(box.entries) do if e.note then leaked = true end end end
end
check(not leaked, "no notes in received entries")

A.slash("Idiot One") -- opens the window
A.env.StaticPopupDialogs.SNOGMARRYAVOID_DELETE_ALL.OnAccept()
check(next(A.db().players) == nil and next(A.db().inbox) == nil, "Delete all cleared own and received entries")

return H.finish()
