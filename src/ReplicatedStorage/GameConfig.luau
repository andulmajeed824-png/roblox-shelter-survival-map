-- GameConfig.luau
-- الإعدادات الأساسية للعبة إنقاذ العائلة والملجأ

local GameConfig = {}

GameConfig.MAX_CARRY_ITEMS = 3
GameConfig.ROUND_DURATION = 180 -- 3 دقائق للإنقاذ
GameConfig.PLAYER_MAX_HEALTH = 100

GameConfig.SHELTER_CENTER = Vector3.new(0, 3, -55)
GameConfig.SHELTER_SAFE_RADIUS = 18

GameConfig.FAMILY_MEMBERS = {
	{
		Id = "Wife",
		ArabicName = "الزوجة",
		ShirtColor = Color3.fromRGB(168, 62, 118),
		PantsColor = Color3.fromRGB(48, 52, 74),
		HairColor = Color3.fromRGB(45, 28, 18),
		SkinColor = Color3.fromRGB(240, 200, 168),
		Scale = 0.96,
		SpawnPos = Vector3.new(-32, 1.5, 24),
	},
	{
		Id = "Son",
		ArabicName = "الولد",
		ShirtColor = Color3.fromRGB(42, 125, 210),
		PantsColor = Color3.fromRGB(42, 54, 72),
		HairColor = Color3.fromRGB(28, 22, 18),
		SkinColor = Color3.fromRGB(238, 198, 164),
		Scale = 0.72,
		SpawnPos = Vector3.new(34, 1.5, 18),
	},
	{
		Id = "Daughter",
		ArabicName = "البنت",
		ShirtColor = Color3.fromRGB(232, 112, 152),
		PantsColor = Color3.fromRGB(210, 175, 225),
		HairColor = Color3.fromRGB(58, 34, 20),
		SkinColor = Color3.fromRGB(244, 204, 172),
		Scale = 0.68,
		SpawnPos = Vector3.new(12, 1.5, 52),
	},
}

GameConfig.WEAPONS = {
	M4Rifle = {
		Id = "M4Rifle",
		ArabicName = "بندقية M4 التكتيكية",
		Damage = 38,
		FireRate = 0.14,
		Range = 140,
		Pellets = 1,
		Spread = 0.015,
		Color = Color3.fromRGB(36, 40, 46),
		Accent = Color3.fromRGB(215, 155, 45),
		IsMelee = false,
	},
	Shotgun = {
		Id = "Shotgun",
		ArabicName = "شوزن قتالي",
		Damage = 24,
		FireRate = 0.68,
		Range = 65,
		Pellets = 6,
		Spread = 0.09,
		Color = Color3.fromRGB(46, 46, 50),
		Accent = Color3.fromRGB(130, 82, 46),
		IsMelee = false,
	},
	Pistol = {
		Id = "Pistol",
		ArabicName = "مسدس تكتيكي",
		Damage = 28,
		FireRate = 0.25,
		Range = 100,
		Pellets = 1,
		Spread = 0.02,
		Color = Color3.fromRGB(30, 34, 40),
		Accent = Color3.fromRGB(90, 195, 255),
		IsMelee = false,
	},
	Axe = {
		Id = "Axe",
		ArabicName = "فأس النجاة",
		Damage = 60,
		FireRate = 0.5,
		Range = 10,
		Pellets = 1,
		Spread = 0,
		Color = Color3.fromRGB(122, 74, 42),
		Accent = Color3.fromRGB(190, 198, 208),
		IsMelee = true,
	},
}

GameConfig.SUPPLIES = {
	{ Id = "Water", ArabicName = "ماء شرب", Color = Color3.fromRGB(56, 178, 245), Shape = "Bottle" },
	{ Id = "Food", ArabicName = "معلبات طعام", Color = Color3.fromRGB(230, 140, 45), Shape = "Can" },
	{ Id = "Medkit", ArabicName = "حقيبة إسعاف", Color = Color3.fromRGB(235, 58, 58), Shape = "Box" },
	{ Id = "Radio", ArabicName = "راديو طوارئ", Color = Color3.fromRGB(55, 65, 78), Shape = "Radio" },
	{ Id = "Ammo", ArabicName = "ذخيرة أسلحة", Color = Color3.fromRGB(92, 112, 62), Shape = "Crate" },
	{ Id = "Flashlight", ArabicName = "كشاف قوي", Color = Color3.fromRGB(245, 205, 55), Shape = "Cylinder" },
}

GameConfig.ZOMBIE_CONFIG = {
	MaxAlive = 9,
	SpawnInterval = 5.5,
	BaseHealth = 110,
	WalkSpeed = 12.5,
	Damage = 14,
	AttackCooldown = 1.15,
	AttackRange = 4.6,
}

return GameConfig
