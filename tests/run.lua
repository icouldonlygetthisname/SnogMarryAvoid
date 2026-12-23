-- Runs every test file. From the repo root: lua tests/run.lua   (add -v for the addon's chat output)
local FILES = { "sharing", "guild_rules", "surnames", "version", "who", "left_guild" }
local failed = 0
for _, name in ipairs(FILES) do
	print("== " .. name)
	local H = dofile("tests/harness.lua")
	H.inRunner = true
	H.verbose = arg[1] == "-v"
	-- each file loads its own harness; mark it so a failure doesn't exit before the others run
	local realDofile = dofile
	dofile = function(path)
		if path == "tests/harness.lua" then return H end
		return realDofile(path)
	end
	local ok, fails = pcall(realDofile, "tests/" .. name .. ".lua")
	dofile = realDofile
	if not ok then
		print("ERROR " .. tostring(fails))
		failed = failed + 1
	elseif fails and fails > 0 then
		failed = failed + 1
	end
end
print(failed == 0 and "\nALL TEST FILES PASS" or ("\n" .. failed .. " TEST FILE(S) FAILED"))
os.exit(failed == 0 and 0 or 1)
