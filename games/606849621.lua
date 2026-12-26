local loadstring = function(...)
	local res, err = loadstring(...)
	if err and vape then vape:CreateNotification('Inhaler', 'Failed to load : '..err, 30, 'alert') end
	return res
end
local isfile = isfile or function(file)
	local suc, res = pcall(function() return readfile(file) end)
	return suc and res ~= nil and res ~= ''
end
local function downloadFile(path, func)
	if not isfile(path) then
		local suc, res = pcall(function() return game:HttpGet('https://raw.githubusercontent.com/Night5449791/InhalerCompiled/'..readfile('InhalerV4/profiles/commit.txt')..'/'..select(1, path:gsub('InhalerV4/', '')), true) end)
		if not suc or res == '404: Not Found' then error(res) end
		if path:find('.lua') then res = '--This watermark is used to delete the file if its cached, remove it to make the file persist after inhaler updates.\n'..res end
		writefile(path, res)
	end
	return (func or readfile)(path)
end
local run = function(func)
	func()
end
local cloneref = cloneref or function(obj)
	return obj
end
local vapeEvents = setmetatable({}, {
	__index = function(self, index)
		self[index] = Instance.new('BindableEvent')
		return self[index]
	end
})

local playersService = cloneref(game:GetService('Players'))
local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))
local runService = cloneref(game:GetService('RunService'))
local inputService = cloneref(game:GetService('UserInputService'))
local textService = cloneref(game:GetService('TextService'))
local tweenService = cloneref(game:GetService('TweenService'))
local collectionService = cloneref(game:GetService('CollectionService'))
local contextService = cloneref(game:GetService('ContextActionService'))
local httpService = cloneref(game:GetService('HttpService'))
local teams = cloneref(game:GetService('Teams'))

local gameCamera = workspace.CurrentCamera
local lplr = playersService.LocalPlayer

local vape = shared.vape
local entitylib = vape.Libraries.entity
local whitelist = vape.Libraries.whitelist
local prediction = vape.Libraries.prediction
local targetinfo = vape.Libraries.targetinfo
local sessioninfo = vape.Libraries.sessioninfo
local getfontbounds = vape.Libraries.getfontbounds
local getvapeasset = vape.Libraries.getvapeasset
local vm = loadstring(downloadFile('InhalerV4/libraries/vm.lua'), 'vm')()

local jb = {}
local Spring = {}
local TracerHook = {Hooks = {}}
local InfNitro = {Enabled = false}
local LazerGodmode = {Enabled = false}
local InvTracker = {Inventories = {}, Connections = {}}
local oldBulletFire
local aimTimer, shootTimer, aimVec = os.clock(), os.clock()
local getInCallback
local vtool

local function addBlur(parent)
	local blur = Instance.new('ImageLabel')
	blur.Name = 'Blur'
	blur.Size = UDim2.new(1, 89, 1, 52)
	blur.Position = UDim2.fromOffset(-48, -31)
	blur.BackgroundTransparency = 1
	blur.Image = getvapeasset('InhalerV4/assets/new/blur.png')
	blur.ScaleType = Enum.ScaleType.Slice
	blur.SliceCenter = Rect.new(52, 31, 261, 502)
	blur.Parent = parent
	return blur
end

local function getTableSize(dict)
	local size = 0
	for _ in dict do
		size += 1
	end

	return size
end

local function getVehicleSeat(entity)
	if entity.Player then
		for _, car in collectionService:GetTagged('Vehicle') do
			for _, seat in car:GetChildren() do
				if (seat.Name == 'Seat' or seat.Name == 'Passenger') then
					local pname = seat:FindFirstChild('PlayerName')
					if pname and pname.Value == entity.Player.Name then
						return seat
					end
				end
			end
		end
	end
end

local function isFriend(plr, recolor)
	if vape.Categories.Friends.Options['Use friends'].Enabled then
		local friend = table.find(vape.Categories.Friends.ListEnabled, plr.Name) and true
		if recolor then
			friend = friend and vape.Categories.Friends.Options['Recolor visuals'].Enabled
		end
		return friend
	end

	return nil
end

local function isIllegal(entity, teamCheck)
	if entity.Character:GetAttribute('HasHandcuffs') then
		return false
	end

	if entity.Player and entity.Player.Team == teams.Prisoner then
		for tool in InvTracker.Inventories[entity.Player] do
			if tool ~= 'Donut' and tool ~= 'Megaphone' then
				return true
			end
		end

		return entity.InVehicle
	end

	return not teamCheck
end

local function isTarget(plr)
	return table.find(vape.Categories.Targets.ListEnabled, plr.Name) and true
end

local function notif(...)
	return vape:CreateNotification(...)
end

local frictionTable, oldfrict = {}, {}
local function updateVelocity()
	if getTableSize(frictionTable) > 0 then
		if entitylib.isAlive then
			for _, part in entitylib.character.Character:GetChildren() do
				if part:IsA('BasePart') and part.Name ~= 'HumanoidRootPart' and not oldfrict[part] then
					oldfrict[part] = part.CustomPhysicalProperties or 'none'
					part.CustomPhysicalProperties = PhysicalProperties.new(0.0001, 0.2, 0.5, 1, 1)
				end
			end
		end
	else
		for part, data in oldfrict do
			part.CustomPhysicalProperties = data ~= 'none' and data or nil
		end

		table.clear(oldfrict)
	end
end

local OriginScanner = {Cache = {}}
run(function()
	local rayParams = RaycastParams.new()
	local overlapParams = OverlapParams.new()
	rayParams.RespectCanCollide = true
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.RespectCanCollide = true
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	OriginScanner.Ray = rayParams

	local positions = {
		Vector3.new(0, 1, 0),
		Vector3.new(1, 0, 0),
		Vector3.new(0.7, -0.5, -0.5),
		Vector3.new(-0.1, -0.8, -0.8),
		Vector3.new(-0.8, -0.5, -0.5),
		Vector3.new(-1, 0, 0),
		Vector3.new(-0.8, 0.4, 0.4),
		Vector3.new(0, 0.7, 0.7),
		Vector3.new(0.7, 0.5, 0.5),
		Vector3.new(1, 0, 0),
		Vector3.new(0.7, 0, -0.8),
		Vector3.new(-0.1, 0, -1),
		Vector3.new(-0.8, 0, -0.8),
		Vector3.new(-1, 0, 0),
		Vector3.new(-0.8, 0, 0.7),
		Vector3.new(0, 0, 1),
		Vector3.new(0.7, 0, 0.7),
		Vector3.new(1, 0, 0),
		Vector3.new(0.7, 0.4, -0.5),
		Vector3.new(-0.1, 0.7, -0.8),
		Vector3.new(-0.8, 0.4, -0.5),
		Vector3.new(-1, -0.1, 0),
		Vector3.new(-0.8, -0.5, 0.4),
		Vector3.new(0, -0.8, 0.7),
		Vector3.new(0.7, -0.6, 0.5),
		Vector3.new(0, -1, 0)
	}

	local function checkPoint(pos, params)
		for _, part in workspace:GetPartBoundsInRadius(pos, 0, params) do
			if part.CanCollide and (part:GetClosestPointOnSurface(pos) - pos).Magnitude <= 0.0001 then
				return false
			end
		end

		local _, occu = workspace.Terrain:ReadVoxels(Region3.new(pos - Vector3.one * 0.1, pos + Vector3.one * 0.1):ExpandToGrid(4), 4)
		return occu[1][1][1] == 0
	end

	function OriginScanner:Scan(origin, target, extra, part, entity)
		if self.Cache[part] then
			return table.unpack(self.Cache[part])
		end

		local hitboxPositions = {target}
		if extra and (origin - extra).Magnitude < 14 then
			self.Cache[part] = {extra}
			return extra
		end

		local scanPositions = {origin}
		local diff = CFrame.lookAt(origin * Vector3.new(1, 0, 1), target * Vector3.new(1, 0, 1)).LookVector
		for _, normal in Enum.NormalId:GetEnumItems() do
			local offset = Vector3.fromNormalId(normal)

			if (offset * Vector3.new(1, 0, 1)):Dot(-diff) > -0.5 then
				local pos = entity.RootPart.Position + offset * 20

				if checkPoint(pos, overlapParams) then
					table.insert(hitboxPositions, pos)
				end
			end
		end

		for _, offset in positions do
			if (offset * Vector3.new(1, 0, 1)):Dot(diff) > -0.5 then
				local pos = origin + offset * 14

				if checkPoint(pos, overlapParams) then
					table.insert(scanPositions, pos)
				end
			end
		end

		for _, hitbox in hitboxPositions do
			for _, pos in scanPositions do
				local ray = workspace:Raycast(hitbox, (pos - hitbox), rayParams)

				if not ray then
					self.Cache[part] = {pos, hitbox ~= target and hitbox or nil}
					return pos, hitbox
				end
			end
		end
	end

	function OriginScanner:UpdateIgnore(data)
		local ignore = {lplr.Character, workspace.Items, unpack(data)}
		for _, entity in entitylib.List do
			table.insert(ignore, entity.Character)
		end

		rayParams.FilterDescendantsInstances = ignore
		overlapParams.FilterDescendantsInstances = ignore
	end
end)

run(function()
	function InvTracker:AddInventory(inventory)
		local plr = inventory.Parent
		if plr and plr:IsA('Player') then
			self.Inventories[plr] = {}
			self.Connections[inventory] = {
				inventory.ChildAdded:Connect(function(tool)
					self.Inventories[plr][tool.Name] = tool

					if plr == lplr then
						vapeEvents.ItemAdded:Fire(tool)
					else
						local entity = entitylib.getEntity(plr)
						if entity then
							entitylib.Events.EntityUpdated:Fire(entity)
						end
					end
				end),
				inventory.ChildRemoved:Connect(function(tool)
					self.Inventories[plr][tool.Name] = nil

					if plr ~= lplr then
						local entity = entitylib.getEntity(plr)
						if entity then
							entitylib.Events.EntityUpdated:Fire(entity)
						end
					end
				end),
				inventory.Destroying:Once(function()
					for _, connection in self.Connections[inventory] do
						connection:Disconnect()
					end

					table.clear(self.Connections[inventory])
					table.clear(self.Inventories[plr])
					self.Inventories[plr] = nil
				end)
			}

			for _, tool in inventory:GetChildren() do
				self.Inventories[plr][tool.Name] = tool
			end
		end
	end

	for _, inventory in collectionService:GetTagged('Inventory') do
		InvTracker:AddInventory(inventory)
	end

	vape:Clean(collectionService:GetInstanceAddedSignal('Inventory'):Connect(function(inventory)
		InvTracker:AddInventory(inventory)
	end))

	vape:Clean(function()
		for _, connections in InvTracker.Connections do
			for _, connection in connections do
				connection:Disconnect()
			end
		end

		table.clear(InvTracker.Connections)
		table.clear(InvTracker.Inventories)
	end)
end)

local BountyTracker = {Data = {}, List = {}}
run(function()
	function BountyTracker:UpdateData(data, update)
		table.clear(self.Data)
		table.clear(self.List)

		for _, entry in data do
			self.Data[entry.Name] = entry.Bounty
			table.insert(self.List, {entry.Name, entry.Bounty})
		end

		table.sort(self.List, function(a, b)
			return a[2] > b[2]
		end)

		if update then
			for _, entity in entitylib.List do
				entitylib.Events.EntityUpdated:Fire(entity)
			end
		end
	end

	BountyTracker:UpdateData(httpService:JSONDecode(replicatedStorage.BountyData.Value))
	vape:Clean(replicatedStorage.BountyData:GetPropertyChangedSignal('Value'):Connect(function()
		BountyTracker:UpdateData(httpService:JSONDecode(replicatedStorage.BountyData.Value), true)
	end))
end)

run(function()
	local function getMousePosition()
		if inputService.TouchEnabled then
			return gameCamera.ViewportSize / 2
		end

		return inputService:GetMouseLocation()
	end

	entitylib.getUpdateConnections = function(entity)
		local hum = entity.Humanoid
		local character = entity.Character
		entity.InVehicle = not character:GetAttribute('HasHandcuffs') and (character:GetAttribute('InVehicle') or entity.InVehicle)
		entity.Tazed = entity.Character:FindFirstChild('RagdollNeck') and true or false
		entity.Illegal = isIllegal(entity, true)

		table.insert(entity.Connections, entity.Character.ChildAdded:Connect(function(obj)
			if obj.Name == 'RagdollNeck' then
				entity.Tazed = true
			end
		end))

		table.insert(entity.Connections, entity.Character.ChildRemoved:Connect(function(obj)
			if obj.Name == 'RagdollNeck' then
				entity.Tazed = false
			end
		end))

		return {
			hum:GetPropertyChangedSignal('Health'),
			hum:GetPropertyChangedSignal('MaxHealth'),
			entity.Character:GetAttributeChangedSignal('InVehicle'),
			entity.Character:GetAttributeChangedSignal('HasHandcuffs'),
			{
				Connect = function()
					entity.Friend = entity.Player and isFriend(entity.Player) or nil
					entity.Target = entity.Player and isTarget(entity.Player) or nil
					return {Disconnect = function() end}
				end
			}
		}
	end

	entitylib.targetCheck = function(entity)
		if entity.TeamCheck then return entity:TeamCheck() end
		if entity.NPC then return true end
		if isFriend(entity.Player) then return false end
		if not select(2, whitelist:get(entity.Player)) then return false end

		if lplr.Team == teams.Police then
			return entity.Player.Team ~= teams.Police
		else
			return entity.Player.Team == teams.Police
		end

		return true
	end

	entitylib.EntityMouse = function(entitysettings)
		if entitylib.isAlive then
			local mouseLocation, sortingTable = entitysettings.MouseOrigin or getMousePosition(), {}
			local localPosition = entitysettings.Origin or entitylib.character.HumanoidRootPart.Position
			for _, entity in entitylib.List do
				if not entitysettings.Players and entity.Player then continue end
				if not entitysettings.NPCs and entity.NPC then continue end
				if not entity.Targetable then continue end
				local position, vis = gameCamera.WorldToViewportPoint(gameCamera, entity[entitysettings.Part].Position)
				if not vis then continue end
				local mag = (mouseLocation - Vector2.new(position.x, position.y)).Magnitude
				if mag > entitysettings.Range then continue end
				if entitylib.isVulnerable(entity, entitysettings.AttackCheck) then
					if entitysettings.RangePosition then
						local pmag = (entity[entitysettings.Part].Position - localPosition).Magnitude
						if pmag > entitysettings.RangePosition then continue end
					end

					if entitysettings.Arrest then
						if entity.Character:GetAttribute('HasHandcuffs') then continue end
					end

					table.insert(sortingTable, {
						Entity = entity,
						Magnitude = entity.Target and -1 or mag
					})
				end
			end

			table.sort(sortingTable, entitysettings.Sort or function(a, b)
				return a.Magnitude < b.Magnitude
			end)

			for _, v in sortingTable do
				if entitysettings.Wallcheck then
					if entitylib.Wallcheck(entitysettings.Origin, v.Entity[entitysettings.Part].Position, entitysettings.Wallbang, v.Entity[entitysettings.Part], v.Entity) then continue end
				end
				table.clear(entitysettings)
				table.clear(sortingTable)
				return v.Entity
			end
			table.clear(sortingTable)
		end
		table.clear(entitysettings)
	end

	entitylib.EntityPosition = function(entitysettings)
		if entitylib.isAlive then
			local localPosition, sortingTable = entitysettings.Origin or entitylib.character.HumanoidRootPart.Position, {}
			for _, entity in entitylib.List do
				if not entitysettings.Players and entity.Player then continue end
				if not entitysettings.NPCs and entity.NPC then continue end
				if not entity.Targetable then continue end
				local mag = (entity[entitysettings.Part].Position - localPosition).Magnitude
				if mag > entitysettings.Range then continue end
				if entitylib.isVulnerable(entity, entitysettings.AttackCheck) then
					if entitysettings.Arrest then
						if entity.Character:GetAttribute('HasHandcuffs') then continue end
					end

					table.insert(sortingTable, {
						Entity = entity,
						Magnitude = entity.Target and -1 or mag
					})
				end
			end

			table.sort(sortingTable, entitysettings.Sort or function(a, b)
				return a.Magnitude < b.Magnitude
			end)

			for _, v in sortingTable do
				if entitysettings.Wallcheck then
					if entitylib.Wallcheck(localPosition, v.Entity[entitysettings.Part].Position, entitysettings.Wallbang, v.Entity[entitysettings.Part], v.Entity) then continue end
				end
				table.clear(entitysettings)
				table.clear(sortingTable)
				return v.Entity
			end
			table.clear(sortingTable)
		end
		table.clear(entitysettings)
	end

	entitylib.AllPosition = function(entitysettings)
		local returned = {}
		if entitylib.isAlive then
			local localPosition, sortingTable = entitysettings.Origin or entitylib.character.HumanoidRootPart.Position, {}
			for _, entity in entitylib.List do
				if not entitysettings.Players and entity.Player then continue end
				if not entitysettings.NPCs and entity.NPC then continue end
				if not entity.Targetable then continue end
				local mag = (entity[entitysettings.Part].Position - localPosition).Magnitude
				if mag > entitysettings.Range then continue end
				if entitylib.isVulnerable(entity, entitysettings.AttackCheck) then
					if entitysettings.Arrest then
						if entity.Character:GetAttribute('HasHandcuffs') then continue end
					end

					table.insert(sortingTable, {
						Entity = entity,
						Magnitude = entity.Target and -1 or mag
					})
				end
			end

			table.sort(sortingTable, entitysettings.Sort or function(a, b)
				return a.Magnitude < b.Magnitude
			end)

			for _, v in sortingTable do
				if entitysettings.Wallcheck then
					if entitylib.Wallcheck(localPosition, v.Entity[entitysettings.Part].Position, entitysettings.Wallbang, v.Entity[entitysettings.Part], v.Entity) then continue end
				end
				table.insert(returned, v.Entity)
				if #returned >= (entitysettings.Limit or math.huge) then break end
			end
			table.clear(sortingTable)
		end
		table.clear(entitysettings)
		return returned
	end

	entitylib.Wallcheck = function(origin, position, checkPosition, part, entity)
		local ray = workspace.Raycast(workspace, position, (origin - position), OriginScanner.Ray)
		if ray then
			return not checkPosition or not OriginScanner:Scan(checkPosition, position, ray and ray.Position + ray.Normal * 0.01 or nil, part, entity)
		end

		return false
	end

	local oldstart = entitylib.start
	local function customEntity(ent)
		local plr = playersService:GetPlayerFromCharacter(ent.Parent)
		if not plr then
			entitylib.addEntity(ent.Parent)
		end
	end

	entitylib.start = function()
		oldstart()
		if entitylib.Running then
			for _, ent in collectionService:GetTagged('Humanoid') do
				customEntity(ent)
			end

			table.insert(entitylib.Connections, collectionService:GetInstanceAddedSignal('Humanoid'):Connect(customEntity))
			table.insert(entitylib.Connections, collectionService:GetInstanceRemovedSignal('Humanoid'):Connect(function(ent)
				entitylib.removeEntity(ent.Parent)
			end))
		end
	end
end)
entitylib.start()

run(function()
	local function dumpRemotes(scripts, renamed)
		local returned = {}

		for _, scr in scripts do
			local deserializedcode = vm.luau_deserialize(getscriptbytecode(scr))

			for _, proto in deserializedcode.protoList do
				local stack, top, code = {}, -1, proto.code
				for i, inst in code do
					if inst.opcode == 4 then -- LOADN
						stack[inst.A] = inst.D
					elseif inst.opcode == 5 then -- LOADK
						stack[inst.A] = inst.K
					elseif inst.opcode == 6 then -- MOVE
						stack[inst.A] = stack[inst.B]
					elseif inst.opcode == 12 then -- GETIMPORT
						local count, import = inst.KC, getrenv()[inst.K0]

						if count == 1 then
							stack[inst.A] = import
						elseif count == 2 then
							stack[inst.A] = import[inst.K1]
						elseif count == 3 then
							stack[inst.A] = import[inst.K1][inst.K2]
						end
					elseif inst.opcode == 20 then -- NAMECALL
						local A, B, kv = inst.A, inst.B, inst.K
						stack[A + 1] = stack[B]

						local callInst = code[i + 2]
						local callA, callB, callC = callInst.A, callInst.B, callInst.C
						local params = if callB == 0 then top - callA else callB - 1
						if kv == 'sub' or kv == 'reverse' then
							local arg1, arg2, arg3 = table.unpack(stack, callA + 1, callA + params)
							if kv == 'reverse' and not arg1 then arg1 = 'a' end

							local ret_list = table.pack(string[kv](arg1, arg2, arg3))
							local ret_num = ret_list.n - 1
							if callC == 0 then
								top = callA + ret_num - 1
							else
								ret_num = callC - 1
							end

							table.move(ret_list, 1, ret_num, callA, stack)
						elseif kv == 'FireServer' then
							local name, val = proto.debugname == '(??)' and scr.Name or proto.debugname, stack[callA + 2]
							if name == val then table.insert(returned, val) continue end
							if returned[name] then
								for i = 1, 10 do
									if not returned[name..i] then name ..= i break end
								end
							end

							returned[name] = val
						end
					elseif inst.opcode == 49 then -- CONCAT
						local s = ""
						for i = inst.B, inst.C do
							if type(stack[i]) ~= 'string' then continue end
							s ..= stack[i]
						end
						stack[inst.A] = s
					end
				end
			end
		end

		for i, v in table.clone(returned) do
			if renamed[i] then
				returned[i] = nil
				returned[renamed[i]] = v
			end
		end

		return returned
	end

	local function getAwardEvent()
		for _, callback in debug.getupvalue(jb.TeamChooseController.Init, 2) do
			if type(callback) == 'function' then
				for _, const in debug.getconstants(callback) do
					if tostring(const):find('PlusCash') then
						return callback
					end
				end
			end
		end
	end

	local function getTaseEvent()
		for _, callback in debug.getupvalue(jb.TeamChooseController.Init, 2) do
			if type(callback) == 'function' then
				for _, const in debug.getconstants(callback) do
					if tostring(const):find('Stunned') then
						return callback
					end
				end
			end
		end
	end

	local function toMoney(num)
		local one, two, three = string.match(tostring(num), '^([^%d]*%d)(%d*)(.-)$')
		return one .. (two:reverse():gsub('(%d%d%d)', '%1,'):reverse() .. three)..'$'
	end

	jb = {
		ActionButtonService = require(replicatedStorage.ActionButton.ActionButtonService),
		AlexChassis = require(replicatedStorage.Module.AlexChassis),
		Audio = require(replicatedStorage.Std.Audio),
		Boat = require(replicatedStorage.Game.Boat.Boat),
		BulletEmitter = require(replicatedStorage.Game.ItemSystem.BulletEmitter),
		CircleAction = require(replicatedStorage.Module.UI).CircleAction,
		FallingController = require(replicatedStorage.Game.Falling),
		GunController = require(replicatedStorage.Game.Item.Gun),
		GunUtils = require(replicatedStorage.Game.GunShop.GunUtils),
		InventoryItemBinder = require(replicatedStorage.Inventory.InventoryItemBinder),
		InventoryItemSystem = require(replicatedStorage.Inventory.InventoryItemSystem),
		ItemSystemController = require(replicatedStorage.Game.ItemSystem.ItemSystem),
		JetSki = require(replicatedStorage.Game.VehicleSystem.JetSki),
		LightningUtils = require(replicatedStorage.Game.LightningUtils),
		PlasmaController = require(replicatedStorage.Game.Item.PlasmaGun),
		PlayerUtils = require(replicatedStorage.Game.PlayerUtils),
		PuzzleFlow = require(replicatedStorage.Game.Robbery.PuzzleFlow),
		RobberyConsts = require(replicatedStorage.Robbery.RobberyConsts),
		TeamChooseController = require(replicatedStorage.TeamSelect.TeamChooseUI),
		Turret = require(replicatedStorage.Turret2.Turret),
		UI = require(replicatedStorage.Module.UI),
		VehicleController = require(replicatedStorage.Vehicle.VehicleUtils),
		VehicleSystem = require(replicatedStorage.Game.VehicleSystem)
	}

	if not jb.VehicleController.toggleLocalLocked or not jb.VehicleController.NitroShopVisible then
		repeat
			task.wait()
		until (jb.VehicleController.toggleLocalLocked and jb.VehicleController.NitroShopVisible) or vape.Loaded == nil

		if vape.Loaded == nil then
			return
		end
	end

	local remotetable = debug.getupvalue(jb.VehicleController.toggleLocalLocked, 2)
	local fireserver, hook = remotetable.FireServer

	remotes = dumpRemotes({
		replicatedStorage.Game.TrainSystem.LocomotiveFront,
		replicatedStorage.Game.ItemSystem.ItemSystem,
		replicatedStorage.Game.CashBuyUI,
		replicatedStorage.Game.GunShop.GunShopUI,
		replicatedStorage.Game.Item.Taser,
		replicatedStorage.Game.Item.Donut,
		replicatedStorage.Game.Item.Gun,
		replicatedStorage.Game.Falling,
		lplr.PlayerScripts.LocalScript,
		replicatedStorage.Game.Paraglide
	}, {
		AttemptBreakout = 'Breakout',
		beginArrestHold = 'ArrestBegin',
		finishArrestHold = 'ArrestEnd',
		attemptPunch = 'Punch',
		AttemptPickPocket = 'Pickpocket',
		ejectVehicleOccupant = 'Eject',
		AttemptVehicleEnter = 'GetIn',
		BroadcastInputBegan = 'InputBegan',
		BroadcastInputEnded = 'InputEnded',
		CalculateDelta = 'UseNitro',
		Draw = 'TaseReplicate',
		Gun = 'PopTires',
		GunShopUI = 'UnequipItem',
		GunShopUI1 = 'EquipItem',
		LocalScript = 'SelfDamage',
		LocalScript2 = '',
		LocalScript4 = 'LookAngle',
		onPressed = 'FlipVehicle',
		OnJump = 'GetOut',
		OnJump1 = 'GetOut',
		UpdateMousePosition = 'AimPosition'
	})

	local function FireServerHook(...)
		local self, id = ...
		local remote
		for name, key in remotes do
			if key == id then
				remote = name
			end
		end

		if InfNitro.Enabled and remote == 'UseNitro' then return end
		if LazerGodmode.Enabled and remote == 'SelfDamage' then return end
		if remote == 'GetIn' and getInCallback then getInCallback() end
		if remote ~= 'LookAngle' and shared.VapeDeveloper then
			local called = getfenv(3)
			called = called and called.script
			if called and (not remote) then
				print(id, 'called with', called:GetFullName())
			end

			print(id, remote or id, ...)
		end

		return hook(...)
	end

	hook = hookfunction(fireserver, function(...)
		return FireServerHook(...)
	end)

	function jb:FireServer(id, ...)
		if not remotes[id] then
			notif('Inhaler', 'Failed to find remote ('..id..')', 10, 'alert')
			return
		end

		return hook(remotetable, remotes[id], ...)
	end

	local arrests = sessioninfo:AddItem('Arrested')
	local moneymade = sessioninfo:AddItem('Money Made', 0, toMoney, true)

	sessioninfo:AddItem('Mansion Invites', 0, function()
		return lplr:GetAttribute('MansionInvites') or 0
	end, false)

	local bounty = sessioninfo:AddItem('Bounty List', '', function()
		local text = ''

		for _, data in BountyTracker.List do
			text = text..'\n'..data[1]..': '..toMoney(tostring(data[2]))
		end

		return text
	end, false)

	jb.StunFunction = getTaseEvent()
	local awardCallback = getAwardEvent()
	if awardCallback then
		local hook
		hook = hookfunction(awardCallback, function(amount, text, ...)
			moneymade:Increment(amount)
			if text == 'Arrest' then
				arrests:Increment()
			end

			return hook(amount, text, ...)
		end)

		vape:Clean(function()
			restorefunction(awardCallback)
		end)
	end

	for _, connection in getconnections(runService.Heartbeat) do
		if connection.Function and islclosure(connection.Function) and #debug.getupvalues(connection.Function) > 5 then
			local upval = debug.getupvalue(connection.Function, 6)
			if type(upval) == 'function' and debug.info(upval, 'n') == 'WalkSpeedFun' then
				jb.WalkSpeedFun = upval
				break
			end
		end
	end

	table.insert(whitelist.tagcallback, function(plr, plrtag, rich)
		if plr then
			local entity = entitylib.getEntity(plr)
			if entity then
				if plr.Team == teams.Prisoner and entity.Illegal then
					table.insert(plrtag, {text = rich and '💢' or 'Hostile'})
				end

				if BountyTracker.Data[plr.Name] then
					table.insert(plrtag, {
						text = toMoney(tostring(BountyTracker.Data[plr.Name])),
						color = Color3.fromHSV(0.4, 0.89, 0.75)
					})
				end
			end
		end
	end)

	vape:Clean(runService.RenderStepped:Connect(function()
		table.clear(OriginScanner.Cache)
	end))

	vape:Clean(entitylib.Events.EntityUpdated:Connect(function(entity)
		local isInVehicle = entity.Character:GetAttribute('InVehicle')
		entity.VehicleState = isInVehicle
		entity.InVehicle = not entity.Character:GetAttribute('HasHandcuffs') and (isInVehicle or entity.InVehicle)
		entity.Illegal = isIllegal(entity, true)

		if entity.Player and entity.Player.Team == teams.Prisoner then
			entity.Pickpocket = nil
		end
	end))

	vape:Clean(entitylib.Events.LocalAdded:Connect(updateVelocity))

	vape:Clean(task.spawn(function()
		repeat
			for _, entity in entitylib.List do
				if entity.Character:GetAttribute('InVehicle') then
					entity.VehicleTimer = os.clock() + 0.5
				end
			end

			task.wait(0.05)
		until false
	end))

	vape:Clean(function()
		table.clear(remotes)
		table.clear(jb)
		restorefunction(fireserver)
	end)
end)

run(function()
	-- https://github.com/J1ck/roblox-spring/blob/main/src/roblox-spring.luau
	Spring.__index = Spring

	function Spring.new(Properties)
		local TypeRefined = Properties or {}

		local self = setmetatable({
			Target = Vector3.new(),
			Position = Vector3.new(),
			Velocity = Vector3.new(),

			Mass = TypeRefined.Mass or 5,
			Force = TypeRefined.Force or 50,
			Damping	= TypeRefined.Damping or 4,
			Speed = TypeRefined.Speed or 4,
		}, Spring)

		return self
	end

	function Spring:Update(DeltaTime)
		local IterationsThisFrame = 8
		local ScaledDeltaTime = DeltaTime * self.Speed / IterationsThisFrame

		for i = 1, math.round(IterationsThisFrame) do
			local IterationForce = self.Target - self.Position
			local Acceleration = (IterationForce * self.Force) / self.Mass

			Acceleration -= self.Velocity * self.Damping

			self.Velocity += Acceleration * ScaledDeltaTime
			self.Position += self.Velocity * ScaledDeltaTime
		end

		return self.Position
	end
end)

run(function()
	local function Hook(...)
		for _, v in TracerHook.Hooks do
			if v[2](...) then return end
		end

		return oldBulletFire(...)
	end

	function TracerHook:Add(key, val, priority)
		table.insert(self.Hooks, {key, val, priority or 0})
		table.sort(self.Hooks, function(a, b)
			return a[3] < b[3]
		end)

		if not oldBulletFire then
			oldBulletFire = hookfunction(jb.BulletEmitter.Emit, function(...)
				return Hook(...)
			end)
		end
	end

	function TracerHook:IsEnabled(key)
		for _, v in self.Hooks do
			if v[1] == key then
				return true
			end
		end

		return false
	end

	function TracerHook:Remove(key)
		for i, v in self.Hooks do
			if v[1] == key then
				table.remove(self.Hooks, i)
				break
			end
		end

		if oldBulletFire and not next(self.Hooks) then
			if restorefunction then
				restorefunction(jb.BulletEmitter.Emit)
			else
				hookfunction(jb.BulletEmitter.Emit, oldBulletFire)
			end

			oldBulletFire = nil
		end
	end
end)

for _, v in {'Reach', 'TriggerBot', 'Disabler', 'AntiFall', 'HitBoxes', 'Killaura', 'MurderMystery'} do
	vape:Remove(v)
end


run(function()
	local SilentAim
	local Target
	local Mode
	local Range
	local HitChance
	local HeadshotChance
	local Wallbang
	local IgnoreArrest
	local CircleColor
	local CircleTransparency
	local CircleFilled
	local CircleObject
	local rand = Random.new()
	local old
	local oldplasma
	local ProjectileRaycast = RaycastParams.new()
	ProjectileRaycast.RespectCanCollide = true
	
	local function getMousePosition()
		if inputService.TouchEnabled then
			return gameCamera.ViewportSize / 2
		end
	
		return inputService:GetMouseLocation()
	end
	
	local function getTarget(origin, limit, attackcheck)
		if rand.NextNumber(rand, 0, 100) > HitChance.Value then
			return
		end
	
		local targetPart = (rand.NextNumber(rand, 0, 100) < HeadshotChance.Value) and 'Head' or 'RootPart'
		local entity = entitylib['Entity'..Mode.Value]({
			Range = Mode.Value == 'Position' and math.min(Range.Value, limit) or Range.Value,
			RangePosition = limit,
			Wallcheck = Target.Walls.Enabled and true or nil,
			Wallbang = Wallbang.Enabled and entitylib.character.RootPart.Position or nil,
			Part = targetPart,
			Origin = origin.Position,
			Players = Target.Players.Enabled,
			NPCs = Target.NPCs.Enabled,
			Arrest = IgnoreArrest.Enabled
		})
	
		if entity then
			targetinfo.Targets[entity] = os.clock() + 1
		end
	
		return entity, entity and entity[targetPart], origin
	end
	
	local function Hook(...)
		local self = ...
		if self.Local then
			OriginScanner:UpdateIgnore(self.BulletEmitter.IgnoreList)
			local entity, targetPart, origin = getTarget(self.Tip.CFrame, (self.Config.BulletSpeed or 1000) * self.BulletEmitter.LifeSpan)
	
			if entity then
				local oldTip
				local aimSpot = targetPart.Position
	
				if Wallbang.Enabled then
					local ray = workspace:Raycast(targetPart.Position, (origin.Position - targetPart.Position), OriginScanner.Ray)
	
					if ray then
						local newOrigin, hit = OriginScanner:Scan(entitylib.character.RootPart.Position, targetPart.Position, ray.Position + ray.Normal * 0.01, targetPart, entity)
	
						if newOrigin then
							oldTip = self.Tip.CFrame
							origin = CFrame.lookAt(newOrigin, targetPart.Position)
							self.Tip.CFrame = origin
	
							if hit then
								local part = Instance.new('Part')
								part.Anchored = true
								part.CanCollide = false
								part.Position = hit
								part.Size = Vector3.one * 1
								part.Transparency = 1
								part.Parent = entity.Character
								task.spawn(function()
									for i = 1, 2 do
										runService.Heartbeat:Wait()
									end
	
									part:Destroy()
								end)
	
								aimSpot = hit
							end
						end
					end
				end
	
				ProjectileRaycast.FilterDescendantsInstances = {gameCamera, entity.Character, workspace.Vehicles}
				ProjectileRaycast.CollisionGroup = entity.RootPart.CollisionGroup
	
				local trajectory = TracerHook:IsEnabled('GunModifications') and aimSpot or prediction.SolveTrajectory(origin.Position, self.Config.BulletSpeed or 1000, math.abs(self.BulletEmitter.GravityVector.Y), targetPart.Position, entity.RootPart.AssemblyLinearVelocity, workspace.Gravity, entity.HipHeight, nil, ProjectileRaycast)
				if trajectory then
					targetinfo.Targets[entity] = os.clock() + 1
					self.TipDirection = CFrame.lookAt(origin.Position, trajectory).LookVector
					aimTimer = os.clock() + 0.3
					aimVec = aimSpot
				end
	
				if oldTip then
					local call = table.pack(old(...))
					self.Tip.CFrame = oldTip
					return unpack(call, 1, call.n)
				end
			end
		end
	
		return old(...)
	end
	
	local function HookPlasma(...)
		local self = ...
		if self.Local then
			shootTimer = os.clock() + 0.1
			local entity, targetPart, origin = getTarget(self.Tip.CFrame, self.Config.Range)
	
			if entity then
				targetinfo.Targets[entity] = os.clock() + 1
				self.TipDirection = CFrame.lookAt(origin.Position, targetPart.Position).LookVector
				aimTimer = os.clock() + 0.3
				aimVec = targetPart.Position
			end
		end
	
		return oldplasma(...)
	end
	
	SilentAim = vape.Categories.Combat:CreateModule({
		Name = 'SilentAim',
		Function = function(callback)
			if CircleObject then
				CircleObject.Visible = callback and Mode.Value == 'Mouse'
			end
	
			if Wallbang.Enabled then
				debug.setconstant(jb.GunController.ShootCheckConditions, 1, callback and '_Tip' or 'Tip')
			end
	
			if callback then
				old = hookfunction(jb.GunController.ShootOther, function(...)
					return Hook(...)
				end)
	
				oldplasma = hookfunction(jb.PlasmaController.ShootOther, function(...)
					return HookPlasma(...)
				end)
	
				repeat
					if CircleObject then
						CircleObject.Position = getMousePosition()
					end
	
					task.wait()
				until not SilentAim.Enabled
			else
				if old then
					restorefunction(jb.GunController.ShootOther)
					old = nil
				end
	
				if oldplasma then
					restorefunction(jb.PlasmaController.ShootOther)
					oldplasma = nil
				end
			end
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
		Max = 1500,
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
		Default = 85,
		Suffix = '%'
	})
	HeadshotChance = SilentAim:CreateSlider({
		Name = 'Headshot Chance',
		Min = 0,
		Max = 100,
		Default = 65,
		Suffix = '%'
	})
	Wallbang = SilentAim:CreateToggle({
		Name = 'Wallbang',
		Function = function(callback)
			if SilentAim.Enabled then
				debug.setconstant(jb.GunController.ShootCheckConditions, 1, callback and '_Tip' or 'Tip')
			end
		end,
		Tooltip = 'Allow you to shoot people through walls when specific conditions are met.\n(If the entity has a valid hitbox position exposed or if the shoot position can be moved past walls (eg hugging walls))'
	})
	IgnoreArrest = SilentAim:CreateToggle({
		Name = 'Ignore arrested',
		Tooltip = 'Prevent SilentAim from targeting people that have already been arrested.'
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
	local Sprint
	
	Sprint = vape.Categories.Combat:CreateModule({
		Name = 'Sprint',
		Function = function(callback)
			if callback then
				repeat
					debug.setupvalue(jb.WalkSpeedFun, 9, true)
					task.wait(0.05)
				until not Sprint.Enabled
			end
		end,
		Tooltip = 'Sets your sprinting to true.'
	})
end)

run(function()
	local AntiEject
	
	AntiEject = vape.Categories.Blatant:CreateModule({
		Name = 'AntiEject',
		Function = function(callback)
			if callback then
				local old, seat
				AntiEject:Clean(runService.Heartbeat:Connect(function()
					if entitylib.isAlive and entitylib.character.Humanoid.Sit and lplr.Team ~= teams.Police then
						task.defer(function()
							local packet = jb.VehicleController.GetLocalVehiclePacket()
							seat = packet and (not packet.Passenger) and packet.Seat or nil
	
							if seat and seat.AssemblyLinearVelocity.Magnitude < 100 then
								old = seat.AssemblyLinearVelocity
								seat.AssemblyLinearVelocity += Vector3.new(0, -200, 0)
							else
								old = nil
							end
						end)
					end
				end))
	
				AntiEject:Clean(runService.RenderStepped:Connect(function()
					if seat and old then
						seat.AssemblyLinearVelocity = old
					end
				end))
			end
		end,
		Tooltip = 'Prevent police from forcing you out of your vehicle.'
	})
end)

run(function()
	local AntiTaze
	local old
	
	AntiTaze = vape.Categories.Blatant:CreateModule({
		Name = 'AntiTaze',
		Function = function(callback)
			if callback then
				if jb.StunFunction then
					old = hookfunction(jb.StunFunction, function() end)
				end
			else
				if old then
					restorefunction(jb.StunFunction)
					old = nil
				end
			end
		end,
		Tooltip = 'Prevent yourself from getting tazed.'
	})
end)

run(function()
	local AutoArrest
	local Range
	local AutoEquip
	local CooldownBar
	local cdholder, cdframe, cdlabel
	
	local function equipTool(tool)
		local obj = jb.InventoryItemBinder:Get(tool)
		if obj then
			obj:AttemptSelect()
		end
	end
	
	AutoArrest = vape.Categories.Blatant:CreateModule({
		Name = 'AutoArrest',
		Function = function(callback)
			if callback then
				local randkey, savetime
	
				repeat
					local cuffs = InvTracker.Inventories[lplr].Handcuffs
	
					if entitylib.isAlive and lplr.Team == teams.Police and cuffs then
						local serverPos = entitylib.character.Humanoid:FindFirstChild('HumanoidUnloadServerPosition')
						local target
	
						local entities = entitylib.AllPosition({
							Players = true,
							Part = 'RootPart',
							Range = Range.Value,
							Origin = serverPos and serverPos.Value or nil,
							Arrest = true
						})
	
						for _, entity in entities do
							if entity.Player and isIllegal(entity) then
								if not entity.Character:GetAttribute('InVehicle') and not target then
									target = entity.Player
								end
							end
						end
	
						if target then
							local doAction = savetime and (os.clock() - savetime) > 0.5
							local lastEquipped = jb.ItemSystemController:GetLocalEquipped()
							if AutoEquip.Enabled and not (lastEquipped and lastEquipped.__ClassName == 'Handcuffs') and doAction then
								equipTool(cuffs)
							end
	
							local equipped = jb.ItemSystemController:GetLocalEquipped()
							if equipped and equipped.__ClassName == 'Handcuffs' or not savetime then
								if savetime then
									if doAction then
										jb:FireServer('ArrestEnd', randkey)
										savetime = nil
									end
								else
									savetime = os.clock()
									randkey = math.random(1, 1073741824)
									jb:FireServer('ArrestBegin', target, randkey)
								end
							end
	
							if AutoEquip.Enabled and lastEquipped ~= equipped then
								equipTool(lastEquipped and lastEquipped.inventoryItemValue or cuffs)
							end
						else
							savetime = nil
						end
					end
	
					if cdholder then
						if vape.ThreadFix then
							setthreadidentity(8)
						end
	
						cdholder.Visible = savetime and true or false
						if cdholder.Visible then
							local diff = (os.clock() - savetime)
							cdframe.Size = UDim2.new(math.clamp(diff / 0.5, 0, 1), -2, 1, -2)
							cdlabel.Text = ((math.clamp(diff / 0.5, 0, 1) * 100) // 1)..'%'
						end
					end
	
					task.wait(0.016)
				until not AutoArrest.Enabled
			else
				if cdholder then
					cdholder.Visible = false
				end
			end
		end,
		Tooltip = 'Automatically uses handcuffs on nearby entities'
	})
	Range = AutoArrest:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 16,
		Default = 16,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	AutoEquip = AutoArrest:CreateToggle({
		Name = 'AutoEquip',
		Tooltip = 'Automatically equip the handcuffs for performing actions (RISKY)'
	})
	CooldownBar = AutoArrest:CreateToggle({
		Name = 'Cooldown Bar',
		Function = function(callback)
			if callback then
				cdholder = Instance.new('Frame')
				cdholder.Visible = false
				cdholder.BorderSizePixel = 0
				cdholder.BackgroundTransparency = 0.7
				cdholder.AnchorPoint = Vector2.new(0.5, 0)
				cdholder.BackgroundColor3 = Color3.new(1, 1, 1)
				cdholder.Size = UDim2.new(0.1, 0, 0, 5)
				cdholder.Position = UDim2.fromScale(0.5, 0.55)
				cdholder.Parent = vape.gui
				cdframe = Instance.new('Frame')
				cdframe.BorderSizePixel = 0
				cdframe.BackgroundTransparency = 0.3
				cdframe.BackgroundColor3 = Color3.new(1, 1, 1)
				cdframe.Size = UDim2.new(1, -2, 1, -2)
				cdframe.Position = UDim2.fromOffset(1, 1)
				cdframe.Parent = cdholder
				cdlabel = Instance.new('TextLabel')
				cdlabel.Size = UDim2.new(1, 0, 0, 14)
				cdlabel.Position = UDim2.fromOffset(0, 10)
				cdlabel.BackgroundTransparency = 1
				cdlabel.TextColor3 = Color3.new(1, 1, 1)
				cdlabel.TextScaled = true
				cdlabel.TextStrokeTransparency = 0
				cdlabel.Font = Enum.Font.Arial
				cdlabel.Parent = cdholder
			else
				if cdholder then
					cdholder:Destroy()
					cdholder = nil
				end
			end
		end,
		Tooltip = 'Show the cooldown for arresting'
	})
end)

run(function()
	local AutoBreakout
	local Range
	
	local function customAllPosition(entitysettings)
		local returned = {}
		if entitylib.isAlive then
			local localPosition, sortingTable = entitysettings.Origin or entitylib.character.HumanoidRootPart.Position, {}
			for _, entity in entitylib.List do
				if not entitysettings.Players and entity.Player then continue end
				if not entitysettings.NPCs and entity.NPC then continue end
				if not (entity.Player and entity.Player.Team ~= teams.Police) then continue end
				local mag = (entity[entitysettings.Part].Position - localPosition).Magnitude
				if mag > entitysettings.Range then continue end
				if not entity.Character:GetAttribute('HasHandcuffs') then continue end
				if entity.Health <= 0 then continue end
	
				table.insert(sortingTable, {
					Entity = entity,
					Magnitude = entity.Target and -1 or mag
				})
			end
	
			table.sort(sortingTable, entitysettings.Sort or function(a, b)
				return a.Magnitude < b.Magnitude
			end)
	
			for _, v in sortingTable do
				if entitysettings.Wallcheck then
					if entitylib.Wallcheck(localPosition, v.Entity[entitysettings.Part].Position, entitysettings.Wallbang, v.Entity[entitysettings.Part], v.Entity) then continue end
				end
				table.insert(returned, v.Entity)
				if #returned >= (entitysettings.Limit or math.huge) then break end
			end
			table.clear(sortingTable)
		end
		table.clear(entitysettings)
		return returned
	end
	
	AutoBreakout = vape.Categories.Blatant:CreateModule({
		Name = 'AutoBreakout',
		Function = function(callback)
			if callback then
				repeat
					local entities = {}
					if entitylib.isAlive and lplr.Team ~= teams.Police then
						local serverPos = entitylib.character.Humanoid:FindFirstChild('HumanoidUnloadServerPosition')
	
						entities = customAllPosition({
							Players = true,
							Part = 'RootPart',
							Range = Range.Value,
							Origin = serverPos and serverPos.Value or nil
						})
	
						for _, entity in entities do
							notif('AutoBreakout', 'Breakout '..entity.Player.Name, 5)
							jb:FireServer('Breakout', entity.Player.Name)
							break
						end
					end
	
					task.wait(#entities > 0 and 20 or 0.1)
				until not AutoBreakout.Enabled
			end
		end,
		Tooltip = 'Automatically breakout nearby arrested entities.'
	})
	Range = AutoBreakout:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 16,
		Default = 16,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
end)

run(function()
	local AutoDoor
	
	AutoDoor = vape.Categories.Blatant:CreateModule({
		Name = 'AutoDoor',
		Function = function(callback)
			if callback then
				repeat
					if entitylib.isAlive then
						local localPos = entitylib.character.RootPart.Position
	
						for _, entry in (jb.DoorTable or {}) do
							if (localPos - entry.Part:GetClosestPointOnSurface(localPos)).Magnitude < 7 then
								task.spawn(entry.Fun, entitylib.character.RootPart)
							end
						end
					end
	
					task.wait(0.16)
				until not AutoDoor.Enabled
			end
		end,
		Tooltip = 'Increase the activation distance of nearby doors.'
	})
end)

run(function()
	local AutoEject
	local Range
	local AutoEquip
	local cooldown = 0
	
	local function equipTool(tool)
		local obj = jb.InventoryItemBinder:Get(tool)
		if obj then
			obj:AttemptSelect()
		end
	end
	
	AutoEject = vape.Categories.Blatant:CreateModule({
		Name = 'AutoEject',
		Function = function(callback)
			if callback then
				repeat
					local cuffs = InvTracker.Inventories[lplr].Handcuffs
	
					if entitylib.isAlive and lplr.Team == teams.Police and cuffs then
						local equipped = jb.ItemSystemController:GetLocalEquipped()
	
						if AutoEquip.Enabled or equipped and equipped.__ClassName == 'Handcuffs' then
							local serverPos = entitylib.character.Humanoid:FindFirstChild('HumanoidUnloadServerPosition')
							local seat
	
							local entities = entitylib.AllPosition({
								Players = true,
								Part = 'RootPart',
								Range = Range.Value,
								Origin = serverPos and serverPos.Value or nil
							})
	
							for _, entity in entities do
								if entity.Player and isIllegal(entity) and entity.VehicleState then
									if getCachedEntitySeat(entity) and cooldown < os.clock() then
										seat = entity.Seat
										break
									end
								end
							end
	
							if seat then
								local lastEquipped = jb.ItemSystemController:GetLocalEquipped()
								if AutoEquip.Enabled and not (lastEquipped and lastEquipped.__ClassName == 'Handcuffs') then
									equipTool(cuffs)
								end
	
								equipped = jb.ItemSystemController:GetLocalEquipped()
								if equipped and equipped.__ClassName == 'Handcuffs' then
									jb:FireServer('Eject', seat)
									cooldown = os.clock() + 0.5
								end
	
								if AutoEquip.Enabled and lastEquipped ~= equipped then
									equipTool(lastEquipped and lastEquipped.inventoryItemValue or cuffs)
								end
							end
						end
					end
	
					task.wait(0.016)
				until not AutoEject.Enabled
			end
		end,
		Tooltip = 'Automatically ejects on nearby vehicles'
	})
	Range = AutoEject:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 18,
		Default = 18,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	AutoEquip = AutoEject:CreateToggle({
		Name = 'AutoEquip',
		Tooltip = 'Automatically equip the handcuffs for performing actions (RISKY)'
	})
end)

run(function()
	local AutoPickpocket
	local Range
	local cooldown = 0
	
	AutoPickpocket = vape.Categories.Blatant:CreateModule({
		Name = 'AutoPickpocket',
		Function = function(callback)
			if callback then
				repeat
					if entitylib.isAlive then
						local serverPos = entitylib.character.Humanoid:FindFirstChild('HumanoidUnloadServerPosition')
						local target
	
						local entities = entitylib.AllPosition({
							Players = true,
							Part = 'RootPart',
							Range = Range.Value,
							Origin = serverPos and serverPos.Value or nil
						})
	
						for _, entity in entities do
							if entity.Player and entity.Player.Team ~= teams.Prisoner then
								if not (target or entity.Pickpocket) and cooldown < os.clock() then
									if entity.Player.Team == teams.Criminal and not entity.Character:GetAttribute('HasHandcuffs') then
										continue
									end
	
									target = entity
									break
								end
							end
						end
	
						if target then
							target.Pickpocket = target.Player.Team == teams.Criminal
							jb:FireServer('Pickpocket', target.Player.Name)
							cooldown = os.clock() + 0.2
						end
					end
	
					task.wait(0.016)
				until not AutoPickpocket.Enabled
			end
		end,
		Tooltip = 'Automatically steals from nearby entities'
	})
	Range = AutoPickpocket:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 16,
		Default = 16,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
end)

run(function()
	local AutoPickup
	local Cash, CashRange
	local Item, ItemRange
	local NetworkOwner
	local pickups = {}
	
	local function addPickup(pickup)
		local isCash = pickup:HasTag('CashDrop')
		if isCash and not pickup.PrimaryPart then
			pickup:GetPropertyChangedSignal('PrimaryPart'):Wait()
	
			if not AutoPickup.Enabled then
				return
			end
		end
	
		table.insert(pickups, {
			isCash and pickup.PrimaryPart or pickup,
			isCash
		})
	end
	
	local function removePickup(obj)
		for index, entry in pickups do
			if entry[1] == obj then
				table.remove(pickups, index)
				break
			end
		end
	end
	
	AutoPickup = vape.Categories.Blatant:CreateModule({
		Name = 'AutoPickup',
		Function = function(callback)
			if callback then
				if Item.Enabled then
					AutoPickup:Clean(collectionService:GetInstanceAddedSignal('ItemDrop'):Connect(addPickup))
					AutoPickup:Clean(collectionService:GetInstanceRemovedSignal('ItemDrop'):Connect(removePickup))
	
					for _, obj in collectionService:GetTagged('ItemDrop') do
						task.spawn(addPickup, obj)
					end
				end
	
				if Cash.Enabled then
					AutoPickup:Clean(collectionService:GetInstanceAddedSignal('CashDrop'):Connect(addPickup))
					AutoPickup:Clean(collectionService:GetInstanceRemovedSignal('CashDrop'):Connect(removePickup))
	
					for _, obj in collectionService:GetTagged('CashDrop') do
						task.spawn(addPickup, obj)
					end
				end
	
				repeat
					if entitylib.isAlive then
						local localPos = entitylib.character.RootPart.Position
	
						for _, entry in pickups do
							if NetworkOwner.Enabled and isnetworkowner(entry[1]) then
								entry[1].CFrame = CFrame.new(localPos)
							end
	
							if (entry[1].Position - localPos).Magnitude <= (entry[2] and CashRange or ItemRange).Value then
								if not entry[2] and InvTracker.Inventories[lplr][entry[1].Parent.Name] then
									continue
								end
	
								for _, circle in jb.UI.CircleAction.Specs do
									if circle.Part == entry[1] then
										task.spawn(circle.Callback, circle, true)
										break
									end
								end
							end
						end
					end
	
					task.wait(0.1)
				until not AutoPickup.Enabled
			else
				table.clear(pickups)
			end
		end,
		Tooltip = 'Automatically pick up items and money off of the ground.'
	})
	ItemRange = AutoPickup:CreateSlider({
		Name = 'Item Range',
		Min = 1,
		Max = 16,
		Default = 16,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end,
		Darker = true,
		Visible = false
	})
	CashRange = AutoPickup:CreateSlider({
		Name = 'Cash Range',
		Min = 1,
		Max = 30,
		Default = 30,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end,
		Darker = true,
		Visible = false
	})
	Item = AutoPickup:CreateToggle({
		Name = 'Item',
		Function = function(callback)
			ItemRange.Object.Visible = callback
	
			if AutoPickup.Enabled then
				AutoPickup:Toggle()
				AutoPickup:Toggle()
			end
		end,
		Default = true
	})
	Cash = AutoPickup:CreateToggle({
		Name = 'Cash',
		Function = function(callback)
			CashRange.Object.Visible = callback
	
			if AutoPickup.Enabled then
				AutoPickup:Toggle()
				AutoPickup:Toggle()
			end
		end,
		Default = true
	})
	NetworkOwner = AutoPickup:CreateToggle({
		Name = 'Network Owner',
		Tooltip = 'Teleport items to you if you have network ownership.'
	})
end)

run(function()
	local AutoPop
	local Range
	local TeamCheck
	local hitDelays = {}
	
	local function getEntitiesInVehicle(car)
		local entities = {}
	
		for _, seat in car:GetChildren() do
			if (seat.Name == 'Seat' or seat.Name == 'Passenger') then
				seat = seat:FindFirstChild('PlayerName')
				if seat then
					for _, entity in entitylib.List do
						if entity.Player and entity.Player.Name == seat.Value then
							table.insert(entities, entity)
						end
					end
				end
			end
		end
	
		return entities
	end
	
	local function getVehiclesNear()
		local vehicles = {}
	
		if entitylib.isAlive then
			local localPosition = entitylib.character.HumanoidRootPart.Position
	
			for _, vehicle in collectionService:GetTagged('Vehicle') do
				if vehicle.PrimaryPart and (vehicle.PrimaryPart.Position - localPosition).Magnitude <= Range.Value and vehicle:GetAttribute('VehicleHasDriver') then
					local entities = getEntitiesInVehicle(vehicle)
					local canAttack = #entities > 0
	
					if TeamCheck.Enabled then
						for _, entity in entities do
							if not entity.Targetable then
								canAttack = false
								break
							end
						end
					end
	
					if canAttack then
						table.insert(vehicles, vehicle)
					end
				end
			end
		end
	
		return vehicles
	end
	
	AutoPop = vape.Categories.Blatant:CreateModule({
		Name = 'AutoPop',
		Function = function(callback)
			if callback then
				task.spawn(function()
					repeat
						local item = jb.ItemSystemController:GetLocalEquipped()
						if item and item.BulletEmitter then
							for _, car in getVehiclesNear() do
								if (hitDelays[car] or 0) > os.clock() then
									continue
								end
	
								hitDelays[car] = os.clock() + 0.1
								jb:FireServer('PopTires', car, item.__ClassName)
							end
						end
	
						task.wait(0.016)
					until not AutoPop.Enabled
				end)
			else
				table.clear(hitDelays)
			end
		end,
		Tooltip = 'Automatically pops vehicles tires around you'
	})
	Range = AutoPop:CreateSlider({
		Name = 'Range',
		Min = 1,
		Max = 640,
		Default = 640,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	TeamCheck = AutoPop:CreateToggle({
		Name = 'Priority Only'
	})
end)

run(function()
	local AutoPunch
	
	AutoPunch = vape.Categories.Blatant:CreateModule({
		Name = 'AutoPunch',
		Function = function(callback)
			if callback then
				repeat
					if entitylib.isAlive then
						jb:FireServer('Punch')
					end
	
					task.wait(0.1)
				until not AutoPunch.Enabled
			end
		end,
		Tooltip = 'Always punches objects and entities infront of you'
	})
end)

run(function()
	local AutoTaze
	local Range
	local HandCheck
	local CooldownBar
	local cdholder, cdframe, cdlabel
	
	local function drawTaser(origin, target)
		local tracer = jb.LightningUtils.strikePosition({
			Transparency = 0,
			PartWidth = 0.1,
			NumSegments = 10,
			OffsetRadius = 2,
			Origin = origin.Position,
			Target = target,
			Color = Color3.fromRGB(175, 130, 90)
		})
	
		jb.Audio.ObjectLocal(origin, 754972373)
	
		task.delay(0.1, tracer.Destroy, tracer)
		if vape.ThreadFix then
			setthreadidentity(8)
		end
	end
	
	local function equipTool(tool)
		local obj = jb.InventoryItemBinder:Get(tool)
		if obj then
			obj:AttemptSelect()
		end
	end
	
	AutoTaze = vape.Categories.Blatant:CreateModule({
		Name = 'AutoTaze',
		Function = function(callback)
			if callback then
				repeat
					local taser = InvTracker.Inventories[lplr].Taser
	
					if entitylib.isAlive and taser then
						local equipped = jb.ItemSystemController:GetLocalEquipped()
						local isTaser = equipped and equipped.__ClassName == 'Taser'
	
						if (not HandCheck.Enabled or isTaser) then
							if not (equipped and equipped.BulletEmitter) then
								OriginScanner:UpdateIgnore({})
							end
	
							local entities = entitylib.AllPosition({
								Players = true,
								Part = 'RootPart',
								Range = Range.ValueMax,
								Wallcheck = true,
								Arrest = true
							})
	
							if (taser:GetAttribute('NextUse') or 0) < os.clock() then
								local localPos = entitylib.character.RootPart.Position
	
								for _, entity in entities do
									if isIllegal(entity) and (not (entity.VehicleState or entity.Tazed)) and (entity.VehicleTimer or 0) < os.clock() and (entity.RootPart.Position - localPos).Magnitude > Range.ValueMin then
										local lastEquipped
										if not isTaser then
											lastEquipped = jb.ItemSystemController:GetLocalEquipped()
											if not (lastEquipped and lastEquipped.__ClassName == 'Taser') then
												equipTool(taser)
												equipped = jb.ItemSystemController:GetLocalEquipped()
											end
										end
	
										if equipped and equipped.__ClassName == 'Taser' then
											drawTaser(equipped and equipped.Tip or entitylib.character.RootPart, entity.RootPart.Position)
											taser:SetAttribute('LastUsedAt', os.clock())
											taser:SetAttribute('NextUse', os.clock() + 10)
	
											jb:FireServer('TaseReplicate', entity.RootPart.Position)
											jb:FireServer('Tase', entity.RootPart.Position, entity.RootPart, entity.Player)
											equipped:BroadcastInputBegan({UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.None})
										end
	
										if not isTaser and lastEquipped ~= equipped then
											equipTool(lastEquipped and lastEquipped.inventoryItemValue or taser)
										end
	
										break
									end
								end
							end
						end
					end
	
					if cdholder then
						if vape.ThreadFix then
							setthreadidentity(8)
						end
	
						cdholder.Visible = taser and (taser:GetAttribute('NextUse') or 0) > os.clock() or false
						if cdholder.Visible then
							local diff = (taser:GetAttribute('NextUse') or 0) - os.clock()
							cdframe.Size = UDim2.new(math.clamp(diff / 10, 0, 1), -2, 1, -2)
							cdlabel.Text = (math.round(diff * 10) / 10)..'s'
						end
					end
	
					task.wait(0.016)
				until not AutoTaze.Enabled
			else
				if cdholder then
					cdholder.Visible = false
				end
			end
		end,
		Tooltip = 'Immobilizes entities around you'
	})
	Range = AutoTaze:CreateRangeSlider({
		Name = 'Taze Range',
		Min = 0,
		Max = 75,
		DefaultMin = 20,
		DefaultMax = 75,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	HandCheck = AutoTaze:CreateToggle({
		Name = 'Hand Check'
	})
	CooldownBar = AutoTaze:CreateToggle({
		Name = 'Cooldown Bar',
		Function = function(callback)
			if callback then
				cdholder = Instance.new('Frame')
				cdholder.Visible = false
				cdholder.BorderSizePixel = 0
				cdholder.BackgroundTransparency = 0.7
				cdholder.AnchorPoint = Vector2.new(0.5, 0)
				cdholder.BackgroundColor3 = Color3.new(1, 1, 1)
				cdholder.Size = UDim2.new(0.1, 0, 0, 5)
				cdholder.Position = UDim2.fromScale(0.5, 0.55)
				cdholder.Parent = vape.gui
				cdframe = Instance.new('Frame')
				cdframe.BorderSizePixel = 0
				cdframe.BackgroundTransparency = 0.3
				cdframe.BackgroundColor3 = Color3.new(1, 1, 1)
				cdframe.Size = UDim2.new(1, -2, 1, -2)
				cdframe.Position = UDim2.fromOffset(1, 1)
				cdframe.Parent = cdholder
				cdlabel = Instance.new('TextLabel')
				cdlabel.Size = UDim2.new(1, 0, 0, 14)
				cdlabel.Position = UDim2.fromOffset(0, 10)
				cdlabel.BackgroundTransparency = 1
				cdlabel.TextColor3 = Color3.new(1, 1, 1)
				cdlabel.TextScaled = true
				cdlabel.TextStrokeTransparency = 0
				cdlabel.Font = Enum.Font.Arial
				cdlabel.Parent = cdholder
			else
				if cdholder then
					cdholder:Destroy()
					cdholder = nil
				end
			end
		end,
		Tooltip = 'Show the cooldown for arresting'
	})
end)

run(function()
	local BarricadePhase
	
	BarricadePhase = vape.Categories.Blatant:CreateModule({
		Name = 'BarricadePhase',
		Function = function(callback)
			if callback then
				BarricadePhase:Clean(workspace.ChildAdded:Connect(function(obj)
					if obj.Name == 'Barricades' then
						for _, part in obj:QueryDescendants('BasePart') do
							part.CanCollide = false
						end
					end
				end))
			end
	
			local barricades = workspace:FindFirstChild('Barricades')
			if barricades then
				for _, part in barricades:QueryDescendants('BasePart') do
					part.CanCollide = not callback
				end
			end
		end,
		Tooltip = 'Phase through getaway barriers during the dealership robbery.'
	})
end)

run(function()
	local Disabler
	local Speed
	local FlyDis
	local state = false
	
	local function AddGlider(glider)
		if not glider then return end
	
		for _, part in glider:QueryDescendants('BasePart') do
			part.Transparency = 1
		end
	
		for _, light in glider:QueryDescendants('PointLight') do
			light.Enabled = false
		end
	
		Disabler:Clean(glider.DescendantAdded:Connect(function(obj)
			if obj:IsA('BasePart') then
				obj.Transparency = 1
			elseif obj:IsA('PointLight') then
				obj.Enabled = false
			end
		end))
	end
	
	local function LocalAdded(char)
		Disabler:Clean(char.Character.ChildAdded:Connect(function(obj)
			if obj.Name == 'Glider' then
				AddGlider(obj)
			end
		end))
	
		Disabler:Clean(char.Humanoid.Animator.AnimationPlayed:Connect(function(track)
			if track.Animation.AnimationId == 'rbxassetid://1678614837' then
				track:Stop()
			end
		end))
	
		for _, track in char.Humanoid.Animator:GetPlayingAnimationTracks() do
			if track.Animation.AnimationId == 'rbxassetid://1678614837' then
				track:Stop()
			end
		end
	
		AddGlider(char.Character:FindFirstChild('Glider'))
	end
	
	Disabler = vape.Categories.Blatant:CreateModule({
		Name = 'Disabler',
		Function = function(callback)
			if callback then
				if Speed.Enabled then
					local disabled = false
					getInCallback = function()
						jb:FireServer('GliderStop')
					end
	
					Disabler:Clean(lplr:GetAttributeChangedSignal('DealershipGetawayCutscene'):Connect(function()
						disabled = lplr:GetAttribute('DealershipGetawayCutscene')
						if disabled then
							getInCallback()
						end
					end))
	
					Disabler:Clean(entitylib.Events.LocalAdded:Connect(LocalAdded))
					Disabler:Clean(task.spawn(function()
						repeat
							if entitylib.isAlive and not (entitylib.character.Sit or lplr.Character:FindFirstChild('Glider') or disabled) then
								jb:FireServer('Glider')
							end
	
							task.wait(0.1)
						until false
					end))
	
					if entitylib.isAlive then
						task.spawn(LocalAdded, entitylib.character)
					end
				end
	
				if FlyDis.Enabled then
					local cd = os.clock()
					local extraCd = os.clock()
	
					repeat
						if entitylib.isAlive then
							local newState = cd > os.clock() or vape.Modules.Fly.Enabled
	
							if not isnetworkowner(entitylib.character.RootPart) and extraCd < os.clock() then
								if newState then
									jb:FireServer('Heartbeat')
									jb:FireServer('StartRagdolling')
									extraCd = os.clock() + 0.1
								end
							end
	
							if state ~= newState then
								if newState then
									jb:FireServer('StartRagdolling')
									cd = os.clock() + 0.1
								else
									jb:FireServer('Heartbeat')
								end
	
								state = newState
							end
						end
	
						task.wait()
					until not (Disabler.Enabled and FlyDis.Enabled)
				end
			else
				if state then
					jb:FireServer('Heartbeat')
					state = false
				end
	
				if getInCallback then
					jb:FireServer('GliderStop')
					getInCallback = nil
				end
			end
		end,
		Tooltip = 'Uses certain methods to weaken anticheat checks.'
	})
	Speed = Disabler:CreateToggle({
		Name = 'Speed',
		Default = true,
		Function = function()
			if Disabler.Enabled then
				Disabler:Toggle()
				Disabler:Toggle()
			end
		end
	})
	FlyDis = Disabler:CreateToggle({
		Name = 'Fly',
		Default = true,
		Function = function()
			if Disabler.Enabled then
				Disabler:Toggle()
				Disabler:Toggle()
			end
		end
	})
end)

local Fly
local LongJump
run(function()
	local Value
	local UpKey
	local DownKey
	local VerticalValue
	local CustomProperties
	local PlatformStanding
	local Platform, YLevel, OldYLevel
	local up, down = 0, 0

	Fly = vape.Categories.Blatant:CreateModule({
		Name = 'Fly',
		Function = function(callback)
			frictionTable.Fly = callback and CustomProperties.Enabled or nil
			updateVelocity()
			if callback then
				Platform = Instance.new('Part')
				Platform.CanQuery = false
				Platform.Anchored = true
				Platform.Size = Vector3.new(100, 1, 100)
				Platform.Transparency = 1

				Fly:Clean(Platform)
				Fly:Clean(runService.PreSimulation:Connect(function(dt)
					if entitylib.isAlive then
						if PlatformStanding.Enabled then
							entitylib.character.Humanoid.PlatformStand = true
							entitylib.character.RootPart.AssemblyAngularVelocity = Vector3.zero
							entitylib.character.RootPart.CFrame = CFrame.lookAlong(entitylib.character.RootPart.CFrame.Position, gameCamera.CFrame.LookVector)
						end

						local hum = entitylib.character.Humanoid
						local root = entitylib.character.RootPart
						if hum.Sit then
							local packet = jb.VehicleController.GetLocalVehiclePacket()
							local wheel = packet and (not packet.Passenger) and packet.EngineThrusters and packet.EngineThrusters[1]

							if wheel then
								local suspension = (packet.Model:GetAttribute('GarageSuspensionHeight') or 0) + packet.Height
								lplr.Character:SetAttribute('DoNotAllowVehicleExit', table.find(UpKey.Keys, 'Space') and true or false)
								packet.Seat.CFrame += Vector3.new(0, (up + down) * VerticalValue.Value * dt, 0)
								Platform.Position = wheel.Engine.Position + Vector3.new(0, -suspension, 0)
								Platform.Parent = gameCamera
							end

							return
						else
							Platform.Parent = nil
						end

						root.AssemblyLinearVelocity = (hum.MoveDirection * Value.Value) + Vector3.new(0, 2.25 + ((up + down) * VerticalValue.Value), 0)
					else
						YLevel = nil
						OldYLevel = nil
					end
				end))

				up, down = 0, 0

				Fly:Clean(UpKey.Triggered:Connect(function(isDown)
					up = isDown and 1 or 0
				end))

				Fly:Clean(DownKey.Triggered:Connect(function(isDown)
					down = isDown and -1 or 0
				end))

				if inputService.TouchEnabled then
					pcall(function()
						local jumpButton = lplr.PlayerGui.TouchGui.TouchControlFrame.JumpButton
						Fly:Clean(jumpButton:GetPropertyChangedSignal('ImageRectOffset'):Connect(function()
							up = jumpButton.ImageRectOffset.X == 146 and 1 or 0
						end))
					end)
				end
			else
				YLevel, OldYLevel = nil, nil
				if entitylib.isAlive then
					if PlatformStanding.Enabled then
						entitylib.character.Humanoid.PlatformStand = false
					end

					lplr.Character:SetAttribute('DoNotAllowVehicleExit', nil)
				end
			end
		end,
		Tooltip = 'Makes you go zoom.'
	})
	UpKey = Fly:CreateBind({
		Name = 'Up Key',
		Default = {'Space'},
		Hold = true,
		Tooltip = 'Keybind to fly upwards'
	})
	DownKey = Fly:CreateBind({
		Name = 'Down Key',
		Default = {'LeftControl'},
		Hold = true,
		Tooltip = 'Keybind to fly downwards'
	})
	Value = Fly:CreateSlider({
		Name = 'Speed',
		Min = 1,
		Max = 150,
		Default = 50,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	VerticalValue = Fly:CreateSlider({
		Name = 'Vertical Speed',
		Min = 1,
		Max = 150,
		Default = 50,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	PlatformStanding = Fly:CreateToggle({
		Name = 'PlatformStand',
		Function = function(callback)
			if Fly.Enabled then
				entitylib.character.Humanoid.PlatformStand = callback
			end
		end,
		Tooltip = 'Forces the character to look infront of the camera'
	})
	CustomProperties = Fly:CreateToggle({
		Name = 'Custom Properties',
		Function = function()
			if Fly.Enabled then
				Fly:Toggle()
				Fly:Toggle()
			end
		end,
		Default = true
	})
end)

run(function()
	local ForceEquip
	local old
	
	ForceEquip = vape.Categories.Blatant:CreateModule({
		Name = 'ForceEquip',
		Function = function(callback)
			if callback then
				for _, condition in jb.InventoryItemSystem._equipConditions do
					if debug.getconstants(condition)[1] == 'IsCrawling' then
						debug.setconstant(condition, 1, '_IsCrawling')
						old = condition
						break
					end
				end
			else
				if old then
					debug.setconstant(old, 1, 'IsCrawling')
					old = nil
				end
			end
		end,
		Tooltip = 'Allow you to equip while crouching'
	})
end)

run(function()
	local GunModifications
	local Recoil
	local Spread
	local Automatic
	local EquipTime
	local VehicleWallbang
	local Headshot
	local FireRate
	local DoubleTap
	local Drop
	local AutoSwitch
	local Hitscan
	local oldhit, oldequip, olddecrement, oldreload
	local olddata = {}
	local lastShot = os.clock()
	local shootAndReload
	
	local function FireRateHook(...)
		local res = table.pack(olddecrement(...))
		local self = ...
	
		if self.Local then
			if FireRate.Enabled and not self.IsReloading and self.Config.IgnoreVerifyFireFreq and (1 / self.Config.FireFreq) > 0.25 then
				local function doBypass()
					local obj = jb.InventoryItemBinder:Get(self.inventoryItemValue)
	
					if obj and not self.Destroyed then
						local fireState = self.Config.FireAuto and self.IsShooting
	
						obj:AttemptSelect()
						obj:AttemptSelect()
	
						if fireState then
							local equipped = jb.ItemSystemController:GetLocalEquipped()
							if equipped and equipped.BulletEmitter then
								equipped.IsShooting = true
							end
						end
					end
				end
	
				if DoubleTap.Enabled then
					if (os.clock() - lastShot) >= 0.5 then
						task.defer(doBypass)
						lastShot = os.clock()
					end
				else
					task.delay(0.25, doBypass)
				end
			elseif AutoSwitch.Enabled and self.IsReloading then
				task.defer(function()
					for _, item in InvTracker.Inventories[lplr] do
						if item:GetAttribute('AmmoCurrent') and (item:GetAttribute('AmmoCurrentLocal') or 1) > 0 then
							local found = jb.InventoryItemBinder:Get(item)
							if found then
								found:AttemptSelect()
								break
							end
						end
					end
				end)
			end
		end
	
		return unpack(res, 1, res.n)
	end
	
	local function ReloadHook(...)
		local self = ...
		if self.Local then
			local obj = jb.InventoryItemBinder:Get(self.inventoryItemValue)
			if obj then
				shootAndReload = self.IsShooting and self.Config.FireAuto
				if (self.inventoryItemValue:GetAttribute('AmmoCurrentLocal') or 1) <= 0 then
					task.defer(function()
						obj:AttemptDrop()
					end)
				else
					obj:AttemptDrop()
				end
			end
	
			return
		end
	
		return oldreload(...)
	end
	
	local function ModifyGun(gun)
		if gun and gun.LastReplicateMousePosition then
			if not olddata[gun.Config] then
				olddata[gun.Config] = table.clone(gun.Config)
			end
	
			if shootAndReload then
				gun.IsShooting = gun.IsShooting or inputService:IsMouseButtonPressed(0) or inputService:IsKeyDown(Enum.KeyCode.ButtonR2)
				shootAndReload = false
			end
	
			gun.Config.CamShakeMagnitude = Recoil.Enabled and 0 or olddata[gun.Config].CamShakeMagnitude
			gun.Config.FireAuto = Automatic.Enabled or olddata[gun.Config].FireAuto
	
			if gun.Config.BulletSpread then
				gun.Config.BulletSpread = Spread.Enabled and 0 or olddata[gun.Config].BulletSpread
			end
	
			if gun.__ClassName == 'PlasmaPistol' and FireRate.Enabled then
				gun.Config.FireFreq = olddata[gun.Config].FireFreq * 5
			end
	
			local vehicleIndex = table.find(gun.BulletEmitter.IgnoreList, workspace.Vehicles)
			if vehicleIndex then
				if not VehicleWallbang.Enabled then
					table.remove(gun.BulletEmitter.IgnoreList, vehicleIndex)
				end
			else
				if VehicleWallbang.Enabled then
					table.insert(gun.BulletEmitter.IgnoreList, workspace.Vehicles)
				end
			end
		end
	end
	
	local function ApplyMods()
		if GunModifications.Enabled then
			local equipped = jb.ItemSystemController:GetLocalEquipped()
			if equipped then
				task.spawn(ModifyGun, equipped)
			end
		end
	end
	
	GunModifications = vape.Categories.Blatant:CreateModule({
		Name = 'GunModifications',
		Function = function(callback)
			if callback then
				if Hitscan.Enabled then
					TracerHook:Add('GunModifications', function(...)
						local self = ...
						if self.Local then
							local res = table.pack(oldBulletFire(...))
							self.LastUpdate = tick() - self.LifeSpan
							self:Update()
							return true
						end
					end, 3)
				end
	
				if Headshot.Enabled then
					oldhit = hookfunction(jb.GunController.BulletEmitterOnLocalHitPlayer, function(...)
						local hum = select(2, ...)
						local shotData = select(15, ...)
						if playersService:GetPlayerFromCharacter(hum.Parent) == nil then
							shotData.isHeadshot = true
						end
	
						return oldhit(...)
					end)
				end
	
				if FireRate.Enabled or AutoSwitch.Enabled then
					olddecrement = hookfunction(jb.GunController.DecrementAmmo, function(...)
						return FireRateHook(...)
					end)
				end
	
				if Drop.Enabled then
					oldreload = hookfunction(jb.GunController._reloadBroadcast, function(...)
						return ReloadHook(...)
					end)
				end
	
				if EquipTime.Enabled then
					oldequip = hookfunction(jb.GunUtils.getShouldAddEquipTime, function()
						return false
					end)
				end
	
				GunModifications:Clean(jb.ItemSystemController.OnLocalItemEquipped:Connect(function(item)
					task.spawn(ModifyGun, item)
				end))
	
				local equipped = jb.ItemSystemController:GetLocalEquipped()
				if equipped then
					task.spawn(ModifyGun, equipped)
				end
			else
				TracerHook:Remove('GunModifications')
	
				if oldhit then
					restorefunction(jb.GunController.BulletEmitterOnLocalHitPlayer)
					oldhit = nil
				end
	
				if oldequip then
					restorefunction(jb.GunUtils.getShouldAddEquipTime)
					oldequip = nil
				end
	
				if olddecrement then
					restorefunction(jb.GunController.DecrementAmmo)
					olddecrement = nil
				end
	
				if oldreload then
					restorefunction(jb.GunController._reloadBroadcast)
					oldreload = nil
				end
	
				for config, data in olddata do
					for i, v in data do
						config[i] = v
					end
				end
	
				shootAndReload = false
				table.clear(olddata)
			end
		end,
		Tooltip = 'Apply various modifications to enhance any firearm'
	})
	Recoil = GunModifications:CreateToggle({
		Name = 'No Recoil',
		Function = ApplyMods
	})
	Spread = GunModifications:CreateToggle({
		Name = 'No Spread',
		Function = ApplyMods
	})
	EquipTime = GunModifications:CreateToggle({
		Name = 'No Equip Time',
		Function = function()
			if GunModifications.Enabled then
				GunModifications:Toggle()
				GunModifications:Toggle()
			end
		end
	})
	Automatic = GunModifications:CreateToggle({
		Name = 'Full Automatic',
		Function = ApplyMods
	})
	VehicleWallbang = GunModifications:CreateToggle({
		Name = 'Vehicle Wallbang',
		Function = ApplyMods,
		Tooltip = 'Allow you to shoot through vehicles.'
	})
	Headshot = GunModifications:CreateToggle({
		Name = 'Always Headshot',
		Function = function()
			if GunModifications.Enabled then
				GunModifications:Toggle()
				GunModifications:Toggle()
			end
		end,
		Tooltip = 'Force headshot damage when hitting any body part with NPC\'s'
	})
	FireRate = GunModifications:CreateToggle({
		Name = 'Fire Rate',
		Function = function(callback)
			DoubleTap.Object.Visible = callback
			if GunModifications.Enabled then
				GunModifications:Toggle()
				GunModifications:Toggle()
			end
		end,
		Tooltip = 'Decrease fire cooldown on shotgun & plasma pistol.'
	})
	DoubleTap = GunModifications:CreateToggle({
		Name = 'Double Tap',
		Tooltip = 'Change Fire Rate into a two shot burst fire.',
		Visible = false,
		Darker = true
	})
	Drop = GunModifications:CreateToggle({
		Name = 'Drop Reload',
		Function = function(callback)
			if GunModifications.Enabled then
				GunModifications:Toggle()
				GunModifications:Toggle()
			end
		end,
		Tooltip = 'Automatically drop the weapon after running out of bullets, use AutoPickup with this.'
	})
	AutoSwitch = GunModifications:CreateToggle({
		Name = 'Auto Switch',
		Function = function(callback)
			if GunModifications.Enabled then
				GunModifications:Toggle()
				GunModifications:Toggle()
			end
		end,
		Tooltip = 'Automatically switch to another weapon after running out of bullets.'
	})
	Hitscan = GunModifications:CreateToggle({
		Name = 'Hitscan Bullets',
		Function = function()
			if GunModifications.Enabled then
				GunModifications:Toggle()
				GunModifications:Toggle()
			end
		end,
		Tooltip = 'Instantly teleport bullets along the destination trajectory'
	})
end)

run(function()
	local modified = {}
	local overlapCheck = OverlapParams.new()
	local whitelist = {
		BarbedWire = true,
		BarbedWireClient = true,
		Part = true,
		Lavatouch = true,
		Light = true,
		Touch = true
	}
	
	LazerGodmode = vape.Categories.Blatant:CreateModule({
		Name = 'LazerGodmode',
		Function = function(callback)
			if callback then
				LazerGodmode:Clean(runService.PreSimulation:Connect(function()
					if entitylib.isAlive then
						overlapCheck.FilterDescendantsInstances = {gameCamera, lplr.Character}
	
						local parts = workspace:GetPartBoundsInRadius(entitylib.character.RootPart.Position, 10, overlapCheck)
						for _, part in parts do
							if whitelist[part.Name] then
								if part.Name == 'Touch' and part.Parent.Name == 'ExitDoor' then
									continue
								end
	
								modified[part] = true
								part.CanTouch = false
							end
						end
	
						for part in modified do
							if not table.find(parts, part) then
								modified[part] = nil
								part.CanTouch = true
							end
						end
					end
				end))
			else
				for inst in modified do
					inst.CanTouch = true
				end
	
				table.clear(modified)
			end
	
			debug.setconstant(jb.Turret.Update, 33, callback and '_Target' or 'Target')
		end,
		Tooltip = 'Allow you to ignore specific damage sources'
	})
end)

run(function()
	local Mode
	local Value
	local AutoDisable
	
	LongJump = vape.Categories.Blatant:CreateModule({
		Name = 'LongJump',
		Function = function(callback)
			if callback then
				local exempt = tick() + 0.1
				LongJump:Clean(runService.PreSimulation:Connect(function(dt)
					if entitylib.isAlive then
						local hum = entitylib.character.Humanoid
						local root = entitylib.character.RootPart
						if hum.FloorMaterial ~= Enum.Material.Air then
							if exempt < tick() and AutoDisable.Enabled then
								if LongJump.Enabled then
									LongJump:Toggle()
								end
							else
								entitylib.character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
							end
						end
	
						if hum.Sit then return end
	
						local dir = hum.MoveDirection * Value.Value
						if Mode.Value == 'Velocity' then
							root.AssemblyLinearVelocity = dir + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
						elseif Mode.Value == 'Impulse' then
							local diff = (dir - root.AssemblyLinearVelocity) * Vector3.new(1, 0, 1)
							if diff.Magnitude > (dir == Vector3.zero and 10 or 2) then
								root:ApplyImpulse(diff * root.AssemblyMass)
							end
						else
							root.CFrame += dir * dt
						end
					end
				end))
			end
		end,
		ExtraText = function()
			return Mode.Value
		end,
		Tooltip = 'Lets you jump farther'
	})
	Mode = LongJump:CreateDropdown({
		Name = 'Mode',
		List = {'Velocity', 'Impulse', 'CFrame'},
		Tooltip = 'Velocity - Uses smooth physics based movement\nImpulse - Same as velocity while using forces instead\nCFrame - Directly adjusts the position of the root'
	})
	Value = LongJump:CreateSlider({
		Name = 'Speed',
		Min = 1,
		Max = 150,
		Default = 50,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	AutoDisable = LongJump:CreateToggle({
		Name = 'Auto Disable',
		Default = true
	})
end)

run(function()
	vape.Categories.Blatant:CreateModule({
		Name = 'NoFall',
		Function = function(callback)
			debug.setconstant(debug.getupvalue(jb.FallingController.Init, 20), 9, callback and 'Archivable' or 'Sit')
		end,
		Tooltip = 'Disables ragdoll handling and fall damage'
	})
end)

run(function()
	local NoSlowdown
	local Toggles = {}
	
	NoSlowdown = vape.Categories.Blatant:CreateModule({
		Name = 'NoSlowdown',
		Function = function(callback)
			debug.setconstant(jb.WalkSpeedFun, 5, callback and Toggles.Damage.Enabled and 'MaxHealth' or 'Health')
			debug.setconstant(jb.WalkSpeedFun, 16, callback and Toggles.Cuffed.Enabled and '_Cuffed' or 'Cuffed')
			debug.setconstant(jb.WalkSpeedFun, 17, callback and Toggles.SWAT.Enabled and '_ShieldSWAT' or 'ShieldSWAT')
			debug.setconstant(jb.WalkSpeedFun, 20, callback and Toggles.Crawling.Enabled and 1 or 0.4)
			debug.setconstant(jb.WalkSpeedFun, 35, callback and Toggles.Spotlight.Enabled and '_IsLocalInSpotlight' or 'IsLocalInSpotlight')
			debug.setconstant(jb.WalkSpeedFun, 36, callback and Toggles.FloorCircle.Enabled and '_IsInFloorCircle' or 'IsInFloorCircle')
			debug.setconstant(jb.WalkSpeedFun, 37, callback and Toggles.Spotlight.Enabled and '_IsInTrackingSpotlight' or 'IsInTrackingSpotlight')
		end,
		Tooltip = 'Prevents slowing down from various sources.'
	})
	
	for _, toggle in {'Damage', 'Crawling', 'Cuffed', 'SWAT', 'FloorCircle', 'Spotlight'} do
		Toggles[toggle] = NoSlowdown:CreateToggle({
			Name = toggle,
			Function = function(callback)
				if NoSlowdown.Enabled then
					NoSlowdown:Toggle()
					NoSlowdown:Toggle()
				end
			end
		})
	end
end)

run(function()
	local NPCGodmode
	local old
	
	NPCGodmode = vape.Categories.Blatant:CreateModule({
		Name = 'NPCGodmode',
		Function = function(callback)
			if callback then
				old = hookfunction(jb.GunController.Shoot, function(...)
					local self = ...
					if self.SimulateLocal then
						return true
					end
	
					return old(...)
				end)
			else
				if old then
					restorefunction(jb.GunController.Shoot)
					old = nil
				end
			end
		end,
		Tooltip = 'Prevent NPC bullets from hitting you.'
	})
end)

run(function()
	local PunchModifications
	local AutoPunch
	local NoCooldown
	local old
	
	PunchModifications = vape.Categories.Blatant:CreateModule({
		Name = 'PunchModifications',
		Function = function(callback)
			if callback then
				local punch
				for _, obj in jb.ActionButtonService.active do
					if obj.name == 'punch' then
						punch = obj
						break
					end
				end
	
				if punch then
					if NoCooldown.Enabled then
						old = debug.getupvalue(punch.onPressed, 1).attemptPunch
						debug.setconstant(old, 3, 0.1)
					end
	
					repeat
						if AutoPunch.Enabled and punch._pressed then
							task.spawn(punch.onPressed)
						end
	
						task.wait(0.05)
					until not PunchModifications.Enabled
				end
			else
				if old then
					debug.setconstant(old, 3, 0.5)
					old = nil
				end
			end
		end,
		Tooltip = 'Modify certain behavior related to punching.'
	})
	AutoPunch = PunchModifications:CreateToggle({
		Name = 'Automatic',
		Tooltip = 'Automatically punch while the punch action is pressed.',
		Default = true
	})
	NoCooldown = PunchModifications:CreateToggle({
		Name = 'No Cooldown',
		Function = function()
			if PunchModifications.Enabled then
				PunchModifications:Toggle()
				PunchModifications:Toggle()
			end
		end,
		Tooltip = 'Lower the punch cooldown to 0.1s (less = server ratelimit)'
	})
end)

run(function()
	local SeamPhase
	local points = {
		{
			Vector3.new(-1208.021, 18.796, -1595.630),
			Vector3.new(-1208.003, 18.796, -1592.630)
		},
		{
			Vector3.new(-1263.262, 18.896, -1556.307),
			Vector3.new(-1263.258, 18.896, -1553.307)
		},
		{
			Vector3.new(-1142.356, 39.250, -1568.164),
			Vector3.new(-1145.356, 39.250, -1568.208)
		},
		{
			Vector3.new(749.330, 45.053, 1107.515),
			Vector3.new(746.543, 45.053, 1108.625)
		},
		{
			Vector3.new(730.259, 45.053, 1096.152),
			Vector3.new(729.109, 45.053, 1093.381)
		},
		{
			Vector3.new(96.698, 18.662, 897.260),
			Vector3.new(93.751, 18.662, 897.820)
		},
		{
			Vector3.new(48.370, 18.634, 833.019),
			Vector3.new(49.359, 18.634, 839.949)
		},
		{
			Vector3.new(1094.184, 105.816, 1276.960),
			Vector3.new(1096.565, 105.816, 1278.786)
		},
		{
			Vector3.new(1176.242, 102.257, 1218.632),
			Vector3.new(1174.428, 102.257, 1221.021)
		},
		{
			Vector3.new(1553.308, 37.261, -2078.075),
			Vector3.new(1559.211, 37.261, -2076.998)
		},
		{
			Vector3.new(1592.994, 37.286, -2065.086),
			Vector3.new(1598.894, 37.286, -2063.995)
		},
		{
			Vector3.new(1739.326, 24.788, -2881.031),
			Vector3.new(1739.762, 24.788, -2891.022)
		},
		{
			Vector3.new(-1327.154, 17.796, -1550.377),
			Vector3.new(-1327.098, 17.796, -1556.376)
		},
		{
			Vector3.new(-1290.084, 17.796, -1550.116),
			Vector3.new(-1290.336, 17.796, -1556.110)
		},
		{
			Vector3.new(-1141.052, 15.814, -1623.607),
			Vector3.new(-1137.052, 15.814, -1623.583)
		},
		{
			Vector3.new(-1434.407, 15.929, -1601.195),
			Vector3.new(-1434.333, 15.929, -1597.196)
		},
		{
			Vector3.new(-1459.122, 15.919, -1635.539),
			Vector3.new(-1462.027, 15.919, -1638.288)
		},
		{
			Vector3.new(1748.897, 23.896, -4006.368),
			Vector3.new(1751.896, 23.896, -4006.417)
		},
		{
			Vector3.new(-1043.613, 17.799, -1512.907),
			Vector3.new(-1043.510, 17.799, -1517.906)
		},
		{
			Vector3.new(-1028.592, 18.849, -1485.016),
			Vector3.new(-1023.094, 18.849, -1484.873)
		},
		{
			Vector3.new(-1084.698, 18.849, -1447.521),
			Vector3.new(-1084.713, 18.849, -1442.021)
		},
		{
			Vector3.new(-1315.724, 164.699, -4142.830),
			Vector3.new(-1317.063, 164.699, -4139.061)
		}
	}
	
	local function modifyCF(cf, pos)
		return CFrame.new(pos.X, pos.Y, pos.Z, select(4, cf:GetComponents()))
	end
	
	SeamPhase = vape.Categories.Blatant:CreateModule({
		Name = 'SeamPhase',
		Function = function(callback)
			if callback then
				local connection
				local model = Instance.new('Model')
				model.Parent = workspace
				local highlight = Instance.new('Highlight')
				highlight.Adornee = model
				highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				highlight.FillTransparency = 0.3
				highlight.OutlineTransparency = 1
				highlight.Parent = model
				SeamPhase:Clean(model)
	
				for _, data in points do
					local part = Instance.new('Part')
					part.Anchored = true
					part.CanCollide = false
					part.CanQuery = false
					part.Position = data[1] + (data[2] - data[1]) / 2
					part.Size = Vector3.one * 0.5
					part.Parent = model
					local prompt = Instance.new('ProximityPrompt')
					prompt.ActionText = 'Phase'
					prompt.MaxActivationDistance = 6 + (data[1] - data[2]).Magnitude
					prompt.RequiresLineOfSight = false
					prompt.Parent = part
					prompt.Triggered:Connect(function()
						if entitylib.isAlive and not connection then
							local root = entitylib.character.RootPart
							local rootPos = root.Position
							local index = (data[1] - rootPos).Magnitude < (data[2] - rootPos).Magnitude and 1 or 2
							local stamp = os.clock()
	
							connection = runService.Heartbeat:Connect(function()
								task.defer(function()
									local diff = os.clock() - stamp
									root.CFrame = modifyCF(root.CFrame, data[diff > 0.2 and (index == 1 and 2 or 1) or index])
									root.AssemblyLinearVelocity = Vector3.zero
	
									if diff > 0.4 then
										connection:Disconnect()
										connection = nil
									end
								end)
							end)
						end
					end)
	
					SeamPhase:Clean(part)
				end
			end
		end,
		Tooltip = 'Spawn prompts at certain locations that you can teleport through.'
	})
end)

run(function()
	local Speed
	local Value
	local CustomProperties
	
	Speed = vape.Categories.Blatant:CreateModule({
		Name = 'Speed',
		Function = function(callback)
			frictionTable.Speed = callback and CustomProperties.Enabled or nil
			updateVelocity()
			if callback then
				Speed:Clean(runService.PreSimulation:Connect(function(dt)
					if entitylib.isAlive and not Fly.Enabled and not LongJump.Enabled then
						local hum = entitylib.character.Humanoid
						local state = entitylib.character.Humanoid:GetState()
						if state == Enum.HumanoidStateType.Climbing then return end
						if hum.Sit then return end
	
						local root = entitylib.character.RootPart
						root.AssemblyLinearVelocity = (hum.MoveDirection * Value.Value) + Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
					end
				end))
			end
		end,
		Tooltip = 'Increases your movement with various methods.'
	})
	Value = Speed:CreateSlider({
		Name = 'Speed',
		Min = 1,
		Max = 33,
		Default = 33,
		Suffix = function(val)
			return val == 1 and 'stud' or 'studs'
		end
	})
	CustomProperties = Speed:CreateToggle({
		Name = 'Custom Properties',
		Function = function()
			if Speed.Enabled then
				Speed:Toggle()
				Speed:Toggle()
			end
		end,
		Default = true
	})
end)

run(function()
	local VehicleModifications
	local InstantDirection
	local BoatAnywhere
	local ModifySpeed
	local Value
	local BoatValue
	local Boat
	local old, oldboat, oldboatc
	
	VehicleModifications = vape.Categories.Blatant:CreateModule({
		Name = 'VehicleModifications',
		Function = function(callback)
			if callback then
				if InstantDirection.Enabled then
					VehicleModifications:Clean(runService.PreSimulation:Connect(function()
						if entitylib.isAlive then
							local hum = entitylib.character.Humanoid
							local moveDir = hum.MoveDirection
	
							if hum.Sit and moveDir.Magnitude > 0 then
								local packet = jb.VehicleController.GetLocalVehiclePacket()
	
								if packet and not packet.Passenger then
									local horizontal = packet.Seat.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
									local speed = math.max(horizontal.Magnitude, 1)
									if (gameCamera.CFrame.LookVector * Vector3.new(1, 0, 1)):Angle(moveDir) > math.rad(140) then
										speed = math.min(speed, 80)
									end
	
									packet.Seat.CFrame = CFrame.lookAlong(packet.Seat.Position, Vector3.new(moveDir.X, math.clamp(packet.Seat.CFrame.LookVector.Y, -0.1, 0.5), moveDir.Z))
									packet.Seat.AssemblyLinearVelocity = (moveDir * speed) + Vector3.new(0, packet.Seat.AssemblyLinearVelocity.Y, 0)
								end
							end
						end
					end))
				end
	
				if BoatAnywhere.Enabled then
					debug.setconstant(jb.Boat.UpdatePhysics, 10, 'Name')
					debug.setconstant(debug.getupvalue(debug.getupvalue(jb.JetSki.MountPlayer, 3), 7), 16, 'Name')
					oldboatc = true
				end
	
				if ModifySpeed.Enabled then
					old = hookfunction(jb.AlexChassis.Update, function(...)
						local self = ...
						self.GarageEngineSpeed = Value.Value
						return old(...)
					end)
	
					if Boat.Enabled then
						oldboat = hookfunction(jb.Boat.UpdatePhysics, function(...)
							local self = ...
							self.SpringAccelp *= math.max(BoatValue.Value / 10, 1)
							return oldboat(...)
						end)
					end
				end
			else
				if old then
					restorefunction(jb.AlexChassis.Update)
					old = nil
				end
	
				if oldboat then
					restorefunction(jb.Boat.UpdatePhysics)
					oldboat = nil
				end
	
				if oldboatc then
					debug.setconstant(jb.Boat.UpdatePhysics, 10, 'TouchingSurface')
					debug.setconstant(debug.getupvalue(debug.getupvalue(jb.JetSki.MountPlayer, 3), 7), 16, 'TouchingSurface')
					oldboatc = nil
				end
			end
		end,
		Tooltip = 'Apply various driving enhancements.'
	})
	InstantDirection = VehicleModifications:CreateToggle({
		Name = 'Instant Direction',
		Function = function(callback)
			if VehicleModifications.Enabled then
				VehicleModifications:Toggle()
				VehicleModifications:Toggle()
			end
		end,
		Tooltip = 'Allow you to instantly turn towards the camera with vehicles.'
	})
	BoatAnywhere = VehicleModifications:CreateToggle({
		Name = 'Onground Boat',
		Function = function(callback)
			if VehicleModifications.Enabled then
				VehicleModifications:Toggle()
				VehicleModifications:Toggle()
			end
		end,
		Tooltip = 'Allow you to drive the boat / jetski on anything.'
	})
	ModifySpeed = VehicleModifications:CreateToggle({
		Name = 'Modify Speed',
		Function = function(callback)
			if VehicleModifications.Enabled then
				VehicleModifications:Toggle()
				VehicleModifications:Toggle()
			end
	
			Value.Object.Visible = callback
			Boat.Object.Visible = callback
			BoatValue.Object.Visible = callback and Boat.Enabled
		end,
		Tooltip = 'Adjust the local engine level of the vehicle.'
	})
	Value = VehicleModifications:CreateSlider({
		Name = 'Speed',
		Min = 0,
		Max = 20,
		Default = 20,
		Visible = false,
		Darker = true
	})
	Boat = VehicleModifications:CreateToggle({
		Name = 'Modify Boats',
		Default = true,
		Function = function(callback)
			if VehicleModifications.Enabled then
				VehicleModifications:Toggle()
				VehicleModifications:Toggle()
			end
	
			if BoatValue then
				BoatValue.Object.Visible = callback and ModifySpeed.Enabled
			end
		end,
		Tooltip = 'Allow you to adjust the speed of boats',
		Visible = false,
		Darker = true
	})
	BoatValue = VehicleModifications:CreateSlider({
		Name = 'Boat Speed',
		Min = 0,
		Max = 18,
		Default = 18,
		Visible = false,
		Darker = true,
		Visible = false
	})
end)

run(function()
	local DropESP
	local FontOption
	local List
	local Color
	local Scale
	local Background
	local Stroke
	local Reference = {}
	DropFolder = Instance.new('Folder')
	DropFolder.Parent = vape.holder
	
	local function Added(obj)
		local tagSize = getfontbounds('Drop', 14 * Scale.Value, FontOption.Value, Vector2.new(100000, 100000))
		local billboard = Instance.new('BillboardGui')
		billboard.AlwaysOnTop = true
		billboard.Size = UDim2.fromOffset(tagSize.X + 8, tagSize.Y + 7)
		billboard.Adornee = obj
		billboard.Parent = DropFolder
		local tag = Instance.new('TextLabel')
		tag.BackgroundColor3 = Color3.new()
		tag.BackgroundTransparency = Background.Value
		tag.BorderSizePixel = 0
		tag.FontFace = FontOption.Value
		tag.RichText = true
		tag.Size = billboard.Size
		tag.Text = 'Drop'
		tag.TextColor3 = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
		tag.TextSize = 14 * Scale.Value
		tag.TextStrokeTransparency = Stroke.Value
		tag.Visible = true
		tag.Parent = billboard
		Reference[obj] = billboard
	end
	
	DropESP = vape.Categories.Render:CreateModule({
		Name = 'DropESP',
		Function = function(callback)
			if callback then
				DropESP:Clean(collectionService:GetInstanceAddedSignal('Briefcase'):Connect(Added))
				DropESP:Clean(collectionService:GetInstanceRemovedSignal('Briefcase'):Connect(function(obj)
					if Reference[obj] then
						Reference[obj]:Destroy()
						Reference[obj] = nil
					end
				end))
	
				for _, obj in collectionService:GetTagged('Briefcase') do
					task.spawn(Added, obj)
				end
			else
				DropFolder:ClearAllChildren()
				table.clear(Reference)
			end
		end,
		Tooltip = 'Visualize all dropped crates.'
	})
	FontOption = DropESP:CreateFont({
		Name = 'Font',
		Blacklist = 'Arial',
		Function = function()
			if DropESP.Enabled then
				DropESP:Toggle()
				DropESP:Toggle()
			end
		end,
	})
	Color = DropESP:CreateColorSlider({
		Name = 'Color',
		Function = function(hue, sat, val)
			for _, v in DropFolder:GetChildren() do
				v.TextLabel.TextColor3 = Color3.fromHSV(hue, sat, val)
			end
		end
	})
	Scale = DropESP:CreateSlider({
		Name = 'Scale',
		Function = function()
			if DropESP.Enabled then
				DropESP:Toggle()
				DropESP:Toggle()
			end
		end,
		Default = 1,
		Min = 0.1,
		Max = 1.5,
		Decimal = 10
	})
	Background = DropESP:CreateSlider({
		Name = 'Transparency',
		Function = function()
			if DropESP.Enabled then
				DropESP:Toggle()
				DropESP:Toggle()
			end
		end,
		Default = 0.5,
		Min = 0,
		Max = 1,
		Decimal = 10
	})
	Stroke = DropESP:CreateSlider({
		Name = 'Stroke Transparency',
		Function = function()
			if DropESP.Enabled then
				DropESP:Toggle()
				DropESP:Toggle()
			end
		end,
		Default = 1,
		Min = 0,
		Max = 1,
		Decimal = 10
	})
end)

run(function()
	local RobberyStatus
	local FontOption
	local TextSize
	local BorderColor
	local infoholder
	local infolabel
	local infostroke
	local STATUS = {
		'<font color="#55ff55">Open</font>',
		'<font color="#ffff55">Robbing</font>',
		'<font color="#ff5555">Closed</font>'
	}
	
	local function removeTags(str)
		str = str:gsub('<br%s*/>', '\n')
		return (str:gsub('<[^<>]->', ''))
	end
	
	local function updateLabel()
		local robberies = {{}, {}, {}}
		local stuff = {}
		for index, name in jb.RobberyConsts.PRETTY_NAME do
			local state = replicatedStorage.RobberyState:FindFirstChild(index)
			if state and state.Value ~= 3 and robberies[state.Value] then
				table.insert(robberies[state.Value], name..': '..(STATUS[state.Value] or 'Unknown'))
			end
		end
	
		for _, robbery in robberies do
			table.sort(robbery, function(a, b)
				return a < b
			end)
		end
	
		for i = #robberies, 1, -1 do
			table.move(robberies[i], 1, #robberies[i], #stuff + 1, stuff)
		end
	
		infolabel.Text = table.concat(stuff, '\n')
		infolabel.FontFace = FontOption.Value
		infolabel.TextSize = TextSize.Value
		local size = getfontbounds(removeTags(infolabel.Text), infolabel.TextSize, infolabel.FontFace)
		infoholder.Size = UDim2.fromOffset(size.X + 16, size.Y + 16)
	end
	
	RobberyStatus = vape:CreateOverlay({
		Name = 'Robbery Status',
		Icon = getvapeasset('InhalerV4/assets/new/textgui.png'),
		Size = UDim2.fromOffset(16, 12),
		Position = UDim2.fromOffset(12, 14),
		Function = function(callback)
			if callback then
				for _, entry in replicatedStorage.RobberyState:GetChildren() do
					RobberyStatus:Clean(entry:GetPropertyChangedSignal('Value'):Connect(updateLabel))
				end
	
				updateLabel()
			end
		end
	})
	FontOption = RobberyStatus:CreateFont({
		Name = 'Font',
		Blacklist = 'Arial'
	})
	RobberyStatus:CreateColorSlider({
		Name = 'Background Color',
		DefaultValue = 0,
		DefaultOpacity = 0.5,
		Function = function(hue, sat, val, opacity)
			infoholder.BackgroundColor3 = Color3.fromHSV(hue, sat, val)
			infoholder.BackgroundTransparency = 1 - opacity
		end
	})
	BorderColor = RobberyStatus:CreateColorSlider({
		Name = 'Border Color',
		Function = function(hue, sat, val, opacity)
			infostroke.Color = Color3.fromHSV(hue, sat, val)
			infostroke.Transparency = 1 - opacity
		end,
		Darker = true,
		Visible = false
	})
	TextSize = RobberyStatus:CreateSlider({
		Name = 'Text Size',
		Min = 1,
		Max = 30,
		Default = 16
	})
	RobberyStatus:CreateToggle({
		Name = 'Border',
		Function = function(callback)
			infostroke.Enabled = callback
			BorderColor.Object.Visible = callback
		end
	})
	infoholder = Instance.new('Frame')
	infoholder.BackgroundColor3 = Color3.new()
	infoholder.BackgroundTransparency = 0.5
	infoholder.Parent = RobberyStatus.Children
	vape:Clean(RobberyStatus.Children:GetPropertyChangedSignal('AbsolutePosition'):Connect(function()
		if vape.ThreadFix then
			setthreadidentity(8)
		end
		local newside = RobberyStatus.Children.AbsolutePosition.X > (vape.gui.AbsoluteSize.X / 2)
		infoholder.Position = UDim2.fromScale(newside and 1 or 0, 0)
		infoholder.AnchorPoint = Vector2.new(newside and 1 or 0, 0)
	end))
	local infocorner = Instance.new('UICorner')
	infocorner.CornerRadius = UDim.new(0, 5)
	infocorner.Parent = infoholder
	infolabel = Instance.new('TextLabel')
	infolabel.BackgroundTransparency = 1
	infolabel.Font = Enum.Font.Arial
	infolabel.Position = UDim2.fromOffset(8, 8)
	infolabel.RichText = true
	infolabel.Size = UDim2.new(1, -16, 1, -16)
	infolabel.TextXAlignment = Enum.TextXAlignment.Left
	infolabel.TextYAlignment = Enum.TextYAlignment.Top
	infolabel.TextSize = 16
	infolabel.TextColor3 = Color3.new(1, 1, 1)
	infolabel.TextStrokeColor3 = Color3.new()
	infolabel.TextStrokeTransparency = 0.8
	infolabel.Parent = infoholder
	infostroke = Instance.new('UIStroke')
	infostroke.Enabled = false
	infostroke.Color = Color3.fromHSV(0.44, 1, 1)
	infostroke.Parent = infoholder
	addBlur(infoholder)
end)

run(function()
	local ActionModifications
	local Instant
	local NoMash
	local NoWall
	local old, oldindex
	local await, awaitmash
	local blacklist = {
		['Break In'] = true,
		['Place TNT'] = true
	}
	
	ActionModifications = vape.Categories.Utility:CreateModule({
		Name = 'ActionModifications',
		Function = function(callback)
			if callback then
				if Instant.Enabled or NoMash.Enabled then
					old = hookfunction(jb.CircleAction.Press, function(...)
						local action = jb.CircleAction.Spec
						if action then
							if Instant.Enabled and action.Timed and not (action.ReleaseCallback or action.ShouldArrest or action.ShouldBreakout or action.ShouldHotwire or blacklist[action.Name] or await) then
								action.Timed = false
								await = task.defer(function()
									action.Timed = true
									await = nil
								end)
							end
	
							if NoMash.Enabled and action.Mash and not awaitmash then
								action.Mash = false
								awaitmash = task.defer(function()
									action.Mash = true
									awaitmash = nil
								end)
							end
						end
	
						return old(...)
					end)
				end
	
				if NoWall.Enabled then
					oldindex = debug.getupvalue(jb.UI.CircleAction.UpdateLogic, 1)
					debug.setconstant(oldindex, 54, 'Part')
				end
			else
				if old then
					restorefunction(jb.CircleAction.Press)
					old = nil
				end
	
				if oldindex then
					debug.setconstant(oldindex, 54, 'NoRay')
					oldindex = nil
				end
			end
		end,
		Tooltip = 'Allows you to modify certain properties of actions.'
	})
	Instant = ActionModifications:CreateToggle({
		Name = 'Instant',
		Function = function()
			if ActionModifications.Enabled then
				ActionModifications:Toggle()
				ActionModifications:Toggle()
			end
		end,
		Tooltip = 'Allows you to instantly complete certain circle actions.',
		Default = true
	})
	NoMash = ActionModifications:CreateToggle({
		Name = 'No Mash',
		Function = function()
			if ActionModifications.Enabled then
				ActionModifications:Toggle()
				ActionModifications:Toggle()
			end
		end,
		Tooltip = 'Allows you to instantly complete mash based circle actions.',
		Default = true
	})
	NoWall = ActionModifications:CreateToggle({
		Name = 'No wallcheck',
		Function = function()
			if ActionModifications.Enabled then
				ActionModifications:Toggle()
				ActionModifications:Toggle()
			end
		end,
		Tooltip = 'Allows you to interact with all circle actions through walls.',
		Default = true
	})
end)

run(function()
	local AutoEvict
	local Whitelist
	
	AutoEvict = vape.Categories.Utility:CreateModule({
		Name = 'AutoEvict',
		Function = function(callback)
			if callback then
				repeat
					local packet = jb.VehicleController.GetLocalVehiclePacket()
					if packet and packet.Model then
						for _, part in packet.Model:GetChildren() do
							if part.Name == 'Passenger' then
								local pname = part:FindFirstChild('PlayerName')
	
								if pname.Value ~= '' and not table.find(Whitelist.ListEnabled, pname.Value) then
									jb.VehicleController.attemptPassengerEject(pname.Value)
								end
							end
						end
					end
	
					task.wait(0.2)
				until not AutoEvict.Enabled
			end
		end,
		Tooltip = 'Automatically eject non-whitelisted players out of your vehicle.'
	})
	Whitelist = AutoEvict:CreateTextList({
		Name = 'Whitelist',
		Player = true
	})
end)

run(function()
	local AutoLock
	
	AutoLock = vape.Categories.Utility:CreateModule({
		Name = 'AutoLock',
		Function = function(callback)
			if callback then
				repeat
					local packet = jb.VehicleController.GetLocalVehiclePacket()
					if packet and packet.Model and packet.Model:GetAttribute('Locked') ~= true then
						jb.VehicleController.toggleLocalLocked()
					end
	
					task.wait(0.2)
				until not AutoLock.Enabled
			end
		end,
		Tooltip = 'Automatically lock your vehicle.'
	})
end)

run(function()
	local AutoSolve
	local CasinoKeypad
	local CasinoVault
	local PowerplantFlow
	local DealerPuzzle
	local MuseumPuzzle
	local directions = {{1, 0}, {-1, 0}, {0, 1}, {0, -1}}
	local old, oldclose
	local state
	local solvethread
	local bars = {}
	local spinners = {}
	local pieces = {}
	local piecePattern = {
		['2'] = Vector3.new(0, -38, 0),
		['3'] = Vector3.new(0, -38, 0),
		['10'] = Vector3.new(0, -38, 180),
		['11'] = Vector3.new(0, -38, 180),
		['12'] = Vector3.new(0, -38, 0),
		['13'] = Vector3.new(0, -38, 90),
		['14'] = Vector3.new(0, -38, 0),
		['19'] = Vector3.new(0, -38, 180),
		['20'] = Vector3.new(0, -38, -89.999)
	}
	
	local function addVaultPuzzle(door)
		local light = door:WaitForChild('InnerModel', 10):WaitForChild('LightPtr', 10).Value
		local base = door:WaitForChild('Part', 10)
	
		if light and base and AutoSolve.Enabled then
			AutoSolve:Clean(light:GetPropertyChangedSignal('Color'):Connect(function()
				local spec = jb.UI.CircleAction.Spec
				if light.Color ~= Color3.new(1, 0, 0) and spec and spec.Part == base then
					task.spawn(jb.UI.CircleAction.Press)
					task.spawn(jb.UI.CircleAction.Release)
				end
			end))
		end
	end
	
	local function addDealership(dealer)
		local puzzle = dealer:WaitForChild('GaugePuzzle', 10)
	
		if puzzle and AutoSolve.Enabled then
			bars = {}
			for _, child in puzzle.Bars:GetChildren() do
				if child:IsA('Model') and tonumber(child.Name) then
					table.insert(bars, child)
				end
			end
		end
	end
	
	local function addMuseum(museum)
		if museum and museum.Name == 'Museum' then
			spinners = museum.Puzzle1.Spinners:GetChildren()
			pieces = museum.Puzzle2.Pieces:GetChildren()
		end
	end
	
	local function deepClone(original)
		local clone = table.clone(original)
		for key, val in original do
			if type(val) == 'table' then
				clone[key] = deepClone(val)
			end
		end
	
		return clone
	end
	
	local function solveCasinoKeypad()
		for _, holder in workspace.Casino.RobberyDoor.Codes:GetChildren() do
			local label = holder:FindFirstChildWhichIsA('TextLabel', true)
			if label and label.Text ~= '' then
				for _, primary in holder:GetChildren() do
					local sortList = {}
					for _, comp in holder:GetChildren() do
						local diff = primary.CFrame:ToObjectSpace(comp.CFrame).Position.X
	
						if diff > 0 then
							table.clear(sortList)
							break
						else
							table.insert(sortList, {comp, diff})
						end
					end
	
					table.sort(sortList, function(a, b)
						return a[2] > b[2]
					end)
	
					if #sortList > 0 then
						for _, code in sortList do
							local button = code[1]:FindFirstChildWhichIsA('TextLabel', true)
							button = button and lplr.PlayerGui.AppUI.CasinoKeypad.Buttons:FindFirstChild(button.Text == '0' and '11' or button.Text) or nil
	
							if button then
								firesignal(button.Activated)
							end
						end
	
						if #sortList == 4 then
							firesignal(lplr.PlayerGui.AppUI.CasinoKeypad.Buttons['12'].Activated)
						end
					end
				end
	
				break
			end
		end
	end
	
	local function solvePuzzleFlow(grid)
		local rows = #grid
		local columns = #grid[1]
		local endpoints = {}
	
		for row = 1, rows do
			for column = 1, columns do
				local color = grid[row][column]
				if color >= 0 then
					endpoints[color] = endpoints[color] or {}
					table.insert(endpoints[color], {row, column})
				end
			end
		end
	
		local colors = {}
		for color, cells in endpoints do
			if #cells ~= 2 then
				return nil
			end
	
			table.insert(colors, color)
		end
	
		local function walk(index, row, column)
			if index > #colors then
				return true
			end
	
			local color = colors[index]
			local start = endpoints[color][1]
			local finish = endpoints[color][2]
			row = row or start[1]
			column = column or start[2]
	
			if row == finish[1] and column == finish[2] then
				return walk(index + 1)
			end
	
			for _, direction in directions do
				local nextRow, nextColumn = row + direction[1], column + direction[2]
				if nextRow < 1 or nextRow > rows or nextColumn < 1 or nextColumn > columns then
					continue
				end
	
				if nextRow == finish[1] and nextColumn == finish[2] then
					if walk(index + 1) then
						return true
					end
	
					continue
				end
	
				if grid[nextRow][nextColumn] ~= -1 then
					continue
				end
	
				grid[nextRow][nextColumn] = color
				if walk(index, nextRow, nextColumn) then
					return true
				end
	
				grid[nextRow][nextColumn] = -1
			end
	
			return false
		end
	
		if walk(1) then
			return grid
		end
	end
	
	local function doPuzzleFlow(solved, grid, state)
		if solvethread then
			task.cancel(solvethread)
			solvethread = nil
		end
	
		solvethread = task.spawn(function()
			notif('AutoSolve', 'Solving flow puzzle...', 5)
			local path = {}
	
			for row = 1, #grid do
				for column = 1, #grid[1] do
					local color = grid[row][column]
	
					if color >= 0 and not table.find(path, color) then
						local curRow, curCol = row, column
						local visited = {}
						table.insert(path, color)
	
						for i = 1, 50 do
							local nextStep = false
							visited[curRow..'|'..curCol] = true
	
							for _, direction in directions do
								local nextRow = curRow + direction[1]
								local nextColumn = curCol + direction[2]
	
								if solved[nextRow] and solved[nextRow][nextColumn] == color and not visited[nextRow..'|'..nextColumn] then
									nextStep = true
									grid[nextRow][nextColumn] = color
									curRow = nextRow
									curCol = nextColumn
									task.spawn(state.Draw, state)
									task.wait(0.08)
									break
								end
							end
	
							if not nextStep then
								if i > 2 then
									task.spawn(pcall, state.OnConnection)
								end
	
								break
							end
						end
					end
				end
			end
	
			solvethread = nil
		end)
	end
	
	local function awaitChange(obj)
		local bind = Instance.new('BindableEvent')
		local connection = obj:GetPropertyChangedSignal('Orientation'):Once(function()
			bind:Fire()
		end)
	
		task.delay(0.5, bind.Fire, bind)
		bind.Event:Wait()
		connection:Disconnect()
		bind:Destroy()
		return 0
	end
	
	AutoSolve = vape.Categories.Utility:CreateModule({
		Name = 'AutoSolve',
		Function = function(callback)
			if callback then
				if CasinoKeypad.Enabled then
					AutoSolve:Clean(lplr.PlayerGui.AppUI.ChildAdded:Connect(function(obj)
						if obj.Name == 'CasinoKeypad' then
							task.defer(solveCasinoKeypad)
						end
					end))
	
					if lplr.PlayerGui.AppUI:FindFirstChild('CasinoKeypad') then
						task.spawn(solveCasinoKeypad)
					end
				end
	
				if CasinoVault.Enabled then
					AutoSolve:Clean(collectionService:GetInstanceAddedSignal('VaultDoorPuzzle'):Connect(addVaultPuzzle))
					for _, obj in collectionService:GetTagged('VaultDoorPuzzle') do
						task.spawn(addVaultPuzzle, obj)
					end
				end
	
				if DealerPuzzle.Enabled then
					AutoSolve:Clean(collectionService:GetInstanceAddedSignal('DealershipRobbery'):Connect(addDealership))
					for _, obj in collectionService:GetTagged('DealershipRobbery') do
						task.spawn(addDealership, obj)
					end
	
					AutoSolve:Clean(task.spawn(function()
						repeat
							local spec = jb.UI.CircleAction.Spec
							if spec and table.find(bars, spec.ValidRoot) then
								local root = spec.ValidRoot
	
								if spec.Holding then
									local diff = root.Lock.CFrame:ToObjectSpace(root.Meter.CFrame + root.Meter.Size / 2).Y
									if diff >= 0 then
										task.spawn(jb.UI.CircleAction.Release)
									end
								else
									task.spawn(jb.UI.CircleAction.Press)
								end
							end
	
							task.wait(0.05)
						until false
					end))
				end
	
				if MuseumPuzzle.Enabled then
					AutoSolve:Clean(workspace.ChildAdded:Connect(addMuseum))
					task.spawn(addMuseum, workspace:FindFirstChild('Museum'))
	
					AutoSolve:Clean(task.spawn(function()
						repeat
							local waitDelay = 0.1
							if entitylib.isAlive then
								local localPos = entitylib.character.RootPart.Position
								for _, spinner in spinners do
									if (spinner.Position - localPos).Magnitude < 16 and spinner.CFrame.UpVector.Y < 0.99 then
										fireclickdetector(spinner:FindFirstChildWhichIsA('ClickDetector'))
										waitDelay = awaitChange(spinner)
										break
									end
								end
	
								for _, piece in pieces do
									if (piece.Position - localPos).Magnitude < 16 and piecePattern[piece.Name] and (piecePattern[piece.Name] - piece.Orientation).Magnitude > 1 then
										fireclickdetector(piece:FindFirstChildWhichIsA('ClickDetector'))
										waitDelay = awaitChange(piece)
										break
									end
								end
							end
	
							task.wait(waitDelay)
						until false
					end))
				end
	
				if PowerplantFlow.Enabled then
					state = debug.getupvalue(jb.PuzzleFlow.Init, 3)
	
					if type(state) == 'table' and rawget(state, 'SetGrid') then
						old = hookfunction(state.SetGrid, function(...)
							task.defer(function()
								local clone = deepClone(state.Grid)
								if solvePuzzleFlow(clone) then
									doPuzzleFlow(clone, state.Grid, state)
								end
							end)
	
							return old(...)
						end)
	
						oldclose = hookfunction(state.Hide, function(...)
							if solvethread then
								task.cancel(solvethread)
								solvethread = nil
							end
	
							return oldclose(...)
						end)
	
						if state.IsOpen then
							local clone = deepClone(state.Grid)
							if solvePuzzleFlow(clone) then
								doPuzzleFlow(clone, state.Grid, state)
							end
						end
					else
						state = nil
					end
				end
			else
				if old then
					restorefunction(state.SetGrid)
					old = nil
				end
	
				if oldclose then
					restorefunction(state.Hide)
					oldclose = nil
				end
	
				state = nil
				if solvethread then
					task.cancel(solvethread)
					solvethread = nil
				end
	
				table.clear(bars)
				table.clear(spinners)
				table.clear(pieces)
			end
		end,
		Tooltip = 'Automatically solve certain robbery actions.'
	})
	CasinoKeypad = AutoSolve:CreateToggle({
		Name = 'Casino Keypad',
		Function = function()
			if AutoSolve.Enabled then
				AutoSolve:Toggle()
				AutoSolve:Toggle()
			end
		end,
		Default = true,
		Tooltip = 'Automatically fill and enter in the correct code at the casino keypad door.'
	})
	CasinoVault = AutoSolve:CreateToggle({
		Name = 'Casino Vault',
		Function = function()
			if AutoSolve.Enabled then
				AutoSolve:Toggle()
				AutoSolve:Toggle()
			end
		end,
		Default = true,
		Tooltip = 'Automatically complete the crack minigame with casino vault doors.'
	})
	PowerplantFlow = AutoSolve:CreateToggle({
		Name = 'Powerplant Flow',
		Function = function()
			if AutoSolve.Enabled then
				AutoSolve:Toggle()
				AutoSolve:Toggle()
			end
		end,
		Default = true,
		Tooltip = 'Automatically complete the puzzle flow minigame at the powerplant and oil rig.\n(big thanks to Stonifam for the solver implementation)'
	})
	DealerPuzzle = AutoSolve:CreateToggle({
		Name = 'Dealership Puzzle',
		Function = function()
			if AutoSolve.Enabled then
				AutoSolve:Toggle()
				AutoSolve:Toggle()
			end
		end,
		Default = true,
		Tooltip = 'Automatically complete the bar minigame at the dealership.'
	})
	MuseumPuzzle = AutoSolve:CreateToggle({
		Name = 'Museum Puzzle',
		Function = function()
			if AutoSolve.Enabled then
				AutoSolve:Toggle()
				AutoSolve:Toggle()
			end
		end,
		Default = true,
		Tooltip = 'Automatically complete the rotate minigame at the museum.'
	})
end)

run(function()
	local oldnitro
	
	InfNitro = vape.Categories.Utility:CreateModule({
		Name = 'InfiniteNitro',
		Function = function(callback)
			if callback then
				oldnitro = jb.VehicleController.nitroState.Nitro
				jb.VehicleController.updateSpdBarRatio(1)
	
				repeat
					jb.VehicleController.nitroState.Nitro = 250
					task.wait(0.1)
				until not InfNitro.Enabled
			else
				jb.VehicleController.nitroState.Nitro = oldnitro
				jb.VehicleController.updateSpdBarRatio(oldnitro / 250)
			end
		end,
		Tooltip = 'Infinite boost for the local car'
	})
end)

run(function()
	local old
	local await
	
	vape.Categories.Utility:CreateModule({
		Name = 'InstantAction',
		Function = function(callback)
			if callback then
				old = hookfunction(jb.CircleAction.Press, function(...)
					local action = jb.CircleAction.Spec
					if action and action.Timed and not (action.ReleaseCallback or action.ShouldHotwire or await) then
						local old = action.Timed
	
						action.Timed = false
						await = task.defer(function()
							action.Timed = old
							await = nil
						end)
					end
	
					return old(...)
				end)
			else
				if old then
					restorefunction(jb.CircleAction.Press)
					old = nil
				end
			end
		end,
		Tooltip = 'Allows you to instantly complete ProximityPrompt actions'
	})
end)

run(function()
	local AutoHeal
	
	AutoHeal = vape.Categories.Inventory:CreateModule({
		Name = 'AutoHeal',
		Function = function(callback)
			if callback then
				repeat
					local entity = entitylib.isAlive and entitylib.character
					local donut = InvTracker.Inventories[lplr].Donut
	
					if donut and entity and entity.Humanoid.Health <= 70 then
						jb:FireServer('Donut')
					end
	
					task.wait(0.05)
				until not AutoHeal.Enabled
			end
		end,
		Tooltip = 'Automatically heal damage with consumables.'
	})
end)

run(function()
	local AutoHotbar
	local SortList = {Police = {}, Prisoner = {}}
	
	local function DoSorting()
		local collected = {}
		for _, item in InvTracker.Inventories[lplr] do
			table.insert(collected, {
				Tool = item,
				Slot = item:GetAttribute('DisplayOrder') or 0
			})
		end
	
		local list = SortList[lplr.Team == teams.Police and 'Police' or 'Prisoner']
		table.sort(collected, function(a, b)
			return (list[a.Tool.name] or 15 + a.Slot) < (list[b.Tool.name] or 15 + b.Slot)
		end)
	
		for index, item in collected do
			item.Tool:SetAttribute('DisplayOrder', index)
			table.clear(item)
		end
	
		table.clear(collected)
	end
	
	AutoHotbar = vape.Categories.Inventory:CreateModule({
		Name = 'AutoHotbar',
		Function = function(callback)
			if callback then
				AutoHotbar:Clean(vapeEvents.ItemAdded.Event:Connect(DoSorting))
				task.spawn(DoSorting)
			end
		end,
		Tooltip = 'Automatically arranges hotbar to your liking.'
	})
	
	for _, team in {'Prisoner', 'Police'} do
		AutoHotbar:CreateTextList({
			Name = team..' Pickups',
			Default = team == 'Prisoner' and {'1/AK47', '2/Shotgun', '3/Pistol'} or {'1/AK47', '2/Shotgun', '3/Pistol', '4/Taser', '5/RoadSpike'},
			Placeholder = 'priority/item',
			Function = function(list)
				table.clear(SortList[team])
	
				for _, entry in list do
					local data = entry:split('/')
					local priority = tonumber(data[1]) or 999
					SortList[team][data[2] or ''] = priority
				end
			end
		})
	end
end)

run(function()
	local AutoLoadout
	local Lists = {}
	local Regions = {}
	local PickupList = {}
	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Include
	overlapParams.MaxParts = 1
	
	local function doesPlayerOwn(item)
		local items = lplr:FindFirstChild('Items')
		return items and items:FindFirstChild(item) or false
	end
	
	AutoLoadout = vape.Categories.Inventory:CreateModule({
		Name = 'AutoLoadout',
		Function = function(callback)
			if callback then
				Regions = collectionService:GetTagged('GunShopRegion')
				overlapParams.FilterDescendantsInstances = Regions
	
				AutoLoadout:Clean(collectionService:GetInstanceAddedSignal('GunShopRegion'):Connect(function(obj)
					table.insert(Regions, obj)
					overlapParams.FilterDescendantsInstances = Regions
				end))
	
				AutoLoadout:Clean(collectionService:GetInstanceRemovedSignal('GunShopRegion'):Connect(function(obj)
					local index = table.find(Regions, obj)
					if index then
						table.remove(Regions, index)
					end
				end))
	
				repeat
					if entitylib.isAlive then
						local parts = workspace:GetPartsInPart(entitylib.character.RootPart, overlapParams)
						if #parts > 0 then
							for _, entry in PickupList[lplr.Team == teams.Police and 'Police' or 'Prisoner'].ListEnabled do
								if not InvTracker.Inventories[lplr][entry] and doesPlayerOwn(entry) then
									jb:FireServer('EquipItem', entry, nil)
								end
							end
	
							task.wait(0.2)
						end
					end
	
					task.wait(0.05)
				until not AutoLoadout.Enabled
			else
				table.clear(Regions)
			end
		end,
		Tooltip = 'Automatically equip guns when visting a gun shop.'
	})
	
	for _, team in {'Prisoner', 'Police'} do
		PickupList[team] = AutoLoadout:CreateTextList({
			Name = team,
			Default = team == 'Prisoner' and {'AK47', 'Shotgun', 'Pistol'} or {'AK47', 'Shotgun'},
			Placeholder = 'item'
		})
	end
end)

run(function()
	local BulletTracers
	local Material
	local Color
	local Lifetime
	local Fade
	local DrawingToggle
	local drawingobjs = {}
	
	BulletTracers = vape.Legit:CreateModule({
		Name = 'BulletTracers',
		Function = function(callback)
			if callback then
				TracerHook:Add('BulletTracers', function(...)
					local self, origin, dir, speed = ...
					local velocity = dir * speed * self.LifeSpan
	
					if not (self.Local and self.IgnoreLocalPlayer) then
						return
					end
	
					if vtool then
						local tip = vtool:FindFirstChild('Tip', true)
						if tip then
							velocity = CFrame.lookAt(tip.Position, origin + velocity).LookVector * velocity.Magnitude
							origin = tip.Position
						end
					end
	
					if DrawingToggle.Enabled then
						local obj = Drawing.new('Line')
						obj.Thickness = 2
						obj.Color = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
						drawingobjs[obj] = {origin, origin + velocity, os.clock()}
						task.delay(Lifetime.Value, function()
							drawingobjs[obj] = nil
							obj.Visible = false
							obj:Remove()
						end)
					else
						local obj = Instance.new('Part')
						obj.Size = Vector3.new(0.1, 0.1, velocity.Magnitude)
						obj.CFrame = CFrame.lookAt(origin + (velocity / 2), origin + velocity)
						obj.CanCollide = false
						obj.CanQuery = false
						obj.Anchored = true
						obj.Material = Enum.Material[Material.Value]
						obj.Color = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
						obj.Transparency = 1 - Color.Opacity
						obj.Parent = workspace
						if Fade.Enabled then
							local tween = tweenService:Create(obj, TweenInfo.new(Lifetime.Value), {
								Transparency = 1
							})
							tween.Completed:Connect(function()
								tween:Destroy()
							end)
							tween:Play()
						end
	
						task.delay(Lifetime.Value, obj.Destroy, obj)
					end
				end, 2)
	
				if DrawingToggle.Enabled then
					BulletTracers:Clean(runService.RenderStepped:Connect(function()
						for obj, data in drawingobjs do
							local from, vis = gameCamera:WorldToViewportPoint(data[1])
							local to, vis2 = gameCamera:WorldToViewportPoint(data[2])
							if vis and vis2 then
								obj.Visible = true
								obj.From = Vector2.new(from.X, from.Y)
								obj.To = Vector2.new(to.X, to.Y)
								if Fade.Enabled then
									obj.Transparency = Color.Opacity * (1 - math.clamp((os.clock() - data[3]) / Lifetime.Value, 0, 1))
								end
							else
								obj.Visible = false
							end
						end
					end))
				end
			else
				TracerHook:Remove('BulletTracers')
			end
		end,
		Tooltip = 'Allow you to customize bullet tracers.'
	})
	local materials = {'SmoothPlastic'}
	for _, v in Enum.Material:GetEnumItems() do
		if v.Name ~= 'SmoothPlastic' then
			table.insert(materials, v.Name)
		end
	end
	Material = BulletTracers:CreateDropdown({
		Name = 'Material',
		List = materials
	})
	Color = BulletTracers:CreateColorSlider({
		Name = 'Tracer Color',
		DefaultOpacity = 0.5
	})
	Lifetime = BulletTracers:CreateSlider({
		Name = 'Lifetime',
		Min = 0,
		Max = 0.5,
		Default = 0.2,
		Decimal = 10
	})
	Fade = BulletTracers:CreateToggle({
		Name = 'Fade',
		Default = true
	})
	DrawingToggle = BulletTracers:CreateToggle({
		Name = 'Drawing',
		Function = function()
			if BulletTracers.Enabled then
				BulletTracers:Toggle()
				BulletTracers:Toggle()
			end
		end
	})
end)

run(function()
	local FPSBooster
	local destructibles = {}
	local old
	
	local function addInstance(obj)
		local found = obj:FindFirstChild('DestructibleInstance')
		if found and found.Value then
			destructibles[obj] = found.Value
		end
	end
	
	FPSBooster = vape.Legit:CreateModule({
		Name = 'FPSBooster',
		Function = function(callback)
			if callback then
				old = debug.getupvalue(jb.GunController.Setup, 2)
				debug.setupvalue(jb.GunController.Setup, 2, {
					GetTagged = function()
						local self = debug.getstack(2, 1)
						if type(self) == 'table' and self.IgnoreList then
							for _, obj in destructibles do
								table.insert(self.IgnoreList, obj)
							end
						end
	
						return {}
					end
				})
	
				for _, obj in lplr.PlayerGui:QueryDescendants('GuiBase2d') do
					obj.AutoLocalize = false
				end
	
				for _, obj in collectionService:GetTagged('DestructibleSpawn') do
					addInstance(obj)
				end
	
				FPSBooster:Clean(collectionService:GetInstanceAddedSignal('DestructibleSpawn'):Connect(addInstance))
				FPSBooster:Clean(collectionService:GetInstanceRemovedSignal('DestructibleSpawn'):Connect(function(obj)
					destructibles[obj] = nil
				end))
			else
				if old then
					debug.setupvalue(jb.GunController.Setup, 2, old)
					old = nil
				end
	
				table.clear(destructibles)
			end
		end,
		Tooltip = 'Optimize certain parts of the game to gain more FPS'
	})
end)

run(function()
	local Viewmodel
	local Depth
	local Horizontal
	local Vertical
	local Sway
	local ForceField
	local ColorSl
	local handle
	local old
	local moveSpring = Spring.new()
	local aimSpring = Spring.new({Speed = 15})
	
	local function ToolAdded(tool)
		if tool then
			if vtool then
				vtool:Destroy()
			end
	
			old = tool
			vtool = tool:Clone()
			handle = vtool:FindFirstChild('BoundingBox', true) or vtool:FindFirstChild('Center', true)
			vtool.Parent = gameCamera
	
			local motor = vtool:FindFirstChild('Motor6D', true) or vtool:FindFirstChild('Motor', true)
			if motor then
				motor:Destroy()
			end
	
			for _, part in vtool:QueryDescendants('BasePart') do
				part.Material = ForceField.Enabled and Enum.Material.ForceField or part.Material
				part.Color = ForceField.Enabled and Color3.fromHSV(ColorSl.Hue, ColorSl.Sat, ColorSl.Value) or part.Color
			end
	
			for _, inst in old:QueryDescendants('BasePart, Texture, Decal') do
				inst.LocalTransparencyModifier = 1
			end
		end
	end
	
	Viewmodel = vape.Legit:CreateModule({
		Name = 'Viewmodel',
		Function = function(callback)
			if callback then
				TracerHook:Add('Viewmodel', function(...)
					local self = ...
					if self.Local and self.IgnoreLocalPlayer then
						shootTimer = os.clock() + 0.3
					end
				end, 1)
	
				Viewmodel:Clean(jb.ItemSystemController.OnLocalItemEquipped:Connect(function(item)
					task.spawn(ToolAdded, item.Model)
				end))
	
				Viewmodel:Clean(jb.ItemSystemController.OnLocalItemUnequipped:Connect(function()
					task.spawn(function()
						if vtool then
							vtool:Destroy()
							vtool = nil
						end
	
						old = nil
					end)
				end))
	
				local equipped = jb.ItemSystemController:GetLocalEquipped()
				if equipped then
					task.spawn(ToolAdded, equipped.Model)
				end
	
				Viewmodel:Clean(runService.RenderStepped:Connect(function(dt)
					if handle then
						moveSpring.Target = entitylib.isAlive and entitylib.character.RootPart.AssemblyLinearVelocity * 0.005 or Vector3.zero
	
						if Sway.Enabled then
							if moveSpring.Target.Magnitude > 0.1 then
								moveSpring.Target += (gameCamera.CFrame * CFrame.new(math.sin(tick() * 10) * 0.06, 0, 0)).Position - gameCamera.CFrame.Position
							else
								moveSpring.Target += (gameCamera.CFrame * CFrame.new(0, math.sin(tick()) * 0.04, 0)).Position - gameCamera.CFrame.Position
							end
						end
	
						local cf = (gameCamera.CFrame * CFrame.new(Horizontal.Value, Vertical.Value, -Depth.Value)) + moveSpring:Update(dt)
						aimSpring.Target = aimTimer > os.clock() and CFrame.lookAt(cf.Position, aimVec).LookVector or gameCamera.CFrame.LookVector
						handle.CFrame = CFrame.lookAlong(cf.Position, aimSpring:Update(dt)) * (CFrame.Angles(math.rad(math.max(shootTimer - os.clock(), 0) * 10), 0, 0) * CFrame.new(0, 0, math.max(shootTimer - os.clock(), 0)))
						handle.AssemblyLinearVelocity = Vector3.zero
					end
				end))
			else
				TracerHook:Remove('Viewmodel')
	
				if old then
					for _, inst in old:QueryDescendants('BasePart, Texture, Decal') do
						inst.LocalTransparencyModifier = 0
					end
	
					old = nil
				end
	
				if vtool then
					vtool:Destroy()
					vtool = nil
					handle = nil
				end
			end
		end,
		Tooltip = 'Custom viewmodel for guns'
	})
	Depth = Viewmodel:CreateSlider({
		Name = 'Depth',
		Min = 0,
		Max = 4,
		Default = 4,
		Decimal = 10
	})
	Horizontal = Viewmodel:CreateSlider({
		Name = 'Horizontal',
		Min = 0,
		Max = 2.5,
		Default = 2.5,
		Decimal = 10
	})
	Vertical = Viewmodel:CreateSlider({
		Name = 'Vertical',
		Min = -1.5,
		Max = 2,
		Default = -1.5,
		Decimal = 10
	})
	Sway = Viewmodel:CreateToggle({
		Name = 'Sway Effect',
		Default = true
	})
	ForceField = Viewmodel:CreateToggle({
		Name = 'ForceField Effect',
		Function = function(callback)
			ColorSl.Object.Visible = callback
			if callback and Viewmodel.Enabled then
				Viewmodel:Toggle()
				Viewmodel:Toggle()
			end
		end
	})
	ColorSl = Viewmodel:CreateColorSlider({
		Name = 'Color',
		Function = function(hue, sat, val)
			if vtool then
				for _, v in vtool:QueryDescendants('BasePart') do
					v.Color = Color3.fromHSV(hue, sat, val)
				end
			end
		end,
		Visible = false
	})
end)