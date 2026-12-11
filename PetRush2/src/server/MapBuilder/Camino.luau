-- Camino.luau
-- Dos caminos adoquinados que salen de la Plaza hacia el Lago (este) y el Taller (oeste),
-- con farolas de bastón, guirnaldas cruzando el camino, bastones de caramelo y carteles.
--
-- Medidas (studs): ancho 12 · largo de x=34 a x=168 por cada lado · farolas de 9 de alto
-- cada ~20 studs, alternando lados (z = ±9.5) · bancos de nieve de 2.4 de ancho en los bordes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage:WaitForChild("PetRush"):WaitForChild("Theme"))
local Util = require(script.Parent.Util)
local Props = require(script.Parent.Props)

local C = Theme.Colors
local M = Util.Mat

local Camino = {}

local PATH_COLOR = Color3.fromRGB(150, 140, 150)
local START_X = 34
local END_X = 168
-- x de cada farola (valor absoluto). Todas quedan fuera del anillo de aparición de la Plaza (r>60).
local LAMP_X = { 64, 84, 104, 124, 144, 164 }

function Camino.Build(root: Instance)
	local folder = Util.Folder(root, "Camino")

	for _, side in ipairs({ 1, -1 }) do
		local length = END_X - START_X
		local centerX = side * (START_X + END_X) / 2

		Util.Part(
			folder,
			"Adoquin",
			Vector3.new(length, 0.3, 12),
			CFrame.new(centerX, 0.15, 0),
			PATH_COLOR,
			M.Cobble,
			true
		)
		for _, z in ipairs({ -7.4, 7.4 }) do
			Util.Part(
				folder,
				"BancoNieve",
				Vector3.new(length, 0.9, 2.4),
				CFrame.new(centerX, 0.35, z),
				C.Snow,
				M.Snow,
				false
			)
		end

		-- farolas alternando lados + guirnaldas entre ellas
		local tops = {}
		for i, x in ipairs(LAMP_X) do
			local z = if i % 2 == 1 then 9.5 else -9.5
			table.insert(tops, Props.LampPost(folder, Vector3.new(side * x, 0, z), 9))
		end
		for i = 1, #tops - 1 do
			Props.StringLights(folder, tops[i], tops[i + 1], 1.8, 9, 0.55, i + (if side == 1 then 0 else 2))
		end

		-- bastones de caramelo en el borde, entre farolas
		for i = 0, 5 do
			local x = side * (74 + i * 18)
			local z = if i % 2 == 0 then -8.6 else 8.6
			Props.CandyCane(folder, Vector3.new(x, 0, z), 4)
		end

		-- cartel de dirección a la salida de la Plaza (mira hacia la Plaza)
		local signX = side * 72
		local post = Vector3.new(signX, 0, 14)
		Util.Cylinder(
			folder,
			"PosteCartel",
			0.35,
			5,
			CFrame.new(post + Vector3.new(0, 2.5, 0)),
			C.WoodDark,
			M.Wood,
			true
		)
		local facing =
			CFrame.lookAt(post + Vector3.new(0, 4.6, 0), post + Vector3.new(0, 4.6, 0) + Vector3.new(-side, 0, 0))
		local text = if side == 1 then "LAGO HELADO >>" else "<< TALLER DE SANTA"
		Util.Sign(folder, "CartelDireccion", Vector3.new(11, 2.4, 0.5), facing, text, C.Gold, C.WoodDark, M.Planks)
	end
end

return Camino
