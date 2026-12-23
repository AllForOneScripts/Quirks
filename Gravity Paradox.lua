-- Gravity Paradox v31 (mirada vertical 360 con los controles de Roblox; sin maniobras acrobaticas)
-- Gravity Paradox v29 (se quita la camara 360: vuelve la camara normal de Roblox)
-- Gravity Paradox v28 (dash dirigibles, laterales de 100 studs, AA / DD sin trayectoria fija)
-- Gravity Paradox v27 (camara con giro vertical de 360 grados en vuelo)
-- Gravity Paradox v26 (combate aereo: piedra, maniobras de pelea con lock, mega turbo restaurado)
-- Gravity Paradox v24 (sobre v23: modo caza sin teclas = sin movimiento, sin llama, mucha mas agilidad, postcombustion con doble toque en W)
-- Gravity Paradox v23 (sobre v22: MODO CAZA: vuelo estilo caza con alabeo 3D, postcombustion, toneles, loops, Immelmann y Split-S; V alterna con el vuelo clasico)
-- Gravity Paradox v21 (sobre v20: dash adelante/atras/laterales con +25% de potencia, ajustable con GH.POTENCIA_DASH)
-- Gravity Paradox v20 (sobre v19: bloqueo con F portado de Fly: misma animacion y mismo comportamiento de respiracion)
-- Gravity Paradox v19 (sobre v18: optimizacion de rendimiento: escrituras a constraints solo si cambian, viento y estelas
-- mas baratos, guardian mas liviano y perfilador eliminado)
-- Gravity Paradox v16 (sobre v15: inclinacion del cuerpo con el cursor, direccion de vuelo mas pulida y dash lateral con la pose lateral sostenida)
-- Gravity Paradox v12 (sobre v11: giro estable con AlignOrientation + anti-volteo, viento desde el cuerpo, dash sin frenazo final)
-- Gravity Paradox v11: dash con control lateral, el vuelo solo se apaga con la tecla de vuelo,
-- mega turbo hacia arriba estilo Fly (mantener Space) y anti-tambaleo.
local M = {}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

local ENV = (typeof(getgenv) == "function" and getgenv()) or _G

local POTENCIA_ASCENSO = 2
local ALTURA_DESPEGUE = 60
local TIEMPO_ASCENSO_DESPEGUE = 0.45
local ACEL_ASCENSO_BURST = 900
local IMPULSO_EXPLOSIVO_XZ = 120

local VELOCIDAD_VUELO = 92
local PITCH_ZONA_MUERTA = 7
local FACTOR_ATRAS = 0.8
local FACTOR_LATERAL = 0.92
local FACTOR_SUBIDA = 1.7
local FACTOR_PICADA = 2.3
local ACEL_VERTICAL_EXTRA = 0.9
local SUAVIZADO_ENTRADA = 18
local RAMPA_ARRANQUE = 0.15
local FRENADO_ARRASTRE = 2.4
local VELOCIDAD_CAIDA_PLANEO = 0
local VELOCIDAD_SUSTENTACION = 0

local ACEL_HORIZONTAL = 300
local ACEL_FRENADO = 60
local ACEL_EXCESO_VELOCIDAD = 70
local GIRO_BOOST_VUELO = 1.0
local ACEL_VERTICAL_FRENAR_SOSTENIENDO = 25
local ACEL_VERTICAL_FRENAR_SUELTO = 70

local DISTANCIA_OBJETIVO_SLAM = 30
local TIEMPO_PEGADO_CABEZA = 0.22
local VELOCIDAD_DESCENSO_SLAM = -140

local AJUSTE_ALTURA_CABEZA_SLAM = -3.5

local PREDICCION_MOVIMIENTO_SLAM = 0.12
local TIEMPO_GUIADO_DESCENSO_SLAM = 0.38
local DISTANCIA_MAX_CORRECCION_SLAM = 24
local ALCANCE_VERTICAL_HITBOX_SLAM = 3
local MARGEN_SEGURO_SUELO_SLAM = 0.75

local COLOR_AFO = Color3.fromRGB(255, 214, 20)
local COLOR_AFO_CLARO = Color3.fromRGB(255, 232, 70)
local COLOR_AFO_OSCURO = Color3.fromRGB(230, 170, 10)
local COLOR_RAYO = Color3.fromRGB(255, 222, 40)
local COLOR_ESPINA_OSCURA = Color3.fromRGB(55, 45, 20)
local COLOR_AIRE = Color3.fromRGB(255, 212, 30)
local COLOR_AIRE_OSCURO = Color3.fromRGB(205, 150, 10)
local ALFA_MAX = 0.75

local FLY_RING = "rbxassetid://12914395250"
local FLY_AIRSHOCK = "rbxassetid://112096280571499"
local FLY_STREAK = "rbxassetid://106822944701902"
local IDS_MEGA = {
	shock = "rbxassetid://117592591478260",
	sfx = "rbxassetid://111391583223900",
}

local IDS_SFX = {
	elevar = "rbxassetid://97849925223786",
	aterrizaje = "rbxassetid://121663969839080",
}

local ANILLOS_CARGA = 2
local RADIO_CARGA = 4.5
local PERIODO_CARGA = 0.45

local DURACION_ONDA_PIES = 0.32
local RADIO_ONDA_PIES = 8
local VELOCIDAD_CHORRO = 85
local ARRASTRE_AIRE = 3.2
local ANGULO_CONO_GRADOS = 20
local RADIO_BASE_CHORRO = 1.4
local ANILLOS_CONO = 7
local SEPARACION_PARCELAS = 0.028
local VIDA_PARCELA = 0.4
local DURACION_SALPICADURA = 0.28
local DELTA_V_REF = (POTENCIA_ASCENSO + 1) * ALTURA_DESPEGUE / TIEMPO_ASCENSO_DESPEGUE - VELOCIDAD_CAIDA_PLANEO

local VIENTO_ACTIVO = true
local VIENTO_VEL_MIN = 6
local VIENTO_VEL_MAX = 240
local VIENTO_RAYAS = 3 -- v19: antes 4 (v16: 8). Cada Trail se reconstruye cada frame y a velocidad de picada es lo que mas pesa
local VIENTO_VIDA = 0.3
local VIENTO_LARGO_MAX = 28
local DURACION_IMPACTO = 0.3
local RADIO_IMPACTO = 6

local ALTURA_MIN_EPICA = 8
local ALTURA_CAIDA_MAX = 1500
local ALTURA_IMPACTO_MIN = 12
local EFECTO_ATERRIZAJE_NATURAL = true
local ALTURA_REF_IMPACTO_NATURAL = 45

local CONTROL_VERTICAL_CON_CAMARA = true
local VELOCIDAD_ASCENSO_MAX = 190
local VELOCIDAD_PICADA_MAX = 280
local VELOCIDAD_BOOST = 1.7
local TECLA_DASH = Enum.KeyCode.Q
local TECLA_VUELO = Enum.KeyCode.C

local DISTANCIA_DASH = 267
local DURACION_DASH = 0.45
local GIRO_DASH = 4.5
local ZONA_MUERTA_Y_DASH = 0.15
local ESCALA_ONDA_MEGA = 0.55
local ENFRIAMIENTO_DASH = 0.2
local DISTANCIA_DASH_ATRAS = 90
local DURACION_DASH_ATRAS = 0.3
local DISTANCIA_DASH_LATERAL = 80
local DURACION_DASH_LATERAL = 0.3
local BUFFER_DASH = 0.18
local ACEL_DASH = 100000

local AGARRE_ACTIVO = true
local AGARRE_DISTANCIA = 14
local AGARRE_ANTICIPACION = 0.05
local AGARRE_TOLERANCIA = 12
local AGARRE_DURACION = 0.2
local AGARRE_DISTANCIA_ATRAS = 2.8
local AGARRE_ALTURA = 0
local AGARRE_SOLTAR_RETROCEDER = true
local AGARRE_MARGEN_VACIO = 80
local AGARRE_MAX_TOTAL = 1.6
local AGARRE_PRED_MIN = 0.03
local AGARRE_PRED_MAX = 0.12
local AGARRE_PRED_DIST = 4
local AGARRE_PRED_CAIDA = 3
local AGARRE_VEL_SANA = 70
local AGARRE_CAIDA_DISPARO = 20
local AGARRE_CAIDA_ATERRIZA = 4
local AGARRE_CAIDA_CABEZA_TIEMPO = 0.22
local AGARRE_CAIDA_VEL_CABEZA = -20
local AGARRE_CAIDA_VEL_SUELTA = -140
local AGARRE_ALCANCE_VERTICAL = 3
local AGARRE_MARGEN_SUELO = 0.75
local AGARRE_AJUSTE_CABEZA = -3.5

local IMPACTO_VEL_Y_MIN = 30
local IMPACTO_ESCALA_VEL = 0.45

local TP_Y_REPETICIONES = 4
local TP_Y_ALTURAS = { 0.6, 0, 0.3, 0 }

local _conns = {}
local _charConns = {}
local _isActive = false
local _keys = {}

local isHoldingSpace = false
local isFloating = false

-- v7: config y estado nuevos en UNA tabla (evita pasar el limite de locals del chunk)
local GH = {
	TIEMPO_ACTIVAR = 0.75,            -- mantener Space en tierra/aire para activar el vuelo (s)
	TIEMPO_ACTIVAR_TRAS_SLAM = 0.45,  -- mismo, si acabas de aplastar el suelo
	TIEMPO_ACTIVAR_HERIDO = 0.25,     -- mismo, si te hirieron hace poco
	INICIO_VISUAL_FRACCION = 0.45,
	INICIO_VISUAL_MIN = 0.1,
	AIM_MOUSE = true,                 -- apuntar con el cursor (sistema de mouse de Fly)
	AIM_PITCH_MAX = 85,               -- inclinacion maxima del apuntado (grados)
	-- v11: mega turbo hacia arriba (como Fly): mantener Space con el vuelo activo
		TIEMPO_MEGA_SUBIDA = 1.0,         -- segundos manteniendo Space para activar el mega turbo hacia arriba
		VEL_MEGA_SUBIDA = 520,            -- velocidad vertical del mega turbo hacia arriba (studs/s)
		PESO_MEGA_SUBIDA = 2,             -- peso del eje Y en el vector de deseo (Fly usa 2)
		-- v11: control lateral durante el dash (studs/s extra con A/D respecto a la direccion del dash, 0 = apagado)
		DASH_VEL_LATERAL = 80,
		-- v11: false = el vuelo SOLO se apaga con la tecla de vuelo (no aterriza ni se apaga al chocar con el suelo)
		AUTO_ATERRIZAR = false,
		-- v12: al apagar el vuelo con la tecla estando a esta altura (studs) o mas sobre el suelo, en vez de caer normal
		-- se ejecuta la caida epica de v5. 0 = desactivado
		ALTURA_CAIDA_EPICA_APAGAR = 45,
		-- v11: aplica la fuerza de velocidad en el centro de masa y anula el balanceo (pitch/roll) del cuerpo
		ANTI_TAMBALEO = true,
		megaUp = { activo = false, t = 0 },
	VELOCIDAD_SALIDA_DASH = 70,       -- v12: ahora es solo el MINIMO; la salida real es dinamica (ver FACTOR_SALIDA_DASH)
	FACTOR_SALIDA_DASH = 1.15,        -- v12: salida del dash = velocidad de vuelo actual x este factor
	FACTOR_SALIDA_ENTRADA = 0.6,      -- v12: ademas nunca sale por debajo de esta fraccion de la velocidad con la que entraste
	ACEL_INERCIA_DASH = 10,
	INERCIA_DASH = 2.2,
	INERCIA_ARRASTRE = 1.0,           -- v12: antes 1.7 (frenaba demasiado fuerte al terminar el dash sin teclas)
	VEL_SUBIR = 220,                  -- velocidad vertical al mantener Space (studs/s)
	VEL_BAJAR = 300,                  -- velocidad vertical al mantener Ctrl (studs/s)
	AIM_PITCH_CURSOR = true,          -- v16: true = el pitch (y la inclinacion del cuerpo) siguen el cursor; false = solo la camara
	AIM_YAW_OFFSET_MAX = 60,          -- v12: maximo giro (grados) del cuerpo hacia el cursor respecto a la camara
	INCLINAR_PITCH = true,            -- v12: el cuerpo se inclina arriba/abajo siguiendo la mira (antes solo giraba izq/der)
	INCLINACION_PITCH = 1.0,          -- v12: cuanto de la inclinacion de la mira se aplica al cuerpo (0..1)
	INCLINACION_MAX = 80,             -- v12: inclinacion maxima del cuerpo (grados)
	INCLINACION_RATE = 10,            -- v12: suavizado de la inclinacion
	ACEL_VERTICAL_INERCIA = 160,      -- v12: tras un dash, la velocidad vertical se anula a esta aceleracion (evita bajar solo)
	GYRO_RESPUESTA = 60,              -- v12: Responsiveness del AlignOrientation (5-200). Reemplaza al BodyGyro (P/D fijos, inestable)
	GYRO_P = 600000,
	GYRO_D = 2500,
	GYRO_MAX_TORQUE = 1000000,
	GIRO_RATE = 60,
	GIRO_MAX = 40,
	gyro = nil,
	gyroYaw = nil,
	PITCH_MOV_RATE = 60,              -- v16: suavizado del pitch que usa el MOVIMIENTO (el cuerpo conserva INCLINACION_RATE)
	pitchMov = nil,
	autoRotatePrev = false,
	aimSuave = nil,
	holdTimer = 0,
	tSuelo = 0,
	lastSlamEndTime = 0,
	slamPrev = false,

	-- v10: movimiento y activacion estilo Fly + suavidad entre animaciones
	MOVIMIENTO_FLY = true,            -- true: arriba/abajo/WASD/frenado igual que Fly. false: movimiento anterior de Gravity Paradox
	FLY_ACEL = { normal = 90, turbo = 70, megaup = 70 },  -- suavizado exponencial de la velocidad (ACCEL_RATE de Fly)
	PARADA_INSTANTANEA = true,        -- al soltar las teclas frena en seco (INSTANT_STOP de Fly)
	DESACTIVAR_APLASTA = false,       -- false: la tecla de vuelo apaga el vuelo directo (como Fly). true: aplasta el suelo
	FRENO_SALIDA_FRAMES = 6,          -- frames frenando X/Z al apagar con la tecla (igual que disableFlight de Fly)
	despegado = true,                 -- false solo tras activar con la tecla estando en el suelo (no aterriza solo hasta despegar)
	FADE_ENTRADA = 0.25,              -- fundido al entrar en las poses de vuelo (s)
	FADE_SALIDA = 0.3,                -- fundido al salir de las poses de vuelo (s)
	FADE_AJENAS = 0.2,                -- fundido al apagar las animaciones del juego al empezar a volar (s)
	FADE_FIN_ANIM = 0.15,             -- fundido al terminar una animacion no repetida (s)
	FADE_DASH = 0.08,                 -- fundido de entrada de las animaciones de dash lateral/atras (s)
	finAnim = setmetatable({}, { __mode = "k" }),
}
local isSlamming = false
local lastDamageTime = 0
local estabaSuspendido = false

local character, humanoid, rootPart, animator
local animVuelo, animReSalto, animImpacto, animDespertar
-- v20: BLOQUEO (tecla F), portado de Fly. Misma animacion (rbxassetid 107456513) y mismo comportamiento: arranca en
-- INICIO_PERC de la pista a VEL_RAPIDO; al llegar a RESPIRO_PERC se frena a VEL_LENTO y la pista "respira" oscilando
-- entre OSCILA_MIN y OSCILA_MIN + OSCILA_RANGE. Se corta al soltar F, al recibir dano o al empezar un dash / mega subida.
GH.TECLA_BLOQUEO = Enum.KeyCode.F

-- v21: multiplicador de potencia de TODOS los dash (adelante, atras y laterales). Escala la distancia Y la velocidad de salida,
-- asi toda la curva del impulso sube igual (1.25 = +25 %) y la duracion no cambia.
GH.POTENCIA_DASH = 1.25
GH.BLOQ = {
	ACTIVO = true,
	INICIO_PERC = 0.25,
	RESPIRO_PERC = 0.40,
	OSCILA_MIN = 0.475,
	OSCILA_RANGE = 0.025,
	VEL_RAPIDO = 4,
	VEL_LENTO = 0.5,
}

local Pose = {}

local fuerzaAttach, fuerzaVel, antiGravedad = nil, nil, nil
local vuelo = { ult = 0, wish = Vector3.zero, rampa = 0, f = 0, s = 0 }

local dash = { sinSuelo = 0, tipo = "adelante", bufferTipo = "adelante", buffer = 0, fin = 0, listo = 0, dir = Vector3.zero, t0 = 0, dur = 1.2, v0 = 0, c = 0, ult = 0, inerciaFin = 0 }
local ascenso = { t0 = 0, dur = 0, v0 = 0 }

local function IniciarAscenso(altura, dur)
	ascenso.t0 = tick()
	ascenso.dur = dur
	ascenso.v0 = (POTENCIA_ASCENSO + 1) * altura / dur
	return ascenso.v0
end

local function DireccionCamara(cam)
	local d = GH.DireccionMira(cam) or cam.CFrame.LookVector
	local y = d.Y

	if math.abs(y) < ZONA_MUERTA_Y_DASH then
		y = 0
	else
		y = y - math.sign(y) * ZONA_MUERTA_Y_DASH
	end

	local v = Vector3.new(d.X, y, d.Z)

	return v.Magnitude > 0.01 and v.Unit or d
end

local function DireccionDash(tipo, cam)
	-- v23: en modo caza el dash sale a lo largo de la NARIZ (adelante / atras) o del ALA (izq / der)
	if GH.CazaControl and GH.CazaControl() and GH.cz.sync then
		return GH.DirDash(tipo)
	end

	if tipo == "adelante" then
		return DireccionCamara(cam)
	end

	if tipo == "atras" then
		return -DireccionCamara(cam)
	end

	local r = (GH.DireccionMira(cam) or cam.CFrame.LookVector):Cross(Vector3.yAxis)
	local v = Vector3.new(r.X, 0, r.Z)

	if v.Magnitude < 0.05 then
		local cr = rootPart and rootPart.CFrame.RightVector or Vector3.xAxis

		v = Vector3.new(cr.X, 0, cr.Z)
	end

	if v.Magnitude < 0.01 then return nil end

	v = v.Unit

	return tipo == "izq" and -v or v
end

local function AcercarVector(actual, objetivo, paso)
	local d = objetivo - actual
	local m = d.Magnitude

	if m <= paso or m < 1e-4 then
		return objetivo
	end

	return actual + d * (paso / m)
end

local function GirarHacia(actual, deseada, maxRad)
	local ang = math.acos(math.clamp(actual:Dot(deseada), -1, 1))

	if ang < 1e-3 or maxRad <= 0 then return actual end

	local t = math.min(1, maxRad / ang)

	if t >= 1 then return deseada end

	local r = CFrame.lookAt(Vector3.zero, actual):Lerp(CFrame.lookAt(Vector3.zero, deseada), t).LookVector

	return r.Magnitude > 0.01 and r.Unit or actual
end

local function ResolverImpulso(D, T, vh)
	T = math.max(T, 0.1)
	D = math.max(D, vh * T * 1.01)

	local lo, hi = 1e-4, 60

	for _ = 1, 50 do
		local c = (lo + hi) / 2

		if vh * (math.exp(c * T) - 1) / c < D then
			lo = c
		else
			hi = c
		end
	end

	local c = (lo + hi) / 2

	return vh * math.exp(c * T), c
end

local function VelocidadImpulso(k)
	return dash.v0 * math.exp(-dash.c * math.clamp(k, 0, 1) * dash.dur)
end

local mega = {
	activo = false,
	t0 = 0,
	dir = Vector3.zero,
	agarre = nil,
}

local V4D = {}

V4D.cache = { t = -1, api = nil }

function V4D.Api()
	-- v16: se consulta como mucho una vez por ~4 ms (antes: varias veces por frame, cada una con pcall)
	local c = V4D.cache
	local ahora = os.clock()

	if ahora - c.t < 0.004 then return c.api end

	c.t = ahora
	c.api = nil

	local api = rawget(ENV, "AFO_4DMODE_API")

	if type(api) == "table" and type(api.IsActive) == "function" then
		local ok, activo = pcall(api.IsActive)

		if ok and activo == true then c.api = api end
	end

	return c.api
end

function V4D.Activo()
	return V4D.Api() ~= nil
end

function V4D.RaizClon()
	local api = V4D.Api()

	if not api or type(api.GetCloneRoot) ~= "function" then return nil end

	local ok, raiz = pcall(api.GetCloneRoot)

	if ok and typeof(raiz) == "Instance" and raiz.Parent then return raiz end

	return nil
end

function V4D.PosRaiz()
	local clon = V4D.RaizClon()

	if clon then return clon.Position end

	return rootPart and rootPart.Position or nil
end

local velVisual = { pos = nil, t = 0, vel = Vector3.zero }

function V4D.Velocidad()
	local clon = V4D.RaizClon()

	if not clon then
		velVisual.pos = nil

		return rootPart and rootPart.AssemblyLinearVelocity or Vector3.zero
	end

	local ahora = tick()

	if velVisual.pos and ahora > velVisual.t then
		local v = (clon.Position - velVisual.pos) / (ahora - velVisual.t)

		velVisual.vel = v.Magnitude < 2000 and v or Vector3.zero
	end

	velVisual.pos, velVisual.t = clon.Position, ahora

	return velVisual.vel
end

local paramsPersonaje = RaycastParams.new()
paramsPersonaje.FilterType = Enum.RaycastFilterType.Exclude
paramsPersonaje.RespectCanCollide = true

local filtroDe = nil

local function ParamsPersonaje()
	if filtroDe ~= character then
		filtroDe = character
		paramsPersonaje.FilterDescendantsInstances = { character }
	end

	return paramsPersonaje
end

local function EsFinito(v)
	return v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e9 and math.abs(v.Y) < 1e9 and math.abs(v.Z) < 1e9
end

-- Sistema de mouse portado de Fly (FlightController.getAimCFrame):
-- la direccion de vuelo sale del rayo del cursor, no del centro de la camara.
-- Con shift-lock (MouseBehavior = LockCenter) el cursor esta centrado y da lo mismo que la camara.
-- v12: SIN PUNTOS MUERTOS. Antes el yaw salia de la direccion horizontal del rayo del cursor: con la camara muy
-- inclinada (o el cursor cerca del cenit / fuera de la ventana) esa direccion saltaba ~180 grados y el cuerpo
-- se volvia loco. Ahora el yaw = yaw de la camara + angulo horizontal del cursor en PANTALLA (acotado), el pitch
-- sale de la camara, y el "adelante" de la camara es estable incluso mirando recto arriba/abajo.
local function AdelanteHorizontalCamara(cam)
	local cf = cam.CFrame
	local l, u = cf.LookVector, cf.UpVector
	-- mirando arriba/abajo, el UpVector apunta (hacia atras/adelante) en horizontal: se combinan y nunca se anula
	local v = Vector3.new(l.X, 0, l.Z) - math.sign(l.Y) * Vector3.new(u.X, 0, u.Z)

	if v.Magnitude > 1e-3 then
		return v.Unit
	end

	if GH.yawSuave then return GH.yawSuave end

	local rl = rootPart and rootPart.CFrame.LookVector or Vector3.zAxis

	return Vector3.new(rl.X, 0, rl.Z).Unit
end

-- devuelve: direccion de mira (con pitch), direccion horizontal (yaw), pitch en radianes
function GH.MiraCruda(cam)
	cam = cam or workspace.CurrentCamera

	if not cam then return nil end

	local look = cam.CFrame.LookVector
	local fwd = AdelanteHorizontalCamara(cam)
	local off, offV = 0, 0
	local rayY

	if GH.AIM_MOUSE and UserInputService.MouseEnabled
		and UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
		local m = UserInputService:GetMouseLocation()
		local vp = cam.ViewportSize

		if m and vp.X > 1 and vp.Y > 1 then
			local t = math.tan(math.rad(cam.FieldOfView) / 2)
			local nx = (math.clamp(m.X, 0, vp.X) - vp.X / 2) / (vp.Y / 2)
			local ny = (math.clamp(m.Y, 0, vp.Y) - vp.Y / 2) / (vp.Y / 2)
			local maxO = math.rad(GH.AIM_YAW_OFFSET_MAX)

			off = math.clamp(math.atan(nx * t), -maxO, maxO)
			offV = math.atan(ny * t)

			local ray = cam:ViewportPointToRay(math.clamp(m.X, 0, vp.X), math.clamp(m.Y, 0, vp.Y))

			if ray and ray.Direction.Magnitude > 0.01 then
				rayY = ray.Direction.Unit.Y
			end
		end
	end

	-- cursor a la derecha => girar a la derecha (giro negativo sobre +Y)
	local yawDir = CFrame.Angles(0, -off, 0):VectorToWorldSpace(fwd)

	local planoLook = math.sqrt(look.X * look.X + look.Z * look.Z)
	local pitch = math.atan2(look.Y, planoLook)

	if GH.AIM_PITCH_CURSOR then
		-- v16: pitch exacto del rayo que pasa por el cursor (con shiftlock el cursor esta al centro = camara)
		if rayY then
			pitch = math.asin(math.clamp(rayY, -1, 1))
		else
			pitch = pitch - offV
		end
	end

	local maxP = math.rad(GH.AIM_PITCH_MAX)

	pitch = math.clamp(pitch, -maxP, maxP)

	local dir = yawDir * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)

	return dir, yawDir, pitch
end

-- se actualiza UNA vez por frame (RenderStepped) y todo lo demas lee el mismo valor: evita temblores en dash
function GH.ActualizarMira(dt)
	-- v16: fuera del vuelo no se calcula nada (antes corria cada frame siempre). Al volver a volar el primer
	-- frame engancha directo (aimSuave = nil) y DireccionMira calcula bajo demanda si alguien la pide.
	if not (_isActive and (isFloating or isSlamming)) then
		GH.aimSuave = nil
		GH.yawSuave = nil

		return
	end

	local raw, yawRaw = GH.MiraCruda()

	if not raw then return end

	if not GH.aimSuave or not GH.yawSuave then
		GH.aimSuave = raw
		GH.yawSuave = yawRaw

		return
	end

	local k = 1 - math.exp(-30 * math.clamp(dt, 1 / 240, 0.1))
	local n = GH.aimSuave:Lerp(raw, k)
	local ny = GH.yawSuave:Lerp(yawRaw, k)

	GH.aimSuave = n.Magnitude > 0.01 and n.Unit or raw
	GH.yawSuave = ny.Magnitude > 0.01 and ny.Unit or yawRaw
end

function GH.DireccionMira(cam)
	return GH.aimSuave or GH.MiraCruda(cam)
end

local piesPartes = setmetatable({}, { __mode = "k" })

local function PartesPies(char)
	local lista = piesPartes[char]

	if lista and #lista > 0 then
		local valida = true

		for i = 1, #lista do
			if not lista[i].Parent then
				valida = false
				break
			end
		end

		if valida then return lista end
	end

	lista = {}

	for _, nombre in ipairs({ "LeftFoot", "RightFoot", "Left Leg", "Right Leg" }) do
		local p = char:FindFirstChild(nombre)

		if p and p:IsA("BasePart") then
			lista[#lista + 1] = p
		end
	end

	piesPartes[char] = lista

	return lista
end

local function PosicionPies(char, raiz, hum, snap)
	if char == nil and raiz == nil then
		local clon = V4D.RaizClon()

		if clon and clon.Parent then
			char, raiz = clon.Parent, clon
			hum = hum or char:FindFirstChildOfClass("Humanoid")
		end
	end

	char, raiz, hum = char or character, raiz or rootPart, hum or humanoid

	if not (raiz and raiz.Parent) then return nil end

	local alto = (hum and hum.HipHeight or 2) + raiz.Size.Y / 2
	local fallback = raiz.Position - Vector3.new(0, alto, 0)

	if not char then return fallback end

	local partes = PartesPies(char)

	if #partes == 0 then return fallback end

	local minY = math.huge

	for i = 1, #partes do
		local p = partes[i]
		local cf, s = p.CFrame, p.Size
		local mitad = 0.5 * (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y
			+ math.abs(cf.LookVector.Y) * s.Z)

		minY = math.min(minY, cf.Position.Y - mitad)
	end

	local centro = raiz.Position
	local pos = Vector3.new(centro.X, minY, centro.Z)

	local rp

	if char == character then
		rp = ParamsPersonaje()
	else
		rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = { char }
		rp.RespectCanCollide = true
	end

	local hit = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -(2 + (snap or 3)), 0), rp)

	if hit then
		pos = Vector3.new(pos.X, hit.Position.Y, pos.Z)
	end

	return pos
end

local AJUSTES = {
	{ id = "ALTURA_DESPEGUE", nombre = "Altura del despegue (studs)", tipo = "number", min = 5, max = 400,
		get = function() return ALTURA_DESPEGUE end, set = function(v) ALTURA_DESPEGUE = v end },
	{ id = "VELOCIDAD_CAIDA_PLANEO", nombre = "Descenso al planear (negativo = baja)", tipo = "number", min = -60, max = 0,
		get = function() return VELOCIDAD_CAIDA_PLANEO end, set = function(v) VELOCIDAD_CAIDA_PLANEO = v end },
	{ id = "VELOCIDAD_SUSTENTACION", nombre = "Descenso con Space mantenido", tipo = "number", min = -20, max = 5,
		get = function() return VELOCIDAD_SUSTENTACION end, set = function(v) VELOCIDAD_SUSTENTACION = v end },
	{ id = "ACEL_VERTICAL_FRENAR_SUELTO", nombre = "Freno de subida (Space suelto)", tipo = "number", min = 0.5, max = 100,
		get = function() return ACEL_VERTICAL_FRENAR_SUELTO end, set = function(v) ACEL_VERTICAL_FRENAR_SUELTO = v end },
	{ id = "POTENCIA_DASH", nombre = "Potencia de todos los dash (x, 1 = original)", tipo = "number", min = 0.5, max = 3,
			get = function() return GH.POTENCIA_DASH end, set = function(v) GH.POTENCIA_DASH = v end },
	{ id = "DISTANCIA_DASH", nombre = "Distancia del impulso (studs)", tipo = "number", min = 20, max = 800,
			get = function() return DISTANCIA_DASH end, set = function(v) DISTANCIA_DASH = v end },
	{ id = "DURACION_DASH", nombre = "Duración del impulso (s)", tipo = "number", min = 0.2, max = 1.5,
			get = function() return DURACION_DASH end, set = function(v) DURACION_DASH = v end },
	{ id = "ENFRIAMIENTO_DASH", nombre = "Enfriamiento mega impulso (s)", tipo = "number", min = 0, max = 5,
			get = function() return ENFRIAMIENTO_DASH end, set = function(v) ENFRIAMIENTO_DASH = v end },
	{ id = "ESCALA_ONDA_MEGA", nombre = "Tamaño de los anillos del impulso", tipo = "number", min = 0.1, max = 1.5,
			get = function() return ESCALA_ONDA_MEGA end, set = function(v) ESCALA_ONDA_MEGA = v end },
	{ id = "VELOCIDAD_ASCENSO_MAX", nombre = "Velocidad máx. de subida con la cámara", tipo = "number", min = 20, max = 600,
			get = function() return VELOCIDAD_ASCENSO_MAX end, set = function(v) VELOCIDAD_ASCENSO_MAX = v end },
	{ id = "VELOCIDAD_PICADA_MAX", nombre = "Velocidad máx. de bajada con la cámara", tipo = "number", min = 20, max = 800,
			get = function() return VELOCIDAD_PICADA_MAX end, set = function(v) VELOCIDAD_PICADA_MAX = v end },
	{ id = "FACTOR_SUBIDA", nombre = "Potencia de subida (x)", tipo = "number", min = 0.3, max = 4,
			get = function() return FACTOR_SUBIDA end, set = function(v) FACTOR_SUBIDA = v end },
	{ id = "FACTOR_PICADA", nombre = "Potencia de bajada (x)", tipo = "number", min = 0.3, max = 5,
			get = function() return FACTOR_PICADA end, set = function(v) FACTOR_PICADA = v end },
	{ id = "GIRO_DASH", nombre = "Giro del impulso con la cámara (rad/s)", tipo = "number", min = 0, max = 15,
			get = function() return GIRO_DASH end, set = function(v) GIRO_DASH = v end },
	{ id = "DISTANCIA_DASH_ATRAS", nombre = "Distancia dash atrás (studs)", tipo = "number", min = 20, max = 600,
			get = function() return DISTANCIA_DASH_ATRAS end, set = function(v) DISTANCIA_DASH_ATRAS = v end },
	{ id = "DISTANCIA_DASH_LATERAL", nombre = "Distancia dash lateral (studs)", tipo = "number", min = 20, max = 600,
			get = function() return DISTANCIA_DASH_LATERAL end, set = function(v) DISTANCIA_DASH_LATERAL = v end },
	{ id = "AGARRE_TOLERANCIA", nombre = "Tolerancia lateral del agarre (studs)", tipo = "number", min = 1, max = 60,
			get = function() return AGARRE_TOLERANCIA end, set = function(v) AGARRE_TOLERANCIA = v end },
	{ id = "TIEMPO_ACTIVAR", nombre = "Mantener Space para activar (s)", tipo = "number", min = 0.1, max = 3,
			get = function() return GH.TIEMPO_ACTIVAR end, set = function(v) GH.TIEMPO_ACTIVAR = v end },
	{ id = "TIEMPO_MEGA_SUBIDA", nombre = "Mantener Space para mega turbo hacia arriba (s)", tipo = "number", min = 0.1, max = 5,
		get = function() return GH.TIEMPO_MEGA_SUBIDA end, set = function(v) GH.TIEMPO_MEGA_SUBIDA = v end },
	{ id = "VEL_MEGA_SUBIDA", nombre = "Velocidad del mega turbo hacia arriba (studs/s)", tipo = "number", min = 100, max = 2000,
		get = function() return GH.VEL_MEGA_SUBIDA end, set = function(v) GH.VEL_MEGA_SUBIDA = v end },
	{ id = "DASH_VEL_LATERAL", nombre = "Control lateral durante el dash (studs/s, 0 = apagado)", tipo = "number", min = 0, max = 300,
		get = function() return GH.DASH_VEL_LATERAL end, set = function(v) GH.DASH_VEL_LATERAL = v end },
	{ id = "AUTO_ATERRIZAR", nombre = "Apagar el vuelo solo al tocar el suelo", tipo = "bool",
		get = function() return GH.AUTO_ATERRIZAR end, set = function(v) GH.AUTO_ATERRIZAR = v end },
	{ id = "ALTURA_CAIDA_EPICA_APAGAR", nombre = "Caída épica al apagar el vuelo desde esta altura (studs, 0 = apagado)", tipo = "number", min = 0, max = 500,
		get = function() return GH.ALTURA_CAIDA_EPICA_APAGAR end, set = function(v) GH.ALTURA_CAIDA_EPICA_APAGAR = v end },
	{ id = "INCLINAR_PITCH", nombre = "Inclinar el cuerpo arriba/abajo con la mira", tipo = "bool",
		get = function() return GH.INCLINAR_PITCH end, set = function(v) GH.INCLINAR_PITCH = v end },
	{ id = "ANTI_TAMBALEO", nombre = "Estabilizar el cuerpo en vuelo (anti-tambaleo)", tipo = "bool",
		get = function() return GH.ANTI_TAMBALEO end, set = function(v) GH.ANTI_TAMBALEO = v end },
	{ id = "ACEL_VERTICAL_FRENAR_SOSTENIENDO", nombre = "Freno de subida (Space mantenido)", tipo = "number", min = 0.5, max = 100,
			get = function() return ACEL_VERTICAL_FRENAR_SOSTENIENDO end, set = function(v) ACEL_VERTICAL_FRENAR_SOSTENIENDO = v end },
	{ id = "VEL_SUBIR", nombre = "Velocidad al subir con Space (studs/s)", tipo = "number", min = 20, max = 800,
			get = function() return GH.VEL_SUBIR end, set = function(v) GH.VEL_SUBIR = v end },
	{ id = "VEL_BAJAR", nombre = "Velocidad al bajar con Ctrl (studs/s)", tipo = "number", min = 20, max = 800,
			get = function() return GH.VEL_BAJAR end, set = function(v) GH.VEL_BAJAR = v end },
	{ id = "MOVIMIENTO_FLY", nombre = "Movimiento estilo Fly (subir, bajar y frenar igual que Fly)", tipo = "bool",
			get = function() return GH.MOVIMIENTO_FLY end, set = function(v) GH.MOVIMIENTO_FLY = v end },
	{ id = "PARADA_INSTANTANEA", nombre = "Frenar en seco al soltar las teclas (como Fly)", tipo = "bool",
			get = function() return GH.PARADA_INSTANTANEA end, set = function(v) GH.PARADA_INSTANTANEA = v end },
	{ id = "DESACTIVAR_APLASTA", nombre = "La tecla de vuelo aplasta el suelo al apagar (si no, apaga directo como Fly)", tipo = "bool",
			get = function() return GH.DESACTIVAR_APLASTA end, set = function(v) GH.DESACTIVAR_APLASTA = v end },
	{ id = "AIM_PITCH_CURSOR", nombre = "Inclinar la mira con el cursor (no con la camara)", tipo = "bool",
			get = function() return GH.AIM_PITCH_CURSOR end, set = function(v) GH.AIM_PITCH_CURSOR = v end },
	{ id = "AIM_MOUSE", nombre = "Apuntar con el mouse (como Fly)", tipo = "bool",
			get = function() return GH.AIM_MOUSE end, set = function(v) GH.AIM_MOUSE = v end },
	{ id = "AIM_PITCH_MAX", nombre = "Inclinacion maxima del apuntado (grados)", tipo = "number", min = 10, max = 89,
			get = function() return GH.AIM_PITCH_MAX end, set = function(v) GH.AIM_PITCH_MAX = v end },
	{ id = "VIENTO_ACTIVO", nombre = "Hilos de viento al subir/bajar", tipo = "bool",
			get = function() return VIENTO_ACTIVO end, set = function(v) VIENTO_ACTIVO = v end },
	{ id = "BLOQUEO_ACTIVO", nombre = "Bloqueo con F (animación de block de Fly)", tipo = "bool",
			get = function() return GH.BLOQ.ACTIVO end,
			set = function(v)
				GH.BLOQ.ACTIVO = v

				if not v then Pose.DetenerBloqueo(0) end
			end },
	{ id = "AGARRE_SOLTAR_RETROCEDER", nombre = "Soltar agarre al retroceder", tipo = "bool",
			get = function() return AGARRE_SOLTAR_RETROCEDER end, set = function(v) AGARRE_SOLTAR_RETROCEDER = v end },
	{ id = "AGARRE_ACTIVO", nombre = "Agarre al objetivo tras el impulso", tipo = "bool",
			get = function() return AGARRE_ACTIVO end, set = function(v) AGARRE_ACTIVO = v end },
	{ id = "AGARRE_DISTANCIA", nombre = "Distancia 'cerca' del agarre (studs)", tipo = "number", min = 2, max = 80,
			get = function() return AGARRE_DISTANCIA end, set = function(v) AGARRE_DISTANCIA = v end },
	{ id = "AGARRE_DURACION", nombre = "Duración del agarre (s)", tipo = "number", min = 0.05, max = 2,
			get = function() return AGARRE_DURACION end, set = function(v) AGARRE_DURACION = v end },
	{ id = "ALFA_MAX", nombre = "Opacidad de efectos", tipo = "number", min = 0.05, max = 1,
		get = function() return ALFA_MAX end, set = function(v) ALFA_MAX = v end },
}

local function LoadAnim(id, priority, looped)
	if not animator then return nil end

	local anim = Instance.new("Animation")
	anim.AnimationId = id

	local track = animator:LoadAnimation(anim)
	track.Priority = priority
	track.Looped = looped

	return track
end

local function DetenerAnimacionesCustom(fadeTime)
	fadeTime = fadeTime or 0.2

	if animVuelo and animVuelo.IsPlaying then animVuelo:Stop(fadeTime) end
	if animReSalto and animReSalto.IsPlaying then animReSalto:Stop(fadeTime) end
	if animImpacto and animImpacto.IsPlaying then animImpacto:Stop(fadeTime) end
	if animDespertar and animDespertar.IsPlaying then animDespertar:Stop(fadeTime) end

	Pose.Apagar(fadeTime)
end

-- v10: una animacion no repetida, al terminar, corta de golpe. Esto la funde en sus ultimos
-- instantes (tiene en cuenta la velocidad de reproduccion) para que no haya salto visual.
function GH.SuavizarFinal(track, fade)
	if not track then return end

	local okLoop, repite = pcall(function()
		return track.Looped
	end)

	if not okLoop or repite then return end

	fade = fade or GH.FADE_FIN_ANIM

	local token = (GH.finAnim[track] or 0) + 1

	GH.finAnim[track] = token

	task.spawn(function()
		local limite = tick() + 12

		while GH.finAnim[track] == token and tick() < limite do
			local ok, seguir = pcall(function()
				if not track.IsPlaying then return false end

				local largo = track.Length
				local vel = math.abs(track.Speed)

				if largo > 0 and vel > 0.05 then
					local restante = (largo - track.TimePosition) / vel

					if restante <= fade then
						track:Stop(fade)

						return false
					end
				end

				return true
			end)

			if not ok or not seguir then return end

			task.wait()
		end
	end)
end

function GH.GiroApagar()
	if GH.gyro then
		pcall(function()
			GH.gyro.Enabled = false
		end)
	end

	GH.gyroYaw = nil
	GH.gyroPitch = nil
	GH.pitchMov = nil
	GH.gUY = nil

	if GH.autoRotatePrev then
		GH.autoRotatePrev = false

		if humanoid and humanoid.Parent then
			pcall(function()
				humanoid.AutoRotate = true
			end)
		end
	end
end

-- v12: el BodyGyro (P=600000 / D=2500 fijos, sin importar la masa del personaje) se volvia inestable con
-- accesorios/herramientas o picos de lag y el cuerpo giraba sin control. AlignOrientation es un constraint
-- estable (Responsiveness) e independiente de la masa.
function GH.CrearGiro()
	if not rootPart then return end

	if GH.gyro then
		pcall(function() GH.gyro:Destroy() end)
		GH.gyro = nil
	end

	if GH.giroAttach then
		pcall(function() GH.giroAttach:Destroy() end)
		GH.giroAttach = nil
	end

	GH.gUY = nil

	local att = Instance.new("Attachment")
	att.Name = "AFO_GiroAttach"
	att.Parent = rootPart

	local g = Instance.new("AlignOrientation")
	g.Name = "AFO_GravGyro"
	g.Mode = Enum.OrientationAlignmentMode.OneAttachment
	g.Attachment0 = att
	g.AlignType = Enum.AlignType.AllAxes
	g.RigidityEnabled = false
	g.MaxTorque = 1e9
	g.MaxAngularVelocity = math.huge
	g.Responsiveness = GH.GYRO_RESPUESTA
	g.CFrame = rootPart.CFrame.Rotation
	g.Enabled = false
	g.Parent = rootPart

	GH.giroAttach = att
	GH.gyro = g
end

GH.fc = {} -- v19: cache de las ultimas escrituras a las fuerzas (se invalida al crear/apagar/encender)

local function DestruirFuerzas()
	GH.GiroApagar()

	if GH.CazaDestruir then GH.CazaDestruir() end

	if GH.gyro then
		pcall(function()
			GH.gyro:Destroy()
		end)

		GH.gyro = nil
	end

	if GH.giroAttach then
		pcall(function()
			GH.giroAttach:Destroy()
		end)

		GH.giroAttach = nil
	end

	if antiGravedad then antiGravedad:Destroy() end
	if fuerzaVel then fuerzaVel:Destroy() end
	if fuerzaAttach then fuerzaAttach:Destroy() end
	antiGravedad, fuerzaVel, fuerzaAttach = nil, nil, nil
end

local function CrearFuerzas()
	DestruirFuerzas()
	GH.fc = {}
	if not rootPart then return end

	fuerzaAttach = Instance.new("Attachment")
	fuerzaAttach.Name = "AFO_GravAttach"
	fuerzaAttach.Parent = rootPart

	antiGravedad = Instance.new("VectorForce")
	antiGravedad.Name = "AFO_AntiGravedad"
	antiGravedad.Attachment0 = fuerzaAttach
	antiGravedad.RelativeTo = Enum.ActuatorRelativeTo.World
	antiGravedad.ApplyAtCenterOfMass = true
	antiGravedad.Force = Vector3.zero
	antiGravedad.Enabled = false
	antiGravedad.Parent = rootPart

	fuerzaVel = Instance.new("LinearVelocity")
	fuerzaVel.Name = "AFO_VelocidadPlaneo"
	fuerzaVel.Attachment0 = fuerzaAttach
	fuerzaVel.RelativeTo = Enum.ActuatorRelativeTo.World
	fuerzaVel.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	fuerzaVel.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	fuerzaVel.MaxAxesForce = Vector3.zero
	fuerzaVel.VectorVelocity = Vector3.zero
	fuerzaVel.Enabled = false
	fuerzaVel.Parent = rootPart

	GH.CrearGiro()
end

local estadosVuelo = {
	Enum.HumanoidStateType.Running,
	Enum.HumanoidStateType.RunningNoPhysics,
	Enum.HumanoidStateType.Landed,
	Enum.HumanoidStateType.Jumping,
}

local estadosPrevios = {}

local function BloquearEstadosSuelo()
	if not humanoid then return end

	for _, st in ipairs(estadosVuelo) do
		if estadosPrevios[st] == nil then
			local ok, v = pcall(humanoid.GetStateEnabled, humanoid, st)

			estadosPrevios[st] = (ok and v ~= nil) and v or true
		end

		pcall(humanoid.SetStateEnabled, humanoid, st, false)
	end
end

local function RestaurarEstadosSuelo()
	if humanoid then
		for st, v in pairs(estadosPrevios) do
			pcall(humanoid.SetStateEnabled, humanoid, st, v)
		end
	end

	estadosPrevios = {}
end

local function ApagarFuerzas()
	GH.fc = {}
	RestaurarEstadosSuelo()
	GH.GiroApagar()

	if GH.CazaApagar then GH.CazaApagar() end

	if antiGravedad then
		antiGravedad.Enabled = false
		antiGravedad.Force = Vector3.zero
	end

	if fuerzaVel then
		fuerzaVel.Enabled = false
		fuerzaVel.MaxAxesForce = Vector3.zero
	end
end

local function EncenderFuerzas()
	GH.fc = {}
	BloquearEstadosSuelo()
	if not fuerzaVel or not antiGravedad then return end

	antiGravedad.Enabled = true
	fuerzaVel.Enabled = true
end

function GH.DashLateralActivo()
	-- v22: el dash hacia atras tambien cuenta: el cuerpo sigue mirando hacia adelante (como en Fly) en vez de girar 180 grados
	return mega.agarre == nil and tick() < dash.fin
		and (dash.tipo == "izq" or dash.tipo == "der" or dash.tipo == "atras")
end

function GH.ActualizarGiro(dt)
	if not (humanoid and rootPart) then return end

	-- v12: autocuracion. Antes, si el gyro desaparecia o quedaba mal enlazado, esta funcion hacia "return" en
	-- silencio y el cuerpo dejaba de obedecer tus direcciones hasta reactivar el vuelo.
	local g = GH.gyro

	if not (g and g.Parent == rootPart and g.Attachment0 and g.Attachment0.Parent == rootPart) then
		GH.CrearGiro()
		g = GH.gyro

		if not g then return end
	end

	if humanoid.AutoRotate then
		GH.autoRotatePrev = true

		pcall(function()
			humanoid.AutoRotate = false
		end)
	end

	if not g.Enabled then
		g.Enabled = true
		GH.gUY = nil
	end

	if g.Responsiveness ~= GH.GYRO_RESPUESTA then
		g.Responsiveness = GH.GYRO_RESPUESTA
	end

	local dir
	local rapido = false

	if mega.agarre then
		dir = mega.agarre.vel
		rapido = true
	elseif tick() < dash.fin and not GH.DashLateralActivo() then
		dir = dash.dir
		rapido = true
	else
		-- v16: en un dash lateral el cuerpo NO gira hacia el lado: sigue mirando hacia donde apunta la mira
		-- (sin inclinacion, porque el desplazamiento es horizontal)
		dir = GH.DashLateralActivo() and (GH.yawSuave or GH.DireccionMira()) or GH.DireccionMira()
	end

	if not (dir and EsFinito(dir)) then return end

	local rl = rootPart.CFrame.LookVector

	if GH.gyroYaw ~= GH.gyroYaw then
		GH.gyroYaw = nil
	end

	if not GH.gyroYaw then
		GH.gyroYaw = math.atan2(-rl.X, -rl.Z)
	end

	local cur = GH.gyroYaw

	-- v12: yaw. Fuera de impulsos se usa la direccion horizontal suavizada de la mira (estable, sin saltos en el cenit).
	-- En dash/agarre se usa la direccion del impulso; si es casi vertical, se mantiene el yaw de la mira.
	local yx, yz = dir.X, dir.Z
	local impulso = mega.agarre ~= nil or (tick() < dash.fin and not GH.DashLateralActivo())

	if not impulso or (yx * yx + yz * yz) < 0.04 then
		local yv = GH.yawSuave

		if yv then
			yx, yz = yv.X, yv.Z
		end
	end

	local d = math.clamp(dt, 1 / 240, 0.1)

	if math.sqrt(yx * yx + yz * yz) > 0.05 then
		local ty = math.atan2(-yx, -yz)
		local diff = (ty - cur + math.pi) % (2 * math.pi) - math.pi
		local rate = rapido and (GH.GIRO_RATE * 0.67) or GH.GIRO_RATE
		local maxR = rapido and (GH.GIRO_MAX * 0.65) or GH.GIRO_MAX
		local k = 1 - math.exp(-rate * d)
		local lim = maxR * d

		cur = cur + math.clamp(diff * k, -lim, lim)
	end

	GH.gyroYaw = cur

	-- v12: inclinacion arriba/abajo (pitch). Antes el cuerpo solo giraba izquierda/derecha. Ahora sigue la
	-- inclinacion de la mira (o del impulso): picada = cabeza hacia abajo, subida = hacia arriba. Con el mega turbo
	-- vertical el cuerpo se mantiene recto.
	local pitchObj = 0

	if GH.INCLINAR_PITCH and not GH.megaUp.activo and dir.Magnitude > 1e-3 then
		pitchObj = math.asin(math.clamp(dir.Unit.Y, -1, 1)) * GH.INCLINACION_PITCH
	end

	local maxI = math.rad(GH.INCLINACION_MAX)

	pitchObj = math.clamp(pitchObj, -maxI, maxI)

	if not GH.gyroPitch or GH.gyroPitch ~= GH.gyroPitch then
		GH.gyroPitch = 0
	end

	GH.gyroPitch = GH.gyroPitch + (pitchObj - GH.gyroPitch) * (1 - math.exp(-GH.INCLINACION_RATE * d))

	-- v16: el movimiento usa su propio pitch, casi instantaneo. Antes seguia al pitch visual del cuerpo (suavizado
	-- lento) y por eso al pasar de picada a subida seguias bajando un momento.
	if not GH.pitchMov or GH.pitchMov ~= GH.pitchMov then
		GH.pitchMov = pitchObj
	end

	GH.pitchMov = GH.pitchMov + (pitchObj - GH.pitchMov) * (1 - math.exp(-GH.PITCH_MOV_RATE * d))

	if cur == cur then
		local objetivo = CFrame.Angles(0, cur, 0) * CFrame.Angles(GH.gyroPitch, 0, 0)

		-- red de seguridad anti-volteo: si el cuerpo se alejo mas de ~60 grados de la orientacion objetivo
		-- (el "giro de rombo"), se endereza al instante y se anula el giro residual.
		if rootPart.CFrame.UpVector:Dot(objetivo.UpVector) < 0.5 then
			rootPart.AssemblyAngularVelocity = Vector3.zero
			rootPart.CFrame = CFrame.new(rootPart.Position) * objetivo
			GH.gUY = nil
		end

		-- v19: el constraint solo se actualiza si la orientacion objetivo cambio (> 0.01 grados)
		if not GH.gUY or math.abs(cur - GH.gUY) > 2e-4 or math.abs(GH.gyroPitch - GH.gUP) > 2e-4 then
			GH.gUY, GH.gUP = cur, GH.gyroPitch
			g.CFrame = objetivo
		end
	end
end

-- v11: ANTI-TAMBALEO. El LinearVelocity empujaba desde el attachment del HumanoidRootPart, que NO esta en el
-- centro de masa del cuerpo (las poses desplazan/inclinan el torso con RootJoint.C0). Esa fuerza fuera de eje
-- generaba un par que hacia balancear al personaje. Se mueve el attachment al centro de masa del ensamble
-- (igual que BodyVelocity en Fly) y se anula el balanceo en X/Z; el giro (yaw) lo sigue llevando el BodyGyro.
function GH.EstabilizarCuerpo()
	local tCom = os.clock()

	if GH.comT and tCom - GH.comT < 0.1 then return end

	GH.comT = tCom

	local com = rootPart.AssemblyCenterOfMass

	if com and EsFinito(com) and fuerzaAttach and fuerzaAttach.Parent == rootPart
		and (not GH.comUlt or (com - GH.comUlt).Magnitude > 0.1) then
		GH.comUlt = com
		fuerzaAttach.WorldPosition = com
	end

	-- v12: ya no se anula la velocidad angular X/Z: el AlignOrientation mantiene la orientacion y anularla
	-- impediria inclinar el cuerpo arriba/abajo.
end

-- v12: inercia tras el dash. El impulso conservaba su componente vertical (p. ej. un dash apuntando un poco hacia
-- abajo) y el personaje seguia bajando "porque si". Ahora solo se conserva la inercia horizontal; la vertical se
-- lleva rapido a 0 (o a la sustentacion si mantienes Space).
function GH.FrenarInercia(vel, aI, dt)
	local nh = AcercarVector(Vector3.new(vel.X, 0, vel.Z), Vector3.zero, aI * dt)
	local objY = isHoldingSpace and VELOCIDAD_SUSTENTACION or VELOCIDAD_CAIDA_PLANEO
	local dy = objY - vel.Y
	local paso = GH.ACEL_VERTICAL_INERCIA * dt
	local ny = math.abs(dy) <= paso and objY or vel.Y + math.sign(dy) * paso

	return Vector3.new(nh.X, ny, nh.Z)
end

-- v19: las propiedades de un constraint solo se escriben si cambiaron de verdad (escribir cada frame obliga al motor
-- de fisica a recalcular el ensamble aunque el valor sea casi identico).
local function EscribirVelocidad(v, fMax)
	local c = GH.fc

	if c.obj ~= fuerzaVel then
		c.obj, c.vel, c.fmax = fuerzaVel, nil, nil
	end

	if not c.vel or (v - c.vel).Magnitude > 0.05 then
		c.vel = v
		fuerzaVel.VectorVelocity = v
	end

	if not c.fmax or math.abs(fMax - c.fmax) > c.fmax * 0.05 then
		c.fmax = fMax
		fuerzaVel.MaxAxesForce = Vector3.new(fMax, fMax, fMax)
	end
end

local function MasaEnsamble()
	local c = GH.fc
	local ahora = os.clock()

	if c.masaRaiz ~= rootPart or not c.masaT or ahora - c.masaT > 0.5 then
		c.masaRaiz, c.masaT, c.masa = rootPart, ahora, rootPart.AssemblyMass
	end

	return c.masa
end

-- =====================================================================
-- v24: MODO CAZA. Vuelo de alta velocidad estilo caza: la velocidad sigue a la NARIZ, el cuerpo tiene orientacion 3D
-- completa (con alabeo) y se puede hacer toneles, loops, Immelmann y Split-S.
-- Ajustes base del modo de combate. Los controles estan descritos en el bloque "COMBATE AEREO" del final.
-- V = alternar combate <-> vuelo clasico.
-- =====================================================================
GH.CAZA = {
	ACTIVO = true,
	TECLA_ALTERNAR = Enum.KeyCode.V,
	TECLA_LOOP = Enum.KeyCode.E,
	TECLA_IMMELMANN = Enum.KeyCode.R,
	TECLA_SPLITS = Enum.KeyCode.X,

	-- velocidades (studs/s)
	VEL_MIN = 35,                -- minimo mientras mantienes alguna tecla de vuelo
	VEL_LENTO = 45,              -- W + S
	VEL_CRUCERO = 125,
	VEL_POSTCOMB = 260,
	VEL_MAX = 320,               -- tope en picada (el exceso de un dash decae solo)
	ACEL_ARRANQUE = 600,         -- empuje extra al arrancar desde parado (se reduce al acercarte al crucero)
	ACEL_RECUPERAR = 70,         -- empuje base para volver al crucero
	ACEL_POSTCOMB = 160,
	ACEL_FRENO = 260,            -- aerofreno (S)
	ACEL_PARAR = 300,            -- sin teclas: frenada en seco (+ ARRASTRE_PARAR * velocidad)
	ARRASTRE_PARAR = 2.0,
	ACEL_SOLTAR = 15,            -- resistencia base al ir por encima del objetivo
	ARRASTRE = 0.35,             -- resistencia extra proporcional al exceso de velocidad
	GRAVEDAD_ENERGIA = 80,       -- picar gana / trepar pierde (studs/s^2 por unidad de pendiente)
	SANGRADO_GIRO = 0.04,        -- energia perdida al girar cerrado
	SEGUIR_VEL = 30,             -- cuanto tarda la velocidad real en alinearse con la nariz (mas alto = mas directo)
	ACEL_FUERZA_MIN = 2500,
	POSTCOMB_DOBLE_TOQUE = 0.3,

	-- agilidad (grados/s)
	CABECEO_MAX = 270,
	GUINADA_MAX = 220,
	ALABEO_MAX = 430,
	PALANCA_TIRAR = 1.5,
	PALANCA_EMPUJAR = 0.8,
	GANANCIA_PUNTERIA = 12,
	RESP_ANGULAR = 26,
	RESP_ALABEO = 22,
	VEL_ESQUINA = 140,           -- velocidad a la que el caza gira mejor
	PERDIDA_ESQUINA = 0.2,       -- cuanto se pierde de agilidad en los extremos (muy lento / muy rapido)

	-- alabeo automatico (ladearse al girar y enderezarse)
	ALABEO_AUTO_MAX = 70,
	ALABEO_GANANCIA = 8,
	ALABEO_AUTO_RATE = 450,

	-- maniobras
	BARRIL_DOBLE_TOQUE = 0.28,
	BARRIL_DURACION = 0.45,
	BARRIL_RADIO = 5.5,
	BARRIL_ENFRIAR = 0.1,
	LOOP_RADIO = 28,
	LOOP_W_MIN = 3.0,
	LOOP_W_MAX = 7.5,
	MANIOBRA_ALABEO = 8.5,       -- rad/s al hacer el medio tonel de Immelmann / Split-S

	GYRO_RESPUESTA = 160,

	-- efectos
	FOV_EXTRA = 28,
	FOV_RATE = 6,
	VAPOR_GIRO = 2.2,            -- rad/s de giro a partir del cual salen estelas de condensacion
	AVISO = true,                -- notificacion al alternar el modo
}

GH.cz = {
	sync = false, ori = CFrame.identity, vel = Vector3.zero, speed = 0,
	wX = 0, wY = 0, wZ = 0, giro = 0, vt = Vector3.zero,
	man = nil, barril = nil, listoBarril = 0, tapA = 0, tapD = 0, tapW = 0, postcomb = false, thr = 0,
	gracia = 0, cfEsc = nil, fovBase = nil, fx = nil,
}

-- modo activo (vuelo + opcion encendida) / control real (ademas: sin agarre, sin despegue ni guardian externo)
function GH.CazaModo()
	return GH.CAZA.ACTIVO and isFloating and not isSlamming
end

function GH.CazaControl()
	return GH.CAZA.ACTIVO and isFloating and not isSlamming and mega.agarre == nil and ascenso.dur <= 0 and not GH.externo
end

function GH.CazaSync()
	local C, z = GH.CAZA, GH.cz
	local vel = rootPart.AssemblyLinearVelocity
	local rap = EsFinito(vel) and vel.Magnitude or 0

	if rap < 25 then
		-- parado: el cuerpo se orienta hacia la mira (sin lanzarte hacia delante: sin teclas no te mueves)
		local aim = GH.DireccionMira() or rootPart.CFrame.LookVector

		if not EsFinito(aim) or aim.Magnitude < 0.01 then aim = rootPart.CFrame.LookVector end

		aim = aim.Unit

		local up = math.abs(aim.Y) > 0.98 and Vector3.xAxis or Vector3.yAxis

		z.ori = CFrame.lookAt(Vector3.zero, aim, up)
	else
		z.ori = rootPart.CFrame.Rotation
	end

	z.speed = rap
	z.vel = vel

	z.wX, z.wY, z.wZ, z.giro = 0, 0, 0, 0
	z.vt = Vector3.zero
	z.man, z.barril = nil, nil
	z.gracia = tick() + 0.5
	z.cfEsc = nil
	z.sync = true
end

function GH.CazaBarril(lado)
	local C, z = GH.CAZA, GH.cz
	local ahora = tick()

	if not (GH.CazaControl() and z.sync) or z.barril or z.man or ahora < z.listoBarril then return end

	z.barril = {
		lado = lado, t0 = ahora, dur = C.BARRIL_DURACION, phi = 0,
		r0 = z.ori.RightVector, u0 = z.ori.UpVector,
	}
	z.listoBarril = ahora + C.BARRIL_DURACION + C.BARRIL_ENFRIAR
end

function GH.CazaToqueW()
	local C, z = GH.CAZA, GH.cz
	local ahora = tick()

	if not GH.CazaControl() then return end

	if ahora - z.tapW < C.POSTCOMB_DOBLE_TOQUE then
		z.tapW = 0
		z.postcomb = true
	else
		z.tapW = ahora
	end
end

function GH.CazaToque(kc)
	local C, z = GH.CAZA, GH.cz

	if not GH.CazaControl() then return end

	local ahora = tick()
	local lado = kc == Enum.KeyCode.D and 1 or -1
	local clave = lado == 1 and "tapD" or "tapA"

	if ahora - z[clave] < C.BARRIL_DOBLE_TOQUE then
		z[clave] = 0
		GH.CazaBarril(lado)
	else
		z[clave] = ahora
	end
end

function GH.CazaManiobra(tipo)
	local z = GH.cz

	if not (GH.CazaControl() and z.sync) or z.man or z.barril then return end

	local lado = UserInputService:IsKeyDown(Enum.KeyCode.A) and -1 or 1
	local fases

	if tipo == "loop" then
		fases = { { eje = "pitch", ang = 2 * math.pi } }
	elseif tipo == "immelmann" then
		fases = { { eje = "pitch", ang = math.pi }, { eje = "roll", ang = math.pi } }
	else
		fases = { { eje = "roll", ang = math.pi }, { eje = "pitch", ang = math.pi } }
	end

	z.man = { fases = fases, i = 1, acum = 0, lado = lado, t0 = tick() }
end

function GH.CazaAlternar()
	local C = GH.CAZA

	C.ACTIVO = not C.ACTIVO

	if C.AVISO then
		pcall(function()
			game:GetService("StarterGui"):SetCore("SendNotification", {
				Title = "Gravity Paradox",
				Text = C.ACTIVO and "Modo CAZA" or "Vuelo clasico",
				Duration = 2,
			})
		end)
	end
end

-- orientacion: integra los giros locales (cabeceo / guinada / alabeo) y se la pasa al AlignOrientation
function GH.CazaOrientar(dt)
	local C, z = GH.CAZA, GH.cz

	if not (humanoid and rootPart) then return end

	local g = GH.gyro

	if not (g and g.Parent == rootPart and g.Attachment0 and g.Attachment0.Parent == rootPart) then
		GH.CrearGiro()
		g = GH.gyro

		if not g then return end
	end

	if humanoid.AutoRotate then
		GH.autoRotatePrev = true

		pcall(function()
			humanoid.AutoRotate = false
		end)
	end

	if not g.Enabled then g.Enabled = true end

	if g.Responsiveness ~= C.GYRO_RESPUESTA then g.Responsiveness = C.GYRO_RESPUESTA end

	if not z.sync then GH.CazaSync() end

	dt = math.clamp(dt, 1 / 240, 0.1)

	local ahora = tick()
	local escribiendo = UserInputService:GetFocusedTextBox() ~= nil
	local stick, rollIn = 0, 0

	if not escribiendo then
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then stick += 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl) then stick -= 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then rollIn += 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then rollIn -= 1 end
	end

	-- agilidad segun la velocidad (maxima a VEL_ESQUINA)
	local sp = z.speed
	local rango = sp > C.VEL_ESQUINA and (C.VEL_MAX - C.VEL_ESQUINA) or (C.VEL_ESQUINA - C.VEL_MIN)
	local u = math.min(1, math.abs(sp - C.VEL_ESQUINA) / math.max(rango, 1))
	local fe = 1 - C.PERDIDA_ESQUINA * u * u
	local pMax = math.rad(C.CABECEO_MAX) * fe
	local yMax = math.rad(C.GUINADA_MAX) * fe

	local wx, wy, wz = 0, 0, 0
	local man, bar = z.man, z.barril
	local directo = false -- true = las tasas se aplican tal cual (maniobras con angulo exacto)
	local autoAlabeo = true

	if man then
		-- maniobra automatica: angulo exacto por fase
		local fase = man.fases[man.i]
		local rampa = math.min(1, (ahora - man.t0) / 0.1)
		local w

		if fase.eje == "pitch" then
			w = math.clamp(sp / C.LOOP_RADIO, C.LOOP_W_MIN, C.LOOP_W_MAX)
		else
			w = C.MANIOBRA_ALABEO
		end

		w = w * rampa

		if man.acum + w * dt >= fase.ang then
			w = math.max(fase.ang - man.acum, 0) / dt
			man.acum = fase.ang
		else
			man.acum += w * dt
		end

		if fase.eje == "pitch" then
			wx = w
		else
			wz = -w * man.lado -- alabeo a la derecha = giro negativo sobre +Z local
		end

		if man.acum >= fase.ang then
			man.i += 1
			man.acum = 0

			if not man.fases[man.i] then z.man = nil end
		end

		directo = true
		autoAlabeo = false
	else
		-- tonel: perfil de alabeo suave (integra exactamente 2*pi)
		local escala = 1

		if bar then
			escala = 0.4
			autoAlabeo = false
		end

		if stick ~= 0 then
			-- palanca: cabeceo directo (mantener Space = loop continuo); la mira se ignora mientras tanto
			wx = stick > 0 and pMax * C.PALANCA_TIRAR or -pMax * C.PALANCA_EMPUJAR * 1.0
			autoAlabeo = false
		else
			local aim = GH.DireccionMira()

			if aim and EsFinito(aim) then
				local a = z.ori:VectorToObjectSpace(aim)
				local ang = math.acos(math.clamp(-a.Z, -1, 1))

				if ang > 1e-3 then
					-- eje de giro = adelante x mira (en local). Mira justo detras: tirar hacia arriba
					local ax, ay = a.Y, -a.X
					local m = math.sqrt(ax * ax + ay * ay)
					local ux, uy = 1, 0

					if m > 1e-3 then ux, uy = ax / m, ay / m end

					local mag = ang * C.GANANCIA_PUNTERIA

					wx = math.clamp(ux * mag, -pMax * 0.8, pMax) * escala
					wy = math.clamp(uy * mag, -yMax, yMax) * escala
				end
			end
		end

		if bar then
			local s = (ahora - bar.t0) / bar.dur
			local rate = 0

			if s >= 1 then
				-- se completa exactamente la vuelta
				rate = math.max(2 * math.pi - bar.phi, 0) / dt
				bar.phi = 2 * math.pi
			else
				rate = (2 * math.pi / bar.dur) * 6 * s * (1 - s)
				bar.phi += rate * dt
			end

			wz = -bar.lado * rate
			z.vt = (bar.r0 * (bar.lado * math.cos(bar.phi)) + bar.u0 * math.sin(bar.phi)) * (C.BARRIL_RADIO * rate)
			directo = true

			if s >= 1 then
				z.barril = nil
				z.vt = Vector3.zero
			end
		else
			z.vt = Vector3.zero

			if rollIn ~= 0 then
				wz = -rollIn * math.rad(C.ALABEO_MAX)
				autoAlabeo = false
			end
		end

		-- alabeo automatico: ladearse hacia donde giras y enderezarse (tambien desde invertido)
		if autoAlabeo then
			local f = z.ori.LookVector

			if math.sqrt(f.X * f.X + f.Z * f.Z) > 0.2 then
				local Rl = f:Cross(Vector3.yAxis).Unit
				local Ul = Rl:Cross(f)
				local U = z.ori.UpVector
				local banda = math.atan2(U:Dot(Rl), U:Dot(Ul)) -- + = ala derecha abajo
				local objetivo = -math.clamp(wy / math.max(yMax, 1e-3), -1, 1) * math.rad(C.ALABEO_AUTO_MAX)
				local err = (objetivo - banda + math.pi) % (2 * math.pi) - math.pi
				local lim = math.rad(C.ALABEO_AUTO_RATE)

				wz = -math.clamp(err * C.ALABEO_GANANCIA, -lim, lim)
			end
		end
	end

	local terminoMan = man ~= nil and z.man == nil

	if directo then
		z.wX, z.wY, z.wZ = wx, wy, wz
	else
		local k = 1 - math.exp(-C.RESP_ANGULAR * dt)
		local ka = 1 - math.exp(-C.RESP_ALABEO * dt)

		z.wX += (wx - z.wX) * k
		z.wY += (wy - z.wY) * k
		z.wZ += (wz - z.wZ) * ka
	end

	if not man then z.vt = bar and z.vt or Vector3.zero end

	z.giro = math.sqrt(z.wX * z.wX + z.wY * z.wY)

	local w = Vector3.new(z.wX, z.wY, z.wZ)
	local mg = w.Magnitude

	if mg > 1e-5 and EsFinito(w) then
		z.ori = z.ori * CFrame.fromAxisAngle(w / mg, mg * dt)
	end

	if terminoMan then z.wX, z.wY, z.wZ = 0, 0, 0 end

	local o = z.ori

	z.ori = CFrame.lookAt(Vector3.zero, o.LookVector, o.UpVector) -- reortonormaliza

	local c = z.cfEsc

	if not c or c.LookVector:Dot(z.ori.LookVector) < 0.999999 or c.UpVector:Dot(z.ori.UpVector) < 0.999999 then
		z.cfEsc = z.ori
		g.CFrame = z.ori
	end
end

-- velocidad: empuje + energia (picar gana, trepar y girar pierden) y direccion = nariz (+ helice del tonel).
-- SIN TECLAS el objetivo es 0: frenada en seco y sin deriva (la energia solo cuenta mientras vuelas).
function GH.CazaVelocidad(masa)
	local C, z = GH.CAZA, GH.cz

	if not z.sync then GH.CazaSync() end

	local ahora = tick()
	local dt = ahora - vuelo.ult

	if dt > 0.25 then dt = 1 / 60 end

	dt = math.clamp(dt, 1 / 240, 0.1)
	vuelo.ult = ahora

	local escribiendo = UserInputService:GetFocusedTextBox() ~= nil
	local w, s, mov = false, false, false

	if not escribiendo then
		w = UserInputService:IsKeyDown(Enum.KeyCode.W)
		s = UserInputService:IsKeyDown(Enum.KeyCode.S)
		mov = w
			or UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.D)
			or UserInputService:IsKeyDown(Enum.KeyCode.Space)
			or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
	end

	if not w then z.postcomb = false end

	-- maniobras automaticas siempre llevan empuje
	if z.man or z.barril then mov = true end

	local hayEntrada = mov or s
	local pc = z.postcomb and w

	z.thr = pc and 2 or (mov and 1 or 0)

	local sp = z.speed
	local fwd = z.ori.LookVector
	local objetivo, a

	if not hayEntrada then
		objetivo = 0
		a = -(C.ACEL_PARAR + C.ARRASTRE_PARAR * sp)
	elseif s then
		objetivo = mov and C.VEL_LENTO or 0
		a = sp > objetivo and -C.ACEL_FRENO or C.ACEL_RECUPERAR
	else
		objetivo = pc and C.VEL_POSTCOMB or C.VEL_CRUCERO

		if sp < objetivo then
			if pc then
				a = C.ACEL_POSTCOMB
			else
				a = C.ACEL_RECUPERAR + C.ACEL_ARRANQUE * math.clamp(1 - sp / (objetivo * 0.85), 0, 1)
			end
		else
			a = -(C.ACEL_SOLTAR + C.ARRASTRE * (sp - objetivo))
		end
	end

	local nuevo = sp + a * dt

	if (a > 0 and nuevo > objetivo) or (a < 0 and nuevo < objetivo) then nuevo = objetivo end

	if hayEntrada then
		nuevo = nuevo - C.GRAVEDAD_ENERGIA * fwd.Y * dt - C.SANGRADO_GIRO * z.giro * sp * dt
		nuevo = math.max(nuevo, s and not mov and 0 or C.VEL_MIN)
	end

	nuevo = math.max(math.min(nuevo, math.max(C.VEL_MAX, sp)), 0)

	local velActual = rootPart.AssemblyLinearVelocity

	-- choque: si el mundo te frena, pierdes velocidad
	if ahora > z.gracia and nuevo > 1 and EsFinito(velActual) then
		local real = velActual:Dot(fwd)

		if real < nuevo * 0.55 then
			nuevo = nuevo + (math.max(real, 0) - nuevo) * (1 - math.exp(-5 * dt))
		end
	end

	z.speed = nuevo

	local k = 1 - math.exp(-C.SEGUIR_VEL * dt)

	z.vel = z.vel:Lerp(fwd * nuevo + z.vt, k)

	if not EsFinito(z.vel) then z.vel = fwd * nuevo end

	return z.vel, math.clamp((z.vel - velActual).Magnitude / dt * 1.25, C.ACEL_FUERZA_MIN, ACEL_DASH)
end

function GH.CazaFxDestruir()
	local f = GH.cz.fx

	GH.cz.fx = nil

	if f then
		for _, inst in ipairs(f.lista) do
			pcall(function() inst:Destroy() end)
		end
	end
end

function GH.CazaFxCrear()
	local z = GH.cz
	local f = z.fx

	if f and f.raiz == rootPart and f.raiz.Parent and f.v1.Parent then return f end

	GH.CazaFxDestruir()

	if not rootPart then return nil end

	f = { raiz = rootPart, lista = {}, vapor = false }

	local function punta(x)
		local a0 = Instance.new("Attachment")
		local a1 = Instance.new("Attachment")

		a0.Name, a1.Name = "AFO_CazaPuntaA", "AFO_CazaPuntaB"
		a0.Position = Vector3.new(x, 0.9, 0.8)
		a1.Position = Vector3.new(x, -0.9, 0.8)
		a0.Parent, a1.Parent = rootPart, rootPart

		local t = Instance.new("Trail")

		t.Name = "AFO_CazaVapor"
		t.Attachment0, t.Attachment1 = a0, a1
		t.Lifetime = 0.6
		t.MinLength = 0.05
		t.FaceCamera = true
		t.LightEmission = 0.5
		t.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.25) })
		t.Enabled = false
		t.Parent = rootPart

		f.lista[#f.lista + 1] = a0
		f.lista[#f.lista + 1] = a1
		f.lista[#f.lista + 1] = t

		return t
	end

	f.v1 = punta(-2.4)
	f.v2 = punta(2.4)
	z.fx = f

	return f
end

function GH.CazaVisual(dt)
	local C, z = GH.CAZA, GH.cz

	local f = GH.CazaFxCrear()

	if not f then return end

	local vapor = (z.giro > C.VAPOR_GIRO and z.speed > 70) or z.speed > C.VEL_POSTCOMB * 0.92 or z.barril ~= nil or z.man ~= nil

	if vapor ~= f.vapor then
		f.vapor = vapor
		f.v1.Enabled, f.v2.Enabled = vapor, vapor
	end
end

-- sale del control de caza (agarre, despegue clasico, modo clasico): el vuelo clasico retoma desde la orientacion real
function GH.CazaPerder()
	local z = GH.cz

	if not z.sync then return end

	z.sync = false
	z.man, z.barril = nil, nil
	z.vt = Vector3.zero
	GH.gyroYaw, GH.gyroPitch, GH.pitchMov, GH.gUY = nil, nil, nil, nil
	GH.CazaApagar()
end

function GH.CazaApagar()
	local z = GH.cz

	z.sync = false
	z.man, z.barril = nil, nil
	z.vt = Vector3.zero
	z.thr = 0

	local f = z.fx

	if f and f.v1 then
		pcall(function()
			f.v1.Enabled, f.v2.Enabled = false, false
		end)

		f.vapor = false
	end

	z.speed = 0 -- GH.FovPaso retira el FOV extra con suavidad
end

function GH.CazaDestruir()
	GH.CazaApagar()
	GH.CazaFxDestruir()
end

local function ActualizarFuerzas()
	if not (rootPart and humanoid) then return end

	if not (fuerzaVel and antiGravedad and fuerzaAttach)
		or fuerzaAttach.Parent ~= rootPart
		or fuerzaVel.Parent ~= rootPart
		or antiGravedad.Parent ~= rootPart
		or fuerzaVel.Attachment0 ~= fuerzaAttach
		or antiGravedad.Attachment0 ~= fuerzaAttach then

		CrearFuerzas()
	end

	if not fuerzaVel.Enabled then
		fuerzaVel.Enabled = true
	end

	if not antiGravedad.Enabled then
		antiGravedad.Enabled = true
	end

	if GH.ANTI_TAMBALEO then
		GH.EstabilizarCuerpo()
	end

	local masa = MasaEnsamble()
	local fAnti = masa * workspace.Gravity
	local cf = GH.fc

	if cf.antiObj ~= antiGravedad or cf.fAnti ~= fAnti then
		cf.antiObj, cf.fAnti = antiGravedad, fAnti
		antiGravedad.Force = Vector3.new(0, fAnti, 0)
	end

	local moveDir = humanoid.MoveDirection
	local conInput = moveDir.Magnitude > 0.05
	local velActual = rootPart.AssemblyLinearVelocity

	if mega.agarre then
		vuelo.ult = tick()
		EscribirVelocidad(mega.agarre.vel, masa * ACEL_DASH)
		return
	end

	if tick() < dash.fin then
		local ahora = tick()
		local dtImp = math.clamp(ahora - dash.ult, 0, 0.1)
		local cam = workspace.CurrentCamera

		dash.ult = ahora

		local deseada = cam and DireccionDash(dash.tipo, cam)

		if GH.CazaControl() then
			local quiere = GH.DashGuiado(dash.tipo)
			local mezcla = dash.dir:Lerp(quiere, 1 - math.exp(-18 * dtImp))

			dash.dir = mezcla.Magnitude > 0.05 and mezcla.Unit or quiere
		elseif deseada then
			local nueva = GirarHacia(dash.dir, deseada, GIRO_DASH * dtImp)

			if EsFinito(nueva) and nueva.Magnitude > 0.5 then
				dash.dir = nueva
			end
		end

		local k = (ahora - dash.t0) / math.max(dash.dur, 0.05)

		local vDash = dash.dir * VelocidadImpulso(k)

		-- v11: durante el dash se puede mover hacia los lados (A/D respecto a la direccion del dash)
		if conInput and GH.DASH_VEL_LATERAL > 0 and UserInputService:GetFocusedTextBox() == nil and not GH.CazaControl() then
			local lado = Vector3.yAxis:Cross(dash.dir)

			if lado.Magnitude < 0.2 then
				local r = cam and cam.CFrame.RightVector or rootPart.CFrame.RightVector

				lado = Vector3.new(r.X, 0, r.Z)
			end

			if lado.Magnitude > 0.01 then
				lado = lado.Unit

				local quiere = math.clamp(moveDir:Dot(lado), -1, 1)

				vDash = vDash + lado * (quiere * GH.DASH_VEL_LATERAL)
			end
		end

		-- v12: se mantiene fresco el reloj del vuelo; si no, el primer frame tras el dash veia dt>0.25 y
		-- reiniciaba rampa/deseo (arranque lento justo al terminar el dash)
		vuelo.ult = ahora

		-- v23: el modo caza sigue la velocidad del dash para continuar sin saltos al terminar
		if GH.CazaControl() and GH.cz.sync then
			GH.cz.vel = vDash
			GH.cz.speed = vDash.Magnitude
			GH.cz.gracia = ahora + 0.5
		end

		EscribirVelocidad(vDash, masa * ACEL_DASH)
		return
	end

	-- v23: MODO CAZA
	if GH.CazaControl() then
		local vc, ac = GH.CazaVelocidad(masa)

		EscribirVelocidad(vc, masa * ac * 2)
		return
	end

	local escribiendo = UserInputService:GetFocusedTextBox() ~= nil
	local boost = false -- v12: mecanica de Shift eliminada (solo quedan los dash)
	local mult = boost and VELOCIDAD_BOOST or 1

	local ahora = tick()
	local dt = ahora - vuelo.ult

	if dt > 0.25 then
		vuelo.wish = Vector3.zero
		vuelo.rampa = 0
		dt = 1 / 60
	end

	dt = math.clamp(dt, 1 / 240, 0.1)
	vuelo.ult = ahora

	local cam = workspace.CurrentCamera
	local look = (cam and GH.DireccionMira(cam)) or rootPart.CFrame.LookVector

	-- v12: las TECLAS se leen respecto a la camara (W = "hacia adelante" de tu pantalla)...
	local camF = cam and AdelanteHorizontalCamara(cam) or Vector3.new(look.X, 0, look.Z)

	camF = camF.Magnitude > 0.01 and camF.Unit or Vector3.zAxis

	local camR = Vector3.new(camF.Z, 0, -camF.X)

	local f = conInput and moveDir:Dot(camF) or 0
	local s = conInput and moveDir:Dot(camR) or 0

	-- ...pero el MOVIMIENTO sale hacia donde apunta el CUERPO (mismo yaw e inclinacion que el gyro). Antes el
	-- movimiento ignoraba el desplazamiento del cursor y la inclinacion real del cuerpo.
	local plano

	if GH.gyroYaw and GH.gyroYaw == GH.gyroYaw then
		plano = Vector3.new(-math.sin(GH.gyroYaw), 0, -math.cos(GH.gyroYaw))
	else
		plano = Vector3.new(look.X, 0, look.Z)

		if plano.Magnitude < 0.01 then
			local rl = rootPart.CFrame.LookVector

			plano = Vector3.new(rl.X, 0, rl.Z)
		end

		plano = plano.Magnitude > 0.01 and plano.Unit or Vector3.zAxis
	end

	local derecha = Vector3.new(plano.Z, 0, -plano.X)
	local adelante = plano

	if CONTROL_VERTICAL_CON_CAMARA then
		local pitch

		local pm2 = GH.pitchMov or GH.gyroPitch

		if GH.INCLINAR_PITCH and pm2 and pm2 == pm2 then
			-- inclinacion del cuerpo (v16: version rapida para el movimiento)
			pitch = pm2
		else
			local pm = math.asin(math.clamp(look.Y, -1, 1))

			pitch = math.max(math.abs(pm) - math.rad(PITCH_ZONA_MUERTA), 0) * math.sign(pm)
		end

		adelante = plano * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
	end

	vuelo.f, vuelo.s = f, s

	local subir = not escribiendo and UserInputService:IsKeyDown(Enum.KeyCode.Space)
	local bajar = not escribiendo
		and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl))
	local megaUp = GH.megaUp.activo and subir -- v16: sin Space pulsado de verdad no hay mega subida
		local vert = (subir and 1 or 0) - (bajar and 1 or 0)

		if megaUp then
			vert = GH.PESO_MEGA_SUBIDA - (bajar and 1 or 0)
		end

	local vel = velActual
	local rap = vel.Magnitude
	local hayEntrada, nuevaVel, aUsada
	local vObj = Vector3.zero

	if GH.MOVIMIENTO_FLY then
		-- v10: movimiento igual que el de Fly. W/A/S/D + Space (+Y) + Ctrl (-Y) forman UN solo
		-- vector de deseo normalizado; la velocidad lo sigue con suavizado exponencial (FLY_ACEL)
		-- y al soltar todo se frena en seco (PARADA_INSTANTANEA). Los impulsos (dash, agarre,
		-- ascenso de Space) se aplican aparte, mas abajo, igual que antes.
		local mov = adelante * f + derecha * s + Vector3.new(0, vert, 0)
		local tasa = megaUp and GH.FLY_ACEL.megaup or (boost and GH.FLY_ACEL.turbo or GH.FLY_ACEL.normal)
		local suavizado = 1 - math.exp(-tasa * dt)

		hayEntrada = mov.Magnitude > 0.01

		if hayEntrada then
			local u = mov.Unit
			local vertical = u.Y > 0 and (megaUp and GH.VEL_MEGA_SUBIDA or GH.VEL_SUBIR) or GH.VEL_BAJAR
			local rapidez = VELOCIDAD_VUELO + (vertical - VELOCIDAD_VUELO) * math.abs(u.Y)

			vObj = u * (rapidez * mult)

			local alineado = rap > 1 and vel.Unit:Dot(vObj.Unit) or 1

			if rap > vObj.Magnitude + 1 and alineado > 0.5 then
				-- venia mas rapido (tras un impulso): el EXCESO de rapidez se recorta suave (sin frenazo), pero la
				-- DIRECCION sigue tu mira al instante. Antes tambien la direccion cambiaba a ACEL_EXCESO_VELOCIDAD y
				-- tardaba ~1 s en girar (seguias bajando aunque ya apuntaras arriba).
				local dirNueva = vel.Unit:Lerp(vObj.Unit, suavizado)

				dirNueva = dirNueva.Magnitude > 0.01 and dirNueva.Unit or vObj.Unit

				nuevaVel = dirNueva * math.max(vObj.Magnitude, rap - ACEL_EXCESO_VELOCIDAD * dt)

				-- v16: el exceso (inercia de un dash) solo se conserva en horizontal; el eje vertical sigue tu
				-- objetivo. Si no, tras un dash salias disparado hacia arriba aunque no quisieras subir.
				nuevaVel = Vector3.new(nuevaVel.X, vel.Y + (vObj.Y - vel.Y) * suavizado, nuevaVel.Z)
				aUsada = nil
			else
				nuevaVel = vel:Lerp(vObj, suavizado)
			end
		elseif ahora < dash.inerciaFin then
			local aI = GH.ACEL_INERCIA_DASH + rap * GH.INERCIA_ARRASTRE

			nuevaVel = GH.FrenarInercia(vel, aI, dt)
			aUsada = math.max(aI, GH.ACEL_VERTICAL_INERCIA)
		else
			local objY = isHoldingSpace and VELOCIDAD_SUSTENTACION or VELOCIDAD_CAIDA_PLANEO
			local objetivo = Vector3.new(0, objY, 0)

			nuevaVel = GH.PARADA_INSTANTANEA and objetivo or vel:Lerp(objetivo, suavizado)
		end

		aUsada = aUsada or math.clamp((nuevaVel - vel).Magnitude / dt * 1.25, ACEL_HORIZONTAL, ACEL_DASH)
	else
		local deseo = adelante * (f * (f < 0 and FACTOR_ATRAS or 1)) + derecha * (s * FACTOR_LATERAL)

		vuelo.wish = vuelo.wish:Lerp(deseo, 1 - math.exp(-dt * SUAVIZADO_ENTRADA))

		local wish = vuelo.wish
		hayEntrada = (conInput and wish.Magnitude > 0.02) or vert ~= 0
		vObj = Vector3.zero

		if hayEntrada then
			vObj = wish * VELOCIDAD_VUELO * mult

			local ty = vObj.Y

			if ty > 0 then
				ty = math.min(ty * FACTOR_SUBIDA, VELOCIDAD_ASCENSO_MAX * mult)
			else
				ty = math.max(ty * FACTOR_PICADA, -VELOCIDAD_PICADA_MAX * mult)
			end

			vObj = Vector3.new(vObj.X, ty, vObj.Z)
		end

		if vert ~= 0 then
			local velSub = megaUp and GH.VEL_MEGA_SUBIDA or GH.VEL_SUBIR
				local vy = vert > 0 and velSub or -GH.VEL_BAJAR
			local tope = (vert > 0 and velSub or GH.VEL_BAJAR) * mult * 1.2

			vObj = Vector3.new(vObj.X, math.clamp(vObj.Y + vy * mult, -tope, tope), vObj.Z)
		end

		if hayEntrada then
			vuelo.rampa = math.min(1, vuelo.rampa + dt / RAMPA_ARRANQUE)

			local rapObj = vObj.Magnitude
			local alineado = (rap > 1 and rapObj > 1) and vel.Unit:Dot(vObj.Unit) or 1
			local a

			if rap > rapObj + 1 and alineado > 0.5 then
				a = ACEL_EXCESO_VELOCIDAD
			else
				local extraV = 1 + ACEL_VERTICAL_EXTRA * math.abs(vObj.Y) / math.max(rapObj, 1)

				a = ACEL_HORIZONTAL * extraV * (1 + GIRO_BOOST_VUELO * (1 - alineado) / 2) * (0.55 + 0.45 * vuelo.rampa)
			end

			a = a * (boost and 1.3 or 1)
			nuevaVel = AcercarVector(vel, vObj, a * dt)
			aUsada = a
		else
			vuelo.rampa = math.max(0, vuelo.rampa - dt / 0.1)

			if ahora < dash.inerciaFin then
				local aI = GH.ACEL_INERCIA_DASH + rap * GH.INERCIA_ARRASTRE

				nuevaVel = GH.FrenarInercia(vel, aI, dt)
				aUsada = math.max(aI, GH.ACEL_VERTICAL_INERCIA)
			else
				local velH = Vector3.new(vel.X, 0, vel.Z)
				local aH = ACEL_FRENADO + velH.Magnitude * FRENADO_ARRASTRE
				local baseV = isHoldingSpace and ACEL_VERTICAL_FRENAR_SOSTENIENDO or ACEL_VERTICAL_FRENAR_SUELTO
				local aV = baseV + math.abs(vel.Y) * FRENADO_ARRASTRE
				local objY = isHoldingSpace and VELOCIDAD_SUSTENTACION or VELOCIDAD_CAIDA_PLANEO
				local nh = AcercarVector(velH, Vector3.zero, aH * dt)
				local dy = objY - vel.Y
				local ny = math.abs(dy) <= aV * dt and objY or vel.Y + math.sign(dy) * aV * dt

				nuevaVel = Vector3.new(nh.X, ny, nh.Z)
				aUsada = math.max(aH, aV)
			end
		end
	end

	if ascenso.dur > 0 then
		local k = (ahora - ascenso.t0) / ascenso.dur

		if k < 1 then
			local curva = ascenso.v0 * (1 - k) ^ POTENCIA_ASCENSO
			local base = hayEntrada and vObj.Y or VELOCIDAD_CAIDA_PLANEO
			local objY = math.max(base, curva)
			local dy = objY - vel.Y
			local paso = ACEL_ASCENSO_BURST * dt
			local ny = math.abs(dy) <= paso and objY or vel.Y + math.sign(dy) * paso

			nuevaVel = Vector3.new(nuevaVel.X, ny, nuevaVel.Z)
			aUsada = math.max(aUsada, ACEL_ASCENSO_BURST)
		else
			ascenso.dur = 0
		end
	end

	local fMax = masa * aUsada * 2

	EscribirVelocidad(nuevaVel, fMax)
end

local FX = {}

do
	local carpeta
	local anillosCono = {}
	local anillosCarga = {}
	local salpicadura, ondaPies, ondaImpacto
	local parteAire, emisorAire, emisorChispasAire
	local parteCarga, emisorChispasCarga
	local parteImpacto, emisorHumoImpacto, emisorChispasImpacto
	local parteDash, emisorHumoDash, emisorChispasDash

	local carga = { objetivo = 0, alfa = 0, t = 0 }

	local onda = { activa = false, t = 0, s = 1, pos = Vector3.zero }

	local impacto = { activo = false, t = 0, s = 1, pos = Vector3.zero }

	local cono = {
		activo = false,
		t = 0,
		s = 1,
		parcelas = {},
		impacto = nil,
		ultimoPies = Vector3.zero,
	}

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.RespectCanCollide = true

	local TAN_CONO = math.tan(math.rad(ANGULO_CONO_GRADOS))

	local function NuevaParte(nombre)
		local p = Instance.new("Part")
		p.Name = nombre
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Massless = true
		p.Transparency = 1
		p.Size = Vector3.new(1, 1, 1)
		p.Parent = carpeta
		return p
	end

	local function PiesActuales()
		return PosicionPies()
	end

	local function CrearAnillo()
		local a = {
			parte = NuevaParte("AnilloFX"),
			guis = {},
			nucleos = {},
			halos = {},
			visible = false,
		}

		a.parte.Size = Vector3.new(2, 0.05, 2)

		for i, cara in ipairs({ Enum.NormalId.Top, Enum.NormalId.Bottom }) do
			local gui = Instance.new("SurfaceGui")
			gui.Name = "GuiAnillo"
			gui.Face = cara
			gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			gui.CanvasSize = Vector2.new(256, 256)
			gui.LightInfluence = 0
			gui.AlwaysOnTop = false
			gui.Enabled = false
			pcall(function()
				gui.Brightness = 1.2
			end)
			gui.Parent = a.parte

			local function NuevaImagen(escala, textura, color, zindex)
				local img = Instance.new("ImageLabel")
				img.AnchorPoint = Vector2.new(0.5, 0.5)
				img.Position = UDim2.fromScale(0.5, 0.5)
				img.Size = UDim2.fromScale(escala, escala)
				img.BackgroundTransparency = 1
				img.Image = textura
				img.ImageColor3 = color
				img.ImageTransparency = 1
				img.ScaleType = Enum.ScaleType.Fit
				img.ZIndex = zindex
				img.Parent = gui

				return img
			end

			a.guis[i] = gui
			a.halos[i] = NuevaImagen(1, FLY_RING, COLOR_AFO, 1)
			a.nucleos[i] = NuevaImagen(0.72, FLY_RING, COLOR_AFO_CLARO, 2)
		end

		return a
	end

	local function PonerAnillo(a, cf, radio, alfa)
		alfa = math.clamp(alfa or 0, 0, 1)

		if alfa < 0.01 then
			if a.visible then
				a.visible = false
				for _, g in ipairs(a.guis) do
					g.Enabled = false
				end
			end
			return
		end

		if not a.visible then
			a.visible = true
			for _, g in ipairs(a.guis) do
				g.Enabled = true
			end
		end

		local d = math.max(radio * 2, 0.3)
		a.parte.Size = Vector3.new(d, 0.05, d)
		a.parte.CFrame = cf

		for i = 1, #a.guis do
			a.nucleos[i].ImageTransparency = 1 - alfa
			a.halos[i].ImageTransparency = 1 - alfa * 0.6
		end
	end

	local function OcultarAnillos(lista)
		for _, a in ipairs(lista) do
			PonerAnillo(a, CFrame.identity, 1, 0)
		end
	end

	local function CrearHumo(padre, direccion, velMin, velMax, apertura)
		local e = Instance.new("ParticleEmitter")
		e.Texture = FLY_AIRSHOCK
		e.Color = ColorSequence.new(COLOR_AIRE, COLOR_AIRE_OSCURO)
		e.LightEmission = 0.2
		e.LightInfluence = 0
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(1, 2.6),
		})
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.78),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Lifetime = NumberRange.new(0.3, 0.55)
		e.Speed = NumberRange.new(velMin, velMax)
		e.Drag = 3
		e.SpreadAngle = Vector2.new(apertura, apertura)
		e.EmissionDirection = direccion
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-60, 60)
		e.Rate = 0
		e.Parent = padre
		return e
	end

	local function CrearChispas(padre, direccion, velMin, velMax, apertura)
		local e = Instance.new("ParticleEmitter")
		e.Texture = FLY_STREAK
		e.Color = ColorSequence.new(COLOR_AFO_CLARO, COLOR_AFO)
		e.LightEmission = 0.5
		e.LightInfluence = 0
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.9),
			NumberSequenceKeypoint.new(1, 0),
		})
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.6),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Lifetime = NumberRange.new(0.18, 0.34)
		e.Speed = NumberRange.new(velMin, velMax)
		e.Drag = 2
		e.SpreadAngle = Vector2.new(apertura, apertura)
		e.EmissionDirection = direccion
		e.Rate = 0
		e.Parent = padre
		return e
	end

	local function Preparar()
		if carpeta and carpeta.Parent then return true end

		carpeta = Instance.new("Folder")
		carpeta.Name = "AFO_GravityParadoxFX"
		carpeta.Parent = workspace

		anillosCono, anillosCarga = {}, {}

		for i = 1, ANILLOS_CONO do
			anillosCono[i] = CrearAnillo()
		end

		for i = 1, ANILLOS_CARGA do
			anillosCarga[i] = CrearAnillo()
		end

		salpicadura = CrearAnillo()
		ondaPies = CrearAnillo()
		ondaImpacto = CrearAnillo()

		parteAire = NuevaParte("ChorroAire")
		emisorAire = CrearHumo(parteAire, Enum.NormalId.Bottom, VELOCIDAD_CHORRO * 0.65, VELOCIDAD_CHORRO, ANGULO_CONO_GRADOS)
		emisorAire.Lifetime = NumberRange.new(0.25, 0.38)
		emisorAire.Drag = ARRASTRE_AIRE
		emisorChispasAire = CrearChispas(parteAire, Enum.NormalId.Bottom, VELOCIDAD_CHORRO * 0.5, VELOCIDAD_CHORRO * 0.9, ANGULO_CONO_GRADOS + 10)

		parteCarga = NuevaParte("CargaPies")
		emisorChispasCarga = CrearChispas(parteCarga, Enum.NormalId.Top, 5, 11, 40)

		parteImpacto = NuevaParte("Impacto")
		emisorHumoImpacto = CrearHumo(parteImpacto, Enum.NormalId.Top, 8, 16, 75)
		emisorChispasImpacto = CrearChispas(parteImpacto, Enum.NormalId.Top, 14, 28, 65)

		parteDash = NuevaParte("DashAereo")
		emisorHumoDash = CrearHumo(parteDash, Enum.NormalId.Front, 12, 30, 25)
		emisorChispasDash = CrearChispas(parteDash, Enum.NormalId.Front, 25, 55, 20)

		return true
	end

	local function RenderCarga(dt)
		if carga.alfa <= 0 and carga.objetivo <= 0 then return end

		local vel = carga.objetivo > carga.alfa and 6 or 16
		carga.alfa += (carga.objetivo - carga.alfa) * math.min(dt * vel, 1)

		local pies = PiesActuales()

		if carga.alfa < 0.01 or not pies then
			if carga.objetivo == 0 then carga.alfa = 0 end
			OcultarAnillos(anillosCarga)
			emisorChispasCarga.Rate = 0
			return
		end

		carga.t += dt

		parteCarga.CFrame = CFrame.new(pies + Vector3.new(0, 0.2, 0))
		emisorChispasCarga.Rate = 16 * carga.alfa

		for i, a in ipairs(anillosCarga) do
			local fase = (carga.t / PERIODO_CARGA + (i - 1) / #anillosCarga) % 1
			local radio = 0.9 + RADIO_CARGA * (1 - fase)
			local aparicion = math.sin(fase * math.pi)

			PonerAnillo(
				a,
				CFrame.new(pies + Vector3.new(0, 0.12, 0)),
				radio,
				carga.alfa * aparicion * ALFA_MAX * 0.8
			)
		end
	end

	local function RenderOnda(dt)
		if not onda.activa then return end

		onda.t += dt

		local k = onda.t / DURACION_ONDA_PIES

		if k >= 1 then
			onda.activa = false
			PonerAnillo(ondaPies, CFrame.identity, 1, 0)
			return
		end

		local e = 1 - (1 - k) ^ 3

		PonerAnillo(
			ondaPies,
			CFrame.new(onda.pos + Vector3.new(0, 0.12, 0)),
			1.2 + RADIO_ONDA_PIES * e * onda.s,
			onda.s * (1 - k) ^ 1.4 * ALFA_MAX
		)
	end

	local function RenderCono(dt)
		if not cono.activo then return end

		cono.t += dt

		local s = cono.s
		local vivo = false

		for i, pr in ipairs(cono.parcelas) do
			local a = anillosCono[i]
			local edad = cono.t - pr.ts

			if edad < 0 then
				vivo = true
			elseif edad >= VIDA_PARCELA then
				PonerAnillo(a, CFrame.identity, 1, 0)
			else
				vivo = true

				if not pr.pos then
					pr.pos = PiesActuales() or cono.ultimoPies
				end

				local k = edad / VIDA_PARCELA
				local recorrido = (VELOCIDAD_CHORRO / ARRASTRE_AIRE) * (1 - math.exp(-ARRASTRE_AIRE * edad))
				local radio = RADIO_BASE_CHORRO + recorrido * TAN_CONO
				local pos = pr.pos - Vector3.new(0, recorrido, 0)

				PonerAnillo(a, CFrame.new(pos), radio, s * (1 - k) ^ 1.2 * ALFA_MAX)
			end
		end

		local sp = cono.impacto

		if sp then
			local edad = cono.t - sp.t

			if edad < 0 then
				vivo = true
			elseif edad < DURACION_SALPICADURA then
				vivo = true

				local k = edad / DURACION_SALPICADURA
				local e = 1 - (1 - k) ^ 2

				PonerAnillo(
					salpicadura,
					CFrame.new(sp.centro + Vector3.new(0, 0.12, 0)),
					sp.radio0 + 9 * e * s,
					s * (1 - k) ^ 1.3 * ALFA_MAX
				)
			else
				PonerAnillo(salpicadura, CFrame.identity, 1, 0)
				cono.impacto = nil
			end
		end

		if not vivo then
			cono.activo = false
			OcultarAnillos(anillosCono)
			PonerAnillo(salpicadura, CFrame.identity, 1, 0)
		end
	end

	local limpieza = { n = 0 }

	local function ProgramarLimpieza()
		limpieza.n += 1

		local mi = limpieza.n

		task.delay(2.5, function()
			if limpieza.n ~= mi then return end

			for _, e in ipairs({ emisorHumoImpacto, emisorChispasImpacto, emisorAire, emisorChispasAire }) do
				pcall(function()
					e:Clear()
				end)
			end
		end)
	end

	local function Aterrizar(pos, s)
		impacto.activo = true
		impacto.t = 0
		impacto.s = s
		impacto.pos = pos

		parteImpacto.CFrame = CFrame.new(pos + Vector3.new(0, 0.15, 0))
		emisorHumoImpacto:Emit(math.floor(8 * s + 0.5))
		emisorChispasImpacto:Emit(math.floor(10 * s + 0.5))
		ProgramarLimpieza()
	end

	local function RenderImpacto(dt)
		if not impacto.activo then return end

		impacto.t += dt

		local k = impacto.t / DURACION_IMPACTO

		if k >= 1 then
			impacto.activo = false
			PonerAnillo(ondaImpacto, CFrame.identity, 1, 0)
			return
		end

		local e = 1 - (1 - k) ^ 3

		PonerAnillo(
			ondaImpacto,
			CFrame.new(impacto.pos + Vector3.new(0, 0.12, 0)),
			1 + RADIO_IMPACTO * e * impacto.s,
			impacto.s * (1 - k) ^ 1.3 * ALFA_MAX
		)
	end

	local function Impulsar(s)
		local pies = PiesActuales()
		if not pies then return end

		carga.objetivo = 0
		carga.alfa = 0
		OcultarAnillos(anillosCarga)
		emisorChispasCarga.Rate = 0

		onda.activa = true
		onda.t = 0
		onda.s = s
		onda.pos = pies

		OcultarAnillos(anillosCono)
		PonerAnillo(salpicadura, CFrame.identity, 1, 0)

		cono.activo = true
		cono.t = 0
		cono.s = s
		cono.impacto = nil
		cono.ultimoPies = pies
		cono.parcelas = {}

		for i = 1, #anillosCono do
			cono.parcelas[i] = { ts = (i - 1) * SEPARACION_PARCELAS, pos = nil }
		end

		parteAire.CFrame = CFrame.new(pies)
		emisorAire:Emit(math.floor(12 * s + 0.5))
		emisorChispasAire:Emit(math.floor(10 * s + 0.5))
		ProgramarLimpieza()

		rayParams.FilterDescendantsInstances = { character, carpeta }

		local alcance = VELOCIDAD_CHORRO / ARRASTRE_AIRE
		local res = workspace:Raycast(pies + Vector3.new(0, 1, 0), Vector3.new(0, -alcance, 0), rayParams)

		if res then
			local distancia = pies.Y - res.Position.Y
			local x = distancia * ARRASTRE_AIRE / VELOCIDAD_CHORRO

			if distancia > 0 and x < 0.97 then
				cono.impacto = {
					t = -math.log(1 - x) / ARRASTRE_AIRE,
					centro = res.Position,
					radio0 = RADIO_BASE_CHORRO + distancia * TAN_CONO,
				}
			end
		end
	end

	local E = {}

	E.impulso = { activo = false, t0 = 0, dur = 0.6, fin = 0, dir = Vector3.zAxis, fuerza = 1, accEstela = 0, ondaPend = false, ondaEn = 0 }
	E.NSEG = 20
	E.NLINEAS = 10
	E.MAX_ANILLOS = 8
	E.anillosElec = {}
	E.poolAnillos = {}

	function E.Az(a, b)
		return a + math.random() * (b - a)
	end

	function E.SonidoLocal(id, volumen, velocidad)
		local s = Instance.new("Sound")
		s.SoundId = id
		s.Volume = volumen
		s.PlaybackSpeed = velocidad or 1
		s.RollOffMaxDistance = 0
		s.Parent = game:GetService("SoundService")
		s:Play()

		task.delay(10, function()
			pcall(function()
				s:Destroy()
			end)
		end)
	end

	function E.AuraEn(pos, px0, px1, dur, alfa, imagen)
		if not carpeta then return end

		local ancla = Instance.new("Part")
		ancla.Name = "AnclaAura"
		ancla.Anchored = true
		ancla.CanCollide = false
		ancla.CanQuery = false
		ancla.CanTouch = false
		ancla.CastShadow = false
		ancla.Transparency = 1
		ancla.Size = Vector3.new(0.2, 0.2, 0.2)
		ancla.Position = pos
		ancla.Parent = carpeta

		local bb = Instance.new("BillboardGui")
		bb.Adornee = ancla
		bb.AlwaysOnTop = false
		bb.LightInfluence = 0
		bb.Size = UDim2.fromOffset(px0, px0)
		bb.ResetOnSpawn = false
		bb.Parent = ancla

		local img = Instance.new("ImageLabel")
		img.Image = imagen or FLY_AIRSHOCK
		img.Size = UDim2.fromScale(1, 1)
		img.BackgroundTransparency = 1
		img.ImageColor3 = COLOR_AFO
		img.ImageTransparency = 1 - math.clamp(alfa, 0, 1)
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = bb

		TweenService:Create(bb, TweenInfo.new(dur, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
			{ Size = UDim2.fromOffset(px1, px1) }):Play()
		TweenService:Create(img, TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
			{ ImageTransparency = 1 }):Play()

		task.delay(dur + 0.05, function()
			pcall(function()
				ancla:Destroy()
			end)
		end)
	end

	function E.ParteNeon(color, transp)
		local p = Instance.new("Part")
		p.Name = "SegmentoAnillo"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Transparency = transp
		p.Size = Vector3.new(0.2, 0.2, 0.2)
		return p
	end

	E.COS, E.SIN = {}, {}

	for i = 1, E.NSEG + 1 do
		local ang = (i - 1) / E.NSEG * math.pi * 2

		E.COS[i], E.SIN[i] = math.cos(ang), math.sin(ang)
	end

	local function OcultarAnillo(o)
		for _, p in ipairs(o.segs) do
			p.Transparency = 1
		end

		for _, p in ipairs(o.lineas) do
			p.Transparency = 1
		end
	end

	function E.TomarAnillo()
		local o = table.remove(E.poolAnillos)

		if o and o.folder.Parent then
			return o
		end

		local carp = Instance.new("Folder")
		carp.Name = "AnilloShigaraki"
		carp.Parent = carpeta

		local segs, lineas = {}, {}

		for i = 1, E.NSEG do
			segs[i] = E.ParteNeon(COLOR_RAYO, 1)
			segs[i].Parent = carp
		end

		for j = 1, E.NLINEAS do

			lineas[j] = E.ParteNeon(j % 3 == 0 and COLOR_ESPINA_OSCURA or COLOR_AFO_CLARO, 1)
			lineas[j].Parent = carp
		end

		return { folder = carp, segs = segs, lineas = lineas }
	end

	function E.NuevoAnillo(pos, dir, r0, r1, dur, grosor, retraso, entra, op)
		if not carpeta or #E.anillosElec >= E.MAX_ANILLOS then return end

		local arriba = math.abs(dir.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis
		local lin = {}

		for j = 1, E.NLINEAS do
			lin[j] = {
				ang = ((j - 1) + E.Az(-0.3, 0.3)) / E.NLINEAS * math.pi * 2,
				largo = E.Az(0.6, 1.5),
				giro = E.Az(-0.6, 0.6),
				lado = (j % 2 == 0) and 1 or -1,
			}
		end

		table.insert(E.anillosElec, {
			o = E.TomarAnillo(), t = -(retraso or 0), dur = dur, r0 = r0, r1 = r1,
			base = CFrame.lookAt(pos, pos + dir, arriba), grosor = grosor,
			entra = entra == true, op = op or 1, lin = lin, puntos = {},
		})
	end

	function E.RenderAnillos(dt)
		for idx = #E.anillosElec, 1, -1 do
			local a = E.anillosElec[idx]

			a.t += dt

			if a.t >= a.dur or not a.o.folder.Parent then

				if a.o.folder.Parent then
					OcultarAnillo(a.o)
					table.insert(E.poolAnillos, a.o)
				end

				table.remove(E.anillosElec, idx)
			elseif a.t >= 0 then
				local k = a.t / a.dur
				local e = 1 - (1 - k) ^ 3
				local r = a.r0 + (a.r1 - a.r0) * e
				local fade = a.entra and (math.sin(k * math.pi) ^ 0.7) or (1 - k) ^ 1.2
				local transp = math.clamp(1 - fade * a.op, 0, 1)
				local grosor = a.grosor * (0.6 + r / 18) * (a.entra and 1 or (1 - 0.4 * k))
				local base = a.base
				local puntos = a.puntos
				local COS, SIN = E.COS, E.SIN

				for i = 1, E.NSEG + 1 do
					puntos[i] = base * Vector3.new(COS[i] * r, SIN[i] * r, 0)
				end

				for i = 1, E.NSEG do
					local p1, p2 = puntos[i], puntos[i + 1]
					local s = a.o.segs[i]

					s.Size = Vector3.new(grosor, grosor, (p2 - p1).Magnitude + grosor * 0.3)
					s.CFrame = CFrame.lookAt((p1 + p2) / 2, p2)
					s.Transparency = transp
				end

				local transpL = math.clamp(transp + 0.05, 0, 1)

				for j = 1, E.NLINEAS do
					local d = a.lin[j]
					local cx, cy = math.cos(d.ang) * r, math.sin(d.ang) * r
					local largo = d.largo * (0.5 + r / 12)
					local dx = math.cos(d.ang + d.giro) * d.lado * largo
					local dy = math.sin(d.ang + d.giro) * d.lado * largo
					local p1 = base * Vector3.new(cx, cy, 0)
					local p2 = base * Vector3.new(cx + dx, cy + dy, 0)
					local l = a.o.lineas[j]

					l.Size = Vector3.new(grosor * 0.45, grosor * 0.45, largo)
					l.CFrame = CFrame.lookAt((p1 + p2) / 2, p2)
					l.Transparency = transpL
				end
			end
		end
	end

	function E.Acumular(pos, dir, esc, fuerza)
		for i = 1, 3 do
			E.NuevoAnillo(pos + dir * ((i - 2) * 0.25), dir, (8 - 0.8 * (i - 1)) * esc, 2.6 * esc,
				0.16, 0.34, 0.035 * (i - 1), true, fuerza)
		end
	end

	function E.OndaAire(pos, dir, esc, fuerza)
		E.NuevoAnillo(pos, dir, 2 * esc, 11 * esc, 0.28, 0.36, 0, false, fuerza)
		E.NuevoAnillo(pos, dir, 1.5 * esc, 16 * esc, 0.34, 0.3, 0.05, false, 0.8 * fuerza)

		E.AuraEn(pos, 40, 230 * esc * fuerza, 0.30, 0.75 * fuerza, FLY_AIRSHOCK)
		E.AuraEn(pos, 50, 170 * esc * fuerza, 0.18, 0.65 * fuerza, IDS_MEGA.shock)
	end

	E.poolEstelas = {}

	function E.CrearEstela(dir)
		local cam = workspace.CurrentCamera

		if not (rootPart and rootPart.Parent and cam and carpeta) then return end

		local lejos = -dir
		local centro = V4D.PosRaiz() or rootPart.Position
		local pos = centro + lejos * 1 + Vector3.new(E.Az(-1.6, 1.6), E.Az(-1.6, 1.6), E.Az(-1.6, 1.6))

		local haciaCam = cam.CFrame.Position - pos
		haciaCam = haciaCam.Magnitude > 0.01 and haciaCam.Unit or Vector3.new(0, 0, -1)

		local arriba = lejos.Unit
		local derecha = arriba:Cross(haciaCam)
		derecha = derecha.Magnitude < 0.01 and Vector3.xAxis or derecha.Unit
		local mira = derecha:Cross(arriba).Unit

		-- v19: las estelas se reciclan (antes: Part + SurfaceGui + ImageLabel nuevos cada 0.09 s durante el dash)
		local e = table.remove(E.poolEstelas)
		local parte, img

		if e then
			parte, img = e.parte, e.img
		else
			parte = Instance.new("Part")
			parte.Name = "EstelaImpulso"
			parte.Anchored = true
			parte.CanCollide = false
			parte.CanQuery = false
			parte.CanTouch = false
			parte.CastShadow = false
			parte.Transparency = 1
			parte.Size = Vector3.new(0.14, 6, 0.1)

			local sg = Instance.new("SurfaceGui")
			sg.Adornee = parte
			sg.Face = Enum.NormalId.Front
			sg.AlwaysOnTop = false
			sg.LightInfluence = 0
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 50
			sg.Parent = parte

			img = Instance.new("ImageLabel")
			img.Image = FLY_STREAK
			img.Size = UDim2.new(1, 0, 1, 0)
			img.BackgroundTransparency = 1
			img.ScaleType = Enum.ScaleType.Fit
			img.Parent = sg

			e = { parte = parte, img = img }
		end

		img.ImageColor3 = math.random() < 0.5 and COLOR_AFO or COLOR_AFO_CLARO
		img.ImageTransparency = 0.25
		parte.CFrame = CFrame.fromMatrix(pos, derecha, arriba, mira)
		parte.Parent = carpeta

		local FADE = 0.35

		TweenService:Create(img, TweenInfo.new(FADE, Enum.EasingStyle.Linear), { ImageTransparency = 1 }):Play()
		TweenService:Create(parte, TweenInfo.new(FADE, Enum.EasingStyle.Linear),
			{ Position = pos + lejos * 5 }):Play()

		task.delay(FADE + 0.05, function()
			-- si la carpeta ya se destruyo, la parte tambien: el pcall falla y no se recicla
			local ok = pcall(function()
				parte.Parent = nil
			end)

			if ok and #E.poolEstelas < 12 then
				E.poolEstelas[#E.poolEstelas + 1] = e
			elseif ok then
				parte:Destroy()
			end
		end)
	end

	E.viento = { rayas = {}, fase = 0 }

	-- v12: los hilos de viento nacen DENTRO de las partes reales del cuerpo (cabeza, manos, pies, torso...).
	-- Antes eran partes sueltas en un anillo alrededor del personaje (con posicion tomada en otro momento del frame),
	-- por eso no salian "perfectamente" del cuerpo. Un Trail dentro de la propia parte sigue al hueso exacto.
	local PARTES_VIENTO = {
		"Head", "LeftHand", "RightHand", "LeftFoot", "RightFoot", "UpperTorso", "LeftLowerArm", "RightLowerArm",
		"LeftLowerLeg", "RightLowerLeg", "LowerTorso",
		"Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg",
	}

	function E.LimpiarViento()
		local v = E.viento

		for _, r in ipairs(v.rayas) do
			pcall(function() r.estela:Destroy() end)
			pcall(function() r.a0:Destroy() end)
			pcall(function() r.a1:Destroy() end)
		end

		v.rayas = {}
		v.encendido = false
		v.char = nil
	end

	local function PersonajeViento()
		local clon = V4D.RaizClon()

		if clon and clon.Parent then return clon.Parent end

		return character
	end

	local function CrearRayaViento(parte, i)
		local mitad = math.clamp(math.min(parte.Size.X, parte.Size.Z) * 0.35, 0.1, 0.45)

		local a0 = Instance.new("Attachment")
		a0.Name = "AFO_VientoA0"
		a0.Position = Vector3.new(-mitad, 0, 0)
		a0.Parent = parte

		local a1 = Instance.new("Attachment")
		a1.Name = "AFO_VientoA1"
		a1.Position = Vector3.new(mitad, 0, 0)
		a1.Parent = parte

		local estela = Instance.new("Trail")
		estela.Name = "AFO_VientoTrail"
		estela.Attachment0 = a0
		estela.Attachment1 = a1
		estela.Lifetime = VIENTO_VIDA
		estela.MinLength = 0.05
		estela.FaceCamera = true
		estela.LightEmission = 0.35
		estela.LightInfluence = 0
		estela.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(228, 234, 245))
		estela.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(1, 0),
		})
		estela.Transparency = NumberSequence.new(0.8, 1)
		estela.Enabled = false
		estela.Parent = parte

		local azar = (i * 0.6180339) % 1

		return {
			parte = parte,
			a0 = a0,
			a1 = a1,
			estela = estela,
			vidaMul = 0.7 + 0.5 * ((azar * 5) % 1),
			activo = false,
			opacidad = -1,
			vida = -1,
			ancho = -1,
		}
	end

	function E.RenderViento(dt)
		local v = E.viento

		local activo = VIENTO_ACTIVO
			and (isFloating or isSlamming or mega.activo or mega.agarre ~= nil)
			and rootPart and rootPart.Parent and humanoid and humanoid.Health > 0

		local rapidez = activo and math.abs(V4D.Velocidad().Y) or 0

		if not activo or rapidez < VIENTO_VEL_MIN then
			if v.encendido then
				v.encendido = false

				for _, r in ipairs(v.rayas) do
					if r.activo then
						r.estela.Enabled = false
						r.activo = false
					end
				end
			end

			return
		end

		local char = PersonajeViento()
		local valido = v.char == char and #v.rayas > 0

		if valido and os.clock() - (v.tChk or 0) > 0.5 then
			v.tChk = os.clock()

			for _, r in ipairs(v.rayas) do
				if not (r.parte.Parent and r.a0.Parent and r.estela.Parent) then
					valido = false
					break
				end
			end
		end

		if not valido then
			E.LimpiarViento()

			if not char then return end

			v.char = char

			for _, nombre in ipairs(PARTES_VIENTO) do
				if #v.rayas >= VIENTO_RAYAS then break end

				local p = char:FindFirstChild(nombre)

				if p and p:IsA("BasePart") then
					v.rayas[#v.rayas + 1] = CrearRayaViento(p, #v.rayas + 1)
				end
			end

			if #v.rayas == 0 then return end
		end

		v.encendido = true

		local k = math.clamp((rapidez - VIENTO_VEL_MIN) / math.max(VIENTO_VEL_MAX - VIENTO_VEL_MIN, 1), 0, 1)

		v.fase += (0.9 + 2.6 * k) * dt

		local opacidad = 0.82 - 0.55 * k
		local ancho = 0.45 + 0.55 * k

		for _, r in ipairs(v.rayas) do
			if not r.activo then
				r.estela.Enabled = true
				r.activo = true
			end

			local vida = math.min(VIENTO_VIDA * r.vidaMul * (0.35 + 0.65 * k), VIENTO_LARGO_MAX / rapidez)

			if math.abs(r.vida - vida) > 0.03 then
				r.vida = vida
				r.estela.Lifetime = vida
			end

			if math.abs(r.opacidad - opacidad) > 0.06 then
				r.opacidad = opacidad
				r.estela.Transparency = NumberSequence.new(opacidad, 1)
			end

			if math.abs(r.ancho - ancho) > 0.06 then
				r.ancho = ancho
				r.estela.WidthScale = NumberSequence.new({
					NumberSequenceKeypoint.new(0, ancho),
					NumberSequenceKeypoint.new(1, 0),
				})
			end
		end
	end

	function E.LineasCaida(origen, suelo)
		if not (carpeta and suelo) then return end

		local largo = math.min(origen.Y - suelo.Y, 140)

		if largo < 4 then return end

		for i = 1, 4 do
			local ang = math.random() * math.pi * 2
			local r = E.Az(0.5, 1.6)
			local len = largo * E.Az(0.5, 1)
			local techo = origen.Y - E.Az(0, largo - len)

			local p = E.ParteNeon(i % 2 == 0 and COLOR_AFO or COLOR_AFO_CLARO, 0.35)
			p.Size = Vector3.new(0.12, len, 0.12)
			p.Position = Vector3.new(origen.X + math.cos(ang) * r, techo - len / 2, origen.Z + math.sin(ang) * r)
			p.Parent = carpeta

			TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()

			task.delay(0.4, function()
				pcall(function()
					p:Destroy()
				end)
			end)
		end
	end

	function E.RenderEstela(dt)
		local im = E.impulso

		if not im.activo then return end

		if tick() >= im.fin or not (rootPart and rootPart.Parent) then
			im.activo = false
			im.ondaPend = false
			return
		end

		local esc = ESCALA_ONDA_MEGA / 0.55

		if im.ondaPend and tick() >= im.ondaEn then
			im.ondaPend = false

			local pos = im.centro or V4D.PosRaiz() or rootPart.Position
			local arriba = math.abs(im.dir.X) > 0.95 and Vector3.yAxis or Vector3.xAxis

			E.OndaAire(pos, im.dir, esc, im.fuerza)

			parteDash.CFrame = CFrame.lookAt(pos, pos - im.dir, arriba)
			emisorHumoDash:Emit(math.floor(8 * im.fuerza + 0.5))
			emisorChispasDash:Emit(math.floor(14 * im.fuerza + 0.5))
		end

		local kd = (tick() - im.t0) / math.max(im.dur, 0.05)

		im.accEstela += dt

		if im.accEstela >= 0.09 then
			im.accEstela = 0

			if kd < 0.85 then
				E.CrearEstela(im.dir)
			end
		end
	end

	-- v11: efectos del mega turbo hacia arriba, adaptados de MegaUpEffects de Fly a la paleta de Gravity Paradox:
	-- ondas sonicas apiladas que caen bajo el personaje, aura plana de aire, estelas verticales, destello y sonido.
	E.subida = { activo = false, acc = 0 }

	function E.DiscoPlano(pos, pos1, s0, s1, dur, imagen, color, alfa, rot)
		if not carpeta then return end

		pos1 = pos1 or pos

		local p = Instance.new("Part")
		p.Name = "DiscoSubida"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Size = Vector3.new(s0, s0, 0.01)
		p.CFrame = CFrame.lookAt(pos, pos + Vector3.yAxis, Vector3.xAxis)
		p.Parent = carpeta

		local imgs = {}

		for _, cara in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
			local sg = Instance.new("SurfaceGui")
			sg.Face = cara
			sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			sg.CanvasSize = Vector2.new(512, 512)
			sg.AlwaysOnTop = false
			sg.LightInfluence = 0
			sg.Parent = p

			local img = Instance.new("ImageLabel")
			img.Size = UDim2.fromScale(1, 1)
			img.BackgroundTransparency = 1
			img.Image = imagen
			img.ImageColor3 = color
			img.ImageTransparency = alfa
			img.ScaleType = Enum.ScaleType.Fit
			img.Rotation = rot or 0
			img.Parent = sg

			imgs[#imgs + 1] = img
		end

		TweenService:Create(p, TweenInfo.new(dur, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Size = Vector3.new(s1, s1, 0.01),
			CFrame = CFrame.lookAt(pos1, pos1 + Vector3.yAxis, Vector3.xAxis),
		}):Play()

		for _, img in ipairs(imgs) do
			TweenService:Create(img, TweenInfo.new(dur + 0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
				{ ImageTransparency = 1 }):Play()
		end

		task.delay(dur + 0.2, function()
			pcall(function()
				p:Destroy()
			end)
		end)
	end

	function E.CentroSubida()
		local base = V4D.PosRaiz() or (rootPart and rootPart.Position)

		return base and (base + Vector3.new(0, 7, 0)) or nil
	end

	function E.OndasSubida()
		local capas = {
			{ y0 = 0, y1 = -2, s0 = 2, s1 = 25, dur = 0.15 },
			{ y0 = -1, y1 = -6, s0 = 4, s1 = 45, dur = 0.20 },
			{ y0 = -2, y1 = -12, s0 = 8, s1 = 70, dur = 0.25 },
			{ y0 = -3, y1 = -20, s0 = 12, s1 = 100, dur = 0.30 },
			{ y0 = -4, y1 = -30, s0 = 16, s1 = 140, dur = 0.35 },
		}
		local esc = 1.2 * ESCALA_ONDA_MEGA / 0.55

		for i, c in ipairs(capas) do
			task.delay((i - 1) * 0.03, function()
				local base = E.CentroSubida()

				if not base or not carpeta then return end

				E.DiscoPlano(base + Vector3.new(0, c.y0, 0), base + Vector3.new(0, c.y1, 0),
					c.s0, c.s1 * esc, c.dur, FLY_RING, COLOR_AFO_CLARO, 0.4, 0)
			end)
		end
	end

	function E.AuraSubida()
		local base = E.CentroSubida()

		if not base then return end

		local esc = ESCALA_ONDA_MEGA / 0.55

		E.DiscoPlano(base, base, 1, 200 * esc, 0.14, FLY_AIRSHOCK, COLOR_AIRE, 0.55, 0)

		task.delay(0.05, function()
			local b2 = E.CentroSubida()

			if not b2 or not carpeta then return end

			E.DiscoPlano(b2, b2, 1, 320 * esc, 0.22, FLY_AIRSHOCK, COLOR_AFO_CLARO, 0.5, 22)
		end)
	end

	function E.DestelloPantalla()
		local pg = player:FindFirstChildOfClass("PlayerGui")

		if not pg then return end

		local sg = Instance.new("ScreenGui")
		sg.Name = "AFO_MegaSubidaFlash"
		sg.ResetOnSpawn = false
		sg.IgnoreGuiInset = true
		sg.DisplayOrder = 950
		sg.Parent = pg

		local f = Instance.new("Frame")
		f.Size = UDim2.fromScale(1, 1)
		f.BackgroundColor3 = COLOR_AFO_CLARO
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.Parent = sg

		local op = math.clamp(0.14 * ALFA_MAX / 0.75, 0.02, 0.3)

		TweenService:Create(f, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundTransparency = 1 - op }):Play()

		task.delay(0.08, function()
			TweenService:Create(f, TweenInfo.new(0.35, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
				{ BackgroundTransparency = 1 }):Play()
		end)

		task.delay(0.6, function()
			pcall(function()
				sg:Destroy()
			end)
		end)
	end

	function E.RenderSubida(dt)
		local sb = E.subida

		if not sb.activo then return end

		if not (rootPart and rootPart.Parent) or not isFloating then
			sb.activo = false
			return
		end

		sb.acc = sb.acc + dt

		if sb.acc >= 0.1 then
			sb.acc = 0

			E.CrearEstela(Vector3.yAxis)
			E.CrearEstela(Vector3.yAxis)
		end
	end

	function FX.MegaSubidaInicio()
		if not Preparar() or not rootPart then return end

		local pos = V4D.PosRaiz() or rootPart.Position

		E.SonidoLocal(IDS_MEGA.sfx, 0.9, 1)
		E.OndasSubida()
		E.AuraSubida()
		E.OndaAire(pos, Vector3.yAxis, ESCALA_ONDA_MEGA / 0.55, 0.9)
		E.DestelloPantalla()

		E.subida.activo = true
		E.subida.acc = 0
	end

	function FX.MegaSubidaFin()
		E.subida.activo = false
	end

	function FX.Iniciar()
		Preparar()
	end

	function FX.Render(dt)
		if not carpeta then return end

		E.RenderEstela(dt)
		E.RenderSubida(dt)
		E.RenderAnillos(dt)
		RenderCarga(dt)
		RenderOnda(dt)
		RenderCono(dt)
		E.RenderViento(dt)
		RenderImpacto(dt)
	end

	function FX.Cargar(p)
		if not Preparar() then return end

		carga.objetivo = math.clamp(p, 0, 1)
	end

	function FX.Cancelar()
		carga.objetivo = 0
	end

	function FX.Liberar()
		if not Preparar() then return end

		Impulsar(1)
		E.SonidoLocal(IDS_SFX.elevar, 0.9, 1)

		local pies = PiesActuales()

		if pies then
			E.NuevoAnillo(pies + Vector3.new(0, 0.25, 0), Vector3.yAxis, 1.2, 6, 0.32, 0.3, 0, false, 1)
		end
	end

	function FX.RafagaAbajo(deltaV)
		if not Preparar() then return end

		local s = math.clamp((deltaV or DELTA_V_REF) / DELTA_V_REF, 0.35, 1.25)

		Impulsar(s)
		E.SonidoLocal(IDS_SFX.elevar, math.clamp(0.45 * s, 0.2, 0.7), 1.12)

		local pies = PiesActuales()

		if pies then
			E.NuevoAnillo(pies + Vector3.new(0, 0.25, 0), Vector3.yAxis, 1.0, 3.5 + 2.5 * s, 0.28, 0.26, 0, false, math.clamp(s, 0.5, 1))
		end
	end

	function FX.Impacto(pos, s)
		if not Preparar() or not pos then return end

		s = s or 1

		Aterrizar(pos, s)
		E.SonidoLocal(IDS_SFX.aterrizaje, math.clamp(0.3 + 0.45 * s, 0.2, 0.9), 1)
	end

	function FX.AnilloShigaraki(pos, dir, r0, r1, dur, grosor, retraso)
		if not Preparar() or not pos or not dir then return end

		E.NuevoAnillo(pos, dir, r0, r1, dur, grosor, retraso, false, 1)
	end

	function FX.Dash(dir, duracion, fuerza)
		if not Preparar() or not rootPart or not dir then return end

		fuerza = fuerza or 1

		local pos = V4D.PosRaiz() or rootPart.Position
		local esc = ESCALA_ONDA_MEGA / 0.55

		local dur = math.min(duracion or DURACION_DASH, 0.6)

		E.SonidoLocal(IDS_MEGA.sfx, 0.88 * fuerza, 1)

		E.Acumular(pos, dir, esc, fuerza)

		E.impulso.activo = true
		E.impulso.t0 = tick()
		E.impulso.dur = dur
		E.impulso.fin = tick() + dur + 0.12
		E.impulso.dir = dir
		E.impulso.centro = pos
		E.impulso.fuerza = fuerza
		E.impulso.accEstela = 0
		E.impulso.ondaPend = true
		E.impulso.ondaEn = tick() + 0.14
	end

	function FX.SetDirDash(dir)
		if dir then
			E.impulso.dir = dir
		end
	end

	function FX.CaidaMega(origen, suelo, altura)
		if not Preparar() or not origen then return end

		local dir = Vector3.new(0, -1, 0)
		local esc = 0.75 * ESCALA_ONDA_MEGA / 0.55

		E.SonidoLocal(IDS_MEGA.sfx, 0.45, 1)
		E.Acumular(origen, dir, esc, 0.8)
		E.LineasCaida(origen, suelo)

		task.delay(0.14, function()
			if not carpeta then return end

			pcall(function()
				E.OndaAire(origen, dir, esc, 0.75)

				parteDash.CFrame = CFrame.lookAt(origen, origen - dir, Vector3.xAxis)
				emisorHumoDash:Emit(6)
				emisorChispasDash:Emit(8)
			end)
		end)
	end

	function FX.FinDash(inmediato)
		E.impulso.activo = false
	end

	function FX.Destruir()
		E.impulso.activo = false
		E.subida.activo = false
		E.LimpiarViento()
		E.viento = { rayas = {}, fase = 0 }

		for _, e in ipairs(E.poolEstelas) do
			pcall(function()
				e.parte:Destroy()
			end)
		end

		E.poolEstelas = {}
		E.anillosElec = {}
		E.poolAnillos = {}

		if carpeta then
			carpeta:Destroy()
		end

		carpeta = nil
		anillosCono, anillosCarga = {}, {}
		carga.objetivo, carga.alfa = 0, 0
		onda.activa = false
		impacto.activo = false
		cono.activo = false
		cono.impacto = nil
	end
end

local function ObtenerSuspension()
	local api = ENV.AFO_SUSPENSION_API

	if type(api) == "table" then
		return api
	end

	return nil
end

local function EstaSuspendido()
	-- v16: tambien cuenta como "suspendido" mientras el juego controla/repara el personaje (GH.externo)
	if GH.externo then return true end

	local api = ObtenerSuspension()
	return api ~= nil and api.IsSuspended() == true
end

local function CancelarSuspension()
	local api = ObtenerSuspension()

	if api and api.IsSuspended() then
		api.Cancel()
	end
end

local function BuscarSueloDebajo()
	if not rootPart then return nil end

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = { character }
	rayParams.RespectCanCollide = true

	local origen = rootPart.Position + Vector3.new(0, 3, 0)

	return workspace:Raycast(
		origen,
		Vector3.new(0, -10000, 0),
		rayParams
	)
end

local function BuscarSueloDebajoDe(posicion, instanciasIgnoradas)
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	rayParams.FilterDescendantsInstances = instanciasIgnoradas
	rayParams.RespectCanCollide = true

	return workspace:Raycast(
		posicion + Vector3.new(0, 3, 0),
		Vector3.new(0, -10000, 0),
		rayParams
	)
end

local function BuscarObjetivoDebajo()
	if not rootPart then return nil end

	local objetivo = nil
	local menorDistancia = DISTANCIA_OBJETIVO_SLAM

	for _, otroJugador in ipairs(Players:GetPlayers()) do
		if otroJugador ~= player and otroJugador.Character then
			local enemigoRoot = otroJugador.Character:FindFirstChild("HumanoidRootPart")
			local enemigoHumanoid = otroJugador.Character:FindFirstChildOfClass("Humanoid")

			if enemigoRoot and enemigoHumanoid and enemigoHumanoid.Health > 0 then
				local diferenciaY = rootPart.Position.Y - enemigoRoot.Position.Y

				local distanciaXZ = (
					Vector3.new(rootPart.Position.X, 0, rootPart.Position.Z)
					- Vector3.new(enemigoRoot.Position.X, 0, enemigoRoot.Position.Z)
				).Magnitude

				if diferenciaY > 2
					and diferenciaY < 150
					and distanciaXZ < menorDistancia then

					objetivo = enemigoRoot
					menorDistancia = distanciaXZ
				end
			end
		end
	end

	return objetivo
end

-- =====================================================================
-- POSES DE VUELO  (sistema de animación de Fly.lua adaptado a Gravity Paradox)
--
--  * La activación (animVuelo / animReSalto / animDespertar) NO cambia.
--  * Cuando termina, se funde (crossfade) con las poses de Fly:
--      normal  -> estática + brazos al quedarse quieto, adelante / atrás /
--                 lateral (con pierna alternada) y subida con Space
--                 (espacio_prim -> espacio_sec a los 2 s)
--      turbo   -> Shift + moverse: turbo_pose + inclinación de 25°
--      mega    -> dash adelante / agarre: mega_pose + mega_base + 45°
--      dash    -> Q + S/A/D: animación sq / dq (x3 de velocidad)
--  * Sin la animación 313762630 (levitación / volado) y sin combo de golpes.
--  * Todas las transiciones son fundidos: pistas con fade y el RootJoint.C0
--    (altura / inclinación) se suaviza cada frame.
-- =====================================================================

local POSE_IDS = {
	estatica = "rbxassetid://97171309",
	brazos = "rbxassetid://159223413",
	mov_forward = "rbxassetid://46196309",
	mov_back = "rbxassetid://60882887",
	mov_brazos = "rbxassetid://233077885",
	lateral = "rbxassetid://204328711",
	espacio_prim = "rbxassetid://259440107",
	espacio_sec = "rbxassetid://94861246",
	turbo_pose = "rbxassetid://233322916",
	mega_pose = "rbxassetid://282574440",
	mega_base = "rbxassetid://180435571",
	sq_anim = "rbxassetid://82718659527221",
	dq_anim = "rbxassetid://93831708296422",
	bloqueo = "rbxassetid://107456513",
	-- v22: pose base de "volado" (la misma que Fly mantiene siempre activa bajo los dash sq/dq). Solo se usa durante el dash.
	levitacion = "rbxassetid://313762630",
}

local POSE_SOLAPE = 0.3
local POSE_TURBO_SOLO_MOVIENDO = true
local POSE_TURBO_SALIDA = 0.15
local POSE_UMBRAL_ENTRADA = 0.35
local POSE_DASH_VEL = 3.0

local POSE_N = {
	COMPENSACION_ALTURA = 1.5,
	PARADA_ESTATICA = 0.01,
	TIEMPO_QUIETO = 1.2,
	TIEMPO_TRANSICION = 0.15,
	INICIO_A = 0.40,
	INICIO_D = 0.85,
	PESO_LATERAL = 0.40,
	OSCILA_RIGHT = 0.25,
	OSCILA_LEFT = 0.50,
	OSCILA_VEL = 0.01,
	DEBOUNCE_TECLADO = 0.03,
	VEL_ATRAS_NORMAL = 0.14,
	VEL_ATRAS_RAPIDO = 0.24,
	LATERAL_LERP_VEL = 0.18,
	TRANSICION_FLUIDA = 0.15,
	ESPACIO_TIEMPO_CAMBIO = 2,
	ESPACIO_FADE_OUT = 0.15,
}

local POSE_T = {
	COMPENSACION_ALTURA = 2,
	INCLINACION_GRADOS = 25,
	FRAME_CONGELADO = 0.1,
	AMPLITUD_LEVITACION = 0.15,
	FRECUENCIA_LEVITACION = 1.5,
}

local POSE_M = {
	COMPENSACION_ALTURA = 2,
	INCLINACION_GRADOS = 45,
	AMPLITUD_LEVITACION = 0.2,
	FRECUENCIA_LEVITACION = 1.5,
}

local POSE_VEL_C0 = { normal = 10, turbo = 18, mega = 18, megaup = 18 }

local P = {
	t = {},
	cargado = false,
	activo = false,
	modo = nil,
	joint = nil,
	c0Orig = nil,
	signo = 1,
	animate = nil,

	actTrack = nil,
	actHasta = 0,
	actToken = 0,

	fadeVal = 0,
	fadeHasta = 0,

	retorno = false,
	retornoVel = 12,
	retornoHasta = 0,

	turboOn = false,
	turboSalida = nil,

	sigAplicada = nil,
	sigVista = nil,
	sigDesde = 0,
	resync = 0,
	quieto = 0,
	brazosOn = false,
	espacio = nil,

	atras = { activo = false, pos = 0, objetivo = 0, vel = 0.14 / 0.05, init = false, osc = 1, oscT = 0 },
	lat = { activo = false, pos = 0, objetivo = 0, init = false },
	pierna = { contA = 0, contD = 0, contS = 0, prefA = 0.50, prefD = 0.25, prefS = 0.50 },

	pausaDash = false,
	dashTrack = nil,
	dashInicio = 0,
	dashVisto = nil,
	conAjenas = nil,
	barrido = 0,
}

P.bloq = { activo = false, estado = "MOVING" }

local function PTrack(id, prioridad, looped)
	if not animator then return nil end

	local a = Instance.new("Animation")
	a.AnimationId = id

	local ok, t = pcall(function()
		return animator:LoadAnimation(a)
	end)

	pcall(function()
		a:Destroy()
	end)

	if not ok or not t then return nil end

	t.Priority = prioridad
	t.Looped = looped

	return t
end

-- v7: pistas que NO son de Gravity Paradox (animaciones del juego, emotes, combate...) se apagan mientras vuelas
local function PEsPropia(t)
	if t == animVuelo or t == animReSalto or t == animImpacto or t == animDespertar then
		return true
	end

	for _, x in pairs(P.t) do
		if x == t then return true end
	end

	return false
end

local function PApagarAjenas(fade)
	if not animator then return end

	local ok, pistas = pcall(function()
		return animator:GetPlayingAnimationTracks()
	end)

	if not (ok and pistas) then return end

	for _, t in ipairs(pistas) do
		if not PEsPropia(t) then
			pcall(function()
				t:Stop(fade or 0.1)
			end)
		end
	end
end

local function PJugar(t, fade, peso, vel)
	if t and not t.IsPlaying then
		pcall(function()
			t:Play(fade or POSE_N.TRANSICION_FLUIDA, peso or 1, vel or 1)
		end)
	end
end

local function PParar(t, fade)
	if t and t.IsPlaying then
		pcall(function()
			t:Stop(fade or POSE_N.TRANSICION_FLUIDA)
		end)
	end
end

local function PFade(base)
	if tick() < P.fadeHasta then
		return math.max(base, P.fadeVal)
	end

	return base
end

local function PMarcarFundido(f)
	P.fadeVal = f
	P.fadeHasta = tick() + f
end

local function PPararNormal(f)
	local T = P.t

	for _, k in ipairs({ "est", "bra", "mf", "mb", "mbr", "lat", "ep", "es" }) do
		PParar(T[k], f)
	end

	P.atras.activo = false
	P.atras.init = false
	P.lat.activo = false
	P.lat.init = false
	P.espacio = nil
	P.brazosOn = false
	P.quieto = 0
	P.sigAplicada = nil
	P.sigVista = nil
end

local function PQuitarAtras(f)
	local at = P.atras

	if not at.activo then return end

	at.activo = false
	at.init = false

	PParar(P.t.mb, f)
	PParar(P.t.mbr, f)
end

local function PQuitarLateral(f)
	local lt = P.lat

	if not lt.activo then return end

	lt.activo = false
	lt.init = false

	PParar(P.t.lat, f)
end

local function PAtras(destino, rapido)
	local T = P.t
	local at = P.atras

	if not T.mb then return end

	at.objetivo = destino
	at.vel = (rapido and POSE_N.VEL_ATRAS_RAPIDO or POSE_N.VEL_ATRAS_NORMAL) / 0.05

	if at.activo then return end

	at.activo = true
	at.init = false

	local f = PFade(POSE_N.TRANSICION_FLUIDA)

	PJugar(T.mb, f, 1, 0)
	PJugar(T.mbr, f, 1, 1)
end

local function PLateral(inicio)
	local T = P.t
	local lt = P.lat

	if not T.lat then return end

	lt.objetivo = inicio

	if lt.activo then return end

	lt.activo = true
	lt.init = false
	lt.pos = inicio

	PJugar(T.lat, PFade(POSE_N.TRANSICION_FLUIDA), POSE_N.PESO_LATERAL, 0)
end

local function PPiernaAtras(ka, kd)
	local pc, C = P.pierna, POSE_N

	if ka then
		pc.contA += 1

		if pc.contA >= 5 then
			pc.prefA = (pc.prefA == C.OSCILA_LEFT) and C.OSCILA_RIGHT or C.OSCILA_LEFT
			pc.contA = 0
		end

		return pc.prefA
	elseif kd then
		pc.contD += 1

		if pc.contD >= 5 then
			pc.prefD = (pc.prefD == C.OSCILA_RIGHT) and C.OSCILA_LEFT or C.OSCILA_RIGHT
			pc.contD = 0
		end

		return pc.prefD
	end

	pc.contS += 1

	if pc.contS >= 5 then
		pc.prefS = (pc.prefS == C.OSCILA_LEFT) and C.OSCILA_RIGHT or C.OSCILA_LEFT
		pc.contS = 0
	end

	return pc.prefS
end

local function PEstadoMovimiento(w, s, a, d)
	if w and a and d then return "W_SOLO" end
	if s and a and d then return "S_SOLO" end
	if a and d and not w and not s then return "NEUTRAL" end
	if w and a and not d then return "W_A" end
	if w and d and not a then return "W_D" end
	if s and a and not d then return "S_A" end
	if s and d and not a then return "S_D" end
	if w and not s and not a and not d then return "W_SOLO" end
	if s and not w and not a and not d then return "S_SOLO" end
	if a and not d and not w and not s then return "A_SOLO" end
	if d and not a and not w and not s then return "D_SOLO" end

	return "NEUTRAL"
end

local function PAplicarMovimiento(kw, ks, ka, kd)
	local T, C = P.t, POSE_N
	local estado = PEstadoMovimiento(kw, ks, ka, kd)
	local f = PFade(C.TRANSICION_FLUIDA)

	local function relanzarAtras()
		local diagonal = (ks and ka and not kw and not kd) or (ks and kd and not kw and not ka)

		PAtras(PPiernaAtras(ka, kd), diagonal)
	end

	if estado == "W_SOLO" then
		PQuitarAtras(f)
		PQuitarLateral(f)
		PJugar(T.mf, f)
	elseif estado == "S_SOLO" then
		PQuitarLateral(f)
		PParar(T.mf, f)
		relanzarAtras()
	elseif estado == "W_A" or estado == "A_SOLO" then
		PQuitarAtras(f)
		PJugar(T.mf, f)
		PLateral(C.INICIO_A)
	elseif estado == "W_D" or estado == "D_SOLO" then
		PQuitarAtras(f)
		PJugar(T.mf, f)
		PLateral(C.INICIO_D)
	elseif estado == "S_A" then
		PParar(T.mf, f)
		relanzarAtras()
		PLateral(C.INICIO_A)
	elseif estado == "S_D" then
		PParar(T.mf, f)
		relanzarAtras()
		PLateral(C.INICIO_D)
	else
		PQuitarAtras(f)
		PQuitarLateral(f)
		PParar(T.mf, f)
		PParar(T.mbr, f)
	end
end

local function PScrub(dt)
	local T = P.t
	local at, lt = P.atras, P.lat

	if at.activo and T.mb and T.mb.IsPlaying and T.mb.Length > 0 then
		if not at.init then
			at.init = true
			at.pos = at.objetivo
			at.osc = 1
			at.oscT = 0
		end

		if T.mb.Speed ~= 0 then
			pcall(function()
				T.mb:AdjustSpeed(0)
			end)
		end

		local delta = at.objetivo - at.pos
		local paso = at.vel * dt

		if math.abs(delta) <= paso then
			at.pos = at.objetivo
		else
			at.pos += (delta > 0) and paso or -paso
		end

		at.oscT += dt

		if at.oscT >= 0.8 then
			at.osc = -at.osc
			at.oscT = 0
		end

		local off = at.osc * POSE_N.OSCILA_VEL * at.oscT / 0.8 * 0.04

		pcall(function()
			T.mb.TimePosition = T.mb.Length * math.clamp(at.pos + off, 0, 1)
		end)
	end

	if lt.activo and T.lat and T.lat.IsPlaying and T.lat.Length > 0 then
		if not lt.init then
			lt.init = true
			lt.pos = lt.objetivo
			lt.escrita = nil -- la pista se relanzo: hay que escribir la posicion de nuevo
		end

		if T.lat.Speed ~= 0 then
			pcall(function()
				T.lat:AdjustSpeed(0)
			end)
		end

		local delta = lt.objetivo - lt.pos
		local paso = (POSE_N.LATERAL_LERP_VEL / 0.05) * dt

		if math.abs(delta) <= paso then
			lt.pos = lt.objetivo
		else
			lt.pos += (delta > 0) and paso or -paso
		end

		if lt.escrita ~= lt.pos then
			lt.escrita = lt.pos

			pcall(function()
				T.lat.TimePosition = T.lat.Length * math.clamp(lt.pos, 0, 1)
			end)
		end
	end
end

local function PEspacioPaso(subiendo)
	local T, C = P.t, POSE_N
	local ahora = tick()

	if subiendo then
		if not P.espacio then
			P.espacio = { t0 = ahora, sec = false, posPend = false }

			PParar(T.mf, C.TRANSICION_FLUIDA)
			PParar(T.bra, 0.08)
			PQuitarAtras(C.TRANSICION_FLUIDA)
			PQuitarLateral(C.TRANSICION_FLUIDA)

			P.brazosOn = false
			P.quieto = 0

			PJugar(T.ep, PFade(C.TRANSICION_FLUIDA), 1, 1)
		elseif not P.espacio.sec and ahora - P.espacio.t0 >= C.ESPACIO_TIEMPO_CAMBIO then
			P.espacio.sec = true
			PParar(T.ep, C.ESPACIO_FADE_OUT)

			if T.es then
				PJugar(T.es, C.TRANSICION_FLUIDA, 1, 0)
				P.espacio.posPend = true
			end
		end

		local es = P.espacio

		if es and es.sec and T.es and T.es.IsPlaying then
			if T.es.Speed ~= 0 then
				pcall(function()
					T.es:AdjustSpeed(0)
				end)
			end

			if es.posPend and T.es.Length > 0 then
				es.posPend = false

				pcall(function()
					T.es.TimePosition = T.es.Length * 0.5
				end)
			end
		end
	elseif P.espacio then
		PParar(T.ep, C.ESPACIO_FADE_OUT)
		PParar(T.es, C.ESPACIO_FADE_OUT)

		P.espacio = nil
		P.sigAplicada = nil
	end
end

local function PNormalPaso(dt, kw, ks, ka, kd, subiendo, mueve)
	local T, C = P.t, POSE_N
	local ahora = tick()

	if T.est then
		if not T.est.IsPlaying then
			PJugar(T.est, PFade(C.TRANSICION_FLUIDA), 1, 1)
		elseif T.est.Speed ~= 0 and T.est.Length > 0 and T.est.TimePosition >= T.est.Length * C.PARADA_ESTATICA then
			pcall(function()
				T.est:AdjustSpeed(0)
			end)
		end
	end

	PEspacioPaso(subiendo)

	if not P.espacio then
		local sig = (kw and 1 or 0) + (ks and 2 or 0) + (ka and 4 or 0) + (kd and 8 or 0)

		if sig ~= P.sigAplicada then
			if sig ~= P.sigVista then
				P.sigVista = sig
				P.sigDesde = ahora
			end

			if P.sigAplicada == nil or ahora - P.sigDesde >= C.DEBOUNCE_TECLADO then
				P.sigAplicada = sig
				P.sigVista = nil
				P.resync = 0

				PAplicarMovimiento(kw, ks, ka, kd)
			end
		else
			P.sigVista = nil
			P.resync += dt

			if P.resync >= 0.25 then
				P.resync = 0

				local reproduciendo = (T.mf and T.mf.IsPlaying)
					or (T.mb and T.mb.IsPlaying)
					or (T.lat and T.lat.IsPlaying)

				if (sig ~= 0) ~= (reproduciendo and true or false) then
					PAplicarMovimiento(kw, ks, ka, kd)
				end
			end
		end
	end

	if not mueve and not subiendo then
		P.quieto += dt

		if P.quieto >= C.TIEMPO_QUIETO and not P.brazosOn then
			P.brazosOn = true
			PJugar(T.bra, PFade(C.TIEMPO_TRANSICION), 1, 1)
		end
	else
		P.quieto = 0

		if P.brazosOn then
			P.brazosOn = false
			PParar(T.bra, subiendo and 0.05 or C.TIEMPO_TRANSICION)
		end
	end

	PScrub(dt)
end

local function PTurboPaso()
	local tp = P.t.tp

	if not tp then return end

	if tp.IsPlaying then
		pcall(function()
			tp:AdjustSpeed(0)
			tp.TimePosition = POSE_T.FRAME_CONGELADO
		end)
	else
		PJugar(tp, 0.18, 1, 0)
	end
end

local function PMegaPaso()
	local T = P.t

	if T.mp and not T.mp.IsPlaying then
		PJugar(T.mp, 0.2, 1, 0.1)
	end

	if T.mbase and not T.mbase.IsPlaying then
		PJugar(T.mbase, 0.2, 1, 0.1)
	end
end

local function PMegaSubidaPaso()
	local es = P.t.es

	if not es then return end

	if not es.IsPlaying then
		PJugar(es, 0.15, 1, 0)

		P.esPend = true

		return
	end

	if es.Speed ~= 0 then
		pcall(function()
			es:AdjustSpeed(0)
		end)
	end

	if P.esPend and es.Length > 0 then
		P.esPend = false

		pcall(function()
			es.TimePosition = es.Length * 0.5
		end)
	end
end

local function PCambiarModo(nuevo)
	local viejo = P.modo
	local T = P.t

	P.modo = nuevo

	PParar(T.lev, 0.2)

	if nuevo == "normal" then
		PParar(T.tp, 0.3)
		PParar(T.mp, 0.3)
		PParar(T.mbase, 0.3)

		if viejo == "megaup" then
			PParar(T.es, 0.25)

			P.esPend = false
		end

		P.sigAplicada = nil
		P.sigVista = nil
		P.quieto = 0

		if viejo ~= nil then
			PMarcarFundido(0.25)
		end
	elseif nuevo == "megaup" then
		PPararNormal(PFade(0.12))
		PParar(T.tp, 0.2)
		PParar(T.mp, 0.2)
		PParar(T.mbase, 0.2)

		if T.es then
			pcall(function()
				T.es.Priority = Enum.AnimationPriority.Action4
				T.es.Looped = false

				if T.es.IsPlaying then
					T.es:Stop(0)
				end

				T.es:Play(PFade(0.12), 1, 0)
			end)

			P.esPend = true
		end
	elseif nuevo == "turbo" then
		PPararNormal(PFade(0.18))
		PParar(T.mp, 0.2)
		PParar(T.mbase, 0.2)
		PJugar(T.tp, PFade(0.18), 1, 0)
	else
		PPararNormal(PFade(0.18))
		PParar(T.tp, 0.2)
		PJugar(T.mp, PFade(0.2), 1, 0.1)
		PJugar(T.mbase, PFade(0.2), 1, 0.1)
	end
end

local function PC0Paso(dt, modo)
	local rj, o = P.joint, P.c0Orig

	if not rj or not o or not rj.Parent then return end

	local obj

	if modo == "turbo" then
		local y = POSE_T.COMPENSACION_ALTURA + math.sin(tick() * POSE_T.FRECUENCIA_LEVITACION) * POSE_T.AMPLITUD_LEVITACION

		obj = o * CFrame.new(0, y, 0) * CFrame.Angles(math.rad(POSE_T.INCLINACION_GRADOS * P.signo), 0, 0)
	elseif modo == "mega" then
		local y = POSE_M.COMPENSACION_ALTURA + math.sin(tick() * POSE_M.FRECUENCIA_LEVITACION) * POSE_M.AMPLITUD_LEVITACION

		obj = o * CFrame.new(0, y, 0) * CFrame.Angles(math.rad(POSE_M.INCLINACION_GRADOS * P.signo), 0, 0)
	elseif modo == "megaup" then
		-- v11: mega turbo hacia arriba (como Fly): brazos arriba (espacio_sec congelada) y cuerpo recto, levitando
		local y = POSE_M.COMPENSACION_ALTURA + math.sin(tick() * POSE_M.FRECUENCIA_LEVITACION) * (POSE_M.AMPLITUD_LEVITACION * 0.5)

		obj = o * CFrame.new(0, y, 0)
	else
		obj = o + Vector3.new(0, POSE_N.COMPENSACION_ALTURA, 0)
	end

	local k = 1 - math.exp(-(POSE_VEL_C0[modo] or 10) * dt)

	local actual = rj.C0
	local nuevo = actual:Lerp(obj, k)

	-- v16: no se reescribe el joint cada frame cuando ya convergio (escribir C0 fuerza recalcular el rig)
	if (nuevo.Position - actual.Position).Magnitude > 1e-4 or nuevo.LookVector:Dot(actual.LookVector) < 0.999999 then
		rj.C0 = nuevo
	end
end

function Pose.BuscarJoint()
	if P.joint and P.joint.Parent then return end
	if not (character and rootPart) then return end

	local rj = rootPart:FindFirstChild("RootJoint")
	local signo = 1

	if not (rj and rj:IsA("Motor6D")) then
		local lt = character:FindFirstChild("LowerTorso")

		rj = lt and lt:FindFirstChild("Root")
		signo = -1
	end

	if rj and rj:IsA("Motor6D") then
		P.joint = rj

		-- El C0 original se guarda FUERA de esta instancia: si el script se recarga con la pose de vuelo puesta,
		-- leer rj.C0 daria el valor ya elevado y el personaje quedaria flotando para siempre
		local guardado = ENV.AFO_GP_C0_ORIGINAL

		if not guardado or guardado.joint ~= rj then
			guardado = { joint = rj, c0 = rj.C0 }
			ENV.AFO_GP_C0_ORIGINAL = guardado
		end

		P.c0Orig = guardado.c0
		P.signo = signo
	end
end

function Pose.Cargar()
	Pose.Destruir()

	if not (animator and rootPart and character) then return end

	local A2 = Enum.AnimationPriority.Action2
	local A3 = Enum.AnimationPriority.Action3
	local A4 = Enum.AnimationPriority.Action4
	local T = P.t

	T.est = PTrack(POSE_IDS.estatica, A2, true)
	T.bra = PTrack(POSE_IDS.brazos, A3, true)
	T.mf = PTrack(POSE_IDS.mov_forward, A3, true)
	T.mb = PTrack(POSE_IDS.mov_back, A3, true)
	T.mbr = PTrack(POSE_IDS.mov_brazos, A3, true)
	T.lat = PTrack(POSE_IDS.lateral, A3, false)
	T.ep = PTrack(POSE_IDS.espacio_prim, A3, true)
	T.es = PTrack(POSE_IDS.espacio_sec, A3, false)
	T.tp = PTrack(POSE_IDS.turbo_pose, A4, true)
	T.mp = PTrack(POSE_IDS.mega_pose, A4, true)
	T.mbase = PTrack(POSE_IDS.mega_base, A3, true)
	T.sq = PTrack(POSE_IDS.sq_anim, A4, false)
	T.dq = PTrack(POSE_IDS.dq_anim, A4, false)
	T.bl = PTrack(POSE_IDS.bloqueo, A4, true)
	T.lev = PTrack(POSE_IDS.levitacion, A4, true)

	if T.bl then
		pcall(function()
			T.bl:Play(0, 0, 0)
		end)
	end

	Pose.BuscarJoint()

	P.cargado = true
end

function Pose.Destruir()
	if P.conAjenas then
		P.conAjenas:Disconnect()
		P.conAjenas = nil
	end

	for _, t in pairs(P.t) do
		pcall(function()
			t:Stop(0)
			t:Destroy()
		end)
	end

	P.t = {}

	if P.joint and P.c0Orig and P.joint.Parent then
		pcall(function()
			P.joint.C0 = P.c0Orig
		end)
	end

	if P.animate and P.animate.Parent then
		pcall(function()
			P.animate.Disabled = false
		end)
	end

	P.animate = nil
	P.joint = nil
	P.c0Orig = nil
	P.cargado = false
	P.activo = false
	P.bloq.activo = false
	P.modo = nil
	P.retorno = false
	P.actTrack = nil
	P.actToken += 1
	P.turboOn = false
	P.turboSalida = nil
	P.pausaDash = false
	P.dashTrack = nil
	P.dashVisto = nil
	P.espacio = nil
	P.brazosOn = false
	P.quieto = 0
	P.sigAplicada = nil
	P.sigVista = nil
	P.atras.activo = false
	P.atras.init = false
	P.lat.activo = false
	P.lat.init = false
end

function Pose.Entrar()
	if not P.cargado then return end

	Pose.BuscarJoint()

	P.activo = true
	P.bloq.activo = false
	P.modo = nil
	P.retorno = false
	P.turboOn = false
	P.turboSalida = nil
	P.pausaDash = false
	P.dashTrack = nil
	P.dashVisto = nil
	P.sigAplicada = nil
	P.sigVista = nil
	P.resync = 0
	P.quieto = 0
	P.brazosOn = false
	P.espacio = nil
	P.atras.activo = false
	P.atras.init = false
	P.lat.activo = false
	P.lat.init = false

	local an = character and character:FindFirstChild("Animate")

	if an and not P.animate then
		local ok, apagado = pcall(function()
			return an.Disabled
		end)

		if ok and apagado == false then
			P.animate = an

			pcall(function()
				an.Disabled = true
			end)
		end
	end

	if animator then
		PApagarAjenas(GH.FADE_AJENAS)

		if P.conAjenas then
			P.conAjenas:Disconnect()
			P.conAjenas = nil
		end

		P.conAjenas = animator.AnimationPlayed:Connect(function(t)
			if P.activo and not PEsPropia(t) then
				pcall(function()
					t:Stop(0.1)
				end)
			end
		end)
	end

	-- v10: las poses de vuelo entran con fundido (sin salto desde la animacion de suelo / caida)
	PMarcarFundido(GH.FADE_ENTRADA)
end

function Pose.Apagar(fade)
	fade = fade or 0.2

	if P.conAjenas then
		P.conAjenas:Disconnect()
		P.conAjenas = nil
	end

	for _, t in pairs(P.t) do
		PParar(t, fade)
	end

	P.activo = false
	P.bloq.activo = false
	P.modo = nil
	P.actTrack = nil
	P.actToken += 1
	P.turboOn = false
	P.turboSalida = nil
	P.pausaDash = false
	P.dashTrack = nil
	P.espacio = nil
	P.brazosOn = false
	P.quieto = 0
	P.sigAplicada = nil
	P.sigVista = nil
	P.atras.activo = false
	P.atras.init = false
	P.lat.activo = false
	P.lat.init = false

	if P.animate then
		if P.animate.Parent then
			pcall(function()
				P.animate.Disabled = false
			end)
		end

		P.animate = nil
	end

	if P.joint and P.c0Orig and P.joint.Parent then
		if fade <= 0 then
			pcall(function()
				P.joint.C0 = P.c0Orig
			end)

			P.retorno = false
		else
			P.retorno = true
			P.retornoVel = 3 / math.max(fade, 0.05)
			P.retornoHasta = tick() + math.max(fade * 2, 0.4)
		end
	end
end

function Pose.PasoRetorno(dt)
	if not P.retorno then return end

	local rj, o = P.joint, P.c0Orig

	if not rj or not o or not rj.Parent then
		P.retorno = false

		return
	end

	local nuevo = rj.C0:Lerp(o, 1 - math.exp(-P.retornoVel * math.clamp(dt, 1 / 240, 0.1)))

	pcall(function()
		rj.C0 = nuevo
	end)

	local cerca = (nuevo.Position - o.Position).Magnitude < 0.01
		and nuevo.UpVector:Dot(o.UpVector) > 0.9999
		and nuevo.LookVector:Dot(o.LookVector) > 0.9999

	if cerca or tick() > P.retornoHasta then
		pcall(function()
			rj.C0 = o
		end)

		P.retorno = false
	end
end

function Pose.Activacion(track, duracion)
	P.actTrack = track
	P.actHasta = tick() + duracion
	P.actToken += 1

	local token = P.actToken

	task.delay(duracion + 0.6, function()
		if P.actToken ~= token then return end

		P.actTrack = nil

		if track.IsPlaying then
			pcall(function()
				track:Stop(0.3)
			end)
		end
	end)
end

function Pose.DashAnim(tipo)
	Pose.DetenerBloqueo(0.05)

	local T = P.t
	local t = (tipo == "der") and T.dq or T.sq

	if not t then return end

	if P.dashTrack and P.dashTrack ~= t then
		PParar(P.dashTrack, GH.FADE_DASH)
	end

	if t.IsPlaying then
		pcall(function()
			t:Stop(0)
		end)
	end

	PPararNormal(GH.FADE_DASH)
	PParar(T.tp, GH.FADE_DASH)

	-- v22: igual que Fly (playDashAnim deja la levitacion sonando): las pistas sq/dq no cubren todo el cuerpo, y sin una
	-- pose base debajo el resto del cuerpo se quedaba rigido durante el dash
	if T.lev then
		pcall(function()
			if not T.lev.IsPlaying then
				T.lev:Play(GH.FADE_DASH, 1, 0.8)
			else
				T.lev:AdjustSpeed(0.8)
			end
		end)
	end

	P.dashTrack = t
	P.dashInicio = tick()
	P.pausaDash = true

	pcall(function()
		t:Play(GH.FADE_DASH, 1, POSE_DASH_VEL)
	end)

	GH.SuavizarFinal(t, GH.FADE_FIN_ANIM)
end

-- v20: BLOQUEO (F). Solo en el modo normal de vuelo (no durante dash, agarre, mega subida, aplastar ni activacion).
function Pose.PuedeBloquear()
	return GH.BLOQ.ACTIVO and P.cargado and P.activo and P.modo == "normal"
		and not P.pausaDash and not P.actTrack and not GH.megaUp.activo
		and not mega.activo and mega.agarre == nil and not isSlamming and not EstaSuspendido()
end

function Pose.IniciarBloqueo()
	local b, t = P.bloq, P.t.bl

	if b.activo or not t or not Pose.PuedeBloquear() then return end

	-- como Fly (stopArmAnimation): los brazos de reposo se apagan y no vuelven mientras bloqueas
	PParar(P.t.bra, POSE_N.TIEMPO_TRANSICION)
	P.brazosOn = false
	P.quieto = 0

	b.activo = true
	b.estado = "MOVING"

	local largo = t.Length > 0 and t.Length or 1

	pcall(function()
		t:Play(0, 1, GH.BLOQ.VEL_RAPIDO)
	end)

	pcall(function()
		t.TimePosition = largo * GH.BLOQ.INICIO_PERC
	end)
end

function Pose.DetenerBloqueo(fade)
	local b = P.bloq

	if not b.activo then return end

	b.activo = false

	-- al volver al movimiento normal se reevalua la pose de teclas desde cero
	P.sigAplicada = nil
	P.sigVista = nil
	P.quieto = 0

	local t = P.t.bl

	if t then
		pcall(function()
			t:Stop(fade or 0)
		end)
	end
end

function Pose.PasoBloqueo()
	local b, t = P.bloq, P.t.bl

	if not b.activo then return end

	-- F soltada sin que llegara InputEnded (ventana sin foco, etc.) o pista detenida por otro sistema
	if not t or not t.IsPlaying or not UserInputService:IsKeyDown(GH.TECLA_BLOQUEO) then
		Pose.DetenerBloqueo(0)

		return
	end

	local largo = t.Length > 0 and t.Length or 1
	local B = GH.BLOQ

	if b.estado == "MOVING" then
		if t.TimePosition >= largo * B.RESPIRO_PERC then
			b.estado = "BREATHING"

			pcall(function()
				t:AdjustSpeed(B.VEL_LENTO)
			end)
		end
	else
		pcall(function()
			t.TimePosition = largo * (B.OSCILA_MIN + B.OSCILA_RANGE * math.sin(os.clock() * 2))
		end)
	end
end

function Pose.Actualizar(dt)
	local vivo = P.cargado and _isActive and isFloating and not isSlamming
		and humanoid ~= nil and humanoid.Parent ~= nil and humanoid.Health > 0
		and rootPart ~= nil and rootPart.Parent ~= nil

	if not vivo or EstaSuspendido() then
		if P.activo then
			Pose.Apagar(0.2)
		end

		Pose.PasoRetorno(dt)

		return
	end

	if not P.activo then
		Pose.Entrar()
	end

	dt = math.clamp(dt, 1 / 240, 0.1)

	P.barrido += dt

	if P.barrido >= 0.2 then
		P.barrido = 0
		PApagarAjenas(0.1)
	end

	local ahora = tick()
	local enDash = mega.activo or mega.agarre ~= nil

	if P.actTrack then
		if ahora < P.actHasta and not enDash then
			return
		end

		local act = P.actTrack
		local f = (ahora < P.actHasta) and 0.15 or POSE_SOLAPE

		P.actTrack = nil
		P.actToken += 1

		pcall(function()
			act:Stop(f)
		end)

		PMarcarFundido(f)
	end

	local escribiendo = UserInputService:GetFocusedTextBox() ~= nil
	local cam = workspace.CurrentCamera
	local md = humanoid.MoveDirection
	local conInput = md.Magnitude > 0.05
	local kw, ks, ka, kd = false, false, false, false

	if conInput and cam then
		local r = cam.CFrame.RightVector
		local derecha = Vector3.new(r.X, 0, r.Z)

		if derecha.Magnitude > 0.01 then
			derecha = derecha.Unit

			local adelante = Vector3.yAxis:Cross(derecha)
			local f = md:Dot(adelante)
			local s = md:Dot(derecha)

			kw = f > POSE_UMBRAL_ENTRADA
			ks = f < -POSE_UMBRAL_ENTRADA
			kd = s > POSE_UMBRAL_ENTRADA
			ka = s < -POSE_UMBRAL_ENTRADA
		end
	end

	local subiendo = not escribiendo and isHoldingSpace
	local bajando = not escribiendo
		and (UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl))
	local mueve = conInput or subiendo or bajando

	if GH.camLibre and not escribiendo then
		kw = UserInputService:IsKeyDown(Enum.KeyCode.W)
		ks = UserInputService:IsKeyDown(Enum.KeyCode.S)
		ka = UserInputService:IsKeyDown(Enum.KeyCode.A)
		kd = UserInputService:IsKeyDown(Enum.KeyCode.D)
	end

	
	local shift = false -- v12: mecanica de Shift eliminada

	-- v16: dash lateral = la pose lateral normal (izq/der) mantenida mientras dura el dash. Se fuerzan las teclas de la pose
	-- (solo A o solo D) y el resto del sistema de poses actua como si las mantuvieras. Un dash delantero (modo mega) o
	-- trasero (DashAnim) la interrumpe solo, porque cambian el modo / detienen las pistas normales.
	if mega.activo and mega.agarre == nil and ahora < dash.fin and (dash.tipo == "izq" or dash.tipo == "der") then
		kw, ks = false, false
		ka = dash.tipo == "izq"
		kd = dash.tipo == "der"
		mueve = true
	end

	if shift and (mueve or not POSE_TURBO_SOLO_MOVIENDO) then
		P.turboOn = true
		P.turboSalida = nil
	elseif P.turboOn then
		P.turboSalida = P.turboSalida or ahora

		if ahora - P.turboSalida > POSE_TURBO_SALIDA then
			P.turboOn = false
			P.turboSalida = nil
		end
	end

	local poseMega = mega.agarre ~= nil or (mega.activo and dash.tipo == "adelante")
	local dashLateral = mega.activo and mega.agarre == nil and dash.tipo == "atras"
	local poseSubida = GH.megaUp.activo
	local modo = poseMega and "mega" or (poseSubida and "megaup" or (P.turboOn and "turbo" or "normal"))

	if P.bloq.activo and (modo ~= "normal" or mega.activo or mega.agarre ~= nil or P.pausaDash) then
		Pose.DetenerBloqueo(0.1)
	end

	if modo ~= P.modo then
		PCambiarModo(modo)
	end

	if dashLateral and P.dashVisto ~= dash.t0 then
		P.dashVisto = dash.t0

		Pose.DashAnim(dash.tipo)
	end

	if P.pausaDash then
		local t0 = ahora - P.dashInicio
		local fin = (P.dashTrack == nil) or (t0 > 0.15 and not P.dashTrack.IsPlaying) or t0 > 3

		if fin then
			P.pausaDash = false
			P.dashTrack = nil
			P.sigAplicada = nil

			PParar(P.t.lev, 0.2)

			PMarcarFundido(0.15)
		end
	end

	if not P.pausaDash then
		if modo == "normal" then
			if P.bloq.activo then
				-- bloqueando: la pista de bloqueo manda (como Fly, que no reevalua el movimiento mientras bloqueas)
				Pose.PasoBloqueo()
				PScrub(dt)
			else
				PNormalPaso(dt, kw, ks, ka, kd, subiendo, mueve)
			end
		elseif modo == "turbo" then
			PTurboPaso()
		elseif modo == "megaup" then
			PMegaSubidaPaso()
		else
			PMegaPaso()
		end
	end

	PC0Paso(dt, modo)
end

local ID_CAIDA_BASE = "rbxassetid://287325678"
local ID_CAIDA_OVERLAY = "rbxassetid://70439247"
local ID_AIRE_ONDA = "rbxassetid://112096280571499"
local ID_PARTICULA = "rbxassetid://106822944701902"
local ID_ONDA_CIRCULO = "rbxassetid://5457833933"
local ID_SFX_ATERRIZAJE = "rbxassetid://135226467234227"
local ID_SFX_ATERRIZAJE_CRISTAL = "rbxassetid://132535085898211"

local seguimiento = { enAire = false, pico = 0, ultimo = 0, habilidad = false }
local tokenAterrizaje = 0

local function MarcarAterrizaje()
	seguimiento.ultimo = tick()
	seguimiento.enAire = false
	seguimiento.habilidad = false

	if rootPart then
		seguimiento.pico = rootPart.Position.Y
	end
end

local function Finito(v)
	return v.X == v.X and v.Y == v.Y and v.Z == v.Z
		and math.abs(v.X) < 1e9 and math.abs(v.Y) < 1e9 and math.abs(v.Z) < 1e9
end

local sacudidaConn, sacudidaBase, sacudidaAplicada

local function CfIgual(a, b)
	return (a.Position - b.Position).Magnitude < 1e-3
		and a.LookVector:Dot(b.LookVector) > 0.99999
		and a.UpVector:Dot(b.UpVector) > 0.99999
end

local function DetenerSacudida()
	if sacudidaConn then
		pcall(function()
			sacudidaConn:Disconnect()
		end)
		sacudidaConn = nil
	end

	local cam = workspace.CurrentCamera

	if cam and sacudidaBase and sacudidaAplicada
		and Finito(sacudidaBase.Position) and Finito(sacudidaBase.LookVector) then

		local ok, igual = pcall(function()
			return CfIgual(cam.CFrame, sacudidaAplicada)
		end)

		if ok and igual then
			pcall(function()
				cam.CFrame = sacudidaBase
			end)
		end
	end

	sacudidaBase = nil
	sacudidaAplicada = nil
end

local function SacudirCamara(intensidad, duracion)
	DetenerSacudida()

	if not workspace.CurrentCamera then return end
	if not intensidad or intensidad ~= intensidad or intensidad <= 0 then return end
	if not duracion or duracion ~= duracion or duracion <= 0 then return end

	local inicio = tick()

	sacudidaConn = RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera

		if not cam then
			DetenerSacudida()
			return
		end

		local t = tick() - inicio

		if t >= duracion then
			DetenerSacudida()
			return
		end

		local base = cam.CFrame

		if sacudidaBase and sacudidaAplicada and CfIgual(base, sacudidaAplicada) then
			base = sacudidaBase
		end

		if not Finito(base.Position) or not Finito(base.LookVector) or not Finito(base.UpVector) then
			DetenerSacudida()
			return
		end

		local decaimiento = 1 - (t / duracion)
		local t2 = t * math.pi
		local ax = math.sin(t2 * 30) * intensidad * decaimiento
		local ay = math.sin(t2 * 25) * intensidad * decaimiento * 0.8
		local az = math.sin(t2 * 35) * intensidad * decaimiento * 0.6
		local aplicada = base * CFrame.Angles(math.rad(ax), math.rad(ay), math.rad(az))

		if not Finito(aplicada.Position) or not Finito(aplicada.LookVector) then
			DetenerSacudida()
			return
		end

		sacudidaBase = base
		sacudidaAplicada = aplicada

		pcall(function()
			cam.CFrame = aplicada
		end)
	end)
end

local function MedirAltura(raiz, char)
	if not raiz then return nil end

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { char }
	rp.IgnoreWater = true
	pcall(function()
		rp.RespectCanCollide = true
	end)

	local origen = raiz.Position
	local res = workspace:Raycast(origen, Vector3.new(0, -5000, 0), rp)

	if not res then return nil end

	return math.max(0, origen.Y - res.Position.Y)
end

local DESFASES_SUELO = {
	Vector3.new(0, 0, 0),
	Vector3.new(1.5, 0, 0), Vector3.new(-1.5, 0, 0),
	Vector3.new(0, 0, 1.5), Vector3.new(0, 0, -1.5),
	Vector3.new(1, 0, 1), Vector3.new(-1, 0, 1),
	Vector3.new(1, 0, -1), Vector3.new(-1, 0, -1),
}

local function BuscarSueloSeguro(raiz, char)
	if not raiz then return nil end

	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { char }

	local desfases = DESFASES_SUELO

	local mejorY = nil

	for _, d in ipairs(desfases) do
		local res = workspace:Raycast(raiz.Position + d, Vector3.new(0, -3000, 0), rp)

		if res then
			local modelo = res.Instance:FindFirstAncestorWhichIsA("Model")

			if modelo and Players:GetPlayerFromCharacter(modelo) then
				return nil, true
			end
		end

		if res and res.Normal.Y > 0.5 then
			if mejorY == nil or res.Position.Y > mejorY then
				mejorY = res.Position.Y
			end
		end
	end

	if mejorY == nil then return nil end

	return Vector3.new(raiz.Position.X, mejorY, raiz.Position.Z)
end

local function NivelCaida(altura)
	if altura < ALTURA_MIN_EPICA then
		return 0
	end

	local t = math.clamp((altura - ALTURA_MIN_EPICA) / (ALTURA_CAIDA_MAX - ALTURA_MIN_EPICA), 0, 1)

	return 1 + t * 3
end

local function EfectosAterrizaje(posicion, velocidad)
	if not posicion then return end

	task.spawn(function()
		local intensidad = math.clamp(velocidad / 150, 0, 1)

		if intensidad < 0.05 then return end

		local nivel = math.clamp(math.floor(1 + intensidad * 3 + 0.5), 1, 4)
		local multEscala = 0.4 + intensidad * 1.2
		local multEmision = multEscala

		local parteFX = Instance.new("Part")
		parteFX.Name = "AFO_AterrizajeFX"
		parteFX.Size = Vector3.new(1, 1, 1)
		parteFX.Position = posicion + Vector3.new(0, 0.5, 0)
		parteFX.Anchored = true
		parteFX.CanCollide = false
		parteFX.CanQuery = false
		parteFX.CanTouch = false
		parteFX.Transparency = 1
		parteFX.Parent = workspace

		local destello = Instance.new("PointLight")
		destello.Color = Color3.fromRGB(255, 248, 190)
		destello.Range = 40 * multEscala
		destello.Brightness = 15 * multEscala
		destello.Shadows = true
		destello.Parent = parteFX

		TweenService:Create(
			destello,
			TweenInfo.new(0.15 * multEscala, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
			{ Brightness = 0, Range = 0 }
		):Play()

		local excluirExtra = {}

		local function LanzarAlSuelo(origen, largo)
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.IgnoreWater = true
			pcall(function()
				rp.RespectCanCollide = true
			end)

			local lista = { parteFX }

			if character then
				table.insert(lista, character)
			end

			for _, e in ipairs(excluirExtra) do
				table.insert(lista, e)
			end

			for _ = 1, 5 do
				rp.FilterDescendantsInstances = lista

				local hit = workspace:Raycast(origen, Vector3.new(0, -largo, 0), rp)

				if not hit then return nil end

				local inst = hit.Instance

				if inst:IsA("BasePart") and not inst:IsA("Terrain") and inst.Transparency >= 0.95 then
					table.insert(lista, inst)
				else
					return hit
				end
			end

			return nil
		end

		local function InfoSuelo(hit)
			local color = Color3.fromRGB(120, 115, 110)
			local material = Enum.Material.Rock
			local variante = ""

			if hit then
				material = hit.Material
				local inst = hit.Instance

				if inst:IsA("Terrain") then
					pcall(function()
						color = workspace.Terrain:GetMaterialColor(hit.Material)
					end)
				elseif inst:IsA("BasePart") then
					color = inst.Color
					pcall(function()
						variante = inst.MaterialVariant or ""
					end)
				end
			end

			return color, material, variante
		end

		local materialImpacto = Enum.Material.Grass
		local polvoBase = Color3.fromRGB(200, 200, 205)

		do
			local temprano = LanzarAlSuelo(posicion + Vector3.new(0, 3, 0), 12)
				or LanzarAlSuelo(posicion + Vector3.new(0, 6, 0), 30)
				or LanzarAlSuelo(posicion + Vector3.new(0, 10, 0), 80)

			if temprano then
				materialImpacto = temprano.Material
				local c = InfoSuelo(temprano)
				polvoBase = c:Lerp(Color3.new(1, 1, 1), 0.18)
			end
		end

		local polvoClaro = polvoBase:Lerp(Color3.new(1, 1, 1), 0.2)
		local polvoOscuro = polvoBase:Lerp(Color3.new(0, 0, 0), 0.25)

		local esCristal = materialImpacto == Enum.Material.Glass
			or materialImpacto == Enum.Material.ForceField
			or materialImpacto == Enum.Material.Ice

		local volumen = { 1.0, 2.5, 4.5, 7.0 }
		local tono = { 1.1, 0.85, 0.65, 0.5 }

		local sfx = Instance.new("Sound")
		sfx.SoundId = esCristal and ID_SFX_ATERRIZAJE_CRISTAL or ID_SFX_ATERRIZAJE
		sfx.Volume = volumen[nivel]
		sfx.PlaybackSpeed = tono[nivel]
		sfx.RollOffMaxDistance = 300 * multEscala
		sfx.Parent = parteFX
		sfx:Play()

		task.delay(8, function()
			pcall(function()
				sfx:Destroy()
			end)
		end)

		local adjunto = Instance.new("Attachment", parteFX)

		local adjPlano = Instance.new("Attachment", parteFX)
		adjPlano.Orientation = Vector3.new(0, 0, 0)

		local adjInclinado1 = Instance.new("Attachment", parteFX)
		adjInclinado1.Orientation = Vector3.new(35, 45, 0)

		local adjInclinado2 = Instance.new("Attachment", parteFX)
		adjInclinado2.Orientation = Vector3.new(-25, -60, 15)

		local function EscalarNS(ns, escala)
			local kps = {}

			for _, kp in ipairs(ns.Keypoints) do
				table.insert(kps, NumberSequenceKeypoint.new(kp.Time, kp.Value * escala, kp.Envelope * escala))
			end

			return NumberSequence.new(kps)
		end

		local function EscalarNR(nr, escala)
			return NumberRange.new(nr.Min * escala, nr.Max * escala)
		end

		local function EmitirAnillo(textura, adj, mult, color)
			local anillo = Instance.new("ParticleEmitter")
			anillo.Texture = textura
			anillo.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
			anillo.EmissionDirection = Enum.NormalId.Top
			anillo.Speed = NumberRange.new(0.01)
			anillo.Size = EscalarNS(NumberSequence.new({
				NumberSequenceKeypoint.new(0, 2 * mult),
				NumberSequenceKeypoint.new(0.25, 38 * mult),
				NumberSequenceKeypoint.new(1, 78 * mult),
			}), multEscala)
			anillo.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.2),
				NumberSequenceKeypoint.new(0.3, 0.55),
				NumberSequenceKeypoint.new(0.65, 0.9),
				NumberSequenceKeypoint.new(1, 1),
			})
			anillo.Color = ColorSequence.new(color)
			anillo.Lifetime = NumberRange.new(0.4 + nivel * 0.04)
			anillo.LightEmission = 0.35
			anillo.Rate = 0
			anillo.Parent = adj
			anillo:Emit(2)

			task.delay(2, function()
				pcall(function()
					anillo:Destroy()
				end)
			end)
		end

		local blanco = Color3.fromRGB(255, 255, 255)

		EmitirAnillo(ID_ONDA_CIRCULO, adjPlano, 1.2, blanco)

		if nivel > 1 then
			EmitirAnillo(ID_PARTICULA, adjPlano, 1.4, blanco)
			EmitirAnillo(ID_ONDA_CIRCULO, adjInclinado1, 0.9, blanco)
			EmitirAnillo(ID_PARTICULA, adjInclinado2, 1.1, blanco)
		end

		local polvo1 = Instance.new("ParticleEmitter")
		polvo1.Texture = ID_CAIDA_BASE
		polvo1.Size = EscalarNS(NumberSequence.new({
			NumberSequenceKeypoint.new(0, 5),
			NumberSequenceKeypoint.new(0.2, 14),
			NumberSequenceKeypoint.new(1, 22),
		}), multEscala)
		polvo1.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.1, 0.1),
			NumberSequenceKeypoint.new(0.8, 0.7),
			NumberSequenceKeypoint.new(1, 1),
		})
		polvo1.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, polvoClaro),
			ColorSequenceKeypoint.new(0.6, polvoBase),
			ColorSequenceKeypoint.new(1, polvoOscuro),
		})
		polvo1.Lifetime = EscalarNR(NumberRange.new(1.2, 1.8), 1 + nivel * 0.1)
		polvo1.Speed = EscalarNR(NumberRange.new(55, 90), multEscala)
		polvo1.SpreadAngle = Vector2.new(180, 180)
		polvo1.RotSpeed = NumberRange.new(-250, 250)
		polvo1.Drag = 14
		polvo1.Acceleration = Vector3.new(0, -40 * multEscala, 0)
		polvo1.ZOffset = 2
		polvo1.Rate = 0
		polvo1.Parent = adjunto

		local polvo2 = Instance.new("ParticleEmitter")
		polvo2.Texture = ID_AIRE_ONDA
		polvo2.Size = polvo1.Size
		polvo2.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		})
		polvo2.Color = polvo1.Color
		polvo2.Lifetime = polvo1.Lifetime
		polvo2.Speed = polvo1.Speed
		polvo2.SpreadAngle = polvo1.SpreadAngle
		polvo2.RotSpeed = NumberRange.new(-50, 50)
		polvo2.Drag = polvo1.Drag
		polvo2.Acceleration = polvo1.Acceleration
		polvo2.ZOffset = 1
		polvo2.Rate = 0
		polvo2.Parent = adjunto

		local polvoVertical = Instance.new("ParticleEmitter")
		polvoVertical.Texture = ID_CAIDA_OVERLAY
		polvoVertical.EmissionDirection = Enum.NormalId.Top
		polvoVertical.Size = EscalarNS(NumberSequence.new({
			NumberSequenceKeypoint.new(0, 4),
			NumberSequenceKeypoint.new(1, 18),
		}), multEscala)
		polvoVertical.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.7, 0.8),
			NumberSequenceKeypoint.new(1, 1),
		})
		polvoVertical.Color = ColorSequence.new(polvoBase)
		polvoVertical.Lifetime = EscalarNR(NumberRange.new(1.5, 2.5), 1 + nivel * 0.1)
		polvoVertical.Speed = EscalarNR(NumberRange.new(25, 55), multEscala)
		polvoVertical.SpreadAngle = Vector2.new(35, 35)
		polvoVertical.RotSpeed = NumberRange.new(-40, 40)
		polvoVertical.Drag = 7
		polvoVertical.Acceleration = Vector3.new(0, -10 * multEscala, 0)
		polvoVertical.ZOffset = 0
		polvoVertical.Rate = 0
		polvoVertical.Parent = adjunto

		polvo1:Emit(math.floor(50 * multEmision))
		polvo2:Emit(math.floor(40 * multEmision))
		polvoVertical:Emit(math.floor((nivel == 1 and 10 or 25) * multEmision))

		task.delay(8, function()
			pcall(function()
				parteFX:Destroy()
			end)
		end)

		if intensidad >= 0.15 then
			local escalaTam = multEscala * 0.7
			local escalaCant = multEmision * 0.7

			local carpetaCrater = Instance.new("Folder")
			carpetaCrater.Name = "AFO_CraterAterrizaje"
			carpetaCrater.Parent = workspace
			table.insert(excluirExtra, carpetaCrater)

			local colorSuelo, materialSuelo, varianteSuelo

			task.wait(0.15)

			local function GolpeSuelo(pos)
				return LanzarAlSuelo(pos + Vector3.new(0, 4, 0), 12)
					or LanzarAlSuelo(pos + Vector3.new(0, 4, 0), 30)
			end

			local function PosRaizActual()
				local pos = posicion

				if rootPart and rootPart.Parent then
					pos = rootPart.Position
				end

				return pos
			end

			local function IntentarSuelo()
				local cur = PosRaizActual()

				return LanzarAlSuelo(cur + Vector3.new(0, 5, 0), 25)
					or LanzarAlSuelo(cur + Vector3.new(0, 5, 0), 60)
					or LanzarAlSuelo(posicion + Vector3.new(0, 5, 0), 25)
					or LanzarAlSuelo(posicion + Vector3.new(0, 5, 0), 60)
			end

			local golpeSuelo = IntentarSuelo()

			if not golpeSuelo then
				task.wait(0.1)
				golpeSuelo = IntentarSuelo()
			end

			colorSuelo, materialSuelo, varianteSuelo = InfoSuelo(golpeSuelo)

			task.wait(0.05)

			local anillosRoca = {
				{
					piezas = math.max(4, math.floor(8 * escalaCant)),
					radio = 5 * escalaTam,
					mult = 1.0 * escalaTam,
				},
				{
					piezas = math.max(6, math.floor(12 * escalaCant)),
					radio = 10 * escalaTam,
					mult = 1.3 * escalaTam,
				},
				{
					piezas = math.max(8, math.floor(18 * escalaCant)),
					radio = 16 * escalaTam,
					mult = 1.6 * escalaTam,
				},
			}

			local rocas = {}

			for _, anillo in ipairs(anillosRoca) do
				for i = 1, anillo.piezas do
					local angulo = math.rad((360 / anillo.piezas) * i + math.random(-8, 8))
					local desfase = Vector3.new(math.cos(angulo) * anillo.radio, 0, math.sin(angulo) * anillo.radio)

					local roca = Instance.new("Part")
					roca.Size = Vector3.new(
						math.random(25, 45) / 10 * anillo.mult,
						math.random(15, 25) / 10 * (escalaTam ^ 0.5),
						math.random(35, 65) / 10 * anillo.mult
					)

					local posLateral = Vector3.new(posicion.X + desfase.X, posicion.Y, posicion.Z + desfase.Z)
					local golpeRoca = GolpeSuelo(posLateral)
					local sueloY = golpeRoca and golpeRoca.Position.Y or posicion.Y
					local cColor, cMaterial, cVariante = colorSuelo, materialSuelo, varianteSuelo

					if golpeRoca then
						cColor, cMaterial, cVariante = InfoSuelo(golpeRoca)
					end

					roca.Position = Vector3.new(
						posicion.X + desfase.X,
						sueloY - roca.Size.Y * 0.5,
						posicion.Z + desfase.Z
					)
					roca.Anchored = true
					roca.CanCollide = false
					roca.CanQuery = false
					roca.CanTouch = false

					pcall(function()
						roca.Material = cMaterial
					end)

					roca.Color = cColor

					if cVariante and cVariante ~= "" then
						pcall(function()
							roca.MaterialVariant = cVariante
						end)
					end

					if golpeRoca and golpeRoca.Instance:IsA("BasePart") and not golpeRoca.Instance:IsA("Terrain") then
						for _, hijo in ipairs(golpeRoca.Instance:GetChildren()) do
							if hijo:IsA("SurfaceAppearance") or hijo:IsA("Texture") then
								pcall(function()
									hijo:Clone().Parent = roca
								end)
							end
						end
					end

					local mira = CFrame.lookAt(roca.Position, Vector3.new(posicion.X, roca.Position.Y, posicion.Z))
					local inclinacion = math.rad(-math.random(30, 55) + (anillo.radio * 1.5 / escalaTam))
					local giro = math.rad(math.random(-15, 15))

					roca.CFrame = mira * CFrame.Angles(inclinacion, 0, giro)
					roca.Parent = carpetaCrater
					table.insert(rocas, roca)

					if esCristal then

						local dir = (desfase.Magnitude > 0.01 and desfase.Unit)
							or Vector3.new(math.random(-10, 10) / 10, 0, math.random(-10, 10) / 10)
						local distancia = (8 + math.random() * 14) * escalaTam
						local subida = (6 + math.random() * 10) * escalaTam
						local giroFuerte = math.rad(math.random(180, 720)) * (math.random() < 0.5 and -1 or 1)
						local destino = roca.CFrame + (dir * distancia) + Vector3.new(0, subida, 0)

						destino = destino * CFrame.Angles(giroFuerte, giroFuerte * 0.6, giroFuerte * 0.3)

						local tiempo = 0.5 + math.random() * 0.4

						TweenService:Create(
							roca,
							TweenInfo.new(tiempo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
							{ CFrame = destino, Transparency = 1 }
						):Play()

						task.delay(tiempo + 0.05, function()
							pcall(function()
								roca:Destroy()
							end)
						end)
					else
						local arriba = roca.CFrame + Vector3.new(0, roca.Size.Y * 0.9, 0)

						TweenService:Create(
							roca,
							TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
							{ CFrame = arriba }
						):Play()
					end
				end
			end

			task.delay(3.5 + nivel * 0.5, function()
				for _, roca in ipairs(rocas) do
					if roca and roca.Parent then
						TweenService:Create(
							roca,
							TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
							{ CFrame = roca.CFrame - Vector3.new(0, roca.Size.Y * 2, 0) }
						):Play()
					end
				end

				task.delay(2, function()
					pcall(function()
						carpetaCrater:Destroy()
					end)
				end)
			end)
		end

		if intensidad >= 0.33 then
			SacudirCamara(2.0 + intensidad * 1.5, 0.30)
		else
			SacudirCamara(0.8 + intensidad * 3.6, 0.18)
		end
	end)
end

local function PiesDe(raiz, hum)
	return PosicionPies(raiz.Parent, raiz, hum, 8)
end

local function AterrizajeEpico(char, altura, conAnimacion, velocidad)
	if not char or not char.Parent then return end

	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end

	if NivelCaida(altura) <= 0 then return end

	local raiz = char:FindFirstChild("HumanoidRootPart")
	local anim = hum:FindFirstChildOfClass("Animator")

	tokenAterrizaje += 1
	local miToken = tokenAterrizaje

	DetenerAnimacionesCustom(0.1)

	local posicion = (raiz and Finito(raiz.Position)) and (PiesDe(raiz, hum) + Vector3.new(0, 0.05, 0))
		or Vector3.new(0, 0, 0)

	EfectosAterrizaje(posicion, velocidad or math.max(altura * 0.5, 22))

	if not conAnimacion or not anim then return end

	local scriptAnimate = char:FindFirstChild("Animate")

	if scriptAnimate then
		pcall(function()
			scriptAnimate.Disabled = true
		end)
	end

	local ok, tocando = pcall(function()
		return anim:GetPlayingAnimationTracks()
	end)

	if ok and tocando then
		for _, pista in ipairs(tocando) do
			pcall(function()
				pista:Stop(0.1)
			end)
		end
	end

	local idsAterrizaje = { [ID_CAIDA_BASE] = true, [ID_CAIDA_OVERLAY] = true }

	local connReproducida = anim.AnimationPlayed:Connect(function(pista)
		if pista.Animation and not idsAterrizaje[pista.Animation.AnimationId] then
			pcall(function()
				pista:Stop(0)
			end)
		end
	end)

	local function CargarPista(id, prioridad)
		local a = Instance.new("Animation")
		a.AnimationId = id

		local pista = anim:LoadAnimation(a)

		pcall(function()
			a:Destroy()
		end)

		pista.Priority = prioridad
		pista.Looped = true

		return pista
	end

	local pistaBase = CargarPista(ID_CAIDA_BASE, Enum.AnimationPriority.Action3)
	local pistaOverlay = CargarPista(ID_CAIDA_OVERLAY, Enum.AnimationPriority.Action4)

	pcall(function()
		pistaBase:Play(0.06, 1, 1)
		pistaOverlay:Play(0.06, 1, 1)
	end)

	local inicio = tick()
	local cancelado = false

	local connInput = UserInputService.InputBegan:Connect(function(input)
		if UserInputService:GetFocusedTextBox() then return end

		local kc = input.KeyCode

		if kc == Enum.KeyCode.W or kc == Enum.KeyCode.A or kc == Enum.KeyCode.S or kc == Enum.KeyCode.D
			or kc == Enum.KeyCode.Space or kc == Enum.KeyCode.Q or kc == Enum.KeyCode.F
			or kc == Enum.KeyCode.LeftControl
			or input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then

			cancelado = true
		end
	end)

	local function Esperar(d)
		local t0 = tick()

		while tick() - t0 < d do
			if tokenAterrizaje ~= miToken then return "token" end
			if cancelado then return "cancel" end

			if tick() - inicio > 0.25 and hum.MoveDirection.Magnitude > 0.1 then
				cancelado = true
				return "cancel"
			end

			task.wait()
		end

		return nil
	end

	local function Terminar()
		connInput:Disconnect()
		connReproducida:Disconnect()
	end

	local fases = { { 0.06, 8.0 }, { 0.30, 0 }, { 0.45, 0.3 }, { 0.30, 1.0 } }
	local interrumpido = false

	for _, fase in ipairs(fases) do
		pcall(function()
			pistaBase:AdjustSpeed(fase[2])
			pistaOverlay:AdjustSpeed(fase[2])
		end)

		local r = Esperar(fase[1])

		if r == "token" then
			Terminar()
			return
		end

		if r == "cancel" then
			interrumpido = true
			break
		end
	end

	local desvanecer = interrumpido and 0.08 or 0.5

	pcall(function()
		pistaBase:Stop(desvanecer)
		pistaOverlay:Stop(desvanecer)
	end)

	if interrumpido then
		task.wait(0.08)
	elseif Esperar(0.5) == "token" then
		Terminar()
		return
	end

	Terminar()

	if tokenAterrizaje ~= miToken then return end

	pcall(function()
		pistaBase:Destroy()
		pistaOverlay:Destroy()
	end)

	if scriptAnimate then
		pcall(function()
			scriptAnimate.Disabled = false
		end)
	end

	if hum.Parent and hum.Health > 0 and not isFloating then
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.Running)
		end)
	end
end

local function ForzarTPsY(yFinal, posXZ)
	local n = math.max(TP_Y_REPETICIONES, 1)
	local char = character

	local _, yaw = rootPart.CFrame:ToOrientation()

	local function Aplicar(i)
		if not (rootPart and rootPart.Parent and character == char) then return false end

		local p = rootPart.Position
		local desfase = (i < n) and (TP_Y_ALTURAS[(i - 1) % #TP_Y_ALTURAS + 1] or 0) or 0

		local base = (i == 1 and posXZ) or p

		rootPart.CFrame = CFrame.new(base.X, yFinal + desfase, base.Z) * CFrame.Angles(0, yaw, 0)
		rootPart.AssemblyLinearVelocity = Vector3.zero
		rootPart.AssemblyAngularVelocity = Vector3.zero

		return true
	end

	Aplicar(1)

	if n > 1 then
		task.spawn(function()
			for i = 2, n do
				RunService.Heartbeat:Wait()

				if not Aplicar(i) then return end
			end
		end)
	end
end

local function EnElAire()
	if not (humanoid and rootPart and character) then return false end

	if humanoid.FloorMaterial ~= Enum.Material.Air then return false end

	local alcance = math.max(humanoid.HipHeight + rootPart.Size.Y / 2, 3) + 1.5

	return workspace:Raycast(rootPart.Position, Vector3.new(0, -alcance, 0), ParamsPersonaje()) == nil
end

local function CaidaEpica(altura, sueloDado, opciones)
	local suelo = sueloDado or BuscarSueloSeguro(rootPart, character)

	if not suelo then return false end

	local alturaPiernas = humanoid.HipHeight + (rootPart.Size.Y / 2)

	ForzarTPsY(suelo.Y + alturaPiernas, opciones and opciones.xz)

	humanoid.PlatformStand = false
	humanoid:ChangeState(Enum.HumanoidStateType.Landed)

	MarcarAterrizaje()

	local char = character

	task.spawn(AterrizajeEpico, char, altura, true, opciones and opciones.velocidad)

	task.delay(0.1, function()
		if not _isActive then return end

		isSlamming = false
	end)

	return true
end

local function AterrizajeNatural(altura)
	if not EFECTO_ATERRIZAJE_NATURAL then return end
	if not (character and rootPart and humanoid) then return end

	FX.Impacto(PiesDe(rootPart, humanoid), math.clamp(altura / ALTURA_REF_IMPACTO_NATURAL, 0.3, 0.8))
end

local function RastrearAterrizaje()
	if not (humanoid and rootPart and humanoid.Parent and rootPart.Parent) or humanoid.Health <= 0 then
		seguimiento.enAire = false
		return
	end

	local py = rootPart.Position.Y
	local volando = isFloating

	if V4D.Activo() then
		seguimiento.enAire = false
		seguimiento.habilidad = false
		seguimiento.pico = py

		return
	end

	if humanoid.FloorMaterial == Enum.Material.Air then
		if not seguimiento.enAire then
			seguimiento.enAire = true
			seguimiento.pico = py
		end

		if volando then
			seguimiento.habilidad = true
		end

		seguimiento.pico = math.max(seguimiento.pico, py)
		return
	end

	if seguimiento.enAire then
		seguimiento.enAire = false

		local altura = seguimiento.pico - py

		if seguimiento.habilidad and tick() - seguimiento.ultimo > 0.6 and altura >= ALTURA_IMPACTO_MIN then
			seguimiento.ultimo = tick()
			AterrizajeNatural(altura)
		end

		seguimiento.habilidad = false
	elseif not volando then

		seguimiento.habilidad = false
	end

	seguimiento.pico = py
end

local IniciarDash

local function TerminarMega()
	if not mega.activo then return end

	mega.activo = false
	dash.fin = 0

	FX.FinDash()
end

local function PosicionEnVacio(pos)
	return pos.Y < workspace.FallenPartsDestroyHeight + AGARRE_MARGEN_VACIO
end

local function ResolverObjetivoLock(valor)
	if not valor then return nil end

	local plr

	if typeof(valor) == "Instance" then
		if valor:IsA("Player") then
			plr = valor
		elseif valor:IsA("Model") then
			plr = Players:GetPlayerFromCharacter(valor)
		elseif valor:IsA("BasePart") then
			local modelo = valor:FindFirstAncestorOfClass("Model")

			plr = modelo and Players:GetPlayerFromCharacter(modelo)
		end
	elseif type(valor) == "string" then
		local nombre = (valor:gsub("^@", "")):lower()

		for _, p in ipairs(Players:GetPlayers()) do
			if p.Name:lower() == nombre or p.DisplayName:lower() == nombre then
				plr = p
				break
			end
		end
	elseif type(valor) == "table" then
		return ResolverObjetivoLock(valor.player or valor.targetPlayer or valor.character or valor.targetCharacter
			or valor.root or valor.targetRoot or valor.target)
	end

	if not plr or plr == player then return nil end

	local ch = plr.Character
	local r = ch and ch:FindFirstChild("HumanoidRootPart")
	local h = ch and ch:FindFirstChildOfClass("Humanoid")

	if r and h and h.Health > 0 then
		return r
	end

	return nil
end

local function ObtenerObjetivoLock()
	if not (character and rootPart) then return nil end

	local act = character:FindFirstChild("AFO_LockActive")
	local tgt = character:FindFirstChild("AFO_LockedTarget")

	if act and tgt then
		if act.Value == true then
			return ResolverObjetivoLock(tgt.Value)
		end

		return nil
	end

	local api = rawget(ENV, "AFO_LOCK_API")

	if type(api) == "table" and type(api.GetStatus) == "function" then
		local ok, estado = pcall(api.GetStatus)

		if ok and type(estado) == "table" and estado.lockActive == true then
			local objetivo = estado.target or estado.targetPlayer or estado.targetCharacter or estado.targetName

			if type(api.GetTarget) == "function" then
				local ok2, objetivo2 = pcall(api.GetTarget)

				if ok2 and objetivo2 then
					objetivo = objetivo2
				end
			end

			return ResolverObjetivoLock(objetivo)
		end
	end

	return nil
end

local function QuiereRetroceder()
	if not humanoid or UserInputService:GetFocusedTextBox() then return false end

	local cam = workspace.CurrentCamera
	local md = humanoid.MoveDirection

	if not cam or md.Magnitude < 0.1 then return false end

	local look = GH.DireccionMira(cam) or cam.CFrame.LookVector
	local plano = Vector3.new(look.X, 0, look.Z)

	if plano.Magnitude < 0.01 then return false end

	return md.Unit:Dot(plano.Unit) < -0.5
end

local pingCache = { v = 0, t = 0 }

local function ObtenerPing()
	local ahora = os.clock()

	if ahora - pingCache.t >= 0.25 then
		pingCache.t = ahora

		local ok, p = pcall(player.GetNetworkPing, player)

		if ok and type(p) == "number" and p == p then
			pingCache.v = p
		end
	end

	return pingCache.v
end

local function PrediccionObjetivo(troot)
	local vel = troot.AssemblyLinearVelocity

	if not EsFinito(vel) then
		vel = Vector3.zero
	end

	if vel.Magnitude > AGARRE_VEL_SANA then
		vel = vel.Unit * AGARRE_VEL_SANA
	end

	local t = math.clamp(ObtenerPing(), AGARRE_PRED_MIN, AGARRE_PRED_MAX)
	local plano = Vector3.new(vel.X, 0, vel.Z) * t

	if plano.Magnitude > AGARRE_PRED_DIST then
		plano = plano.Unit * AGARRE_PRED_DIST
	end

	local dy = math.clamp(vel.Y * t, -AGARRE_PRED_CAIDA, 0)
	local base = troot.Position

	return Vector3.new(base.X + plano.X, base.Y + dy, base.Z + plano.Z)
end

local function SoltarAgarre()
	local ag = mega.agarre

	if not ag then return end

	mega.agarre = nil

	if rootPart and rootPart.Parent then
		local v = ag.vel or Vector3.zero

		rootPart.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z)
	end

	dash.sinSuelo = tick() + 0.45
end

local function IniciarAgarre(troot)
	local ahora = tick()
	local params = RaycastParams.new()

	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, troot.Parent }
	params.RespectCanCollide = true

	mega.agarre = {
		t0 = ahora,
		root = troot,
		vel = troot.AssemblyLinearVelocity,
		caida = rootPart.Position.Y - troot.Position.Y >= AGARRE_CAIDA_DISPARO,
		fase = "cabeza",
		cabezaHasta = ahora + AGARRE_CAIDA_CABEZA_TIEMPO,
		tSuelta = 0,
		params = params,
	}

	mega.activo = false
	dash.fin = 0

	FX.FinDash()

	pcall(FX.AnilloShigaraki, troot.Position, dash.dir, 1, 5, 0.25, 0.3, 0)
end

local function RevisarAgarre(dt)
	if not AGARRE_ACTIVO or mega.agarre or dash.tipo ~= "adelante" then return false end

	if AGARRE_SOLTAR_RETROCEDER and QuiereRetroceder() then return false end

	local troot = ObtenerObjetivoLock()

	if not troot then return false end

	local vel = rootPart.AssemblyLinearVelocity
	local rapidez = vel.Magnitude

	if rapidez < 1 then return false end

	local dirV = vel / rapidez
	local hacia = troot.Position - rootPart.Position
	local dist = hacia.Magnitude
	local pasoCuadro = rapidez * math.max(dt, 1 / 60)
	local radio = AGARRE_DISTANCIA + rapidez * math.max(dt * 2, AGARRE_ANTICIPACION)

	if dist > radio then return false end

	local avance = hacia:Dot(dirV)

	if avance < -pasoCuadro then return false end

	if (hacia - dirV * avance).Magnitude > AGARRE_TOLERANCIA then return false end
	if PosicionEnVacio(troot.Position) then return false end

	IniciarAgarre(troot)

	return true
end

local function ApuntandoAlObjetivo()
	if not AGARRE_ACTIVO then return false end

	local troot = ObtenerObjetivoLock()

	if not troot then return false end

	local vel = rootPart.AssemblyLinearVelocity
	local rapidez = vel.Magnitude

	if rapidez < 1 then return false end

	local dirV = vel / rapidez
	local hacia = troot.Position - rootPart.Position
	local avance = hacia:Dot(dirV)

	if avance <= 0 or hacia.Magnitude > 250 then return false end

	return (hacia - dirV * avance).Magnitude <= AGARRE_TOLERANCIA * 2
end

local function PasoAgarre(dt)
	local ag = mega.agarre
	local troot = ag.root
	local ahora = tick()

	if (AGARRE_SOLTAR_RETROCEDER and QuiereRetroceder())
		or not (troot and troot.Parent)
		or ahora - ag.t0 >= AGARRE_MAX_TOTAL
		or PosicionEnVacio(troot.Position)
		or PosicionEnVacio(rootPart.Position) then
		SoltarAgarre()
		return
	end

	local pred = PrediccionObjetivo(troot)

	if not EsFinito(pred) then
		SoltarAgarre()
		return
	end

	local miPos = rootPart.Position
	local dif = miPos.Y - troot.Position.Y
	local nuevaPos
	local velObj

	if ag.caida then
		if ag.fase == "cabeza" and ahora >= ag.cabezaHasta then
			ag.fase = "suelta"
			ag.tSuelta = ahora
		end

		if ag.fase == "cabeza" then
			local cabeza = troot.Parent:FindFirstChild("Head")
			local posCabeza = cabeza and cabeza.Position or (troot.Position + Vector3.new(0, troot.Size.Y, 0))
			local alturaPies = humanoid.HipHeight + rootPart.Size.Y / 2 + 0.15
			local altura = alturaPies + AGARRE_AJUSTE_CABEZA
			local entradaY = math.max(posCabeza.Y + altura, troot.Position.Y + AGARRE_ALCANCE_VERTICAL)
			local suelo = workspace:Raycast(posCabeza + Vector3.new(0, 3, 0), Vector3.new(0, -10000, 0), ag.params)

			if suelo then
				entradaY = math.max(entradaY, suelo.Position.Y + AGARRE_ALCANCE_VERTICAL + AGARRE_MARGEN_SUELO)
			end

			nuevaPos = Vector3.new(pred.X, entradaY, pred.Z)
			velObj = Vector3.new(0, AGARRE_CAIDA_VEL_CABEZA, 0)
		else
			if dif <= AGARRE_CAIDA_ATERRIZA then
				SoltarAgarre()
				return
			end

			nuevaPos = Vector3.new(pred.X, miPos.Y, pred.Z)
			velObj = Vector3.new(0, AGARRE_CAIDA_VEL_SUELTA, 0)
		end
	else
		if ahora - ag.t0 >= AGARRE_DURACION then
			SoltarAgarre()
			return
		end

		local look = troot.CFrame.LookVector
		local plano = Vector3.new(look.X, 0, look.Z)

		plano = plano.Magnitude > 0.01 and plano.Unit or Vector3.zAxis

		nuevaPos = Vector3.new(
			pred.X - plano.X * AGARRE_DISTANCIA_ATRAS,
			pred.Y + AGARRE_ALTURA,
			pred.Z - plano.Z * AGARRE_DISTANCIA_ATRAS
		)

		local tv = troot.AssemblyLinearVelocity

		velObj = Vector3.new(tv.X, 0, tv.Z)
	end

	if not EsFinito(nuevaPos) then
		SoltarAgarre()
		return
	end

	ag.vel = velObj

	local mira = Vector3.new(pred.X, nuevaPos.Y, pred.Z)

	if (mira - nuevaPos).Magnitude > 0.05 then
		rootPart.CFrame = CFrame.lookAt(nuevaPos, mira)
	else
		rootPart.CFrame = CFrame.new(nuevaPos) * rootPart.CFrame.Rotation
	end

	rootPart.AssemblyLinearVelocity = velObj
	rootPart.AssemblyAngularVelocity = Vector3.zero
end

local function RevisarImpactoSuelo(dt)
	if dash.tipo ~= "adelante" then return false end

	local vel = rootPart.AssemblyLinearVelocity

	if vel.Y > -IMPACTO_VEL_Y_MIN then return false end

	local alcance = humanoid.HipHeight + rootPart.Size.Y / 2

	local avance = vel * math.max(dt, 1 / 120) * 1.5
	local res = workspace:Raycast(rootPart.Position, avance + Vector3.new(0, -alcance, 0), ParamsPersonaje())

	if not res or res.Normal.Y < 0.5 then return false end

	local modelo = res.Instance:FindFirstAncestorWhichIsA("Model")

	if modelo and Players:GetPlayerFromCharacter(modelo) then return false end

	local suelo = res.Position
	local velH = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local velocidad = math.clamp((-vel.Y + 0.3 * velH) * IMPACTO_ESCALA_VEL, 22, 150)
	local altura = math.max(ALTURA_MIN_EPICA + 1, rootPart.Position.Y - suelo.Y)

	-- v11: el vuelo NO se apaga solo: se corta el impulso y queda el efecto de impacto
	if not GH.AUTO_ATERRIZAR then
		local yInicio = dash.y0 or rootPart.Position.Y

		TerminarMega()

		rootPart.AssemblyLinearVelocity = Vector3.new(vel.X, 0, vel.Z)

		-- v12: efecto visual de la caida epica de v5 (polvo, onda, crater, sonido), SIN animacion y sin tocar el vuelo.
		-- La intensidad crece con lo que bajaste en la picada (como en v5: altura * 0.5).
		local caida = math.clamp(yInicio - suelo.Y, 0, ALTURA_CAIDA_MAX)

		EfectosAterrizaje(suelo + Vector3.new(0, 0.05, 0), math.clamp(math.max(velocidad, caida * 0.5), 22, 150))

		return true
	end

	isSlamming = true
	CancelarSuspension()
	DetenerAnimacionesCustom(0.1)
	TerminarMega()

	isFloating = false
	ApagarFuerzas()
	FX.Cancelar()

	if not CaidaEpica(altura, suelo, { velocidad = velocidad, xz = suelo }) then
		isSlamming = false
	end

	return true
end

local function MegaPaso(dt)
	if not (rootPart and humanoid) or humanoid.Health <= 0 then
		if mega.agarre then SoltarAgarre() end
		if mega.activo then TerminarMega() end
		return
	end

	if mega.agarre then
		PasoAgarre(dt)
		return
	end

	if dash.buffer > 0 then
		local ahora = tick()

		if ahora > dash.buffer or not isFloating then
			dash.buffer = 0
		elseif ahora >= dash.listo then
			IniciarDash(dash.bufferTipo)
		end
	end

	if mega.activo then

		if tick() >= dash.fin or not isFloating then
			TerminarMega()
			return
		end

		FX.SetDirDash(dash.dir)

		if dash.tipo == "adelante" then
			if RevisarAgarre(dt) then return end
			if not ApuntandoAlObjetivo() and RevisarImpactoSuelo(dt) then return end

		end
	end
end

local function TipoDashPorTeclas()
	local w = UserInputService:IsKeyDown(Enum.KeyCode.W)
	local s = UserInputService:IsKeyDown(Enum.KeyCode.S)
	local a = UserInputService:IsKeyDown(Enum.KeyCode.A)
	local d = UserInputService:IsKeyDown(Enum.KeyCode.D)

	if not w then
		if s and not a and not d then return "atras" end
		if a and not s and not d then return "izq" end
		if d and not s and not a then return "der" end
	end

	return "adelante"
end

function IniciarDash(tipo)
	tipo = tipo or "adelante"

	if not (rootPart and humanoid and isFloating) then return end
	if mega.agarre then return end

	local ahora = tick()

	-- v16: un dash lateral en curso se puede interrumpir YA con un dash delantero o trasero (sin esperar el enfriamiento)
	local interrumpeLateral = mega.activo and (dash.tipo == "izq" or dash.tipo == "der")
		and (tipo == "adelante" or tipo == "atras") and ahora < dash.fin

	if ahora < dash.listo and not interrumpeLateral then

		dash.buffer = ahora + BUFFER_DASH
		dash.bufferTipo = tipo
		return
	end

	dash.buffer = 0

	local cam = workspace.CurrentCamera

	if not cam then return end

	local dir = DireccionDash(tipo, cam)

	if not dir then return end

	local distancia, duracion = DISTANCIA_DASH, DURACION_DASH

	if tipo == "atras" then
		distancia, duracion = DISTANCIA_DASH_ATRAS, DURACION_DASH_ATRAS
	elseif tipo ~= "adelante" then
		distancia, duracion = DISTANCIA_DASH_LATERAL, DURACION_DASH_LATERAL
	end

	distancia = distancia * GH.POTENCIA_DASH

	dash.tipo = tipo
	dash.dir = dir
	dash.t0 = ahora
	dash.y0 = rootPart.Position.Y
	dash.ult = ahora
	dash.dur = math.max(duracion, 0.2)
	-- v12: velocidad de salida DINAMICA. Nunca queda por debajo de la velocidad de crucero actual ni de una fraccion de la velocidad de entrada, asi el dash no termina mas lento que volar.
	local crucero = VELOCIDAD_VUELO
	local entrada = rootPart.AssemblyLinearVelocity.Magnitude
	local vSalida = math.max(
		GH.VELOCIDAD_SALIDA_DASH,
		crucero * GH.FACTOR_SALIDA_DASH,
		entrada * GH.FACTOR_SALIDA_ENTRADA
	)

	-- limite: no superar la velocidad media del dash (si no, la curva no tiene solucion con esa distancia)
	vSalida = math.min(vSalida * GH.POTENCIA_DASH, distancia / dash.dur * 0.95)

	dash.v0, dash.c = ResolverImpulso(distancia, dash.dur, vSalida)
	dash.fin = ahora + dash.dur
	dash.inerciaFin = dash.fin + GH.INERCIA_DASH
	dash.sinSuelo = dash.fin + 0.4
	dash.listo = ahora + ENFRIAMIENTO_DASH

	mega.activo = true
	mega.t0 = ahora
	mega.dir = dir

	pcall(FX.Dash, dir, dash.dur, tipo == "adelante" and 1 or 0.7)
end

local function PegarALaCabeza(objetivoRoot)
	if not objetivoRoot or not objetivoRoot.Parent then return end

	if animImpacto then
		animImpacto:Play(0.1)
		GH.SuavizarFinal(animImpacto)
	end

	local tiempo = 0
	local faseDescenso = false
	local conexion

	conexion = RunService.Heartbeat:Connect(function(dt)
		if not _isActive or not rootPart or not humanoid
			or not objetivoRoot or not objetivoRoot.Parent then
			if conexion then conexion:Disconnect() end
			isSlamming = false
			return
		end

		tiempo += dt

		local cabeza = objetivoRoot.Parent:FindFirstChild("Head")
		local posicionCabeza = cabeza and cabeza.Position
			or (objetivoRoot.Position + Vector3.new(0, objetivoRoot.Size.Y, 0))
		local velocidadObjetivo = objetivoRoot.AssemblyLinearVelocity

		local posicionPredicha = posicionCabeza
			+ Vector3.new(velocidadObjetivo.X, 0, velocidadObjetivo.Z)
				* PREDICCION_MOVIMIENTO_SLAM

		local alturaSobreCabeza = humanoid.HipHeight
			+ (rootPart.Size.Y / 2) + 0.15 + AJUSTE_ALTURA_CABEZA_SLAM
		local sueloObjetivo = BuscarSueloDebajoDe(posicionPredicha, {
			character,
			objetivoRoot.Parent,
		})

		local alturaEntrada = math.max(
			posicionCabeza.Y + alturaSobreCabeza,
			objetivoRoot.Position.Y + ALCANCE_VERTICAL_HITBOX_SLAM
		)

		if sueloObjetivo then
			alturaEntrada = math.max(
				alturaEntrada,
				sueloObjetivo.Position.Y
					+ ALCANCE_VERTICAL_HITBOX_SLAM
					+ MARGEN_SEGURO_SUELO_SLAM
			)
		end

		if not faseDescenso and tiempo >= TIEMPO_PEGADO_CABEZA then
			faseDescenso = true
			tiempo = 0
		end

		if not faseDescenso then
			rootPart.CFrame = CFrame.new(
				posicionPredicha.X, alturaEntrada, posicionPredicha.Z
			)
			rootPart.AssemblyLinearVelocity = Vector3.new(
				velocidadObjetivo.X, -20, velocidadObjetivo.Z
			)
			return
		end

		local diferenciaXZ = Vector3.new(
			posicionPredicha.X - rootPart.Position.X, 0,
			posicionPredicha.Z - rootPart.Position.Z
		)

		if tiempo < TIEMPO_GUIADO_DESCENSO_SLAM
			and diferenciaXZ.Magnitude <= DISTANCIA_MAX_CORRECCION_SLAM then
			rootPart.CFrame = CFrame.new(
				posicionPredicha.X, rootPart.Position.Y, posicionPredicha.Z
			)
			rootPart.AssemblyLinearVelocity = Vector3.new(
				velocidadObjetivo.X, VELOCIDAD_DESCENSO_SLAM, velocidadObjetivo.Z
			)
			return
		end

		conexion:Disconnect()
		rootPart.AssemblyLinearVelocity = Vector3.new(
			velocidadObjetivo.X, VELOCIDAD_DESCENSO_SLAM, velocidadObjetivo.Z
		)
		isSlamming = false
	end)

	table.insert(_conns, conexion)
end

local function AplastarContraElSuelo()
	if isSlamming or not rootPart or not humanoid or not _isActive then
		return
	end

	if V4D.Activo() then return end

	if not EnElAire() then return end

	local estabaVolando = isFloating
	local objetivo = BuscarObjetivoDebajo()

	if objetivo then
		if not estabaVolando then return end

		isSlamming = true
		CancelarSuspension()
		DetenerAnimacionesCustom(0.1)

		if mega.agarre then
			SoltarAgarre()
		end

		isFloating = false
		ApagarFuerzas()
		FX.Cancelar()

		PegarALaCabeza(objetivo)
		return
	end

	local suelo, hayJugador = BuscarSueloSeguro(rootPart, character)

	if hayJugador or not suelo then return end

	local altura = rootPart.Position.Y - suelo.Y

	if altura < ALTURA_MIN_EPICA then return end

	isSlamming = true
	CancelarSuspension()
	DetenerAnimacionesCustom(0.1)

	if mega.agarre then
		SoltarAgarre()
	end

	if mega.activo then
		TerminarMega()
	end

	isFloating = false
	ApagarFuerzas()
	FX.Cancelar()

	pcall(FX.CaidaMega, rootPart.Position, suelo, altura)

	if not CaidaEpica(altura, suelo) then
		isSlamming = false
	end
end

local function LimpiarConexionesPersonaje()
	for _, c in ipairs(_charConns) do
		if c.Disconnect then
			c:Disconnect()
		end
	end

	table.clear(_charConns)
end

function GH.CargarAnimaciones()
	animVuelo = LoadAnim("rbxassetid://85623478299098", Enum.AnimationPriority.Action2, true)
	animReSalto = LoadAnim("rbxassetid://75312251819975", Enum.AnimationPriority.Action3, false)
	animImpacto = LoadAnim("rbxassetid://127236244922151", Enum.AnimationPriority.Action4, false)
	animDespertar = LoadAnim("rbxassetid://83644153292302", Enum.AnimationPriority.Action4, false)
end

local function SetupCharacter(newCharacter)
	estadosPrevios = {}
	LimpiarConexionesPersonaje()
	Pose.Destruir()
	DestruirFuerzas()
	FX.Cancelar()

	character = newCharacter
	humanoid = character:WaitForChild("Humanoid", 3)
	rootPart = character:WaitForChild("HumanoidRootPart", 3)

	if not humanoid or not rootPart then return end

	animator = humanoid:WaitForChild("Animator", 3)

	if animator then
		GH.CargarAnimaciones()

		Pose.Cargar()
	end

	GH.externo = false
	GH.guard.joints = nil
	GH.guard.ultPos = nil
	GH.guard.estableDesde = nil

	mega.activo = false
	mega.agarre = nil

	CrearFuerzas()

	isFloating = false
	isSlamming = false
	isHoldingSpace = false
	GH.holdTimer = 0
	GH.tSuelo = 0
	GH.despegado = true
	estabaSuspendido = false
	tokenAterrizaje += 1
	seguimiento.enAire = false
	seguimiento.habilidad = false
	dash.fin = 0
	dash.buffer = 0
	ascenso.dur = 0
	GH.megaUp.activo = false
	GH.megaUp.t = 0

	local lastHealth = humanoid.Health

	table.insert(_charConns, humanoid.HealthChanged:Connect(function(health)
		if health < lastHealth then
			lastDamageTime = tick()
			Pose.DetenerBloqueo(0.1)
		end

		lastHealth = health
	end))

	table.insert(_charConns, humanoid.Died:Connect(function()
		isFloating = false
		GH.FinMegaSubida()
		Pose.Apagar(0)
		ApagarFuerzas()
		FX.Cancelar()
	end))
end

local paramsSuelo = RaycastParams.new()
paramsSuelo.FilterType = Enum.RaycastFilterType.Exclude
paramsSuelo.RespectCanCollide = true

function GH.EstaEnElSuelo()
	if not humanoid or not rootPart or not character then return false end

	if rootPart.AssemblyLinearVelocity.Y > 6 then return false end

	local alcance = math.max(humanoid.HipHeight + rootPart.Size.Y / 2, 3) + 0.6

	return workspace:Raycast(rootPart.Position, Vector3.new(0, -alcance, 0), ParamsPersonaje()) ~= nil
end

function GH.TiempoRequerido()
	local ahora = tick()

	if ahora - lastDamageTime <= 3 then
		return GH.TIEMPO_ACTIVAR_HERIDO
	elseif ahora - GH.lastSlamEndTime <= 1.5 then
		return GH.TIEMPO_ACTIVAR_TRAS_SLAM
	end

	return GH.TIEMPO_ACTIVAR
end

function GH.FinMegaSubida()
	local mu = GH.megaUp

	mu.t = 0

	if mu.activo then
		mu.activo = false
		FX.MegaSubidaFin()
	end
end

-- v11: con el vuelo activo, mantener Space sube (como en Fly); pasado TIEMPO_MEGA_SUBIDA se activa el
-- mega turbo hacia arriba mientras Space siga pulsado. No hay salto ni impulso al pulsar Space.
function GH.PasoMegaSubida(dt)
	local mu = GH.megaUp

	
	local libre = isFloating and isHoldingSpace and not isSlamming
		and not mega.activo and mega.agarre == nil
		and UserInputService:GetFocusedTextBox() == nil
		and not EstaSuspendido()

	if not libre then
		GH.FinMegaSubida()
		FX.Cancelar()

		return
	end

	if mu.activo then
		FX.Cancelar()

		return
	end

	mu.t = mu.t + dt

	local req = math.max(GH.TIEMPO_MEGA_SUBIDA, 0.1)

	if mu.t >= req then
		mu.activo = true

		FX.Cancelar()

		local v = rootPart.AssemblyLinearVelocity

		rootPart.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, GH.VEL_MEGA_SUBIDA * 0.6), v.Z)

		FX.MegaSubidaInicio()

		return
	end

	local inicio = math.min(math.max(req * GH.INICIO_VISUAL_FRACCION, GH.INICIO_VISUAL_MIN), req * 0.8)

	if mu.t > inicio then
		FX.Cargar(((mu.t - inicio) / (req - inicio)) ^ 1.6)
	else
		FX.Cancelar()
	end
end

local function ActivarAntigravedad(estilo)
	if isFloating or not (rootPart and humanoid) then return end

	isFloating = true
	GH.FinMegaSubida()
	GH.holdTimer = 0
	GH.tSuelo = 0
	FX.Cancelar()

	if estilo == "fly" then
		-- v10: activacion igual que enableFlight de Fly: queda flotando donde esta, sin impulso de
		-- despegue ni animacion de arranque (la pose de vuelo entra con fundido). Mantener Space
		-- sigue usando el despegue de Gravity Paradox (mas abajo).
		GH.despegado = not GH.EstaEnElSuelo()
		ascenso.dur = 0

		FX.Liberar()
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		EncenderFuerzas()
		Pose.Entrar()

		return
	end

	GH.despegado = true

	local herido = tick() - lastDamageTime <= 3
	local moveDir = humanoid.MoveDirection

	FX.Liberar()
	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	EncenderFuerzas()
	Pose.Entrar()

	local vDespegue = IniciarAscenso(ALTURA_DESPEGUE, TIEMPO_ASCENSO_DESPEGUE)

	rootPart.AssemblyLinearVelocity = Vector3.new(
		moveDir.X * IMPULSO_EXPLOSIVO_XZ,
		vDespegue,
		moveDir.Z * IMPULSO_EXPLOSIVO_XZ
	)

	local animActiva = (herido and animDespertar) or animVuelo

	if animActiva then
		animActiva:Play(0.1)
		GH.SuavizarFinal(animActiva)
		Pose.Activacion(animActiva, herido and 0.73 or (TIEMPO_ASCENSO_DESPEGUE + 0.2))
	end
end

local function DesactivarVuelo(frenar)
	if not isFloating then return end

	isFloating = false
	GH.FinMegaSubida()
	GH.holdTimer = 0
	GH.tSuelo = 0
	GH.despegado = true

	if mega.agarre then
		SoltarAgarre()
	end

	if mega.activo then
		TerminarMega()
	end

	ApagarFuerzas()
	FX.Cancelar()
	DetenerAnimacionesCustom(GH.FADE_SALIDA)

	if humanoid and humanoid.Health > 0 then
		pcall(function()
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end)
	end

	if frenar and rootPart then
		-- v10: igual que disableFlight de Fly: unos frames frenando X/Z para no salir disparado
		local raiz = rootPart
		local frames = 0
		local conexion

		conexion = RunService.Heartbeat:Connect(function()
			frames += 1

			if isFloating or not _isActive or not raiz.Parent or frames > GH.FRENO_SALIDA_FRAMES then
				conexion:Disconnect()

				return
			end

			local v = raiz.AssemblyLinearVelocity

			if EsFinito(v) then
				raiz.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0)
			end
		end)
	end
end

-- v12: al apagar el vuelo con la tecla a ALTURA_CAIDA_EPICA_APAGAR studs o mas del suelo, en vez de caer normal se
-- ejecuta la caida epica de v5 (lineas de caida + descenso al suelo + aterrizaje epico). Devuelve true si la ejecuto.
function GH.CaidaEpicaAlApagar()
	if GH.ALTURA_CAIDA_EPICA_APAGAR <= 0 then return false end
	if isSlamming or not isFloating or not (rootPart and humanoid and character) or not _isActive then return false end
	if humanoid.Health <= 0 or V4D.Activo() then return false end

	local suelo, hayJugador = BuscarSueloSeguro(rootPart, character)

	if hayJugador or not suelo then return false end

	local altura = rootPart.Position.Y - suelo.Y

	if altura < GH.ALTURA_CAIDA_EPICA_APAGAR or altura < ALTURA_MIN_EPICA then return false end

	isSlamming = true
	isFloating = false
	GH.FinMegaSubida()
	GH.holdTimer = 0
	GH.tSuelo = 0
	GH.despegado = true

	CancelarSuspension()
	DetenerAnimacionesCustom(0.1)

	if mega.agarre then
		SoltarAgarre()
	end

	if mega.activo then
		TerminarMega()
	end

	ApagarFuerzas()
	FX.Cancelar()

	pcall(FX.CaidaMega, rootPart.Position, suelo, altura)

	if not CaidaEpica(altura, suelo) then
		-- sin caida epica: cae normal
		isSlamming = false

		pcall(function()
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end)
	end

	return true
end

local function AlternarVuelo()
	if isSlamming or not (rootPart and humanoid) or humanoid.Health <= 0 then return end

	if isFloating then
		if GH.DESACTIVAR_APLASTA then
			AplastarContraElSuelo()

			if isFloating and not isSlamming then
				DesactivarVuelo(true)
			end
		else
			-- v12: desde 45 studs o mas -> caida epica; si no, apagar directo (v10, como Fly)
			if not GH.CaidaEpicaAlApagar() then
				DesactivarVuelo(true)
			end
		end
	else
		if EstaSuspendido() then
			CancelarSuspension()
		end

		ActivarAntigravedad("fly")
	end
end

-- =====================================================================
-- v16: GUARDIAN DE INTEGRIDAD. El sistema de vuelo no tenia forma de saber cuando el juego toma el control del
-- personaje (animacion de kill/agarre, joints rotos o reconstruidos, personaje anclado, sentado, pegado a otro
-- jugador...). Seguia empujando con LinearVelocity/AlignOrientation y reescribiendo el CFrame (anti-volteo) mientras
-- el juego lo movia, y despues reanudaba con joints/pistas/estado viejos: el personaje se volvia loco.
-- Ahora:
--   1) cada INTEGRIDAD_INTERVALO se comprueba que el personaje este completo y bajo tu control;
--   2) si no lo esta, el vuelo CEDE el control (fuerzas, gyro y poses apagados, sin tocar CFrame ni velocidad);
--   3) solo cuando el personaje lleva REPARACION_ESTABLE segundos integro se hace una REPARACION COMPLETA:
--      referencias, animaciones, poses, fuerzas, estado del humanoide y suavizados se reconstruyen y se reanuda.
-- =====================================================================
GH.externo = false
GH.INTEGRIDAD_INTERVALO = 0.2
GH.REPARACION_ESTABLE = 0.35
GH.UMBRAL_TELEPORTE = 50
GH.guard = { acc = 0, estableDesde = nil, ultPos = nil, joints = nil, motivo = nil }

function GH.RegistrarJoints()
	local lista = {}

	if character then
		for _, d in ipairs(character:GetDescendants()) do
			if d:IsA("Motor6D") and d.Part0 and d.Part1 and d.Parent and d.Parent.Parent == character then
				lista[#lista + 1] = { nombre = d.Name, padre = d.Parent.Name, j = d }
			end
		end
	end

	GH.guard.joints = lista
end

-- devuelve nil si todo esta bien, o el motivo por el que el personaje no esta integro / bajo control
function GH.Integridad()
	if not (character and character.Parent and humanoid and humanoid.Parent == character
		and rootPart and rootPart.Parent == character) then
		return "personaje"
	end

	if humanoid.Health <= 0 then return nil end

	if character:FindFirstChild("HumanoidRootPart") ~= rootPart then return "raiz" end
	if rootPart.Anchored then return "anclado" end
	if humanoid.PlatformStand or humanoid.Sit then return "estado" end

	local st = humanoid:GetState()

	if st == Enum.HumanoidStateType.Seated or st == Enum.HumanoidStateType.Physics
		or st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown then
		return "estado"
	end

	if humanoid:FindFirstChildOfClass("Animator") ~= animator then return "animator" end

	-- joints: todos los Motor6D del rig deben existir y seguir uniendo partes del personaje
	local joints = GH.guard.joints

	if not joints then
		GH.RegistrarJoints()
		joints = GH.guard.joints
	end

	for i = 1, #joints do
		local e = joints[i]
		local j = e.j

		if not (j and j.Parent and j.Parent.Parent == character) then
			local padre = character:FindFirstChild(e.padre)

			j = padre and padre:FindFirstChild(e.nombre)
			e.j = j
		end

		if not (j and j:IsA("Motor6D") and j.Part0 and j.Part1
			and j.Part0:IsDescendantOf(character) and j.Part1:IsDescendantOf(character)) then
			return "joints"
		end
	end

	-- pegado a otro personaje (agarre / animacion de kill del juego). v19: recorre el ensamble entero, asi que
	-- solo se revisa una de cada 3 comprobaciones (~0.6 s)
	GH.guard.nUnido = (GH.guard.nUnido or 0) + 1

	if GH.guard.nUnido % 3 == 0 then
		for _, parte in ipairs(rootPart:GetConnectedParts(true)) do
			if not parte:IsDescendantOf(character) then
				local m = parte:FindFirstAncestorOfClass("Model")

				if m and m:FindFirstChildOfClass("Humanoid") then
					return "unido"
				end
			end
		end
	end

	-- el juego reactivo los estados de suelo: se vuelven a bloquear
	if humanoid:GetStateEnabled(Enum.HumanoidStateType.Running) then
		BloquearEstadosSuelo()
	end

	return nil
end

-- Resincroniza solo los suavizados (teletransporte): sin reconstruir nada
function GH.ResetSuavizados()
	GH.cz.sync = false
	vuelo.wish = Vector3.zero
	vuelo.rampa = 0
	vuelo.ult = 0
	dash.ult = tick()
	GH.gyroYaw = nil
	GH.gyroPitch = nil
	GH.pitchMov = nil
	GH.gUY = nil
	GH.aimSuave = nil
	GH.yawSuave = nil

	if rootPart and rootPart.Parent then
		rootPart.AssemblyAngularVelocity = Vector3.zero
	end
end

-- REPARACION COMPLETA. Devuelve true si el vuelo pudo reanudarse.
function GH.Reparar()
	local g = GH.guard

	g.estableDesde = nil
	g.joints = nil
	g.ultPos = nil

	local ch = player.Character

	if not ch or ch ~= character then return false end

	local hum = ch:FindFirstChildOfClass("Humanoid")
	local raiz = ch:FindFirstChild("HumanoidRootPart")

	if not (hum and raiz) or hum.Health <= 0 then return false end

	humanoid, rootPart = hum, raiz
	animator = hum:FindFirstChildOfClass("Animator")

	-- impulsos y estados internos viejos
	if mega.agarre then SoltarAgarre() end
	if mega.activo then TerminarMega() end

	dash.fin = 0
	dash.buffer = 0
	dash.inerciaFin = 0
	ascenso.dur = 0
	GH.FinMegaSubida()
	FX.Cancelar()

	-- animaciones y poses: se descartan las viejas (restaura el C0 del joint si seguia vivo) y se cargan de cero
	local viejas = { animVuelo, animReSalto, animImpacto, animDespertar }

	for i = 1, 4 do
		local t = viejas[i]

		if t then
			pcall(function()
				t:Stop(0)
				t:Destroy()
			end)
		end
	end

	animVuelo, animReSalto, animImpacto, animDespertar = nil, nil, nil, nil

	Pose.Destruir()

	if animator then
		pcall(GH.CargarAnimaciones)
		Pose.Cargar()
	end

	-- fuerzas nuevas (attachments, LinearVelocity, VectorForce y gyro)
	estadosPrevios = {}
	CrearFuerzas()
	GH.ResetSuavizados()

	rootPart.AssemblyLinearVelocity = Vector3.zero

	pcall(function()
		humanoid.PlatformStand = false
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end)

	BloquearEstadosSuelo()

	GH.externo = false
	GH.guard.motivo = nil

	return true
end

function GH.Guardian(dt)
	local g = GH.guard

	if not isFloating then
		GH.externo = false
		g.estableDesde = nil
		g.ultPos = nil

		return
	end

	-- el modo 4D mueve a proposito el personaje real lejos (usa un clon): no es una intervencion del juego
	if V4D.Activo() then
		g.ultPos = nil

		return
	end

	-- teletransporte (el juego reposiciono al personaje): se resincronizan los suavizados y se anula el giro
	if not GH.externo and rootPart and rootPart.Parent and mega.agarre == nil then
		local pos = rootPart.Position

		if g.ultPos then
			local rap = rootPart.AssemblyLinearVelocity.Magnitude

			if (pos - g.ultPos).Magnitude > GH.UMBRAL_TELEPORTE + rap * math.clamp(dt, 1 / 60, 0.1) * 4 then
				GH.ResetSuavizados()
			end
		end

		g.ultPos = pos
	end

	g.acc += dt

	if g.acc < GH.INTEGRIDAD_INTERVALO then return end

	g.acc = 0

	local motivo = GH.Integridad()

	if motivo then
		g.estableDesde = nil

		if not GH.externo then
			GH.externo = true
			g.motivo = motivo
			g.ultPos = nil
		end

		return
	end

	if GH.externo then
		local ahora = tick()

		g.estableDesde = g.estableDesde or ahora

		if ahora - g.estableDesde >= GH.REPARACION_ESTABLE then
			if not GH.Reparar() then
				g.estableDesde = nil
			end
		end
	end
end

-- FOV: un unico dueno. Se guarda el FOV original al empezar el efecto y siempre se escribe original + extra
-- (nunca se suma sobre lo ya sumado). Corre cada frame, asi que se retira en cuanto dejas de ir rapido.
function GH.FovSoltar()
	local z = GH.cz

	if (z.fovOff or 0) > 0 and z.fovCam then z.fovCam.FieldOfView = z.fovBase end

	z.fovOff, z.fovBase, z.fovCam = 0, nil, nil
end

function GH.FovPaso(dt)
	local C, z = GH.CAZA, GH.cz
	local cam = workspace.CurrentCamera

	if not cam then return end
	if z.fovCam and z.fovCam ~= cam then GH.FovSoltar() end

	local meta = 0

	if _isActive and humanoid and humanoid.Health > 0 and GH.CazaControl() and not EstaSuspendido() then
		meta = C.FOV_EXTRA * math.clamp((z.speed - C.VEL_CRUCERO) / (C.VEL_MAX - C.VEL_CRUCERO), 0, 1)
	end

	local extra = z.fovOff or 0

	if extra == 0 then
		if meta <= 0 then return end

		z.fovBase, z.fovCam = cam.FieldOfView, cam
	end

	local rapidez = meta > extra and C.FOV_RATE or C.FOV_RATE * 2 -- se va mas rapido de lo que entra

	extra += (meta - extra) * (1 - math.exp(-rapidez * math.clamp(dt, 1 / 240, 0.1)))

	if meta <= 0 and extra < 0.1 then extra = 0 end

	z.fovOff = extra
	cam.FieldOfView = z.fovBase + extra
end

-- SALIDA DEL VUELO: el cuerpo tiene que quedar como antes de volar. Solo actua cuando ya NO vuelas.
local function CuerpoLibre()
	return humanoid and humanoid.Parent and humanoid.Health > 0 and rootPart and rootPart.Parent
		and not (rootPart.Anchored or humanoid.PlatformStand or humanoid.Sit or GH.externo)
end

-- El vuelo dejaba la raiz inclinada/alabeada (y girando): al pisar, el Humanoid se enderezaba a trompicones
-- y resbalabas de lado. Se conserva el giro, se quita la inclinacion y el giro residual.
function GH.Enderezar()
	if not CuerpoLibre() then return end

	local cf = rootPart.CFrame
	local plano = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)

	if cf.UpVector.Y < 0.999 and plano.Magnitude > 0.05 then
		rootPart.CFrame = CFrame.lookAt(cf.Position, cf.Position + plano.Unit)
	end

	rootPart.AssemblyAngularVelocity = Vector3.zero
end

function GH.PasoSalida()
	local volando = isFloating or isSlamming

	if volando then
		GH.volaba, GH.salida = true, nil

		return
	end

	if GH.volaba then
		GH.volaba, GH.salida = false, tick()
		GH.Enderezar()
	end

	-- un instante despues (cuando termino el fundido de la pose) se comprueba que nada quedo cambiado
	if not GH.salida or tick() - GH.salida < 0.8 then return end

	GH.salida = nil

	if not CuerpoLibre() then return end

	GH.GiroApagar()

	-- RootJoint en su sitio (desplazado mueve el centro de masa), salvo que otro script lo este usando
	local guardado = ENV.AFO_GP_C0_ORIGINAL
	local ghost = character and character:FindFirstChild("DodgeAnim_Ghost")

	if guardado and guardado.joint and guardado.joint.Parent == rootPart
		and not (ghost and ghost.Value) and rawget(ENV, "AFO_FLYSTATE") ~= true then
		guardado.joint.C0 = guardado.c0
	end
end

function M.Start(Keys)
	if Keys then
		_keys = Keys
	end

	if _isActive then return end
	-- Solo una instancia a la vez: la anterior se detiene (restaura el joint y sus conexiones)
	local anterior = ENV.AFO_GP_INSTANCIA

	if anterior and anterior ~= M then
		pcall(anterior.Stop)
	end

	ENV.AFO_GP_INSTANCIA = M

	_isActive = true

	table.clear(_conns)

	isHoldingSpace = false
	GH.holdTimer = 0
	GH.tSuelo = 0
	isFloating = false
	isSlamming = false
	estabaSuspendido = false

	FX.Iniciar()

	ENV.AFO_GRAVITYPARADOX_API = {
		IsActive = function()
			return _isActive
		end,
		IsFloating = function()
			return isFloating
		end,

		IsDriving = function()
			return (isFloating and not EstaSuspendido()) or mega.activo or mega.agarre ~= nil
		end,
		IsMegaImpulse = function()
				return mega.activo or mega.agarre ~= nil
		end,
		GetSettings = function()
			return AJUSTES
		end,
		GetSetting = function(id)
			for _, a in ipairs(AJUSTES) do
				if a.id == id then return a.get() end
			end
			return nil
		end,
		SetSetting = function(id, valor)
			for _, a in ipairs(AJUSTES) do
				if a.id == id then
					if a.tipo == "bool" then
						a.set(valor == true)
					else
						local n = tonumber(valor)
						if not n then return false end
						a.set(math.clamp(n, a.min or n, a.max or n))
					end
					return true
				end
			end
			return false
		end,
	}

	if player.Character then
		SetupCharacter(player.Character)
	end

	local charAddedConn = player.CharacterAdded:Connect(function(newChar)
		if _isActive then
			SetupCharacter(newChar)
		end
	end)

	table.insert(_conns, charAddedConn)

	local inputBeganConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or not humanoid or not rootPart then return end

		local kc = input.KeyCode

		if kc == Enum.KeyCode.Space then
			GH.CazaToque(kc)
			isHoldingSpace = true

			-- v11: con el vuelo activo Space ya NO da un salto: se mantiene para subir y, pasado
			-- TIEMPO_MEGA_SUBIDA, se activa el mega turbo hacia arriba (como en Fly)
			GH.FinMegaSubida()

			if EstaSuspendido() and not GH.externo then
				CancelarSuspension()

				isFloating = true
				EncenderFuerzas()
			end
		elseif kc == TECLA_VUELO then
			AlternarVuelo()
		elseif kc == TECLA_DASH then
			if not EstaSuspendido() then
				IniciarDash(TipoDashPorTeclas())
			end
		elseif kc == GH.TECLA_BLOQUEO then
			Pose.IniciarBloqueo()
		elseif kc == GH.CAZA.TECLA_ALTERNAR then
			GH.CazaAlternar()
		elseif kc == Enum.KeyCode.A or kc == Enum.KeyCode.D or kc == Enum.KeyCode.S or kc == Enum.KeyCode.LeftControl then
			GH.CazaToque(kc)

		elseif kc == Enum.KeyCode.W then

			GH.CazaToqueW()
		end
	end)

	table.insert(_conns, inputBeganConn)

	local inputEndedConn = UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == GH.TECLA_BLOQUEO then
			Pose.DetenerBloqueo(0)
		end

		if input.KeyCode == Enum.KeyCode.W then
			GH.cz.postcomb = false
		end

		if input.KeyCode == Enum.KeyCode.Space then
			GH.FinMegaSubida()
			isHoldingSpace = false
			GH.holdTimer = 0
			GH.tSuelo = 0
		end
	end)

	table.insert(_conns, inputEndedConn)

	table.insert(_conns, UserInputService.WindowFocusReleased:Connect(function()
		GH.FinMegaSubida()
		isHoldingSpace = false
		GH.holdTimer = 0
		GH.tSuelo = 0
	end))

	local renderConn = RunService.RenderStepped:Connect(function(dt)

		FX.Render(dt)

		GH.FovPaso(dt)

		GH.PasoSalida()

		GH.ActualizarMira(dt)

		if GH.slamPrev and not isSlamming then
			GH.lastSlamEndTime = tick()
		end

		GH.slamPrev = isSlamming


		if _isActive then
			RastrearAterrizaje()
			MegaPaso(dt)
		end


		Pose.Actualizar(dt)

		if not _isActive or isSlamming or not humanoid or not rootPart or not humanoid.Parent then
			return
		end

		-- v16: Space "atascado" (se solto con la ventana sin foco, etc.): disparaba la mega subida sin pulsar nada
		if isHoldingSpace and not UserInputService:IsKeyDown(Enum.KeyCode.Space) then
			GH.FinMegaSubida()
			isHoldingSpace = false
			GH.holdTimer = 0
			GH.tSuelo = 0
		end

		GH.Guardian(dt)

		local suspendido = EstaSuspendido()

		if suspendido ~= estabaSuspendido then
			estabaSuspendido = suspendido

			if suspendido then
				ApagarFuerzas()
				FX.Cancelar()
			elseif isFloating then
				EncenderFuerzas()
			end
		end

		if suspendido then
			if not isHoldingSpace then
				GH.holdTimer = 0
			end

			return
		end

		-- aterrizaje automatico (v11: DESACTIVADO por defecto: el vuelo SOLO se apaga con la tecla de vuelo)
		if isFloating and GH.AUTO_ATERRIZAR then
			if not GH.despegado and not GH.EstaEnElSuelo() then
				GH.despegado = true
			end

			if GH.despegado and not mega.agarre and not mega.activo and tick() >= dash.sinSuelo and GH.EstaEnElSuelo() then
				GH.tSuelo += dt

				if GH.tSuelo > 0.08 then
					GH.tSuelo = 0
					DesactivarVuelo()
				end
			else
				GH.tSuelo = 0
			end
		end

		-- mantener Space: carga el efecto y activa el vuelo al cumplir el tiempo
		if isHoldingSpace then
			if not isFloating then
				GH.holdTimer += dt

				local requerido = GH.TiempoRequerido()

				if GH.holdTimer > requerido then
					ActivarAntigravedad()
				else
					local inicio = math.min(
						math.max(requerido * GH.INICIO_VISUAL_FRACCION, GH.INICIO_VISUAL_MIN),
						requerido * 0.8
					)

					if GH.holdTimer > inicio then
						FX.Cargar(((GH.holdTimer - inicio) / (requerido - inicio)) ^ 1.6)
					end
				end
			end
		elseif not isFloating then
			GH.holdTimer = 0
			FX.Cancelar()
		end

		if isFloating then
			GH.PasoMegaSubida(dt)
		end

		if isFloating then
			ActualizarFuerzas()

			if GH.CazaControl() then
				GH.CazaOrientar(dt)
				GH.CazaVisual(dt)
			else
				GH.CazaPerder()
				GH.ActualizarGiro(dt)
			end
		end

	end)

	table.insert(_conns, renderConn)
end

function M.Stop()
	if not _isActive then return end
	_isActive = false

	for _, c in ipairs(_conns) do
		if c.Disconnect then
			c:Disconnect()
		end
	end

	table.clear(_conns)
	LimpiarConexionesPersonaje()
	GH.FovSoltar()

	ENV.AFO_GRAVITYPARADOX_API = nil
	GH.externo = false
	mega.activo = false
	mega.agarre = nil
	dash.fin = 0

	DetenerAnimacionesCustom(0)
	Pose.Destruir()
	RestaurarEstadosSuelo()
	DestruirFuerzas()
	FX.Destruir()
	GH.megaUp.activo = false
	GH.megaUp.t = 0
	tokenAterrizaje += 1
	DetenerSacudida()

	isHoldingSpace = false
	GH.holdTimer = 0
	GH.tSuelo = 0
	if isFloating or isSlamming or GH.salida then GH.Enderezar() end

	GH.volaba, GH.salida = false, nil

	isFloating = false
	isSlamming = false
	estabaSuspendido = false

	if rootPart and character and character.Parent then
		local velActual = rootPart.AssemblyLinearVelocity

		rootPart.AssemblyLinearVelocity = Vector3.new(
			velActual.X,
			math.min(velActual.Y, 0),
			velActual.Z
		)
	end
end

function M.SetKey(kc)
	local api = ObtenerSuspension()

	if api and api.SetKey then
		api.SetKey(kc)
	end
end

function M.IsActive()
	return _isActive
end

-- =====================================================================
-- v26: COMBATE AEREO
--   Sin teclas       : clavado en el aire como una piedra
--   W / S / A / D    : moverte. Con lock, W va directo al objetivo y se detiene a distancia de golpe
--   Space / Ctrl     : subir / bajar.  Mantener Space = mega turbo hacia arriba
--   Doble A / D      : dash lateral dirigible (con lock: rodea al rival)
--   Doble W          : postcombustion
-- =====================================================================
;(function()
	-- al inclinarte, el Humanoid entraba en FallingDown y el guardian apagaba la antigravedad
	table.insert(estadosVuelo, Enum.HumanoidStateType.FallingDown)

	local integridadBase = GH.Integridad
	local ultimoMotivo

	GH.Integridad = function()
		if humanoid and humanoid:GetState() == Enum.HumanoidStateType.FallingDown then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end

		local motivo = integridadBase()

		if motivo and motivo ~= ultimoMotivo then warn("[GravityParadox] vuelo cedido: " .. motivo) end
		ultimoMotivo = motivo

		return motivo
	end

	local S = {
		VEL_TOQUE = 120,          -- velocidad al empezar a pulsar
		VEL_COMBATE = 210,        -- velocidad manteniendo la tecla
		VEL_POSTCOMB = 380,
		ARRANQUE = 0.06,          -- segundos hasta la velocidad completa
		ZONA_MUERTA_PITCH = 28,   -- grados: mirar arriba/abajo menos que esto NO te mueve en vertical
		DIST_GOLPE = 4.5,         -- con lock, W se detiene a esta distancia
		ALCANCE_LOCK = 200,       -- maniobras y orientacion sobre el objetivo hasta esta distancia
		ANCLA_FUERZA = 25,
		ANCLA_SOLTAR = 2,      -- si te separas mas que esto, el ancla se toma de nuevo
		ANCLA_VEL_MAX = 20,    -- tope de la correccion: el ancla nunca puede lanzarte
		GIRO = 45,
		MANIOBRA_DUR = 0.18,
		MANIOBRA_ENFRIAR = 0.35,
		DOBLE_TOQUE = 0.25,
	}

	local Y = Vector3.yAxis
	local ancla, tEntrada, ult = nil, nil, 0
	local maniobra, listo = nil, 0
	local toques = {}
	local yaw, pitch, roll = nil, 0, 0

	local function tecla(k)
		return UserInputService:GetFocusedTextBox() == nil and UserInputService:IsKeyDown(Enum.KeyCode[k])
	end

	local function eje(mas, menos)
		return (tecla(mas) and 1 or 0) - (tecla(menos) and 1 or 0)
	end

	local function horizontal(v, respaldo)
		local h = Vector3.new(v.X, 0, v.Z)

		return h.Magnitude > 0.01 and h.Unit or respaldo
	end

	local function objetivoLock()
		local t = ObtenerObjetivoLock()

		if t and (t.Position - rootPart.Position).Magnitude <= S.ALCANCE_LOCK then return t end

		return nil
	end

	-- "adelante" y "derecha" de combate. Con lock = hacia el rival. Sin lock = mira con zona muerta vertical
	local function ejes()
		local aim = GH.DireccionMira() or rootPart.CFrame.LookVector
		local plano = horizontal(aim, GH.yawSuave or Vector3.zAxis)
		local t = objetivoLock()
		local fwd, dist

		if t then
			local d = t.Position - rootPart.Position

			dist = d.Magnitude
			fwd = dist > 0.1 and d.Unit or plano
			plano = horizontal(d, plano)
		else
			local p = math.asin(math.clamp(aim.Y, -1, 1))
			local zona, maximo = math.rad(S.ZONA_MUERTA_PITCH), math.rad(85)
			local e = math.sign(p) * math.clamp((math.abs(p) - zona) / (maximo - zona), 0, 1) * maximo

			fwd = plano * math.cos(e) + Y * math.sin(e)
		end

		local derecha = plano:Cross(Y)
		if GH.camLibre and not t then derecha = workspace.CurrentCamera.CFrame.RightVector end

		return fwd, derecha, t, dist
	end

	GH.DirDash = function(tipo)
		local fwd, derecha = ejes()

		if tipo == "adelante" then return fwd end
		if tipo == "atras" then return -fwd end

		return tipo == "izq" and -derecha or derecha -- laterales siempre 100 % horizontales
	end

	local function teclasDir()
		local fwd, derecha = ejes()

		return fwd * eje("W", "S") + derecha * eje("D", "A") + Y * eje("Space", "LeftControl")
	end

	GH.DashGuiado = function(tipo)
		local base = GH.DirDash(tipo) -- sigue la camara (o al rival con lock) en cada frame
		local d = base * 0.6 + teclasDir() -- tus teclas mandan: curvar, subir, bajar o invertir

		return d.Magnitude > 0.05 and d.Unit or base
	end

	local function suave(s)
		return 1 - (1 - s) ^ 3
	end

	GH.CazaToque = function(kc)
		if not GH.CazaControl() or UserInputService:GetFocusedTextBox() then return end
		if kc ~= Enum.KeyCode.A and kc ~= Enum.KeyCode.D then return end

		local clave = kc.Name
		local ahora = tick()

		if ahora - (toques[clave] or 0) < S.DOBLE_TOQUE then
			toques[clave] = 0
			IniciarDash(clave == "A" and "izq" or "der")
		else
			toques[clave] = ahora
		end
	end

	GH.CazaVelocidad = function()
		local z = GH.cz
		if not z.sync then GH.CazaSync() end

		local ahora = tick()
		local dt = math.clamp(ahora - ult, 1 / 240, 1 / 30)

		if ahora - ult > 0.1 then -- veniamos de un dash, agarre, etc.
			ancla, tEntrada = nil, nil
			if maniobra and ahora - maniobra.t0 > S.MANIOBRA_DUR then maniobra = nil end
		end

		ult = ahora
		vuelo.ult = ahora

		local fwd, derecha, t, dist = ejes()
		local v

		if maniobra then
			local s = math.clamp((ahora - maniobra.t0) / S.MANIOBRA_DUR, 0, 1)

			ancla, tEntrada = nil, nil
			maniobra.extra = (maniobra.extra or Vector3.zero) + teclasDir() * (S.VEL_COMBATE * 0.6 * dt)
			v = (maniobra.ruta(s) + maniobra.extra - rootPart.Position) / dt
			if v.Magnitude > 1200 then v = v.Unit * 1200 end

			if s >= 1 then
				maniobra = nil
				v = Vector3.zero
			end
		else
			local frente = eje("W", "S")
			if t and frente > 0 and dist <= S.DIST_GOLPE then frente = 0 end

			local subir = eje("Space", "LeftControl")
			if subir == 0 and tecla("RightControl") then subir = -1 end

			local dir = fwd * frente + derecha * eje("D", "A") + Y * subir
			local megaUp = GH.megaUp.activo and tecla("Space")

			if megaUp or dir.Magnitude > 0.01 then
				ancla = nil
				tEntrada = tEntrada or ahora

				local k = math.clamp((ahora - tEntrada) / S.ARRANQUE, 0, 1)
				local rap = S.VEL_TOQUE + (S.VEL_COMBATE - S.VEL_TOQUE) * k
				if z.postcomb and tecla("W") then rap = S.VEL_POSTCOMB end

				if megaUp then
					v = horizontal(fwd * frente + derecha * eje("D", "A"), Vector3.zero) * rap + Y * GH.VEL_MEGA_SUBIDA
				else
					v = dir.Unit * rap

					-- no atravesar al rival al llegar
					if t and frente > 0 then v = v.Unit * math.min(rap, (dist - S.DIST_GOLPE) / dt * 0.5 + 20) end
				end
			else
				local pos = rootPart.Position

				if V4D.Activo() then
					-- con el clon 4D el cuerpo real vuelve cada frame a SU punto del cielo y lo que se "mueva" pasa al
					-- clon: un ancla propia nunca se alcanza y el clon salia disparado sin tocar nada
					ancla, tEntrada = nil, nil
				elseif tEntrada then
					tEntrada = nil
					rootPart.AssemblyLinearVelocity = Vector3.zero
				elseif not ancla or (ancla - pos).Magnitude > S.ANCLA_SOLTAR then
					ancla = pos
				end

				v = ancla and (ancla - pos) * S.ANCLA_FUERZA or Vector3.zero
				if v.Magnitude > S.ANCLA_VEL_MAX then v = v.Unit * S.ANCLA_VEL_MAX end
			end
		end

		z.vel, z.speed = v, v.Magnitude

		return v, ACEL_DASH
	end

	-- orientacion por yaw y pitch separados: el cuerpo nunca puede voltearse ni hacer piruetas
	local function envolverRoll(actual, meta, dt)
		return actual + ((meta - actual + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-20 * dt))
	end

	GH.CazaOrientar = function(dt)
		local z = GH.cz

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
		local t = objetivoLock()

		if t then
			local d = t.Position - rootPart.Position
			if d.Magnitude > 0.1 then aim = d.Unit end
		end

		if not yaw then
			local l = rootPart.CFrame.LookVector
			yaw = math.atan2(-l.X, -l.Z)
		end

		local meta = yaw

		if aim.X * aim.X + aim.Z * aim.Z > 0.03 then meta = math.atan2(-aim.X, -aim.Z) end

		local k = 1 - math.exp(-S.GIRO * dt)
		local metaPitch = GH.megaUp.activo and 0 or math.clamp(math.asin(math.clamp(aim.Y, -1, 1)), -math.rad(70), math.rad(70))

		yaw = yaw + ((meta - yaw + math.pi) % (2 * math.pi) - math.pi) * k
		pitch = pitch + ((metaPitch - pitch + math.pi) % (2 * math.pi) - math.pi) * k
		roll = envolverRoll(roll, -eje("D", "A") * math.rad(20), dt)

		local libre = GH.camLibre
		if libre and not t and not GH.megaUp.activo and (math.abs(libre.pitch) > math.rad(70) or libre.roll ~= 0) then
			yaw, pitch, roll = libre.yaw, libre.pitch, libre.roll
		end

		z.ori = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, 0, roll)
		z.wX, z.wY, z.wZ, z.giro = 0, 0, 0, 0
		g.CFrame = z.ori
	end

	local apagarBase = GH.CazaApagar

	GH.CazaApagar = function()
		maniobra, ancla, tEntrada, yaw = nil, nil, nil, nil
		pitch, roll = 0, 0
		apagarBase()
	end
end)()

-- v29: la camara es 100 % la de Roblox. Suelta la camara 360 si una version anterior la dejo enganchada
pcall(function() RunService:UnbindFromRenderStep("AFO_Camara360") end)

-- =====================================================================
-- v31: MIRADA VERTICAL 360 en vuelo.
-- El giro lo sigue leyendo ROBLOX (clic derecho, shift-lock, tactil, mando, tu sensibilidad). Cada frame se le
-- entrega una camara nivelada, se mide cuanto la giro y ese giro se acumula sin limite vertical.
-- Sin lock. Si quedas boca abajo y sueltas, el horizonte se endereza suave mirando al mismo sitio.
-- B = activar / desactivar la camara 360.
-- =====================================================================
;(function()
	local C = {
		TECLA = Enum.KeyCode.B,
		ENDEREZAR = true,     -- false = puedes quedarte boca abajo
		ESPERA = 0.6,         -- segundos quieto antes de enderezar
		SUAVE = 6,            -- rapidez del enderezado (menor = mas suave)
	}

	local activa = true
	local yaw, pitch, roll, quieto = 0, 0, 0, 0
	local base = nil -- yaw de la camara nivelada que se le entrego a Roblox este frame

	local function envolver(a)
		return (a + math.pi) % (2 * math.pi) - math.pi
	end

	-- solo un lock a tu alcance quita la 360 (antes cualquier lock, aunque estuviera lejisimos)
	local function lockCerca()
		local t = rootPart and ObtenerObjetivoLock()

		return t and (t.Position - rootPart.Position).Magnitude <= 200
	end

	local function permitida(cam)
		return activa and cam and cam.CameraType == Enum.CameraType.Custom and rootPart and rootPart.Parent
			and GH.CazaModo() and not lockCerca()
	end

	local function soltar()
		base = nil
		if not GH.camLibre then return end

		GH.camLibre = nil

		local cam = workspace.CurrentCamera
		if not cam then return end

		local l = cam.CFrame.LookVector
		local foco = cam.Focus.Position
		local dist = (cam.CFrame.Position - foco).Magnitude
		local p = math.clamp(math.asin(math.clamp(l.Y, -1, 1)), -math.rad(75), math.rad(75))
		local y = math.abs(l.Y) < 0.99 and math.atan2(-l.X, -l.Z) or yaw
		local rot = CFrame.Angles(0, y, 0) * CFrame.Angles(p, 0, 0)

		cam.CFrame = rot + (foco - rot.LookVector * dist)
	end

	-- ANTES de la camara de Roblox: se le da una vista nivelada
	local function antes()
		local cam = workspace.CurrentCamera

		if not permitida(cam) then
			soltar()
			return
		end

		-- un valor no finito dejaba la 360 muerta para siempre: se vuelve a enganchar
		if GH.camLibre and (yaw ~= yaw or pitch ~= pitch or roll ~= roll) then GH.camLibre = nil end

		if not GH.camLibre then
			local l = cam.CFrame.LookVector
			yaw, pitch, roll, quieto = math.atan2(-l.X, -l.Z), math.asin(math.clamp(l.Y, -1, 1)), 0, 0
			GH.camLibre = { yaw = yaw, pitch = pitch, roll = roll }
		end

		local foco = cam.Focus.Position
		local dist = (cam.CFrame.Position - foco).Magnitude
		local rot = CFrame.Angles(0, yaw, 0)

		base = yaw
		cam.CFrame = rot + (foco - rot.LookVector * dist)
	end

	-- DESPUES: lo que Roblox haya girado es tu movimiento
	local function despues(dt)
		local cam = workspace.CurrentCamera
		if not (base and permitida(cam)) then return end

		local l = cam.CFrame.LookVector
		local dy = envolver(math.atan2(-l.X, -l.Z) - base)
		local dp = math.asin(math.clamp(l.Y, -1, 1))
		base = nil

		if math.abs(dp) < 1e-4 then dp = 0 end
		if math.abs(dy) < 1e-4 then dy = 0 end

		-- boca abajo, izquierda/derecha de la pantalla es el giro contrario
		yaw = envolver(yaw + dy * (math.cos(pitch) < 0 and -1 or 1))
		pitch = envolver(pitch + dp)

		local moviendo = dy ~= 0 or dp ~= 0 or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		quieto = moviendo and 0 or quieto + dt

		if C.ENDEREZAR and quieto > C.ESPERA and math.cos(pitch) < -0.05 then
			-- misma vista descrita "de pie" con giro de 180; despues ese giro vuelve a 0 suavemente
			yaw, pitch, roll = envolver(yaw + math.pi), envolver(math.pi - pitch), envolver(roll + math.pi)
		end

		roll = roll * math.exp(-C.SUAVE * dt)
		if math.abs(roll) < 0.005 then roll = 0 end

		local foco = cam.Focus.Position
		local dist = (cam.CFrame.Position - foco).Magnitude
		local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, 0, roll)

		if not (EsFinito(foco) and EsFinito(rot.LookVector)) then return end

		cam.CFrame = rot + (foco - rot.LookVector * dist)
		GH.camLibre.yaw, GH.camLibre.pitch, GH.camLibre.roll = yaw, pitch, roll
	end

	local miraBase = GH.MiraCruda

	GH.MiraCruda = function(cam)
		cam = cam or workspace.CurrentCamera
		if not (GH.camLibre and cam) then return miraBase(cam) end

		local dir = cam.CFrame.LookVector

		if GH.AIM_MOUSE and UserInputService.MouseEnabled
			and UserInputService.MouseBehavior == Enum.MouseBehavior.Default then
			local m = UserInputService:GetMouseLocation()
			dir = cam:ViewportPointToRay(m.X, m.Y).Direction.Unit
		end

		local h = Vector3.new(dir.X, 0, dir.Z)
		h = h.Magnitude > 0.01 and h.Unit or Vector3.new(-math.sin(yaw), 0, -math.cos(yaw))

		return dir, h, math.asin(math.clamp(dir.Y, -1, 1))
	end

	local startBase, stopBase = M.Start, M.Stop

	M.Start = function(Keys)
		local yaEstaba = _isActive
		startBase(Keys)
		if yaEstaba then return end

		table.insert(_conns, UserInputService.InputBegan:Connect(function(input, procesado)
			if procesado or input.KeyCode ~= C.TECLA then return end

			activa = not activa

			-- aviso: una pulsacion de B sin querer la apagaba sin que se notara
			pcall(function()
				game:GetService("StarterGui"):SetCore("SendNotification", {
					Title = "Gravity Paradox",
					Text = activa and "Camara 360 activada (B)" or "Camara 360 desactivada (B)",
					Duration = 2,
				})
			end)
		end))

		RunService:BindToRenderStep("AFO_Mirada360Antes", Enum.RenderPriority.Camera.Value - 1, antes)
		RunService:BindToRenderStep("AFO_Mirada360Despues", Enum.RenderPriority.Camera.Value + 1, despues)
	end

	M.Stop = function()
		pcall(RunService.UnbindFromRenderStep, RunService, "AFO_Mirada360Antes")
		pcall(RunService.UnbindFromRenderStep, RunService, "AFO_Mirada360Despues")
		soltar()
		stopBase()
	end
end)()

return M
