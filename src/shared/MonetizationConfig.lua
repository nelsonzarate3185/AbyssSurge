-- Abyss Surge :: MonetizationConfig
-- IDs reales de Abyss Surge (experiencia 10782392153).
-- Los usa el servidor (para entregar) y el cliente (para dibujar la tienda).

local Config = {}

-- Pases de juego (compra única, permanente). Orden = orden en la tienda.
Config.GamePasses = {
	{ Id = "HunterRankC", PassId = 2113317102, Name = "Cazador Rango C", Price = "99 R$",
	  Desc = "Etiqueta de chat + 10 espacios de inventario [sin efecto: no hay inventario todavía]" },
	{ Id = "AutoLootCollector", PassId = 2113293156, Name = "Recolector Automático", Price = "199 R$",
	  Desc = "El botín ya se acredita solo al derrotar enemigos — este pase es cosmético" },
	{ Id = "DoubleXP", PassId = 2114477096, Name = "Doble XP", Price = "249 R$",
	  Desc = "x2 experiencia permanente en mazmorras" },
	{ Id = "HunterRankS", PassId = 2114725094, Name = "Cazador Rango S", Price = "499 R$",
	  Desc = "x1.5 oro y esencia en mazmorras" },
	{ Id = "ShadowMonarch", PassId = 2113569126, Name = "Monarca de Sombras", Price = "999 R$",
	  Desc = "Mascota sombra y cosméticos [sin efecto todavía: no hay esos sistemas]" },
}

-- Productos para desarrolladores (consumibles). Orden = orden en la tienda.
Config.Products = {
	{ Id = "Crystals100", ProductId = 3741733345, Name = "100 Cristales", Price = "49 R$",
	  Grant = { Type = "Crystals", Amount = 100 } },
	{ Id = "Crystals450", ProductId = 3741733530, Name = "450 Cristales", Price = "199 R$",
	  Grant = { Type = "Crystals", Amount = 450 } },
	{ Id = "Crystals1100", ProductId = 3741733594, Name = "1100 Cristales", Price = "449 R$",
	  Grant = { Type = "Crystals", Amount = 1100 } },
	{ Id = "Crystals2400", ProductId = 3741733636, Name = "2400 Cristales", Price = "899 R$",
	  Grant = { Type = "Crystals", Amount = 2400 } },
	{ Id = "Crystals5200", ProductId = 3741733686, Name = "5200 Cristales", Price = "1799 R$",
	  Grant = { Type = "Crystals", Amount = 5200 } },
	{ Id = "Revive", ProductId = 3741733868, Name = "Revivir", Price = "25 R$",
	  Grant = { Type = "ReviveToken", Amount = 1 }, Desc = "Un revivir gratis en tu próxima muerte" },
	{ Id = "DungeonKey", ProductId = 3741733921, Name = "Llave de Mazmorra", Price = "35 R$",
	  Grant = { Type = "DungeonKey", Amount = 1 }, Desc = "[sin efecto todavía: las mazmorras cuestan energía, no llaves]" },
	{ Id = "XPBoost30", ProductId = 3741733952, Name = "Boost XP 30 min", Price = "49 R$",
	  Grant = { Type = "XPBoost", Seconds = 1800 }, Desc = "x2 XP adicional por 30 minutos (se suma al pase Doble XP)" },
	{ Id = "PowerReroll", ProductId = 3741733990, Name = "Cambio de Poder", Price = "75 R$",
	  Grant = { Type = "PowerReroll", Amount = 1 }, Desc = "[sin efecto todavía: no existe el sorteo de poder]" },
}

return Config
