local M = {}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local _lplr
local _mouse
local _env
local _camera = workspace.CurrentCamera
local _conns = {}
local _captureConn
local _capturing = false
local _bangKey = Enum.KeyCode.Quote
local _holding = false
local _latched = false
local _lockedMode = false
local _targetHRP
local _targetPlayer
local _leftDown = false
local _rightDown = false
local _rescore = 0
local _pingValue = 0
local _pingAt = 0

local _dropTargetRoot
local _dropStickUntil = 0
local _dropCompletedFor
local _dropCompletedAt = 0

-- Rastreador de movimiento del objetivo (historial corto de posiciones)
local _trackRoot
local _hT = {}
local _hP = {}
local _hV = {}   -- velocidad REPORTADA por el motor en cada muestra (alineada con _hT/_hP)
local _trackVel = Vector3.zero
local _steadyFor = 0
local _runFor = 0
local _agree = 0

-- Freno anti bang-mutuo (ver updateFlipGuard)
local _prevFlatLook
local _flips = {}
local _holdUntil = 0
local _holdPending = false
local _lastLead = 0

-- Aprendizaje de la ganancia del adelanto (ver learnLead)
local Q_CAP = 256
local _gain = 1
local _accGain = 1
local _gScore = {}
local _aScore = {}
local _qM, _qP, _qL, _qC = {}, {}, {}, {}
local _qHead, _qCount = 1, 0
local _learnAt = 0
local _lastLeadV = Vector3.zero

-- Lecturas del objetivo cacheadas UNA vez por frame (cada lectura de propiedad cruza a C++)
local _cPos, _cLook, _cVel = Vector3.zero, Vector3.zAxis, Vector3.zero
-- RaycastParams compartido (un solo objeto para todos los raycasts)
local _rayParams, _rayMyChar, _rayTargetRoot, _rayTargetChar
local _stepLead = Vector3.zero   -- adelanto calculado en step(), reutilizado por la segunda pasada (refresh)
local _matchedFv               -- velocidad horizontal copiada del objetivo (o nil), idem
local _lastStepAt, _lastRefreshAt = 0, 0
local _cachedMyRoot
local _lastCorr = Vector3.zero
local _trackAcc = Vector3.zero
local _accPrev = Vector3.zero
local _accFor = 0
local _accFromReported = false
local _lastHorizon = 0.2
local _holdGraceUntil = 0
local _holdAnchor

local PB = {
    MAX_3D_DIST = 150,
    MAX_ENGAGED_DIST = 250,
    W_PROXIMITY = 7.0,
    W_MOUSE = 3.0,
    MAX_SCREEN_DIST_MOUSE = 350,
    W_CONTINUITY = 2.0,
    RESCORE_INTERVAL = 12,
    CAMERA_SMOOTH = 1,

    -- Prediccion / anti-retraso -------------------------------------------------
    PREDICT_MIN_TIME = 0.03,
    PREDICT_MAX_TIME = 0.30,   -- tope del ping usado (antes 0.12)
    PING_SMOOTH = 0.3,         -- suavizado del ping: evita que el adelanto "respire" con cada pico
    LEAD_EXTRA_TIME = 0.10,    -- retraso de interpolacion que el ping no incluye. CALIBRALO en directo
                               -- con [ y ] (ver CAL_*): a 1000+ studs/s 30 ms de error = 30 studs
    CATCHUP_BOOST = 0.15,      -- "superarlo por poquito": +15% sobre el adelanto...
    CATCHUP_MAX_EXTRA = 2,     -- ...pero nunca mas de estos studs de extra (evita pasarse a alta velocidad)

    PREDICT_MAX_DIST = 45,         -- adelanto horizontal maximo en movimiento normal (antes 4)
    PREDICT_MAX_DIST_STEADY = 1200, -- idem cuando el movimiento es sostenido y en linea recta (tpwalk, vuelo)
    PREDICT_MAX_FALL = 12,         -- adelanto vertical hacia abajo en movimiento normal (antes 3)
    PREDICT_MAX_RISE = 12,         -- idem hacia arriba (antes 0): el raycast protege de suelo y techo
    PREDICT_MAX_VERT_STEADY = 300, -- adelanto vertical (arriba/abajo) en movimiento sostenido (vuelo)
    MAX_SANE_SPEED = 250,          -- velocidad maxima creible en movimiento normal (antes 70)
    MAX_STEADY_SPEED = 6500,       -- idem si es sostenido y coherente (tpwalk 500 = 5016 studs/s)
    MAX_MATCH_SPEED = 400,         -- tope de la velocidad que copias a tu propio cuerpo

    -- Estimacion de velocidad (ventana corta = respuesta, larga = direccion estable)
    VEL_WINDOW_SHORT = 0.04,
    VEL_WINDOW_LONG = 0.14,
    VEL_ACCEL_RATIO = 3,       -- cuanto puede superar la ventana corta a la larga (arranques rapidos)
    VEL_STALE_TIME = 0.25,     -- hueco mayor entre muestras = historial descartado
    TELEPORT_SPEED = 12000,    -- paso entre frames que implicaria mas studs/s que esto = blink, no velocidad
    SHORT_SAMPLES = 4,         -- muestras minimas de la ventana corta para fiarse de ella
    SHORT_COHERENCE = 0.95,    -- recorrido recto en la ventana corta -> respuesta inmediata a giros
    MAX_STEP_SHARE = 0.65,     -- un movimiento real reparte el desplazamiento en varios pasos; si UN solo
                               -- paso aporta mas que esta fraccion es un salto (hop de otro bang, tp)
    BLINK_MIN_STEP = 6,        -- un paso menor que esto nunca es blink por si solo...
    BLINK_RATIO = 6,           -- ...pero uno mayor que 6x el ritmo reciente SI (salto discreto, no velocidad)
    MIN_LEAD_SPEED = 3,        -- por debajo: sin adelanto (ruido, animaciones en idle)
    FULL_LEAD_SPEED = 9,       -- a partir de aqui: adelanto completo (rampa suave entre ambos)

    -- Velocidad que reporta el motor (AssemblyLinearVelocity): exacta e instantanea en jugadores
    -- normales, pero ~0 en dashes por CFrame y basura en flingers. Solo se usa si ha COINCIDIDO
    -- con el movimiento real medido (confianza = media movil de coincidencias).
    REPORT_MIN_SPEED = 8,      -- solo se compara cuando el objetivo se mueve al menos asi
    REPORT_RATIO_MIN = 0.4,    -- coincide si su rapidez esta entre 0.4x y 2.5x la medida
    REPORT_RATIO_MAX = 2.5,    --   (y apunta en la misma direccion)
    REPORT_TRUST = 0.7,        -- confianza minima para usarla en lugar de la medida

    -- "Sostenido" = misma direccion y rapidez durante un rato -> adelanto completo y topes altos
    STEADY_TIME = 0.03,
    STEADY_COHERENCE = 0.85,   -- desplazamiento / recorrido en la ventana (1 = linea recta, 0 = jitter)
    STEADY_MIN_SPEED = 10,
    -- Antes de ser "sostenido" el adelanto se atenua: confianza = t / (t + TRUST_TIME), con t = tiempo
    -- moviendose de forma consistente. Cae a 0 al invertir el movimiento o con jitter/zigzag.
    TRUST_TIME = 0.015,

    CAL_STEP = 0.005,          -- calibracion en directo: segundos por pulsacion de [ o ]
    CAL_STEP_FINE = 0.001,     -- idem manteniendo Shift

    -- Ganancia del adelanto aprendida en vivo: cada prediccion se compara, cuando madura (tras el
    -- horizonte del adelanto), con lo que el objetivo hizo DE VERDAD en el flujo visible. Se elige la
    -- ganancia que mas veces habria caido dentro de HIT_RADIUS: 1.0 contra un runner en recta, mucho
    -- menos contra uno que cambia de direccion cada instante (ahi el adelanto completo se pasa).
    GAIN_LEARNING = true,
    SLOW_LEAD = 0.5,           -- fraccion del adelanto para enemigos LENTOS: quien camina cambia de direccion cada
    SLOW_SPEED = 40,           -- 0.2-0.8 s, asi que su horizonte util es mas corto. Rampa suave hasta el
    FAST_SPEED = 160,          -- adelanto completo a FAST_SPEED (tpwalk, vuelo y dashes sostienen su movimiento)
    HIT_RADIUS = 4,            -- alcance efectivo de tus golpes en studs (ajustalo a tu juego)
    LEARN_TIME = 1.2,          -- memoria del aprendizaje en segundos
    GAIN_SMOOTH = 0.15,        -- rapidez con la que la ganancia sigue a la mejor candidata
    GAIN_CANDIDATES = { 1, 0.85, 0.7, 0.5, 0.3, 0.15, 0 },  -- en orden de preferencia (empate -> la primera)

    -- Aceleracion: el adelanto sigue curvas (centripeta), frenadas y arcos de salto en vez de ir recto.
    -- Solo se usa si la velocidad cambia de forma SUAVE (un salto brusco de velocidad, como el de un
    -- tpwalk al pulsar, no es aceleracion constante y haria que te pasaras).
    ACCEL_MODEL = true,
    ACC_WINDOW = 0.06,         -- cada tramo de velocidad; la aceleracion sale de comparar los dos ultimos
    ACC_MAX_DELTA = 0.5,       -- cambio de velocidad por tramo / velocidad: mas que esto = brusco, se ignora
    ACC_VERT_DELTA = 20,       -- idem en vertical: siempre se acepta hasta este cambio (studs/s) por tramo
                               -- (la gravedad de un salto son ~12 por tramo; un despegue son 50)
    ACC_MIN_SPEED = 60,        -- la curvatura horizontal solo se corrige por encima de esta velocidad: a menos,
                               -- su efecto (pocos studs) es menor que el ruido; la vertical (gravedad) siempre
    ACC_WINDOW_REPORTED = 0.03, -- ventana de la aceleracion derivada de la velocidad fisica (mas larga = mas promediada)
    ACC_PERSIST_REPORTED = 0.04, -- idem cuando sale de la velocidad fisica exacta (sin ruido de posicion)
    ACC_PERSIST = 0.12,        -- la aceleracion debe repetirse igual durante este tiempo: un giro puntual dura
                               -- 2-3 frames y NO es aceleracion; una orbita, un salto o una frenada si
    ACC_SMOOTH = 0.3,          -- suavizado (0..1) de la aceleracion estimada
    ACC_CANDIDATES = { 1, 0.5, 0 },  -- cuanta correccion por aceleracion aplicar; tambien se APRENDE por enemigo:
                               -- 1 en orbitas/arcos (aceleracion constante), menos en vuelo con inercia (decae)

    RAY_MIN_LEAD = 3,          -- adelantos menores que esto (studs) no gastan raycast contra paredes/suelo
    MAX_UPDATE_HZ = 150,       -- tope de actualizaciones por segundo (pantallas de 240 Hz no ganan nada mas)

    LEAD_WALL_MARGIN = 1.5,    -- el adelanto no atraviesa paredes/suelo (deja este margen)
    DOUBLE_UPDATE = true,      -- re-aplicar el tp tras la fisica (Heartbeat), justo antes de replicar

    -- Freno anti bang-mutuo: si el rival tambien te hace bang, "detras de el" cambia de lado en cada
    -- ciclo y la oscilacion crece sin limite. Con varios giros bruscos seguidos, mantienes posicion.
    FLIP_GUARD = true,
    FLIP_SNAP_DOT = -0.5,      -- giro brusco = su mirada rota mas de 120 grados en un frame
    FLIP_MAX_SPEED = 30,       -- solo cuenta giros si el objetivo NO tiene velocidad sostenida: en un bang mutuo rebota
                               -- sin ir a ningun sitio; un volador (IY) que martillea W/S si la tiene y no debe disparar el freno
    FLIP_WINDOW = 1.0,
    FLIP_LIMIT = 4,            -- giros bruscos dentro de la ventana para activar el freno
    FLIP_HOLD_TIME = 1.0,      -- cuanto tiempo mantienes posicion
    FLIP_RELEASE_GRACE = 0.4,  -- al empezar, se ignora lo que llegue del objetivo (va retrasado por la red)
    FLIP_RELEASE_DIST = 14,    -- pasada la gracia, si el objetivo se desplaza mas que esto, se suelta

    BEHIND_DISTANCE = 2.8,
    HEIGHT_OFFSET = 0,

    FALL_TRIGGER_HEIGHT = 20,
    FALL_LAND_HEIGHT = 4,
    FALL_HEAD_STICK_TIME = 0.22,
    FALL_STICK_VELOCITY = -20,
    FALL_RELEASE_VELOCITY = -140,
    FALL_HITBOX_VERTICAL_REACH = 3,
    FALL_GROUND_SAFETY_MARGIN = 0.75,
    FALL_HEAD_HEIGHT_ADJUSTMENT = -3.5,
}

local function env()
    if _env then return _env end
    if type(getgenv) == "function" then
        local ok, e = pcall(getgenv)
        if ok and type(e) == "table" then
            _env = e
            return _env
        end
    end
    _env = _G
    return _env
end

-- Ultra Instinct: mientras su modo esquive esta activo, Passive Bang no trabaja
-- (moverte detras del objetivo en pleno esquive sacaria tu cuerpo real del cielo y te expondria)
local function ultraDodgeActive()
    local ok, active = pcall(function()
        local api = rawget(env(), "AFO_UI_API")
        return type(api) == "table" and type(api.IsDefenseActive) == "function" and api.IsDefenseActive() == true
    end)
    return ok and active == true
end

local function isSafeVector(v)
    return v.X == v.X and v.Y == v.Y and v.Z == v.Z
        and math.abs(v.X) < 1e5 and math.abs(v.Y) < 1e5 and math.abs(v.Z) < 1e5
end

local function resetDrop()
    _dropTargetRoot = nil
    _dropStickUntil = 0
    _dropCompletedFor = nil
    _dropCompletedAt = 0
end

local function resetLearner()
    _gain = 1
    _accGain = 1
    for k = 1, #PB.GAIN_CANDIDATES do
        _gScore[k] = 0.5
    end
    for k = 1, #PB.ACC_CANDIDATES do
        _aScore[k] = 0.5
    end
    _qHead, _qCount = 1, 0
    _learnAt = 0
end

local function resetTracker()
    resetLearner()
    _trackRoot = nil
    table.clear(_hT)
    table.clear(_hP)
    table.clear(_hV)
    _trackVel = Vector3.zero
    _trackAcc = Vector3.zero
    _accPrev = Vector3.zero
    _accFor = 0
    _steadyFor = 0
    _runFor = 0
    _agree = 0
end

local function resetFlipGuard()
    _prevFlatLook = nil
    table.clear(_flips)
    _holdUntil = 0
    _holdPending = false
    _holdGraceUntil = 0
    _holdAnchor = nil
end

local function resetTarget()
    resetFlipGuard()
    _lastLead = 0
    _targetHRP = nil
    _targetPlayer = nil
    _lockedMode = false
    _rescore = PB.RESCORE_INTERVAL
    resetDrop()
    resetTracker()
end

local function updateCharacter()
    _holding = false
    _latched = false
    resetTarget()
end

local function getLiveRoot(player)
    if not player or player == _lplr then return nil end
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum or hum.Health <= 0 then return nil end
    return root, hum
end

local function scoreCandidate(player, myRoot, mouseX, mouseY)
    local root = getLiveRoot(player)
    if not root or not isSafeVector(root.Position) then return nil end

    local distance = (root.Position - myRoot.Position).Magnitude
    local isCurrent = root == _targetHRP
    -- El objetivo ya enganchado se mantiene aunque tu propio adelanto te ponga lejos de su
    -- posicion visible (corriendo a miles de studs/s vas cientos de studs por delante)
    local limit = isCurrent and (PB.MAX_ENGAGED_DIST + _lastLead) or PB.MAX_3D_DIST
    if distance > limit then return nil end

    local proximity = PB.W_PROXIMITY * (1 - math.clamp(distance / PB.MAX_3D_DIST, 0, 1))
    local mouseScore = 0
    local screenPos, onScreen = _camera:WorldToViewportPoint(root.Position)
    if onScreen then
        local screenDistance = Vector2.new(mouseX - screenPos.X, mouseY - screenPos.Y).Magnitude
        if screenDistance <= PB.MAX_SCREEN_DIST_MOUSE then
            mouseScore = PB.W_MOUSE * (1 - screenDistance / PB.MAX_SCREEN_DIST_MOUSE)
        end
    end

    return proximity + mouseScore + (isCurrent and PB.W_CONTINUITY or 0), root, player
end

local function selectPassiveTarget(myRoot)
    _mouse = _mouse or _lplr:GetMouse()
    _camera = workspace.CurrentCamera or _camera
    local bestScore, bestRoot, bestPlayer = -math.huge, nil, nil

    for _, candidate in ipairs(Players:GetPlayers()) do
        local score, root, player = scoreCandidate(candidate, myRoot, _mouse.X, _mouse.Y)
        if score and score > bestScore then
            bestScore, bestRoot, bestPlayer = score, root, player
        end
    end
    return bestRoot, bestPlayer
end

local function resolveTargetValue(val)
    if not val then return nil, nil end

    if typeof(val) == "Instance" then
        if val:IsA("Player") then
            return val, (getLiveRoot(val))
        elseif val:IsA("Model") then
            local plr = Players:GetPlayerFromCharacter(val)
            return plr, (getLiveRoot(plr))
        elseif val:IsA("BasePart") then
            local model = val:FindFirstAncestorOfClass("Model")
            local plr = model and Players:GetPlayerFromCharacter(model)
            return plr, (getLiveRoot(plr))
        end
    elseif type(val) == "string" then
        local name = (val:gsub("^@", "")):lower()
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Name:lower() == name or p.DisplayName:lower() == name then
                return p, (getLiveRoot(p))
            end
        end
    elseif type(val) == "table" then
        local nested = val.player or val.targetPlayer or val.character or val.targetCharacter
            or val.root or val.targetRoot or val.target
        return resolveTargetValue(nested)
    end

    return nil, nil
end

local function readLock()
    local char = _lplr and _lplr.Character
    if char then
        local activeVal = char:FindFirstChild("AFO_LockActive")
        local targetVal = char:FindFirstChild("AFO_LockedTarget")
        if activeVal and targetVal then
            return activeVal.Value == true, targetVal.Value
        end
    end

    local api = rawget(env(), "AFO_LOCK_API")
    if type(api) == "table" and type(api.GetStatus) == "function" then
        local ok, status = pcall(api.GetStatus)
        if ok and type(status) == "table" then
            local target = status.target or status.targetPlayer or status.targetCharacter or status.targetName
            if type(api.GetTarget) == "function" then
                local ok2, target2 = pcall(api.GetTarget)
                if ok2 and target2 then target = target2 end
            end
            return status.lockActive == true, target
        end
    end

    return false, nil
end

local function getPing()
    local now = os.clock()
    if now - _pingAt >= 0.25 then
        _pingAt = now
        local ok, ping = pcall(_lplr.GetNetworkPing, _lplr)
        if ok and type(ping) == "number" and ping == ping and ping >= 0 then
            if _pingValue > 0 then
                _pingValue = _pingValue + (ping - _pingValue) * math.clamp(PB.PING_SMOOTH, 0, 1)
            else
                _pingValue = ping
            end
        end
    end
    return _pingValue
end

-- Velocidad media sobre una ventana de tiempo. Devuelve la velocidad y el indice de la
-- muestra mas antigua usada (para calcular la coherencia del recorrido).
local function windowVelocity(window)
    local n = #_hT
    if n < 2 then return Vector3.zero, 1 end
    local j = n - 1
    while j > 1 and _hT[n] - _hT[j] < window do j = j - 1 end
    local span = _hT[n] - _hT[j]
    if span <= 1e-4 then return Vector3.zero, j end
    return (_hP[n] - _hP[j]) / span, j
end

-- Una lectura de CFrame + una de velocidad por pasada; el resto del codigo usa estas copias
local function cacheTarget(root)
    local cf = root.CFrame
    _cPos, _cLook = cf.Position, cf.LookVector
    _cVel = root.AssemblyLinearVelocity
end

-- Velocidad media entre las edades [ageNear, ageFar] (segundos atras) del historial
local function velocityBetween(ageNear, ageFar)
    local n = #_hT
    local now = _hT[n]
    local iNear, iFar = n, n
    while iNear > 1 and now - _hT[iNear] < ageNear do iNear = iNear - 1 end
    iFar = iNear
    while iFar > 1 and now - _hT[iFar] < ageFar do iFar = iFar - 1 end
    local span = _hT[iNear] - _hT[iFar]
    if iFar == iNear or span <= 1e-4 then return nil end
    return (_hP[iNear] - _hP[iFar]) / span
end

-- Longitud del paso entre las muestras i-1 e i (escalar: sin crear Vector3)
local function stepLen(i)
    local a, b = _hP[i], _hP[i - 1]
    local dx, dy, dz = a.X - b.X, a.Y - b.Y, a.Z - b.Z
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Coherencia y reparto del recorrido de las muestras [from..n]:
--   coherencia = desplazamiento neto / recorrido total (1 = recta, ~0 = jitter / zigzag / fling)
--   reparto    = el paso mas grande / recorrido total (1 = un solo salto, ~1/pasos = movimiento continuo)
local function pathStats(from)
    local n = #_hT
    local path, biggest = 0, 0
    for i = from + 1, n do
        local step = stepLen(i)
        path = path + step
        if step > biggest then biggest = step end
    end
    if path <= 1e-3 then return 0, 1 end
    return (_hP[n] - _hP[from]).Magnitude / path, biggest / path
end

-- Muestrea la posicion del objetivo y estima su velocidad real. UNA vez por frame.
-- Funciona con dashes/tpwalk por CFrame, donde AssemblyLinearVelocity vale ~0 aunque el
-- jugador vaya rapidisimo. La DIRECCION sale de la ventana larga (estable) y la RAPIDEZ de la
-- corta (reacciona rapido): al frenar o invertir el movimiento el adelanto cae a 0 en
-- 2-3 frames en vez de apuntar al lado equivocado.
local function updateTracker(targetRoot)
    local now = os.clock()
    local pos = _cPos
    if _trackRoot ~= targetRoot then
        resetTracker()
        _trackRoot = targetRoot
    end

    local frameDt = 0
    local n = #_hT
    if n > 0 then
        frameDt = now - _hT[n]
        if frameDt <= 1e-3 then return end

        local step = (pos - _hP[n]).Magnitude
        local blink = frameDt > PB.VEL_STALE_TIME or step > PB.TELEPORT_SPEED * frameDt
        if not blink and step > PB.BLINK_MIN_STEP and n >= 4 then
            -- un paso mucho mayor que el ritmo reciente es un salto discreto (tp corto, hop de otro
            -- bang...), no velocidad: leerlo como velocidad realimenta al pasarte del salto
            local recent = 0
            for i = 2, n do
                recent = recent + stepLen(i)
            end
            blink = step > (recent / (n - 1)) * PB.BLINK_RATIO
        end

        if blink then
            -- blink / respawn / hitch largo / salto discreto: descarta el historial
            table.clear(_hT)
            table.clear(_hP)
            table.clear(_hV)
            _trackVel = Vector3.zero
            _trackAcc = Vector3.zero
            _accPrev = Vector3.zero
            _accFor = 0
            _steadyFor = 0
            _runFor = 0
            _qHead, _qCount = 1, 0
            frameDt = 0
        end
    end

    table.insert(_hT, now)
    table.insert(_hP, pos)
    table.insert(_hV, isSafeVector(_cVel) and _cVel or Vector3.zero)
    while #_hT > 2 and now - _hT[2] >= PB.VEL_WINDOW_LONG do
        table.remove(_hT, 1)
        table.remove(_hP, 1)
        table.remove(_hV, 1)
    end

    -- Historial corto (recien adquirido o tras un salto) con pasos grandes: sin base para saber si es
    -- velocidad o un salto discreto, asi que no se acepta como movimiento hasta confirmarlo con
    -- varias muestras. Los pasos pequenos (caminar, dashes normales) se aceptan al instante.
    if #_hT < 4 then
        for i = 2, #_hT do
            if stepLen(i) > PB.BLINK_MIN_STEP then
                _trackVel = Vector3.zero
                _trackAcc = Vector3.zero
                _accPrev = Vector3.zero
                _accFor = 0
                _steadyFor = 0
                _runFor = 0
                return
            end
        end
    end

    local vLong, firstL = windowVelocity(PB.VEL_WINDOW_LONG)
    local vShort, firstS = windowVelocity(PB.VEL_WINDOW_SHORT)
    local speedLong = vLong.Magnitude
    local speedShort = vShort.Magnitude
    local last = #_hT
    local cohLong, shareLong = pathStats(firstL)
    local cohShort, shareShort = pathStats(firstS)
    local continuous = shareLong <= PB.MAX_STEP_SHARE

    -- Recorrido RECTO en la ventana corta: la velocidad corta ya es fiable en cualquier direccion,
    -- asi que tras un giro se responde en ~3 frames sin esperar a que la ventana larga lo confirme.
    local straight = last - firstS + 1 >= PB.SHORT_SAMPLES
        and speedShort >= PB.MIN_LEAD_SPEED
        and cohShort >= PB.SHORT_COHERENCE
        and shareShort <= PB.MAX_STEP_SHARE

    local vel = vShort
    local along = 0
    if speedLong > 1e-3 then
        local dir = vLong / speedLong
        along = vShort:Dot(dir)
        if not straight then
            -- direccion estable de la ventana larga, rapidez de la corta (frena/invierte -> 0)
            vel = dir * math.clamp(along, 0, speedLong * PB.VEL_ACCEL_RATIO)
        end
    end
    _trackVel = vel

    -- "Sostenido": rapido y en linea recta durante un rato (ventana corta si es recta, si no la larga)
    local steadySpeed = straight and speedShort or speedLong
    local steadyCoh = straight and 1 or (continuous and cohLong or 0)
    if steadySpeed >= PB.STEADY_MIN_SPEED and steadyCoh >= PB.STEADY_COHERENCE then
        _steadyFor = _steadyFor + frameDt
    else
        _steadyFor = 0
    end

    -- Aceleracion: velocidad del tramo reciente vs la del tramo anterior (mismo ancho W)
    if PB.ACCEL_MODEL then
        local W = PB.ACC_WINDOW
        local vNew, vOld, span
        if _agree >= PB.REPORT_TRUST then
            -- El motor reporta bien la velocidad de este objetivo: aceleracion directa de la reportada,
            -- exacta y sin el retraso de las ventanas de posicion (vuelo por fuerzas, giros de camara)
            local n = #_hT
            local i = n
            local WR = PB.ACC_WINDOW_REPORTED
            while i > 1 and _hT[n] - _hT[i] < WR do i = i - 1 end
            if i < n then
                vNew, vOld, span = _hV[n], _hV[i], _hT[n] - _hT[i]
            end
        else
            vNew = velocityBetween(0, W)
            vOld = velocityBetween(W, 2 * W)
            span = W
        end
        local fromReported = _agree >= PB.REPORT_TRUST
        local acc = Vector3.zero
        if vNew and vOld and span and span > 1e-4 and continuous then
            local delta = vNew - vOld
            -- horizontal y vertical se validan por separado
            local hNew = Vector3.new(vNew.X, 0, vNew.Z)
            local hOld = Vector3.new(vOld.X, 0, vOld.Z)
            local dh = Vector3.new(delta.X, 0, delta.Z)
            local okH = dh.Magnitude <= PB.ACC_MAX_DELTA * math.max(hNew.Magnitude, hOld.Magnitude, 1)
            local okV = math.abs(delta.Y) <= math.max(PB.ACC_MAX_DELTA * math.max(math.abs(vNew.Y), math.abs(vOld.Y)), PB.ACC_VERT_DELTA)
            acc = Vector3.new(okH and delta.X / span or 0, okV and delta.Y / span or 0, okH and delta.Z / span or 0)
        end
        -- persistencia: misma direccion y magnitud parecida que la medicion anterior
        local am, pm = acc.Magnitude, _accPrev.Magnitude
        if am > 1 and pm > 1 and acc:Dot(_accPrev) >= 0.8 * am * pm and am <= 1.7 * pm and am >= 0.6 * pm then
            _accFor = _accFor + frameDt
        else
            _accFor = 0
        end
        _accFromReported = fromReported
        _accPrev = acc
        _trackAcc = _trackAcc:Lerp(acc, 1 - math.clamp(PB.ACC_SMOOTH, 0, 0.95))
    end

    -- Confianza en la velocidad reportada: sube rapido si coincide, baja despacio si no
    -- (un cambio de direccion real descoordina medida y reporte durante 2-3 frames)
    local reported = _cVel
    if isSafeVector(reported) and speedLong >= PB.REPORT_MIN_SPEED then
        local rs = reported.Magnitude
        local agrees = rs >= speedLong * PB.REPORT_RATIO_MIN and rs <= speedLong * PB.REPORT_RATIO_MAX
            and reported:Dot(vLong) >= 0.8 * rs * speedLong
        _agree = _agree + ((agrees and 1 or 0) - _agree) * (agrees and 0.25 or 0.06)
    end

    -- Tiempo moviendose de forma consistente (se reinicia al frenar, invertir o con jitter)
    if straight or (continuous and speedLong >= PB.MIN_LEAD_SPEED and along >= 0.5 * speedLong and cohLong >= 0.6) then
        _runFor = _runFor + frameDt
    else
        _runFor = 0
    end
end

local function isSteady(targetRoot)
    return _trackRoot == targetRoot and _steadyFor >= PB.STEADY_TIME
end

-- Topes altos de adelanto/velocidad: movimiento sostenido, O velocidad reportada ya validada contra
-- la posicion (no hace falta esperar tras cada cambio de tecla: la fisica ya dice la verdad)
local function allowsFast(targetRoot)
    return _trackRoot == targetRoot and (_steadyFor >= PB.STEADY_TIME or _agree >= PB.REPORT_TRUST)
end

-- Velocidad que usamos del objetivo. Si el motor ha demostrado reportarla bien, se usa tal cual
-- (reaccion instantanea al frenar o girar). Si no, la medida por posicion, atenuada hasta que el
-- movimiento lleve un rato siendo consistente.
local function getTargetVelocity(targetRoot)
    local tracked = _trackRoot == targetRoot
    local steady = isSteady(targetRoot)
    local velocity = tracked and _trackVel or Vector3.zero

    local reported = _cVel
    if tracked and _agree >= PB.REPORT_TRUST and isSafeVector(reported) then
        velocity = reported
    elseif tracked and not steady then
        velocity = velocity * (_runFor / (_runFor + PB.TRUST_TIME))
    end

    -- zona muerta suave: el ruido y las animaciones en idle no generan adelanto
    local speed = velocity.Magnitude
    local k = math.clamp((speed - PB.MIN_LEAD_SPEED) / (PB.FULL_LEAD_SPEED - PB.MIN_LEAD_SPEED), 0, 1)
    if k <= 0 then return Vector3.zero end
    velocity = velocity * (k * k * (3 - 2 * k))

    local cap = allowsFast(targetRoot) and PB.MAX_STEADY_SPEED or PB.MAX_SANE_SPEED
    if velocity.Magnitude > cap then
        velocity = velocity.Unit * cap
    end
    return velocity
end

-- Velocidad horizontal que copiamos a nuestro cuerpo. Solo con movimiento SOSTENIDO del objetivo
-- (es donde aporta: la fisica te arrastra a su ritmo entre un tp y el siguiente). Fuera de eso
-- devuelve nil y se conserva tu velocidad propia: copiar velocidades inestables se realimenta
-- cuando el rival hace lo mismo (cada uno lee la velocidad del otro y se amplifican).
-- Sin boost: el "superarlo" va solo en la posicion.
local function matchedFlatVelocity(targetRoot)
    if not isSteady(targetRoot) then return nil end
    local v = getTargetVelocity(targetRoot)
    local flat = Vector3.new(v.X, 0, v.Z)
    if flat.Magnitude > PB.MAX_MATCH_SPEED then
        flat = flat.Unit * PB.MAX_MATCH_SPEED
    end
    return flat
end

-- Aplica la velocidad copiada (calculada una vez por frame en step) conservando la vertical indicada
local function applyMatchedVelocity(myRoot, y)
    local fv = _matchedFv
    if fv and y then
        myRoot.AssemblyLinearVelocity = Vector3.new(fv.X, y, fv.Z) -- sin leer la velocidad propia
        return
    end
    local own = myRoot.AssemblyLinearVelocity
    if fv then
        myRoot.AssemblyLinearVelocity = Vector3.new(fv.X, own.Y, fv.Z)
    else
        myRoot.AssemblyLinearVelocity = Vector3.new(own.X, y or own.Y, own.Z)
    end
end

-- Recorta el adelanto si hay pared/suelo/techo en medio, para no meterte en la geometria.
-- Un unico RaycastParams reutilizado; sin raycast si el adelanto es pequeno.
local function clampLeadToWalls(origin, lead, targetRoot)
    local length = lead.Magnitude
    if length < PB.RAY_MIN_LEAD then return lead end

    local myChar = _lplr and _lplr.Character
    if not _rayParams then
        _rayParams = RaycastParams.new()
        _rayParams.FilterType = Enum.RaycastFilterType.Exclude
        _rayParams.RespectCanCollide = true
    end
    if _rayTargetRoot ~= targetRoot then
        _rayTargetRoot, _rayTargetChar = targetRoot, targetRoot.Parent
        _rayMyChar = false -- fuerza a rehacer el filtro
    end
    if _rayMyChar ~= myChar then
        _rayMyChar = myChar
        local ignored = { _rayTargetChar }
        if myChar then ignored[2] = myChar end
        _rayParams.FilterDescendantsInstances = ignored
    end

    local hit = workspace:Raycast(origin, lead, _rayParams)
    if not hit then return lead end
    return lead * (math.clamp(hit.Distance - PB.LEAD_WALL_MARGIN, 0, length) / length)
end

-- Una vez por frame: evalua las predicciones maduras y registra la de este frame.
-- Aprende dos ganancias: la del adelanto completo (_gain) y la de la correccion por aceleracion
-- (_accGain), cada una eligiendo la candidata que mas veces habria caido dentro de HIT_RADIUS.
local function learnLead(now, pos, leadV, corr, horizon)
    local frameDt = (_learnAt > 0) and (now - _learnAt) or 0
    _learnAt = now
    local cands = PB.GAIN_CANDIDATES
    local acands = PB.ACC_CANDIDATES
    local invR2 = 1 / (PB.HIT_RADIUS * PB.HIT_RADIUS)
    local alpha = math.min(frameDt / PB.LEARN_TIME, 0.25)

    while _qCount > 0 and _qM[_qHead] <= now do
        -- aritmetica escalar: sin crear Vector3 en el bucle de candidatas
        local p0, v0, c0 = _qP[_qHead], _qL[_qHead], _qC[_qHead]
        local dx, dy, dz = pos.X - p0.X, pos.Y - p0.Y, pos.Z - p0.Z
        local fx, fy, fz = v0.X + c0.X * _accGain, v0.Y + c0.Y * _accGain, v0.Z + c0.Z * _accGain
        for k = 1, #cands do
            local g = cands[k]
            local ex, ey, ez = dx - fx * g, dy - fy * g, dz - fz * g
            _gScore[k] = _gScore[k] + (1 / (1 + (ex * ex + ey * ey + ez * ez) * invR2) - _gScore[k]) * alpha
        end
        if c0.X * c0.X + c0.Y * c0.Y + c0.Z * c0.Z > 1 then -- sin correccion no hay nada que aprender sobre ella
            for k = 1, #acands do
                local a = acands[k]
                local ex = dx - (v0.X + c0.X * a) * _gain
                local ey = dy - (v0.Y + c0.Y * a) * _gain
                local ez = dz - (v0.Z + c0.Z * a) * _gain
                _aScore[k] = _aScore[k] + (1 / (1 + (ex * ex + ey * ey + ez * ez) * invR2) - _aScore[k]) * alpha
            end
        end
        _qHead = _qHead % Q_CAP + 1
        _qCount = _qCount - 1
    end

    local best, bestScore = 1, _gScore[1]
    for k = 2, #cands do
        if _gScore[k] > bestScore + 0.02 then best, bestScore = k, _gScore[k] end
    end
    _gain = _gain + (cands[best] - _gain) * PB.GAIN_SMOOTH

    local abest, abestScore = 1, _aScore[1]
    for k = 2, #acands do
        if _aScore[k] > abestScore + 0.02 then abest, abestScore = k, _aScore[k] end
    end
    _accGain = _accGain + (acands[abest] - _accGain) * PB.GAIN_SMOOTH

    -- un objetivo quieto no genera predicciones que evaluar (todas las candidatas empatarian)
    local idle = leadV.X * leadV.X + leadV.Y * leadV.Y + leadV.Z * leadV.Z < 0.0625
    if not idle and _qCount < Q_CAP then
        local i = (_qHead + _qCount - 1) % Q_CAP + 1
        _qM[i], _qP[i], _qL[i], _qC[i] = now + horizon, pos, leadV, corr
        _qCount = _qCount + 1
    end
end

-- Desplazamiento esperado en t segundos con velocidad v y aceleracion a.
--  Horizontal: avance en su direccion (si frena, se detiene en vez de dar marcha atras) + curvatura
--  centripeta. Vertical aparte: la gravedad no frena el avance horizontal de un salto.
local function displacementWithAccel(v, a, t)
    local vh = Vector3.new(v.X, 0, v.Z)
    local ah = Vector3.new(a.X, 0, a.Z)
    local horizontal = Vector3.zero
    local speed = vh.Magnitude
    if speed < PB.ACC_MIN_SPEED then ah = Vector3.zero end
    if speed > 1e-3 then
        local dir = vh / speed
        local apar = ah:Dot(dir)
        local aperp = ah - dir * apar
        local tp = t
        if apar < 0 then tp = math.min(t, speed / -apar) end
        horizontal = dir * (speed * tp + 0.5 * apar * tp * tp) + aperp * (0.5 * t * t)
    end

    local tv = t
    local ay = a.Y
    -- caida libre (|ay| ~ gravedad): sigue pasando por el apice. Si no, frenar = detenerse.
    local gravity = workspace.Gravity
    if v.Y * ay < 0 and math.abs(ay + gravity) > 0.25 * gravity then
        tv = math.min(t, math.abs(v.Y / ay))
    end
    return horizontal + Vector3.new(0, v.Y * tv + 0.5 * ay * tv * tv, 0)
end

local function getPredictedPosition(targetRoot)
    local velocity = getTargetVelocity(targetRoot)
    local steady = allowsFast(targetRoot)

    -- objetivo quieto (zona muerta): sin adelanto, nada que calcular
    if velocity.X == 0 and velocity.Y == 0 and velocity.Z == 0 then
        _lastLeadV, _lastCorr = Vector3.zero, Vector3.zero
        _lastHorizon = PB.LEAD_EXTRA_TIME
        return _cPos
    end

    -- El objetivo en el servidor va por delante de lo que ves: ping + interpolacion.
    local t = math.clamp(getPing(), PB.PREDICT_MIN_TIME, PB.PREDICT_MAX_TIME) + PB.LEAD_EXTRA_TIME
    _lastHorizon = t
    local leadV = velocity * t
    do
        local k = math.clamp((velocity.Magnitude - PB.SLOW_SPEED) / (PB.FAST_SPEED - PB.SLOW_SPEED), 0, 1)
        leadV = leadV * (PB.SLOW_LEAD + (1 - PB.SLOW_LEAD) * (k * k * (3 - 2 * k)))
    end
    local corr = Vector3.zero
    if PB.ACCEL_MODEL and _trackRoot == targetRoot and _accFor >= (_accFromReported and PB.ACC_PERSIST_REPORTED or PB.ACC_PERSIST) and _trackAcc.Magnitude > 1 then
        local withAcc = displacementWithAccel(velocity, _trackAcc, t)
        -- la correccion nunca supera la mitad del avance a velocidad constante (protege del ruido):
        -- por separado en horizontal y en vertical (+4 studs de holgura para el arco de un salto)
        local raw = withAcc - leadV
        local ch = Vector3.new(raw.X, 0, raw.Z)
        local capH = 0.5 * Vector3.new(leadV.X, 0, leadV.Z).Magnitude
        if ch.Magnitude > capH then ch = ch.Unit * capH end
        local capV = 0.5 * math.abs(leadV.Y) + 4
        corr = ch + Vector3.new(0, math.clamp(raw.Y, -capV, capV), 0)
    end
    _lastLeadV, _lastCorr = leadV, corr
    local lead = leadV + corr * _accGain

    -- "Superarlo por poquito": extra proporcional pero con tope absoluto en studs
    local len = lead.Magnitude
    if len > 1e-3 then
        lead = lead * ((len + math.min(len * PB.CATCHUP_BOOST, PB.CATCHUP_MAX_EXTRA)) / len)
    end

    local flat = Vector3.new(lead.X, 0, lead.Z)
    local flatCap = steady and PB.PREDICT_MAX_DIST_STEADY or PB.PREDICT_MAX_DIST
    if flat.Magnitude > flatCap then
        flat = flat.Unit * flatCap
    end

    local dy
    if steady then
        dy = math.clamp(lead.Y, -PB.PREDICT_MAX_VERT_STEADY, PB.PREDICT_MAX_VERT_STEADY)
    else
        dy = math.clamp(lead.Y, -PB.PREDICT_MAX_FALL, PB.PREDICT_MAX_RISE)
    end

    local leadVec = Vector3.new(flat.X, dy, flat.Z)
    if PB.GAIN_LEARNING then leadVec = leadVec * _gain end

    return _cPos + clampLeadToWalls(_cPos, leadVec, targetRoot)
end

local function faceTarget(myRoot, targetPosition)
    if not isSafeVector(targetPosition) then return end
    local flatTarget = Vector3.new(targetPosition.X, myRoot.Position.Y, targetPosition.Z)
    if (flatTarget - myRoot.Position).Magnitude > 0.05 then
        myRoot.CFrame = CFrame.lookAt(myRoot.Position, flatTarget)
    end
end

local function aimCamera(targetPosition)
    _camera = workspace.CurrentCamera or _camera
    if not _camera or not isSafeVector(targetPosition) then return end
    local origin = _camera.CFrame.Position
    if (targetPosition - origin).Magnitude > 0.05 then
        _camera.CFrame = _camera.CFrame:Lerp(
            CFrame.lookAt(origin, targetPosition),
            math.clamp(PB.CAMERA_SMOOTH, 0, 1)
        )
    end
end

-- Coloca detras del objetivo Y de cara a el en UNA sola escritura de CFrame (antes eran dos).
local function followAndFace(myRoot, predicted)
    if os.clock() < _holdUntil then
        faceTarget(myRoot, predicted) -- retencion anti bang-mutuo: no teletransporta, sigue mirandolo
        return
    end

    local flatLook = Vector3.new(_cLook.X, 0, _cLook.Z)
    flatLook = flatLook.Magnitude > 0.01 and flatLook.Unit or Vector3.zAxis

    local pos = Vector3.new(
        predicted.X - flatLook.X * PB.BEHIND_DISTANCE,
        predicted.Y + PB.HEIGHT_OFFSET,
        predicted.Z - flatLook.Z * PB.BEHIND_DISTANCE
    )
    local flatTarget = Vector3.new(predicted.X, pos.Y, predicted.Z)
    if (flatTarget - pos).Magnitude > 0.05 then
        myRoot.CFrame = CFrame.lookAt(pos, flatTarget)
    else
        myRoot.CFrame = CFrame.new(pos)
    end

    -- Copia direccion y fuerza de movimiento del objetivo (si es sostenido): entre un tp y el
    -- siguiente la fisica te sigue arrastrando a su ritmo en vez de quedarte clavado.
    applyMatchedVelocity(myRoot, 0)

    -- Retencion pendiente: te colocas junto al objetivo por ultima vez y te quedas ahi
    if _holdPending then
        _holdPending = false
        -- duracion con variacion aleatoria: si el rival usa lo mismo, evita que ambos suelten a la vez
        _holdUntil = os.clock() + PB.FLIP_HOLD_TIME * (0.75 + math.random() * 0.5)
        _holdGraceUntil = os.clock() + PB.FLIP_RELEASE_GRACE
        _holdAnchor = nil
    end
end

local function getGroundBelow(position, ignored)
    if not isSafeVector(position) then return nil end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = ignored
    params.RespectCanCollide = true
    return workspace:Raycast(position + Vector3.new(0, 3, 0), Vector3.new(0, -10000, 0), params)
end

local function doFallingTeleport(myRoot, myHumanoid, targetRoot, predicted)
    local now = os.clock()
    local heightDiff = myRoot.Position.Y - targetRoot.Position.Y

    if _dropCompletedFor == targetRoot then
        local landed = now - _dropCompletedAt > 0.3 and math.abs(myRoot.AssemblyLinearVelocity.Y) < 8
        if heightDiff <= PB.FALL_LAND_HEIGHT or landed then
            _dropCompletedFor = nil
            return false
        end
        myRoot.CFrame = CFrame.new(predicted.X, myRoot.Position.Y, predicted.Z)
        applyMatchedVelocity(myRoot)
        return true
    end

    if _dropTargetRoot ~= targetRoot then
        if heightDiff < PB.FALL_TRIGGER_HEIGHT then return false end
        _dropTargetRoot = targetRoot
        _dropStickUntil = now + PB.FALL_HEAD_STICK_TIME
    end

    if not targetRoot.Parent then
        resetDrop()
        return false
    end

    if now < _dropStickUntil then
        local head = targetRoot.Parent:FindFirstChild("Head")
        local headPosition = head and head.Position or (targetRoot.Position + Vector3.new(0, targetRoot.Size.Y, 0))
        local footHeight = myHumanoid.HipHeight + (myRoot.Size.Y / 2) + 0.15
        local height = footHeight + PB.FALL_HEAD_HEIGHT_ADJUSTMENT

        local ground = getGroundBelow(headPosition, { myRoot.Parent, targetRoot.Parent })
        local entryY = math.max(
            headPosition.Y + height,
            targetRoot.Position.Y + PB.FALL_HITBOX_VERTICAL_REACH
        )
        if ground then
            entryY = math.max(
                entryY,
                ground.Position.Y + PB.FALL_HITBOX_VERTICAL_REACH + PB.FALL_GROUND_SAFETY_MARGIN
            )
        end

        myRoot.CFrame = CFrame.new(predicted.X, entryY, predicted.Z)
        applyMatchedVelocity(myRoot, PB.FALL_STICK_VELOCITY)
        return true
    end

    myRoot.CFrame = CFrame.new(predicted.X, myRoot.Position.Y, predicted.Z)
    applyMatchedVelocity(myRoot, PB.FALL_RELEASE_VELOCITY)
    _dropCompletedFor = targetRoot
    _dropCompletedAt = now
    _dropTargetRoot = nil
    return true
end

local function toKeyCode(key)
    if typeof(key) == "EnumItem" and key.EnumType == Enum.KeyCode then
        return key
    end
    if type(key) == "string" then
        local name = key:match("([%w_]+)$")
        if name then
            local ok, kc = pcall(function() return Enum.KeyCode[name] end)
            if ok and kc then return kc end
        end
    end
    if type(key) == "number" then
        for _, kc in ipairs(Enum.KeyCode:GetEnumItems()) do
            if kc.Value == key then return kc end
        end
    end
    return nil
end

-- Una vez por frame. Cuenta los giros bruscos de la mirada del objetivo; con FLIP_LIMIT dentro de
-- FLIP_WINDOW activa la retencion de posicion (followBehind no teletransporta; sigues mirandolo).
local function updateFlipGuard(myRoot, targetRoot)
    if not PB.FLIP_GUARD then return end
    local now = os.clock()

    local flat = Vector3.new(_cLook.X, 0, _cLook.Z)
    if flat.Magnitude > 0.01 then
        flat = flat.Unit
        if _prevFlatLook and flat:Dot(_prevFlatLook) < PB.FLIP_SNAP_DOT and _trackVel.Magnitude < PB.FLIP_MAX_SPEED then
            table.insert(_flips, now)
        end
        _prevFlatLook = flat
    end

    while #_flips > 0 and now - _flips[1] > PB.FLIP_WINDOW do
        table.remove(_flips, 1)
    end
    if #_flips >= PB.FLIP_LIMIT and now >= _holdUntil then
        _holdPending = true
        table.clear(_flips)
    end

    if now < _holdUntil and now >= _holdGraceUntil then
        -- se suelta si el objetivo se va de verdad (no si solo oscila alrededor de ti)
        if not _holdAnchor then
            _holdAnchor = _cPos
        elseif (_cPos - _holdAnchor).Magnitude > PB.FLIP_RELEASE_DIST then
            _holdUntil = 0
            _holdAnchor = nil
        end
    end
end

local function step()
    if _latched then return end
    if ultraDodgeActive() then
        -- Pausa: se conserva el objetivo para retomar al terminar el esquive,
        -- pero se corta cualquier caida en curso para no reanudarla a destiempo
        resetDrop()
        return
    end

    local myChar = _lplr.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local myHumanoid = myChar and myChar:FindFirstChildOfClass("Humanoid")
    if not myRoot or not myHumanoid or not isSafeVector(myRoot.Position) then return end

    local engagedRoot = _targetPlayer and getLiveRoot(_targetPlayer)
    if _targetPlayer and not engagedRoot then
        _latched = true
        resetTarget()
        return
    end
    if engagedRoot then _targetHRP = engagedRoot end

    local lockActive, lockTarget = readLock()
    local locked = false

    if lockActive and lockTarget then
        local plr, root = resolveTargetValue(lockTarget)
        if not (plr and root) then return end
        if _targetHRP ~= root then resetDrop() end
        _targetPlayer, _targetHRP = plr, root
        _rescore = PB.RESCORE_INTERVAL
        locked = true
    else
        _rescore = _rescore + 1
        if _rescore >= PB.RESCORE_INTERVAL or not _targetHRP then
            _rescore = 0
            local newRoot, newPlayer = selectPassiveTarget(myRoot)
            if newRoot then
                if _targetHRP ~= newRoot then resetDrop() end
                _targetHRP, _targetPlayer = newRoot, newPlayer
            else
                resetTarget()
            end
        end
    end

    _lockedMode = locked

    if not _targetHRP then return end

    _cachedMyRoot = myRoot
    cacheTarget(_targetHRP)
    updateTracker(_targetHRP)
    updateFlipGuard(myRoot, _targetHRP)
    local predicted = getPredictedPosition(_targetHRP)
    if not isSafeVector(predicted) then return end
    _stepLead = predicted - _cPos
    _lastLead = _stepLead.Magnitude
    _matchedFv = matchedFlatVelocity(_targetHRP)
    if PB.GAIN_LEARNING then
        learnLead(os.clock(), _cPos, _lastLeadV, _lastCorr, _lastHorizon)
    end

    local fly = env()._AFO_FLY_MODULE
    if fly and type(fly.Bypass) == "function" then
        pcall(fly.Bypass, 0.1, "passivebang")
    end

    if doFallingTeleport(myRoot, myHumanoid, _targetHRP, predicted) then
        faceTarget(myRoot, predicted)
    else
        followAndFace(myRoot, predicted)
    end

    if not locked then
        aimCamera(predicted)
    end

    if not locked and _leftDown and _rightDown then
        resetTarget()
        _leftDown, _rightDown = false, false
    end
end

-- Segunda pasada por frame (Heartbeat = despues de la fisica, justo antes de replicar).
-- Re-aplica el tp con los datos mas frescos para que lo que le llega al servidor sea
-- tu posicion de tp y no "tp + un paso de fisica/Humanoid". No toca la secuencia de caida.
local function refresh()
    if _latched or not _targetHRP or not _targetPlayer or not _cachedMyRoot then return end
    if _dropTargetRoot or _dropCompletedFor then return end
    if ultraDodgeActive() then return end

    -- step() ya valido el objetivo y calculo el adelanto en este mismo frame: aqui solo se lee la
    -- posicion mas fresca del objetivo (una lectura) y se vuelve a aplicar el tp
    local cf = _targetHRP.CFrame
    _cPos, _cLook = cf.Position, cf.LookVector
    local predicted = _cPos + _stepLead
    if not isSafeVector(predicted) then return end

    followAndFace(_cachedMyRoot, predicted)
end

-- Calibracion en directo del retraso de interpolacion (LEAD_EXTRA_TIME) --------------------
-- Sube el valor si te quedas DETRAS de un objetivo que corre en linea recta; bajalo si te pasas
-- POR DELANTE. Teclas por defecto: [ baja, ] sube (Shift = paso fino).
local _calDown = Enum.KeyCode.LeftBracket
local _calUp = Enum.KeyCode.RightBracket
local _calCallback

local function setLeadExtra(value)
    PB.LEAD_EXTRA_TIME = math.clamp(tonumber(value) or PB.LEAD_EXTRA_TIME, 0, 0.5)
    if _calCallback then
        pcall(_calCallback, PB.LEAD_EXTRA_TIME)
    else
        print(string.format("[Passive Bang] LEAD_EXTRA_TIME = %.3f s", PB.LEAD_EXTRA_TIME))
    end
    return PB.LEAD_EXTRA_TIME
end

function M.Start(lplr, keyCode)
    if typeof(lplr) ~= "Instance" or not lplr:IsA("Player") then
        lplr = Players.LocalPlayer
    end

    while not lplr do
        task.wait()
        lplr = Players.LocalPlayer
    end

    _lplr = lplr
    _mouse = nil

    if #_conns > 0 then M.Stop() end

    local kc = toKeyCode(keyCode)
    if kc then _bangKey = kc end

    table.insert(_conns, _lplr.CharacterAdded:Connect(updateCharacter))
    updateCharacter()

    table.insert(_conns, UserInputService.InputBegan:Connect(function(input, gpe)
        if gpe or _capturing then return end

        local calDir = (_calUp and input.KeyCode == _calUp and 1) or (_calDown and input.KeyCode == _calDown and -1) or 0
        if calDir ~= 0 then
            local fine = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
            setLeadExtra(PB.LEAD_EXTRA_TIME + calDir * (fine and PB.CAL_STEP_FINE or PB.CAL_STEP))
            return
        end

        if input.UserInputType == Enum.UserInputType.MouseButton1 then _leftDown = true end
        if input.UserInputType == Enum.UserInputType.MouseButton2 then _rightDown = true end

        if input.KeyCode == _bangKey then
            _holding = true
            _latched = false
            resetTarget()
        end
    end))

    table.insert(_conns, UserInputService.InputEnded:Connect(function(input)
        if input.KeyCode == _bangKey then
            _holding = false
            _latched = false
            resetTarget()
        end
        if input.UserInputType == Enum.UserInputType.MouseButton1 then _leftDown = false end
        if input.UserInputType == Enum.UserInputType.MouseButton2 then _rightDown = false end
    end))

    table.insert(_conns, RunService.RenderStepped:Connect(function()
        if not _holding then return end
        local now = os.clock()
        if now - _lastStepAt < 1 / PB.MAX_UPDATE_HZ then return end
        _lastStepAt = now
        pcall(step)
    end))

    if PB.DOUBLE_UPDATE then
        table.insert(_conns, RunService.Heartbeat:Connect(function()
            if not _holding then return end
            local now = os.clock()
            if now - _lastRefreshAt < 1 / PB.MAX_UPDATE_HZ then return end
            _lastRefreshAt = now
            pcall(refresh)
        end))
    end
end

function M.Stop()
    for _, connection in ipairs(_conns) do pcall(function() connection:Disconnect() end) end
    table.clear(_conns)
    if _captureConn then
        pcall(function() _captureConn:Disconnect() end)
        _captureConn = nil
    end
    _capturing = false
    _holding = false
    _latched = false
    _leftDown, _rightDown = false, false
    resetTarget()
end

function M.SetLockModule(module)
    if type(module) == "table" then
        rawset(env(), "AFO_LOCK_API", module)
    end
end

function M.SetKeybind(key)
    local kc = toKeyCode(key)
    if not kc then return false end
    _bangKey = kc
    _holding = false
    _latched = false
    resetTarget()
    return true
end

function M.GetKeybind()
    return _bangKey
end

function M.CaptureKeybind(callback)
    if _captureConn then
        pcall(function() _captureConn:Disconnect() end)
        _captureConn = nil
    end
    _capturing = true
    _holding = false
    resetTarget()

    _captureConn = UserInputService.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if _captureConn then
            _captureConn:Disconnect()
            _captureConn = nil
        end
        task.defer(function()
            _capturing = false
            if input.KeyCode ~= Enum.KeyCode.Escape then
                _bangKey = input.KeyCode
            end
            if type(callback) == "function" then
                pcall(callback, _bangKey)
            end
        end)
    end)
end

function M.SetLeadExtra(seconds)
    return setLeadExtra(seconds)
end

function M.GetLeadExtra()
    return PB.LEAD_EXTRA_TIME
end

-- callback(valorNuevo) para mostrar el valor en tu GUI en vez de imprimirlo
function M.OnCalibrate(callback)
    _calCallback = type(callback) == "function" and callback or nil
end

-- Cambia las teclas de calibracion; pasa nil, nil para desactivarlas
function M.SetCalibrationKeys(downKey, upKey)
    _calDown = downKey and toKeyCode(downKey) or nil
    _calUp = upKey and toKeyCode(upKey) or nil
end

function M.GetTeleportTarget()
    if not _holding or not _targetHRP or ultraDodgeActive() then return nil end
    return {
        player = _targetPlayer,
        hrp = _targetHRP,
        isLockedByModule = _lockedMode,
    }
end

return M
