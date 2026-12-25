-- KillStreak (LocalScript)
-- Double Kill -> ... -> GODLIKE. No toca la cámara ni el FOV.
-- Marcador arriba: emblema de calavera dibujado por código (sin imágenes), contador y barra.
-- La 1.ª kill no avisa: todo empieza con el Double Kill.

-- Módulo del hub All For One: M.Start() lo enciende y M.Stop() lo apaga por completo
local M = {}
local activo = nil -- ScreenGui de la instancia encendida

local function iniciar()

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

---------------- CONFIGURACIÓN ----------------
local VENTANA = 20          -- segundos para encadenar la siguiente kill
local VENTANA_DOBLE = 5     -- entre la 1.ª y la 2.ª kill (Double Kill)
local VOLUMEN = 6           -- antes 3; Roblox admite hasta 10 (si distorsiona, baja a 4 o 5)
local TAM_EMBLEMA = 0.22    -- tamaño del emblema del marcador
local HUD_Y = 80            -- centro del emblema, en píxeles desde arriba
local DURACION_PERDIDA = 1.4 -- segundos que se ve la racha rota antes de irse
local FRENESI_DESDE = 7     -- kills a partir de las que se encienden los bordes
local FRENESI = 1           -- intensidad de los bordes (0 = apagado)
local DURACION_HUMO = 1.7   -- segundos que tarda en irse el humo de los bordes
local MODO_PRUEBA = false   -- RePág = simular kill, AvPág = perder racha
local CALAVERAS = true      -- calaveras amontonadas a los lados del emblema
local CRANEO_ESCALA = 0.56  -- su tamaño (1 = como la del emblema)
local PILA_MAX = 12         -- calaveras visibles; las demás se suman como +N
local MOVIL = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local FPS_EFECTOS = 30      -- veces por segundo que se anima tras cada kill
local FPS_REPOSO = 12       -- el fuego del emblema cuando no está pasando nada

-- [kills] = nivel
-- Idioma elegido en el hub (el mismo archivo que usan Core y Lock)
local TEXTOS = { racha = "RACHA PERDIDA", godlike = "GODLIKE PERDIDO" }
pcall(function()
	if readfile("AllForOne/lang.txt") == "EN" then TEXTOS = { racha = "STREAK LOST", godlike = "GODLIKE LOST" } end
end)

local NIVELES = {
	[2]  = { texto = "DOUBLE KILL",   sonido = 116907610084760 },
	[3]  = { texto = "TRIPLE KILL",   sonido = 74728522818994 },
	[4]  = { texto = "COMBO WHORE",   sonido = 124336897105142 },
	[5]  = { texto = "RAMPAGE",       sonido = 77212563363943 },
	[6]  = { texto = "KILLING SPREE", sonido = 110678298850636 },
	[7]  = { texto = "DOMINATING",    sonido = 75093880049401 },
	[8]  = { texto = "MEGA KILL",     sonido = 92723765069002 },
	[9]  = { texto = "UNSTOPPABLE",   sonido = 89828636597052 },
	[10] = { texto = "WICKED SICK",   sonido = 84910959193020 },
	[11] = { texto = "MONSTER KILL",  sonido = 125662494668382 },
	[12] = { texto = "GODLIKE",       sonido = 111246371044303 },
}
local MAXIMO = 12
local SONIDO_PERDER = 114167446990355
local SONIDO_PERDER_MAX = 99770666337529

---------------- LIMPIEZA DE EJECUCIONES ANTERIORES ----------------
local NOMBRE_GUI = "KillStreakGui"
local NOMBRE_PILA = "KillStreakPila"
for _, nombre in ipairs({ NOMBRE_GUI, NOMBRE_PILA }) do
	local anterior = playerGui:FindFirstChild(nombre)
	if anterior then anterior:Destroy() end
end

local conexiones = {}
local function conectar(senal, funcion)
	local c = senal:Connect(funcion)
	table.insert(conexiones, c)
	return c
end

---------------- SONIDOS ----------------
local sonidos = {}
local function crearSonido(id)
	local s = Instance.new("Sound")
	s.Name = "KillStreak_" .. id
	s.SoundId = "rbxassetid://" .. id
	s.Volume = VOLUMEN
	s.Parent = SoundService
	sonidos[id] = s
end
for _, nivel in pairs(NIVELES) do crearSonido(nivel.sonido) end
crearSonido(SONIDO_PERDER)
crearSonido(SONIDO_PERDER_MAX)

task.spawn(function()
	local lista = {}
	for _, s in pairs(sonidos) do table.insert(lista, s) end
	ContentProvider:PreloadAsync(lista)
end)

local sonidoActual
local function reproducir(id)
	if sonidoActual then sonidoActual:Stop() end -- nunca se enciman
	sonidoActual = sonidos[id]
	sonidoActual.TimePosition = 0
	sonidoActual:Play()
end

---------------- INTERFAZ ----------------
local function nuevo(clase, props, padre)
	local obj = Instance.new(clase)
	for k, v in pairs(props) do obj[k] = v end
	obj.Parent = padre
	return obj
end

local NEGRO = Color3.new(0, 0, 0)
local BLANCO = Color3.new(1, 1, 1)
local HUESO = Color3.fromRGB(244, 238, 220)
-- Letra de brochazo. Otras opciones salvajes: Enum.Font.Bangers o Enum.Font.GrenzeGotisch
local FUENTE = Font.fromEnum(Enum.Font.PermanentMarker)

local rgb = Color3.fromRGB
-- Color por kill, como un fuego que gana temperatura por capas: el borde de la
-- llama toma el color nuevo y por dentro quedan los anteriores
local function paleta(tinte, fuera, medio, nucleo, disco)
	return { tinte = tinte, fuera = fuera, medio = medio, nucleo = nucleo, disco = disco or 0.3 }
end
local PALETAS = {
	paleta(rgb(245, 247, 255), rgb(190, 202, 232), rgb(232, 238, 252), rgb(255, 255, 255), 0.7), -- blanco
	paleta(rgb(255, 242, 170), rgb(240, 214, 112), rgb(255, 246, 200), rgb(255, 255, 255), 0.6), -- blanco amarillento
	paleta(rgb(255, 222, 40), rgb(236, 184, 0), rgb(255, 230, 68), rgb(255, 252, 220), 0.48), -- amarillo
	paleta(rgb(255, 180, 25), rgb(236, 130, 0), rgb(255, 204, 28), rgb(255, 248, 170)), -- amarillo anaranjado
	paleta(rgb(255, 133, 30), rgb(228, 86, 0), rgb(255, 156, 15), rgb(255, 236, 110)), -- naranja
	paleta(rgb(255, 90, 25), rgb(206, 42, 0), rgb(255, 110, 10), rgb(255, 214, 80)), -- naranja rojizo
	paleta(rgb(255, 40, 40), rgb(180, 0, 10), rgb(246, 50, 15), rgb(255, 178, 50)), -- rojo
	paleta(rgb(172, 82, 255), rgb(88, 14, 198), rgb(214, 32, 112), rgb(255, 140, 90)), -- rojo azulado
	paleta(rgb(45, 180, 255), rgb(22, 42, 215), rgb(0, 170, 255), rgb(212, 250, 255)), -- azul
}
-- Qué color de PALETAS usa cada kill (1, 2, 3 ... 12)
local COLOR_POR_KILL = { 1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 9, 9 }
local function paletaDe(kill)
	return PALETAS[COLOR_POR_KILL[math.clamp(kill, 1, #COLOR_POR_KILL)]]
end
local CENIZA = paleta(rgb(165, 165, 175), rgb(22, 20, 26), rgb(46, 44, 54), rgb(96, 94, 106))

local gui = nuevo("ScreenGui", { -- se pone en pantalla al final, ya armada
	Name = NOMBRE_GUI, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

local function redondear(obj)
	nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, obj)
end

-- Resplandor en los bordes de la pantalla
local bordes, tamanoBorde = {}, {}
local function crearBorde(anchor, pos, size, rotacion)
	local f = nuevo("Frame", {
		AnchorPoint = anchor, Position = pos, Size = size,
		BorderSizePixel = 0, BackgroundTransparency = 1,
	}, gui)
	nuevo("UIGradient", { Rotation = rotacion, Transparency = NumberSequence.new(0, 1) }, f)
	table.insert(bordes, f)
	tamanoBorde[#bordes] = size
end
crearBorde(Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.2), 90)
crearBorde(Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.fromScale(1, 0.2), -90)
crearBorde(Vector2.new(0, 0), UDim2.fromScale(0, 0), UDim2.fromScale(0.12, 1), 0)
crearBorde(Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.fromScale(0.12, 1), 180)

---------------- LIENZO DEL EMBLEMA ----------------
local ANCHO, ALTO = 600, 680
local OX, OY = 300, 370 -- centro del emblema dentro del lienzo

local cartel = nuevo("CanvasGroup", {
	AnchorPoint = Vector2.new(OX / ANCHO, OY / ALTO), Position = UDim2.new(0.5, 0, 0, HUD_Y),
	Size = UDim2.fromOffset(ANCHO, ALTO), BackgroundTransparency = 1,
	GroupTransparency = 1, Visible = false, ZIndex = 5,
}, gui)
local escala = nuevo("UIScale", { Scale = 1 }, cartel)
local contenido = nuevo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, cartel)

local function capa(z, padre)
	return nuevo("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z,
	}, padre or contenido)
end

local function caja(padre, x, y, w, h, color, z, rotacion)
	return nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale((OX + x) / ANCHO, (OY + y) / ALTO),
		Size = UDim2.fromScale(w / ANCHO, h / ALTO),
		BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z or 1, Rotation = rotacion or 0,
	}, padre)
end

---------------- MOTOR DE TINTA (rellena polígonos con franjas) ----------------
-- El emblema se ve pequeño: con franjas gruesas se ve igual y son muchos menos Frames
local PASO = MOVIL and 6 or 5

local function azar(i) -- ruido fijo: el dibujo sale igual siempre
	local s = math.sin(i * 12.9898) * 43758.5453
	return s - math.floor(s)
end

local function escanear(puntos, emitir, paso)
	paso = paso or PASO
	local minY, maxY = math.huge, -math.huge
	for _, p in ipairs(puntos) do
		minY, maxY = math.min(minY, p[2]), math.max(maxY, p[2])
	end
	local y = math.floor(minY / paso) * paso -- misma rejilla para todas las capas
	while y < maxY do
		local yc = y + paso / 2
		local cortes = {}
		local j = #puntos
		for i = 1, #puntos do
			local a, b = puntos[j], puntos[i]
			if (a[2] > yc) ~= (b[2] > yc) then
				table.insert(cortes, {
					x = a[1] + (yc - a[2]) / (b[2] - a[2]) * (b[1] - a[1]),
					d = b[2] > a[2] and 1 or -1,
				})
			end
			j = i
		end
		table.sort(cortes, function(m, n) return m.x < n.x end)
		local vuelta, inicio = 0, 0
		for _, c in ipairs(cortes) do
			if vuelta == 0 then inicio = c.x end
			vuelta = vuelta + c.d
			if vuelta == 0 then emitir(inicio, c.x, y) end
		end
		y = y + paso
	end
end

local function franja(padre, x0, x1, y, color, z)
	return nuevo("Frame", {
		Position = UDim2.fromScale((OX + x0) / ANCHO, (OY + y) / ALTO),
		Size = UDim2.fromScale((x1 - x0) / ANCHO, (PASO + 2) / ALTO),
		BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z,
	}, padre)
end

local function rellenar(padre, puntos, color, z, lista)
	escanear(puntos, function(x0, x1, y)
		local f = franja(padre, x0, x1, y, color, z)
		if lista then table.insert(lista, f) end
	end)
end

-- Trazo de pincel que cambia de grosor a lo largo de una línea
local function trazoPuntos(camino, g0, g1)
	local ida, vuelta = {}, {}
	for i, p in ipairs(camino) do
		local a, b = camino[math.max(i - 1, 1)], camino[math.min(i + 1, #camino)]
		local dx, dy = b[1] - a[1], b[2] - a[2]
		local largo = math.max(math.sqrt(dx * dx + dy * dy), 0.001)
		local g = (g0 + (g1 - g0) * (i - 1) / (#camino - 1)) / 2
		table.insert(ida, { p[1] - dy / largo * g, p[2] + dx / largo * g })
		table.insert(vuelta, 1, { p[1] + dy / largo * g, p[2] - dx / largo * g })
	end
	for _, p in ipairs(vuelta) do table.insert(ida, p) end
	return ida
end

local function espejo(puntos)
	local r = {}
	for i = #puntos, 1, -1 do table.insert(r, { -puntos[i][1], puntos[i][2] }) end
	return r
end

---------------- FONDO: DISCO, AROS DE TINTA Y SALPICADURAS ----------------
local disco = caja(contenido, 0, 0, 312, 312, BLANCO, 1)
redondear(disco)
local discoGrad = nuevo("UIGradient", { Rotation = 90 }, disco)

local function aro(radio, grosor, desde, barrido, semilla)
	local fuera, dentro = {}, {}
	local N = 80
	for i = 0, N do
		local t = i / N
		local a = math.rad(desde + barrido * t)
		local g = grosor * ((1 - t) ^ 0.5 * math.min(1, 0.3 + t * 9) + 0.08)
		local r = radio + math.sin(t * 11 + semilla) * 3
		local r1 = r + g / 2 + azar(i + semilla) * grosor * 0.22
		local r2 = r - g / 2 - azar(i * 3 + semilla) * grosor * 0.12
		table.insert(fuera, { math.cos(a) * r1, math.sin(a) * r1 })
		table.insert(dentro, 1, { math.cos(a) * r2, math.sin(a) * r2 })
	end
	for _, p in ipairs(dentro) do table.insert(fuera, p) end
	return fuera
end

local acentos = {} -- todo lo que toma el color del nivel
-- El marco exterior tiene su centro en el del emblema, así los aros giran sin descuadrarse
local aroGiro = capa(3)
aroGiro.Position = UDim2.fromScale(0, (OY - ALTO / 2) / ALTO)
local capaAro = capa(1, aroGiro)
capaAro.Position = UDim2.fromScale(0, -(OY - ALTO / 2) / ALTO)
rellenar(capaAro, aro(168, 33, -48, 330, 1), NEGRO, 1)
rellenar(capaAro, aro(190, 10, 160, 190, 7), NEGRO, 1)
rellenar(capaAro, aro(148, 11, 200, 250, 21), BLANCO, 2, acentos)
rellenar(capaAro, aro(175, 8, 75, 90, 31), BLANCO, 3, acentos)

local splats = nuevo("Frame", {
	AnchorPoint = Vector2.new(0.5, OY / ALTO), Position = UDim2.fromScale(0.5, OY / ALTO),
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2,
}, contenido)
local escalaSplats = nuevo("UIScale", { Scale = 1 }, splats)

for i = 1, 60 do
	local a = azar(i) * math.pi * 2
	if math.sin(a) < 0.65 then
		local d = 172 + azar(i + 100) ^ 2 * 60
		local t = 3 + azar(i + 200) ^ 3 * 20
		if t > 7 then -- las gotas más chicas no se verían
			local color = (i % 4 == 0) and BLANCO or NEGRO
			local gota = caja(splats, math.cos(a) * d, math.sin(a) * d, t, t, color)
			redondear(gota)
			if i % 4 == 0 then table.insert(acentos, gota) end
		end
	end
end

local goteos = {}
for i, x in ipairs({ -184, -171, -150, 164, 179, 189 }) do
	local y = math.sqrt(192 * 192 - x * x) - 16
	local largo = 28 + azar(i + 50) * 55
	local ancho = 4 + azar(i + 60) * 4
	local g = caja(splats, x, y, ancho, largo, NEGRO, 2)
	g.AnchorPoint = Vector2.new(0.5, 0)
	redondear(g)
	local punta = caja(splats, x, y + largo, ancho * 1.6, ancho * 1.8, NEGRO, 2)
	redondear(punta)
	table.insert(goteos, {
		obj = g, punta = punta, tamano = g.Size, fin = punta.Position,
		inicio = UDim2.fromScale((OX + x) / ANCHO, (OY + y) / ALTO),
	})
end

---------------- CALAVERA (dos mitades, para poder partirla) ----------------
local mitadIzq = nuevo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, contenido)
local mitadDer = nuevo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6 }, contenido)

local function corte(y) -- línea quebrada por donde se rompe
	local k = math.floor(y / 26)
	local t = y / 26 - k
	local a = (k % 2 == 0) and -11 or 11
	return a * (1 - 2 * t)
end

-- Cada mitad se divide en tres con dos cortes quebrados: así el cráneo puede reventar
local CORTE_ALTO = { {-150, -22}, {-78, -50}, {-42, -20}, {0, -44}, {40, -14}, {76, -46}, {150, -28} }
local CORTE_BAJO = { {-150, 50}, {-70, 68}, {-28, 40}, {14, 64}, {52, 42}, {150, 72} }

local function linea(puntos, x)
	for i = 2, #puntos do
		local a, b = puntos[i - 1], puntos[i]
		if x <= b[1] then return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1]) end
	end
	return puntos[#puntos][2]
end

local function bandaDe(x, y)
	if y < linea(CORTE_ALTO, x) then return 1 end
	return y < linea(CORTE_BAJO, x) and 2 or 3
end

local trozos = {} -- [mitad][altura]
for lado, mitad in ipairs({ mitadIzq, mitadDer }) do
	trozos[lado] = {}
	for banda, c in ipairs({ {55, -85}, {58, 8}, {30, 95} }) do -- centro de cada trozo
		local px, py = (OX + (lado == 1 and -c[1] or c[1])) / ANCHO, (OY + c[2]) / ALTO
		local pivote = nuevo("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(px, py),
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		}, mitad)
		local dentro = nuevo("Frame", {
			Position = UDim2.fromScale(0.5 - px, 0.5 - py), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		}, pivote)
		trozos[lado][banda] = { pivote = pivote, capa = dentro, x = px, y = py }
	end
end

local function partido(puntos, color, z, lista)
	escanear(puntos, function(x0, x1, y)
		local c = corte(y)
		local medioY = y + PASO / 2
		local function poner(lado, a, b)
			local col = color
			if type(color) == "function" then col = color(y) end
			while a < b do -- la franja se corta donde cruza una grieta
				local banda = bandaDe(math.min(a + 2, (a + b) / 2), medioY)
				local fin = a
				repeat fin = math.min(fin + 4, b) until fin >= b or bandaDe(fin + 2, medioY) ~= banda
				local f = franja(trozos[lado][banda].capa, a, math.min(fin + 0.7, b), y, col, z)
				if lista then table.insert(lista, { obj = f, y = y }) end
				a = fin
			end
		end
		if x0 < c then poner(1, x0, math.min(x1, c + 0.7)) end
		if x1 > c then poner(2, math.max(x0, c - 0.7), x1) end
	end)
end

local CONTORNO = {
	{0, -126}, {34, -122}, {63, -110}, {86, -90}, {99, -64}, {102, -36}, {95, -12}, {106, 8},
	{99, 30}, {75, 41}, {62, 53}, {57, 74}, {52, 94}, {39, 118}, {21, 129}, {0, 133},
}
local silueta = {}
for _, p in ipairs(CONTORNO) do table.insert(silueta, p) end
local izquierda = espejo(CONTORNO)
for i = 2, #izquierda - 1 do table.insert(silueta, izquierda[i]) end

-- Borde grueso e irregular de tinta alrededor del cráneo
local borde = {}
local n = 0
for i, a in ipairs(silueta) do
	local b = silueta[i % #silueta + 1]
	local dx, dy = b[1] - a[1], b[2] - a[2]
	local largo = math.sqrt(dx * dx + dy * dy)
	for k = 0, 2 do
		n = n + 1
		local e = 7 + azar(n) * 6
		if n % 7 == 0 then e = e + 8 end -- cerdas del pincel
		table.insert(borde, { a[1] + dx * k / 3 + dy / largo * e, a[2] + dy * k / 3 - dx / largo * e })
	end
end

local relleno = {} -- hueso: se tiñe según el nivel
partido(borde, NEGRO, 1)
partido(silueta, HUESO, 2, relleno)

local function ambos(puntos, color, z, lista)
	partido(puntos, color, z, lista)
	partido(espejo(puntos), color, z, lista)
end

-- El mismo diseño lo usan la calavera grande y las medallas de la pila
local SIEN = { {76, -88}, {98, -60}, {100, -34}, {93, -12}, {84, -46} }
local POMULO = { {100, 12}, {96, 29}, {74, 39}, {58, 52}, {56, 68}, {48, 44}, {70, 24} }
local CUENCA = { {11, -14}, {30, -31}, {55, -38}, {86, -53}, {87, -22}, {74, 3}, {50, 15}, {24, 10} }
local NARIZ = { {0, 17}, {8, 27}, {18, 47}, {11, 54}, {3, 46}, {0, 51}, {-3, 46}, {-11, 54}, {-18, 47}, {-8, 27} }
local COLMILLO = { {18, 60}, {39, 60}, {33, 83}, {28, 108}, {23, 83} }
local COLMILLO_HUESO = { {21, 63}, {36, 63}, {31, 81}, {28, 100}, {25, 81} }

local PINCELADAS = { -- { camino, grosor inicial, grosor final, se repite en espejo }
	{ { {4, -14}, {24, -36}, {54, -44}, {97, -66} }, 11, 3, true }, -- cejas
	{ { {96, 16}, {72, 27}, {55, 43}, {46, 57} }, 9, 1, true },
	{ { {-50, 64}, {-25, 60}, {0, 63}, {25, 60}, {50, 64} }, 5, 5 }, -- dentadura
	{ { {-57, 77}, {-36, 88}, {-12, 85}, {12, 89}, {36, 85}, {57, 77} }, 9, 9 },
	{ { {-40, 108}, {-16, 114}, {0, 112}, {16, 114}, {40, 108} }, 4, 4 },
	{ { {-22, -127}, {-13, -102}, {-29, -84}, {-17, -62}, {-25, -42} }, 8, 1 }, -- grietas
	{ { {-29, -84}, {-46, -73}, {-50, -60} }, 4, 1 },
	{ { {76, -99}, {62, -82}, {71, -68}, {64, -58} }, 6, 1 },
	{ { {22, -106}, {44, -98}, {58, -84} }, 1, 5 },
	{ { {32, -112}, {56, -101}, {72, -82} }, 1, 3 },
}
for _, x in ipairs({ -40, -14, 0, 14, 40 }) do
	table.insert(PINCELADAS, { { {x, 61}, {x * 0.96, 85} }, 3, 4 })
end
for _, x in ipairs({ -28, -10, 8, 26 }) do
	table.insert(PINCELADAS, { { {x, 87}, {x * 0.9, 111} }, 4, 2 })
end

local sombras = {}
ambos(SIEN, HUESO, 3, sombras) -- sienes
ambos(POMULO, HUESO, 3, sombras) -- pómulos

-- Cuencas furiosas, nariz, cejas, dentadura y grietas
ambos(CUENCA, NEGRO, 4)
partido(NARIZ, NEGRO, 4)
for _, p in ipairs(PINCELADAS) do
	local puntos = trazoPuntos(p[1], math.max(p[2] * 1.3, 5), math.max(p[3] * 1.3, 2))
	if p[4] then ambos(puntos, NEGRO, 5) else partido(puntos, NEGRO, 5) end
end
ambos(COLMILLO, NEGRO, 6) -- colmillos
ambos(COLMILLO_HUESO, HUESO, 7, relleno)

-- Ojos encendidos
local ojos = {}
local function crearOjo(padre, lado)
	local halo = caja(padre, lado * 49, -10, 46, 30, BLANCO, 8, -lado * 22)
	halo.BackgroundTransparency = 0.75
	redondear(halo)
	local iris = caja(padre, lado * 49, -10, 32, 13, BLANCO, 9, -lado * 22)
	redondear(iris)
	local nucleo = caja(padre, lado * 48, -10, 15, 5, BLANCO, 10, -lado * 22)
	redondear(nucleo)
	table.insert(ojos, { halo = halo, iris = iris, nucleo = nucleo, tamano = halo.Size })
end
crearOjo(mitadIzq, -1)
crearOjo(mitadDer, 1)

-- Grietas negras que aparecen justo antes de que reviente
local grietas = capa(7)
grietas.Visible = false
do
	local function grieta(ax, ay, bx, by)
		local dx, dy = bx - ax, by - ay
		caja(grietas, (ax + bx) / 2, (ay + by) / 2, math.sqrt(dx * dx + dy * dy) + 4, 6, NEGRO, 1,
			math.deg(math.atan2(dy, dx)))
	end
	for _, camino in ipairs({ CORTE_ALTO, CORTE_BAJO }) do
		for x = -96, 84, 12 do
			grieta(x, linea(camino, x), x + 12, linea(camino, x + 12))
		end
	end
	for y = -104, 104, 26 do grieta(corte(y), y, corte(y + 26), y + 26) end
end

---------------- MARCADOR: nombre, contador y barra bajo el emblema ----------------
local hud = nuevo("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, HUD_Y), Size = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 1, Visible = false, ZIndex = 10,
}, gui)
local escalaHud = nuevo("UIScale", { Scale = 1 }, hud)

-- Rectángulo centrado en (x, y), en píxeles contados desde el centro del emblema
local function pieza(padre, x, y, w, h, color, z, giro)
	return nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z, Rotation = giro or 0,
	}, padre)
end

-- Forma desgarrada: rellena un polígono con tiras de 1 px. Se dibuja una sola vez
local function desgarro(padre, puntos, color, z, lista)
	escanear(puntos, function(x0, x1, y)
		local izq = math.floor(x0 + 0.5)
		local f = nuevo("Frame", {
			Position = UDim2.fromOffset(izq, y), Size = UDim2.fromOffset(math.max(1, math.floor(x1 + 0.5) - izq), 2),
			BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z,
		}, padre)
		if lista then table.insert(lista, f) end
	end, 1)
end

-- Texto con sombra del color del nivel; los dos van juntos y se agrandan juntos
local function rotulo(x, y, w, h, tam, grosor, giro)
	local base = nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1, ZIndex = 4,
	}, hud)
	local r = { base = base }
	for i, nombre in ipairs({ "sombra", "texto" }) do
		local d = (i == 1) and 2 or 0
		local t = nuevo("TextLabel", {
			Position = UDim2.fromOffset(d, d), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			FontFace = FUENTE, TextSize = tam, TextColor3 = BLANCO, Text = "", Rotation = giro or 0, ZIndex = i,
		}, base)
		r.trazo = nuevo("UIStroke", { Thickness = grosor, Color = NEGRO }, t) -- queda el del texto de arriba
		r[nombre] = t
	end
	return r
end

local function escribir(r, texto)
	r.sombra.Text, r.texto.Text = texto, texto
end

local tajos = {} -- zarpazos que toman el color del nivel
local function colorearTajos(color)
	for _, f in ipairs(tajos) do f.BackgroundColor3 = color end
end

-- Cinta: un brochazo roto, con astillas en las puntas
desgarro(hud, {
	{ -122, 49 }, { -101, 46 }, { -115, 39 }, { -93, 41 }, { -99, 34 }, { -72, 39 }, { -24, 36 }, { -6, 39 },
	{ 58, 35 }, { 56, 39 }, { 106, 33 }, { 94, 42 }, { 123, 43 }, { 101, 48 }, { 116, 56 }, { 95, 54 },
	{ 107, 66 }, { 76, 60 }, { 22, 62 }, { 4, 66 }, { -10, 62 }, { -72, 62 }, { -97, 68 }, { -90, 59 },
	{ -119, 60 }, { -100, 54 },
}, NEGRO, 1)
desgarro(hud, { { -106, 68 }, { -30, 62 }, { 52, 63 }, { 116, 57 }, { 58, 66 }, { -28, 66 } }, BLANCO, 2, tajos)
desgarro(hud, { { -122, 40 }, { -76, 32 }, { -108, 40 } }, BLANCO, 2, tajos)
desgarro(hud, { { 62, 34 }, { 118, 27 }, { 74, 36 } }, BLANCO, 2, tajos)

-- Salpicones de tinta iguales a los dos lados (tiempo y contador): así el nombre queda al centro
local salpicon = {}
for i = 0, 17 do
	local a = i / 18 * math.pi * 2
	local r = (i % 2 == 0) and (22 + azar(i + 5) * 9) or (15 + azar(i + 9) * 3)
	table.insert(salpicon, { 104 + math.cos(a) * r * 1.15, 49 + math.sin(a) * r * 0.85 })
end
desgarro(hud, salpicon, NEGRO, 3)
desgarro(hud, espejo(salpicon), NEGRO, 3)

local hudNombre = rotulo(0, 50, 140, 28, 22, 2, -3)
local degradado = nuevo("UIGradient", { Rotation = 90 }, hudNombre.texto)
for _, t in ipairs({ hudNombre.sombra, hudNombre.texto }) do -- los nombres largos se ajustan solos
	t.TextScaled = true
	nuevo("UITextSizeConstraint", { MaxTextSize = 22 }, t)
end
local contador = rotulo(104, 48, 56, 38, 32, 2.5, -8)
local escalaContador = nuevo("UIScale", { Scale = 1 }, contador.base)
local hudTiempo = rotulo(-104, 49, 50, 28, 19, 1.8, 6)

-- Barra en forma de hoja: borde negro con espinas, dientes y puntas cortadas en diagonal
local barraFondo = nuevo("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(0, 78), Size = UDim2.fromOffset(164, 10),
	BackgroundTransparency = 1, ZIndex = 2,
}, hud)
desgarro(barraFondo, {
	{ -22, 5 }, { -6, 1 }, { -12, -5 }, { 5, -3 }, { 24, -2 }, { 34, -7 }, { 41, -3 }, { 88, -3 }, { 97, -6 },
	{ 100, -3 }, { 144, -3 }, { 161, -8 }, { 158, -3 }, { 186, 5 }, { 165, 8 }, { 171, 13 }, { 155, 12 },
	{ 130, 13 }, { 121, 16 }, { 115, 13 }, { 72, 13 }, { 61, 17 }, { 59, 13 }, { 20, 14 }, { 1, 17 }, { 4, 13 },
	{ -13, 14 }, { -5, 8 },
}, NEGRO, 0)

local barra = nuevo("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANCO, BorderSizePixel = 0, ZIndex = 1,
}, barraFondo)
local rellenoGrad = nuevo("UIGradient", {}, barra)

-- Reflejo que recorre la barra (lo mueve el motor, sin código por fotograma)
local brillo = nuevo("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANCO, BorderSizePixel = 0, ZIndex = 1,
}, barra)
local brilloGrad = nuevo("UIGradient", {
	Rotation = 25, Offset = Vector2.new(-1, 0),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.44, 1), NumberSequenceKeypoint.new(0.5, 0.2),
		NumberSequenceKeypoint.new(0.56, 1), NumberSequenceKeypoint.new(1, 1),
	}),
}, brillo)
local brilloTween = TweenService:Create(brilloGrad,
	TweenInfo.new(0.7, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1, false, 0.7), { Offset = Vector2.new(1, 0) })

local destelloBarra = nuevo("Frame", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLANCO, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2,
}, barraFondo)

-- Dientes que muerden el relleno y cortes en diagonal en los extremos
desgarro(barraFondo, {
	{ -1, -2 }, { 165, -2 }, { 165, 1 }, { 151, 0 }, { 146, 4 }, { 141, 0 }, { 111, 1 }, { 104, 4 }, { 99, 0 },
	{ 70, 1 }, { 63, 3 }, { 57, 0 }, { 34, 1 }, { 28, 4 }, { 21, 0 }, { -1, 1 },
}, NEGRO, 3)
desgarro(barraFondo, {
	{ -1, 12 }, { 165, 12 }, { 165, 9 }, { 135, 10 }, { 128, 6 }, { 122, 10 }, { 88, 9 }, { 80, 6 }, { 76, 10 },
	{ 46, 9 }, { 40, 7 }, { 33, 10 }, { 8, 9 }, { -1, 9 },
}, NEGRO, 3)
desgarro(barraFondo, { { -1, -1 }, { 10, -1 }, { -1, 11 } }, NEGRO, 3)
desgarro(barraFondo, { { 165, 11 }, { 154, 11 }, { 165, -1 } }, NEGRO, 3)

for segundo = 5, VENTANA - 1, 5 do -- un tajo cada 5 segundos
	local muesca = pieza(barraFondo, 0, 0, 3, 16, NEGRO, 3, 28)
	muesca.Position = UDim2.fromScale(segundo / VENTANA, 0.5)
end

-- Llama que corre en la punta de la barra
local punta = nuevo("Frame", {
	Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = 5,
}, barraFondo)
local puntaBolas = {}
for i, v in ipairs({ { 0, 0, 15, 0.6 }, { 0, -1, 8, 0 }, { 0, 0, 4, 0 }, { -6, -5, 4, 0.2 }, { -12, -3, 3, 0.45 } }) do
	local bola = pieza(punta, v[1], v[2], v[3], v[3], BLANCO, i, 45) -- rombos: chispas afiladas
	bola.BackgroundTransparency = v[4]
	if i == 1 then nuevo("UICorner", { CornerRadius = UDim.new(1, 0) }, bola) end
	puntaBolas[i] = bola
end

local finRecarga = 0

---------------- FUEGO ----------------
-- Cada llama es una columna de círculos que ondula; al juntarse forman la hoguera
local CAPAS_LLAMA = {
	{ tono = "fuera", ancho = 1, alto = 1 },
	{ tono = "medio", ancho = 0.64, alto = 0.68 },
	{ tono = "nucleo", ancho = 0.34, alto = 0.42 },
}

local function degradadoHumo(padre, arriba, medio) -- las puntas se desvanecen hacia arriba
	nuevo("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, arriba or 0.75),
			NumberSequenceKeypoint.new(medio or 0.45, 0.12),
			NumberSequenceKeypoint.new(1, 0),
		}),
	}, padre)
end

local function capaFuego(z, transparencia)
	local c = nuevo("CanvasGroup", {
		AnchorPoint = cartel.AnchorPoint, Position = UDim2.new(0.5, 0, 0, HUD_Y),
		Size = UDim2.fromOffset(ANCHO, ALTO), BackgroundTransparency = 1,
		GroupTransparency = transparencia, Visible = false, ZIndex = z,
	}, gui)
	degradadoHumo(c)
	return c, nuevo("UIScale", { Scale = 1 }, c)
end

local capaAtras, escalaAtras = capaFuego(4, 0.04)
local capaOjos, escalaOjos = capaFuego(6, 0.08)
-- Una capa por esquina, solo del tamaño de sus llamas: cada vez que arden se redibujan
local capasSuelo = {}
for lado = 0, 1 do
	local c = nuevo("CanvasGroup", {
		AnchorPoint = Vector2.new(lado, 1), Position = UDim2.fromScale(lado, 1), Size = UDim2.new(0, 270, 0.4, 0),
		BackgroundTransparency = 1, GroupTransparency = 0.28, Visible = false, ZIndex = 2,
	}, gui)
	degradadoHumo(c, 0.59, 0.38)
	capasSuelo[lado + 1] = c
end

local llamasAtras, llamasOjos, llamasSuelo = {}, {}, {}

local function crearLlama(lista, padre, x, y, ancho, alto, inclinacion)
	local llama = {
		x = x, y = y, radio = ancho / 2, alto = alto, inclinacion = inclinacion,
		fase = azar(#lista * 7 + 3) * math.pi * 2, bolas = {},
	}
	for z, capaLlama in ipairs(CAPAS_LLAMA) do
		local radioMax, altoCapa = llama.radio * capaLlama.ancho, alto * capaLlama.alto
		local v = 0
		while v < 0.97 do
			local radio = radioMax * math.min(1, 0.72 + v * 2) * (1 - v) ^ 0.85
			local bola = nuevo("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = z,
			}, padre)
			redondear(bola)
			table.insert(llama.bolas, {
				obj = bola, v = v, radio = radio, alto = capaLlama.alto, tono = capaLlama.tono,
			})
			v = v + math.max(radio * 0.8, 5) / altoCapa
		end
	end
	table.insert(lista, llama)
end

-- Aura alrededor del emblema y fuego en los ojos
for i, grados in ipairs({ 148, 174, 200, 223, 247, 270, 293, 317, 340, 366, 392 }) do
	local a = math.rad(grados)
	local arriba = math.max(0, -math.sin(a))
	crearLlama(llamasAtras, capaAtras, math.cos(a) * 160, math.sin(a) * 160 + 16,
		72 + azar(i) * 26, 100 + arriba * 65 + azar(i + 9) * 45, math.cos(a) * 0.38)
end
for _, lado in ipairs({ -1, 1 }) do
	crearLlama(llamasOjos, capaOjos, lado * 50, -8, 32, 96, lado * 0.55)
end
-- Esquinas inferiores (solo GODLIKE)
for _, lado in ipairs({ 0, 1 }) do
	for i = 1, 5 do
		local x = (i - 1) * 52 * (lado == 0 and 1 or -1)
		crearLlama(llamasSuelo, capasSuelo[lado + 1], x, 12, 90 - i * 9, 185 - i * 26 + azar(i + lado * 9) * 35, 0)
		llamasSuelo[#llamasSuelo].lado = lado
	end
end

local function colorearLlamas(lista, paleta)
	for _, llama in ipairs(lista) do
		for _, b in ipairs(llama.bolas) do b.obj.BackgroundColor3 = paleta[b.tono] end
	end
end

local function arder(llama, t, fuerza, k, humo) -- k y humo (0 a 1) son para las esquinas
	local grosor = math.min(1, fuerza * 1.4)
	local pulso = 1 + math.sin(t * 11 + llama.fase) * 0.13 + math.sin(t * 23 + llama.fase * 2) * 0.08
	local alto = llama.alto * fuerza * pulso
	for _, b in ipairs(llama.bolas) do
		local h = alto * b.alto * b.v
		local vaiven = math.sin(b.v * 7 - t * 10 + llama.fase) * llama.radio * 0.45 * b.v
		local x = llama.x + vaiven + llama.inclinacion * h
		local y = llama.y - h
		local d = b.radio * 2 * grosor * (k or 1) * (1 + 2.6 * (humo or 0))
		local cambio = b.d ~= d
		b.d = d
		if k then
			local px, py = x * k, y * k
			if humo then -- hacia el borde de fuera y hacia arriba, más cuanto más alto
				px = px + (llama.lado == 0 and -1 or 1) * humo * humo * (80 + 260 * b.v) * k
				py = py - humo * (30 + 110 * b.v) * k
			end
			b.obj.Position = UDim2.new(llama.lado, px, 1, py)
			if cambio then b.obj.Size = UDim2.fromOffset(d, d) end
		else
			b.obj.Position = UDim2.fromScale((OX + x) / ANCHO, (OY + y) / ALTO)
			if cambio then b.obj.Size = UDim2.fromScale(d / ANCHO, d / ALTO) end
		end
	end
end

-- Resplandor suave detrás de todo
local halos = {}
for i = 1, 9 do
	local h = nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, HUD_Y),
		BorderSizePixel = 0, BackgroundTransparency = 1, Visible = false, ZIndex = 3,
	}, gui)
	redondear(h)
	halos[i] = h
end

---------------- EFECTOS ----------------
local racha = 0
local limite = 0
local fuerzaTemblor = 0
local bucle -- solo existe mientras hay algo que animar
local version = 0 -- evita que una animación vieja oculte un cartel nuevo
local tweens = {}
local colorActual = BLANCO
local escalaBase = TAM_EMBLEMA
local centroY, kPantalla = HUD_Y, 1 -- se ajustan al tamaño de pantalla
local finReciente = 0 -- hasta cuándo dura el golpe de la última kill
local proximaLlama = 0
local finDestello = 0
local proximaBrasa = 0
local proximoTick, ultimoTick, proximoSuelo = 0, 0, 0
local fpsMedio = 60
local ligero = false        -- se activa solo si el juego baja de 40 FPS
local saliendo = false      -- el emblema va camino al marcador
local bordesActivos = false -- frenesí encendido
local proximaEstela = 0
local fuego, fuegoObjetivo, fuegoVelocidad = 0, 0, 8 -- intensidad de las llamas
local fuegoSuelo = 0
local ojosEnLlamas = true
local paletaActual = PALETAS[1]
local progresoActual = 0

local function animar(clave, obj, info, meta)
	if tweens[clave] then tweens[clave]:Cancel() end
	tweens[clave] = TweenService:Create(obj, info, meta)
	tweens[clave]:Play()
end

local paletaPintada, grisPintado
local function pintar(texto, paleta, gris)
	local color = paleta.tinte
	paletaActual, colorActual = paleta, color
	escribir(hudNombre, texto)
	hudNombre.trazo.Color = NEGRO
	if paleta == paletaPintada and gris == grisPintado then return end
	paletaPintada, grisPintado = paleta, gris
	colorearLlamas(llamasAtras, paleta)
	colorearLlamas(llamasOjos, paleta)
	for _, h in ipairs(halos) do h.BackgroundColor3 = paleta.medio end
	degradado.Color = ColorSequence.new({ -- letras al rojo vivo
		ColorSequenceKeypoint.new(0, BLANCO),
		ColorSequenceKeypoint.new(0.45, paleta.nucleo),
		ColorSequenceKeypoint.new(1, paleta.medio),
	})
	contador.texto.TextColor3 = color
	for _, r in ipairs({ hudNombre, contador, hudTiempo }) do r.sombra.TextColor3 = paleta.fuera end
	colorearTajos(color)
	rellenoGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, paleta.fuera),
		ColorSequenceKeypoint.new(0.6, paleta.medio),
		ColorSequenceKeypoint.new(1, paleta.nucleo),
	})
	for i, c in ipairs({ paleta.medio, paleta.nucleo, BLANCO, color, paleta.fuera }) do
		puntaBolas[i].BackgroundColor3 = c
	end
	discoGrad.Color = ColorSequence.new(paleta.tinte:Lerp(NEGRO, paleta.disco), paleta.fuera:Lerp(NEGRO, 0.82))
	for _, f in ipairs(acentos) do f.BackgroundColor3 = color end

	local base = gris and Color3.fromRGB(150, 150, 155) or HUESO
	local function tono(y) -- degradado de hueso al color del nivel
		local t = math.clamp((y + 30) / 160, 0, 1)
		return base:Lerp(color, t * 0.6)
	end
	for _, r in ipairs(relleno) do r.obj.BackgroundColor3 = tono(r.y) end
	for _, r in ipairs(sombras) do r.obj.BackgroundColor3 = tono(r.y):Lerp(NEGRO, 0.35) end

	for _, o in ipairs(ojos) do
		o.halo.Visible, o.iris.Visible, o.nucleo.Visible = not gris, not gris, not gris
		o.halo.BackgroundColor3, o.iris.BackgroundColor3 = color, color
		o.nucleo.BackgroundColor3 = color:Lerp(BLANCO, 0.8)
	end
end

local function destello(color, intensidad)
	finDestello = os.clock() + 0.7
	for i, f in ipairs(bordes) do
		f.Size = tamanoBorde[i]
		f.BackgroundColor3 = color
		f.BackgroundTransparency = 1 - intensidad
		animar("borde" .. i, f, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
	end
end

local onda = nuevo("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, HUD_Y),
	BackgroundTransparency = 1, Visible = false, ZIndex = 3,
}, gui)
redondear(onda)
local ondaTrazo = nuevo("UIStroke", { Thickness = 8, Color = BLANCO }, onda)

local function ondaExpansiva(color)
	local tam = 400 * escalaBase
	onda.Size = UDim2.fromOffset(tam * 0.5, tam * 0.5)
	onda.Position, onda.Visible = UDim2.new(0.5, 0, 0, centroY), true
	ondaTrazo.Color, ondaTrazo.Transparency, ondaTrazo.Thickness = color, 0, 10
	local info = TweenInfo.new(0.5, Enum.EasingStyle.Quart)
	animar("onda", onda, info, { Size = UDim2.fromOffset(tam * 2.2, tam * 2.2) })
	animar("ondaTrazo", ondaTrazo, info, { Transparency = 1, Thickness = 1 })
end

local function crearPiscina(cantidad)
	local p = {}
	for i = 1, cantidad do
		p[i] = { obj = nuevo("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Visible = false, ZIndex = 6,
		}, gui) }
	end
	return p
end
local piscina = crearPiscina(32)
local brasas = crearPiscina(24)
local siguienteBrasa = 0

local function lanzar(c, info, meta)
	if c.tween then c.tween:Cancel() end
	c.tween = TweenService:Create(c.obj, info, meta)
	c.tween:Play()
end

local INFO_CHISPA = TweenInfo.new(0.6, Enum.EasingStyle.Quart)
local function chispas(color, cantidad)
	for i = 1, math.min(cantidad, #piscina) do
		local c = piscina[i]
		local angulo = math.random() * math.pi * 2
		local cos, sen = math.cos(angulo), math.sin(angulo)
		local d0, d1 = 150 * escalaBase, math.random(260, 440) * escalaBase
		local f = c.obj
		f.Position, f.Rotation = UDim2.new(0.5, cos * d0, 0, centroY + sen * d0), math.deg(angulo)
		f.Size = UDim2.fromOffset(math.random(18, 46) * escalaBase, math.random(2, 4))
		f.BackgroundColor3 = i % 3 == 0 and BLANCO or color
		f.BackgroundTransparency, f.Visible = 0, true
		lanzar(c, INFO_CHISPA, {
			Position = UDim2.new(0.5, cos * d1, 0, centroY + sen * d1),
			Size = UDim2.fromOffset(2, 2), BackgroundTransparency = 1,
		})
	end
end

local function brasa(esquina)
	siguienteBrasa = siguienteBrasa % #brasas + 1
	local c = brasas[siguienteBrasa]
	local x = math.random(-200, 200) * escalaBase
	local y = math.random(-20, 170) * escalaBase
	local px, py = 0.5, 0
	local base = centroY
	if esquina then
		px, py = math.random(0, 1), 1
		x = math.random(0, 260) * (px == 0 and 1 or -1)
		y, base = -math.random(0, 60), 0
	end
	local t = esquina and math.random(3, 7) or math.random(2, 4)
	y = y + base
	local subida = esquina and math.random(120, 250) or math.random(160, 340) * escalaBase
	local f = c.obj
	f.Position, f.Size, f.Rotation = UDim2.new(px, x, py, y), UDim2.fromOffset(t, t), 45
	f.BackgroundColor3 = paletaActual.medio:Lerp(paletaActual.nucleo, math.random())
	f.BackgroundTransparency, f.Visible = 0, true
	lanzar(c, TweenInfo.new(0.9 + math.random() * 0.6, Enum.EasingStyle.Sine), {
		Position = UDim2.new(px, x + math.random(-30, 30), py, y - subida),
		BackgroundTransparency = 1, Rotation = 225,
	})
end

-- Humo oscuro cuando se rompe el cráneo (los 4 últimos pasan por delante)
local humos = {}
for i = 1, 10 do
	local f = nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Visible = false, ZIndex = i <= 6 and 3 or 7,
	}, gui)
	redondear(f)
	local centro = nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46),
		Size = UDim2.fromScale(0.64, 0.64), BorderSizePixel = 0,
	}, f)
	redondear(centro)
	humos[i] = { obj = f, centro = centro }
end

local function humear()
	for i, h in ipairs(humos) do
		local delante = i > 6
		task.delay(math.random() * 0.25, function()
			local x = math.random(-160, 160) * escalaBase
			local y = math.random(-120, delante and 70 or 140) * escalaBase
			local t = math.random(120, 200) * escalaBase
			local gris = math.random(6, 30)
			local color = rgb(gris, gris, gris + 6)
			local f, centro = h.obj, h.centro
			f.Position, f.Size = UDim2.new(0.5, x, 0, centroY + y), UDim2.fromOffset(t * 0.6, t * 0.6)
			f.BackgroundColor3, centro.BackgroundColor3 = color, color
			f.BackgroundTransparency, centro.BackgroundTransparency = delante and 0.55 or 0.18, delante and 0.4 or 0.04
			f.Visible = true
			local info = TweenInfo.new(1 + math.random() * 0.5, Enum.EasingStyle.Sine)
			animar("humo" .. i, f, info, {
				Position = UDim2.new(0.5, x * 1.35, 0, centroY + y - math.random(130, 270) * escalaBase),
				Size = UDim2.fromOffset(t * 2.3, t * 2.3), BackgroundTransparency = 1,
			})
			animar("humoC" .. i, centro, info, { BackgroundTransparency = 1 })
		end)
	end
end

-- Estelas que suben por los costados durante el frenesí
local estelas = crearPiscina(12)
for _, c in ipairs(estelas) do
	redondear(c.obj)
	c.obj.ZIndex = 2
end
local siguienteEstela = 0
local function estela(fuerza)
	siguienteEstela = siguienteEstela % #estelas + 1
	local c = estelas[siguienteEstela]
	local x = math.random() * 0.05
	if siguienteEstela % 2 == 0 then x = 1 - x end
	local y = 0.3 + math.random() * 0.75
	local f = c.obj
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromOffset(math.random(2, 4), math.random(30, 75) * (0.7 + fuerza * 0.6))
	f.BackgroundColor3 = math.random() < 0.5 and paletaActual.medio or paletaActual.tinte
	f.BackgroundTransparency, f.Visible = 0.2, true
	lanzar(c, TweenInfo.new(0.75 - fuerza * 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Position = UDim2.fromScale(x, y - 0.3), BackgroundTransparency = 1 })
end

-- Al perder la racha, el fuego de los bordes se vuelve humo oscuro que se va hacia afuera
local PALETA_HUMO = { fuera = rgb(14, 12, 18), medio = rgb(34, 31, 42), nucleo = rgb(62, 58, 74) }
local humoInicio, humoFuerza = nil, 0 -- mientras las llamas de las esquinas son humo

local humosBorde = crearPiscina(22)
for _, c in ipairs(humosBorde) do
	redondear(c.obj)
	c.obj.ZIndex = 2
	c.centro = nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.7, 0.7), BorderSizePixel = 0,
	}, c.obj)
	redondear(c.centro)
end

local function humoBordes()
	finDestello = os.clock() + DURACION_HUMO -- mientras son humo, el frenesí no los toca
	for i, f in ipairs(bordes) do -- el resplandor se oscurece y se encoge hacia afuera
		f.Size = tamanoBorde[i]
		f.BackgroundColor3, f.BackgroundTransparency = rgb(14, 11, 18), 0.3
		animar("borde" .. i, f, TweenInfo.new(DURACION_HUMO, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			BackgroundTransparency = 1, Size = i <= 2 and UDim2.fromScale(1, 0.03) or UDim2.fromScale(0.02, 1),
		})
	end
	task.delay(DURACION_HUMO + 0.05, function()
		for i, f in ipairs(bordes) do f.Size = tamanoBorde[i] end
	end)
	for _, c in ipairs(estelas) do c.obj.Visible = false end

	local alto = math.max(gui.AbsoluteSize.Y, 360)
	for i, c in ipairs(humosBorde) do -- nubes en los dos costados, más densas abajo
		local izquierda = i % 2 == 1
		local x = math.random() * 0.07
		if not izquierda then x = 1 - x end
		local y = 1.02 - math.random() ^ 1.7 * 0.75
		local t = math.random(16, 30) / 100 * alto
		local gris = math.random(10, 32)
		local color = rgb(gris, gris - 3, gris + 7)
		task.delay(math.random() * 0.25, function()
			local f = c.obj
			f.Position, f.Size = UDim2.fromScale(x, y), UDim2.fromOffset(t * 0.55, t * 0.55)
			f.BackgroundColor3, c.centro.BackgroundColor3 = color, color
			f.BackgroundTransparency, c.centro.BackgroundTransparency = 0.6, 0.45
			f.Visible = true
			local info = TweenInfo.new(DURACION_HUMO - 0.45 + math.random() * 0.3, Enum.EasingStyle.Sine)
			lanzar(c, info, {
				Position = UDim2.fromScale(x + (izquierda and -0.13 or 0.13), y - 0.06 - math.random() * 0.16),
				Size = UDim2.fromOffset(t * 1.9, t * 1.9), BackgroundTransparency = 1,
			})
			if c.tenue then c.tenue:Cancel() end
			c.tenue = TweenService:Create(c.centro, info, { BackgroundTransparency = 1 })
			c.tenue:Play()
		end)
	end
end

local function terminarHumo()
	if not humoInicio then return end
	humoInicio, fuegoSuelo = nil, 0
	for _, c in ipairs(capasSuelo) do c.Visible, c.GroupTransparency = false, 0.28 end
end

-- Marca de impacto en la mira
local marcaImpacto = {}
for _, d in ipairs({ {-1, -1}, {1, -1}, {-1, 1}, {1, 1} }) do
	local m = nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, d[1] * 14, 0.5, d[2] * 14),
		Size = UDim2.fromOffset(16, 3), Rotation = 45 * d[1] * d[2],
		BorderSizePixel = 0, BackgroundTransparency = 1, ZIndex = 20,
	}, gui)
	local s = nuevo("UIStroke", { Thickness = 1, Color = NEGRO, Transparency = 1 }, m)
	table.insert(marcaImpacto, { obj = m, trazo = s, d = d })
end

local function impacto()
	local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for i, m in ipairs(marcaImpacto) do
		m.obj.BackgroundColor3 = Color3.fromRGB(255, 45, 45)
		m.obj.BackgroundTransparency, m.trazo.Transparency = 0, 0
		m.obj.Position = UDim2.new(0.5, m.d[1] * 9, 0.5, m.d[2] * 9)
		animar("mira" .. i, m.obj, info, {
			BackgroundTransparency = 1, Position = UDim2.new(0.5, m.d[1] * 18, 0.5, m.d[2] * 18),
		})
		animar("miraT" .. i, m.trazo, info, { Transparency = 1 })
	end
end

---------------- CALAVERAS A LOS LADOS (una por kill, se van amontonando) ----------------
-- Es el mismo dibujo de la calavera grande. Cada una va en un CanvasGroup: Roblox la
-- dibuja una vez y después la mueve como si fuera una imagen
local LIENZO_W, LIENZO_H, LIENZO_Y = 340, 370, 5 -- en unidades del dibujo grande
local PASO_CRANEO = MOVIL and 7 or 5

-- Sitios del montón derecho (el izquierdo es su espejo): 3 abajo, 2 en medio y 1 arriba
local MONTON = { {320, 172}, {397, 178}, {474, 170}, {358, 100}, {436, 103}, {397, 32} }
local INCLINACION = { -9, 4, 13, -4, 10, 3 }
local CAPA_SITIO = { 33, 32, 31, 22, 21, 11 } -- las de abajo quedan delante

local function medirPantalla()
	local tam = gui.AbsoluteSize
	local ancho, alto = tam.X, tam.Y
	if alto < 100 then ancho, alto = 1280, 720 end
	kPantalla = math.clamp(math.min(alto / 720, ancho / 600), 0.65, 1.5)
	escalaBase = TAM_EMBLEMA * kPantalla
	centroY = HUD_Y * kPantalla
end

local function cancelar(clave)
	if tweens[clave] then tweens[clave]:Cancel() end
end

-- Todo lo de la pila va en su propia función: Luau admite 200 variables locales por función
local Pila = (function()

-- Cada calavera es el mismo dibujo del emblema, simplificado para su tamaño, dentro de
-- un CanvasGroup: Roblox la dibuja una vez y después la mueve como si fuera una imagen
local LIENZO_W, LIENZO_H, LIENZO_Y = 280, 320, 4 -- en unidades del dibujo grande
local PASO_CRANEO = MOVIL and 12 or 10

-- Sitios del montón derecho (el izquierdo es su espejo): 3 abajo, 2 en medio y 1 arriba
local MONTON = { {258, 82}, {350, 90}, {442, 80}, {303, 6}, {395, 12}, {349, -68} }
local INCLINACION = { -9, 4, 13, -4, 10, 3 }
local CAPA_SITIO = { 33, 32, 31, 22, 21, 11 } -- las de abajo quedan delante

local pilaGui = nuevo("ScreenGui", {
	Name = NOMBRE_PILA, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 51,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)
local pila = nuevo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, pilaGui)

local function marco(padre, z)
	return nuevo("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z }, padre)
end

local function bloque(padre, x, y, w, h, color, z, giro, redondo)
	local f = nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5 + x / LIENZO_W, 0.5 + (y - LIENZO_Y) / LIENZO_H),
		Size = UDim2.fromScale(w / LIENZO_W, h / LIENZO_H), BackgroundColor3 = color,
		BorderSizePixel = 0, ZIndex = z, Rotation = giro or 0,
	}, padre)
	if redondo then redondear(f) end
	return f
end

-- Rellena un polígono; las franjas casi iguales y seguidas se unen en un solo Frame
local function miniRelleno(padre, puntos, color, z, lista)
	local paso = PASO_CRANEO
	local hechas = {}
	escanear(puntos, function(x0, x1, y)
		for _, r in ipairs(hechas) do
			if r.y1 == y and math.abs(r.a - x0) < 5 and math.abs(r.b - x1) < 5 then
				r.y1 = y + paso
				return
			end
		end
		table.insert(hechas, { a = x0, b = x1, y0 = y, y1 = y + paso })
	end, paso)
	for _, r in ipairs(hechas) do
		local medio = (r.y0 + r.y1) / 2
		local f = bloque(padre, (r.a + r.b) / 2, medio + paso / 4, r.b - r.a, r.y1 - r.y0 + paso / 2, color, z)
		if lista then table.insert(lista, { obj = f, y = medio }) end
	end
end

local function miniAmbos(padre, puntos, color, z, lista)
	miniRelleno(padre, puntos, color, z, lista)
	miniRelleno(padre, espejo(puntos), color, z, lista)
end

-- Fuego de los ojos: la misma columna de círculos que ondula, con menos círculos
local function arderMini(llama, t)
	local pulso = 1 + math.sin(t * 11 + llama.fase) * 0.13 + math.sin(t * 23 + llama.fase * 2) * 0.08
	for _, b in ipairs(llama.bolas) do
		local h = llama.alto * pulso * b.alto * b.v
		local vaiven = math.sin(b.v * 7 - t * 10 + llama.fase) * llama.radio * 0.45 * b.v
		b.obj.Position = UDim2.fromScale(0.5 + (llama.x + vaiven + llama.inclinacion * h) / LIENZO_W,
			0.5 + (llama.y - h - LIENZO_Y) / LIENZO_H)
	end
end

local function miniLlama(lista, padre, x, y, ancho, alto, inclinacion)
	local llama = {
		x = x, y = y, radio = ancho / 2, alto = alto, inclinacion = inclinacion,
		fase = azar(#lista * 7 + 3) * math.pi * 2, bolas = {},
	}
	for z = 1, 2 do
		local capaLlama = CAPAS_LLAMA[z]
		for _, v in ipairs({ 0.05, 0.34, 0.64 }) do
			local d = ancho * capaLlama.ancho * math.min(1, 0.72 + v * 2) * (1 - v) ^ 0.85
			local bola = bloque(padre, x, y, d, d * 2, NEGRO, z, math.deg(math.atan(inclinacion)), true)
			table.insert(llama.bolas, { obj = bola, v = v, alto = capaLlama.alto, tono = capaLlama.tono })
		end
	end
	arderMini(llama, 0)
	table.insert(lista, llama)
end

local function crearCraneo(i)
	local obj = nuevo("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(LIENZO_W, LIENZO_H),
		BackgroundTransparency = 1, Visible = false,
	})
	local lienzo = nuevo("CanvasGroup", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, obj)
	local r = {
		obj = obj, lienzo = lienzo, escala = nuevo("UIScale", { Scale = 1 }, obj),
		fuegoOjos = marco(obj, 2), hueso = {}, sombra = {}, ojos = {}, llamas = {},
	}
	miniRelleno(lienzo, borde, NEGRO, 1)
	miniRelleno(lienzo, silueta, HUESO, 2, r.hueso)
	miniAmbos(lienzo, SIEN, HUESO, 3, r.sombra)
	miniAmbos(lienzo, POMULO, HUESO, 3, r.sombra)
	miniAmbos(lienzo, CUENCA, NEGRO, 4)
	miniRelleno(lienzo, NARIZ, NEGRO, 4)
	for _, p in ipairs(PINCELADAS) do
		local camino, g0, g1 = p[1], p[2], p[3]
		-- Sin dientes verticales ni rayitas finas: a este tamaño serían una mancha
		if #camino > 2 and g0 > 1 then
			for _, lado in ipairs(p[4] and { 1, -1 } or { 1 }) do
				for k = 1, #camino - 1 do
					local a, b = camino[k], camino[k + 1]
					local ax, bx = a[1] * lado, b[1] * lado
					local g = math.max((g0 + (g1 - g0) * (k - 0.5) / (#camino - 1)) * 1.3, 11)
					local dx, dy = bx - ax, b[2] - a[2]
					bloque(lienzo, (ax + bx) / 2, (a[2] + b[2]) / 2, math.sqrt(dx * dx + dy * dy) + g * 0.5, g,
						NEGRO, 5, math.deg(math.atan2(dy, dx)))
				end
			end
		end
	end
	miniAmbos(lienzo, COLMILLO, NEGRO, 6)
	miniAmbos(lienzo, COLMILLO_HUESO, HUESO, 7, r.hueso)

	for _, lado in ipairs({ -1, 1 }) do
		local iris = bloque(lienzo, lado * 49, -10, 40, 22, BLANCO, 8, -lado * 22, true)
		local nucleo = bloque(lienzo, lado * 48, -10, 18, 10, BLANCO, 9, -lado * 22, true)
		table.insert(r.ojos, { iris = iris, nucleo = nucleo })
		miniLlama(r.llamas, r.fuegoOjos, lado * 50, -8, 38, 100, lado * 0.55)
	end
	obj.Parent = pila -- ya armada
	return r
end

local craneos = {}
local enPila, versionPila, nueva = 0, 0, nil
local finLlamasPila = 0

local function asegurar(n)
	while #craneos < n do table.insert(craneos, crearCraneo(#craneos + 1)) end
end

task.spawn(function() -- se arman de a una por fotograma para no dar tirones
	for n = 1, CALAVERAS and PILA_MAX or 0 do
		task.wait()
		if not pila.Parent then return end
		asegurar(n)
	end
end)

local extra = nuevo("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(40, 20), BackgroundTransparency = 1,
	FontFace = FUENTE, TextSize = 16, TextColor3 = BLANCO, Text = "", Visible = false, ZIndex = 80,
}, pila)
nuevo("UIStroke", { Thickness = 2, Color = NEGRO }, extra)

local function destino(i)
	local lado = (i % 2 == 1) and -1 or 1
	local sitio = (math.ceil(i / 2) - 1) % #MONTON + 1
	local p, u = MONTON[sitio], escalaBase
	return UDim2.new(0.5, lado * p[1] * u, 0, centroY + p[2] * u), u * CRANEO_ESCALA,
		lado * INCLINACION[sitio], CAPA_SITIO[sitio]
end

-- Los mismos colores y degradado de hueso que el emblema
local function pintarCraneo(r, paleta)
	local color = paleta.tinte
	local function tono(y) return HUESO:Lerp(color, math.clamp((y + 30) / 160, 0, 1) * 0.6) end
	for _, h in ipairs(r.hueso) do h.obj.BackgroundColor3 = tono(h.y) end
	for _, h in ipairs(r.sombra) do h.obj.BackgroundColor3 = tono(h.y):Lerp(NEGRO, 0.35) end
	for _, o in ipairs(r.ojos) do
		o.iris.BackgroundColor3, o.nucleo.BackgroundColor3 = color, color:Lerp(BLANCO, 0.8)
	end
	for _, llama in ipairs(r.llamas) do
		for _, b in ipairs(llama.bolas) do b.obj.BackgroundColor3 = paleta[b.tono] end
	end
	r.fuegoOjos.Visible = true
	r.lienzo.GroupColor3 = BLANCO
end

local function quietarCraneo(i)
	for _, clave in ipairs({ "cranX", "cranE", "cranR", "cranF", "cranH", "cranHF", "cranA" }) do
		cancelar(clave .. i)
	end
	local r = craneos[i]
	local cero = UDim2.fromScale(0, 0)
	r.lienzo.Position, r.fuegoOjos.Position, r.lienzo.GroupTransparency = cero, cero, 0
end

local function vaciarPila()
	versionPila = versionPila + 1
	enPila, nueva = 0, nil
	extra.Visible = false
	for i, r in ipairs(craneos) do
		quietarCraneo(i)
		r.obj.Visible = false
	end
end

local function ponerCraneo(kill)
	local i = math.min(kill, PILA_MAX)
	asegurar(i)
	enPila = math.max(enPila, i)
	local mia = versionPila

	-- Las del mismo montón dan un brinco al recibir el golpe
	for j = 1, enPila do
		if j ~= i and j % 2 == i % 2 and craneos[j] then
			local r = craneos[j]
			local info = TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true,
				math.abs(i - j) * 0.02)
			local arriba = UDim2.fromScale(0, -0.1)
			cancelar("cranH" .. j)
			cancelar("cranHF" .. j)
			r.lienzo.Position, r.fuegoOjos.Position = UDim2.fromScale(0, 0), UDim2.fromScale(0, 0)
			animar("cranH" .. j, r.lienzo, info, { Position = arriba })
			animar("cranHF" .. j, r.fuegoOjos, info, { Position = arriba })
		end
	end

	-- La nueva cae girando sobre el montón
	local r = craneos[i]
	quietarCraneo(i)
	local tono = paletaDe(kill)
	pintarCraneo(r, tono)
	local pos, k, giro, z = destino(i)
	r.obj.Position, r.obj.Visible, r.obj.ZIndex = pos, true, 60
	r.escala.Scale = k * 2.6
	r.lienzo.Rotation, r.fuegoOjos.Rotation = giro - 60, giro - 60
	local golpeCraneo = TweenInfo.new(0.3, Enum.EasingStyle.Back)
	animar("cranE" .. i, r.escala, golpeCraneo, { Scale = k })
	animar("cranR" .. i, r.lienzo, golpeCraneo, { Rotation = giro })
	animar("cranF" .. i, r.fuegoOjos, golpeCraneo, { Rotation = giro })
	task.delay(0.32, function()
		if mia == versionPila and r.obj.ZIndex == 60 then r.obj.ZIndex = z end
	end)
	nueva, finLlamasPila = r, os.clock() + 1.4

	extra.Visible = kill > PILA_MAX
	extra.Text = "+" .. math.max(kill - PILA_MAX, 0)
	extra.TextColor3 = tono.tinte
	extra.Position = UDim2.new(0.5, 349 * escalaBase, 0, centroY - 150 * escalaBase)
end

local function sumarCraneos(desde, hasta)
	if not CALAVERAS then return end
	if desde <= 1 then vaciarPila() end -- racha nueva
	local mia = versionPila
	local pausa = math.min(0.1, 0.8 / (hasta - desde + 1)) -- varias a la vez: una tras otra
	for kill = desde, hasta do
		task.delay(0.16 + (kill - desde) * pausa, function()
			if mia == versionPila then ponerCraneo(kill) end
		end)
	end
end

local function arderPila(ahora) -- solo la más nueva se mueve: las demás quedan quietas
	if not nueva then return end
	for _, llama in ipairs(nueva.llamas) do arderMini(llama, ahora) end
end

-- Se apagan y caen. Solo cambian propiedades del CanvasGroup: no hay que redibujarlas
local function romperPila()
	versionPila = versionPila + 1
	local mia = versionPila
	extra.Visible = false
	local cuantas = math.min(enPila, #craneos)
	enPila, nueva = 0, nil
	for i = 1, cuantas do
		local r = craneos[i]
		if r.obj.Visible then
			quietarCraneo(i)
			r.lienzo.GroupColor3 = rgb(105, 105, 118)
			r.fuegoOjos.Visible = false
			local caer = TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.In, 0, false, i * 0.025)
			animar("cranX" .. i, r.obj, caer, {
				Position = r.obj.Position + UDim2.fromOffset(math.random(-18, 18), math.random(36, 60) * kPantalla),
			})
			animar("cranR" .. i, r.lienzo, caer, { Rotation = math.random(-100, 100) })
			animar("cranA" .. i, r.lienzo, caer, { GroupTransparency = 1 })
		end
	end
	task.delay(0.7 + cuantas * 0.025, function()
		if mia == versionPila then vaciarPila() end
	end)
end

gui.Destroying:Connect(function() pilaGui:Destroy() end)

return {
	sumar = sumarCraneos, romper = romperPila, arder = arderPila,
	version = function() return versionPila end,
	llamasHasta = function() return finLlamasPila end,
}
end)()

---------------- ENTRADA Y SALIDA DEL EMBLEMA ----------------
local function armar() -- deja la calavera entera
	for lado, fila in ipairs(trozos) do
		for banda, t in ipairs(fila) do
			cancelar("trozo" .. lado .. banda)
			t.pivote.Position, t.pivote.Rotation = UDim2.fromScale(t.x, t.y), 0
		end
	end
	grietas.Visible = false
end

-- El cráneo revienta: los seis trozos saltan y después caen
local EMPUJE = { { 0.12, -0.08, 28 }, { 0.17, 0.02, 14 }, { 0.1, 0.09, -24 } }
local function reventar()
	local mia = version
	grietas.Visible = false
	for lado, fila in ipairs(trozos) do
		local s = lado == 1 and -1 or 1
		for banda, t in ipairs(fila) do
			local e, clave = EMPUJE[banda], "trozo" .. lado .. banda
			animar(clave, t.pivote, TweenInfo.new(0.2, Enum.EasingStyle.Quart), {
				Position = UDim2.fromScale(t.x + s * e[1], t.y + e[2]), Rotation = s * e[3],
			})
			task.delay(0.32, function()
				if mia ~= version then return end
				animar(clave, t.pivote, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = UDim2.fromScale(t.x + s * e[1] * 1.45, t.y + e[2] + 0.15), Rotation = s * e[3] * 2.2,
				})
			end)
		end
	end
end

local function mostrarHud(visible)
	if visible then
		if hud.Visible then
			escalaHud.Scale = kPantalla * 1.2 -- golpecito
		else
			hud.Visible = true
			escalaHud.Scale = kPantalla * 0.3
			brilloGrad.Offset = Vector2.new(-1, 0)
			brilloTween:Play()
		end
		hud.Position = UDim2.new(0.5, 0, 0, centroY)
		animar("hud", escalaHud, TweenInfo.new(0.28, Enum.EasingStyle.Back), { Scale = kPantalla })
	else
		animar("hud", escalaHud, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 })
		task.delay(0.3, function()
			if saliendo then
				hud.Visible = false
				brilloTween:Cancel()
			end
		end)
	end
end

local function recargarBarra() -- se llena de golpe con un fogonazo
	finRecarga = os.clock() + 0.28
	punta.Visible = true
	animar("barra", barra, TweenInfo.new(0.28, Enum.EasingStyle.Quart), { Size = UDim2.fromScale(1, 1) })
	destelloBarra.BackgroundTransparency = 0.1
	animar("destelloBarra", destelloBarra, TweenInfo.new(0.4), { BackgroundTransparency = 1 })
	escalaContador.Scale = 2.1
	animar("contador", escalaContador, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 })
end

local function esconderCartel()
	version = version + 1
	local mia = version
	fuegoObjetivo, fuegoVelocidad = 0, 14
	saliendo = true
	local info = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	animar("alfa", cartel, info, { GroupTransparency = 1 })
	animar("escala", escala, info, { Scale = escala.Scale * 0.6 })
	mostrarHud(false)
	task.delay(0.32, function()
		if mia == version then cartel.Visible = false end
	end)
end

-- El emblema da un golpe en su sitio, arriba; al chocar revienta la tinta.
-- "primera" es cuando todavía no estaba en pantalla
local function golpe(primera, progreso, alChocar)
	version = version + 1
	local mia = version
	armar()
	local final = escalaBase * (0.92 + progreso * 0.14)

	escalaAtras.Scale, escalaOjos.Scale = final, final
	for i, h in ipairs(halos) do
		local d = (350 + i * 26) * final
		h.Size, h.Position = UDim2.fromOffset(d, d), UDim2.new(0.5, 0, 0, centroY)
	end

	saliendo = false
	cartel.Visible = true
	local sitio = UDim2.new(0.5, 0, 0, centroY)
	cartel.Position, capaAtras.Position, capaOjos.Position = sitio, sitio, sitio
	cartel.Rotation, capaAtras.Rotation, capaOjos.Rotation = 0, 0, 0
	cancelar("alfa")
	cartel.GroupTransparency = primera and 0.7 or 0
	if primera then animar("alfa", cartel, TweenInfo.new(0.16), { GroupTransparency = 0 }) end
	escala.Scale = final * (primera and 2.2 or 1.55)
	animar("escala", escala, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = final })

	escalaSplats.Scale = 0.55
	for i, g in ipairs(goteos) do
		cancelar("gota" .. i)
		cancelar("punta" .. i)
		g.obj.Size = UDim2.fromScale(g.tamano.X.Scale, 0)
		g.punta.Position = g.inicio
	end

	task.delay(0.16, function()
		if mia ~= version then return end
		aroGiro.Rotation = -110
		animar("aroGiro", aroGiro, TweenInfo.new(0.5, Enum.EasingStyle.Quart), { Rotation = 0 })
		animar("splats", escalaSplats, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 })
		local lento = TweenInfo.new(0.9, Enum.EasingStyle.Quad)
		for i, g in ipairs(goteos) do
			animar("gota" .. i, g.obj, lento, { Size = g.tamano })
			animar("punta" .. i, g.punta, lento, { Position = g.fin })
		end
		alChocar()
	end)
end

---------------- LÓGICA DE LA RACHA ----------------
local perderRacha

local function actualizar(dt)
	local ahora = os.clock()
	fpsMedio = fpsMedio + (1 / math.max(dt, 1 / 240) - fpsMedio) * 0.05
	ligero = fpsMedio < 40

	local resta = limite - ahora
	if racha > 0 and resta <= 0 then perderRacha() end

	-- Todo lo visual va a FPS_EFECTOS, no en cada fotograma
	if ahora < proximoTick then return end
	proximoTick = ahora + 1 / (ligero and FPS_EFECTOS * 0.6 or FPS_EFECTOS) - 0.004
	local paso = math.min(ahora - ultimoTick, 0.1)
	ultimoTick = ahora

	local reciente = ahora < finReciente
	if racha >= 2 then
		if ahora >= finRecarga then barra.Size = UDim2.fromScale(math.clamp(resta / VENTANA, 0, 1), 1) end
		-- Últimos 5 segundos: la barra tiembla y parpadea en rojo
		local urgente = resta <= 5
		barra.BackgroundColor3 = urgente and math.floor(ahora * 8) % 2 == 0 and rgb(255, 70, 70) or BLANCO
		barraFondo.Position = UDim2.fromOffset(urgente and math.random(-2, 2) or 0, 78)
		escribir(hudTiempo, string.format("%.1f", math.max(resta, 0)))
		hudTiempo.texto.TextColor3 = urgente and rgb(255, 90, 90) or BLANCO
	end
	if hud.Visible then
		punta.Position = UDim2.fromScale(barra.Size.X.Scale, 0.5)
		local chisporroteo = 14 + math.random() * 7
		puntaBolas[1].Size = UDim2.fromOffset(chisporroteo, chisporroteo)
		puntaBolas[2].Position = UDim2.fromOffset(math.random(-1, 1), -1 - math.random(0, 2))
	end

	if racha > 0 and (ahora < Pila.llamasHasta() or racha >= MAXIMO) then Pila.arder(ahora) end

	-- Temblor solo del emblema; en GODLIKE queda vibrando y soltando fuego
	fuerzaTemblor = math.max(0, fuerzaTemblor - paso * 45)
	local f = fuerzaTemblor

	-- Llamas
	fuego = fuego + (fuegoObjetivo - fuego) * math.min(1, paso * fuegoVelocidad)
	if fuegoObjetivo == 0 and fuego < 0.04 then fuego = 0 end
	local enGodlike = racha >= MAXIMO
	-- Frenesí: empieza suave en la 7.ª y sube hasta GODLIKE
	local frenesi = 0
	if racha >= FRENESI_DESDE then
		frenesi = math.min(1, 0.35 + 0.65 * (racha - FRENESI_DESDE) / math.max(1, MAXIMO - FRENESI_DESDE)) * FRENESI
	end
	if humoInicio and ahora - humoInicio >= DURACION_HUMO then terminarHumo() end
	if not humoInicio then
		local meta = enGodlike and 1 or (not ligero and frenesi * 0.6 or 0) -- fuego en las esquinas
		fuegoSuelo = fuegoSuelo + (meta - fuegoSuelo) * math.min(1, paso * 6)
		if meta == 0 and fuegoSuelo < 0.04 then fuegoSuelo = 0 end
	end

	capaAtras.Visible = fuego > 0
	capaOjos.Visible = fuego > 0 and ojosEnLlamas
	for _, c in ipairs(capasSuelo) do c.Visible = fuegoSuelo > 0 or humoInicio ~= nil end

	-- El fuego del emblema va rápido tras cada kill y despacio en reposo
	if ahora >= proximaLlama then
		local hz = reciente and FPS_EFECTOS or (enGodlike and FPS_REPOSO * 1.5 or FPS_REPOSO)
		proximaLlama = ahora + 1 / (ligero and hz * 0.6 or hz) - 0.004
		for i, h in ipairs(halos) do
			h.Visible = fuego > 0
			h.BackgroundTransparency = 1 - math.min(fuego, 1) * (0.028 + math.sin(ahora * 9 + i) * 0.006)
		end
		if fuego > 0 then
			for _, llama in ipairs(llamasAtras) do arder(llama, ahora, fuego) end
			if ojosEnLlamas then
				for _, llama in ipairs(llamasOjos) do arder(llama, ahora, fuego) end
			end
		end
	end
	if (fuegoSuelo > 0 or humoInicio) and ahora >= proximoSuelo then -- las esquinas, a 15 por segundo
		proximoSuelo = ahora + (ligero and 1 / 10 or 1 / 15) - 0.004
		local k = math.max(gui.AbsoluteSize.Y, 360) / 720
		-- El humo se abre más que el fuego: la capa crece solo mientras dura
		local medida = UDim2.new(0, math.ceil((humoInicio and 340 or 270) * k), humoInicio and 0.5 or 0.4, 0)
		for _, c in ipairs(capasSuelo) do c.Size = medida end
		if humoInicio then -- ondula más lento, se aclara y se va
			local p = math.clamp((ahora - humoInicio) / DURACION_HUMO, 0, 1)
			for _, c in ipairs(capasSuelo) do c.GroupTransparency = 0.1 + 0.9 * p ^ 1.7 end
			for _, llama in ipairs(llamasSuelo) do arder(llama, ahora * 0.45, humoFuerza, k, p) end
		else
			for _, llama in ipairs(llamasSuelo) do arder(llama, ahora, fuegoSuelo, k) end
		end
	end

	if ahora >= proximaBrasa then
		local freno = ligero and 2.5 or 1
		if reciente and fuego > 0.3 then
			proximaBrasa = ahora + (0.09 - progresoActual * 0.05) * freno
			brasa()
		elseif enGodlike then
			proximaBrasa = ahora + 0.09 * freno
			brasa(math.random() < 0.7)
		end
	end

	if enGodlike then
		f = math.max(f, 1.5)
		hudNombre.trazo.Color = NEGRO:Lerp(paletaActual.medio, (math.sin(ahora * 12) + 1) / 2)
	end

	if frenesi > 0 then
		local fase = (ahora * (1.2 + frenesi)) % 1 -- doble latido, como un corazón
		local latido = math.max(math.exp(-((fase - 0.1) * 11) ^ 2), 0.7 * math.exp(-((fase - 0.36) * 11) ^ 2))
		if ahora > finDestello then
			local color = paletaActual.fuera:Lerp(paletaActual.medio, latido)
			for _, b in ipairs(bordes) do
				b.BackgroundColor3 = color
				b.BackgroundTransparency = 1 - (0.05 + 0.06 * frenesi + 0.14 * frenesi * latido)
			end
		end
		bordesActivos = true
		if ahora >= proximaEstela then
			proximaEstela = ahora + (ligero and 2 or 1) / (4 + 8 * frenesi)
			estela(frenesi)
		end
	elseif bordesActivos then
		bordesActivos = false
		if ahora > finDestello then
			for _, b in ipairs(bordes) do b.BackgroundTransparency = 1 end
		end
	end

	if cartel.Visible and not saliendo then
		-- Se mueve el CanvasGroup entero: así Roblox no tiene que volver a dibujarlo
		local dx, dy = (math.random() - 0.5) * f * 0.6, (math.random() - 0.5) * f * 0.6
		local pos = UDim2.new(0.5, dx, 0, centroY + dy + math.sin(ahora * 2.4) * 1.5)
		local giro = math.sin(ahora * 34) * fuerzaTemblor * 0.4
		cartel.Position, capaAtras.Position, capaOjos.Position = pos, pos, pos
		cartel.Rotation, capaAtras.Rotation, capaOjos.Rotation = giro, giro, giro

		if reciente then -- los ojos laten solo un momento (esto sí redibuja el emblema)
			local latido = 1 + math.sin(ahora * 14) * 0.18
			for _, o in ipairs(ojos) do
				o.halo.Size = UDim2.fromScale(o.tamano.X.Scale * latido, o.tamano.Y.Scale * latido)
			end
		end
	end

	if racha == 0 and fuerzaTemblor == 0 and not cartel.Visible and fuego == 0 and fuegoSuelo == 0 and not humoInicio then
		bucle:Disconnect()
		bucle = nil
	end
end

local function encenderBucle()
	if not bucle then
		ultimoTick, proximoTick = os.clock(), 0
		bucle = RunService.Heartbeat:Connect(actualizar)
	end
end

local function registrarKill(cantidad)
	cantidad = cantidad or 1
	if racha > 0 and os.clock() >= limite then perderRacha() end -- ya se había acabado el tiempo
	local antes = racha
	racha = racha + cantidad
	limite = os.clock() + (racha == 1 and VENTANA_DOBLE or VENTANA)
	encenderBucle()
	if racha < 2 then return end -- la primera kill no avisa nada

	local indice = math.min(racha, MAXIMO)
	local nivel = NIVELES[indice]
	local progreso = (indice - 2) / (MAXIMO - 2) -- 0 a 1, todo escala con esto
	local paleta = paletaDe(indice)

	terminarHumo()
	medirPantalla()
	impacto()
	Pila.sumar(antes >= 2 and antes + 1 or 1, racha)
	progresoActual, ojosEnLlamas = progreso, true
	finReciente = os.clock() + 1.4
	colorearLlamas(llamasSuelo, paleta)
	pintar(nivel.texto, paleta)
	escribir(contador, "×" .. racha)
	saliendo = false
	mostrarHud(true)
	recargarBarra()
	reproducir(nivel.sonido)

	golpe(antes < 2 or not cartel.Visible, progreso, function()
		fuerzaTemblor = 5 + progreso * 9
		local intensidad = 0.72 + progreso * 0.3
		fuego, fuegoObjetivo, fuegoVelocidad = intensidad * 1.25, intensidad, 4 -- llamarada
		ondaExpansiva(paleta.tinte)
		if racha >= FRENESI_DESDE then destello(paleta.medio, 0.15 + progreso * 0.2) end
		chispas(paleta.tinte, math.floor((10 + progreso * 18) * (ligero and 0.4 or 1)))
		for _ = 1, math.floor((5 + progreso * 10) * (ligero and 0.4 or 1)) do brasa() end
	end)
end

function perderRacha()
	local perdida = racha
	racha = 0
	if perdida < 2 then return end -- con una sola kill no hay nada que perder
	local pilaPerdida = Pila.version()
	local eraMaxima = perdida >= MAXIMO

	ojosEnLlamas, progresoActual, finReciente = false, 0, 0
	fuego, fuegoObjetivo = 0, 0 -- el humo ocupa el lugar de las llamas
	pintar(eraMaxima and TEXTOS.godlike or TEXTOS.racha, CENIZA, true)
	escribir(contador, "×" .. perdida)
	escribir(hudTiempo, "")
	punta.Visible = false
	finRecarga = math.huge
	animar("barra", barra, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(0, 1) })
	if perdida >= FRENESI_DESDE then -- había fuego en los bordes: se apaga en humo
		if fuegoSuelo > 0.05 then
			humoInicio, humoFuerza, proximoSuelo = os.clock(), fuegoSuelo, 0
			colorearLlamas(llamasSuelo, PALETA_HUMO)
		end
		if FRENESI > 0 then humoBordes() end
	end
	encenderBucle()
	reproducir(eraMaxima and SONIDO_PERDER_MAX or SONIDO_PERDER)

	golpe(false, 0, function()
		fuerzaTemblor = eraMaxima and 12 or 7
		grietas.Visible = true -- primero se agrieta...
		local mia = version
		task.delay(0.25, function() -- ...y luego revienta
			if Pila.version() == pilaPerdida then Pila.romper() end
			if mia ~= version then return end
			reventar()
			chispas(rgb(214, 208, 192), ligero and 6 or 14) -- esquirlas de hueso
			humear()
			task.delay(DURACION_PERDIDA, function()
				if mia == version then esconderCartel() end
			end)
		end)
	end)
end

gui.Parent = playerGui

---------------- DETECCIÓN DE KILLS ----------------
-- leaderstats.Kills es un StringValue (ej. "82")
local conexionKills

local function leerKills(valor)
	local digitos = string.gsub(tostring(valor.Value), "%D", "") -- quita caracteres invisibles
	return tonumber(digitos)
end

local function vigilarKills(valor)
	if valor.Name ~= "Kills" or not valor:IsA("ValueBase") then return end
	if conexionKills then conexionKills:Disconnect() end
	local ultimo = leerKills(valor)
	conexionKills = conectar(valor.Changed, function()
		local actual = leerKills(valor)
		if not actual then return end
		if ultimo and actual > ultimo then registrarKill(actual - ultimo) end
		ultimo = actual
	end)
end

local function vigilarTabla(carpeta)
	if carpeta.Name ~= "leaderstats" then return end
	conectar(carpeta.ChildAdded, vigilarKills)
	local kills = carpeta:FindFirstChild("Kills")
	if kills then vigilarKills(kills) end
end

conectar(player.ChildAdded, vigilarTabla)
local tabla = player:FindFirstChild("leaderstats")
if tabla then vigilarTabla(tabla) end

---------------- MUERTE, PRUEBAS Y CIERRE ----------------
local conexionMuerte
local function alAparecer(personaje)
	local humanoide = personaje:WaitForChild("Humanoid", 10)
	if not humanoide or not gui.Parent then return end -- pudo apagarse mientras esperaba
	if conexionMuerte then conexionMuerte:Disconnect() end -- la del personaje anterior
	conexionMuerte = humanoide.Died:Connect(perderRacha)
end
conectar(player.CharacterAdded, alAparecer)
if player.Character then task.spawn(alAparecer, player.Character) end

if MODO_PRUEBA then
	conectar(UserInputService.InputBegan, function(input, procesado)
		if procesado then return end
		if input.KeyCode == Enum.KeyCode.PageUp then registrarKill(1) end
		if input.KeyCode == Enum.KeyCode.PageDown then perderRacha() end
	end)
end

gui.Destroying:Connect(function()
	for _, c in ipairs(conexiones) do c:Disconnect() end
	if bucle then bucle:Disconnect() end
	if conexionMuerte then conexionMuerte:Disconnect() end
	for _, s in pairs(sonidos) do s:Destroy() end
end)

return gui
end -- iniciar

function M.Start()
	if activo and activo.Parent then return end -- ya está encendido
	activo = iniciar()
end

function M.Stop()
	if activo then
		activo:Destroy() -- su Destroying desconecta todo y borra los sonidos
		activo = nil
	end
end

return M
