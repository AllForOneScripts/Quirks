-- ═══════════════════════════════════════════════════════════════════════════
--  4D MODE  (API)                                   getgenv().AFO_4DMODE_API
--
--  Todo el sistema del modo 4D vive aqui, para que Omniblock y Ultra Instinct solo apliquen efectos:
--    * el CLON (creacion, saneado del stun/ragdoll, copia de animaciones y pose, movimiento, salto,
--      seguimiento del terreno, destruccion)
--    * la ELEVACION del cuerpo real al cielo (BodyPosition/BodyVelocity, anti-stun, seguridad de altura)
--    * la camara (sujeto de camara en el clon), ocultar/restaurar el cuerpo real
--    * el ATERRIZAJE al terminar (anti-rebote, sostén post-stun con la raiz erguida)
--    * la UNION con PosHotFixer (carga automatica + Is4DActive / IsDefenseActive para que lo lea)
--
--  USO
--    local api = getgenv().AFO_4DMODE_API
--    local session, joined = api.Enter("MiScript", {
--        CloneName = "...",                    -- opcional (por defecto el nombre de tu personaje)
--        SkyAltitude = 1500,                   -- opcional (por defecto Config.SkyAltitude)
--        BypassTag = "miscript",               -- opcional: avisa al modulo de vuelo (_AFO_FLY_MODULE)
--        Movement  = { Enabled = true, WalkSpeed = 202.5, JumpVelocity = 40,
--                      Gravity = 196.2 },      -- Gravity: numero o funcion (nil = workspace.Gravity)
--        Hooks = {                             -- todos opcionales; reciben (session, ...)
--            OnEnter    = function(s, joined) end,   -- clon listo: aqui van los efectos
--            OnStep     = function(s, dt) end,       -- cada frame, despues de mover el clon
--            BeforeMove = function(s, dt) return false end, -- true = no mover/pivotar el clon este frame
--            SkyTarget  = function(s, dt) return Vector3 end, -- XZ al que se mantiene el cuerpo en el cielo
--            OnExit     = function(s, info) end,     -- antes de destruir el clon: limpia tus efectos
--        },
--    })
--    api.Exit("MiScript", { Land = true })   -- Land=false: no baja el cuerpo (muerte, respawn...)
--
--  Varios scripts pueden compartir UNA sesion: Enter con la sesion ya activa te une a ella (joined = true);
--  la sesion termina cuando sale el ultimo.
--
--  Sesion (campos de solo lectura salvo Ground via api.SetGroundPosition):
--    Char, Humanoid, Root, Clone, CloneRoot, Ground (posicion virtual de la raiz sobre el suelo),
--    Air (sesion aerea), SkyY, JumpOffset, CameraSubject, StunAtEnter, LastCamCF, Owners
--
--  VUELO (Gravattack): si estas volando (AFO_GRAVATTACK_API.IsFloating) la sesion es "aerea": el clon nace en
--  el aire donde estabas (no se baja al suelo), se mueve en horizontal conservando la altura y, al terminar,
--  vuelves en el aire donde estaba el clon (sin snap al suelo). Se puede forzar con opts.Air = true/false.
--
--  Otros: IsFlying(), IsActive([owner]), GetSession, GetClone, GetCloneRoot, GetGroundPosition, SetGroundPosition,
--         GetSkyY, GetCameraSubject, GetGroundHeight(pos, char, foot), SyncNow, ForceExit, Destroy,
--         Is4DActive / IsDefenseActive (alias de IsActive), Stun.{IsStunned, IsHardStunned, BreakStun,
--         UprightRotation}, Config
--
--  Para no cargar PosHotFixer:  getgenv().POSHOTFIXER_NO_AUTOLOAD = true  antes de ejecutar.
-- ═══════════════════════════════════════════════════════════════════════════

local env = (type(getgenv) == "function" and getgenv()) or _G
local cloneref = cloneref or function(x) return x end

local Players          = cloneref(game:GetService("Players"))
local RunService       = cloneref(game:GetService("RunService"))
local UserInputService = cloneref(game:GetService("UserInputService"))
local lplr             = Players.LocalPlayer

-- Si el modulo se carga otra vez, se desmonta limpiamente la instancia anterior
do
    local prev = rawget(env, "AFO_4DMODE_API")
    if type(prev) == "table" and type(prev.Destroy) == "function" then pcall(prev.Destroy) end
end

local API = { Version = "1.0.0" }

local CFG = {
    SkyAltitude = 1500,
    HoldForce   = 9e8,
    HoldP       = 60000,
    HoldD       = 2500,

    HeadOffset    = 3,    -- altura del sujeto de camara sobre la raiz del clon
    GroundEpsilon = 0.03,

    GroundNormalMin     = 0.35,
    GroundScanUp        = 160,
    GroundScanDown      = 420,
    MaxAutoRecoveryRise = 24,

    -- Al volver con stun fisico real: la raiz se mantiene en su sitio y erguida (la camara NO se toca)
    PostStunMin         = 0.5,  -- (s) minimo que se sostiene (el juego tarda en reaplicar el stun)
    PostStunCalm        = 0.3,  -- (s) sin stun fisico para soltar
    PostStunMax         = 6,    -- (s) tope de seguridad
    PostStunReleaseDist = 25,   -- (studs) si el juego te mueve mas lejos, se suelta

    FlightApi = "AFO_GRAVATTACK_API", -- API de vuelo que se consulta (IsFloating)

    MotorCaptureInterval = 1,   -- (s) cada cuanto se guarda la definicion limpia de los joints

    PHF = {
        AutoLoad = true,
        Url = "https://raw.githubusercontent.com/AllForOneScripts/Quirks/main/PosHotFixer.lua",
        LocalPaths = { "AllForOne/PosHotFixer.lua", "PosHotFixer.lua" },
    },
}
API.Config = CFG

local S = nil              -- sesion activa
local hold = nil           -- sostén post-stun activo
local mainConn, charConn   -- conexiones permanentes
local STEP_NAME = "AFO4DMode_Step"
local stepBound, stepFallback = false, nil
local warned = {}

local function warnOnce(key, msg)
    if warned[key] then return end
    warned[key] = true
    warn("[4D Mode] " .. tostring(msg))
end

local function getHRP(char)
    return char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso"))
end

-- ═══════════════════════════════════════════════════════════════════════════
--  STUN / DERRIBO
--  IsStunned:     detecta stun amplio (PlatformStand, Sit, estados, HRP anclado, WalkSpeed 0, valores/atributos
--                 con nombre de stun). Puede dar falsos positivos al atacar: NO usar para actuar sobre el cuerpo.
--  IsHardStunned: solo stun FISICO real (ragdoll / tumbado / anclado).
--  BreakStun:     te quita ese estado. UprightRotation: si estas tumbado, te levanta de pie (solo el giro).
-- ═══════════════════════════════════════════════════════════════════════════
local Stun = {}
Stun.Words = { "stun", "ragdoll", "knock", "paraly", "freez", "dazed", "faint" }

function Stun.NameIsStun(name)
    name = string.lower(tostring(name))
    for _, w in ipairs(Stun.Words) do
        if string.find(name, w, 1, true) then return true end
    end
    return false
end

function Stun.ValueIsOn(v)
    if v == true then return true end
    return type(v) == "number" and v > 0
end

local function physicalStateIsStun(hum)
    local okS, st = pcall(function() return hum:GetState() end)
    return okS and (st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Ragdoll
        or st == Enum.HumanoidStateType.Physics or st == Enum.HumanoidStateType.PlatformStanding)
end

function Stun.IsStunned(char, hum, hrp)
    if not char or not hum or hum.Health <= 0 then return false end
    if hum.PlatformStand or hum.Sit then return true end
    if physicalStateIsStun(hum) then return true end
    if hrp and hrp.Anchored then return true end
    if hum.WalkSpeed <= 0.5 then return true end
    for _, holder in ipairs({ char, hum }) do
        for _, child in ipairs(holder:GetChildren()) do
            if Stun.NameIsStun(child.Name)
                and (child:IsA("BoolValue") or child:IsA("IntValue") or child:IsA("NumberValue"))
                and Stun.ValueIsOn(child.Value) then
                return true
            end
        end
        for name, value in pairs(holder:GetAttributes()) do
            if Stun.NameIsStun(name) and Stun.ValueIsOn(value) then return true end
        end
    end
    return false
end

function Stun.IsHardStunned(char, hum, hrp)
    if not char or not hum or hum.Health <= 0 then return false end
    if hum.PlatformStand or hum.Sit then return true end
    if physicalStateIsStun(hum) then return true end
    return hrp ~= nil and hrp.Anchored
end

function Stun.BreakStun(char, hum, hrp)
    if not hum or not hrp then return end
    pcall(function()
        hum.PlatformStand = false
        hum.Sit = false
        if hrp.Anchored then hrp.Anchored = false end
        hum:ChangeState(Enum.HumanoidStateType.GettingUp)
    end)
end

function Stun.UprightRotation(hrp)
    local cf = hrp.CFrame
    if cf.UpVector.Y >= 0.7 then return cf - cf.Position end -- ya estas de pie: se conserva tal cual
    local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
    if flat.Magnitude < 0.2 then -- tumbado mirando arriba/abajo: se usa hacia donde mira la camara
        local cam = workspace.CurrentCamera
        flat = cam and Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z) or Vector3.new(0, 0, -1)
    end
    if flat.Magnitude < 0.05 then flat = Vector3.new(0, 0, -1) end
    return CFrame.lookAt(Vector3.zero, flat.Unit)
end
API.Stun = Stun

-- ═══════════════════════════════════════════════════════════════════════════
--  CACHE DE JOINTS + SANEADO DEL CLON
--  Con stun el cuerpo real esta "ragdolleado" (Motor6D apagados o destruidos, constraints...). Clonarlo asi
--  deja las piezas sueltas. Mientras NO hay stun se guarda la definicion COMPLETA de cada joint (clase,
--  partes, C0, C1); la cache se FUSIONA (no se reemplaza), asi un joint destruido sigue guardado.
-- ═══════════════════════════════════════════════════════════════════════════
local motorCache, motorCacheChar = {}, nil

local function pathKey(root, inst)
    local names, node = {}, inst
    while node and node ~= root do
        table.insert(names, 1, node.Name)
        node = node.Parent
    end
    return table.concat(names, "/")
end

local function findByKey(root, key)
    local node = root
    if key == "" then return node end
    for _, name in ipairs(string.split(key, "/")) do
        node = node and node:FindFirstChild(name)
        if not node then return nil end
    end
    return node
end

local function captureMotors(char, hum, hrp)
    if not char or Stun.IsHardStunned(char, hum, hrp) then return end
    if motorCacheChar ~= char then motorCache, motorCacheChar = {}, char end
    for _, j in ipairs(char:GetDescendants()) do
        if (j:IsA("Motor6D") or j:IsA("Weld")) and j.Enabled
            and j.Part0 and j.Part1 and j.Part0:IsDescendantOf(char) and j.Part1:IsDescendantOf(char) then
            motorCache[pathKey(char, j)] = {
                Class = j.ClassName, Name = j.Name,
                ParentKey = j.Parent and pathKey(char, j.Parent) or "",
                P0 = pathKey(char, j.Part0), P1 = pathKey(char, j.Part1),
                C0 = j.C0, C1 = j.C1,
            }
        end
    end
end

-- Deja el clon limpio aunque el cuerpo este en pleno ragdoll: quita constraints, RECONSTRUYE los joints
-- (los recrea si el ragdoll los destruyo, los reactiva y repone partes/C0/C1) y coloca cada pieza en su
-- sitio con cinematica directa desde la raiz, sin esperar a que la fisica los junte.
local function sanitizeClone(char, clone)
    local cache = (motorCacheChar == char) and motorCache or {}
    for _, v in ipairs(clone:GetDescendants()) do
        if v:IsA("Constraint") then
            v:Destroy()
        elseif v:IsA("Humanoid") then
            v.PlatformStand = false; v.Sit = false
        elseif v:IsA("Motor6D") then
            v.Enabled = true; v.Transform = CFrame.new()
        elseif v:IsA("Weld") then
            v.Enabled = true
        end
    end

    local resolved = {}
    for _, def in pairs(cache) do
        local parent = findByKey(clone, def.ParentKey)
        local p0, p1 = findByKey(clone, def.P0), findByKey(clone, def.P1)
        if parent and p0 and p1 and p0:IsA("BasePart") and p1:IsA("BasePart") then
            local joint
            for _, c in ipairs(parent:GetChildren()) do
                if c.Name == def.Name and c.ClassName == def.Class then joint = c; break end
            end
            if not joint then
                joint = Instance.new(def.Class)
                joint.Name = def.Name
            end
            joint.Part0, joint.Part1 = p0, p1
            joint.C0, joint.C1 = def.C0, def.C1
            joint.Enabled = true
            if joint:IsA("Motor6D") then joint.Transform = CFrame.new() end
            joint.Parent = parent
            resolved[#resolved + 1] = { p0, p1, def.C0, def.C1 }
        end
    end

    local root = clone.PrimaryPart or clone:FindFirstChild("HumanoidRootPart")
    if root and #resolved > 0 then
        local placed = { [root] = true }
        local progress = true
        while progress do
            progress = false
            for _, r in ipairs(resolved) do
                if placed[r[1]] and not placed[r[2]] then
                    r[2].CFrame = r[1].CFrame * r[3] * r[4]:Inverse()
                    placed[r[2]] = true
                    progress = true
                elseif placed[r[2]] and not placed[r[1]] then
                    -- joints "al reves" (los AccessoryWeld llevan el accesorio en Part0)
                    r[1].CFrame = r[2].CFrame * r[4] * r[3]:Inverse()
                    placed[r[1]] = true
                    progress = true
                end
            end
        end
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
--  SUELO
-- ═══════════════════════════════════════════════════════════════════════════
local function footOffsetOf(char)
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = getHRP(char)
    if hum and hrp then return hum.HipHeight + hrp.Size.Y / 2 end
    return 3
end

local FEET = {
    LeftFoot = true, RightFoot = true, LeftLowerLeg = true, RightLowerLeg = true,
    ["Left Leg"] = true, ["Right Leg"] = true,
}

local function collectFeet(clone)
    local list = {}
    for _, part in ipairs(clone:GetDescendants()) do
        if part:IsA("BasePart") and FEET[part.Name] then list[#list + 1] = part end
    end
    return list
end

-- Distancia de la raiz a la planta de los pies (segun la pose actual del clon)
local function cloneFootOffsetOf(feet, root)
    if not feet or not root or #feet == 0 then return 3 end
    local lowestY = math.huge
    for _, part in ipairs(feet) do
        if part.Parent then
            local half = part.Size * 0.5
            for _, sx in ipairs({ -1, 1 }) do
                for _, sy in ipairs({ -1, 1 }) do
                    for _, sz in ipairs({ -1, 1 }) do
                        local corner = part.CFrame:PointToWorldSpace(Vector3.new(half.X * sx, half.Y * sy, half.Z * sz))
                        lowestY = math.min(lowestY, root.CFrame:PointToObjectSpace(corner).Y)
                    end
                end
            end
        end
    end
    return lowestY == math.huge and 3 or -lowestY
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
local gStamp, gChar, gClone, gSubject = 0, nil, nil, nil

-- RaycastParams reutilizado (se refresca como mucho cada 0.1 s o si cambia el personaje/clon)
local function getGroundParams(char)
    local now = os.clock()
    local clone, subject = S and S.Clone, S and S.CameraSubject
    if char ~= gChar or clone ~= gClone or subject ~= gSubject or now - gStamp > 0.1 then
        gChar, gClone, gSubject, gStamp = char, clone, subject, now
        local list = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p.Character then list[#list + 1] = p.Character end
        end
        if char then list[#list + 1] = char end
        if clone then list[#list + 1] = clone end
        if subject then list[#list + 1] = subject end
        local ghosts = workspace:FindFirstChild("AFO_DodgeGhosts")
        if ghosts then list[#list + 1] = ghosts end
        groundParams.FilterDescendantsInstances = list
    end
    return groundParams
end

local function getGroundHeight(pos, char, foot)
    foot = foot or (S and S.FootOffset) or footOffsetOf(char)
    local rp = getGroundParams(char)

    local nearHit = workspace:Raycast(Vector3.new(pos.X, pos.Y + 5, pos.Z), Vector3.new(0, -70, 0), rp)
    if nearHit and nearHit.Normal.Y >= CFG.GroundNormalMin then
        return nearHit.Position.Y + foot
    end

    if nearHit and nearHit.Instance:IsA("BasePart") then
        local part = nearHit.Instance
        local topY = part.Position.Y + part.Size.Y * 0.5 + 0.1
        local topHit = workspace:Raycast(Vector3.new(pos.X, topY, pos.Z),
            Vector3.new(0, -math.max(part.Size.Y + 1, 3), 0), rp)
        if topHit and topHit.Instance == part and topHit.Normal.Y >= CFG.GroundNormalMin then
            local recoveredY = topHit.Position.Y + foot
            if recoveredY - pos.Y <= CFG.MaxAutoRecoveryRise then return recoveredY end
        end
    end

    local origin = Vector3.new(pos.X, pos.Y + CFG.GroundScanUp, pos.Z)
    local direction = Vector3.new(0, -CFG.GroundScanDown, 0)
    for _ = 1, 8 do
        local hit = workspace:Raycast(origin, direction, rp)
        if not hit then break end
        if hit.Normal.Y >= CFG.GroundNormalMin then
            local recoveredY = hit.Position.Y + foot
            if recoveredY - pos.Y <= CFG.MaxAutoRecoveryRise then return recoveredY end
            break
        end
        local used = (hit.Position - origin).Magnitude + 0.05
        if used >= direction.Magnitude then break end
        origin = hit.Position + direction.Unit * 0.05
        direction = Vector3.new(0, -(direction.Magnitude - used), 0)
    end
    return nil
end

local function followGround(prev, desired, char, foot)
    local new = Vector3.new(desired.X, prev.Y, desired.Z)
    local y = getGroundHeight(new, char, foot)
    if y then new = Vector3.new(new.X, y, new.Z) end
    return new
end

-- ═══════════════════════════════════════════════════════════════════════════
--  COPIA DE ANIMACIONES Y POSE AL CLON
--  Las pistas del cuerpo real se reproducen en el clon en el MISMO instante (TimePosition), asi el clon
--  nace ya en el momento exacto de cualquier animacion en curso (esquive de Dodge Anims, Ghost...).
-- ═══════════════════════════════════════════════════════════════════════════
local function syncAnimations(s)
    local char, clone = s.Char, s.Clone
    local sourceHum = char and char:FindFirstChildOfClass("Humanoid")
    local cloneHum = clone and clone:FindFirstChildOfClass("Humanoid")
    if not sourceHum or not cloneHum then return end

    local sourceAnimator = sourceHum:FindFirstChildOfClass("Animator")
    local cloneAnimator = cloneHum:FindFirstChildOfClass("Animator")
    if not sourceAnimator then return end
    if not cloneAnimator then
        cloneAnimator = Instance.new("Animator")
        cloneAnimator.Parent = cloneHum
    end

    local tracks, seen = s.CloneTracks, {}
    for _, sourceTrack in ipairs(sourceAnimator:GetPlayingAnimationTracks()) do
        local animation = sourceTrack.Animation
        local id = animation and tostring(animation.AnimationId) or ""
        if id ~= "" and not string.find(id, "215384594") then
            seen[id] = true
            local cloneTrack = tracks[id]
            if not cloneTrack then
                local ok, track = pcall(function() return cloneAnimator:LoadAnimation(animation) end)
                if ok and track then
                    cloneTrack = track
                    tracks[id] = cloneTrack
                    cloneTrack.Priority = sourceTrack.Priority
                    cloneTrack:Play(0)
                end
            end
            if cloneTrack then
                -- Bucles (modo Ghost de Dodge Anims): el clon tambien repite, y si su copia se detuvo
                -- mientras la original sigue sonando, se vuelve a lanzar
                if cloneTrack.Looped ~= sourceTrack.Looped then cloneTrack.Looped = sourceTrack.Looped end
                if not cloneTrack.IsPlaying then cloneTrack:Play(0) end
                cloneTrack.Priority = sourceTrack.Priority
                cloneTrack:AdjustSpeed(sourceTrack.Speed)
                cloneTrack:AdjustWeight(sourceTrack.WeightCurrent, 0)
                if math.abs(cloneTrack.TimePosition - sourceTrack.TimePosition) > 0.08 then
                    cloneTrack.TimePosition = sourceTrack.TimePosition
                end
            end
        end
    end

    for id, track in pairs(tracks) do
        if not seen[id] then
            track:Stop(0.12)
            tracks[id] = nil
        end
    end
end

local function buildMotorPairs(char, clone)
    local list = {}
    for _, source in ipairs(char:GetDescendants()) do
        if source:IsA("Motor6D") then
            local target = findByKey(clone, pathKey(char, source))
            if target and target:IsA("Motor6D") then list[#list + 1] = { source, target } end
        end
    end
    return list
end

-- Los pares origen/clon se cachean y se reconstruyen como mucho cada 1 s
local function syncPose(s)
    local char, clone = s.Char, s.Clone
    if not char or not clone then return end
    local now = os.clock()
    if not s.MotorPairs or now - s.PairStamp > 1 then
        s.MotorPairs = buildMotorPairs(char, clone)
        s.PairStamp = now
    end
    for _, pair in ipairs(s.MotorPairs) do
        local source, target = pair[1], pair[2]
        if source.Parent and target.Parent then
            if not target.Enabled then target.Enabled = true end
            target.Transform = source.Enabled and source.Transform or CFrame.new()
        end
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
--  SOSTEN POST-STUN
--  Al volver con stun fisico real el juego reaplica el ragdoll: la raiz da vueltas (y la camara, que sigue a
--  la raiz del Humanoid, enloquece) y el cuerpo sale disparado. Mientras el stun fisico siga activo la raiz
--  se mantiene en el punto de aterrizaje y erguida. La camara NO se toca: ves tu cuerpo con stun normal.
-- ═══════════════════════════════════════════════════════════════════════════
local function stopHold()
    local h = hold
    if not h then return end
    hold = nil
    if h.conn then pcall(function() h.conn:Disconnect() end) end
end

local function startHold(char, hum, root, landCF)
    stopHold()
    local h = { cf = landCF, t = 0, calm = 0 }
    hold = h
    h.conn = RunService.Heartbeat:Connect(function(dt)
        if hold ~= h then return end
        if S or lplr.Character ~= char or not hum.Parent or hum.Health <= 0 or not root.Parent then
            stopHold(); return
        end
        h.t = h.t + dt
        local hard = Stun.IsHardStunned(char, hum, root)
        if hard then h.calm = 0 else h.calm = h.calm + dt end
        if (h.calm >= CFG.PostStunCalm and h.t >= CFG.PostStunMin) or h.t >= CFG.PostStunMax then
            stopHold(); return
        end
        if not hard then return end -- sin stun fisico no se toca nada
        if (root.Position - h.cf.Position).Magnitude > CFG.PostStunReleaseDist then
            stopHold(); return
        end
        root.CFrame = h.cf
        root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
    end)
end

local function antiBounceLand(hrp, hum, air)
    if not hrp or not hum then return end
    pcall(function()
        hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
    end)
    local bv = Instance.new("BodyVelocity")
    bv.Velocity = Vector3.new(0, 0, 0); bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    bv.Parent = hrp; hum.PlatformStand = true
    task.defer(function()
        pcall(function() bv:Destroy() end)
        if hum and hum.Parent then
            hum.PlatformStand = false
            hum:ChangeState(air and Enum.HumanoidStateType.Freefall or Enum.HumanoidStateType.Landed)
        end
    end)
end

-- ═══════════════════════════════════════════════════════════════════════════
--  HOOKS
-- ═══════════════════════════════════════════════════════════════════════════
local function callHook(s, name, ...)
    for owner, hooks in pairs(s.Hooks) do
        local f = type(hooks) == "table" and hooks[name]
        if type(f) == "function" then
            local ok, err = pcall(f, s, ...)
            if not ok then warnOnce(tostring(owner) .. name, tostring(owner) .. "." .. name .. ": " .. tostring(err)) end
        end
    end
end

-- ═══════════════════════════════════════════════════════════════════════════
--  PASO POR FRAME (antes de la camara)
-- ═══════════════════════════════════════════════════════════════════════════
local function moveClone(s, dt)
    local mv = s.Movement
    local cam = workspace.CurrentCamera
    if not cam then return end
    local typing = UserInputService:GetFocusedTextBox() ~= nil

    local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
    local fwd = Vector3.new(look.X, 0, look.Z)
    local rgt = Vector3.new(right.X, 0, right.Z)
    if fwd.Magnitude > 0 then fwd = fwd.Unit end
    if rgt.Magnitude > 0 then rgt = rgt.Unit end

    if mv.Enabled ~= false then
        local move = Vector3.new()
        if not typing then
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + fwd end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move - fwd end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + rgt end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move - rgt end
        end
        local prev = s.Ground
        local desired = prev
        if move.Magnitude > 0 then desired = prev + move.Unit * (mv.WalkSpeed or 202.5) * dt end
        if s.Air then
            s.Ground = Vector3.new(desired.X, prev.Y, desired.Z) -- vuelo: se conserva la altura
        else
            s.Ground = followGround(prev, desired, s.Char, s.FootOffset)
        end

        if not typing and UserInputService:IsKeyDown(Enum.KeyCode.Space) and s.JumpVel == 0 and s.JumpOffset == 0 then
            s.JumpVel = mv.JumpVelocity or 40
        end
        if s.JumpVel ~= 0 then
            local g = mv.Gravity
            if type(g) == "function" then local ok, v = pcall(g); g = ok and v or nil end
            g = (type(g) == "number" and g) or workspace.Gravity
            local nextOffset = s.JumpOffset + s.JumpVel * dt - 0.5 * g * dt * dt
            s.JumpVel = s.JumpVel - g * dt
            if nextOffset <= 0 then
                s.JumpOffset, s.JumpVel = 0, 0
            else
                s.JumpOffset = nextOffset
            end
        end
    end
end

local function updateCloneAndCamera(s)
    local clone, croot = s.Clone, s.CloneRoot
    local cam = workspace.CurrentCamera
    if clone and croot and croot.Parent then
        syncAnimations(s)
        syncPose(s)
        s.CloneFootOffset = cloneFootOffsetOf(s.Feet, croot)
        local yaw
        if cam then
            local look = cam.CFrame.LookVector
            local flat = Vector3.new(look.X, 0, look.Z)
            if flat.Magnitude > 0.01 then yaw = math.atan2(-flat.X, -flat.Z) end
        end
        if not yaw then yaw = select(2, croot.CFrame:ToEulerAnglesYXZ()) end
        local surfaceY = s.Ground.Y - s.FootOffset
        local pos = Vector3.new(s.Ground.X, surfaceY + s.CloneFootOffset + s.JumpOffset + CFG.GroundEpsilon, s.Ground.Z)
        clone:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yaw, 0))
    end
    if s.CameraSubject then
        s.CameraSubject.CFrame = CFrame.new(s.Ground.X, s.Ground.Y + s.JumpOffset + CFG.HeadOffset, s.Ground.Z)
    end
end

local function stepFrame(dt)
    local s = S
    if not s or s.Exiting then return end
    dt = math.min(dt or 0.016, 0.1)
    if lplr.Character ~= s.Char or not s.Root.Parent then return end

    local cam = workspace.CurrentCamera
    if cam then s.LastCamCF = cam.CFrame end

    local skip = false
    for owner, hooks in pairs(s.Hooks) do
        local f = type(hooks) == "table" and hooks.BeforeMove
        if type(f) == "function" then
            local ok, res = pcall(f, s, dt)
            if ok and res == true then skip = true end
        end
    end

    if not skip then
        moveClone(s, dt)
        updateCloneAndCamera(s)
    end

    local tx, tz = s.Ground.X, s.Ground.Z
    for owner, hooks in pairs(s.Hooks) do
        local f = type(hooks) == "table" and hooks.SkyTarget
        if type(f) == "function" then
            local ok, v = pcall(f, s, dt)
            if ok and typeof(v) == "Vector3" then tx, tz = v.X, v.Z end
        end
    end
    if s.SkyBP then s.SkyBP.Position = Vector3.new(tx, s.SkyY, tz) end

    -- la camara se mantiene en el clon
    if cam and s.CameraSubject and cam.CameraSubject ~= s.CameraSubject then cam.CameraSubject = s.CameraSubject end

    callHook(s, "OnStep", dt)
end

local function bindStep()
    if stepBound or stepFallback then return end
    local ok = pcall(function()
        RunService:BindToRenderStep(STEP_NAME, Enum.RenderPriority.Camera.Value - 1, stepFrame)
    end)
    if ok then stepBound = true else stepFallback = RunService.RenderStepped:Connect(stepFrame) end
end

local function unbindStep()
    if stepBound then pcall(function() RunService:UnbindFromRenderStep(STEP_NAME) end); stepBound = false end
    if stepFallback then stepFallback:Disconnect(); stepFallback = nil end
end

-- Heartbeat permanente: seguridad en el cielo y, fuera del 4D, guarda la definicion limpia de los joints
local lastCapture = 0
local function heartbeat()
    local s = S
    if s then
        if s.Exiting then return end
        local char, hum, root = s.Char, s.Humanoid, s.Root
        if lplr.Character ~= char or not hum.Parent or not root.Parent then return end
        -- el stun del juego no debe tumbarte ni soltarte mientras mantienes el 4D
        if hum.PlatformStand or hum.Sit or root.Anchored then
            s.StunSeen = true
            Stun.BreakStun(char, hum, root)
        end
        if math.abs(root.Position.Y - s.SkyY) > 0.5 then
            root.CFrame = CFrame.new(root.Position.X, s.SkyY, root.Position.Z) * (root.CFrame - root.CFrame.Position)
        end
        return
    end
    if hold then return end
    local now = os.clock()
    if now - lastCapture < CFG.MotorCaptureInterval then return end
    lastCapture = now
    local char = lplr.Character
    if char then captureMotors(char, char:FindFirstChildOfClass("Humanoid"), getHRP(char)) end
end

-- ═══════════════════════════════════════════════════════════════════════════
--  CLON
-- ═══════════════════════════════════════════════════════════════════════════
local function createClone(s, cloneName)
    local char = s.Char
    local prevArchivable = char.Archivable
    pcall(function() char.Archivable = true end)
    local ok, clone = pcall(function() return char:Clone() end)
    pcall(function() char.Archivable = prevArchivable end)
    if not ok or not clone then return false end

    clone.Name = cloneName or char.Name
    -- Dodge Anims: este clon ya copia tus animaciones, no hace falta reproducirlas otra vez en el
    pcall(function()
        clone:SetAttribute("AFO_SyncsAnimations", true)
        clone:SetAttribute("AFO_4DClone", true)
    end)
    for _, v in ipairs(clone:GetDescendants()) do
        if v:IsA("Script") or v:IsA("LocalScript") or v:IsA("ModuleScript") then v:Destroy() end
    end
    sanitizeClone(char, clone) -- quita el ragdoll/stun copiado y reconstruye los joints
    for _, v in ipairs(clone:GetDescendants()) do
        if v:IsA("BasePart") then
            v.Anchored = false
            v.CanCollide = false; v.CanTouch = false; v.CanQuery = false
            v.CastShadow = false
            v.Massless = true
        elseif v:IsA("Humanoid") then
            v.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            v.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
            v.AutoRotate = false
        end
    end

    local croot = clone:FindFirstChild("HumanoidRootPart") or clone:FindFirstChild("Torso")
    if not croot then clone:Destroy(); return false end
    croot.Anchored = true
    clone.PrimaryPart = croot
    clone.Parent = workspace

    s.Clone, s.CloneRoot = clone, croot
    s.Feet = collectFeet(clone)
    s.CloneFootOffset = cloneFootOffsetOf(s.Feet, croot)

    -- orientacion inicial: la del cuerpo en pie (si estabas tumbado por el stun, no la de la raiz tumbada)
    local _, ry = Stun.UprightRotation(s.Root):ToEulerAnglesYXZ()
    clone:PivotTo(CFrame.new(
        s.Ground.X,
        s.Ground.Y - s.FootOffset + s.CloneFootOffset + CFG.GroundEpsilon,
        s.Ground.Z
    ) * CFrame.Angles(0, ry, 0))
    return true
end

local function hideRealBody(s)
    for _, inst in ipairs(s.Char:GetDescendants()) do
        if inst:IsA("BasePart") or inst:IsA("Decal") then
            s.Hidden[inst] = inst.LocalTransparencyModifier
            inst.LocalTransparencyModifier = 1
        end
    end
end

local function restoreRealBody(s)
    for inst, value in pairs(s.Hidden) do
        if inst.Parent then pcall(function() inst.LocalTransparencyModifier = value end) end
    end
    s.Hidden = setmetatable({}, { __mode = "k" })
end

local function flyBypass(s, seconds, suffix)
    if not s.BypassTag then return end
    local fm = rawget(env, "_AFO_FLY_MODULE")
    if fm and fm.Bypass then pcall(fm.Bypass, seconds, s.BypassTag .. suffix) end
end

local function destroyForces(s)
    if s.SkyBV then s.SkyBV:Destroy(); s.SkyBV = nil end
    if s.SkyBP then s.SkyBP:Destroy(); s.SkyBP = nil end
end

-- ═══════════════════════════════════════════════════════════════════════════
--  ENTER / EXIT
-- ═══════════════════════════════════════════════════════════════════════════
function API.Enter(owner, opts)
    opts = opts or {}
    owner = tostring(owner or "unknown")

    if S then -- ya hay sesion: te unes a ella (el clon, la camara y la elevacion ya existen)
        if S.Exiting then return nil, "exiting" end
        S.Owners[owner] = true
        if opts.Hooks then S.Hooks[owner] = opts.Hooks end
        local hooks = S.Hooks[owner]
        if type(hooks) == "table" and type(hooks.OnEnter) == "function" then
            local ok, err = pcall(hooks.OnEnter, S, true)
            if not ok then warnOnce(owner .. "OnEnter", owner .. ".OnEnter: " .. tostring(err)) end
        end
        return S, true
    end

    local char = lplr and lplr.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = getHRP(char)
    if not char or not hum or not root or hum.Health <= 0 then return nil, "sin personaje" end

    stopHold() -- si venias de un sostén anterior, lo cancela

    local s = {
        Owners = { [owner] = true },
        Hooks = { [owner] = opts.Hooks or {} },
        Char = char, Humanoid = hum, Root = root,
        Movement = { Enabled = true, WalkSpeed = 202.5, JumpVelocity = 40, Gravity = nil },
        StunAtEnter = Stun.IsHardStunned(char, hum, root), -- antes de tocar nada
        StunSeen = false,
        FootOffset = footOffsetOf(char),
        JumpOffset = 0, JumpVel = 0, CloneFootOffset = 3,
        CloneTracks = {}, Hidden = setmetatable({}, { __mode = "k" }),
        BypassTag = opts.BypassTag,
        LastCamCF = nil,
    }
    if type(opts.Movement) == "table" then
        for k, v in pairs(opts.Movement) do s.Movement[k] = v end
    end

    local air = opts.Air
    if air == nil then air = API.IsFlying() end
    s.Air = air == true
    if s.Air then
        s.Ground = root.Position -- volando: el clon nace donde estas, en el aire
    else
        local groundY = getGroundHeight(root.Position, char, s.FootOffset)
        s.Ground = Vector3.new(root.Position.X, groundY or root.Position.Y, root.Position.Z)
    end
    s.SkyY = s.Ground.Y + (tonumber(opts.SkyAltitude) or CFG.SkyAltitude)
    S = s -- desde aqui el suelo ya ignora el clon y la camara

    if not createClone(s, opts.CloneName) then
        S = nil
        return nil, "no se pudo clonar"
    end
    pcall(syncAnimations, s) -- primer frame ya en el punto exacto de la animacion
    pcall(syncPose, s)

    local sub = Instance.new("Part")
    sub.Name = "4DCamSubject"; sub.Anchored = true
    sub.CanCollide = false; sub.CanTouch = false; sub.CanQuery = false
    sub.Transparency = 1; sub.Size = Vector3.new(1, 1, 1)
    sub.CFrame = CFrame.new(s.Ground + Vector3.new(0, CFG.HeadOffset, 0))
    sub.Parent = workspace
    s.CameraSubject = sub

    hideRealBody(s)
    flyBypass(s, 2.5, "_activate")

    -- Stun/derribo: se guarda la postura de pie ANTES de limpiar y se quita el estado de stun
    local skyRot = Stun.UprightRotation(root)
    Stun.BreakStun(char, hum, root)
    pcall(function()
        root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
    end)
    local skyX, skyZ = root.Position.X, root.Position.Z
    root.CFrame = CFrame.new(skyX, s.SkyY, skyZ) * skyRot

    local bp = Instance.new("BodyPosition")
    bp.Name = "4DSkyBP"
    bp.Position = Vector3.new(skyX, s.SkyY, skyZ)
    bp.MaxForce = Vector3.new(CFG.HoldForce, CFG.HoldForce, CFG.HoldForce)
    bp.P, bp.D = CFG.HoldP, CFG.HoldD
    bp.Parent = root
    s.SkyBP = bp

    local bv = Instance.new("BodyVelocity")
    bv.Name = "4DSkyBV"
    bv.MaxForce = Vector3.new(0, CFG.HoldForce, 0)
    bv.Velocity = Vector3.new(0, 0, 0)
    bv.Parent = root
    s.SkyBV = bv

    local cam = workspace.CurrentCamera
    if cam then cam.CameraSubject = sub end

    bindStep()
    callHook(s, "OnEnter", false)
    return s, false
end

local function teardown(s, opts)
    s.Exiting = true
    unbindStep()
    destroyForces(s)

    local char = s.Char
    local hum, root = s.Humanoid, s.Root
    local alive = lplr.Character == char and hum and hum.Parent and hum.Health > 0 and root and root.Parent
    local landed = false

    if alive and opts.Land ~= false then
        pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false) end)
        flyBypass(s, 0.5, "_deactivate")

        local croot = s.CloneRoot
        local landPos, landCF
        if croot and croot.Parent then
            landPos = croot.Position
            landCF = CFrame.new(landPos) * CFrame.Angles(0, select(2, croot.CFrame:ToEulerAnglesYXZ()), 0)
        else
            landPos = s.Ground
            landCF = CFrame.new(landPos)
            if s.LastCamCF then
                local look = s.LastCamCF.LookVector
                local flat = Vector3.new(look.X, 0, look.Z)
                if flat.Magnitude > 0.01 then
                    landCF = CFrame.new(landPos) * CFrame.Angles(0, math.atan2(-flat.X, -flat.Z), 0)
                end
            end
        end

        local snapY = (not s.Air) and getGroundHeight(landPos, char, s.FootOffset) or nil
        if snapY then landCF = CFrame.new(landPos.X, snapY, landPos.Z) * (landCF - landCF.Position) end

        root.CFrame = landCF
        antiBounceLand(root, hum, s.Air)
        if s.StunAtEnter then startHold(char, hum, root, landCF) end -- solo si habia stun fisico al activar
        task.defer(function()
            if hum and hum.Parent then hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true) end
        end)
        landed = true
    end

    restoreRealBody(s)
    if lplr.Character == char and hum and hum.Parent then
        local cam = workspace.CurrentCamera
        if cam then cam.CameraSubject = hum end
    end

    callHook(s, "OnExit", { Landed = landed, Reason = opts.Reason })

    if s.Clone then pcall(function() s.Clone:Destroy() end) end
    if s.CameraSubject then pcall(function() s.CameraSubject:Destroy() end) end
    S = nil
end

function API.Exit(owner, opts)
    local s = S
    owner = tostring(owner or "unknown")
    if not s or s.Exiting or not s.Owners[owner] then return false end
    opts = opts or {}
    s.Owners[owner] = nil
    if next(s.Owners) ~= nil then -- aun quedan otros en la sesion: solo sale este
        local hooks = s.Hooks[owner]
        s.Hooks[owner] = nil
        if type(hooks) == "table" and type(hooks.OnExit) == "function" then
            pcall(hooks.OnExit, s, { Landed = false, Reason = "left", Partial = true })
        end
        return true
    end
    s.Owners[owner] = nil
    teardown(s, opts)
    return true
end

-- Termina la sesion aunque queden dueños (muerte, respawn...)
function API.ForceExit(reason, land)
    local s = S
    if not s or s.Exiting then return false end
    s.Owners = {}
    teardown(s, { Land = land == true, Reason = reason or "force" })
    return true
end

-- ═══════════════════════════════════════════════════════════════════════════
--  CONSULTAS
-- ═══════════════════════════════════════════════════════════════════════════
function API.IsActive(owner)
    if not S or S.Exiting then return false end
    if owner ~= nil then return S.Owners[tostring(owner)] == true end
    return true
end
API.Is4DActive = function() return API.IsActive() end      -- lo lee PosHotFixer
API.IsDefenseActive = function() return API.IsActive() end -- idem

-- ¿Estas volando con Gravattack?
function API.IsFlying()
    local g = rawget(env, CFG.FlightApi)
    if type(g) == "table" and type(g.IsFloating) == "function" then
        local ok, v = pcall(g.IsFloating)
        return ok and v == true
    end
    return false
end

function API.GetSession() return S end
function API.GetClone() return S and S.Clone or nil end
function API.GetCloneRoot() return S and S.CloneRoot or nil end
function API.GetCameraSubject() return S and S.CameraSubject or nil end
function API.GetSkyY() return S and S.SkyY or nil end
function API.GetGroundPosition() return S and S.Ground or nil end
function API.SetGroundPosition(v) if S and typeof(v) == "Vector3" then S.Ground = v end end
function API.GetGroundHeight(pos, char, foot) return getGroundHeight(pos, char or (lplr and lplr.Character), foot) end
function API.SyncNow() if S and S.Clone then pcall(syncAnimations, S); pcall(syncPose, S) end end
function API.IsHolding() return hold ~= nil end

function API.GetOwners()
    local list = {}
    if S then for name in pairs(S.Owners) do list[#list + 1] = name end end
    return list
end

function API.Destroy()
    if S then API.ForceExit("destroy", false) end
    stopHold()
    unbindStep()
    if mainConn then mainConn:Disconnect(); mainConn = nil end
    if charConn then charConn:Disconnect(); charConn = nil end
    if rawget(env, "AFO_4DMODE_API") == API then env.AFO_4DMODE_API = nil end
end

-- ═══════════════════════════════════════════════════════════════════════════
--  ARRANQUE
-- ═══════════════════════════════════════════════════════════════════════════
mainConn = RunService.Heartbeat:Connect(heartbeat)
charConn = lplr.CharacterRemoving:Connect(function()
    if S then API.ForceExit("CharacterRemoving", false) end
    stopHold()
end)

-- ═══════════════════════════════════════════════════════════════════════════
--  POSHOTFIXER (corrector de posicion): se carga solo desde GitHub, una sola vez.
--  Te baja si el servidor te deja arriba a ~1500 studs. Lee Is4DActive / IsDefenseActive de las APIs de
--  Omniblock y Ultra Instinct (que delegan en esta) para no corregirte cuando estas arriba a proposito.
--  Si ya esta cargado (otro script lo trajo antes) no se vuelve a cargar.
-- ═══════════════════════════════════════════════════════════════════════════
if CFG.PHF.AutoLoad
    and rawget(env, "AFO_POSHOTFIXER_API") == nil
    and not rawget(env, "POSHOTFIXER_NO_AUTOLOAD")
    and not rawget(env, "AFO_POSHOTFIXER_LOADING") then
    env.AFO_POSHOTFIXER_LOADING = true -- evita que dos scripts lo descarguen a la vez
    task.spawn(function()
        local ok, err = pcall(function()
            local body
            local okGet, res = pcall(function() return game:HttpGet(CFG.PHF.Url, true) end)
            if okGet and type(res) == "string" and #res > 0 then body = res end
            if not body then
                local req = (type(request) == "function" and request)
                         or (type(http_request) == "function" and http_request)
                         or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
                if req then
                    local ok2, r = pcall(req, { Url = CFG.PHF.Url, Method = "GET" })
                    if ok2 and type(r) == "table" and type(r.Body) == "string" and #r.Body > 0 then body = r.Body end
                end
            end
            if not body and type(readfile) == "function" then -- respaldo local
                for _, path in ipairs(CFG.PHF.LocalPaths) do
                    local ok3, r = pcall(readfile, path)
                    if ok3 and type(r) == "string" and #r > 0 then body = r; break end
                end
            end
            if not body then error("no se pudo descargar " .. CFG.PHF.Url) end
            local loader = (type(loadstring) == "function" and loadstring) or load
            local fn, cerr = loader(body, "=PosHotFixer")
            if not fn then error(tostring(cerr)) end
            fn()
        end)
        env.AFO_POSHOTFIXER_LOADING = nil
        if not ok then warnOnce("phf", "PosHotFixer no se pudo cargar: " .. tostring(err)) end
    end)
end

env.AFO_4DMODE_API = API
return API
