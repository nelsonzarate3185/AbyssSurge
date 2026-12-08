-- Abyss Surge :: Regeneración (reemplaza el script "Health" por defecto de Roblox)
-- Solo regenera vida en la Aldea, no dentro de las mazmorras.
local Players = game:GetService("Players")
local char = script.Parent
local hum = char:WaitForChild("Humanoid")
local player = Players:GetPlayerFromCharacter(char)

while char.Parent and hum.Health > 0 do
	task.wait(1)
	if player and not player:GetAttribute("InDungeon") and hum.Health < hum.MaxHealth then
		hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * 0.06)
	end
end
