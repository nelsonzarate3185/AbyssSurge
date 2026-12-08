-- Abyss Surge :: BadgesConfig
-- Mapeo de los emblemas de logros a sus BadgeId reales del Creator Dashboard.
-- Completá BadgeId a medida que crees cada badge (Create → Badges en tu
-- experiencia). Mientras BadgeId sea nil, Badges.Award() no hace nada (no
-- falla, solo espera a que exista).

local BadgesConfig = {}

BadgesConfig.List = {
	{ Key = "Despertar",        Name = "Despertar",          BadgeId = nil },
	{ Key = "PrimeraMazmorra",  Name = "Primera Mazmorra",   BadgeId = nil },
	{ Key = "RangoC",           Name = "Rango C",            BadgeId = nil },
	{ Key = "RangoB",           Name = "Rango B",            BadgeId = nil },
	{ Key = "RangoA",           Name = "Rango A",            BadgeId = nil },
	{ Key = "RangoS",           Name = "Rango S",            BadgeId = nil },
	{ Key = "Monarca",          Name = "Monarca",            BadgeId = nil },
	{ Key = "Gremio",           Name = "Gremio",             BadgeId = nil }, -- sin sistema de clanes aún: queda sin otorgarse
	{ Key = "ExploradorAbisal", Name = "Explorador Abisal",  BadgeId = nil },
	{ Key = "UltimoCapitulo",   Name = "El Último Capítulo", BadgeId = nil },
}

return BadgesConfig
