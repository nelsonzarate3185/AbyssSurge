-- Abyss Surge :: Configuración compartida (servidor + cliente)
-- Todo el balance del juego vive acá. Cambiá números sin tocar la lógica.

local Config = {}

Config.Version = "0.1.0"

---------------------------------------------------------------------
-- RANGOS (E -> SSS)
---------------------------------------------------------------------
Config.Ranks = {
	{ Name = "E",   Exp = 0,     Color = Color3.fromRGB(150, 150, 150) },
	{ Name = "D",   Exp = 100,   Color = Color3.fromRGB(110, 200, 110) },
	{ Name = "C",   Exp = 300,   Color = Color3.fromRGB(80, 160, 255) },
	{ Name = "B",   Exp = 700,   Color = Color3.fromRGB(170, 90, 255) },
	{ Name = "A",   Exp = 1500,  Color = Color3.fromRGB(255, 170, 40) },
	{ Name = "S",   Exp = 3000,  Color = Color3.fromRGB(255, 70, 70) },
	{ Name = "SS",  Exp = 6000,  Color = Color3.fromRGB(255, 40, 160) },
	{ Name = "SSS", Exp = 12000, Color = Color3.fromRGB(20, 0, 40) },
}

-- Cada rango sube HP/ATK/DEF un 15%
Config.RankStatBonus = 0.15

function Config.GetRankIndex(exp)
	local idx = 1
	for i, r in ipairs(Config.Ranks) do
		if exp >= r.Exp then
			idx = i
		end
	end
	return idx
end

---------------------------------------------------------------------
-- CLASES (stats base del documento de diseño)
---------------------------------------------------------------------
Config.ClassOrder = { "DarkSlayer", "PhantomGuard", "AbyssMage", "BeastHunter" }

Config.Classes = {
	DarkSlayer = {
		Name = "Dark Slayer",
		HP = 100, ATK = 12, DEF = 4, VEL = 9,
		Color = Color3.fromRGB(150, 40, 220),
		Desc = "Daño extremo y velocidad rápida. Muy frágil.",
		Abilities = { Q = "GolpeSombra", E = "PasoFantasma", R = "FilosNegros", F = "Ejecucion" },
	},
	PhantomGuard = {
		Name = "Phantom Guard",
		HP = 140, ATK = 8, DEF = 8, VEL = 5,
		Color = Color3.fromRGB(70, 130, 255),
		Desc = "Durabilidad extrema. Daño lento.",
		Abilities = { Q = "GolpeEscudo", E = "MuroEspectral", R = "OndaChoque", F = "BastionEterno" },
	},
	AbyssMage = {
		Name = "Abyss Mage",
		HP = 90, ATK = 9, DEF = 5, VEL = 10,
		Color = Color3.fromRGB(0, 220, 200),
		Desc = "Área devastadora. Muy frágil.",
		Abilities = { Q = "OrbeAbisal", E = "NovaOscura", R = "Parpadeo", F = "LluviaAbismo" },
	},
	BeastHunter = {
		Name = "Beast Hunter",
		HP = 110, ATK = 11, DEF = 6, VEL = 8,
		Color = Color3.fromRGB(240, 140, 40),
		Desc = "Equilibrado y escalable. Versátil.",
		Abilities = { Q = "Zarpazo", E = "FlechaBestial", R = "LlamadoManada", F = "FuriaSalvaje" },
	},
}

---------------------------------------------------------------------
-- HABILIDADES
-- Kind: melee (cono frontal) | aoe (círculo) | projectile (línea)
--       dash (avance + daño) | shield | heal | buff | summon
-- Tiers: nombres por nivel de evolución (1..4). Mult escala por tier.
---------------------------------------------------------------------
Config.MaxTier = 4
Config.TierMult = { 1.0, 1.35, 1.75, 2.2 }
Config.TierRankReq = { 1, 2, 4, 6 } -- índice de rango mínimo: E, D, B, S
Config.UpgradeCost = {
	[2] = { Gold = 150, Essence = 15 },
	[3] = { Gold = 600, Essence = 60 },
	[4] = { Gold = 2000, Essence = 200 },
}

Config.Abilities = {
	-- DARK SLAYER
	GolpeSombra = {
		Kind = "melee", Mult = 1.0, Range = 9, Cooldown = 2, Color = Color3.fromRGB(150, 40, 220),
		Tiers = { "Golpe Sombra", "Cortadura Abismo", "Tornado Oscuro", "Invocación Espectros" },
		-- Evolución especial: tier 3 se vuelve AoE, tier 4 además invoca espectros
		TierKind = { [3] = "aoe", [4] = "aoe" }, SummonAtTier = 4,
	},
	PasoFantasma = { Kind = "dash", Mult = 0.8, Range = 22, Cooldown = 5, Color = Color3.fromRGB(120, 0, 200),
		Tiers = { "Paso Fantasma", "Paso Fantasma II", "Paso del Vacío", "Paso del Monarca" } },
	FilosNegros = { Kind = "projectile", Mult = 1.5, Range = 40, Cooldown = 6, Color = Color3.fromRGB(60, 0, 90),
		Tiers = { "Filos Negros", "Filos Negros II", "Tormenta de Filos", "Mil Filos" } },
	Ejecucion = { Kind = "melee", Mult = 4.0, Range = 11, Cooldown = 15, Color = Color3.fromRGB(255, 0, 80),
		Tiers = { "Ejecución", "Ejecución II", "Sentencia Abisal", "Juicio del Monarca" } },

	-- PHANTOM GUARD
	GolpeEscudo = { Kind = "melee", Mult = 1.1, Range = 8, Cooldown = 2, Color = Color3.fromRGB(70, 130, 255),
		Tiers = { "Golpe de Escudo", "Golpe de Escudo II", "Impacto Titánico", "Martillo Celestial" } },
	MuroEspectral = { Kind = "shield", Mult = 0, Duration = 4, Reduction = 0.6, Cooldown = 12, Color = Color3.fromRGB(150, 200, 255),
		Tiers = { "Muro Espectral", "Muro Espectral II", "Fortaleza Espectral", "Égida Eterna" } },
	OndaChoque = { Kind = "aoe", Mult = 1.3, Range = 14, Cooldown = 7, Color = Color3.fromRGB(100, 170, 255),
		Tiers = { "Onda de Choque", "Onda de Choque II", "Terremoto", "Colapso Estelar" } },
	BastionEterno = { Kind = "heal", Mult = 0, HealPct = 0.35, Duration = 4, Reduction = 0.4, Cooldown = 20, Color = Color3.fromRGB(120, 255, 180),
		Tiers = { "Bastión Eterno", "Bastión Eterno II", "Santuario", "Inmortal" } },

	-- ABYSS MAGE
	OrbeAbisal = { Kind = "projectile", Mult = 1.4, Range = 45, Cooldown = 2, Color = Color3.fromRGB(0, 220, 200),
		Tiers = { "Orbe Abisal", "Orbe Abisal II", "Orbe Gemelo", "Singularidad" } },
	NovaOscura = { Kind = "aoe", Mult = 1.6, Range = 16, Cooldown = 6, Color = Color3.fromRGB(80, 0, 160),
		Tiers = { "Nova Oscura", "Nova Oscura II", "Supernova Abisal", "Big Bang Negro" } },
	Parpadeo = { Kind = "dash", Mult = 0.5, Range = 28, Cooldown = 5, Color = Color3.fromRGB(0, 255, 255),
		Tiers = { "Parpadeo", "Parpadeo II", "Salto Dimensional", "Desplazamiento Abisal" } },
	LluviaAbismo = { Kind = "aoe", Mult = 3.0, Range = 26, Cooldown = 16, Color = Color3.fromRGB(150, 0, 255),
		Tiers = { "Lluvia del Abismo", "Lluvia del Abismo II", "Diluvio Abisal", "Fin del Mundo" } },

	-- BEAST HUNTER
	Zarpazo = { Kind = "melee", Mult = 1.3, Range = 9, Cooldown = 2, Color = Color3.fromRGB(240, 140, 40),
		Tiers = { "Zarpazo", "Zarpazo II", "Garra Salvaje", "Garra del Rey Bestia" } },
	FlechaBestial = { Kind = "projectile", Mult = 1.5, Range = 50, Cooldown = 4, Color = Color3.fromRGB(255, 200, 80),
		Tiers = { "Flecha Bestial", "Flecha Bestial II", "Flecha Perforante", "Flecha del Cazador Eterno" } },
	LlamadoManada = { Kind = "summon", Mult = 0.6, Duration = 10, Count = 2, Cooldown = 18, Color = Color3.fromRGB(200, 120, 40),
		Tiers = { "Llamado de la Manada", "Llamado de la Manada II", "Manada Alfa", "Ejército Bestial" } },
	FuriaSalvaje = { Kind = "buff", Mult = 0, Duration = 8, AtkBonus = 0.5, Cooldown = 20, Color = Color3.fromRGB(255, 60, 0),
		Tiers = { "Furia Salvaje", "Furia Salvaje II", "Frenesí", "Sangre de Bestia" } },
}

-- Ataque básico (click / botón)
Config.BasicAttack = { Mult = 1.0, Range = 8 }
function Config.BasicCooldown(vel)
	return math.max(0.35, 1.2 - vel * 0.06)
end

Config.CritChance = 0.12
Config.CritMult = 2.0
Config.DodgeCooldown = 1.5
Config.DodgeIFrames = 0.45

function Config.GetAbilityName(abilityId, tier)
	local a = Config.Abilities[abilityId]
	if not a then return abilityId end
	return a.Tiers[tier] or a.Tiers[1]
end

function Config.GetAbilityKind(abilityId, tier)
	local a = Config.Abilities[abilityId]
	if a.TierKind and a.TierKind[tier] then
		return a.TierKind[tier]
	end
	return a.Kind
end

---------------------------------------------------------------------
-- ENEMIGOS
---------------------------------------------------------------------
Config.Enemies = {
	Goblin = { Name = "Goblin Sombrío", HP = 40, ATK = 7, DEF = 1, Speed = 14, Range = 5, AtkCd = 1.4, Size = 0.8,
		Color = Color3.fromRGB(70, 110, 50), Eye = Color3.fromRGB(255, 60, 60), Exp = 6, Gold = 4 },
	Lobo = { Name = "Lobo Abisal", HP = 55, ATK = 10, DEF = 2, Speed = 20, Range = 5, AtkCd = 1.1, Size = 0.9,
		Color = Color3.fromRGB(40, 40, 60), Eye = Color3.fromRGB(0, 255, 255), Exp = 9, Gold = 6 },
	Caballero = { Name = "Caballero Hueco", HP = 120, ATK = 16, DEF = 6, Speed = 11, Range = 6, AtkCd = 1.8, Size = 1.2,
		Color = Color3.fromRGB(90, 90, 100), Eye = Color3.fromRGB(255, 140, 0), Exp = 18, Gold = 12 },
	Espectro = { Name = "Espectro", HP = 80, ATK = 20, DEF = 3, Speed = 17, Range = 6, AtkCd = 1.5, Size = 1.0,
		Color = Color3.fromRGB(160, 140, 255), Eye = Color3.fromRGB(255, 255, 255), Exp = 15, Gold = 10, Ghost = true },
	Cultista = { Name = "Cultista de Vor", HP = 160, ATK = 26, DEF = 8, Speed = 15, Range = 6, AtkCd = 1.3, Size = 1.1,
		Color = Color3.fromRGB(60, 0, 20), Eye = Color3.fromRGB(255, 0, 0), Exp = 30, Gold = 20 },

	-- JEFES
	ReyGoblin = { Name = "Rey Goblin", HP = 450, ATK = 14, DEF = 3, Speed = 12, Range = 8, AtkCd = 1.6, Size = 2.0, Boss = true,
		Color = Color3.fromRGB(90, 140, 40), Eye = Color3.fromRGB(255, 220, 0), Exp = 50, Gold = 40, SlamDmg = 25, SlamRadius = 16 },
	Alfa = { Name = "Alfa del Bosque Marchito", HP = 900, ATK = 20, DEF = 5, Speed = 18, Range = 8, AtkCd = 1.3, Size = 2.2, Boss = true,
		Color = Color3.fromRGB(30, 30, 45), Eye = Color3.fromRGB(0, 255, 200), Exp = 100, Gold = 80, SlamDmg = 40, SlamRadius = 18 },
	Lich = { Name = "Lich de Cenizas", HP = 1800, ATK = 30, DEF = 8, Speed = 12, Range = 9, AtkCd = 1.5, Size = 2.4, Boss = true,
		Color = Color3.fromRGB(200, 190, 170), Eye = Color3.fromRGB(120, 255, 0), Exp = 200, Gold = 150, SlamDmg = 60, SlamRadius = 20 },
	Devorador = { Name = "Devorador de las Profundidades", HP = 3500, ATK = 42, DEF = 12, Speed = 13, Range = 10, AtkCd = 1.4, Size = 2.8, Boss = true,
		Color = Color3.fromRGB(25, 0, 50), Eye = Color3.fromRGB(255, 0, 255), Exp = 400, Gold = 300, SlamDmg = 90, SlamRadius = 22 },
	Vor = { Name = "VOR, Líder de la Gremio Oscura", HP = 9000, ATK = 60, DEF = 18, Speed = 16, Range = 10, AtkCd = 1.2, Size = 2.6, Boss = true,
		Color = Color3.fromRGB(15, 15, 15), Eye = Color3.fromRGB(255, 0, 40), Exp = 1000, Gold = 800, SlamDmg = 140, SlamRadius = 24, Final = true },
}

---------------------------------------------------------------------
-- MAZMORRAS: 3 pisos + 1 jefe. Costo: 10 energía.
-- Floors: lista de oleadas {tipo, cantidad}
---------------------------------------------------------------------
Config.EnergyMax = 100
Config.EnergyCost = 10
Config.EnergyRegenSeconds = 30 -- 1 punto cada 30 s

Config.Difficulties = {
	{ Id = "Normal",    Name = "Normal",    Mult = 1.0, Reward = 1.0, Color = Color3.fromRGB(90, 200, 90) },
	{ Id = "Hard",      Name = "Hard",      Mult = 1.8, Reward = 1.8, Color = Color3.fromRGB(255, 170, 40) },
	{ Id = "Imposible", Name = "Imposible", Mult = 3.0, Reward = 3.0, Color = Color3.fromRGB(255, 40, 40) },
}

Config.DungeonOrder = { "Grieta", "Bosque", "Cripta", "Profundidades", "Ciudadela" }

Config.Dungeons = {
	Grieta = {
		Name = "Grieta de los Goblins", MinRank = 1, Act = "Acto I",
		Floor = Color3.fromRGB(60, 50, 40), Accent = Color3.fromRGB(120, 255, 80),
		Floors = { { { "Goblin", 3 } }, { { "Goblin", 5 } }, { { "Goblin", 4 }, { "Lobo", 1 } } },
		Boss = "ReyGoblin", Exp = 60, Gold = 50, Essence = 5,
	},
	Bosque = {
		Name = "Bosque Marchito", MinRank = 2, Act = "Acto II",
		Floor = Color3.fromRGB(30, 45, 35), Accent = Color3.fromRGB(0, 255, 200),
		Floors = { { { "Lobo", 4 } }, { { "Lobo", 3 }, { "Goblin", 4 } }, { { "Lobo", 6 } } },
		Boss = "Alfa", Exp = 140, Gold = 110, Essence = 12,
	},
	Cripta = {
		Name = "Cripta Hueca", MinRank = 3, Act = "Acto III",
		Floor = Color3.fromRGB(55, 55, 60), Accent = Color3.fromRGB(255, 140, 0),
		Floors = { { { "Caballero", 3 } }, { { "Espectro", 3 }, { "Caballero", 2 } }, { { "Espectro", 5 } } },
		Boss = "Lich", Exp = 300, Gold = 220, Essence = 25,
	},
	Profundidades = {
		Name = "Profundidades del Abismo", MinRank = 4, Act = "Acto IV",
		Floor = Color3.fromRGB(20, 5, 35), Accent = Color3.fromRGB(255, 0, 255),
		Floors = { { { "Espectro", 4 }, { "Caballero", 2 } }, { { "Cultista", 3 } }, { { "Cultista", 3 }, { "Espectro", 3 } } },
		Boss = "Devorador", Exp = 600, Gold = 450, Essence = 50,
	},
	Ciudadela = {
		Name = "Ciudadela de Vor", MinRank = 6, Act = "Acto V",
		Floor = Color3.fromRGB(15, 10, 10), Accent = Color3.fromRGB(255, 0, 40),
		Floors = { { { "Cultista", 4 } }, { { "Cultista", 3 }, { "Caballero", 3 } }, { { "Cultista", 5 }, { "Espectro", 3 } } },
		Boss = "Vor", Exp = 1500, Gold = 1200, Essence = 120,
	},
}

---------------------------------------------------------------------
-- MONETIZACIÓN (sin pay2win)
-- Poné los IDs de tus Developer Products (Creator Dashboard). 0 = desactivado.
---------------------------------------------------------------------
Config.StartingGems = 50
Config.GemProducts = {
	{ ProductId = 0, Gems = 100,  Label = "100 Gemas" },
	{ ProductId = 0, Gems = 500,  Label = "500 Gemas" },
	{ ProductId = 0, Gems = 1200, Label = "1200 Gemas" },
}
Config.GemCosts = { EnergyRefill = 10, Revive = 50 }

---------------------------------------------------------------------
-- FINALES (Acto VI)
---------------------------------------------------------------------
Config.Endings = {
	{ Id = "Union",      Name = "Unión",       Desc = "Unís el Abismo y la humanidad. Kael lucha a tu lado.", Title = "El Puente" },
	{ Id = "Sacrificio", Name = "Sacrificio",  Desc = "Sellás el Abismo con tu propio poder.",                 Title = "El Sello" },
	{ Id = "NuevoLider", Name = "Nuevo Líder", Desc = "Tomás el trono de Vor y gobernás las sombras.",          Title = "Monarca Abisal" },
}

return Config
