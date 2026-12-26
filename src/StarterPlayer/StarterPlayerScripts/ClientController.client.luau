-- ClientController.client.luau
-- واجهة نظيفة تماماً (بدون شريط مهمات أعلى اليسار وبدون تعليمات بالأسفل) + تحكم الأسلحة ورمي الأغراض

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()

local remotes = ReplicatedStorage:WaitForChild("GameRemotes")
local StateUpdate = remotes:WaitForChild("StateUpdate")
local WeaponFire = remotes:WaitForChild("WeaponFire")
local DropItem = remotes:WaitForChild("DropItem")
local RestartRound = remotes:WaitForChild("RestartRound")
local ToastMessage = remotes:WaitForChild("ToastMessage")
local TracerFX = remotes:WaitForChild("TracerFX")

-- ===== بناء واجهة نظيفة (أعلى المنتصف فقط — لا يوجد أي شيء أعلى اليسار ولا في الأسفل) =====
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CleanShelterHUD"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.Parent = player:WaitForChild("PlayerGui")

-- شريط علوي أنيق في المنتصف فقط
local topBar = Instance.new("Frame")
topBar.Name = "TopCenterBar"
topBar.AnchorPoint = Vector2.new(0.5, 0)
topBar.Position = UDim2.new(0.5, 0, 0, 14)
topBar.Size = UDim2.new(0, 520, 0, 54)
topBar.BackgroundColor3 = Color3.fromRGB(16, 20, 28)
topBar.BackgroundTransparency = 0.18
topBar.BorderSizePixel = 0
topBar.Parent = screenGui

local topCorner = Instance.new("UICorner")
topCorner.CornerRadius = UDim.new(0, 14)
topCorner.Parent = topBar

local topStroke = Instance.new("UIStroke")
topStroke.Color = Color3.fromRGB(70, 90, 120)
topStroke.Thickness = 1.4
topStroke.Parent = topBar

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.Padding = UDim.new(0, 10)
layout.Parent = topBar

local function makeBadge(width, text, textColor)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(0, width, 0, 36)
	f.BackgroundColor3 = Color3.fromRGB(28, 34, 46)
	f.BorderSizePixel = 0
	f.Parent = topBar

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 9)
	c.Parent = f

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -6, 1, 0)
	lbl.Position = UDim2.new(0, 3, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 14
	lbl.TextColor3 = textColor or Color3.fromRGB(245, 248, 255)
	lbl.Text = text
	lbl.Parent = f

	return f, lbl
end

local _, timerLabel = makeBadge(78, "03:00", Color3.fromRGB(255, 220, 95))
local wifeFrame, wifeLabel = makeBadge(78, "الزوجة", Color3.fromRGB(255, 130, 165))
local sonFrame, sonLabel = makeBadge(70, "الولد", Color3.fromRGB(120, 195, 255))
local daughterFrame, daughterLabel = makeBadge(70, "البنت", Color3.fromRGB(240, 165, 255))
local _, carryLabel = makeBadge(92, "الحمل: 0/3", Color3.fromRGB(95, 230, 255))
local _, shelterLabel = makeBadge(76, "الملجأ: 0", Color3.fromRGB(140, 255, 175))

-- إشعار قصير يختفي تلقائياً أسفل الشريط العلوي
local toastLabel = Instance.new("TextLabel")
toastLabel.Name = "Toast"
toastLabel.AnchorPoint = Vector2.new(0.5, 0)
toastLabel.Position = UDim2.new(0.5, 0, 0, 76)
toastLabel.Size = UDim2.new(0, 440, 0, 36)
toastLabel.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
toastLabel.BackgroundTransparency = 1
toastLabel.TextTransparency = 1
toastLabel.Font = Enum.Font.GothamBold
toastLabel.TextSize = 15
toastLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
toastLabel.Text = ""
toastLabel.Parent = screenGui

local toastCorner = Instance.new("UICorner")
toastCorner.CornerRadius = UDim.new(0, 10)
toastCorner.Parent = toastLabel

local toastToken = 0
ToastMessage.OnClientEvent:Connect(function(msg, color)
	toastToken += 1
	local myToken = toastToken
	toastLabel.Text = msg
	toastLabel.TextColor3 = color or Color3.fromRGB(255, 255, 255)
	toastLabel.BackgroundTransparency = 0.2
	toastLabel.TextTransparency = 0

	task.delay(2.4, function()
		if myToken == toastToken then
			TweenService:Create(toastLabel, TweenInfo.new(0.35), {
				BackgroundTransparency = 1,
				TextTransparency = 1,
			}):Play()
		end
	end)
end)

-- شاشة الفوز / الخسارة (تظهر فقط عند انتهاء الجولة)
local endOverlay = Instance.new("Frame")
endOverlay.Name = "EndOverlay"
endOverlay.AnchorPoint = Vector2.new(0.5, 0.5)
endOverlay.Position = UDim2.new(0.5, 0, 0.5, 0)
endOverlay.Size = UDim2.new(0, 420, 0, 240)
endOverlay.BackgroundColor3 = Color3.fromRGB(18, 22, 32)
endOverlay.BackgroundTransparency = 0.08
endOverlay.Visible = false
endOverlay.Parent = screenGui

local endCorner = Instance.new("UICorner")
endCorner.CornerRadius = UDim.new(0, 18)
endCorner.Parent = endOverlay

local endStroke = Instance.new("UIStroke")
endStroke.Color = Color3.fromRGB(80, 235, 145)
endStroke.Thickness = 2
endStroke.Parent = endOverlay

local endTitle = Instance.new("TextLabel")
endTitle.Size = UDim2.new(1, -24, 0, 56)
endTitle.Position = UDim2.new(0, 12, 0, 20)
endTitle.BackgroundTransparency = 1
endTitle.Font = Enum.Font.GothamBlack
endTitle.TextSize = 28
endTitle.TextColor3 = Color3.fromRGB(90, 255, 150)
endTitle.Text = "فزت! أنقذت العائلة!"
endTitle.Parent = endOverlay

local endStats = Instance.new("TextLabel")
endStats.Size = UDim2.new(1, -24, 0, 66)
endStats.Position = UDim2.new(0, 12, 0, 82)
endStats.BackgroundTransparency = 1
endStats.Font = Enum.Font.GothamMedium
endStats.TextSize = 16
endStats.TextColor3 = Color3.fromRGB(220, 230, 245)
endStats.TextWrapped = true
endStats.Text = ""
endStats.Parent = endOverlay

local replayBtn = Instance.new("TextButton")
replayBtn.AnchorPoint = Vector2.new(0.5, 1)
replayBtn.Position = UDim2.new(0.5, 0, 1, -22)
replayBtn.Size = UDim2.new(0, 200, 0, 46)
replayBtn.BackgroundColor3 = Color3.fromRGB(52, 195, 115)
replayBtn.Font = Enum.Font.GothamBold
replayBtn.TextSize = 18
replayBtn.TextColor3 = Color3.fromRGB(15, 22, 18)
replayBtn.Text = "العب مجدداً"
replayBtn.Parent = endOverlay

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 11)
btnCorner.Parent = replayBtn

replayBtn.MouseButton1Click:Connect(function()
	endOverlay.Visible = false
	RestartRound:FireServer()
end)

-- تحديث الحالة من السيرفر
local function styleFamilyBadge(frame, label, name, saved)
	if saved then
		frame.BackgroundColor3 = Color3.fromRGB(32, 110, 64)
		label.TextColor3 = Color3.fromRGB(185, 255, 205)
		label.Text = "✓ " .. name
	else
		frame.BackgroundColor3 = Color3.fromRGB(28, 34, 46)
		label.TextColor3 = Color3.fromRGB(235, 235, 245)
		label.Text = name
	end
end

StateUpdate.OnClientEvent:Connect(function(state)
	local mins = math.floor(state.TimeLeft / 60)
	local secs = state.TimeLeft % 60
	timerLabel.Text = string.format("%02d:%02d", mins, secs)

	styleFamilyBadge(wifeFrame, wifeLabel, "الزوجة", state.FamilySaved.Wife)
	styleFamilyBadge(sonFrame, sonLabel, "الولد", state.FamilySaved.Son)
	styleFamilyBadge(daughterFrame, daughterLabel, "البنت", state.FamilySaved.Daughter)

	carryLabel.Text = string.format("الحمل: %d/%d", state.CarryCount, state.MaxCarry)
	shelterLabel.Text = string.format("الملجأ: %d", state.SuppliesSaved)

	if state.Result == "Win" then
		endOverlay.Visible = true
		endStroke.Color = Color3.fromRGB(80, 245, 145)
		endTitle.TextColor3 = Color3.fromRGB(90, 255, 150)
		endTitle.Text = "مبروك! وصلت العائلة للملجأ!"
		endStats.Text = string.format("أغراض في الملجأ: %d  |  زومبي تم القضاء عليهم: %d", state.SuppliesSaved, state.ZombiesKilled)
	elseif state.Result == "Lose" then
		endOverlay.Visible = true
		endStroke.Color = Color3.fromRGB(245, 85, 85)
		endTitle.TextColor3 = Color3.fromRGB(255, 110, 110)
		endTitle.Text = "انتهى الوقت!"
		endStats.Text = "حاول مجدداً وأدخل الزوجة والولد والبنت إلى الملجأ بأسرع وقت."
	else
		endOverlay.Visible = false
	end
end)

-- تأثير طلقة مضيئة (Tracer)
TracerFX.OnClientEvent:Connect(function(startPos, endPos, color)
	local dist = (endPos - startPos).Magnitude
	if dist < 0.2 then return end
	local beam = Instance.new("Part")
	beam.Anchored = true
	beam.CanCollide = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = color or Color3.fromRGB(255, 220, 90)
	beam.Size = Vector3.new(0.12, 0.12, dist)
	beam.CFrame = CFrame.lookAt(startPos, endPos) * CFrame.new(0, 0, -dist / 2)
	beam.Parent = workspace
	Debris:AddItem(beam, 0.08)
end)

-- إطلاق النار بالضغط بالماوس + رمي الغرض/السلاح بزر G
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end

	if input.KeyCode == Enum.KeyCode.G then
		DropItem:FireServer()
		return
	end

	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		local char = player.Character
		if not char then return end
		local tool = char:FindFirstChildWhichIsA("Tool")
		if not tool then return end
		local weaponId = tool:GetAttribute("WeaponId")
		if not weaponId then return end
		WeaponFire:FireServer(weaponId, mouse.Hit.Position)
	end
end)
