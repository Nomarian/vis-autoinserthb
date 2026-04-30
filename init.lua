#!/usr/bin/env lua

--[[
	vis auto insert hashbang

	If the file is new/empty, but it has an extension or ftdetect recognizes it
	then this will try to insert a hashbang

	Look at export for modifiable options
--]]

local vis, M, export = _G.vis, {}
local env, env_mt = M, {
	__index = function (t,k) return export[k] or _G[k] end
	, __newindex = function (t,k,v) error("Assignment", 2) end
}
local _ENV = setmetatable(env, env_mt)

export = {
	ignore = {
		-- ignore list, will disable functionality for this syntax/extension
		-- [extension or syntax]: BOOL
	}

,	util = { -- [syntax] = "hashbang" --
		awk = "/usr/bin/awk -f"
		-- TODO: if true then use directpath
	}

,	lines = 3 -- how many newlines will be inserted after hb
-- (and also how many lines will there be)

,	directpath = true -- tries to use path directly, fall backs to env
}

local Which do
	local path, count = os.getenv"PATH":gsub(":","/?;")
	if count>1 then path = path .. "/?" end
	function Which -- string|nil --
	(
		executable -- string --
	)
		if type(executable)~="string" then error("not a string", 2) end
		return package.searchpath(executable, path, "","") or nil
	end
end

local Wrap do
	local e = "/usr/bin/env "
	function Wrap(executable)
		if export.directpath then
			return Which(executable) or (e .. executable)
		end
		return e .. executable
	end
end

local ftdetect = vis.ftdetect
local function GetLauncher -- string|bool|nothing, string|nil --
(
	win -- table --
,	file -- table --
)
	--[[
		match syntax to utility
		try to ignore everything first (export.ignore[])
		use file extension to match the utility
	--]]
	--( DO NOTHING
		if
			file.size>0 -- not empty
			or win.syntax==nil -- no syntax
			or file.path==nil -- no filename
			or export.ignore[win.syntax] -- ignore syntax
		then return end
	local ext = file.path:match"[^.]+$"
		if ext==nil -- no extension
			or export.ignore[ext] -- ignored extension
		then return end

	local runner = export.util[ext]
		or export.util[win.syntax]
	if runner then return runner end
	-- export.ignore did not ignore so this can go here
	if ftdetect.utilities[ext] then return Wrap(ext) end

	-- match syntax to utility
	local launchers = {} -- launchers matching syntax
		for launcher, syntax in pairs(ftdetect.utilities) do
			if syntax==win.syntax then
				if export.ignore[launcher] then return end
				runner = export.util[launcher] if runner then return runner end
				table.insert(launchers, launcher)
			end
		end

	-- launcher which matches syntax the most (which to pick?)
	runner = launchers[1]
	return runner and Wrap(runner)
end

local function Event(win)
	local file = win.file
	local text = GetLauncher(win, file)
	if text then
		text = '#!' .. text
		file:insert(0, text)
		if export.lines>0 then
			file:insert( #text, string.rep("\n",export.lines)  )
			-- for some reason there is a space added at the end!
			if export.lines>1 then win.selection:to(export.lines,1) end
		end
	end
	return nil -- do not terminate event propagation
end

-- NOTE: FILE_OPEN cannot be used because it receives file as parameter
-- not the window class which contains win.syntax
local event = vis.events.WIN_OPEN

export.Subscribe = function () vis.events.subscribe(event, Event) end
export.Unsubscribe = function () vis.events.unsubscribe(event, Event) end

export.Subscribe()

return export
