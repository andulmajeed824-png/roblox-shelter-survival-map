-- GameManager.server.luau
-- إدارة كاملة للعبة: الإنقاذ (الزوجة/الولد/البنت)، حد حمل 3 أشياء وتفريغها بالملجأ، الأسلحة، الرمي على الأرض، والزومبي

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local ModelBuilder = require(script.Parent:WaitForChild("ModelBuilder"))

-- إعداد RemoteEvents
local remotes = ReplicatedStorage:FindFirstChild("GameRemotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "GameRemotes"
	remotes.Parent = ReplicatedStorage
end

local function ensureRemote(name)
	local r = remotes:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotes
	end
	return r
end

local StateUpdate = ensureRemote("StateUpdate")
local WeaponFire = ensureRemote("WeaponFire")
local DropItem = ensureRemote("DropItem")
local RestartRound = ensureRemote("RestartRound")
local ToastMessage = ensureRemote("ToastMessage")
local TracerFX = ensureRemote("TracerFX")

-- مجلدات العالم الديناميكية
local itemsFolder, zombiesFolder, shelterDepositedFolder, dropZone
local roundState = {
	Active = false,
	TimeLeft = GameConfig.ROUND_DURATION,
	FamilySaved = { Wife = false, Son = false, Daughter = false },
	SuppliesSaved = 0,
	ZombiesKilled = 0,
	Result = nil, -- "Win" | "Lose" | nil
}

-- مخزون الحمل لكل لاعب (الحد الأقصى 3 أشياء)
local playerCarry = {} -- [player] = { { Type="Supply"|"Family", Id=..., Name=..., Data=... }, ... }
local playerCooldowns = {} -- [player] = tick()
local playerDepositLock = {} -- [player] = tick()

local function getCarryList(player)
	if not playerCarry[player] then
		playerCarry[player] = {}
	end
	return playerCarry[player]
end

local function broadcastState()
	for _, player in ipairs(Players:GetPlayers()) do
		local carry = getCarryList(player)
		local carryNames = {}
		for _, item in ipairs(carry) do
			table.insert(carryNames, item.Name)
		end
		StateUpdate:FireClient(player, {
			Active = roundState.Active,
			TimeLeft = math.max(0, math.ceil(roundState.TimeLeft)),
			FamilySaved = roundState.FamilySaved,
			SuppliesSaved = roundState.SuppliesSaved,
			ZombiesKilled = roundState.ZombiesKilled,
			CarryCount = #carry,
			MaxCarry = GameConfig.MAX_CARRY_ITEMS,
			CarryNames = carryNames,
			Result = roundState.Result,
		})
	end
end

-- إيجاد نقطة الأرض بدقة بالرايكاست عشان الغرض المرمي يثبت على الأرض بوضوح
local function findGroundPosition(originPos, ignoreList)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignoreList or {}
	local res = workspace:Raycast(originPos + Vector3.new(0, 4, 0), Vector3.new(0, -20, 0), params)
	if res then
		return res.Position
	end
	return Vector3.new(originPos.X, 0.5, originPos.Z)
end

-- منح اللاعب سلاح Tool محسّن
local function giveWeaponTool(player, weaponId)
	local def = GameConfig.WEAPONS[weaponId]
	if not def then return end

	local tool = Instance.new("Tool")
	tool.Name = def.ArabicName
	tool:SetAttribute("WeaponId", weaponId)
	tool.RequiresHandle = true
	tool.CanBeDropped = false -- نتحكم بالرمي عبر زر G لوضع السلاح بشكل واضح على الأرض

	ModelBuilder.BuildWeaponGeometry(def, tool, true)

	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		tool.Parent = backpack
	end
	return tool
end

-- ربط زر الالتقاط للأغراض المرمية على الأرض
local function bindGroundItemPrompt(model)
	local primary = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if not primary then return end
	local prompt = primary:FindFirstChild("PickupPrompt")
	if not prompt then return end

	prompt.Triggered:Connect(function(player)
		if not roundState.Active or not model.Parent then return end
		local itemType = model:GetAttribute("ItemType")

		if itemType == "Weapon" then
			local weaponId = model:GetAttribute("WeaponId")
			local def = GameConfig.WEAPONS[weaponId]
			if not def then return end
			model:Destroy()
			giveWeaponTool(player, weaponId)
			ToastMessage:FireClient(player, "تم التقاط السلاح: " .. def.ArabicName, Color3.fromRGB(255, 200, 70))
			return
		end

		local carry = getCarryList(player)
		if #carry >= GameConfig.MAX_CARRY_ITEMS then
			ToastMessage:FireClient(player, "يدك ممتلئة (3/3)! فرّغ الأغراض في الملجأ أولاً", Color3.fromRGB(255, 95, 95))
			return
		end

		if itemType == "Family" then
			local familyId = model:GetAttribute("FamilyId")
			local displayName = model:GetAttribute("DisplayName")
			table.insert(carry, {
				Type = "Family",
				Id = familyId,
				Name = displayName,
			})
			model:Destroy()
			ToastMessage:FireClient(player, "تحمل الآن: " .. displayName .. " — أسرع إلى الملجأ!", Color3.fromRGB(80, 255, 145))
			broadcastState()
		elseif itemType == "Supply" then
			local supplyId = model:GetAttribute("SupplyId")
			local displayName = model:GetAttribute("DisplayName")
			table.insert(carry, {
				Type = "Supply",
				Id = supplyId,
				Name = displayName,
			})
			model:Destroy()
			ToastMessage:FireClient(player, "تم حمل: " .. displayName .. " (" .. tostring(#carry) .. "/3)", Color3.fromRGB(90, 225, 255))
			broadcastState()
		end
	end)
end

-- وضع فرد العائلة بشكل آمن وواقف داخل الملجأ بعد إنقاذه
local function placeRescuedFamilyInShelter(familyId)
	local memberDef
	for _, m in ipairs(GameConfig.FAMILY_MEMBERS) do
		if m.Id == familyId then
			memberDef = m
			break
		end
	end
	if not memberDef then return end

	local savedIndex = 0
	if familyId == "Wife" then savedIndex = -1
	elseif familyId == "Son" then savedIndex = 0
	else savedIndex = 1 end

	local model = ModelBuilder.CreateFamilyMember(memberDef, shelterDepositedFolder)
	local primary = model.PrimaryPart
	if primary then
		local prompt = primary:FindFirstChild("PickupPrompt")
		if prompt then prompt:Destroy() end
		local hl = model:FindFirstChild("GroundHighlight")
		if hl then hl:Destroy() end
		local tag = primary:FindFirstChild("ItemTag")
		if tag then
			local label = tag:FindFirstChildWhichIsA("TextLabel", true)
			if label then
				label.Text = memberDef.ArabicName .. " (بأمان)"
				label.TextColor3 = Color3.fromRGB(95, 255, 150)
			end
		end
	end
	-- وقفة طبيعية آمنة داخل الملجأ
	local standPos = GameConfig.SHELTER_CENTER + Vector3.new(savedIndex * 5, 1.2 * (memberDef.Scale or 1), -4.5)
	model:PivotTo(CFrame.new(standPos))
end

-- وضع المؤونة المفرّغة على رف الملجأ بشكل مرتب
local function placeDepositedSupplyInShelter(supplyId)
	local supplyDef
	for _, s in ipairs(GameConfig.SUPPLIES) do
		if s.Id == supplyId then
			supplyDef = s
			break
		end
	end
	if not supplyDef then return end

	local idx = roundState.SuppliesSaved
	local col = (idx % 5) - 2
	local row = math.floor(idx / 5)
	local shelfPos = GameConfig.SHELTER_CENTER + Vector3.new(col * 2.1, 1.4 + row * 1.1, -9.5)
	local model = ModelBuilder.CreateGroundSupply(supplyDef, shelfPos, shelterDepositedFolder)
	local primary = model.PrimaryPart
	if primary then
		local prompt = primary:FindFirstChild("PickupPrompt")
		if prompt then prompt:Destroy() end
		local tag = primary:FindFirstChild("ItemTag")
		if tag then tag:Destroy() end
		local hl = model:FindFirstChild("GroundHighlight")
		if hl then hl:Destroy() end
	end
	model:PivotTo(CFrame.new(shelfPos))
end

local function checkVictoryCondition()
	if not roundState.Active then return end
	if roundState.FamilySaved.Wife and roundState.FamilySaved.Son and roundState.FamilySaved.Daughter then
		roundState.Active = false
		roundState.Result = "Win"
		broadcastState()
	end
end

-- تفريغ الأغراض والعائلة تلقائياً عند دخول الملجأ
local function depositPlayerItems(player)
	if not roundState.Active then return end
	local now = tick()
	if playerDepositLock[player] and now - playerDepositLock[player] < 0.6 then
		return
	end
	playerDepositLock[player] = now

	local carry = getCarryList(player)
	if #carry == 0 then
		checkVictoryCondition()
		return
	end

	local depositedCount = 0
	local rescuedNames = {}

	for _, item in ipairs(carry) do
		if item.Type == "Family" then
			if not roundState.FamilySaved[item.Id] then
				roundState.FamilySaved[item.Id] = true
				placeRescuedFamilyInShelter(item.Id)
				table.insert(rescuedNames, item.Name)
			end
		elseif item.Type == "Supply" then
			roundState.SuppliesSaved += 1
			placeDepositedSupplyInShelter(item.Id)
			depositedCount += 1
		end
	end

	playerCarry[player] = {}

	if #rescuedNames > 0 then
		ToastMessage:FireClient(player, "أدخلت للملجأ: " .. table.concat(rescuedNames, "، ") .. "!", Color3.fromRGB(70, 255, 140))
	elseif depositedCount > 0 then
		ToastMessage:FireClient(player, "تم تفريغ " .. tostring(depositedCount) .. " أغراض في الملجأ! يمكنك حمل 3 أشياء أخرى", Color3.fromRGB(100, 235, 255))
	end

	broadcastState()
	checkVictoryCondition()
end

-- رمي غرض أو سلاح على الأرض بوضوح (زر G)
DropItem.OnServerEvent:Connect(function(player)
	if not roundState.Active then return end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local dropOrigin = hrp.Position + hrp.CFrame.LookVector * 4.2
	local groundPos = findGroundPosition(dropOrigin, { char, zombiesFolder })

	-- أولاً: إذا كان اللاعب يحمل سلاحاً في يده الآن، يرميه على الأرض بشكل واضح
	local equippedTool = char:FindFirstChildWhichIsA("Tool")
	if equippedTool then
		local weaponId = equippedTool:GetAttribute("WeaponId")
		local def = weaponId and GameConfig.WEAPONS[weaponId]
		if def then
			equippedTool:Destroy()
			local droppedModel = ModelBuilder.CreateGroundWeapon(def, groundPos, itemsFolder)
			bindGroundItemPrompt(droppedModel)
			ToastMessage:FireClient(player, "تم رمي السلاح على الأرض: " .. def.ArabicName, Color3.fromRGB(255, 200, 75))
			return
		end
	end

	-- ثانياً: إذا كان يحمل أغراضاً في قائمة الحمل (3 أشياء)، يرمي آخر غرض على الأرض
	local carry = getCarryList(player)
	if #carry > 0 then
		local popped = table.remove(carry, #carry)
		if popped.Type == "Family" then
			for _, m in ipairs(GameConfig.FAMILY_MEMBERS) do
				if m.Id == popped.Id then
					local copyDef = table.clone(m)
					copyDef.SpawnPos = groundPos
					local famModel = ModelBuilder.CreateFamilyMember(copyDef, itemsFolder)
					bindGroundItemPrompt(famModel)
					break
				end
			end
		elseif popped.Type == "Supply" then
			for _, s in ipairs(GameConfig.SUPPLIES) do
				if s.Id == popped.Id then
					local supModel = ModelBuilder.CreateGroundSupply(s, groundPos, itemsFolder)
					bindGroundItemPrompt(supModel)
					break
				end
			end
		end
		ToastMessage:FireClient(player, "تم رمي: " .. popped.Name .. " على الأرض", Color3.fromRGB(160, 220, 255))
		broadcastState()
	end
end)

-- إطلاق النار أو الضرب بالسلاح على الزومبي
WeaponFire.OnServerEvent:Connect(function(player, weaponId, targetPos)
	if not roundState.Active then return end
	local def = GameConfig.WEAPONS[weaponId]
	if not def then return end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local tool = char:FindFirstChildWhichIsA("Tool")
	if not tool or tool:GetAttribute("WeaponId") ~= weaponId then return end

	local now = tick()
	if playerCooldowns[player] and now - playerCooldowns[player] < def.FireRate * 0.85 then
		return
	end
	playerCooldowns[player] = now

	local muzzle = tool:FindFirstChild("Muzzle") or tool:FindFirstChild("Handle") or hrp
	local origin = muzzle.Position
	local baseDir = (targetPos - origin)
	if baseDir.Magnitude < 0.01 then
		baseDir = hrp.CFrame.LookVector
	else
		baseDir = baseDir.Unit
	end

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { char, itemsFolder }

	for _ = 1, def.Pellets do
		local spreadVec = Vector3.new(
			(math.random() - 0.5) * 2 * def.Spread,
			(math.random() - 0.5) * 2 * def.Spread,
			(math.random() - 0.5) * 2 * def.Spread
		)
		local dir = (baseDir + spreadVec).Unit * def.Range
		local res = workspace:Raycast(origin, dir, rayParams)
		local endPos = res and res.Position or (origin + dir)

		if not def.IsMelee then
			TracerFX:FireAllClients(origin, endPos, def.Accent)
		end

		if res and res.Instance then
			local hitModel = res.Instance:FindFirstAncestorOfClass("Model")
			if hitModel and hitModel:GetAttribute("IsZombie") then
				local zHum = hitModel:FindFirstChildOfClass("Humanoid")
				if zHum and zHum.Health > 0 then
					zHum:TakeDamage(def.Damage)
					if zHum.Health <= 0 then
						roundState.ZombiesKilled += 1
						broadcastState()
						Debris:AddItem(hitModel, 2.2)
					end
				end
			end
		end
	end
end)

-- تهيئة جولة جديدة بالكامل
local function startNewRound()
	if itemsFolder then itemsFolder:Destroy() end
	if zombiesFolder then zombiesFolder:Destroy() end
	if shelterDepositedFolder then shelterDepositedFolder:Destroy() end

	itemsFolder = Instance.new("Folder")
	itemsFolder.Name = "WorldItems"
	itemsFolder.Parent = workspace

	zombiesFolder = Instance.new("Folder")
	zombiesFolder.Name = "Zombies"
	zombiesFolder.Parent = workspace

	shelterDepositedFolder = Instance.new("Folder")
	shelterDepositedFolder.Name = "ShelterDeposited"
	shelterDepositedFolder.Parent = workspace

	roundState.Active = true
	roundState.TimeLeft = GameConfig.ROUND_DURATION
	roundState.FamilySaved = { Wife = false, Son = false, Daughter = false }
	roundState.SuppliesSaved = 0
	roundState.ZombiesKilled = 0
	roundState.Result = nil

	for _, p in ipairs(Players:GetPlayers()) do
		playerCarry[p] = {}
		local bp = p:FindFirstChildOfClass("Backpack")
		if bp then
			for _, t in ipairs(bp:GetChildren()) do
				if t:IsA("Tool") then t:Destroy() end
			end
		end
		if p.Character then
			for _, t in ipairs(p.Character:GetChildren()) do
				if t:IsA("Tool") then t:Destroy() end
			end
			local hrp = p.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				hrp.CFrame = CFrame.new(GameConfig.SHELTER_CENTER + Vector3.new(0, 3, 6))
			end
			local hum = p.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.Health = hum.MaxHealth
			end
		end
		giveWeaponTool(p, "Pistol")
	end

	-- 1. وضع أفراد العائلة الثلاثة على الأرض (الزوجة، الولد، البنت)
	for _, memberDef in ipairs(GameConfig.FAMILY_MEMBERS) do
		local famModel = ModelBuilder.CreateFamilyMember(memberDef, itemsFolder)
		bindGroundItemPrompt(famModel)
	end

	-- 2. وضع الأسلحة المحسّنة على الأرض بشكل واضح ومرتب
	local weaponSpawns = {
		{ Id = "M4Rifle", Pos = Vector3.new(-8, 0.5, -24) },
		{ Id = "Shotgun", Pos = Vector3.new(9, 0.5, -18) },
		{ Id = "Axe", Pos = Vector3.new(-14, 0.5, 10) },
		{ Id = "Pistol", Pos = Vector3.new(12, 0.5, 22) },
	}
	for _, ws in ipairs(weaponSpawns) do
		local def = GameConfig.WEAPONS[ws.Id]
		if def then
			local m = ModelBuilder.CreateGroundWeapon(def, ws.Pos, itemsFolder)
			bindGroundItemPrompt(m)
		end
	end

	-- 3. وضع المؤن والأغراض على الأرض داخل البيت وحوله
	local supplySpawns = {
		{ Supply = GameConfig.SUPPLIES[1], Pos = Vector3.new(-10, 1.0, 26) },
		{ Supply = GameConfig.SUPPLIES[2], Pos = Vector3.new(10, 1.0, 28) },
		{ Supply = GameConfig.SUPPLIES[3], Pos = Vector3.new(0, 1.0, 38) },
		{ Supply = GameConfig.SUPPLIES[4], Pos = Vector3.new(-14, 1.0, 36) },
		{ Supply = GameConfig.SUPPLIES[5], Pos = Vector3.new(15, 1.0, 36) },
		{ Supply = GameConfig.SUPPLIES[6], Pos = Vector3.new(-4, 0.5, 6) },
		{ Supply = GameConfig.SUPPLIES[1], Pos = Vector3.new(18, 0.5, -4) },
		{ Supply = GameConfig.SUPPLIES[2], Pos = Vector3.new(-22, 0.5, -2) },
		{ Supply = GameConfig.SUPPLIES[3], Pos = Vector3.new(6, 0.5, 14) },
	}
	for _, sp in ipairs(supplySpawns) do
		local m = ModelBuilder.CreateGroundSupply(sp.Supply, sp.Pos, itemsFolder)
		bindGroundItemPrompt(m)
	end

	broadcastState()
end

RestartRound.OnServerEvent:Connect(function()
	startNewRound()
end)

-- بناء البيئة مرة واحدة عند بدء السيرفر
local _, dz = ModelBuilder.BuildWorldEnvironment(workspace)
dropZone = dz

-- عند دخول أي لاعب
Players.PlayerAdded:Connect(function(player)
	playerCarry[player] = {}
	player.CharacterAdded:Connect(function(char)
		task.wait(0.2)
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.CFrame = CFrame.new(GameConfig.SHELTER_CENTER + Vector3.new(0, 3, 6))
		end
		giveWeaponTool(player, "Pistol")
		broadcastState()
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	playerCarry[player] = nil
	playerCooldowns[player] = nil
	playerDepositLock[player] = nil
end)

-- بدء الجولة الأولى
startNewRound()

-- حلقة العداد والتحقق من دخول الملجأ
task.spawn(function()
	while true do
		task.wait(0.25)
		if roundState.Active then
			roundState.TimeLeft -= 0.25
			if roundState.TimeLeft <= 0 then
				roundState.Active = false
				roundState.Result = "Lose"
				broadcastState()
			else
				-- فحص اللاعبين الذين دخلوا منطقة الملجأ لتفريغ الأغراض والعائلة تلقائياً
				for _, player in ipairs(Players:GetPlayers()) do
					local char = player.Character
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					if hrp then
						local dist = (hrp.Position - GameConfig.SHELTER_CENTER).Magnitude
						if dist <= 13 then
							depositPlayerItems(player)
						end
					end
				end
				broadcastState()
			end
		end
	end
end)

-- حلقة توليد وذكاء الزومبي المحسّن
local zombieSpawnPoints = {
	Vector3.new(-48, 1, 20),
	Vector3.new(48, 1, 22),
	Vector3.new(-42, 1, -15),
	Vector3.new(45, 1, -18),
	Vector3.new(0, 1, 66),
	Vector3.new(-28, 1, 60),
	Vector3.new(30, 1, 58),
}

task.spawn(function()
	while true do
		task.wait(GameConfig.ZOMBIE_CONFIG.SpawnInterval)
		if roundState.Active and zombiesFolder then
			local alive = 0
			for _, z in ipairs(zombiesFolder:GetChildren()) do
				local h = z:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 then
					alive += 1
				end
			end
			if alive < GameConfig.ZOMBIE_CONFIG.MaxAlive then
				local sp = zombieSpawnPoints[math.random(1, #zombieSpawnPoints)]
				ModelBuilder.CreateEnhancedZombie(sp, GameConfig.ZOMBIE_CONFIG, zombiesFolder)
			end
		end
	end
end)

-- حركة ومطاردة وهجوم الزومبي (مع احترام المنطقة الآمنة للملجأ)
local zombieAttackTimes = {}
task.spawn(function()
	while true do
		task.wait(0.35)
		if roundState.Active and zombiesFolder then
			for _, z in ipairs(zombiesFolder:GetChildren()) do
				local zHum = z:FindFirstChildOfClass("Humanoid")
				local zRoot = z:FindFirstChild("HumanoidRootPart")
				if zHum and zRoot and zHum.Health > 0 then
					local nearestPlayer, nearestDist = nil, 180
					for _, p in ipairs(Players:GetPlayers()) do
						local char = p.Character
						local pRoot = char and char:FindFirstChild("HumanoidRootPart")
						local pHum = char and char:FindFirstChildOfClass("Humanoid")
						if pRoot and pHum and pHum.Health > 0 then
							-- لا يطارد الزومبي اللاعب إذا كان داخل الملجأ الآمن
							local playerShelterDist = (pRoot.Position - GameConfig.SHELTER_CENTER).Magnitude
							if playerShelterDist > GameConfig.SHELTER_SAFE_RADIUS then
								local d = (pRoot.Position - zRoot.Position).Magnitude
								if d < nearestDist then
									nearestDist = d
									nearestPlayer = p
								end
							end
						end
					end

					if nearestPlayer and nearestPlayer.Character then
						local targetRoot = nearestPlayer.Character:FindFirstChild("HumanoidRootPart")
						local targetHum = nearestPlayer.Character:FindFirstChildOfClass("Humanoid")
						if targetRoot and targetHum then
							zHum:MoveTo(targetRoot.Position)
							if nearestDist <= GameConfig.ZOMBIE_CONFIG.AttackRange then
								local now = tick()
								if not zombieAttackTimes[z] or now - zombieAttackTimes[z] >= GameConfig.ZOMBIE_CONFIG.AttackCooldown then
									zombieAttackTimes[z] = now
									targetHum:TakeDamage(GameConfig.ZOMBIE_CONFIG.Damage)
								end
							end
						end
					else
						-- تجوّل الزومبي خارج الملجأ
						if (zRoot.Position - GameConfig.SHELTER_CENTER).Magnitude < GameConfig.SHELTER_SAFE_RADIUS + 4 then
							zHum:MoveTo(Vector3.new(0, 1, 10))
						end
					end
				end
			end
		end
	end
end)
