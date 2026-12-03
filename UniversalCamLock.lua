-- Universal Cam Lock

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local Stats = game:GetService("Stats")
local Lighting = game:GetService("Lighting")
local WS = game:GetService("Workspace")

local plr = Players.LocalPlayer
local playerGui = plr:WaitForChild("PlayerGui")
local cam = WS.CurrentCamera or WS:WaitForChild("Camera")

local DISCORD = "https://discord.gg/Y554Py6fT"
local gv = (getgenv and getgenv()) or _G
gv.camlock_gen = (gv.camlock_gen or 0) + 1
local gen = gv.camlock_gen

WS:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if gv.camlock_gen ~= gen then
		return
	end
	if WS.CurrentCamera then
		cam = WS.CurrentCamera
	end
end)

gv.camlock_key = gv.camlock_key or Enum.KeyCode.Q
gv.camlock_prediction = gv.camlock_prediction or 0.12
gv.camlock_smooth = gv.camlock_smooth or 8
gv.camlock_active = false

local lockedTargetName: string? = nil
local locked = false
local keyCapture = false
local suppressUntil = 0
local menuOpen = true

for _, name in next, { "CamLockUI", "CamLockFX" } do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

-- ============================================================
-- helpers
-- ============================================================

local function make(className: string, props: { [string]: any }, parent: Instance?): Instance
	local object = Instance.new(className)
	for key, value in next, props do
		(object :: any)[key] = value
	end
	if parent then
		object.Parent = parent
	end
	return object
end

local function rounded(object: Instance, radius: number)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, object)
end

-- ============================================================
-- background blur
-- ============================================================

local blur = Lighting:FindFirstChild("CamLockBlur")
if not blur then
	blur = Instance.new("BlurEffect")
	blur.Name = "CamLockBlur"
	blur.Parent = Lighting
end
blur.Size = 0

-- ============================================================
-- snow
-- ============================================================

local fxGui = make("ScreenGui", {
	Name = "CamLockFX",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 1,
}, playerGui)

local snowLayer = make("Frame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ClipsDescendants = true,
}, fxGui)

local rng = Random.new()
local flakes = {}

for i = 1, 90 do
	local size = rng:NextNumber(1.5, 4.5)
	local flake = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(rng:NextNumber(0, 1), rng:NextNumber(-1, 1)),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = rng:NextNumber(0.25, 0.75),
		BorderSizePixel = 0,
		Rotation = rng:NextNumber(0, 360),
	}, snowLayer)
	rounded(flake, size)
	flakes[i] = {
		object = flake,
		x = flake.Position.X.Scale,
		y = flake.Position.Y.Scale,
		speed = rng:NextNumber(0.035, 0.11),
		drift = rng:NextNumber(0.008, 0.022),
		phase = rng:NextNumber(0, math.pi * 2),
		spin = rng:NextNumber(-20, 20),
	}
end

local snowOn = true

RunService.RenderStepped:Connect(function(dt)
	if gv.camlock_gen ~= gen or not snowOn then
		return
	end
	local now = os.clock()
	for _, flake in next, flakes do
		flake.y += flake.speed * dt
		if flake.y > 1.08 then
			flake.y = -0.08
			flake.x = rng:NextNumber(0, 1)
		end
		local sway = math.sin(now * 0.9 + flake.phase) * flake.drift
		flake.object.Position = UDim2.fromScale(flake.x + sway, flake.y)
		flake.object.Rotation += flake.spin * dt
	end
end)

local function setBlur(state: boolean)
	TweenService:Create(blur, TweenInfo.new(0.4), {
		Size = state and 18 or 0,
	}):Play()
end

-- ============================================================
-- interface
-- ============================================================

local ui = make("ScreenGui", {
	Name = "CamLockUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 2,
}, playerGui)

local window = make("Frame", {
	Name = "Window",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(260, 240),
	BackgroundColor3 = Color3.fromRGB(10, 10, 10),
	BorderSizePixel = 0,
}, ui)
rounded(window, 6)

make("UIStroke", {
	Color = Color3.fromRGB(55, 55, 55),
	Thickness = 1,
}, window)

local lockButton = make("TextButton", {
	Position = UDim2.fromOffset(12, 12),
	Size = UDim2.new(1, -24, 0, 56),
	BackgroundColor3 = Color3.fromRGB(18, 18, 18),
	AutoButtonColor = false,
	Font = Enum.Font.GothamBold,
	Text = "CAM LOCK",
	TextSize = 15,
	TextColor3 = Color3.fromRGB(240, 240, 240),
}, window)
rounded(lockButton, 4)

local keybindButton = make("TextButton", {
	Position = UDim2.fromOffset(12, 78),
	Size = UDim2.new(1, -24, 0, 40),
	BackgroundColor3 = Color3.fromRGB(18, 18, 18),
	AutoButtonColor = false,
	Font = Enum.Font.Gotham,
	Text = "KEY  -  Q",
	TextSize = 13,
	TextColor3 = Color3.fromRGB(220, 220, 220),
}, window)
rounded(keybindButton, 4)

local closeButton = make("TextButton", {
	Position = UDim2.fromOffset(12, 126),
	Size = UDim2.new(1, -24, 0, 40),
	BackgroundColor3 = Color3.fromRGB(18, 18, 18),
	AutoButtonColor = false,
	Font = Enum.Font.Gotham,
	Text = "CLOSE MENU",
	TextSize = 13,
	TextColor3 = Color3.fromRGB(220, 220, 220),
}, window)
rounded(closeButton, 4)

make("TextLabel", {
	BackgroundTransparency = 1,
	Position = UDim2.fromOffset(12, 172),
	Size = UDim2.new(1, -24, 0, 14),
	Font = Enum.Font.Gotham,
	Text = "P  -  close / open menu",
	TextSize = 11,
	TextColor3 = Color3.fromRGB(120, 120, 120),
	TextXAlignment = Enum.TextXAlignment.Left,
}, window)

local discordButton = make("TextButton", {
	Position = UDim2.fromOffset(12, 194),
	Size = UDim2.new(1, -24, 0, 34),
	BackgroundColor3 = Color3.fromRGB(18, 18, 18),
	AutoButtonColor = false,
	Font = Enum.Font.Gotham,
	Text = "COPY DISCORD",
	TextSize = 13,
	TextColor3 = Color3.fromRGB(220, 220, 220),
}, window)
rounded(discordButton, 4)

local reopenButton = make("TextButton", {
	Position = UDim2.fromOffset(16, 16),
	Size = UDim2.fromOffset(58, 28),
	BackgroundColor3 = Color3.fromRGB(10, 10, 10),
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Font = Enum.Font.Gotham,
	Text = "MENU",
	TextSize = 12,
	TextColor3 = Color3.fromRGB(225, 225, 225),
	Visible = false,
}, ui)
rounded(reopenButton, 4)

make("UIStroke", {
	Color = Color3.fromRGB(55, 55, 55),
	Thickness = 1,
}, reopenButton)

-- ============================================================
-- menu
-- ============================================================

local function setMenuOpen(state: boolean)
	menuOpen = state
	snowOn = state
	fxGui.Enabled = state
	window.Visible = state
	reopenButton.Visible = not state
	setBlur(state)
end

local function refreshControls()
	keybindButton.Text = "KEY  -  " .. gv.camlock_key.Name
end

closeButton.Activated:Connect(function()
	setMenuOpen(false)
end)

reopenButton.Activated:Connect(function()
	setMenuOpen(true)
end)

keybindButton.Activated:Connect(function()
	keyCapture = true
	keybindButton.Text = "PRESS A KEY"
end)

local function copyDiscord()
	local copy = setclipboard or set_clipboard or toclipboard
	if type(copy) == "function" then
		pcall(copy, DISCORD)
	end
	discordButton.Text = "COPIED TO CLIPBOARD"
	task.delay(1.2, function()
		if gv.camlock_gen ~= gen then
			return
		end
		discordButton.Text = "COPY DISCORD"
	end)
end

discordButton.Activated:Connect(copyDiscord)

-- ============================================================
-- targets
-- ============================================================

local function pingSeconds(): number
	local ok, value = pcall(function()
		local item = Stats.Network.ServerStatsItem["Data Ping"]
		return item and item:GetValue() or 0
	end)
	if ok and type(value) == "number" then
		return math.clamp(value / 1000, 0, 0.3)
	end
	return 0
end

local function targetPart(char: Model): BasePart?
	local part = char:FindFirstChild("Head")
		or char:FindFirstChild("UpperTorso")
		or char:FindFirstChild("Torso")
		or char:FindFirstChild("HumanoidRootPart")
	if part and part:IsA("BasePart") then
		return part
	end
	return nil
end

local function usablePlayer(other: Player): Model?
	if other == plr then
		return nil
	end
	local char = other.Character
	if not char or not char.Parent then
		return nil
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return nil
	end
	return char
end

local function lockedCharacter(): Model?
	if not lockedTargetName then
		return nil
	end
	local other = Players:FindFirstChild(lockedTargetName)
	if not other then
		return nil
	end
	return usablePlayer(other)
end

local function nearestCharacter(): Model?
	local best: Model? = nil
	local bestDistance = math.huge
	local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)

	for _, other in next, Players:GetPlayers() do
		local char = usablePlayer(other)
		if char then
			local part = targetPart(char)
			if part then
				local screen = cam:WorldToViewportPoint(part.Position)
				if screen.Z > 0 then
					local distance = (Vector2.new(screen.X, screen.Y) - center).Magnitude
					if distance < bestDistance then
						bestDistance = distance
						best = char
					end
				end
			end
		end
	end

	return best
end

local function getTarget(): Model?
	return lockedCharacter()
end

local function predictionPosition(char: Model, part: BasePart): Vector3
	local velocity = part.AssemblyLinearVelocity
	if velocity.Magnitude < 1 then
		local root = char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			velocity = root.AssemblyLinearVelocity
		end
	end
	local time = math.clamp(gv.camlock_prediction + pingSeconds(), 0, 0.8)
	return part.Position + velocity * time
end

-- ============================================================
-- lock
-- ============================================================

local function setLock(state: boolean)
	if state and not locked then
		local target = nearestCharacter()
		lockedTargetName = target and target.Name or nil
		if not lockedTargetName then
			lockButton.Text = "NO TARGET"
			task.delay(1, function()
				if not locked then
					lockButton.Text = "CAM LOCK"
				end
			end)
			return
		end
	end
	if not state then
		lockedTargetName = nil
	end
	locked = state
	gv.camlock_active = state
	lockButton.Text = state and "UNLOCK" or "CAM LOCK"
end

lockButton.Activated:Connect(function()
	setLock(not locked)
end)

refreshControls()
setMenuOpen(true)

-- ============================================================
-- input
-- ============================================================

UIS.InputBegan:Connect(function(input)
	if gv.camlock_gen ~= gen or not keyCapture then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	keyCapture = false
	suppressUntil = os.clock() + 0.3
	gv.camlock_key = input.KeyCode
	refreshControls()
end)

UIS.InputBegan:Connect(function(input, gameProcessed)
	if gv.camlock_gen ~= gen or gameProcessed then
		return
	end
	if suppressUntil > os.clock() then
		return
	end
	if input.KeyCode == Enum.KeyCode.P then
		setMenuOpen(not menuOpen)
		return
	end
	if input.KeyCode == gv.camlock_key then
		setLock(not locked)
	end
end)

-- ============================================================
-- camera
-- ============================================================

RunService:BindToRenderStep("UniversalCamLock", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if gv.camlock_gen ~= gen then
		return
	end
	if not locked then
		return
	end

	local target = getTarget()
	if not target then
		return
	end

	local part = targetPart(target)
	if not part then
		return
	end

	local aim = predictionPosition(target, part)
	local goal = CFrame.lookAt(cam.CFrame.Position, aim)

	if gv.camlock_smooth > 0 then
		local alpha = 1 - math.exp(-gv.camlock_smooth * dt)
		cam.CFrame = cam.CFrame:Lerp(goal, math.clamp(alpha, 0, 1))
	else
		cam.CFrame = goal
	end
end)

-- ============================================================
-- discord
-- ============================================================

local function openDiscord()
	local opened = false
	local env = (getgenv and getgenv()) or _G

	for _, name in next, { "openbrowser", "openBrowser", "open_browser", "openurl", "openURL", "OpenURL" } do
		local fn = env[name] or _G[name]
		if type(fn) == "function" then
			if pcall(fn, DISCORD) then
				opened = true
				break
			end
		end
	end

	if not opened then
		pcall(function()
			game:GetService("GuiService"):OpenBrowserWindow(DISCORD)
			opened = true
		end)
	end

	if not opened then
		pcall(function()
			game:GetService("BrowserService"):OpenBrowserWindow(DISCORD)
			opened = true
		end)
	end

	local copy = setclipboard or set_clipboard or toclipboard
	if type(copy) == "function" then
		pcall(copy, DISCORD)
	end
end

local function notifyDiscord()
	task.spawn(function()
		for _ = 1, 20 do
			local ok = pcall(function()
				StarterGui:SetCore("SendNotification", {
					Title = "Join the Discord",
					Text = "discord.gg/Y554Py6fT",
					Duration = 10,
				})
			end)
			if ok then
				return
			end
			task.wait(0.5)
		end
	end)
end

task.delay(1.5, function()
	openDiscord()
	notifyDiscord()
end)

task.spawn(function()
	while true do
		task.wait(300)
		notifyDiscord()
	end
end)
