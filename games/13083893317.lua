local run = function(func)
	func()
end
local cloneref = cloneref or function(obj)
	return obj
end

local playersService = cloneref(game:GetService('Players'))
local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))

local lplr = playersService.LocalPlayer
local vape = shared.vape
local entitylib = vape.Libraries.entity
local whitelist = vape.Libraries.whitelist
local targetinfo = vape.Libraries.targetinfo
local sessioninfo = vape.Libraries.sessioninfo

local friends = vape.Categories.Friends
local useFriends = friends.Options['Use friends']
local recolorFriends = friends.Options['Recolor visuals']
local friendsColor = friends.Options['Friends color']
local teamsByServer = vape.Settings.Modules.Options['Teams by server']
local useTeamColor = vape.Settings.Modules.Options['Use team color']

local sentence = {
	Teams = {
		Guards = 'Guards',
		Inmates = 'Inmates',
		Escaped = 'Escaped'
	},
	Events = nil
}

local function isFriend(plr, recolor)
	if not useFriends.Enabled then return nil end

	local friend = table.find(friends.ListEnabled, plr.Name) and true
	if recolor then
		friend = friend and recolorFriends.Enabled
	end

	return friend
end

local playerStatsFolder = replicatedStorage:FindFirstChild('PlayerStats')

function sentence.playerStats(plr)
	if not plr then return end

	playerStatsFolder = playerStatsFolder or replicatedStorage:FindFirstChild('PlayerStats')
	return playerStatsFolder and playerStatsFolder:FindFirstChild(plr.Name) or nil
end

function sentence.stats(plr)
	if not plr then return end

	local backpack = plr:FindFirstChild('Backpack')
	local stats = backpack and backpack:FindFirstChild('Stats')
	if stats then return stats end

	local character = plr.Character
	return character and character:FindFirstChild('Stats') or nil
end

function sentence.value(plr, name)
	local folder = sentence.playerStats(plr)
	local value = folder and folder:FindFirstChild(name)
	if value then
		return value.Value
	end
end

function sentence.status(plr, name)
	local stats = sentence.stats(plr)
	local value = stats and stats:FindFirstChild(name)
	if value then
		return value.Value
	end
end

function sentence.team(plr)
	return plr and plr.Team and plr.Team.Name or nil
end

function sentence.isTeam(plr, name)
	return sentence.team(plr) == name
end

function sentence.isCop(plr)
	return sentence.value(plr, 'Cop') == true
end

function sentence.isDowned(plr)
	return sentence.status(plr, 'Downed') == true
end

function sentence.root(plr)
	local character = plr and plr.Character
	return character and character:FindFirstChild('HumanoidRootPart') or nil
end

function sentence.isTarget(plr)
	if not plr or plr == lplr then return false end
	if isFriend(plr) then return false end
	if not select(2, whitelist:get(plr)) then return false end
	if teamsByServer.Enabled then
		local team = sentence.team(plr)
		return team ~= nil and team ~= sentence.team(lplr)
	end
	return true
end

function sentence.nearestPlayer(team, range)
	local root = sentence.root(lplr)
	if not root then return end

	local origin = root.Position
	local closest, distance = nil, range or math.huge
	for _, plr in playersService:GetPlayers() do
		if plr ~= lplr and (not team or sentence.isTeam(plr, team)) then
			local other = sentence.root(plr)
			if other then
				local magnitude = (other.Position - origin).Magnitude
				if magnitude < distance then
					closest, distance = plr, magnitude
				end
			end
		end
	end

	return closest
end

function sentence.fire(name, ...)
	local events = sentence.Events
	local remote = events and events:FindFirstChild(name)
	local fireServer = remote and remote.FireServer
	if typeof(fireServer) ~= 'function' then return end

	pcall(fireServer, remote, ...)
end

vape.Libraries.sentence = sentence
vape:Clean(function()
	vape.Libraries.sentence = nil
	sentence.Events = nil
end)

run(function()
	local events = replicatedStorage:FindFirstChild('Events') or replicatedStorage:WaitForChild('Events', 30)
	if vape.Loaded == nil then return end
	sentence.Events = events
end)

run(function()
	entitylib.targetCheck = function(entity, skip)
		if entity.TeamCheck then
			return entity:TeamCheck()
		end
		if entity.NPC then return true end
		return sentence.isTarget(entity.Player)
	end

	entitylib.getUpdateConnections = function(entity)
		local humanoid = entity.Humanoid
		local connections = {
			humanoid:GetPropertyChangedSignal('Health'),
			humanoid:GetPropertyChangedSignal('MaxHealth')
		}

		local stats = sentence.stats(entity.Player)
		if stats then
			for _, name in {'Downed', 'Ragdolled', 'Dead'} do
				local value = stats:FindFirstChild(name)
				if value then
					table.insert(connections, value:GetPropertyChangedSignal('Value'))
				end
			end
		end

		return connections
	end

	entitylib.isVulnerable = function(entity, attackCheck, skipCheck)
		if entity.Health <= 0 then return false end
		if entity.Character:FindFirstChildWhichIsA('ForceField') then return false end
		if entity.Humanoid:GetState() == Enum.HumanoidStateType.Dead then return false end
		return entity.SpawnTime < os.clock()
	end

	entitylib.getEntityColor = function(entity)
		local player = entity.Player
		if not (player and useTeamColor.Enabled) then return end
		if isFriend(player, true) then
			return Color3.fromHSV(friendsColor.Hue, friendsColor.Sat, friendsColor.Value)
		end

		local team = player.Team
		return team and team.TeamColor.Color or nil
	end

	entitylib.start()
end)

local instantPrompts = {}

local function instantPrompt(prompt)
	if instantPrompts[prompt] then return end

	instantPrompts[prompt] = true
	prompt.HoldDuration = 0
end

run(function()
	for _, object in workspace:QueryDescendants('ProximityPrompt') do
		instantPrompt(object)
	end

	vape:Clean(workspace.DescendantAdded:Connect(function(object)
		if object:IsA('ProximityPrompt') then
			instantPrompt(object)
		end
	end))

	vape:Clean(task.spawn(function()
		repeat
			for prompt in instantPrompts do
				if prompt.Parent then
					if prompt.HoldDuration > 0 then
						prompt.HoldDuration = 0
					end
				else
					instantPrompts[prompt] = nil
				end
			end

			task.wait(1)
		until vape.Loaded == nil
	end))
end)

run(function()
	sessioninfo:AddItem('Cash', 0, function()
		return tostring(sentence.value(lplr, 'Cash') or 0)
	end, false)

	sessioninfo:AddItem('Bounty', 0, function()
		return tostring(sentence.value(lplr, 'Bounty') or 0)
	end, false)

	sessioninfo:AddItem('Strength', 0, function()
		return tostring(sentence.value(lplr, 'Strength') or 0)
	end, false)

	table.insert(whitelist.tagcallback, function(plr, plrtag, rich)
		if not plr or not entitylib.getEntity(plr) then return end

		if sentence.isDowned(plr) then
			table.insert(plrtag, {text = rich and '💀' or 'Downed'})
		elseif sentence.isCop(plr) then
			table.insert(plrtag, {text = rich and '🛡️' or 'Guard'})
		end
	end)
end)

vape:Remove('MurderMystery')


local mouseClicked
run(function()
	local SilentAim
	local Target
	local Mode
	local Method
	local RayMethod
	local SchedulerPriority
	local IgnoredScripts
	local Range
	local HitChance
	local HeadshotChance
	local AutoFire
	local AutoFireShootDelay
	local AutoFireMode
	local AutoFirePosition
	local Wallbang
	local FunctionHook
	local OthHook
	local CircleMode
	local CircleFOV
	local CircleToggle
	local CircleColor
	local CircleTransparency
	local CircleFilled
	local CircleObject
	local Projectile
	local ProjectileSpeed
	local ProjectileGravity
	local RaycastWhitelist = RaycastParams.new()
	RaycastWhitelist.FilterType = Enum.RaycastFilterType.Include
	local ProjectileRaycast = RaycastParams.new()
	ProjectileRaycast.RespectCanCollide = true
	local oldhook, hookmethod
	local hookState = {Active = false, Installed = false}
	local rand = Random.new()
	local clickDelay = os.clock()
	local fireOffset = CFrame.new()
	local didOth

	local function getMousePosition()
		if inputService.TouchEnabled then
			return gameCamera.ViewportSize / 2
		end

		return inputService:GetMouseLocation()
	end

	local function isGameCameraCircle()
		return CircleObject ~= nil and CircleMode ~= nil and CircleMode.Value == 'GameCamera'
	end

	local function getFovPixels()
		if not CircleFOV then return Range.Value end
		local viewport = gameCamera.ViewportSize
		local cameraTan = math.tan(math.rad(gameCamera.FieldOfView) / 2)
		if viewport.Y <= 0 or cameraTan ~= cameraTan or cameraTan <= 0 then
			return Range.Value
		end

		return math.min(viewport.Y / 2 * math.tan(math.rad(CircleFOV.Value) / 2) / cameraTan, viewport.Magnitude)
	end

	local function updateCircle()
		if not CircleObject then return end

		if isGameCameraCircle() then
			CircleObject.Position = gameCamera.ViewportSize / 2
			CircleObject.Radius = getFovPixels()
		else
			CircleObject.Position = getMousePosition()
			CircleObject.Radius = Range.Value
		end

		CircleObject.Visible = SilentAim.Enabled
	end

	local function getSelector(entitysettings)
		if isGameCameraCircle() then
			entitysettings.MouseOrigin = gameCamera.ViewportSize / 2
			entitysettings.Range = getFovPixels()
			return entitylib.EntityMouse(entitysettings)
		end

		entitysettings.Range = Range.Value
		return entitylib['Entity'..Mode.Value](entitysettings)
	end

	local function getTarget(origin, obj)
		if rand.NextNumber(rand, 0, 100) > (AutoFire.Enabled and 100 or HitChance.Value) then
			return
		end

		local targetPart = (rand.NextNumber(rand, 0, 100) < (AutoFire.Enabled and 100 or HeadshotChance.Value)) and 'Head' or 'RootPart'
		local entity = getSelector({
			Wallcheck = Target.Walls.Enabled and (obj or true) or nil,
			Part = targetPart,
			Origin = origin,
			Players = Target.Players.Enabled,
			NPCs = Target.NPCs.Enabled
		})

		if entity then
			targetinfo.Targets[entity] = os.clock() + 1

			if Projectile.Enabled then
				ProjectileRaycast.FilterDescendantsInstances = {gameCamera, entity.Character}
				ProjectileRaycast.CollisionGroup = entity[targetPart].CollisionGroup
			end
		end

		return entity, entity and entity[targetPart], origin
	end

	local Hooks = {
		FindPartOnRayWithIgnoreList = {
			Hook = workspace.FindPartOnRayWithIgnoreList,
			Function = function(args)
				if typeof(args[1]) ~= 'Ray' then
					return
				end

				local entity, targetPart, origin = getTarget(args[1].Origin, {args[2]})
				if not entity then
					return
				end

				if Wallbang.Enabled then
					return {
						targetPart,
						targetPart.Position,
						targetPart.GetClosestPointOnSurface(targetPart, origin),
						targetPart.Material
					}
				end

				args[1] = Ray.new(origin, CFrame.lookAt(origin, targetPart.Position).LookVector * args[1].Direction.Magnitude)
			end
		},
		Raycast = {
			Hook = workspace.Raycast,
			Function = function(args)
				if typeof(args[1]) ~= 'Vector3' or typeof(args[2]) ~= 'Vector3' or typeof(args[3]) ~= 'RaycastParams' then
					return
				end

				local magnitude = args[2].Magnitude
				if magnitude < 30 or magnitude > 1500 then
					return
				end

				if not table.find(args[3].FilterDescendantsInstances, workspace.Ignore) then
					return
				end

				if RayMethod.Value ~= 'All' and args[3].FilterType ~= Enum.RaycastFilterType[RayMethod.Value] then
					return
				end

				local entity, targetPart, origin = getTarget(args[1])
				if not entity then
					return
				end

				args[2] = CFrame.lookAt(origin, targetPart.Position).LookVector * args[2].Magnitude
				if Wallbang.Enabled then
					RaycastWhitelist.FilterDescendantsInstances = {targetPart}
					args[3] = RaycastWhitelist
				end
			end
		},
		ScreenPointToRay = {
			Hook = Instance.new('Camera').ScreenPointToRay,
			Function = function(args)
				if args[3] and type(args[3]) ~= 'number' then
					return
				end

				local entity, targetPart, origin = getTarget(gameCamera.CFrame.Position)
				if not entity then
					return
				end

				local direction = CFrame.lookAt(origin, targetPart.Position)
				if Projectile.Enabled then
					local calc = prediction.SolveTrajectory(origin, ProjectileSpeed.Value, ProjectileGravity.Value, targetPart.Position, targetPart.Velocity, workspace.Gravity, entity.HipHeight, nil, ProjectileRaycast)
					if not calc then
						return
					end

					direction = CFrame.lookAt(origin, calc)
				end

				return {
					Ray.new(origin + (args[3] and direction.LookVector * args[3] or Vector3.zero), direction.LookVector)
				}
			end
		},
		Ray = {
			Hook = Ray.new,
			Function = function(args)
				if typeof(args[1]) ~= 'Vector3' or typeof(args[2]) ~= 'Vector3' then
					return
				end

				local entity, targetPart, origin = getTarget(args[1])
				if not entity then
					return
				end

				if Projectile.Enabled then
					local calc = prediction.SolveTrajectory(origin, ProjectileSpeed.Value, ProjectileGravity.Value, targetPart.Position, targetPart.Velocity, workspace.Gravity, entity.HipHeight, nil, ProjectileRaycast)
					if not calc then
						return
					end

					args[2] = CFrame.lookAt(origin, calc).LookVector * args[2].Magnitude
				else
					args[2] = CFrame.lookAt(origin, targetPart.Position).LookVector * args[2].Magnitude
				end
			end,
			NoNamecall = true
		}
	}

	local function namecallHook(...)
		local oldNamecall = hookState.Method
		if not oldNamecall then
			return
		end

		if not hookState.Active or getnamecallmethod() ~= Method.Value then
			return oldNamecall(...)
		end

		if checkcaller() then
			return oldNamecall(...)
		end

		local caller = getcallingscript()
		if typeof(caller) == 'Instance' and caller then
			if table.find(IgnoredScripts.ListEnabled, tostring(caller)) then
				return oldNamecall(...)
			end
		end

		local self, args = ..., {select(2, ...)}
		local data = hookmethod.Function(args)
		if data then
			return unpack(data)
		end

		return oldNamecall(self, unpack(args))
	end

	for _, method in {'FindPartOnRayWithWhitelist', 'FindPartOnRay'} do
		Hooks[method] = table.clone(Hooks.FindPartOnRayWithIgnoreList)
		Hooks[method].Hook = workspace[method]
	end

	Hooks.ViewportPointToRay = table.clone(Hooks.ScreenPointToRay)
	Hooks.ViewportPointToRay.Hook = Instance.new('Camera').ViewportPointToRay

	SilentAim = vape.Categories.Combat:CreateModule({
		Name = 'SilentAim',
		Function = function(callback)
			if CircleObject then
				CircleObject.Visible = callback
			end

			if callback then
				if Method.Value == 'TaskScheduler' then
					local old
					SilentAim:Clean(runService.PostSimulation:Connect(function()
						local entity, targetPart = getTarget(gameCamera.CFrame.Position)
						if entity then
							old = gameCamera.CFrame
							gameCamera.CFrame = CFrame.lookAt(gameCamera.CFrame.Position, targetPart.Position)
						end
					end))

					local key = httpService:GenerateGUID(false)
					runService:BindToRenderStep(key, SchedulerPriority.Value, function()
						if old then
							gameCamera.CFrame = old
							old = nil
						end
					end)

					SilentAim:Clean(function()
						runService:UnbindFromRenderStep(key)
					end)
				else
					hookmethod = Hooks[Method.Value]
					didOth = OthHook.Enabled

					if FunctionHook.Enabled or hookmethod.NoNamecall then
						oldhook = (OthHook.Enabled and oth.hook or hookfunction)(hookmethod.Hook, function(...)
							if checkcaller() then
								return oldhook(...)
							end

							local caller = getcallingscript()
							if typeof(caller) == 'Instance' and caller then
								if table.find(IgnoredScripts.ListEnabled, tostring(caller)) then
									return oldhook(...)
								end
							end

							if hookmethod.NoNamecall then
								local args = {...}
								local data = hookmethod.Function(args)
								if data then
									return unpack(data)
								end

								return oldhook(unpack(args))
							else
								local self, args = ..., {select(2, ...)}
								local data = hookmethod.Function(args)
								if data then
									return unpack(data)
								end

								return oldhook(self, unpack(args))
							end
						end)
					end

					if not hookmethod.NoNamecall and not hookState.Installed then
						local rawMeta = getrawmetatable(game)
						if typeof(rawMeta) == 'table' then
							local original = rawget(rawMeta, '__namecall')
							if typeof(original) == 'function' then
								local hook = typeof(newcclosure) == 'function' and newcclosure(namecallHook) or namecallHook
								hookState.Method = hookmetamethod(game, '__namecall', hook) or original
								hookState.Hook = hook
								hookState.Installed = true
							end
						end
					end

					hookState.Active = hookState.Installed
				end
			else
				if oldhook then
					(didOth and oth.unhook or restorefunction)(hookmethod.Hook)
					oldhook = nil
				end

				hookState.Active = false
				if hookState.Installed then
					local rawMeta = getrawmetatable(game)
					if typeof(rawMeta) == 'table' then
						pcall(restorefunction, rawget(rawMeta, '__namecall'))
						if rawget(rawMeta, '__namecall') ~= hookState.Hook then
							hookState.Installed = false
							hookState.Hook = nil
						end
					end
				end
			end

			repeat
				updateCircle()

				if AutoFire.Enabled then
					local origin = AutoFireMode.Value == 'Camera' and gameCamera.CFrame or entitylib.isAlive and entitylib.character.RootPart.CFrame or CFrame.identity
					local entity = getSelector({
						Wallcheck = Target.Walls.Enabled or nil,
						Part = 'Head',
						Origin = (origin * fireOffset).Position,
						Players = Target.Players.Enabled,
						NPCs = Target.NPCs.Enabled
					})

					if mouse1click and (isrbxactive or iswindowactive)() then
						if entity and canClick() then
							if clickDelay < os.clock() then
								if mouseClicked then
									mouse1release()
									clickDelay = os.clock() + AutoFireShootDelay.Value
								else
									mouse1press()
								end

								mouseClicked = not mouseClicked
							end
						else
							if mouseClicked then
								mouse1release()
							end

							mouseClicked = false
						end
					end
				end

				task.wait()
			until not SilentAim.Enabled
		end,
		ExtraText = function()
			return Method.Value:gsub('FindPartOnRay', '')
		end,
		Tooltip = 'Silently adjusts your aim towards the enemy'
	})
	Target = SilentAim:CreateTargets({
		Players = true
	})
	Mode = SilentAim:CreateDropdown({
		Name = 'Mode',
		List = {'Mouse', 'Position'},
		Tooltip = 'Mouse - Checks for entities near the mouses position\nPosition - Checks for entities near the local character'
	})
	Method = SilentAim:CreateDropdown({
		Name = 'Method',
		List = {'Raycast'},
		Function = function(val)
			if SilentAim.Enabled then
				SilentAim:Toggle()
				SilentAim:Toggle()
			end

			RayMethod.Object.Visible = val == 'Raycast'
			IgnoredScripts.Object.Visible = val ~= 'TaskScheduler'
			SchedulerPriority.Object.Visible = val == 'TaskScheduler'
		end,
		Tooltip = 'FindPartOnRay* - Deprecated methods of raycasting used in old games\nRaycast - The modern raycast method\n*PointToRay - Method to generate a ray from a screen position\nRay - Used in old games'
	})
	RayMethod = SilentAim:CreateDropdown({
		Name = 'Raycast Type',
		List = {'All', 'Exclude', 'Include'},
		Darker = true,
		Visible = false
	})
	IgnoredScripts = SilentAim:CreateTextList({
		Name = 'Ignored Scripts',
		Default = {'CameraModule'}
	})
	Range = SilentAim:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 1000,
		Default = 150,
		Function = function()
			updateCircle()
		end,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	HitChance = SilentAim:CreateSlider({
		Name = 'Hit Chance',
		Min = 0,
		Max = 100,
		Default = 100,
		Suffix = '%'
	})
	HeadshotChance = SilentAim:CreateSlider({
		Name = 'Headshot Chance',
		Min = 0,
		Max = 100,
		Default = 65,
		Suffix = '%'
	})
	SchedulerPriority = SilentAim:CreateSlider({
		Name = 'Scheduler Priority',
		Min = -5,
		Max = 5,
		Default = 0,
		Function = function()
			if SilentAim.Enabled then
				SilentAim:Toggle()
				SilentAim:Toggle()
			end
		end,
		Darker = true,
		Visible = false,
		Tooltip = 'Adjust the RenderStepped priority for TaskScheduler, only adjust this if you know what you are doing!'
	})
	AutoFire = SilentAim:CreateToggle({
		Name = 'AutoFire',
		Function = function(callback)
			AutoFireShootDelay.Object.Visible = callback
			AutoFireMode.Object.Visible = callback
			AutoFirePosition.Object.Visible = callback
		end
	})
	AutoFireShootDelay = SilentAim:CreateSlider({
		Name = 'Next Shot Delay',
		Min = 0,
		Max = 1,
		Decimal = 100,
		Visible = false,
		Darker = true,
		Suffix = function(val)
			return val == 1 and 'second' or 'seconds'
		end
	})
	AutoFireMode = SilentAim:CreateDropdown({
		Name = 'Origin',
		List = {'RootPart', 'Camera'},
		Visible = false,
		Darker = true,
		Tooltip = 'Determines the position to check for before shooting'
	})
	AutoFirePosition = SilentAim:CreateTextBox({
		Name = 'Offset',
		Function = function()
			local success, cf = pcall(function()
				return CFrame.new(unpack(AutoFirePosition.Value:split(',')))
			end)

			if success then
				fireOffset = cf
			end
		end,
		Default = '0, 0, 0',
		Visible = false,
		Darker = true
	})
	Wallbang = SilentAim:CreateToggle({Name = 'Wallbang'})
	FunctionHook = SilentAim:CreateToggle({
		Name = 'Function hook',
		Function = function()
			if SilentAim.Enabled then
				SilentAim:Toggle()
				SilentAim:Toggle()
			end
		end,
		Tooltip = 'Hook the function used for index calling (used on some games)'
	})
	OthHook = SilentAim:CreateToggle({
		Name = 'Oth hook',
		Function = function()
			if SilentAim.Enabled then
				SilentAim:Toggle()
				SilentAim:Toggle()
			end
		end,
		Tooltip = 'Hook the function using a less detected method (useful on some games)'
	})
	CircleToggle = SilentAim:CreateToggle({
		Name = 'Range Circle',
		Function = function(callback)
			if callback then
				CircleObject = Drawing.new('Circle')
				CircleObject.Filled = CircleFilled.Enabled
				CircleObject.Color = Color3.fromHSV(CircleColor.Hue, CircleColor.Sat, CircleColor.Value)
				CircleObject.NumSides = 100
				CircleObject.Transparency = 1 - CircleTransparency.Value
				updateCircle()
			else
				pcall(function()
					CircleObject.Visible = false
					CircleObject:Remove()
				end)
				CircleObject = nil
			end
			CircleMode.Object.Visible = callback
			CircleFOV.Object.Visible = callback and CircleMode.Value == 'GameCamera'
			CircleColor.Object.Visible = callback
			CircleTransparency.Object.Visible = callback
			CircleFilled.Object.Visible = callback
		end
	})
	CircleMode = SilentAim:CreateDropdown({
		Name = 'Circle Mode',
		List = {'Mouse', 'GameCamera'},
		Darker = true,
		Visible = false,
		Function = function(val)
			CircleFOV.Object.Visible = CircleToggle.Enabled and val == 'GameCamera'
			updateCircle()
		end,
		Tooltip = 'Mouse - circle follows the mouse, Range is pixel radius\nGameCamera - circle at screen center, FOV sets the aim cone'
	})
	CircleFOV = SilentAim:CreateSlider({
		Name = 'Circle FOV',
		Min = 1,
		Max = 180,
		Default = 30,
		Darker = true,
		Visible = false,
		Function = function()
			updateCircle()
		end,
		Suffix = '°'
	})
	CircleColor = SilentAim:CreateColorSlider({
		Name = 'Circle Color',
		Function = function(hue, sat, val)
			if CircleObject then
				CircleObject.Color = Color3.fromHSV(hue, sat, val)
			end
		end,
		Darker = true,
		Visible = false
	})
	CircleTransparency = SilentAim:CreateSlider({
		Name = 'Transparency',
		Min = 0,
		Max = 1,
		Decimal = 10,
		Default = 0.5,
		Function = function(val)
			if CircleObject then
				CircleObject.Transparency = 1 - val
			end
		end,
		Darker = true,
		Visible = false
	})
	CircleFilled = SilentAim:CreateToggle({
		Name = 'Circle Filled',
		Function = function(callback)
			if CircleObject then
				CircleObject.Filled = callback
			end
		end,
		Darker = true,
		Visible = false
	})
	Projectile = SilentAim:CreateToggle({
		Name = 'Projectile',
		Function = function(callback)
			ProjectileSpeed.Object.Visible = callback
			ProjectileGravity.Object.Visible = callback
		end
	})
	ProjectileSpeed = SilentAim:CreateSlider({
		Name = 'Speed',
		Min = 1,
		Max = 1000,
		Default = 1000,
		Darker = true,
		Visible = false,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	ProjectileGravity = SilentAim:CreateSlider({
		Name = 'Gravity',
		Min = 0,
		Max = 192.6,
		Default = 192.6,
		Darker = true,
		Visible = false
	})

	vape:Clean(function()
		hookState.Active = false
		if hookState.Installed then
			local rawMeta = getrawmetatable(game)
			if typeof(rawMeta) == 'table' then
				pcall(restorefunction, rawget(rawMeta, '__namecall'))
			end
			hookState.Installed = false
			hookState.Hook = nil
		end
	end)
end)

run(function()
	local AutoArrest
	local ArrestRange
	local ArrestDelay
	
	AutoArrest = vape.Categories.Blatant:CreateModule({
		Name = 'AutoArrest',
		Function = function(callback)
			if callback then
				repeat
					local root = sentence.root(lplr)
	
					if root and sentence.isCop(lplr) then
						local range = ArrestRange.Value
						local origin = root.Position
	
						for _, plr in playersService:GetPlayers() do
							if plr == lplr or not sentence.isDowned(plr) or not sentence.isTarget(plr) then continue end
	
							local other = sentence.root(plr)
							if not other or (other.Position - origin).Magnitude > range then continue end
	
							local prompt = other:FindFirstChild('ArrestPrompt')
							if not prompt then continue end
	
							prompt.MaxActivationDistance = range
							prompt.HoldDuration = 0
							pcall(prompt.InputHoldBegin, prompt)
							task.wait()
							pcall(prompt.InputHoldEnd, prompt)
							task.wait(ArrestDelay.Value)
							break
						end
					end
	
					task.wait(0.2)
				until not AutoArrest.Enabled or vape.Loaded == nil
			end
		end,
		Tooltip = 'Arrests downed enemies in range through their own arrest prompt'
	})
	ArrestRange = AutoArrest:CreateSlider({
		Name = 'Range',
		Min = 5,
		Max = 30,
		Default = 6,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end,
		Tooltip = 'Keep it close, the server still rejects arrests made from too far away'
	})
	ArrestDelay = AutoArrest:CreateSlider({
		Name = 'Arrest delay',
		Min = 0.1,
		Max = 2,
		Decimal = 10,
		Default = 0.3,
		Suffix = function(val)
			return 's'
		end
	})
	
end)

run(function()
	local AutoStomp
	local StompRange
	local StompDelay
	local StompTeamCheck
	
	AutoStomp = vape.Categories.Blatant:CreateModule({
		Name = 'AutoStomp',
		Function = function(callback)
			if callback then
				repeat
					local root = sentence.root(lplr)
	
					if root then
						local range = StompRange.Value
						local teamCheck = StompTeamCheck.Enabled
						local origin = root.Position
	
						for _, plr in playersService:GetPlayers() do
							if plr == lplr or not sentence.isDowned(plr) then continue end
							if teamCheck and not sentence.isTarget(plr) then continue end
	
							local other = sentence.root(plr)
							if other and (other.Position - origin).Magnitude <= range then
								sentence.fire('CarryStompEvent', 'EPress')
								break
							end
						end
					end
	
					task.wait(StompDelay.Value)
				until not AutoStomp.Enabled or vape.Loaded == nil
			end
		end,
		Tooltip = 'Presses the stomp key on downed players in range'
	})
	StompRange = AutoStomp:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 20,
		Default = 6,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	StompDelay = AutoStomp:CreateSlider({
		Name = 'Stomp delay',
		Min = 0.1,
		Max = 2,
		Decimal = 10,
		Default = 0.3,
		Suffix = function(val)
			return 's'
		end
	})
	StompTeamCheck = AutoStomp:CreateToggle({
		Name = 'Team check',
		Default = true,
		Tooltip = 'Skips teammates and friends'
	})
	
end)

run(function()
	local DownedESP
	local DownedColor
	
	local highlights = setmetatable({}, {__mode = 'k'})
	
	local function clearHighlights()
		for _, record in highlights do
			record.Highlight:Destroy()
		end
	
		table.clear(highlights)
	end
	
	local function updateHighlightColor()
		local color = Color3.fromHSV(DownedColor.Hue, DownedColor.Sat, DownedColor.Value)
	
		for _, record in highlights do
			record.Highlight.FillColor = color
			record.Highlight.OutlineColor = color
		end
	end
	
	DownedESP = vape.Categories.Render:CreateModule({
		Name = 'DownedESP',
		Function = function(callback)
			clearHighlights()
	
			if callback then
				repeat
					local localCharacter = lplr.Character
					local color = Color3.fromHSV(DownedColor.Hue, DownedColor.Sat, DownedColor.Value)
	
					for _, plr in playersService:GetPlayers() do
						local character = plr.Character
						local record = highlights[plr]
						local downed = character ~= nil and character ~= localCharacter and sentence.isDowned(plr)
	
						if record and (not downed or record.Character ~= character) then
							record.Highlight:Destroy()
							highlights[plr] = nil
							record = nil
						end
	
						if downed and not record then
							local highlight = Instance.new('Highlight')
							highlight.FillColor = color
							highlight.FillTransparency = 0.65
							highlight.OutlineColor = color
							highlight.OutlineTransparency = 0
							highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
							highlight.Adornee = character
							highlight.Parent = character
							highlights[plr] = {Character = character, Highlight = highlight}
						end
					end
	
					task.wait(0.5)
				until not DownedESP.Enabled or vape.Loaded == nil
	
				clearHighlights()
			end
		end,
		Tooltip = 'Highlights players that are downed and can be arrested or stomped'
	})
	DownedColor = DownedESP:CreateColorSlider({
		Name = 'Color',
		DefaultHue = 0.02,
		DefaultSat = 1,
		DefaultValue = 1,
		Function = function()
			updateHighlightColor()
		end
	})
	
end)