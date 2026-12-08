-- Abyss Surge :: BadgesConfig
-- Mapeo de los emblemas de logros a sus BadgeId reales del Creator Dashboard.
-- Completá BadgeId a medida que crees cada badge (Create → Badges en tu
-- experiencia). Mientras BadgeId sea nil, Badges.Award() no hace nada (no
-- falla, solo espera a que exista).

local BadgesConfig = {}

BadgesConfig.List = {
	{ Key = "Despertar",        Name = "Despertar",          BadgeId = 2335400616689399 },
	{ Key = "PrimeraMazmorra",  Name = "Primera Mazmorra",   BadgeId = 2507264160928522 },
	{ Key = "RangoC",           Name = "Rango C",            BadgeId = 1457128593102604 },
	{ Key = "RangoB",           Name = "Rango B",            BadgeId = 493435677402031 },
	{ Key = "RangoA",           Name = "Rango A",            BadgeId = 4161524061875344 },
	{ Key = "RangoS",           Name = "Rango S",            BadgeId = nil },
	{ Key = "Monarca",          Name = "Monarca",            BadgeId = nil },
	{ Key = "Gremio",           Name = "Gremio",             BadgeId = nil }, -- sin sistema de clanes aún: queda sin otorgarse
	{ Key = "ExploradorAbisal", Name = "Explorador Abisal",  BadgeId = nil },
	{ Key = "UltimoCapitulo",   Name = "El Último Capítulo", BadgeId = nil },
}

return BadgesConfig
