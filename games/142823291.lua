local run = function(func)
	func()
end
local cloneref = cloneref or function(obj)
	return obj
end

local playersService = cloneref(game:GetService('Players'))
local inputService = cloneref(game:GetService('UserInputService'))
local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))
local collectionService = cloneref(game:GetService('CollectionService'))
local textChatService = cloneref(game:GetService('TextChatService'))
local runService = cloneref(game:GetService('RunService'))
local guiService = cloneref(game:GetService('GuiService'))
local coreGui = cloneref(game:GetService('CoreGui'))

local gameCamera = workspace.CurrentCamera
local lplr = playersService.LocalPlayer
local vape = shared.vape
local entitylib = vape.Libraries.entity
local whitelist = vape.Libraries.whitelist
local prediction = vape.Libraries.prediction
local targetinfo = vape.Libraries.targetinfo
local sessioninfo = vape.Libraries.sessioninfo

local mm = {}

local function getTool()
	return lplr.Character and lplr.Character:FindFirstChildWhichIsA('Tool')
end

local function notif(...)
	return vape:CreateNotification(...)
end

run(function()
	mm = {
		WeaponService = require(replicatedStorage.ClientServices.WeaponService)
	}
end)

run(function()
	local SilentAim
	local Target
	local Mode
	local IgnoredScripts
	local Range
	local HitChance
	local PredictionTime
	local AutoFire
	local CircleColor
	local CircleTransparency
	local CircleFilled
	local CircleObject
	local ProjectileRaycast = RaycastParams.new()
	ProjectileRaycast.RespectCanCollide = true
	local old
	local rand = Random.new()
	
	local function getMousePosition()
		if inputService.TouchEnabled then
			return gameCamera.ViewportSize / 2
		end
	
		return inputService:GetMouseLocation()
	end
	
	local function getTarget(origin, obj)
		if rand.NextNumber(rand, 0, 100) > (AutoFire.Enabled and 100 or HitChance.Value) then
			return
		end
	
		local targetPart = 'RootPart'
		local entity = entitylib['Entity'..Mode.Value]({
			Range = Range.Value,
			Wallcheck = Target.Walls.Enabled and (obj or true) or nil,
			Part = targetPart,
			Origin = origin,
			Players = Target.Players.Enabled,
			NPCs = Target.NPCs.Enabled
		})
	
		if entity then
			targetinfo.Targets[entity] = os.clock() + 1
		end
	
		return entity, entity and entity[targetPart], origin
	end
	
	local function predictTime(targetPos, velo, playerGravity, playerHeight, params, estTime)
		local p = velo.X
		local q = velo.Y
		local r = velo.Z
		local origq = q
		local playerY = targetPos.Y
	
		for i = 1, 2 do
			if q > 0 then
				local fallTime = q / playerGravity
	
				if estTime > fallTime then
					estTime -= fallTime
					playerY += (q * q) / (playerGravity * 2)
					q = 0
				else
					playerY += (q - (.5 * playerGravity) * estTime) * estTime
					q = 0
					break
				end
			else
				q -= (.5 * playerGravity) * estTime
				local ray = workspace.Raycast(workspace, Vector3.new(targetPos.X, playerY, targetPos.Z), Vector3.new(p, (q * estTime) - playerHeight, r), params)
				if ray then
					playerY = ray.Position.Y + playerHeight
					q = 0
				else
					playerY += q * estTime
					q = 0
				end
	
				break
			end
		end
	
		return Vector3.new(targetPos.X, playerY, targetPos.Z) + Vector3.new(p, 0, r) * estTime
	end
	
	local function Hook(...)
		if debug.info(4, 's'):find('Gun') then
			local origin = nil
			if entitylib.isAlive then
				local attachment = entitylib.character.RootPart:FindFirstChild('GunRaycastAttachment')
				origin = attachment and attachment.WorldCFrame.Position or nil
			end
	
			local entity, targetPart = getTarget(origin)
			if entity and origin then
				ProjectileRaycast.CollisionGroup = targetPart.CollisionGroup
				ProjectileRaycast.FilterDescendantsInstances = {entity.Character, gameCamera}
				local oldray = ...
				local newray = Ray.new(oldray.Origin, CFrame.lookAt(oldray.Origin, predictTime(targetPart.Position, targetPart.AssemblyLinearVelocity, workspace.Gravity, entity.HipHeight, ProjectileRaycast, PredictionTime.Value)).LookVector * oldray.Direction.Magnitude)
	
				debug.setstack(2, 2, newray)
				return old(newray)
			end
		end
	
		return old(...)
	end
	
	SilentAim = vape.Categories.Combat:CreateModule({
		Name = 'SilentAim',
		Function = function(callback)
			if CircleObject then
				CircleObject.Visible = callback and Mode.Value == 'Mouse'
			end
	
			if callback then
				old = hookfunction(debug.getupvalue(mm.WeaponService.GetMouseTargetCFrame, 2), function(...)
					return Hook(...)
				end)
			else
				if old then
					restorefunction(debug.getupvalue(mm.WeaponService.GetMouseTargetCFrame, 2))
					old = nil
				end
			end
	
			repeat
				if CircleObject then
					CircleObject.Position = getMousePosition()
				end
	
				if AutoFire.Enabled then
					local origin = nil
					if entitylib.isAlive then
						local attachment = entitylib.character.RootPart:FindFirstChild('GunRaycastAttachment')
						origin = attachment and attachment.WorldCFrame.Position or nil
					end
	
					local entity = entitylib['Entity'..Mode.Value]({
						Range = Range.Value,
						Wallcheck = Target.Walls.Enabled or nil,
						Part = 'RootPart',
						Origin = origin,
						Players = Target.Players.Enabled,
						NPCs = Target.NPCs.Enabled
					})
	
					if entity then
						local tool = getTool()
						if tool and tool.Name == 'Gun' then
							tool:Activate()
							task.wait(0.03)
						end
					end
				end
	
				task.wait()
			until not SilentAim.Enabled
		end,
		ExtraText = function()
			return 'MurderMystery'
		end,
		Tooltip = 'Silently adjusts your aim towards the enemy'
	})
	Target = SilentAim:CreateTargets({
		Players = true
	})
	Mode = SilentAim:CreateDropdown({
		Name = 'Mode',
		List = {'Mouse', 'Position'},
		Function = function(val)
			if CircleObject then
				CircleObject.Visible = SilentAim.Enabled and val == 'Mouse'
			end
		end,
		Tooltip = 'Mouse - Checks for entities near the mouses position\nPosition - Checks for entities near the local character'
	})
	Range = SilentAim:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 1000,
		Default = 150,
		Function = function(val)
			if CircleObject then
				CircleObject.Radius = val
			end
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
	PredictionTime = SilentAim:CreateSlider({
		Name = 'Prediction Time',
		Min = 0,
		Max = 1,
		Default = 0.15,
		Decimal = 100,
		Suffix = function(val)
			return val == 1 and 'second' or 'seconds'
		end
	})
	AutoFire = SilentAim:CreateToggle({
		Name = 'AutoFire'
	})
	SilentAim:CreateToggle({
		Name = 'Range Circle',
		Function = function(callback)
			if callback then
				CircleObject = Drawing.new('Circle')
				CircleObject.Filled = CircleFilled.Enabled
				CircleObject.Color = Color3.fromHSV(CircleColor.Hue, CircleColor.Sat, CircleColor.Value)
				CircleObject.Position = vape.gui.AbsoluteSize / 2
				CircleObject.Radius = Range.Value
				CircleObject.NumSides = 100
				CircleObject.Transparency = 1 - CircleTransparency.Value
				CircleObject.Visible = SilentAim.Enabled and Mode.Value == 'Mouse'
			else
				pcall(function()
					CircleObject.Visible = false
					CircleObject:Remove()
				end)
			end
			CircleColor.Object.Visible = callback
			CircleTransparency.Object.Visible = callback
			CircleFilled.Object.Visible = callback
		end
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
end)

run(function()
	local TriggerBot
	local Targets
	local rayCheck = RaycastParams.new()
	
	local function getTriggerBotTarget()
		rayCheck.FilterDescendantsInstances = {lplr.Character, gameCamera}
		local pos = inputService:GetMouseLocation()
		local nray = workspace.CurrentCamera:ViewportPointToRay(pos.X, pos.Y)
		local ray = workspace:Raycast(nray.Origin, nray.Direction * 300, rayCheck)
	
		if ray and ray.Instance then
			for _, entity in entitylib.List do
				if entity.Targetable and entity.Character and (Targets.Players.Enabled and entity.Player or Targets.NPCs.Enabled and entity.NPC) then
					if ray.Instance:IsDescendantOf(entity.Character) then
						return entitylib.isVulnerable(entity) and entity
					end
				end
			end
		end
	end
	
	TriggerBot = vape.Categories.Combat:CreateModule({
		Name = 'TriggerBot',
		Function = function(callback)
			if callback then
				repeat
					local tool = getTool()
					if tool and tool.Name == 'Gun' and getTriggerBotTarget() then
						tool:Activate()
						task.wait(0.03)
					end
	
					task.wait()
				until not TriggerBot.Enabled
			end
		end,
		Tooltip = 'Shoots people that enter your crosshair'
	})
	Targets = TriggerBot:CreateTargets({
		Players = true,
		NPCs = true
	})
end)

run(function()
	local AutoPickup
	local thread
	
	local function Pickup(drop)
		if thread then
			task.cancel(thread)
		end
	
		thread = task.spawn(function()
			repeat
				firetouchinterest(entitylib.character.RootPart, drop, 1)
				firetouchinterest(entitylib.character.RootPart, drop, 0)
				task.wait()
			until not drop:IsDescendantOf(workspace)
	
			thread = nil
		end)
	end
	
	AutoPickup = vape.Categories.Blatant:CreateModule({
		Name = 'AutoPickup',
		Function = function(callback)
			if callback then
				AutoPickup:Clean(collectionService:GetInstanceAddedSignal('GunDrop'):Connect(Pickup))
				for _, drop in collectionService:GetTagged('GunDrop') do
					task.spawn(Pickup, drop)
				end
			else
				if thread then
					task.cancel(thread)
					thread = nil
				end
			end
		end,
		Tooltip = 'Automatically pickup dropped guns.'
	})
end)

run(function()
	local AutoVote
	local Maps
	local Default
	
	AutoVote = vape.Categories.Blatant:CreateModule({
		Name = 'AutoVote',
		Function = function(callback)
			if callback then
				local votename
				repeat
					local pads = workspace.Lobby.VotePads
					if entitylib.isAlive and entitylib.character.Humanoid.Health > 0 then
						if pads.VotePad2.VoteInfoGui.Enabled then
							local target = pads['VotePad'..Default.Value]
							for _, pad in pads:GetChildren() do
								if table.find(Maps.ListEnabled, pad.VoteInfoGui.Container.MapName.Text) then
									target = pad
									break
								end
							end
	
							if votename ~= target.VoteInfoGui.Container.MapName.Text then
								votename = target.VoteInfoGui.Container.MapName.Text
								notif('AutoVote', 'Voting for '..votename..'...', 20)
							end
	
							if (os.clock() - entitylib.character.SpawnTime) < 0.5 then
								entitylib.character.RootPart.CFrame = CFrame.new(target.Pad.Position) + Vector3.new(0, entitylib.character.HipHeight, 0)
								task.wait(0.15)
							end
	
							entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.Dead)
						else
							votename = nil
						end
					end
	
					task.wait(0.016)
				until not AutoVote.Enabled
			end
		end,
		Tooltip = 'Automatically spam votes on certain maps'
	})
	Maps = AutoVote:CreateTextList({
		Name = 'Maps'
	})
	Default = AutoVote:CreateDropdown({
		Name = 'Default Pad',
		List = {'1', '2', '3'},
		Default = '2'
	})
end)

run(function()
	local KnifeModifications
	local ThrowPercent
	local AlwaysActive
	local Haste
	local connections = {}
	local thread
	local old, oldval
	
	local function RemoveKnife()
		if thread then
			task.cancel(thread)
			thread = nil
		end
	
		if old then
			debug.setupvalue(old, 11, oldval)
			old = nil
		end
	
		for _, connection in connections do
			connection:Disconnect()
		end
	
		table.clear(connections)
	end
	
	local function ApplyKnife(tool)
		if tool and tool:FindFirstChild('KnifeServer') then
			if thread then
				task.cancel(thread)
			end
	
			thread = task.spawn(function()
				if not tool:GetAttribute('EquippedPerk') then
					while not tool:GetAttribute('EquippedPerk') do
						task.wait()
					end
	
					task.wait()
				end
	
				for _, connection in getconnections(lplr.PlayerGui.InputContext.GameplayContext.Throw.Pressed) do
					if connection.Function and debug.info(connection.Function, 's'):find('KnifeClient') then
						old = debug.getupvalue(connection.Function, 1)
						oldval = debug.getupvalue(old, 11)
						debug.setupvalue(old, 11, oldval * (ThrowPercent.Value / 100))
						break
					end
				end
	
				if AlwaysActive.Enabled then
					table.insert(connections, tool.Handle.Touched:Connect(function(part)
						if playersService:GetPlayerFromCharacter(part.Parent) then
							tool.Events.HandleTouched:FireServer(part)
						end
					end))
				end
	
				if Haste.Enabled and entitylib.isAlive then
					task.defer(function()
						entitylib.character.Humanoid.WalkSpeed = 18
					end)
				end
	
				table.insert(connections, tool.AncestryChanged:Connect(function(_, parent)
					if parent ~= lplr.Character then
						RemoveKnife()
					end
				end))
	
				thread = nil
			end)
		end
	end
	
	local function LocalAdded(entity)
		KnifeModifications:Clean(entity.Character.ChildAdded:Connect(ApplyKnife))
		task.spawn(ApplyKnife, entity.Character:FindFirstChildWhichIsA('Tool'))
	end
	
	KnifeModifications = vape.Categories.Blatant:CreateModule({
		Name = 'KnifeModifications',
		Function = function(callback)
			if callback then
				KnifeModifications:Clean(entitylib.Events.LocalAdded:Connect(LocalAdded))
				if entitylib.isAlive then
					task.spawn(LocalAdded, entitylib.character)
				end
			else
				RemoveKnife()
			end
		end,
		Tooltip = 'Apply various modifications to the knife.'
	})
	ThrowPercent = KnifeModifications:CreateSlider({
		Name = 'Throw multiplier',
		Min = 0,
		Max = 100,
		Function = function(val)
			if old then
				debug.setupvalue(old, 11, oldval * (ThrowPercent.Value / 100))
			end
		end,
		Default = 50,
		Suffix = '%',
		Tooltip = 'Multiplier for changing the throw windup rate.'
	})
	AlwaysActive = KnifeModifications:CreateToggle({
		Name = 'Always active',
		Function = function()
			if KnifeModifications.Enabled then
				RemoveKnife()
				ApplyKnife(entitylib.isAlive and entitylib.character.Character:FindFirstChildWhichIsA('Tool') or nil)
			end
		end,
		Tooltip = 'Keep knife hit detection enabled at all times.'
	})
	Haste = KnifeModifications:CreateToggle({
		Name = 'Haste',
		Function = function()
			if KnifeModifications.Enabled then
				RemoveKnife()
				ApplyKnife(entitylib.isAlive and entitylib.character.Character:FindFirstChildWhichIsA('Tool') or nil)
			end
		end,
		Tooltip = 'Apply the 2+ haste speed bonus for equipping the knife.'
	})
end)

run(function()
	local CoinESP
	local FillColor
	local OutlineColor
	local FillTransparency
	local OutlineTransparency
	local Walls
	local CReference = {}
	local Reference = {}
	local Folder = Instance.new('Folder')
	Folder.Parent = vape.holder
	local Frame
	
	local function Added(obj)
		if vape.ThreadFix then
			setthreadidentity(8)
		end
	
		if obj:GetAttribute('Collected') then
			return
		end
	
		local box = Instance.new('BoxHandleAdornment')
		box.AlwaysOnTop = Walls.Enabled
		box.Adornee = obj
		box.Size = Vector3.new(0.2, 1.8, 1.8)
		box.ZIndex = 0
		box.Transparency = FillTransparency.Value
		box.Color3 = Color3.fromHSV(FillColor.Hue, FillColor.Sat, FillColor.Value)
		box.Parent = Folder
	
		CReference[obj] = obj:GetAttributeChangedSignal('Collected'):Once(function()
			Reference[obj]:Destroy()
			Reference[obj] = nil
			CReference[obj] = nil
		end)
	
		Reference[obj] = box
	end
	
	local function Removed(obj)
		if Reference[obj] then
			if vape.ThreadFix then
				setthreadidentity(8)
			end
	
			if CReference[obj] then
				CReference[obj]:Disconnect()
			end
	
			Reference[obj]:Destroy()
			Reference[obj] = nil
		end
	end
	
	CoinESP = vape.Categories.Render:CreateModule({
		Name = 'CoinESP',
		Function = function(callback)
			if callback then
				CoinESP:Clean(collectionService:GetInstanceAddedSignal('CoinVisual'):Connect(Added))
				CoinESP:Clean(collectionService:GetInstanceRemovedSignal('CoinVisual'):Connect(Removed))
	
				for _, obj in collectionService:GetTagged('CoinVisual') do
					task.spawn(Added, obj)
				end
			else
				Folder:ClearAllChildren()
	
				for _, connection in CReference do
					connection:Disconnect()
				end
	
				table.clear(Reference)
				table.clear(CReference)
			end
		end,
		Tooltip = 'Render coins through walls'
	})
	FillColor = CoinESP:CreateColorSlider({
		Name = 'Color',
		Function = function(hue, sat, val)
			for _, entry in Reference do
				local color = Color3.fromHSV(hue, sat, val)
				entry.Color3 = color
			end
		end
	})
	FillTransparency = CoinESP:CreateSlider({
		Name = 'Transparency',
		Min = 0,
		Max = 1,
		Default = 0.5,
		Function = function(val)
			for _, entry in Reference do
				entry.Transparency = val
			end
		end,
		Decimal = 10
	})
	Walls = CoinESP:CreateToggle({
		Name = 'Render Walls',
		Function = function(callback)
			for _, entry in Reference do
				entry.AlwaysOnTop = callback
			end
		end,
		Default = true
	})
end)

run(function()
	local GunDropESP
	local FillColor
	local OutlineColor
	local FillTransparency
	local OutlineTransparency
	local Walls
	local Reference = {}
	local Folder = Instance.new('Folder')
	Folder.Parent = vape.holder
	local Frame
	
	local function Added(obj)
		if vape.ThreadFix then
			setthreadidentity(8)
		end
	
		local box = Instance.new('SphereHandleAdornment')
		box.AlwaysOnTop = Walls.Enabled
		box.Adornee = obj
		box.Radius = 1
		box.ZIndex = 0
		box.Transparency = FillTransparency.Value
		box.Color3 = Color3.fromHSV(FillColor.Hue, FillColor.Sat, FillColor.Value)
		box.Parent = Folder
		Reference[obj] = box
	end
	
	local function Removed(obj)
		if Reference[obj] then
			if vape.ThreadFix then
				setthreadidentity(8)
			end
	
			Reference[obj]:Destroy()
			Reference[obj] = nil
		end
	end
	
	GunDropESP = vape.Categories.Render:CreateModule({
		Name = 'GunDropESP',
		Function = function(callback)
			if callback then
				GunDropESP:Clean(collectionService:GetInstanceAddedSignal('GunDrop'):Connect(Added))
				GunDropESP:Clean(collectionService:GetInstanceRemovedSignal('GunDrop'):Connect(Removed))
	
				for _, obj in collectionService:GetTagged('GunDrop') do
					task.spawn(Added, obj)
				end
			else
				Folder:ClearAllChildren()
				table.clear(Reference)
			end
		end,
		Tooltip = 'Render gun drops through walls'
	})
	FillColor = GunDropESP:CreateColorSlider({
		Name = 'Color',
		Function = function(hue, sat, val)
			for _, entry in Reference do
				local color = Color3.fromHSV(hue, sat, val)
				entry.Color3 = color
			end
		end
	})
	FillTransparency = GunDropESP:CreateSlider({
		Name = 'Transparency',
		Min = 0,
		Max = 1,
		Default = 0.5,
		Function = function(val)
			for _, entry in Reference do
				entry.Transparency = val
			end
		end,
		Decimal = 10
	})
	Walls = GunDropESP:CreateToggle({
		Name = 'Render Walls',
		Function = function(callback)
			for _, entry in Reference do
				entry.AlwaysOnTop = callback
			end
		end,
		Default = true
	})
end)

run(function()
	local CoinAura
	local coins = {}
	
	CoinAura = vape.Categories.Utility:CreateModule({
		Name = 'CoinAura',
		Function = function(callback)
			if callback then
				CoinAura:Clean(collectionService:GetInstanceAddedSignal('ServerCoinPart'):Connect(function(coin)
					table.insert(coins, coin)
				end))
	
				CoinAura:Clean(collectionService:GetInstanceRemovedSignal('ServerCoinPart'):Connect(function(coin)
					local index = table.find(coins, coin)
					if index then
						table.remove(coins, index)
					end
				end))
	
				coins = collectionService:GetTagged('ServerCoinPart')
				repeat
					if entitylib.isAlive then
						local localPos = entitylib.character.RootPart.Position
	
						for _, coin in coins do
							if (localPos - coin.Position).Magnitude < 10 then
								firetouchinterest(coin, entitylib.character.RootPart, 1)
								firetouchinterest(coin, entitylib.character.RootPart, 0)
							end
						end
					end
	
					task.wait(0.05)
				until not CoinAura.Enabled
			else
				table.clear(coins)
			end
		end,
		Tooltip = 'Automatically pick up coins around you.'
	})
end)