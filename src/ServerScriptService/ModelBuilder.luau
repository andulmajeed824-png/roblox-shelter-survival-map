-- ModelBuilder.luau
-- بناء مجسمات الأسلحة المحسّنة، الأغراض المرمية بوضوح، العائلة، الزومبي المحسّن، والملجأ

local ModelBuilder = {}

local function createPart(props)
	local p = Instance.new("Part")
	p.Anchored = props.Anchored ~= false
	p.CanCollide = props.CanCollide ~= false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = props.Material or Enum.Material.SmoothPlastic
	p.Color = props.Color or Color3.fromRGB(160, 160, 160)
	p.Size = props.Size or Vector3.new(2, 2, 2)
	if props.Shape then
		p.Shape = props.Shape
	end
	if props.CFrame then
		p.CFrame = props.CFrame
	elseif props.Position then
		p.Position = props.Position
	end
	p.Name = props.Name or "Part"
	p.Transparency = props.Transparency or 0
	p.CastShadow = props.CastShadow ~= false
	if props.Parent then
		p.Parent = props.Parent
	end
	return p
end

local function weldParts(basePart, otherPart)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = basePart
	weld.Part1 = otherPart
	weld.Parent = basePart
	return weld
end

-- إضافة تأثير واضح ومضيء للأغراض المرمية على الأرض
function ModelBuilder.ApplyGroundVisibility(model, displayName, highlightColor, promptText, actionText)
	local primary = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if not primary then return end

	-- تحديد واضح (Highlight) حتى يظهر الغرض بوضوح على الأرض
	local oldHighlight = model:FindFirstChild("GroundHighlight")
	if oldHighlight then oldHighlight:Destroy() end
	local hl = Instance.new("Highlight")
	hl.Name = "GroundHighlight"
	hl.FillColor = highlightColor
	hl.FillTransparency = 0.72
	hl.OutlineColor = highlightColor
	hl.OutlineTransparency = 0.05
	hl.DepthMode = Enum.HighlightDepthMode.Occluded
	hl.Parent = model

	-- إضاءة خفيفة تحت الغرض
	local oldLight = primary:FindFirstChild("GroundGlow")
	if oldLight then oldLight:Destroy() end
	local light = Instance.new("PointLight")
	light.Name = "GroundGlow"
	light.Color = highlightColor
	light.Brightness = 1.4
	light.Range = 7
	light.Parent = primary

	-- لوحة اسم واضحة فوق الغرض
	local oldGui = primary:FindFirstChild("ItemTag")
	if oldGui then oldGui:Destroy() end
	local bb = Instance.new("BillboardGui")
	bb.Name = "ItemTag"
	bb.Size = UDim2.new(0, 150, 0, 36)
	bb.StudsOffset = Vector3.new(0, 2.2, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 42
	bb.Parent = primary

	local bg = Instance.new("Frame")
	bg.Size = UDim2.new(1, 0, 1, 0)
	bg.BackgroundColor3 = Color3.fromRGB(16, 20, 28)
	bg.BackgroundTransparency = 0.25
	bg.BorderSizePixel = 0
	bg.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = bg

	local stroke = Instance.new("UIStroke")
	stroke.Color = highlightColor
	stroke.Thickness = 1.6
	stroke.Parent = bg

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -8, 1, 0)
	label.Position = UDim2.new(0, 4, 0, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Text = displayName
	label.Parent = bg

	-- زر التقاط ProximityPrompt
	local oldPrompt = primary:FindFirstChild("PickupPrompt")
	if oldPrompt then oldPrompt:Destroy() end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PickupPrompt"
	prompt.ObjectText = promptText or displayName
	prompt.ActionText = actionText or "التقاط"
	prompt.HoldDuration = 0.15
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = primary

	return prompt
end

-- بناء سلاح محسّن ومفصّل (للأرض أو كـ Tool)
function ModelBuilder.BuildWeaponGeometry(weaponDef, parentObj, isTool)
	local parts = {}

	local handle = createPart({
		Name = "Handle",
		Size = Vector3.new(0.45, 0.55, 1.5),
		Color = weaponDef.Color,
		Material = Enum.Material.Metal,
		Anchored = not isTool,
		CanCollide = not isTool,
		Parent = parentObj,
	})
	table.insert(parts, handle)

	if weaponDef.Id == "M4Rifle" then
		handle.Size = Vector3.new(0.36, 0.52, 1.8)
		local barrel = createPart({
			Name = "Barrel",
			Size = Vector3.new(0.18, 0.18, 1.9),
			Color = Color3.fromRGB(22, 24, 28),
			Material = Enum.Material.Metal,
			CFrame = handle.CFrame * CFrame.new(0, 0.08, -1.55),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		local muzzle = createPart({
			Name = "Muzzle",
			Size = Vector3.new(0.24, 0.24, 0.35),
			Color = weaponDef.Accent,
			Material = Enum.Material.Neon,
			CFrame = handle.CFrame * CFrame.new(0, 0.08, -2.55),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		local stock = createPart({
			Name = "Stock",
			Size = Vector3.new(0.3, 0.55, 1.15),
			Color = Color3.fromRGB(48, 52, 58),
			Material = Enum.Material.Plastic,
			CFrame = handle.CFrame * CFrame.new(0, -0.05, 1.35),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		local mag = createPart({
			Name = "Magazine",
			Size = Vector3.new(0.24, 0.95, 0.38),
			Color = weaponDef.Accent,
			Material = Enum.Material.Metal,
			CFrame = handle.CFrame * CFrame.new(0, -0.58, -0.25) * CFrame.Angles(math.rad(-14), 0, 0),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		local scope = createPart({
			Name = "Scope",
			Size = Vector3.new(0.22, 0.24, 0.85),
			Color = Color3.fromRGB(26, 28, 34),
			Material = Enum.Material.Metal,
			CFrame = handle.CFrame * CFrame.new(0, 0.38, -0.1),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		local laserDot = createPart({
			Name = "SightGlow",
			Size = Vector3.new(0.12, 0.12, 0.12),
			Color = Color3.fromRGB(255, 70, 70),
			Material = Enum.Material.Neon,
			CFrame = handle.CFrame * CFrame.new(0, 0.38, -0.54),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		for _, p in ipairs({ barrel, muzzle, stock, mag, scope, laserDot }) do
			weldParts(handle, p)
			table.insert(parts, p)
		end

	elseif weaponDef.Id == "Shotgun" then
		handle.Size = Vector3.new(0.4, 0.48, 1.65)
		local barrel = createPart({
			Name = "Barrel",
			Size = Vector3.new(0.24, 0.24, 2.05),
			Color = Color3.fromRGB(28, 30, 34),
			Material = Enum.Material.Metal,
			CFrame = handle.CFrame * CFrame.new(0, 0.1, -1.65),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		local pump = createPart({
			Name = "Pump",
			Size = Vector3.new(0.36, 0.3, 0.95),
			Color = weaponDef.Accent,
			Material = Enum.Material.Wood,
			CFrame = handle.CFrame * CFrame.new(0, -0.1, -1.25),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		local stock = createPart({
			Name = "Stock",
			Size = Vector3.new(0.34, 0.56, 1.25),
			Color = weaponDef.Accent,
			Material = Enum.Material.Wood,
			CFrame = handle.CFrame * CFrame.new(0, -0.12, 1.25) * CFrame.Angles(math.rad(-10), 0, 0),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		local muzzle = createPart({
			Name = "Muzzle",
			Size = Vector3.new(0.26, 0.26, 0.2),
			Color = Color3.fromRGB(255, 160, 60),
			Material = Enum.Material.Neon,
			CFrame = handle.CFrame * CFrame.new(0, 0.1, -2.7),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		for _, p in ipairs({ barrel, pump, stock, muzzle }) do
			weldParts(handle, p)
			table.insert(parts, p)
		end

	elseif weaponDef.Id == "Pistol" then
		handle.Size = Vector3.new(0.28, 0.42, 1.05)
		local grip = createPart({
			Name = "Grip",
			Size = Vector3.new(0.26, 0.72, 0.34),
			Color = Color3.fromRGB(24, 26, 30),
			Material = Enum.Material.Plastic,
			CFrame = handle.CFrame * CFrame.new(0, -0.45, 0.34) * CFrame.Angles(math.rad(15), 0, 0),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		local slide = createPart({
			Name = "Slide",
			Size = Vector3.new(0.3, 0.24, 1.25),
			Color = Color3.fromRGB(64, 70, 82),
			Material = Enum.Material.Metal,
			CFrame = handle.CFrame * CFrame.new(0, 0.16, -0.12),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		local muzzle = createPart({
			Name = "Muzzle",
			Size = Vector3.new(0.16, 0.16, 0.18),
			Color = weaponDef.Accent,
			Material = Enum.Material.Neon,
			CFrame = handle.CFrame * CFrame.new(0, 0.16, -0.78),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		for _, p in ipairs({ grip, slide, muzzle }) do
			weldParts(handle, p)
			table.insert(parts, p)
		end

	else -- Axe
		handle.Size = Vector3.new(0.24, 2.4, 0.24)
		handle.Material = Enum.Material.Wood
		local blade = createPart({
			Name = "Blade",
			Size = Vector3.new(0.14, 0.9, 1.05),
			Color = weaponDef.Accent,
			Material = Enum.Material.Metal,
			CFrame = handle.CFrame * CFrame.new(0, 0.9, -0.45),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		local edge = createPart({
			Name = "Muzzle",
			Size = Vector3.new(0.16, 0.92, 0.18),
			Color = Color3.fromRGB(235, 245, 255),
			Material = Enum.Material.Neon,
			CFrame = handle.CFrame * CFrame.new(0, 0.9, -0.96),
			Anchored = not isTool,
			CanCollide = false,
			Parent = parentObj,
		})
		for _, p in ipairs({ blade, edge }) do
			weldParts(handle, p)
			table.insert(parts, p)
		end
	end

	return handle, parts
end

-- إنشاء سلاح مرمي على الأرض بشكل واضح ومرتب
function ModelBuilder.CreateGroundWeapon(weaponDef, position, parentFolder)
	local model = Instance.new("Model")
	model.Name = "Weapon_" .. weaponDef.Id
	model:SetAttribute("ItemType", "Weapon")
	model:SetAttribute("WeaponId", weaponDef.Id)
	model:SetAttribute("DisplayName", weaponDef.ArabicName)

	local handle = ModelBuilder.BuildWeaponGeometry(weaponDef, model, false)
	model.PrimaryPart = handle
	-- وضعية مرمية طبيعية على الأرض (مائلة قليلاً لتكون واضحة جداً)
	local groundCF = CFrame.new(position + Vector3.new(0, 0.55, 0)) * CFrame.Angles(0, math.rad(math.random(0, 359)), math.rad(78))
	model:PivotTo(groundCF)
	model.Parent = parentFolder

	ModelBuilder.ApplyGroundVisibility(
		model,
		weaponDef.ArabicName,
		Color3.fromRGB(255, 195, 55),
		weaponDef.ArabicName,
		"التقاط السلاح"
	)

	return model
end

-- إنشاء غرض/مؤونة مرمية على الأرض بشكل واضح
function ModelBuilder.CreateGroundSupply(supplyDef, position, parentFolder)
	local model = Instance.new("Model")
	model.Name = "Supply_" .. supplyDef.Id
	model:SetAttribute("ItemType", "Supply")
	model:SetAttribute("SupplyId", supplyDef.Id)
	model:SetAttribute("DisplayName", supplyDef.ArabicName)

	local base
	if supplyDef.Shape == "Bottle" then
		base = createPart({
			Name = "Primary",
			Size = Vector3.new(0.85, 1.5, 0.85),
			Shape = Enum.PartType.Cylinder,
			Color = supplyDef.Color,
			Material = Enum.Material.Glass,
			Parent = model,
		})
		local cap = createPart({
			Name = "Cap",
			Size = Vector3.new(0.45, 0.3, 0.45),
			Color = Color3.fromRGB(240, 245, 255),
			CFrame = base.CFrame * CFrame.new(0.85, 0, 0),
			Parent = model,
		})
		weldParts(base, cap)
	elseif supplyDef.Shape == "Box" then
		base = createPart({
			Name = "Primary",
			Size = Vector3.new(1.7, 0.9, 1.25),
			Color = Color3.fromRGB(245, 245, 248),
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
		local cross1 = createPart({
			Name = "Cross1",
			Size = Vector3.new(0.7, 0.12, 0.24),
			Color = supplyDef.Color,
			Material = Enum.Material.Neon,
			CFrame = base.CFrame * CFrame.new(0, 0.48, 0),
			Parent = model,
		})
		local cross2 = createPart({
			Name = "Cross2",
			Size = Vector3.new(0.24, 0.12, 0.7),
			Color = supplyDef.Color,
			Material = Enum.Material.Neon,
			CFrame = base.CFrame * CFrame.new(0, 0.48, 0),
			Parent = model,
		})
		weldParts(base, cross1)
		weldParts(base, cross2)
	elseif supplyDef.Shape == "Crate" then
		base = createPart({
			Name = "Primary",
			Size = Vector3.new(1.8, 1.0, 1.2),
			Color = supplyDef.Color,
			Material = Enum.Material.Metal,
			Parent = model,
		})
		local stripe = createPart({
			Name = "Stripe",
			Size = Vector3.new(1.84, 0.22, 1.24),
			Color = Color3.fromRGB(235, 195, 50),
			CFrame = base.CFrame,
			Parent = model,
		})
		weldParts(base, stripe)
	else
		base = createPart({
			Name = "Primary",
			Size = Vector3.new(1.25, 1.05, 1.1),
			Color = supplyDef.Color,
			Material = Enum.Material.Metal,
			Parent = model,
		})
		local accent = createPart({
			Name = "Accent",
			Size = Vector3.new(1.3, 0.25, 0.4),
			Color = Color3.fromRGB(255, 235, 140),
			Material = Enum.Material.Neon,
			CFrame = base.CFrame * CFrame.new(0, 0.3, 0),
			Parent = model,
		})
		weldParts(base, accent)
	end

	model.PrimaryPart = base
	-- مرمي على الأرض بزاوية واضحة وطبيعية
	local groundCF = CFrame.new(position + Vector3.new(0, 0.65, 0)) * CFrame.Angles(math.rad(math.random(-12, 12)), math.rad(math.random(0, 359)), math.rad(math.random(-15, 15)))
	model:PivotTo(groundCF)
	model.Parent = parentFolder

	ModelBuilder.ApplyGroundVisibility(
		model,
		supplyDef.ArabicName,
		Color3.fromRGB(70, 225, 255),
		supplyDef.ArabicName,
		"التقاط (حد 3)"
	)

	return model
end

-- بناء فرد من العائلة (الزوجة / الولد / البنت) مرمي/جالس على الأرض بانتظار الإنقاذ
function ModelBuilder.CreateFamilyMember(memberDef, parentFolder)
	local s = memberDef.Scale or 1
	local model = Instance.new("Model")
	model.Name = "Family_" .. memberDef.Id
	model:SetAttribute("ItemType", "Family")
	model:SetAttribute("FamilyId", memberDef.Id)
	model:SetAttribute("DisplayName", memberDef.ArabicName)
	model:SetAttribute("Rescued", false)

	local torso = createPart({
		Name = "Torso",
		Size = Vector3.new(2 * s, 2 * s, 1 * s),
		Color = memberDef.ShirtColor,
		Material = Enum.Material.Fabric,
		Parent = model,
	})
	local head = createPart({
		Name = "Head",
		Size = Vector3.new(1.25 * s, 1.25 * s, 1.25 * s),
		Color = memberDef.SkinColor,
		Material = Enum.Material.SmoothPlastic,
		CFrame = torso.CFrame * CFrame.new(0, 1.65 * s, 0),
		Parent = model,
	})
	local hair = createPart({
		Name = "Hair",
		Size = Vector3.new(1.36 * s, 0.6 * s, 1.36 * s),
		Color = memberDef.HairColor,
		Material = Enum.Material.SmoothPlastic,
		CFrame = head.CFrame * CFrame.new(0, 0.42 * s, 0.05 * s),
		Parent = model,
	})
	-- عينان
	for _, side in ipairs({ -1, 1 }) do
		local eye = createPart({
			Name = "Eye",
			Size = Vector3.new(0.18 * s, 0.18 * s, 0.08 * s),
			Color = Color3.fromRGB(25, 25, 30),
			CFrame = head.CFrame * CFrame.new(side * 0.28 * s, 0.08 * s, -0.62 * s),
			Parent = model,
		})
		weldParts(torso, eye)
	end
	-- ذراعان ممدودتان طلباً للنجدة
	for _, side in ipairs({ -1, 1 }) do
		local arm = createPart({
			Name = side == -1 and "LeftArm" or "RightArm",
			Size = Vector3.new(0.75 * s, 1.85 * s, 0.75 * s),
			Color = memberDef.ShirtColor,
			Material = Enum.Material.Fabric,
			CFrame = torso.CFrame * CFrame.new(side * 1.45 * s, 0.35 * s, -0.45 * s) * CFrame.Angles(math.rad(-60), 0, math.rad(side * 15)),
			Parent = model,
		})
		weldParts(torso, arm)
	end
	-- قدمان
	for _, side in ipairs({ -1, 1 }) do
		local leg = createPart({
			Name = side == -1 and "LeftLeg" or "RightLeg",
			Size = Vector3.new(0.85 * s, 1.9 * s, 0.85 * s),
			Color = memberDef.PantsColor,
			Material = Enum.Material.Fabric,
			CFrame = torso.CFrame * CFrame.new(side * 0.52 * s, -1.85 * s, 0),
			Parent = model,
		})
		weldParts(torso, leg)
	end

	weldParts(torso, head)
	weldParts(torso, hair)
	model.PrimaryPart = torso

	-- وضعية مستلقية/جالسة على الأرض بوضوح
	local spawnCF = CFrame.new(memberDef.SpawnPos + Vector3.new(0, 0.8 * s, 0)) * CFrame.Angles(math.rad(-75), math.rad(math.random(0, 359)), 0)
	model:PivotTo(spawnCF)
	model.Parent = parentFolder

	ModelBuilder.ApplyGroundVisibility(
		model,
		"أنقذ " .. memberDef.ArabicName .. "!",
		Color3.fromRGB(65, 255, 130),
		memberDef.ArabicName,
		"حمل إلى الملجأ"
	)

	return model
end

-- بناء زومبي محسّن ومرعب (عيون حمراء متوهجة، جلد متعفن، ملابس ممزقة، أذرع ممدودة)
function ModelBuilder.CreateEnhancedZombie(spawnPos, zombieCfg, parentFolder)
	local model = Instance.new("Model")
	model.Name = "EnhancedZombie"
	model:SetAttribute("IsZombie", true)

	local hrp = createPart({
		Name = "HumanoidRootPart",
		Size = Vector3.new(2, 2, 1),
		Transparency = 1,
		Anchored = false,
		CanCollide = true,
		Position = spawnPos + Vector3.new(0, 3.2, 0),
		Parent = model,
	})

	local skinColor = Color3.fromRGB(96, 128, 86)
	local darkSkin = Color3.fromRGB(72, 96, 68)
	local tornShirt = Color3.fromRGB(58, 52, 54)
	local tornPants = Color3.fromRGB(40, 44, 52)
	local bloodAccent = Color3.fromRGB(130, 22, 22)

	local torso = createPart({
		Name = "Torso",
		Size = Vector3.new(2.1, 2.2, 1.1),
		Color = tornShirt,
		Material = Enum.Material.CorrodedMetal,
		Anchored = false,
		CanCollide = false,
		CFrame = hrp.CFrame * CFrame.Angles(math.rad(-10), 0, 0),
		Parent = model,
	})
	weldParts(hrp, torso)

	-- بقع/تفاصيل دم وتمزق على الصدر
	local chestScar = createPart({
		Name = "ChestDetail",
		Size = Vector3.new(1.1, 0.7, 1.15),
		Color = bloodAccent,
		Material = Enum.Material.SmoothPlastic,
		Anchored = false,
		CanCollide = false,
		CFrame = torso.CFrame * CFrame.new(0.25, 0.2, 0),
		Parent = model,
	})
	weldParts(torso, chestScar)

	-- الرأس المائل قليلاً لإعطاء طابع زومبي مخيف
	local head = createPart({
		Name = "Head",
		Size = Vector3.new(1.4, 1.4, 1.4),
		Color = skinColor,
		Material = Enum.Material.Slate,
		Anchored = false,
		CanCollide = false,
		CFrame = torso.CFrame * CFrame.new(0, 1.75, -0.15) * CFrame.Angles(math.rad(8), 0, math.rad(12)),
		Parent = model,
	})
	weldParts(torso, head)

	-- عيون حمراء متوهجة
	for _, side in ipairs({ -1, 1 }) do
		local eye = createPart({
			Name = "GlowingEye",
			Size = Vector3.new(0.24, 0.16, 0.12),
			Color = Color3.fromRGB(255, 32, 32),
			Material = Enum.Material.Neon,
			Anchored = false,
			CanCollide = false,
			CFrame = head.CFrame * CFrame.new(side * 0.3, 0.14, -0.68),
			Parent = model,
		})
		weldParts(head, eye)
	end

	-- فك/فم داكن
	local jaw = createPart({
		Name = "Jaw",
		Size = Vector3.new(0.7, 0.25, 0.15),
		Color = Color3.fromRGB(55, 14, 14),
		Material = Enum.Material.SmoothPlastic,
		Anchored = false,
		CanCollide = false,
		CFrame = head.CFrame * CFrame.new(0, -0.35, -0.68),
		Parent = model,
	})
	weldParts(head, jaw)

	-- أذرع الزومبي الممدودة للأمام للهجوم
	for _, side in ipairs({ -1, 1 }) do
		local arm = createPart({
			Name = side == -1 and "LeftArm" or "RightArm",
			Size = Vector3.new(0.8, 2.2, 0.8),
			Color = darkSkin,
			Material = Enum.Material.Slate,
			Anchored = false,
			CanCollide = false,
			CFrame = torso.CFrame * CFrame.new(side * 1.45, 0.4, -0.95) * CFrame.Angles(math.rad(-82), 0, math.rad(side * 8)),
			Parent = model,
		})
		local claw = createPart({
			Name = "Claw",
			Size = Vector3.new(0.75, 0.35, 0.75),
			Color = bloodAccent,
			Material = Enum.Material.SmoothPlastic,
			Anchored = false,
			CanCollide = false,
			CFrame = arm.CFrame * CFrame.new(0, -1.15, 0),
			Parent = model,
		})
		weldParts(torso, arm)
		weldParts(arm, claw)
	end

	-- الأرجل
	for _, side in ipairs({ -1, 1 }) do
		local leg = createPart({
			Name = side == -1 and "LeftLeg" or "RightLeg",
			Size = Vector3.new(0.88, 2.1, 0.88),
			Color = tornPants,
			Material = Enum.Material.Fabric,
			Anchored = false,
			CanCollide = false,
			CFrame = hrp.CFrame * CFrame.new(side * 0.54, -2.0, 0),
			Parent = model,
		})
		weldParts(hrp, leg)
	end

	-- شريط صحة يظهر فوق الزومبي عند إصابته
	local hum = Instance.new("Humanoid")
	hum.MaxHealth = zombieCfg.BaseHealth
	hum.Health = zombieCfg.BaseHealth
	hum.WalkSpeed = zombieCfg.WalkSpeed
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Subject
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
	hum.NameDisplayDistance = 0
	hum.Parent = model

	-- توهج خفيف حول عيون الزومبي
	local zLight = Instance.new("PointLight")
	zLight.Color = Color3.fromRGB(255, 45, 45)
	zLight.Brightness = 0.9
	zLight.Range = 6
	zLight.Parent = head

	model.PrimaryPart = hrp
	model.Parent = parentFolder
	return model
end

-- بناء بيئة الماب الكاملة (البيت، الملجأ، الشارع، الأعمدة، السيارات)
function ModelBuilder.BuildWorldEnvironment(workspaceRoot)
	local envFolder = workspaceRoot:FindFirstChild("MapEnvironment")
	if envFolder then envFolder:Destroy() end
	envFolder = Instance.new("Folder")
	envFolder.Name = "MapEnvironment"
	envFolder.Parent = workspaceRoot

	-- ===== 1. الملجأ المحصن (Shelter / Bunker) =====
	local shelter = Instance.new("Model")
	shelter.Name = "Shelter"
	shelter.Parent = envFolder

	local sc = Vector3.new(0, 0, -55)
	-- أرضية الملجأ
	createPart({
		Name = "ShelterFloor",
		Size = Vector3.new(30, 1, 26),
		Position = sc + Vector3.new(0, 0.5, 0),
		Color = Color3.fromRGB(64, 70, 78),
		Material = Enum.Material.Concrete,
		Parent = shelter,
	})
	-- جدران الملجأ الخرسانية
	createPart({
		Name = "BackWall",
		Size = Vector3.new(30, 12, 1.5),
		Position = sc + Vector3.new(0, 6.5, -12.5),
		Color = Color3.fromRGB(76, 82, 92),
		Material = Enum.Material.Concrete,
		Parent = shelter,
	})
	createPart({
		Name = "LeftWall",
		Size = Vector3.new(1.5, 12, 26),
		Position = sc + Vector3.new(-14.25, 6.5, 0),
		Color = Color3.fromRGB(76, 82, 92),
		Material = Enum.Material.Concrete,
		Parent = shelter,
	})
	createPart({
		Name = "RightWall",
		Size = Vector3.new(1.5, 12, 26),
		Position = sc + Vector3.new(14.25, 6.5, 0),
		Color = Color3.fromRGB(76, 82, 92),
		Material = Enum.Material.Concrete,
		Parent = shelter,
	})
	-- الجدار الأمامي بفتحة بوابة واسعة
	createPart({
		Name = "FrontWallLeft",
		Size = Vector3.new(10, 12, 1.5),
		Position = sc + Vector3.new(-10, 6.5, 12.5),
		Color = Color3.fromRGB(72, 78, 86),
		Material = Enum.Material.Metal,
		Parent = shelter,
	})
	createPart({
		Name = "FrontWallRight",
		Size = Vector3.new(10, 12, 1.5),
		Position = sc + Vector3.new(10, 6.5, 12.5),
		Color = Color3.fromRGB(72, 78, 86),
		Material = Enum.Material.Metal,
		Parent = shelter,
	})
	createPart({
		Name = "FrontHeader",
		Size = Vector3.new(10, 3, 1.5),
		Position = sc + Vector3.new(0, 11, 12.5),
		Color = Color3.fromRGB(52, 58, 66),
		Material = Enum.Material.Metal,
		Parent = shelter,
	})
	-- سقف الملجأ
	createPart({
		Name = "ShelterRoof",
		Size = Vector3.new(31, 1.5, 27),
		Position = sc + Vector3.new(0, 13.25, 0),
		Color = Color3.fromRGB(54, 58, 64),
		Material = Enum.Material.Metal,
		Parent = shelter,
	})
	-- لوحة مضيئة فوق باب الملجأ
	local signPart = createPart({
		Name = "ShelterSign",
		Size = Vector3.new(9.5, 2.2, 0.4),
		Position = sc + Vector3.new(0, 11, 13.4),
		Color = Color3.fromRGB(22, 32, 26),
		Material = Enum.Material.SmoothPlastic,
		Parent = shelter,
	})
	local sGui = Instance.new("SurfaceGui")
	sGui.Face = Enum.NormalId.Front
	sGui.Parent = signPart
	local sTxt = Instance.new("TextLabel")
	sTxt.Size = UDim2.new(1, 0, 1, 0)
	sTxt.BackgroundTransparency = 1
	sTxt.Font = Enum.Font.GothamBlack
	sTxt.TextScaled = true
	sTxt.TextColor3 = Color3.fromRGB(90, 255, 145)
	sTxt.Text = "الملجأ الآمن"
	sTxt.Parent = sGui

	-- منطقة التفريغ الخضراء المضيئة داخل الملجأ
	local dropZone = createPart({
		Name = "ShelterDropZone",
		Size = Vector3.new(18, 0.35, 16),
		Position = sc + Vector3.new(0, 1.1, 0),
		Color = Color3.fromRGB(45, 210, 110),
		Material = Enum.Material.Neon,
		Transparency = 0.65,
		CanCollide = false,
		Parent = shelter,
	})
	local bunkerLight = Instance.new("PointLight")
	bunkerLight.Color = Color3.fromRGB(220, 255, 230)
	bunkerLight.Brightness = 2.2
	bunkerLight.Range = 36
	bunkerLight.Parent = dropZone

	-- رفوف لتخزين الأغراض داخل الملجأ
	createPart({
		Name = "SupplyShelf",
		Size = Vector3.new(12, 2.6, 3),
		Position = sc + Vector3.new(0, 2.3, -9.5),
		Color = Color3.fromRGB(108, 78, 52),
		Material = Enum.Material.Wood,
		Parent = shelter,
	})

	-- ===== 2. البيت العائلي (Family House) =====
	local house = Instance.new("Model")
	house.Name = "FamilyHouse"
	house.Parent = envFolder
	local hc = Vector3.new(0, 0, 32)
	createPart({
		Name = "HouseFloor",
		Size = Vector3.new(44, 0.8, 34),
		Position = hc + Vector3.new(0, 0.4, 0),
		Color = Color3.fromRGB(132, 98, 68),
		Material = Enum.Material.WoodPlanks,
		Parent = house,
	})
	-- جدران منخفضة/مفتوحة جزئياً لتسهيل الرؤية واللعب
	createPart({
		Name = "HouseBack",
		Size = Vector3.new(44, 10, 1.2),
		Position = hc + Vector3.new(0, 5.4, 16.5),
		Color = Color3.fromRGB(185, 172, 152),
		Material = Enum.Material.Concrete,
		Parent = house,
	})
	createPart({
		Name = "HouseLeft",
		Size = Vector3.new(1.2, 10, 34),
		Position = hc + Vector3.new(-21.5, 5.4, 0),
		Color = Color3.fromRGB(185, 172, 152),
		Material = Enum.Material.Concrete,
		Parent = house,
	})
	createPart({
		Name = "HouseRight",
		Size = Vector3.new(1.2, 10, 34),
		Position = hc + Vector3.new(21.5, 5.4, 0),
		Color = Color3.fromRGB(185, 172, 152),
		Material = Enum.Material.Concrete,
		Parent = house,
	})
	-- جدار أمامي بمدخل واسع
	createPart({
		Name = "HouseFrontL",
		Size = Vector3.new(16, 10, 1.2),
		Position = hc + Vector3.new(-14, 5.4, -16.5),
		Color = Color3.fromRGB(185, 172, 152),
		Material = Enum.Material.Concrete,
		Parent = house,
	})
	createPart({
		Name = "HouseFrontR",
		Size = Vector3.new(16, 10, 1.2),
		Position = hc + Vector3.new(14, 5.4, -16.5),
		Color = Color3.fromRGB(185, 172, 152),
		Material = Enum.Material.Concrete,
		Parent = house,
	})
	-- إنارة داخلية دافئة للبيت
	local houseLightPart = createPart({
		Name = "HouseLight",
		Size = Vector3.new(2, 0.4, 2),
		Position = hc + Vector3.new(0, 9.5, 0),
		Color = Color3.fromRGB(255, 232, 185),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = house,
	})
	local hLight = Instance.new("PointLight")
	hLight.Color = Color3.fromRGB(255, 224, 175)
	hLight.Brightness = 1.8
	hLight.Range = 45
	hLight.Parent = houseLightPart

	-- ===== 3. الشارع ومصابيح الإضاءة والحواجز =====
	createPart({
		Name = "MainRoad",
		Size = Vector3.new(16, 0.25, 110),
		Position = Vector3.new(0, 0.15, -5),
		Color = Color3.fromRGB(48, 50, 56),
		Material = Enum.Material.Asphalt,
		Parent = envFolder,
	})
	-- أعمدة إنارة على جانبي الطريق
	for _, zPos in ipairs({ -30, -8, 12 }) do
		for _, xPos in ipairs({ -11, 11 }) do
			createPart({
				Name = "LampPost",
				Size = Vector3.new(0.6, 13, 0.6),
				Position = Vector3.new(xPos, 6.5, zPos),
				Color = Color3.fromRGB(55, 60, 68),
				Material = Enum.Material.Metal,
				Parent = envFolder,
			})
			local bulb = createPart({
				Name = "LampBulb",
				Size = Vector3.new(1.4, 0.6, 1.4),
				Position = Vector3.new(xPos, 13.1, zPos),
				Color = Color3.fromRGB(255, 225, 155),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = envFolder,
			})
			local pl = Instance.new("PointLight")
			pl.Color = Color3.fromRGB(255, 215, 140)
			pl.Brightness = 1.5
			pl.Range = 28
			pl.Parent = bulb
		end
	end

	-- حواجز وسيارات متوقفة لإضفاء جو نهاية العالم
	local barricades = {
		{ Pos = Vector3.new(-28, 1.5, -18), Size = Vector3.new(7, 3, 2), Color = Color3.fromRGB(115, 86, 54) },
		{ Pos = Vector3.new(28, 1.5, -22), Size = Vector3.new(7, 3, 2), Color = Color3.fromRGB(115, 86, 54) },
		{ Pos = Vector3.new(-42, 2.2, 5), Size = Vector3.new(6, 4.2, 12), Color = Color3.fromRGB(145, 52, 52) },
		{ Pos = Vector3.new(44, 2.2, -4), Size = Vector3.new(6, 4.2, 12), Color = Color3.fromRGB(52, 86, 132) },
	}
	for i, b in ipairs(barricades) do
		createPart({
			Name = "Prop_" .. i,
			Size = b.Size,
			Position = b.Pos,
			Color = b.Color,
			Material = Enum.Material.Metal,
			Parent = envFolder,
		})
	end

	return envFolder, dropZone
end

return ModelBuilder
