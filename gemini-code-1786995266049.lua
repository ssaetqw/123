local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local Stats = game:GetService("Stats")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = Workspace.CurrentCamera

-- === ПУТЬ К ПАПКЕ ДЛЯ КОНФИГОВ ===
local folderName = "C:\\never"
pcall(function()
	if not isfolder or not isfolder(folderName) then
		if makefolder then
			makefolder(folderName)
		end
	end
end)

-- === 1. НАСТРОЙКИ ВОТЕРМАРКИ И ЗВУКА ===
local watermarkSettings = {
	Enabled = true,
	Title = "NEVERLOSE",
	AccentColor = Color3.fromRGB(0, 162, 255),
	BackgroundColor = Color3.fromRGB(8, 11, 18),
	TextColor = Color3.fromRGB(220, 230, 245),
	
	ShowUser = true,
	ShowFPS = true,
	ShowPing = true,
	ShowTime = true,
	
	Draggable = true,
	Position = UDim2.new(0, 20, 0, 20)
}

local bgSound = Instance.new("Sound")
bgSound.Name = "NeverloseSoundboard"
bgSound.Volume = 0.5
bgSound.Looped = true
bgSound.Parent = Workspace

local currentTrackTitle = "None"

local function updateTrackTitle(soundId)
	local cleanId = tonumber(soundId:match("%d+"))
	if not cleanId then
		currentTrackTitle = "None"
		return
	end
	
	currentTrackTitle = "Loading..."
	task.spawn(function()
		local success, result = pcall(function()
			return MarketplaceService:GetProductInfo(cleanId, Enum.InfoType.Asset)
		end)
		if success and result and result.Name then
			currentTrackTitle = result.Name
		else
			currentTrackTitle = "ID: " .. tostring(cleanId)
		end
	end)
end

-- === 2. ИНИЦИАЛИЗАЦИЯ ЭФФЕКТОВ И ПОГОДЫ ===
local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect", Lighting)
bloom.Size = 24
bloom.Threshold = 0.4
bloom.Intensity = 2.5
bloom.Enabled = true

local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect") or Instance.new("DepthOfFieldEffect", Lighting)
dof.FocusDistance = 15
dof.InFocusRadius = 10
dof.NearIntensity = 0.5
dof.FarIntensity = 0.75
dof.Enabled = true

local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect", Lighting)
cc.Contrast = 0
cc.Saturation = 0
cc.TintColor = Color3.fromRGB(255, 255, 255)
cc.Enabled = true

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lighting)

local weatherPart = Instance.new("Part")
weatherPart.Name = "WeatherZonePart"
weatherPart.Size = Vector3.new(150, 2, 150)
weatherPart.Transparency = 1
weatherPart.CanCollide = false
weatherPart.Anchored = true
weatherPart.Parent = Workspace

local rainEmitter = Instance.new("ParticleEmitter")
rainEmitter.Name = "RainEmitter"
rainEmitter.Rate = 0
rainEmitter.Speed = NumberRange.new(80, 100)
rainEmitter.Lifetime = NumberRange.new(1, 1.5)
rainEmitter.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0.4)})
rainEmitter.Transparency = NumberSequence.new(0.2)
rainEmitter.Texture = "rbxassetid://252618803"
rainEmitter.Orientation = Enum.ParticleOrientation.VelocityParallel
rainEmitter.EmissionDirection = Enum.NormalId.Bottom
rainEmitter.Enabled = false
rainEmitter.Parent = weatherPart

local snowEmitter = Instance.new("ParticleEmitter")
snowEmitter.Name = "SnowEmitter"
snowEmitter.Rate = 0
snowEmitter.Speed = NumberRange.new(8, 15)
snowEmitter.Lifetime = NumberRange.new(4, 7)
snowEmitter.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0.6)})
snowEmitter.SpreadAngle = Vector2.new(45, 45)
snowEmitter.Texture = "rbxassetid://241594419"
snowEmitter.EmissionDirection = Enum.NormalId.Bottom
snowEmitter.Orientation = Enum.ParticleOrientation.FacingCamera
snowEmitter.LightEmission = 0.5
snowEmitter.Enabled = false
snowEmitter.Parent = weatherPart

-- === 3. ЛОГИКА CHAMS ===
local chamsSettings = {
	Enabled = false,
	FillColor = Color3.fromRGB(0, 162, 255),
	OutlineColor = Color3.fromRGB(255, 255, 255),
	FillTransparency = 0.5,
	OutlineTransparency = 0,
	AlwaysOnTop = true
}

local currentHighlight = nil

local function updateChams()
	local char = player.Character
	if not char then return end

	if chamsSettings.Enabled then
		if not currentHighlight or currentHighlight.Parent ~= char then
			if currentHighlight then currentHighlight:Destroy() end
			currentHighlight = Instance.new("Highlight")
			currentHighlight.Name = "NeverloseSelfChams"
			currentHighlight.Parent = char
		end
		
		currentHighlight.FillColor = chamsSettings.FillColor
		currentHighlight.OutlineColor = chamsSettings.OutlineColor
		currentHighlight.FillTransparency = chamsSettings.FillTransparency
		currentHighlight.OutlineTransparency = chamsSettings.OutlineTransparency
		currentHighlight.DepthMode = chamsSettings.AlwaysOnTop and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
		currentHighlight.Enabled = true
	else
		if currentHighlight then
			currentHighlight.Enabled = false
		end
	end
end

player.CharacterAdded:Connect(function()
	task.wait(0.5)
	updateChams()
end)

-- === 3.1. СИСТЕМА ТРЕЙЛОВ ===
local footprintsSettings = {
	Enabled = false,
	Color = Color3.fromRGB(0, 162, 255),
	Lifetime = 0.8,
	Width = 0.4
}

local activeTrails = {}

local function setupCharacterTrails(char)
	for _, t in pairs(activeTrails) do
		if t and t.Parent then t:Destroy() end
	end
	activeTrails = {}

	local leftFoot = char:FindFirstChild("LeftFoot") or char:FindFirstChild("Left Leg")
	local rightFoot = char:FindFirstChild("RightFoot") or char:FindFirstChild("Right Leg")

	if not leftFoot or not rightFoot then return end

	local function createTrailForPart(part)
		local att0 = Instance.new("Attachment")
		att0.Position = Vector3.new(0, -0.5, 0)
		att0.Parent = part

		local att1 = Instance.new("Attachment")
		att1.Position = Vector3.new(0, 0.5, 0)
		att1.Parent = part

		local trail = Instance.new("Trail")
		trail.Name = "NeverloseShindoTrail"
		trail.Attachment0 = att0
		trail.Attachment1 = att1
		trail.Color = ColorSequence.new(footprintsSettings.Color)
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0.3),
			NumberSequenceKeypoint.new(1, 1)
		})
		trail.Lifetime = footprintsSettings.Lifetime
		trail.MinLength = 0.05
		trail.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, footprintsSettings.Width),
			NumberSequenceKeypoint.new(1, 0)
		})
		trail.Texture = "rbxassetid://252618803"
		trail.TextureMode = Enum.TextureMode.Wrap
		trail.LightEmission = 1
		trail.Enabled = footprintsSettings.Enabled
		trail.Parent = part

		table.insert(activeTrails, trail)
		table.insert(activeTrails, att0)
		table.insert(activeTrails, att1)
	end

	createTrailForPart(leftFoot)
	createTrailForPart(rightFoot)
end

player.CharacterAdded:Connect(function(char)
	task.wait(0.5)
	setupCharacterTrails(char)
end)

if player.Character then
	setupCharacterTrails(player.Character)
end

local function updateTrailsState()
	for _, item in pairs(activeTrails) do
		if item:IsA("Trail") then
			item.Enabled = footprintsSettings.Enabled
			item.Color = ColorSequence.new(footprintsSettings.Color)
			item.Lifetime = footprintsSettings.Lifetime
			item.WidthScale = NumberSequence.new({
				NumberSequenceKeypoint.new(0, footprintsSettings.Width),
				NumberSequenceKeypoint.new(1, 0)
			})
		end
	end
end

-- === 4. СОЗДАНИЕ ИНТЕРФЕЙСА ===
if playerGui:FindFirstChild("NeverloseUI") then
	playerGui.NeverloseUI:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "NeverloseUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- ОСНОВНАЯ ВОТЕРМАРКА
local wmFrame = Instance.new("Frame")
wmFrame.Name = "WatermarkFrame"
wmFrame.Position = watermarkSettings.Position
wmFrame.BackgroundColor3 = watermarkSettings.BackgroundColor
wmFrame.BackgroundTransparency = 0.25
wmFrame.AutomaticSize = Enum.AutomaticSize.XY
wmFrame.Active = watermarkSettings.Draggable
wmFrame.Draggable = watermarkSettings.Draggable
wmFrame.Parent = screenGui

Instance.new("UICorner", wmFrame).CornerRadius = UDim.new(0, 6)

local wmStroke = Instance.new("UIStroke", wmFrame)
wmStroke.Color = watermarkSettings.AccentColor
wmStroke.Thickness = 1
wmStroke.Transparency = 0.4

local wmPadding = Instance.new("UIPadding", wmFrame)
wmPadding.PaddingTop = UDim.new(0, 6)
wmPadding.PaddingBottom = UDim.new(0, 6)
wmPadding.PaddingLeft = UDim.new(0, 10)
wmPadding.PaddingRight = UDim.new(0, 10)

local wmText = Instance.new("TextLabel")
wmText.Name = "WatermarkText"
wmText.BackgroundTransparency = 1
wmText.Font = Enum.Font.GothamBold
wmText.TextSize = 12
wmText.TextColor3 = watermarkSettings.TextColor
wmText.RichText = true
wmText.AutomaticSize = Enum.AutomaticSize.XY
wmText.Parent = wmFrame

-- ВОТЕРМАРКА-МУЗЫКАЛЬНЫЙ ПЛЕЕР
local musicWmFrame = Instance.new("Frame")
musicWmFrame.Name = "MusicWatermarkFrame"
musicWmFrame.Position = UDim2.new(0, 20, 0, 60)
musicWmFrame.BackgroundColor3 = watermarkSettings.BackgroundColor
musicWmFrame.BackgroundTransparency = 0.25
musicWmFrame.AutomaticSize = Enum.AutomaticSize.XY
musicWmFrame.Active = true
musicWmFrame.Draggable = true
musicWmFrame.Parent = screenGui

Instance.new("UICorner", musicWmFrame).CornerRadius = UDim.new(0, 6)

local musicWmStroke = Instance.new("UIStroke", musicWmFrame)
musicWmStroke.Color = watermarkSettings.AccentColor
musicWmStroke.Thickness = 1
musicWmStroke.Transparency = 0.4

local musicWmPadding = Instance.new("UIPadding", musicWmFrame)
musicWmPadding.PaddingTop = UDim.new(0, 6)
musicWmPadding.PaddingBottom = UDim.new(0, 6)
musicWmPadding.PaddingLeft = UDim.new(0, 10)
musicWmPadding.PaddingRight = UDim.new(0, 10)

local musicWmText = Instance.new("TextLabel")
musicWmText.Name = "MusicWatermarkText"
musicWmText.BackgroundTransparency = 1
musicWmText.Font = Enum.Font.GothamBold
musicWmText.TextSize = 12
musicWmText.TextColor3 = watermarkSettings.TextColor
musicWmText.RichText = true
musicWmText.AutomaticSize = Enum.AutomaticSize.XY
musicWmText.Parent = musicWmFrame

-- ВИДЖЕТ ОТОБРАЖЕНИЯ КЛАВИШ
local keysFrame = Instance.new("Frame")
keysFrame.Name = "KeysDisplayFrame"
keysFrame.Size = UDim2.new(0, 110, 0, 110)
keysFrame.Position = UDim2.new(0, 20, 0, 110)
keysFrame.BackgroundColor3 = watermarkSettings.BackgroundColor
keysFrame.BackgroundTransparency = 0.25
keysFrame.Active = true
keysFrame.Draggable = true
keysFrame.Parent = screenGui

Instance.new("UICorner", keysFrame).CornerRadius = UDim.new(0, 6)
local keysStroke = Instance.new("UIStroke", keysFrame)
keysStroke.Color = watermarkSettings.AccentColor
keysStroke.Thickness = 1
keysStroke.Transparency = 0.4

local function createKeyBox(name, size, pos)
	local box = Instance.new("TextButton")
	box.Name = name .. "Key"
	box.Size = size
	box.Position = pos
	box.BackgroundColor3 = Color3.fromRGB(15, 22, 36)
	box.BackgroundTransparency = 0.3
	box.Text = name
	box.TextColor3 = Color3.fromRGB(160, 175, 200)
	box.Font = Enum.Font.GothamBold
	box.TextSize = 11
	box.AutoButtonColor = false
	box.Active = false
	box.Parent = keysFrame
	
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 4)
	local stroke = Instance.new("UIStroke", box)
	stroke.Color = Color3.fromRGB(35, 48, 75)
	stroke.Thickness = 1
	
	return box
end

local keyBoxes = {
	[Enum.KeyCode.W] = createKeyBox("W", UDim2.new(0, 30, 0, 30), UDim2.new(0, 40, 0, 8)),
	[Enum.KeyCode.A] = createKeyBox("A", UDim2.new(0, 30, 0, 30), UDim2.new(0, 8, 0, 41)),
	[Enum.KeyCode.S] = createKeyBox("S", UDim2.new(0, 30, 0, 30), UDim2.new(0, 40, 0, 41)),
	[Enum.KeyCode.D] = createKeyBox("D", UDim2.new(0, 30, 0, 30), UDim2.new(0, 72, 0, 41)),
	[Enum.UserInputType.MouseButton1] = createKeyBox("LMB", UDim2.new(0, 44, 0, 24), UDim2.new(0, 8, 0, 76)),
	[Enum.UserInputType.MouseButton2] = createKeyBox("RMB", UDim2.new(0, 44, 0, 24), UDim2.new(0, 58, 0, 76)),
}

local function setKeyState(keyEnum, isDown)
	local box = keyBoxes[keyEnum]
	if not box then return end
	
	if isDown then
		box.BackgroundColor3 = watermarkSettings.AccentColor
		box.TextColor3 = Color3.fromRGB(255, 255, 255)
	else
		box.BackgroundColor3 = Color3.fromRGB(15, 22, 36)
		box.TextColor3 = Color3.fromRGB(160, 175, 200)
	end
end

UserInputService.InputBegan:Connect(function(input, gpe)
	if input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.S or input.KeyCode == Enum.KeyCode.D then
		setKeyState(input.KeyCode, true)
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 then
		setKeyState(input.UserInputType, true)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.KeyCode == Enum.KeyCode.W or input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.S or input.KeyCode == Enum.KeyCode.D then
		setKeyState(input.KeyCode, false)
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 then
		setKeyState(input.UserInputType, false)
	end
end)

-- ГЛАВНОЕ МЕНЮ
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 740, 0, 500)
mainFrame.Position = UDim2.new(0.5, -370, 0.5, -250)
mainFrame.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
mainFrame.BackgroundTransparency = 0.2
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Visible = true
mainFrame.Parent = screenGui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 8)

local menuBlur = Instance.new("BlurEffect")
menuBlur.Size = 12
menuBlur.Parent = Lighting

mainFrame:GetPropertyChangedSignal("Visible"):Connect(function()
	menuBlur.Enabled = mainFrame.Visible
end)

local mainStroke = Instance.new("UIStroke", mainFrame)
mainStroke.Color = Color3.fromRGB(0, 162, 255)
mainStroke.Thickness = 1
mainStroke.Transparency = 0.5

-- ПЛАВАЮЩАЯ КНОПКА ОТКРЫТИЯ/ЗАКРЫТИЯ МЕНЮ
local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "MenuToggleBtn"
toggleBtn.Size = UDim2.new(0, 110, 0, 26)
toggleBtn.Position = UDim2.new(1, -120, 0, 20)
toggleBtn.BackgroundColor3 = Color3.fromRGB(8, 11, 18)
toggleBtn.BackgroundTransparency = 0.25
toggleBtn.Text = "TOGGLE MENU"
toggleBtn.TextColor3 = Color3.fromRGB(0, 162, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 10
toggleBtn.Active = true
toggleBtn.Draggable = true
toggleBtn.Parent = screenGui

Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 5)
local toggleStroke = Instance.new("UIStroke", toggleBtn)
toggleStroke.Color = Color3.fromRGB(0, 162, 255)
toggleStroke.Thickness = 1

toggleBtn.MouseButton1Click:Connect(function()
	mainFrame.Visible = not mainFrame.Visible
end)

local sidebar = Instance.new("Frame")
sidebar.Size = UDim2.new(0, 180, 1, 0)
sidebar.BackgroundColor3 = Color3.fromRGB(6, 8, 14)
sidebar.BackgroundTransparency = 0.3
sidebar.BorderSizePixel = 0
sidebar.Parent = mainFrame

Instance.new("UICorner", sidebar).CornerRadius = UDim.new(0, 8)

local logo = Instance.new("TextLabel")
logo.Size = UDim2.new(1, -20, 0, 50)
logo.Position = UDim2.new(0, 15, 0, 5)
logo.BackgroundTransparency = 1
logo.Text = "NEVERLOSE"
logo.TextColor3 = Color3.fromRGB(255, 255, 255)
logo.Font = Enum.Font.GothamBold
logo.TextSize = 18
logo.TextXAlignment = Enum.TextXAlignment.Left
logo.Parent = sidebar

local navList = Instance.new("ScrollingFrame")
navList.Size = UDim2.new(1, 0, 1, -60)
navList.Position = UDim2.new(0, 0, 0, 55)
navList.BackgroundTransparency = 1
navList.ScrollBarThickness = 0
navList.Parent = sidebar

local navLayout = Instance.new("UIListLayout")
navLayout.Padding = UDim.new(0, 2)
navLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
navLayout.Parent = navList

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, -180, 0, 45)
topBar.Position = UDim2.new(0, 180, 0, 0)
topBar.BackgroundTransparency = 1
topBar.Parent = mainFrame

local topTitle = Instance.new("TextLabel")
topTitle.Size = UDim2.new(1, -60, 1, 0)
topTitle.Position = UDim2.new(0, 15, 0, 0)
topTitle.BackgroundTransparency = 1
topTitle.Text = "Visuals  >  <font color=\"#00A2FF\">Self Chams</font>"
topTitle.RichText = true
topTitle.TextColor3 = Color3.fromRGB(150, 160, 180)
topTitle.Font = Enum.Font.GothamMedium
topTitle.TextSize = 12
topTitle.TextXAlignment = Enum.TextXAlignment.Left
topTitle.Parent = topBar

-- КНОПКА ЗАКРЫТИЯ (КРЕСТИК)
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 24, 0, 24)
closeBtn.Position = UDim2.new(1, -34, 0, 10)
closeBtn.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
closeBtn.BackgroundTransparency = 0.2
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(160, 170, 190)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.Parent = mainFrame

Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 5)

local closeStroke = Instance.new("UIStroke", closeBtn)
closeStroke.Color = Color3.fromRGB(30, 40, 60)
closeStroke.Thickness = 1

closeBtn.MouseEnter:Connect(function()
	closeBtn.BackgroundColor3 = Color3.fromRGB(220, 50, 50)
	closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
end)

closeBtn.MouseLeave:Connect(function()
	closeBtn.BackgroundColor3 = Color3.fromRGB(14, 18, 28)
	closeBtn.TextColor3 = Color3.fromRGB(160, 170, 190)
end)

closeBtn.MouseButton1Click:Connect(function()
	mainFrame.Visible = false
end)

local contentArea = Instance.new("Frame")
contentArea.Size = UDim2.new(1, -180, 1, -45)
contentArea.Position = UDim2.new(0, 180, 0, 45)
contentArea.BackgroundTransparency = 1
contentArea.Parent = mainFrame

-- === 5. ОБНОВЛЕНИЕ ВОТЕРМАРОК ===
local frameCount = 0
local lastTime = tick()
local currentFps = 0

RunService.RenderStepped:Connect(function()
	if camera then
		weatherPart.CFrame = camera.CFrame * CFrame.new(0, 35, 0)
	end

	wmFrame.Visible = watermarkSettings.Enabled

	if watermarkSettings.Enabled then
		frameCount = frameCount + 1
		local now = tick()
		if now - lastTime >= 1 then
			currentFps = frameCount
			frameCount = 0
			lastTime = now
		end

		local ping = 0
		pcall(function()
			ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
		end)

		local timeStr = os.date("%H:%M:%S")
		local accentHex = string.format("#%02X%02X%02X", watermarkSettings.AccentColor.R * 255, watermarkSettings.AccentColor.G * 255, watermarkSettings.AccentColor.B * 255)
		local divider = string.format('  <font color="%s">|</font>  ', accentHex)
		
		local parts = {}
		table.insert(parts, string.format('<font color="%s">%s</font>', accentHex, watermarkSettings.Title))
		
		if watermarkSettings.ShowUser then table.insert(parts, player.Name) end
		if watermarkSettings.ShowFPS then table.insert(parts, string.format("%d fps", currentFps)) end
		if watermarkSettings.ShowPing then table.insert(parts, string.format("%d ms", ping)) end
		if watermarkSettings.ShowTime then table.insert(parts, timeStr) end

		wmText.Text = table.concat(parts, divider)
	end

	local accentHex = string.format("#%02X%02X%02X", watermarkSettings.AccentColor.R * 255, watermarkSettings.AccentColor.G * 255, watermarkSettings.AccentColor.B * 255)
	local statusIcon = bgSound.IsPlaying and "▶" or "⏸"
	local volPct = math.floor(bgSound.Volume * 10)
	
	musicWmText.Text = string.format(
		'🎵 <font color="%s">Now Playing:</font> %s  <font color="%s">|</font>  %s  <font color="%s">|</font>  Vol: %d%%',
		accentHex,
		currentTrackTitle,
		accentHex,
		statusIcon,
		accentHex,
		volPct
	)
end)

-- === 6. СИСТЕМА ВКЛАДОК И КОМПОНЕНТОВ ===
local tabs = {}

local function addCategoryHeader(name)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -30, 0, 22)
	label.BackgroundTransparency = 1
	label.Text = name:upper()
	label.TextColor3 = Color3.fromRGB(60, 75, 100)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 10
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = navList
end

local function createTab(name, category)
	local tabFrame = Instance.new("Frame")
	tabFrame.Size = UDim2.new(1, -20, 1, -10)
	tabFrame.Position = UDim2.new(0, 10, 0, 0)
	tabFrame.BackgroundTransparency = 1
	tabFrame.Visible = false
	tabFrame.Parent = contentArea

	local leftCol = Instance.new("ScrollingFrame")
	leftCol.Size = UDim2.new(0.5, -5, 1, 0)
	leftCol.Position = UDim2.new(0, 0, 0, 0)
	leftCol.BackgroundTransparency = 1
	leftCol.ScrollBarThickness = 2
	leftCol.ScrollBarImageColor3 = Color3.fromRGB(0, 162, 255)
	leftCol.Parent = tabFrame

	local rightCol = Instance.new("ScrollingFrame")
	rightCol.Size = UDim2.new(0.5, -5, 1, 0)
	rightCol.Position = UDim2.new(0.5, 5, 0, 0)
	rightCol.BackgroundTransparency = 1
	rightCol.ScrollBarThickness = 2
	rightCol.ScrollBarImageColor3 = Color3.fromRGB(0, 162, 255)
	rightCol.Parent = tabFrame

	local lLayout = Instance.new("UIListLayout", leftCol)
	lLayout.Padding = UDim.new(0, 10)
	local rLayout = Instance.new("UIListLayout", rightCol)
	rLayout.Padding = UDim.new(0, 10)

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -16, 0, 28)
	btn.BackgroundColor3 = Color3.fromRGB(12, 16, 26)
	btn.BackgroundTransparency = 1
	btn.Text = "   " .. name
	btn.TextColor3 = Color3.fromRGB(130, 140, 160)
	btn.Font = Enum.Font.GothamMedium
	btn.TextSize = 12
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.Parent = navList

	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)

	btn.MouseButton1Click:Connect(function()
		for _, t in pairs(tabs) do
			t.Frame.Visible = false
			t.Button.BackgroundTransparency = 1
			t.Button.TextColor3 = Color3.fromRGB(130, 140, 160)
		end
		tabFrame.Visible = true
		btn.BackgroundTransparency = 0
		btn.BackgroundColor3 = Color3.fromRGB(14, 25, 42)
		btn.TextColor3 = Color3.fromRGB(0, 162, 255)
		topTitle.Text = category .. "  >  <font color=\"#00A2FF\">" .. name .. "</font>"
	end)

	tabs[name] = {Frame = tabFrame, Button = btn, Left = leftCol, Right = rightCol}
	return tabFrame, leftCol, rightCol
end

local function createCard(parent, titleText)
	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -6, 0, 36)
	card.BackgroundColor3 = Color3.fromRGB(12, 16, 25)
	card.BackgroundTransparency = 0.25
	card.Parent = parent

	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 6)

	local cardStroke = Instance.new("UIStroke", card)
	cardStroke.Color = Color3.fromRGB(22, 28, 42)
	cardStroke.Thickness = 1

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -20, 0, 26)
	header.Position = UDim2.new(0, 12, 0, 2)
	header.BackgroundTransparency = 1
	header.Text = titleText
	header.TextColor3 = Color3.fromRGB(255, 255, 255)
	header.Font = Enum.Font.GothamBold
	header.TextSize = 11
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.Parent = card

	local cardList = Instance.new("UIListLayout")
	cardList.Padding = UDim.new(0, 6)
	cardList.HorizontalAlignment = Enum.HorizontalAlignment.Center
	cardList.Parent = card

	cardList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		card.Size = UDim2.new(1, -6, 0, cardList.AbsoluteContentSize.Y + 10)
		parent.CanvasSize = UDim2.new(0, 0, 0, parent.UIListLayout.AbsoluteContentSize.Y + 10)
	end)

	return card
end

local function addToggle(card, text, defaultState, callback)
	local container = Instance.new("Frame")
	container.Size = UDim2.new(1, -24, 0, 22)
	container.BackgroundTransparency = 1
	container.Parent = card

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.7, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(180, 190, 205)
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 11
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = container

	local switch = Instance.new("TextButton")
	switch.Size = UDim2.new(0, 32, 0, 15)
	switch.Position = UDim2.new(1, -32, 0.5, -7)
	switch.BackgroundColor3 = defaultState and Color3.fromRGB(0, 162, 255) or Color3.fromRGB(25, 32, 48)
	switch.Text = ""
	switch.Parent = container

	Instance.new("UICorner", switch).CornerRadius = UDim.new(1, 0)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 11, 0, 11)
	knob.Position = defaultState and UDim2.new(1, -13, 0.5, -5) or UDim2.new(0, 2, 0.5, -5)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.Parent = switch

	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local state = defaultState
	switch.MouseButton1Click:Connect(function()
		state = not state
		switch.BackgroundColor3 = state and Color3.fromRGB(0, 162, 255) or Color3.fromRGB(25, 32, 48)
		knob.Position = state and UDim2.new(1, -13, 0.5, -5) or UDim2.new(0, 2, 0.5, -5)
		callback(state)
	end)
end

local function addSlider(card, text, minVal, maxVal, defaultVal, callback)
	local container = Instance.new("Frame")
	container.Size = UDim2.new(1, -24, 0, 34)
	container.BackgroundTransparency = 1
	container.Parent = card

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.6, 0, 0, 15)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(180, 190, 205)
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 11
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = container

	local valLabel = Instance.new("TextLabel")
	valLabel.Size = UDim2.new(0.4, 0, 0, 15)
	valLabel.Position = UDim2.new(0.6, 0, 0, 0)
	valLabel.BackgroundTransparency = 1
	valLabel.Text = string.format("%.2f", defaultVal)
	valLabel.TextColor3 = Color3.fromRGB(0, 162, 255)
	valLabel.Font = Enum.Font.GothamBold
	valLabel.TextSize = 11
	valLabel.TextXAlignment = Enum.TextXAlignment.Right
	valLabel.Parent = container

	local track = Instance.new("Frame")
	track.Size = UDim2.new(1, 0, 0, 4)
	track.Position = UDim2.new(0, 0, 0, 20)
	track.BackgroundColor3 = Color3.fromRGB(25, 32, 48)
	track.BorderSizePixel = 0
	track.Parent = container

	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

	local fill = Instance.new("Frame")
	local pct = math.clamp((defaultVal - minVal) / (maxVal - minVal), 0, 1)
	fill.Size = UDim2.new(pct, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(0, 162, 255)
	fill.BorderSizePixel = 0
	fill.Parent = track

	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

	local knob = Instance.new("TextButton")
	knob.Size = UDim2.new(0, 10, 0, 10)
	knob.Position = UDim2.new(pct, -5, 0.5, -5)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.Text = ""
	knob.Parent = track

	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	local dragging = false
	local function updateInput(input)
		local posX = math.clamp(input.Position.X - track.AbsolutePosition.X, 0, track.AbsoluteSize.X)
		local percent = posX / track.AbsoluteSize.X
		local val = minVal + (maxVal - minVal) * percent
		fill.Size = UDim2.new(percent, 0, 1, 0)
		knob.Position = UDim2.new(percent, -5, 0.5, -5)
		valLabel.Text = string.format("%.2f", val)
		callback(val)
	end

	knob.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true end
	end)
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true updateInput(input) end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then updateInput(input) end
	end)
end

local function addButton(card, text, callback)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -24, 0, 26)
	btn.BackgroundColor3 = Color3.fromRGB(0, 162, 255)
	btn.BackgroundTransparency = 0.1
	btn.Text = text:upper()
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 10
	btn.Parent = card

	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
	btn.MouseButton1Click:Connect(callback)
end

local function addTextBox(card, placeholderText, defaultText, callback)
	local container = Instance.new("Frame")
	container.Size = UDim2.new(1, -24, 0, 26)
	container.BackgroundTransparency = 1
	container.Parent = card

	local box = Instance.new("TextBox")
	box.Size = UDim2.new(1, 0, 1, 0)
	box.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
	box.BackgroundTransparency = 0.2
	box.Text = defaultText
	box.PlaceholderText = placeholderText
	box.TextColor3 = Color3.fromRGB(220, 230, 245)
	box.PlaceholderColor3 = Color3.fromRGB(100, 110, 130)
	box.Font = Enum.Font.GothamMedium
	box.TextSize = 11
	box.Parent = container

	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 5)
	local boxStroke = Instance.new("UIStroke", box)
	boxStroke.Color = Color3.fromRGB(30, 40, 60)
	boxStroke.Thickness = 1

	box.FocusLost:Connect(function(enterPressed)
		callback(box.Text)
	end)
end

-- === 7. НАПОЛНЕНИЕ ВКЛАДОК ===
addCategoryHeader("Visuals")

-- 1. SELF CHAMS
local _, chamsL, chamsR = createTab("Self Chams", "Visuals")
local cChamsMain = createCard(chamsL, "Main Settings")
addToggle(cChamsMain, "Enable Self Chams", false, function(s) chamsSettings.Enabled = s updateChams() end)
addToggle(cChamsMain, "See Through Walls", true, function(s) chamsSettings.AlwaysOnTop = s updateChams() end)
addSlider(cChamsMain, "Fill Transparency", 0, 1, chamsSettings.FillTransparency, function(v) chamsSettings.FillTransparency = v updateChams() end)
addSlider(cChamsMain, "Outline Transparency", 0, 1, chamsSettings.OutlineTransparency, function(v) chamsSettings.OutlineTransparency = v updateChams() end)

local cChamsFill = createCard(chamsR, "Fill Color (RGB)")
local fR, fG, fB = 0, 162, 255
local function uFill() chamsSettings.FillColor = Color3.fromRGB(fR, fG, fB) updateChams() end
addSlider(cChamsFill, "Red", 0, 255, fR, function(v) fR = v uFill() end)
addSlider(cChamsFill, "Green", 0, 255, fG, function(v) fG = v uFill() end)
addSlider(cChamsFill, "Blue", 0, 255, fB, function(v) fB = v uFill() end)

local cChamsOut = createCard(chamsR, "Outline Color (RGB)")
local oR, oG, oB = 255, 255, 255
local function uOut() chamsSettings.OutlineColor = Color3.fromRGB(oR, oG, oB) updateChams() end
addSlider(cChamsOut, "Red", 0, 255, oR, function(v) oR = v uOut() end)
addSlider(cChamsOut, "Green", 0, 255, oG, function(v) oG = v uOut() end)
addSlider(cChamsOut, "Blue", 0, 255, oB, function(v) oB = v uOut() end)

-- 2. FOOTPRINTS & TRAILS
local _, footL, footR = createTab("Footprints", "Visuals")
local cFootMain = createCard(footL, "Main Settings")
addToggle(cFootMain, "Enable Shindo Trail", false, function(s)
	footprintsSettings.Enabled = s
	updateTrailsState()
	if s and player.Character then
		setupCharacterTrails(player.Character)
	end
end)
addSlider(cFootMain, "Trail Width", 0.1, 2, footprintsSettings.Width, function(v)
	footprintsSettings.Width = v
	updateTrailsState()
end)
addSlider(cFootMain, "Lifetime (Seconds)", 0.2, 3, footprintsSettings.Lifetime, function(v)
	footprintsSettings.Lifetime = v
	updateTrailsState()
end)

local cFootColor = createCard(footR, "Trail Color (RGB)")
local fpR, fpG, fpB = 0, 162, 255
local function uFootColor()
	footprintsSettings.Color = Color3.fromRGB(fpR, fpG, fpB)
	updateTrailsState()
end
addSlider(cFootColor, "Red", 0, 255, fpR, function(v) fpR = v uFootColor() end)
addSlider(cFootColor, "Green", 0, 255, fpG, function(v) fpG = v uFootColor() end)
addSlider(cFootColor, "Blue", 0, 255, fpB, function(v) fpB = v uFootColor() end)

-- 3. WORLD & FOG
local _, worldL, worldR = createTab("World & Fog", "Visuals")

local cFog = createCard(worldL, "Fog Settings")
local fogR, fogG, fogB = 191, 191, 191
local function uFogColor() Lighting.FogColor = Color3.fromRGB(fogR, fogG, fogB) end
addSlider(cFog, "Start Distance", 0, 1000, Lighting.FogStart, function(v) Lighting.FogStart = v end)
addSlider(cFog, "End Distance", 10, 5000, Lighting.FogEnd, function(v) Lighting.FogEnd = v end)
addSlider(cFog, "Fog Color (R)", 0, 255, fogR, function(v) fogR = v uFogColor() end)
addSlider(cFog, "Fog Color (G)", 0, 255, fogG, function(v) fogG = v uFogColor() end)
addSlider(cFog, "Fog Color (B)", 0, 255, fogB, function(v) fogB = v uFogColor() end)

local cAtmosphere = createCard(worldR, "Sky & Atmosphere Color")
local skyR, skyG, skyB = 199, 210, 220
local function uSkyColor()
	atmosphere.Color = Color3.fromRGB(skyR, skyG, skyB)
	atmosphere.Decay = Color3.fromRGB(skyR, skyG, skyB)
end
addSlider(cAtmosphere, "Sky Density", 0, 1, atmosphere.Density, function(v) atmosphere.Density = v end)
addSlider(cAtmosphere, "Sky Color (R)", 0, 255, skyR, function(v) skyR = v uSkyColor() end)
addSlider(cAtmosphere, "Sky Color (G)", 0, 255, skyG, function(v) skyG = v uSkyColor() end)
addSlider(cAtmosphere, "Sky Color (B)", 0, 255, skyB, function(v) skyB = v uSkyColor() end)

local cCam = createCard(worldL, "Camera Options")
addSlider(cCam, "Field of View", 30, 120, camera.FieldOfView, function(v) camera.FieldOfView = v end)

-- 4. POST EFFECTS
local _, fxL, fxR = createTab("Post Effects", "Visuals")
local cBloom = createCard(fxL, "Bloom Effect")
local bloomR, bloomG, bloomB = 255, 255, 255
local function uBloomTint() Lighting.ColorShift_Top = Color3.fromRGB(bloomR, bloomG, bloomB) end
addToggle(cBloom, "Enable Bloom", bloom.Enabled, function(s) bloom.Enabled = s end)
addSlider(cBloom, "Intensity", 0, 10, bloom.Intensity, function(v) bloom.Intensity = v end)
addSlider(cBloom, "Size", 0, 56, bloom.Size, function(v) bloom.Size = v end)
addSlider(cBloom, "Threshold", 0, 5, bloom.Threshold, function(v) bloom.Threshold = v end)
addSlider(cBloom, "Tint (R)", 0, 255, bloomR, function(v) bloomR = v uBloomTint() end)
addSlider(cBloom, "Tint (G)", 0, 255, bloomG, function(v) bloomG = v uBloomTint() end)
addSlider(cBloom, "Tint (B)", 0, 255, bloomB, function(v) bloomB = v uBloomTint() end)

local cDOF = createCard(fxL, "Depth of Field (DOF)")
addToggle(cDOF, "Enable DOF", dof.Enabled, function(s) dof.Enabled = s end)
addSlider(cDOF, "Focus Distance", 0, 100, dof.FocusDistance, function(v) dof.FocusDistance = v end)
addSlider(cDOF, "In Focus Radius", 0, 50, dof.InFocusRadius, function(v) dof.InFocusRadius = v end)
addSlider(cDOF, "Near Intensity", 0, 1, dof.NearIntensity, function(v) dof.NearIntensity = v end)
addSlider(cDOF, "Far Intensity", 0, 1, dof.FarIntensity, function(v) dof.FarIntensity = v end)

local cCC = createCard(fxR, "Color Correction")
local tintR, tintG, tintB = 255, 255, 255
local function uTint() cc.TintColor = Color3.fromRGB(tintR, tintG, tintB) end
addToggle(cCC, "Enable ColorCorrection", cc.Enabled, function(s) cc.Enabled = s end)
addSlider(cCC, "Contrast", -1, 1, cc.Contrast, function(v) cc.Contrast = v end)
addSlider(cCC, "Saturation", -1, 2, cc.Saturation, function(v) cc.Saturation = v end)
addSlider(cCC, "World Tint (R)", 0, 255, tintR, function(v) tintR = v uTint() end)
addSlider(cCC, "World Tint (G)", 0, 255, tintG, function(v) tintG = v uTint() end)
addSlider(cCC, "World Tint (B)", 0, 255, tintB, function(v) tintB = v uTint() end)

-- 5. WEATHER
local _, weathL, weathR = createTab("Weather", "Visuals")
local cSnow = createCard(weathL, "Snow System")
local snowR, snowG, snowB = 255, 255, 255
local function uSnowColor() snowEmitter.Color = ColorSequence.new(Color3.fromRGB(snowR, snowG, snowB)) end
addToggle(cSnow, "Enable Snow", false, function(s)
	snowEmitter.Enabled = s
	if s and snowEmitter.Rate == 0 then snowEmitter.Rate = 200 end
end)
addSlider(cSnow, "Snow Rate", 30, 800, 200, function(v) snowEmitter.Rate = v end)
addSlider(cSnow, "Snow Speed", 1, 30, 10, function(v) snowEmitter.Speed = NumberRange.new(v, v + 5) end)
addSlider(cSnow, "Glow Emission", 0, 2, snowEmitter.LightEmission, function(v) snowEmitter.LightEmission = v end)
addSlider(cSnow, "Color (R)", 0, 255, snowR, function(v) snowR = v uSnowColor() end)
addSlider(cSnow, "Color (G)", 0, 255, snowG, function(v) snowG = v uSnowColor() end)
addSlider(cSnow, "Color (B)", 0, 255, snowB, function(v) snowB = v uSnowColor() end)

local cRain = createCard(weathR, "Rain System")
addToggle(cRain, "Enable Rain", false, function(s)
	rainEmitter.Enabled = s
	if s and rainEmitter.Rate == 0 then rainEmitter.Rate = 300 end
end)
addSlider(cRain, "Rain Rate", 50, 1000, 300, function(v) rainEmitter.Rate = v end)

addCategoryHeader("Miscellaneous")

-- 6. WORLD PAINTER
local _, miscL, _ = createTab("World Painter", "Miscellaneous")
local cPainter = createCard(miscL, "Wall Color Painter")
local wR, wG, wB = 255, 255, 255
addSlider(cPainter, "Color (R)", 0, 255, wR, function(v) wR = v end)
addSlider(cPainter, "Color (G)", 0, 255, wG, function(v) wG = v end)
addSlider(cPainter, "Color (B)", 0, 255, wB, function(v) wB = v end)
addButton(cPainter, "PAINT ALL WALLS", function()
	local targetColor = Color3.fromRGB(wR, wG, wB)
	for _, obj in pairs(Workspace:GetDescendants()) do
		if obj:IsA("BasePart") and not obj.Parent:FindFirstChildOfClass("Humanoid") then
			obj.Color = targetColor
		end
	end
end)

-- 7. SOUNDBOARD
local _, soundL, soundR = createTab("Soundboard", "Miscellaneous")

local cSoundControl = createCard(soundL, "Player Controls")
addButton(cSoundControl, "PLAY MUSIC", function()
	if bgSound.SoundId ~= "" then
		bgSound:Play()
	end
end)
addButton(cSoundControl, "STOP MUSIC", function()
	bgSound:Stop()
end)
addSlider(cSoundControl, "Volume", 0, 10, bgSound.Volume, function(v)
	bgSound.Volume = v
end)
addSlider(cSoundControl, "Pitch / Speed", 0.1, 3, bgSound.PlaybackSpeed, function(v)
	bgSound.PlaybackSpeed = v
end)

local cCustomSound = createCard(soundL, "Custom Sound ID")
addTextBox(cCustomSound, "Enter Sound ID...", "", function(txt)
	local cleanId = txt:match("%d+")
	if cleanId then
		bgSound.SoundId = "rbxassetid://" .. cleanId
		updateTrackTitle(cleanId)
	end
end)

local cPresets = createCard(soundR, "Music Presets")
addButton(cPresets, "Cyberpunk Chill", function()
	bgSound.SoundId = "rbxassetid://1837849280"
	updateTrackTitle("1837849280")
	bgSound:Play()
end)
addButton(cPresets, "Phonk Beat", function()
	bgSound.SoundId = "rbxassetid://9043887091"
	updateTrackTitle("9043887091")
	bgSound:Play()
end)
addButton(cPresets, "Ambient Relax", function()
	bgSound.SoundId = "rbxassetid://1837851042"
	updateTrackTitle("1837851042")
	bgSound:Play()
end)

addCategoryHeader("Settings")

-- === 8. СИСТЕМА КОНФИГУРАЦИЙ (CONFIGS) С ПУТЕМ C:\never ===
local _, configL, configR = createTab("Configs", "Settings")

local configName = "default"
local selectedConfigFileName = ""

local cConfigInput = createCard(configL, "Config Management")
addTextBox(cConfigInput, "New Config Name...", "default", function(txt)
	if txt ~= "" then
		configName = txt
	end
end)

addButton(cConfigInput, "SAVE CONFIG", function()
	if not writefile then return end
	pcall(function()
		if not isfolder or not isfolder(folderName) then
			if makefolder then makefolder(folderName) end
		end
	end)
	
	local data = {
		Chams = chamsSettings,
		Footprints = footprintsSettings,
		Watermark = {
			Enabled = watermarkSettings.Enabled,
			ShowUser = watermarkSettings.ShowUser,
			ShowFPS = watermarkSettings.ShowFPS,
			ShowPing = watermarkSettings.ShowPing,
			ShowTime = watermarkSettings.ShowTime,
		},
		Fog = {
			Start = Lighting.FogStart,
			End = Lighting.FogEnd,
			R = fogR, G = fogG, B = fogB
		}
	}
	local success, encoded = pcall(function()
		return HttpService:JSONEncode(data)
	end)
	if success then
		writefile(folderName .. "/" .. configName .. ".json", encoded)
	end
end)

-- Карточка со списком конфигов для загрузки
local cConfigListCard = createCard(configR, "Saved Configs List")
local listScroll = Instance.new("ScrollingFrame")
listScroll.Size = UDim2.new(1, -24, 0, 120)
listScroll.BackgroundTransparency = 1
listScroll.ScrollBarThickness = 2
listScroll.ScrollBarImageColor3 = Color3.fromRGB(0, 162, 255)
listScroll.Parent = cConfigListCard

local listLayout = Instance.new("UIListLayout", listScroll)
listLayout.Padding = UDim.new(0, 4)

local function refreshConfigList()
	for _, child in pairs(listScroll:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	if not listfiles then return end
	local success, files = pcall(function() return listfiles(folderName) end)
	if not success or not files then return end

	for _, filePath in pairs(files) do
		local fileName = filePath:match("([^/\\]+)$") or filePath
		if fileName:match("%.json$") then
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, 0, 0, 24)
			btn.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
			btn.BackgroundTransparency = 0.2
			btn.Text = "  " .. fileName:gsub("%.json$", "")
			btn.TextColor3 = Color3.fromRGB(200, 210, 225)
			btn.Font = Enum.Font.GothamMedium
			btn.TextSize = 11
			btn.TextXAlignment = Enum.TextXAlignment.Left
			btn.Parent = listScroll

			Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 4)

			btn.MouseButton1Click:Connect(function()
				selectedConfigFileName = fileName:gsub("%.json$", "")
				for _, b in pairs(listScroll:GetChildren()) do
					if b:IsA("TextButton") then
						b.BackgroundColor3 = Color3.fromRGB(18, 24, 38)
					end
				end
				btn.BackgroundColor3 = Color3.fromRGB(0, 162, 255)
			end)
		end
	end
	listScroll.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + 5)
end

addButton(cConfigListCard, "RELOAD LIST", function()
	refreshConfigList()
end)

addButton(cConfigListCard, "LOAD SELECTED CONFIG", function()
	if selectedConfigFileName == "" or not readfile or not isfile then return end
	local filePath = folderName .. "/" .. selectedConfigFileName .. ".json"
	if isfile(filePath) then
		local success, decoded = pcall(function()
			return HttpService:JSONDecode(readfile(filePath))
		end)
		if success and decoded then
			if decoded.Chams then
				chamsSettings = decoded.Chams
				updateChams()
			end
			if decoded.Footprints then
				footprintsSettings = decoded.Footprints
				updateTrailsState()
			end
		end
	end
end)

task.spawn(function()
	task.wait(1)
	refreshConfigList()
end)

-- 9. WATERMARK CUSTOMIZATION
local _, wmL, wmR = createTab("Watermark", "Settings")

local cWmMain = createCard(wmL, "General Settings")
addToggle(cWmMain, "Enable Main Watermark", watermarkSettings.Enabled, function(s)
	watermarkSettings.Enabled = s
	wmFrame.Visible = s
end)
addToggle(cWmMain, "Enable Music Watermark", true, function(s)
	musicWmFrame.Visible = s
end)
addToggle(cWmMain, "Show Username", watermarkSettings.ShowUser, function(s) watermarkSettings.ShowUser = s end)
addToggle(cWmMain, "Show FPS", watermarkSettings.ShowFPS, function(s) watermarkSettings.ShowFPS = s end)
addToggle(cWmMain, "Show Ping", watermarkSettings.ShowPing, function(s) watermarkSettings.ShowPing = s end)
addToggle(cWmMain, "Show Time", watermarkSettings.ShowTime, function(s) watermarkSettings.ShowTime = s end)

local cWmColor = createCard(wmR, "Accent Color (RGB)")
local wmR_Val, wmG_Val, wmB_Val = 0, 162, 255
local function updateWmAccent()
	watermarkSettings.AccentColor = Color3.fromRGB(wmR_Val, wmG_Val, wmB_Val)
	wmStroke.Color = watermarkSettings.AccentColor
	musicWmStroke.Color = watermarkSettings.AccentColor
	keysStroke.Color = watermarkSettings.AccentColor
end
addSlider(cWmColor, "Red", 0, 255, wmR_Val, function(v) wmR_Val = v updateWmAccent() end)
addSlider(cWmColor, "Green", 0, 255, wmG_Val, function(v) wmG_Val = v updateWmAccent() end)
addSlider(cWmColor, "Blue", 0, 255, wmB_Val, function(v) wmB_Val = v updateWmAccent() end)

-- Открываем первую вкладку по умолчанию
tabs["Self Chams"].Button.MouseButton1Click:Fire()

-- Переключение видимости меню на RightShift или Insert
UserInputService.InputBegan:Connect(function(input, gpe)
	if not gpe then
		if input.KeyCode == Enum.KeyCode.RightShift or input.KeyCode == Enum.KeyCode.Insert then
			mainFrame.Visible = not mainFrame.Visible
		end
	end
end)