-- Abyss Surge :: Badges
-- Otorga los emblemas de logros vía BadgeService, con dedupe en el perfil
-- para no repetir la llamada en cada sesión.

local BadgeService = game:GetService("BadgeService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BadgesConfig = require(ReplicatedStorage:WaitForChild("AbyssShared"):WaitForChild("BadgesConfig"))

local Badges = {}
Badges.Data = nil -- DataService, lo asigna Main

local byKey = {}
for _, entry in ipairs(BadgesConfig.List) do
	byKey[entry.Key] = entry
end

-- Otorga el badge `key` al jugador si todavía no lo tiene y ya existe su
-- BadgeId (creado en el Creator Dashboard). Seguro de llamar repetidas veces.
function Badges.Award(player, key)
	local entry = byKey[key]
	if not entry or not entry.BadgeId then return end

	local d = Badges.Data and Badges.Data.Get(player)
	if not d then return end
	d.Badges = d.Badges or {}
	if d.Badges[key] then return end

	local ok, hasBadge = pcall(function()
		return BadgeService:UserHasBadgeAsync(player.UserId, entry.BadgeId)
	end)
	if ok and hasBadge then
		d.Badges[key] = true
		return
	end

	local success, err = pcall(function()
		BadgeService:AwardBadge(player.UserId, entry.BadgeId)
	end)
	if success then
		d.Badges[key] = true
	else
		warn("[AbyssSurge] No se pudo otorgar el badge '" .. key .. "': " .. tostring(err))
	end
end

return Badges
