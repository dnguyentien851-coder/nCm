local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local FLY_SPEED = 135
local AUTO_START = true
local REDUCE_GRAPHICS = true
local SCAN_PASSES = 3
local isHopping = false
local isFlyingToFruit = false
local visitedServers = {}
local triedTargets = {}

pcall(function()
	if playerGui:FindFirstChild("Manh35NinhBinhUI") then
		playerGui.Manh35NinhBinhUI:Destroy()
	end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "Manh35NinhBinhUI"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local card = Instance.new("Frame")
card.Size = UDim2.new(0, 255, 0, 78)
card.Position = UDim2.new(0.5, -127, 0.34, 0)
card.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
card.BackgroundTransparency = 0.12
card.BorderSizePixel = 0
card.Active = true
card.Draggable = true
card.Parent = gui
Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(0, 215, 255)
stroke.Thickness = 2
stroke.Parent = card

local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(1, -12, 0, 26)
titleLbl.Position = UDim2.new(0, 6, 0, 6)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "Mạnh 35 Ninh Bình"
titleLbl.TextColor3 = Color3.fromRGB(0, 220, 255)
titleLbl.Font = Enum.Font.GothamBold
titleLbl.TextSize = 15
titleLbl.Parent = card

local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(1, -12, 0, 36)
statusLbl.Position = UDim2.new(0, 6, 0, 34)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = "Dang quet cuc sau..."
statusLbl.TextColor3 = Color3.fromRGB(245, 248, 255)
statusLbl.Font = Enum.Font.GothamBold
statusLbl.TextSize = 11
statusLbl.TextWrapped = true
statusLbl.Parent = card

local function applyLowGraphics()
	if not REDUCE_GRAPHICS then return end
	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 1e9
		for _, v in ipairs(Lighting:GetChildren()) do
			if v:IsA("PostEffect") or v:IsA("Atmosphere") then
				v:Destroy()
			end
		end
		if workspace:FindFirstChildOfClass("Terrain") then
			local ter = workspace:FindFirstChildOfClass("Terrain")
			ter.WaterWaveSize = 0
			ter.WaterWaveSpeed = 0
			ter.WaterReflectance = 0
			ter.WaterTransparency = 0.2
		end
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") then
				obj.Material = Enum.Material.SmoothPlastic
				obj.Reflectance = 0
			elseif obj:IsA("Decal") or obj:IsA("Texture") then
				obj:Destroy()
			elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
				obj.Enabled = false
			end
		end
	end)
end

local waterPad = Instance.new("Part")
waterPad.Name = "Manh35WaterPad"
waterPad.Size = Vector3.new(16, 1, 16)
waterPad.Anchored = true
waterPad.CanCollide = true
waterPad.Transparency = 1
pcall(function()
	waterPad.Parent = workspace
end)

RunService.Heartbeat:Connect(function()
	pcall(function()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and waterPad and waterPad.Parent then
			waterPad.CFrame = CFrame.new(root.Position.X, root.Position.Y - 3.6, root.Position.Z)
		end
	end)
end)

local function storeFruitToBag()
	pcall(function()
		local bp = player:FindFirstChild("Backpack")
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not bp or not char then return end

		for _, item in ipairs(bp:GetChildren()) do
			if item:IsA("Tool") and (string.find(string.lower(item.Name), "fruit") or string.find(string.lower(item.Name), "nomi")) then
				if hum then
					hum:EquipTool(item)
					task.wait(0.12)
				end
				local remFolder = ReplicatedStorage:FindFirstChild("Remotes")
				local commF = remFolder and remFolder:FindFirstChild("CommF_")
				if commF and commF:IsA("RemoteFunction") then
					pcall(function()
						commF:InvokeServer("StoreFruit", item.Name, item)
					end)
				end
				pcall(function()
					item.Parent = bp
				end)
			end
		end

		for _, item in ipairs(char:GetChildren()) do
			if item:IsA("Tool") and (string.find(string.lower(item.Name), "fruit") or string.find(string.lower(item.Name), "nomi")) then
				local remFolder = ReplicatedStorage:FindFirstChild("Remotes")
				local commF = remFolder and remFolder:FindFirstChild("CommF_")
				if commF and commF:IsA("RemoteFunction") then
					pcall(function()
						commF:InvokeServer("StoreFruit", item.Name, item)
					end)
				end
				task.wait(0.1)
				pcall(function()
					item.Parent = bp
				end)
			end
		end
	end)
end

local function hasPickupSignal(obj)
	for _, d in ipairs(obj:GetDescendants()) do
		if d:IsA("TouchTransmitter") or d:IsA("ProximityPrompt") or d:IsA("ClickDetector") then
			return true
		end
	end
	return false
end

local function ultraDeepScanFruits()
	local found = {}
	local seen = {}
	pcall(function()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local desc = workspace:GetDescendants()
		for i = 1, #desc do
			local obj = desc[i]
			if not seen[obj] and not triedTargets[obj] and obj ~= waterPad and (not char or not obj:IsDescendantOf(char)) then
				local n = string.lower(obj.Name)
				local isFruitName = string.find(n, "fruit") or string.find(n, "nomi") or string.find(n, "blossom")
				if obj:IsA("Tool") then
					local handle = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart", true)
					if handle and (isFruitName or hasPickupSignal(obj)) then
						seen[obj] = true
						table.insert(found, {part = handle, name = obj.Name, ref = obj})
					end
				elseif obj:IsA("Model") then
					if isFruitName and hasPickupSignal(obj) then
						local part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
						if part and part.Size.Magnitude < 40 then
							seen[obj] = true
							table.insert(found, {part = part, name = obj.Name, ref = obj})
						end
					end
				elseif obj:IsA("BasePart") then
					if isFruitName and (obj:FindFirstChildOfClass("TouchTransmitter") or obj:FindFirstChildOfClass("ProximityPrompt") or obj:FindFirstChildOfClass("ClickDetector")) then
						seen[obj] = true
						table.insert(found, {part = obj, name = obj.Name, ref = obj})
					end
				end
			end
		end
		if root and #found > 1 then
			table.sort(found, function(a, b)
				return (root.Position - a.part.Position).Magnitude < (root.Position - b.part.Position).Magnitude
			end)
		end
	end)
	return found
end

local function hopTargetServer()
	if isHopping or isFlyingToFruit then return end
	isHopping = true
	visitedServers[tostring(game.JobId)] = true
	statusLbl.Text = "Da nhat xong / Het trai -> Hop server!"

	local req = (syn and syn.request) or (http and http.request) or http_request or request
	if req then
		local ok, res = pcall(function()
			return req({
				Url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId),
				Method = "GET"
			})
		end)
		if ok and res and res.Body then
			local decoded
			pcall(function()
				decoded = HttpService:JSONDecode(res.Body)
			end)
			if decoded and type(decoded.data) == "table" then
				local candidates = {}
				for _, srv in ipairs(decoded.data) do
					local id = tostring(srv.id or "")
					local p = tonumber(srv.playing)
					local m = tonumber(srv.maxPlayers)
					if id ~= "" and id ~= tostring(game.JobId) and not visitedServers[id] and p and m and p > 0 and p < m then
						table.insert(candidates, {id = id, playing = p})
					end
				end
				table.sort(candidates, function(a, b)
					return a.playing < b.playing
				end)
				for _, c in ipairs(candidates) do
					visitedServers[c.id] = true
					pcall(function()
						TeleportService:TeleportToPlaceInstance(game.PlaceId, c.id, player)
					end)
					task.wait(1.2)
				end
			end
		end
	end

	pcall(function()
		TeleportService:Teleport(game.PlaceId, player)
	end)
	task.wait(2.5)
	isHopping = false
end

local function flyAndCollectFruit(item)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local targetPart = item.part
	local ref = item.ref

	if not root or not hum or not targetPart or not targetPart.Parent then
		return false
	end

	isFlyingToFruit = true
	triedTargets[ref] = true

	local oldGrav = workspace.Gravity
	local oldWalk = hum.WalkSpeed
	local oldJump = hum.JumpPower
	pcall(function()
		workspace.Gravity = 0
		hum.WalkSpeed = 0
		hum.JumpPower = 0
		hum:ChangeState(Enum.HumanoidStateType.Physics)
	end)

	local bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
	bv.Velocity = Vector3.zero
	bv.Parent = root

	local bg = Instance.new("BodyGyro")
	bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
	bg.P = 5000
	bg.Parent = root

	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.FilterDescendantsInstances = {char, waterPad}

	local noclip = RunService.Stepped:Connect(function()
		pcall(function()
			if hum and hum.Parent then
				hum.WalkSpeed = 0
				hum.JumpPower = 0
			end
			if char then
				for _, v in ipairs(char:GetDescendants()) do
					if v:IsA("BasePart") then
						v.CanCollide = false
					end
				end
			end
			if root and root.Parent then
				local nearParts = workspace:GetPartBoundsInRadius(root.Position, 12, overlapParams)
				for _, p in ipairs(nearParts) do
					if p:IsA("BasePart") and p ~= waterPad then
						p.CanCollide = false
					end
				end
			end
		end)
	end)

	local startTime = os.clock()
	while targetPart and targetPart.Parent and (not ref or ref.Parent) do
		if os.clock() - startTime > 30 then
			break
		end
		local goalPos = targetPart.Position + Vector3.new(0, 1.5, 0)
		local diff = goalPos - root.Position
		local dist = diff.Magnitude
		statusLbl.Text = string.format("Dang bay nhat: %s (%.0fm)", tostring(item.name), dist)
		if dist <= 3.5 then
			bv.Velocity = Vector3.zero
			break
		end
		bv.Velocity = diff.Unit * FLY_SPEED
		bg.CFrame = CFrame.lookAt(root.Position, Vector3.new(goalPos.X, root.Position.Y, goalPos.Z))
		RunService.Heartbeat:Wait()
	end

	if targetPart and targetPart.Parent then
		if firetouchinterest then
			pcall(function()
				firetouchinterest(root, targetPart, 0)
				task.wait(0.12)
				firetouchinterest(root, targetPart, 1)
			end)
		end
		for _, d in ipairs((ref or targetPart):GetDescendants()) do
			if d:IsA("ProximityPrompt") and fireproximityprompt then
				pcall(function()
					fireproximityprompt(d)
				end)
			elseif d:IsA("ClickDetector") and fireclickdetector then
				pcall(function()
					fireclickdetector(d)
				end)
			end
		end
	end

	task.wait(0.45)
	storeFruitToBag()
	statusLbl.Text = "Da nhat xong: " .. tostring(item.name)
	task.wait(0.35)

	pcall(function()
		if noclip then noclip:Disconnect() end
		if bv then bv:Destroy() end
		if bg then bg:Destroy() end
		workspace.Gravity = oldGrav
		if hum and hum.Parent then
			hum.WalkSpeed = oldWalk
			hum.JumpPower = oldJump
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)

	isFlyingToFruit = false
	return true
end

task.spawn(function()
	applyLowGraphics()
	task.wait(1.2)

	for pass = 1, SCAN_PASSES do
		if isHopping then break end
		statusLbl.Text = string.format("Quet cuc sau lan %d/%d...", pass, SCAN_PASSES)
		local found = ultraDeepScanFruits()
		if #found > 0 then
			break
		end
		task.wait(0.6)
	end

	while AUTO_START do
		if not isHopping and not isFlyingToFruit then
			local fruits = ultraDeepScanFruits()
			if #fruits > 0 then
				for _, item in ipairs(fruits) do
					if item.part and item.part.Parent then
						flyAndCollectFruit(item)
					end
				end
				task.wait(0.3)
				if #ultraDeepScanFruits() == 0 then
					hopTargetServer()
				end
			else
				hopTargetServer()
			end
		end
		task.wait(0.2)
	end
end)
