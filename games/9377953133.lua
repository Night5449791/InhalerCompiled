local loadstring = function(...)
	local res, err = loadstring(...)
	if err and vape then vape:CreateNotification('Vape', 'Failed to load : '..err, 30, 'alert') end
	return res
end
local isfile = isfile or function(file)
	local suc, res = pcall(function() return readfile(file) end)
	return suc and res ~= nil and res ~= ''
end
local function downloadFile(path, func)
	if not isfile(path) then
		local suc, res = pcall(function()
			local commit = isfile('InhalerV4/profiles/commit.txt') and readfile('InhalerV4/profiles/commit.txt') or 'main'
			return game:HttpGet('https://raw.githubusercontent.com/Night5449791/InhalerCompiled/'..commit..'/'..select(1, path:gsub('InhalerV4/', '')), true)
		end)
		if not suc or res == '404: Not Found' then error(res) end
		if path:find('.lua') then res = '--This watermark is used to delete the file if its cached, remove it to make the file persist after inhaler updates.\n'..res end
		writefile(path, res)
	end
	return (func or readfile)(path)
end
local run = function(func)
	func()
end
local queue_on_teleport = queue_on_teleport or function() end
local cloneref = cloneref or function(obj)
	return obj
end

local playersService = cloneref(game:GetService('Players'))
local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))
local runService = cloneref(game:GetService('RunService'))
local inputService = cloneref(game:GetService('UserInputService'))
local httpService = cloneref(game:GetService('HttpService'))

local gameCamera = cloneref(workspace.CurrentCamera or workspace:FindFirstChildWhichIsA('Camera'))
local lplr = playersService.LocalPlayer
local vape = shared.vape
local entitylib = vape.Libraries.entity
local targetinfo = vape.Libraries.targetinfo
local sessioninfo = vape.Libraries.sessioninfo
local whitelist = vape.Libraries.whitelist

local Remotes = {}

run(function()
	if not replicatedStorage then return end

	for _, name in {'SwordSwingRemote', 'HFR', 'HR', 'Equip', 'Duel', 'EvalRemote', 'Message'} do
		local event = replicatedStorage:FindFirstChild(name)
		if event then Remotes[name] = event end
	end
end)

entitylib.targetCheck = function(entity)
	if entity.TeamCheck then
		return entity:TeamCheck()
	end
	if entity.NPC then return true end

	local player = entity.Player
	if table.find(vape.Categories.Friends.ListEnabled, player.Name) then return false end
	if not select(2, whitelist:get(player)) then return false end

	local team, targetTeam = lplr.Team, player.Team
	if not team or not targetTeam then return true end
	return team ~= targetTeam
end

entitylib.getEntityColor = function(entity)
	entity = entity.Player
	if not (entity and vape.Settings.Modules.Options['Use team color'].Enabled) then return end

	local friends = vape.Categories.Friends
	if table.find(friends.ListEnabled, entity.Name) then
		local color = friends.Options['Friends color']
		return Color3.fromHSV(color.Hue, color.Sat, color.Value)
	end

	local teamColor = entity.TeamColor
	return tostring(teamColor) ~= 'White' and teamColor.Color or nil
end

sessioninfo:AddItem('Kills', 0)

vape:Clean(function()
	table.clear(Remotes)
end)

entitylib.start()

for _, v in {'Reach', 'HitBoxes', 'SilentAim', 'TriggerBot', 'AutoClicker', 'Phase', 'VehicleModifications'} do
	vape:Remove(v)
end


run(function()
	local Reach
	local Expand
	local current
	local modified = {}
	
	local function restore()
		for handle, size in modified do
			if handle.Parent then
				handle.Size = size
			end
		end
		table.clear(modified)
		current = nil
	end
	
	local function getHandle()
		local character = lplr.Character
		if not character then return end
	
		for _, tool in character:GetChildren() do
			if tool:IsA('Tool') then
				local handle = tool:FindFirstChild('Handle')
				if handle and handle:IsA('BasePart') then
					return handle
				end
			end
		end
	end
	
	Reach = vape.Categories.Combat:CreateModule({
		Name = 'Reach',
		Function = function(callback)
			if callback then
				repeat
					local handle = getHandle()
					if handle ~= current then
						restore()
						current = handle
					end
					if handle then
						if not modified[handle] then
							modified[handle] = handle.Size
						end
						local size = modified[handle] + Vector3.new(Expand.Value, Expand.Value, Expand.Value)
						if handle.Size ~= size then
							handle.Size = size
						end
					end
					task.wait(0.1)
				until not Reach.Enabled
			else
				restore()
			end
		end,
		Tooltip = 'Expands the equipped sword handle hitbox. Server-side swing validation may still reject long hits'
	})
	Expand = Reach:CreateSlider({
		Name = 'Expand',
		Min = 0,
		Max = 8,
		Default = 2,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	Reach:Clean(restore)
	
end)

run(function()
	local Killaura
	local Targets
	local Range
	local Delay
	local MaxTargets
	
	local fireTouch = typeof(firetouchinterest) == 'function' and firetouchinterest or nil
	
	local function swingAt(entities)
		if not fireTouch or not entitylib.isAlive or #entities == 0 then return end
	
		local character = entitylib.character.Character
		local tool = character and character:FindFirstChildOfClass('Tool')
		local handle = tool and tool:FindFirstChild('Handle')
		if not handle then return end
	
		local roots = {}
		for _, entity in entities do
			local root = entity.RootPart
			if root then
				roots[#roots + 1] = root
			end
		end
		if #roots == 0 then return end
	
		pcall(tool.Activate, tool)
		for _, root in roots do
			pcall(fireTouch, handle, root, 0)
		end
		task.wait(0.01)
		for _, root in roots do
			pcall(fireTouch, handle, root, 1)
		end
	end
	
	Killaura = vape.Categories.Blatant:CreateModule({
		Name = 'Killaura',
		Function = function(callback)
			if callback then
				repeat
					local entities = entitylib.AllPosition({
						Range = math.min(Range.Value, 7),
						Part = 'RootPart',
						Players = Targets.Players.Enabled,
						NPCs = Targets.NPCs.Enabled,
						Wallcheck = Targets.Walls.Enabled and true or nil,
						Limit = MaxTargets.Value
					})
					swingAt(entities)
					task.wait(Delay.Value)
				until not Killaura.Enabled
			end
		end,
		Tooltip = 'Swings your equipped sword through nearby targets in one arc. The game checks handle size, transparency and swing timing, so no reach edits are applied'
	})
	Targets = Killaura:CreateTargets({
		Players = true
	})
	Range = Killaura:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 10,
		Default = 6,
		Suffix = 'studs'
	})
	MaxTargets = Killaura:CreateSlider({
		Name = 'Max Targets',
		Min = 1,
		Max = 8,
		Default = 3
	})
	Delay = Killaura:CreateSlider({
		Name = 'Swing Delay',
		Min = 0.3,
		Max = 1,
		Decimal = 10,
		Default = 0.35,
		Suffix = 'seconds'
	})
	
end)

run(function()
	local AnticheatBypass
	
	AnticheatBypass = vape.Categories.Utility:CreateModule({
		Name = 'AnticheatBypass',
		Function = function(callback)
			if callback then
				if typeof(getactorthreads) ~= 'function' then return end
				local ok, threads = pcall(getactorthreads)
				if not ok or type(threads) ~= 'table' then return end
	
				for _, thread in threads do
					pcall(task.cancel, thread)
				end
			end
		end,
		Tooltip = 'Cancels the actor threads used by the game anticheat. Can crash the game and cannot be undone, use only if needed'
	})
	
end)