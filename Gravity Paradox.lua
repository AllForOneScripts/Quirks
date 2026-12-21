-- =====================================================================
-- v25: PIEDRA AEREA. Pega TODO este bloque en tu script JUSTO ANTES de la ultima linea "return M".
--   Sin teclas        : clavado en el aire (no caes, no derivas, miras donde sea)
--   W / S / A / D     : adelante (hacia la mira) / atras / laterales, respuesta inmediata
--   Space / Ctrl      : subir / bajar
--   Toque corto       : paso corto (ajuste fino para golpear). Mantener = velocidad completa
--   Doble toque W     : postcombustion (manten el 2o toque)
--   Doble toque A / D : tonel evasivo      E / R / X : loop / Immelmann / Split-S
-- =====================================================================
;(function()
	-- CAUSA DE LA CAIDA LIBRE: al inclinarte, el Humanoid entraba en "FallingDown", el guardian lo tomaba
	-- como "el juego controla al personaje" y apagaba la antigravedad.
	table.insert(estadosVuelo, Enum.HumanoidStateType.FallingDown)

	local integridadBase = GH.Integridad
	local ultimoMotivo

	GH.Integridad = function()
		if humanoid and humanoid:GetState() == Enum.HumanoidStateType.FallingDown then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end

		local motivo = integridadBase()

		-- diagnostico: si algo mas te quita el vuelo, sale en la consola (F9)
		if motivo and motivo ~= ultimoMotivo then warn("[GravityParadox] vuelo cedido: " .. motivo) end
		ultimoMotivo = motivo

		return motivo
	end

	local S = {
		VEL_TOQUE = 70,       -- velocidad al empezar a pulsar (precision)
		VEL_COMBATE = 165,    -- velocidad manteniendo la tecla
		VEL_POSTCOMB = 340,
		VEL_MANIOBRA = 140,   -- loops y toneles
		ARRANQUE = 0.12,      -- segundos de VEL_TOQUE a VEL_COMBATE
		ANCLA_FUERZA = 20,    -- cuanto te devuelve a tu sitio si te empujan
		ANCLA_SOLTAR = 8,     -- si el juego te mueve mas de esto (studs), se ancla en el sitio nuevo
		GIRO = 35,            -- rapidez con la que el cuerpo sigue la mira
	}

	GH.CAZA.BARRIL_DURACION = 0.28
	GH.CAZA.BARRIL_RADIO = 7

	local ancla, tEntrada, ult = nil, nil, 0
	local alabeo, rumboPrev = 0, nil

	local function tecla(k)
		return UserInputService:GetFocusedTextBox() == nil and UserInputService:IsKeyDown(Enum.KeyCode[k])
	end

	local function eje(mas, menos)
		return (tecla(mas) and 1 or 0) - (tecla(menos) and 1 or 0)
	end

	GH.CazaVelocidad = function()
		local z = GH.cz
		if not z.sync then GH.CazaSync() end

		local ahora = tick()
		if ahora - ult > 0.1 then ancla, tEntrada = nil, nil end -- veniamos de un dash, agarre, etc.
		ult = ahora
		vuelo.ult = ahora

		local aim = GH.DireccionMira() or rootPart.CFrame.LookVector
		local plano = GH.yawSuave or Vector3.new(aim.X, 0, aim.Z)
		plano = plano.Magnitude > 0.01 and plano.Unit or Vector3.zAxis
		local derecha = plano:Cross(Vector3.yAxis)

		local dir = aim * eje("W", "S") + derecha * eje("D", "A")
		local subir = eje("Space", "LeftControl")
		if subir == 0 and tecla("RightControl") then subir = -1 end
		dir = dir + Vector3.new(0, subir, 0)

		local v

		if z.man or z.barril then
			ancla, tEntrada = nil, nil
			v = z.ori.LookVector * S.VEL_MANIOBRA + z.vt
		elseif dir.Magnitude > 0.01 then
			ancla = nil
			tEntrada = tEntrada or ahora

			local k = math.clamp((ahora - tEntrada) / S.ARRANQUE, 0, 1)
			local rap = S.VEL_TOQUE + (S.VEL_COMBATE - S.VEL_TOQUE) * k
			if z.postcomb and tecla("W") then rap = S.VEL_POSTCOMB end

			v = dir.Unit * rap
		else
			local pos = rootPart.Position

			if tEntrada then -- acaba de soltar: frenada en el mismo frame
				tEntrada = nil
				rootPart.AssemblyLinearVelocity = Vector3.zero
			elseif not ancla or (ancla - pos).Magnitude > S.ANCLA_SOLTAR then
				ancla = pos
			end

			v = ancla and (ancla - pos) * S.ANCLA_FUERZA or Vector3.zero
		end

		z.vel, z.speed = v, v.Magnitude

		return v, ACEL_DASH
	end

	local orientarBase = GH.CazaOrientar

	GH.CazaOrientar = function(dt)
		local z = GH.cz

		-- loops y toneles usan la rotacion original
		if z.man or z.barril then
			rumboPrev = nil
			return orientarBase(dt)
		end

		if not (GH.gyro and GH.gyro.Parent == rootPart) then GH.CrearGiro() end
		local g = GH.gyro
		if not g then return end
		if not z.sync then GH.CazaSync() end

		if humanoid.AutoRotate then
			GH.autoRotatePrev = true
			humanoid.AutoRotate = false
		end

		g.Enabled = true
		g.Responsiveness = 200

		dt = math.clamp(dt, 1 / 240, 0.1)

		local aim = GH.DireccionMira() or rootPart.CFrame.LookVector
		local rumbo = math.atan2(-aim.X, -aim.Z)
		local giro = rumboPrev and ((rumbo - rumboPrev + math.pi) % (2 * math.pi) - math.pi) / dt or 0
		rumboPrev = rumbo

		local objetivo = math.clamp(giro * 0.12, -1, 1) - eje("D", "A") * math.rad(35)
		alabeo = alabeo + (objetivo - alabeo) * (1 - math.exp(-18 * dt))

		local meta = CFrame.lookAt(Vector3.zero, aim) * CFrame.Angles(0, 0, alabeo)

		z.ori = z.ori:Lerp(meta, 1 - math.exp(-S.GIRO * dt))
		z.wX, z.wY, z.wZ, z.giro = 0, 0, 0, math.abs(giro)
		z.cfEsc = z.ori
		g.CFrame = z.ori
	end
end)()
