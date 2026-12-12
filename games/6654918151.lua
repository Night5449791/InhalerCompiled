local run = function(func)
	func()
end
local cloneref = cloneref or function(obj)
	return obj
end

local playersService = cloneref(game:GetService('Players'))

local lplr = playersService.LocalPlayer
local vape = shared.vape
local entitylib = vape.Libraries.entity
local targetinfo = vape.Libraries.targetinfo
local trench = {}
local fireSignal = (getgenv and getgenv().firesignal) or _G.firesignal

run(function()
	trench.CanSpawn = workspace:WaitForChild('CanSpawn', 30)
end)

vape.Libraries.trench = trench
vape:Clean(function()
	vape.Libraries.trench = nil
end)

for _, v in {'AutoClicker', 'TriggerBot', 'VehicleFly'} do
	vape:Remove(v)
end


run(function()
	local SilentAim
	local Target
	local Part
	local FOV
	local HitChance
	local WallBang
	local oldnamecall
	local hooked
	local rand = Random.new()
	
	local function restoreHook()
		if not hooked then return end
		pcall(restorefunction, getrawmetatable(game).__namecall)
		hooked = nil
	end
	
	local function getTarget(origin)
		if rand:NextNumber(0, 100) > HitChance.Value then return end
	
		local entity = entitylib.EntityMouse({
			Part = Part.Value,
			Origin = origin,
			Range = FOV.Value,
			Players = Target.Players.Enabled,
			NPCs = Target.NPCs.Enabled,
			Wallcheck = (not WallBang.Enabled) and Target.Walls.Enabled or nil
		})
	
		if entity then
			targetinfo.Targets[entity] = os.clock() + 1
			return entity, entity[Part.Value] or entity.Head
		end
	end
	
	local function namecallHook(self, ...)
		if not hooked or not SilentAim.Enabled or vape.Loaded == nil or not entitylib then
			return oldnamecall(self, ...)
		end
	
		if getnamecallmethod() ~= 'Raycast' or checkcaller() then
			return oldnamecall(self, ...)
		end
	
		local origin, direction, params = ...
		if typeof(origin) ~= 'Vector3' or typeof(direction) ~= 'Vector3' or typeof(params) ~= 'RaycastParams' or params.CollisionGroup ~= 'RaycastCollider' then
			return oldnamecall(self, ...)
		end
	
		local entity, part = getTarget(origin)
		if not (entity and part) then
			return oldnamecall(self, ...)
		end
	
		local magnitude = direction.Magnitude
		if magnitude ~= magnitude or magnitude < 1 then
			return oldnamecall(self, ...)
		end
	
		local newDirection = CFrame.lookAt(origin, part.Position).LookVector * magnitude
	
		if WallBang.Enabled then
			local newParams = RaycastParams.new()
			newParams.FilterType = Enum.RaycastFilterType.Whitelist
			newParams.FilterDescendantsInstances = {part}
			newParams.CollisionGroup = 'RaycastCollider'
			newParams.RespectCanCollide = params.RespectCanCollide
			return oldnamecall(self, origin, newDirection, newParams)
		end
	
		return oldnamecall(self, origin, newDirection, params)
	end
	
	SilentAim = vape.Categories.Combat:CreateModule({
		Name = 'SilentAim',
		Function = function(callback)
			if callback then
				local mt = getrawmetatable(game)
				if isreadonly(mt) then
					setreadonly(mt, false)
				end
				local hook = typeof(newcclosure) == 'function' and newcclosure(namecallHook) or namecallHook
				oldnamecall = hookmetamethod(game, '__namecall', hook)
				hooked = true
			else
				restoreHook()
			end
		end,
		Tooltip = 'Silently bends the bullet raycast of the equipped gun towards the closest entity'
	})
	vape:Clean(restoreHook)
	
	Target = SilentAim:CreateTargets({Players = true})
	Part = SilentAim:CreateDropdown({
		Name = 'Part',
		List = {'Head', 'RootPart'},
		Default = 'Head',
		Tooltip = 'Head - 40 damage\nRootPart - 20 damage'
	})
	FOV = SilentAim:CreateSlider({
		Name = 'FOV',
		Min = 0,
		Max = 1000,
		Default = 200,
		Suffix = 'px',
		Tooltip = 'How far from your crosshair a target can be'
	})
	HitChance = SilentAim:CreateSlider({
		Name = 'Hit Chance',
		Min = 0,
		Max = 100,
		Default = 100,
		Suffix = '%'
	})
	WallBang = SilentAim:CreateToggle({
		Name = 'Wall Bang',
		Tooltip = 'Ignores walls between the muzzle and the target'
	})
	
end)

run(function()
	local AutoSpawn
	
	local function click(button)
		if typeof(fireSignal) == 'function' then
			fireSignal(button.MouseButton1Click)
			return
		end
	
		for _, v in getconnections(button.MouseButton1Click) do
			pcall(v.Function)
		end
	end
	
	local function getSpawnParts()
		local playerGui = lplr.PlayerGui
		local button = playerGui:FindFirstChild('SpawnButton', true)
		if not button then return end
	
		local map = playerGui:FindFirstChild('MapFrame', true)
		local team = lplr.Team
		local teamButton = map and team and map:FindFirstChild(team.Name, true)
		return button, teamButton
	end
	
	AutoSpawn = vape.Categories.Utility:CreateModule({
		Name = 'AutoSpawn',
		Function = function(callback)
			if callback then
				if not trench.CanSpawn then return end
	
				if typeof(fireSignal) ~= 'function' and typeof(getconnections) ~= 'function' then
					vape:CreateNotification('Trench War', 'AutoSpawn needs the executor to support firesignal', 10, 'alert')
					return
				end
	
				local armed = true
				local wasCanSpawn = trench.CanSpawn.Value
				local characterConnection
				local humanoidConnection
	
				local function watchCharacter()
					if humanoidConnection then
						humanoidConnection:Disconnect()
						humanoidConnection = nil
					end
	
					local character = lplr.Character
					local humanoid = character and character:FindFirstChildOfClass('Humanoid')
					if humanoid then
						humanoidConnection = humanoid.Died:Connect(function()
							armed = true
						end)
					end
				end
	
				characterConnection = lplr.CharacterAdded:Connect(watchCharacter)
				watchCharacter()
	
				repeat
					if trench.CanSpawn.Value ~= wasCanSpawn then
						wasCanSpawn = trench.CanSpawn.Value
						if wasCanSpawn then
							armed = true
						end
					end
	
					if armed and trench.CanSpawn.Value then
						local button, teamButton = getSpawnParts()
						if button and button.Visible then
							armed = false
							click(button)
							task.wait(0.25)
	
							if teamButton then
								click(teamButton)
							end
						end
					end
	
					task.wait(0.5)
				until not AutoSpawn.Enabled or vape.Loaded == nil
	
				if characterConnection then
					characterConnection:Disconnect()
				end
				if humanoidConnection then
					humanoidConnection:Disconnect()
				end
			end
		end,
		Tooltip = 'Picks your team spawn on the deployment map after each death and at the start of a round'
	})
	
end)