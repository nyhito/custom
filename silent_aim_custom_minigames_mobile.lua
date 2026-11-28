-- Custom Minigames / M16 - v2 baseada no relatorio CM-M4-DIAG.
-- Execute no cliente. Comeca DESLIGADO; GUI por toque e botao [-] para minimizar.
-- Redireciona somente os raios da camera solicitados por PlayerGui.Client.
-- Recalcula o alvo no tiro; hitbox local opcional, restaurada ao desligar/fechar.
-- Reducao de recuo experimental: filtra pequenas rotacoes do Client apos disparar.
-- Nao modifica os argumentos dos remotes nem cria relatos de acerto.
-- Validacao local com mocks; funcionamento no jogo ainda depende de teste.

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local player = assert(Players.LocalPlayer, "Execute depois de entrar no jogo.")
local playerGui = player:WaitForChild("PlayerGui")
local environment = type(getgenv) == "function" and getgenv() or _G
local KEY = "__CM_M16_SILENT_AIM_V2"
local controller = rawget(environment, KEY)
if type(controller) ~= "table" then
    controller = {}
    rawset(environment, KEY, controller)
end
if controller.current and controller.current.stop then pcall(controller.current.stop) end
local previousVersion = rawget(environment, "__CM_M16_SILENT_AIM_V1")
if previousVersion and previousVersion.current and previousVersion.current.stop then pcall(previousVersion.current.stop) end
local diagnostic = rawget(environment, "__CM_M4_DIAGNOSTIC_V1")
if diagnostic and diagnostic.current and diagnostic.current.stop then pcall(diagnostic.current.stop) end
local previousAimGui = playerGui:FindFirstChild("AimbotToggleGui")
if previousAimGui then previousAimGui:Destroy() end

local state = {
    active=true, enabled=false, radius=180, teamCheck=false, prediction=false,
    head=false, minimized=false, redirects=0, errors=0, connections={},
    supportedGame=(game.GameId == 1617185934), eligible=false,
    hookReady=false, hookError=nil, targetPlayer=nil, targetPart=nil,
    hitboxEnabled=false, hitboxMultiplier=2, showHitbox=true, hitboxes={}, hitboxCount=0,
    recoilEnabled=true, recoilReady=false, recoilChanges=0, lastFire=-100,
    shots=0, resolutions=0, misses=0, lastReason="Aguardando ativacao.",
}
controller.current = state
controller.listener = state

local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(state.connections, connection)
    return connection
end
local function create(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties) do object[key] = value end
    object.Parent = parent
    return object
end
local gui = create("ScreenGui", {
    Name="CM_M16_SilentAim", ResetOnSpawn=false, DisplayOrder=80,
    ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
}, playerGui)

local ring = create("Frame", {
    AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.fromScale(0.5, 0.5),
    Size=UDim2.fromOffset(320, 320), BackgroundTransparency=1, BorderSizePixel=0,
    Visible=false, Active=false, ZIndex=1,
}, gui)
create("UICorner", { CornerRadius=UDim.new(1, 0) }, ring)
local ringStroke = create("UIStroke", {
    Color=Color3.fromRGB(97, 204, 242), Thickness=1, Transparency=0.2,
}, ring)
local dot = create("Frame", {
    AnchorPoint=Vector2.new(0.5, 0.5), Size=UDim2.fromOffset(7, 7),
    BackgroundColor3=Color3.fromRGB(255, 205, 92), BorderSizePixel=0,
    Visible=false, Active=false, ZIndex=2,
}, gui)
create("UICorner", { CornerRadius=UDim.new(1, 0) }, dot)

local panel = create("Frame", {
    AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, -10, 0, 10),
    Size=UDim2.fromOffset(248, 292), BackgroundColor3=Color3.fromRGB(23, 26, 36),
    BorderSizePixel=0, ZIndex=5,
}, gui)
create("UICorner", { CornerRadius=UDim.new(0, 10) }, panel)
create("UIStroke", { Color=Color3.fromRGB(65, 77, 97), Thickness=1 }, panel)
local function textLabel(text, y, height)
    return create("TextLabel", {
        Position=UDim2.fromOffset(12, y), Size=UDim2.new(1, -24, 0, height),
        BackgroundTransparency=1, Text=text, TextSize=12, TextWrapped=true,
        TextXAlignment=Enum.TextXAlignment.Left, Font=Enum.Font.Gotham,
        TextColor3=Color3.fromRGB(215, 226, 238), ZIndex=6,
    }, panel)
end
local title = textLabel("Custom Minigames | v2", 6, 27)
title.Size = UDim2.new(1, -78, 0, 27)
title.TextSize = 13
title.Font = Enum.Font.GothamBold
local function button(text, parent, position, size)
    local result = create("TextButton", {
        Position=position, Size=size, BackgroundColor3=Color3.fromRGB(48, 64, 84),
        Text=text, TextSize=12, TextWrapped=true, Font=Enum.Font.GothamBold,
        TextColor3=Color3.fromRGB(245, 248, 252), BorderSizePixel=0, ZIndex=6,
    }, parent)
    create("UICorner", { CornerRadius=UDim.new(0, 6) }, result)
    return result
end
local minimizeButton = button("-", panel, UDim2.new(1, -66, 0, 6), UDim2.fromOffset(25, 27))
local closeButton = button("X", panel, UDim2.new(1, -35, 0, 6), UDim2.fromOffset(25, 27))
local toggleButton = button("SILENT AIM: DESLIGADO", panel, UDim2.fromOffset(10, 40), UDim2.new(1, -20, 0, 36))
local extra = create("ScrollingFrame", {
    Position=UDim2.fromOffset(0, 80), Size=UDim2.new(1, 0, 1, -88),
    BackgroundTransparency=1, BorderSizePixel=0, ZIndex=6,
    ScrollBarThickness=4, CanvasSize=UDim2.fromOffset(0, 410),
}, panel)
local status = create("TextLabel", {
    Position=UDim2.fromOffset(12, 0), Size=UDim2.new(1, -24, 0, 38), BackgroundTransparency=1,
    Text="Desligado. Equipe a M16.", TextSize=12, TextWrapped=true,
    TextXAlignment=Enum.TextXAlignment.Left, Font=Enum.Font.Gotham,
    TextColor3=Color3.fromRGB(210, 223, 238), ZIndex=6,
}, extra)
local radiusDown = button("-", extra, UDim2.fromOffset(10, 44), UDim2.fromOffset(34, 30))
local radiusUp = button("+", extra, UDim2.new(1, -44, 0, 44), UDim2.fromOffset(34, 30))
local radiusLabel = create("TextLabel", {
    Position=UDim2.fromOffset(50, 44), Size=UDim2.new(1, -100, 0, 30), BackgroundTransparency=1,
    Text="FOV: 160 px", TextSize=12, Font=Enum.Font.Gotham,
    TextColor3=Color3.fromRGB(235, 239, 248), ZIndex=6,
}, extra)
local teamButton = button("Ignorar aliados: NAO", extra, UDim2.fromOffset(10, 82), UDim2.new(1, -20, 0, 28))
local predictionButton = button("Antecipar movimento: NAO", extra, UDim2.fromOffset(10, 116), UDim2.new(1, -20, 0, 28))
local partButton = button("Alvo: TORSO", extra, UDim2.fromOffset(10, 150), UDim2.new(1, -20, 0, 28))
local recoilButton = button("Reduzir recuo: SIM (teste)", extra, UDim2.fromOffset(10, 184), UDim2.new(1, -20, 0, 28))
local hitboxButton = button("Hitbox local: DESLIGADA", extra, UDim2.fromOffset(10, 218), UDim2.new(1, -20, 0, 28))
local hitboxDown = button("-", extra, UDim2.fromOffset(10, 252), UDim2.fromOffset(34, 30))
local hitboxUp = button("+", extra, UDim2.new(1, -44, 0, 252), UDim2.fromOffset(34, 30))
local hitboxLabel = create("TextLabel", {
    Position=UDim2.fromOffset(50, 252), Size=UDim2.new(1, -100, 0, 30), BackgroundTransparency=1,
    Text="Hitbox: 2.0x", TextSize=12, Font=Enum.Font.Gotham,
    TextColor3=Color3.fromRGB(235, 239, 248), ZIndex=6,
}, extra)
local showHitboxButton = button("Mostrar hitbox: SIM", extra, UDim2.fromOffset(10, 286), UDim2.new(1, -20, 0, 28))
local counter = create("TextLabel", {
    Position=UDim2.fromOffset(12, 320), Size=UDim2.new(1, -24, 0, 40), BackgroundTransparency=1,
    Text="Raios alterados: 0", TextSize=11, TextWrapped=true, TextXAlignment=Enum.TextXAlignment.Left,
    Font=Enum.Font.Gotham, TextColor3=Color3.fromRGB(158, 180, 200), ZIndex=6,
}, extra)
local copyButton = button("COPIAR STATUS", extra, UDim2.fromOffset(10, 368), UDim2.new(1, -20, 0, 28))
local function resizePanel()
    local camera = Workspace.CurrentCamera
    local height = camera and camera.ViewportSize.Y or 420
    panel.Size = UDim2.fromOffset(248, state.minimized and 84 or math.min(474, math.max(230, height - 24)))
end

local function clearTarget()
    state.targetPlayer, state.targetPart, state.targetHumanoid, state.aimPosition = nil, nil, nil, nil
    state.eligible = false
    dot.Visible = false
end
local function refreshControls()
    toggleButton.Text = state.enabled and "SILENT AIM: LIGADO" or "SILENT AIM: DESLIGADO"
    toggleButton.BackgroundColor3 = state.enabled and Color3.fromRGB(26, 131, 95) or Color3.fromRGB(111, 57, 71)
    teamButton.Text = state.teamCheck and "Ignorar aliados: SIM" or "Ignorar aliados: NAO"
    predictionButton.Text = state.prediction and "Antecipar movimento: SIM" or "Antecipar movimento: NAO"
    partButton.Text = state.head and "Alvo: CABECA" or "Alvo: TORSO"
    recoilButton.Text = state.recoilReady and (state.recoilEnabled and "Reduzir recuo: SIM (teste)" or "Reduzir recuo: NAO") or "Recuo: captura indisponivel"
    hitboxButton.Text = state.hitboxEnabled and "Hitbox local: LIGADA" or "Hitbox local: DESLIGADA"
    hitboxLabel.Text = string.format("Hitbox: %.1fx", state.hitboxMultiplier)
    showHitboxButton.Text = state.showHitbox and "Mostrar hitbox: SIM" or "Mostrar hitbox: NAO"
    radiusLabel.Text = "FOV: " .. state.radius .. " px"
    ring.Size = UDim2.fromOffset(state.radius * 2, state.radius * 2)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = true
local function enemyData(other)
    if other == player then return nil end
    if state.teamCheck and not player.Neutral and not other.Neutral
        and player.Team ~= nil and other.Team == player.Team then return nil end
    local character = other.Character
    if not character or not character:IsDescendantOf(Workspace) then return nil end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 or character:FindFirstChildOfClass("ForceField") then return nil end
    return character, humanoid
end
local function restoreHitbox(part, entry)
    for property, value in pairs(entry.original) do
        pcall(function()
            if part[property] == entry.applied[property] then part[property] = value end
        end)
    end
    if entry.box then entry.box:Destroy() end
    state.hitboxes[part] = nil
end
local function restoreAllHitboxes()
    local pending = {}
    for part, entry in pairs(state.hitboxes) do table.insert(pending, {part, entry}) end
    for _, item in ipairs(pending) do restoreHitbox(item[1], item[2]) end
    state.hitboxCount = 0
end
local function weapon()
    local character = player.Character
    local tool = character and character:FindFirstChildOfClass("Tool")
    if not tool or (tool.Name ~= "M16" and tool.Name ~= "M4") then return nil end
    local events = tool:FindFirstChild("Events")
    local fire = events and events:FindFirstChild("Fire")
    if not fire or not fire:IsA("RemoteEvent") then return nil end
    return tool, fire
end
local function updateHitboxes()
    if not state.active or not state.supportedGame or not state.hitboxEnabled or not weapon() then
        restoreAllHitboxes(); return
    end
    local desired = {}
    for _, other in ipairs(Players:GetPlayers()) do
        local character = enemyData(other)
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if root and root:IsA("BasePart") then desired[root] = true end
    end
    local remove = {}
    for part, entry in pairs(state.hitboxes) do
        if not desired[part] then table.insert(remove, {part, entry}) end
    end
    for _, item in ipairs(remove) do restoreHitbox(item[1], item[2]) end
    local count = 0
    for part in pairs(desired) do
        local entry = state.hitboxes[part]
        if not entry then
            entry = { original={Size=part.Size, CanCollide=part.CanCollide, CanQuery=part.CanQuery, Massless=part.Massless}, applied={} }
            state.hitboxes[part] = entry
        end
        local values = {Size=entry.original.Size * state.hitboxMultiplier, CanCollide=false, CanQuery=true, Massless=true}
        local ok = pcall(function()
            for property, value in pairs(values) do part[property] = value; entry.applied[property] = value end
            if not entry.box then
                entry.box = create("BoxHandleAdornment", {
                    Adornee=part, AlwaysOnTop=false, ZIndex=1, Transparency=0.82,
                    Color3=Color3.fromRGB(255, 194, 84), Size=values.Size,
                }, gui)
            end
            entry.box.Size = values.Size
            entry.box.Visible = state.showHitbox
        end)
        if ok then count = count + 1 else state.errors = state.errors + 1 end
    end
    state.hitboxCount = count
end
local function updateQueryFilter(character, camera)
    local ignore = {character, camera}
    -- A caixa ampliada nao deve mascarar paredes durante a selecao do alvo.
    for part in pairs(state.hitboxes) do table.insert(ignore, part) end
    params.FilterDescendantsInstances = ignore
end
local function originFor(tool, camera)
    local muzzle = tool:FindFirstChild("Muzzle", true)
    if muzzle and muzzle:IsA("Attachment") then return muzzle.WorldPosition end
    local handle = tool:FindFirstChild("ToolHandle") or tool:FindFirstChild("Handle")
    return handle and handle:IsA("BasePart") and handle.Position or camera.CFrame.Position
end
local function visible(origin, position, character)
    local hit = Workspace:Raycast(origin, position - origin, params)
    return not hit or hit.Instance:IsDescendantOf(character)
end
local function candidate(other, camera, origin, range, radius)
    local character, humanoid = enemyData(other)
    if not character then return nil end
    local names = state.head and {"Head", "UpperTorso", "Torso", "HumanoidRootPart"}
        or {"Torso", "UpperTorso", "Head", "HumanoidRootPart"}
    for _, name in ipairs(names) do
        local part = character:FindFirstChild(name)
        if part and part:IsA("BasePart") and (part.Position - origin).Magnitude <= range then
            local screen, onScreen = camera:WorldToViewportPoint(part.Position)
            local center = camera.ViewportSize * 0.5
            local distance = (Vector2.new(screen.X, screen.Y) - center).Magnitude
            if onScreen and screen.Z > 0 and distance <= radius
                and visible(camera.CFrame.Position, part.Position, character) and visible(origin, part.Position, character) then
                return part, humanoid, distance, screen
            end
        end
    end
end
local function predict(part, origin, speed, range)
    if not state.prediction or speed <= 0 then return part.Position end
    local velocity = part.AssemblyLinearVelocity
    local relative = part.Position - origin
    local a = velocity:Dot(velocity) - speed * speed
    local b = 2 * relative:Dot(velocity)
    local c = relative:Dot(relative)
    local time = nil
    if math.abs(a) < 0.000001 then
        if math.abs(b) > 0.000001 then time = -c / b end
    else
        local discriminant = b * b - 4 * a * c
        if discriminant >= 0 then
            local root = math.sqrt(discriminant)
            local t1, t2 = (-b - root) / (2 * a), (-b + root) / (2 * a)
            if t1 > 0 then time = t1 end
            if t2 > 0 and (not time or t2 < time) then time = t2 end
        end
    end
    if not time or time < 0 then return part.Position end
    time = math.min(time, range / speed, 0.35)
    -- A unidade de BulletDropRate nao foi estabelecida pelo diagnostico.
    return part.Position + velocity * time
end

local methodName, callingScript = getnamecallmethod, getcallingscript
local function clientCaller()
    if type(callingScript) ~= "function" then return false end
    local ok, result = pcall(function()
        local caller = callingScript()
        return caller and caller.Name == "Client" and caller.Parent == playerGui
    end)
    return ok and result
end
local function closure(callback)
    if type(newcclosure) == "function" then
        local ok, result = pcall(newcclosure, callback)
        if ok then return result end
    end
    return callback
end
if controller.namecallInstalled then
    state.hookReady = true
elseif type(hookmetamethod) ~= "function" or type(methodName) ~= "function" or type(callingScript) ~= "function" then
    state.hookError = "Faltam funcoes de captura no executor."
else
    local original
    local callback = function(object, ...)
        local listener = controller.listener
        local method = methodName()
        if listener and listener.active and listener.supportedGame then
            if method == "FireServer" and object.Name == "Fire" then
                local folder = object.Parent
                local tool = folder and folder.Parent
                if folder and folder.Name == "Events" and tool and tool.Parent == player.Character
                    and (tool.Name == "M16" or tool.Name == "M4") and clientCaller() then
                    listener.lastFire = os.clock()
                    listener.shots = listener.shots + 1
                end
            elseif listener.enabled and object == Workspace.CurrentCamera
                and (method == "ViewportPointToRay" or method == "ScreenPointToRay") and clientCaller() then
                -- Chama o metodo original antes de fazer consultas ao mundo, preservando
                -- o contexto de __namecall e todos os retornos alem do raio.
                local results = table.pack(original(object, ...))
                local ok, replacement = pcall(function()
                    local ray = results[1]
                    if typeof(ray) ~= "Ray" or not listener.resolveShot then return nil end
                    local position = listener.resolveShot(ray.Origin)
                    if not position then return nil end
                    local direction = position - ray.Origin
                    if direction.Magnitude < 0.001 then return nil end
                    return Ray.new(ray.Origin, direction.Unit * ray.Direction.Magnitude)
                end)
                if ok and replacement then
                    results[1] = replacement
                    listener.redirects = listener.redirects + 1
                elseif not ok then
                    listener.errors = listener.errors + 1
                    listener.lastReason = "Erro ao atualizar alvo no disparo."
                end
                return table.unpack(results, 1, results.n)
            end
        end
        return original(object, ...)
    end
    local ok, result = pcall(hookmetamethod, game, "__namecall", closure(callback))
    if ok and type(result) == "function" then
        original = result
        controller.namecallInstalled, state.hookReady = true, true
    else state.hookError = "O executor nao instalou a captura." end
end

if controller.recoilInstalled then
    state.recoilReady = true
elseif state.hookReady then
    local originalIndex
    local callback = function(object, property, value)
        local listener = controller.listener
        if property == "CFrame" and listener and listener.active and listener.supportedGame and listener.recoilEnabled
            and object == Workspace.CurrentCamera and typeof(value) == "CFrame"
            and listener.tool and listener.tool.Parent == player.Character
            and os.clock() - listener.lastFire <= 0.18 and clientCaller() then
            local ok, replacement = pcall(function()
                local current = object.CFrame
                if (value.Position - current.Position).Magnitude > 0.75 then return nil end
                local _, angle = current.Rotation:ToObjectSpace(value.Rotation):ToAxisAngle()
                if angle < 0.00001 or angle > math.rad(12) then return nil end
                return CFrame.new(value.Position) * current.Rotation
            end)
            if ok and replacement then
                listener.recoilChanges = listener.recoilChanges + 1
                return originalIndex(object, property, replacement)
            elseif not ok then listener.errors = listener.errors + 1 end
        end
        return originalIndex(object, property, value)
    end
    local ok, result = pcall(hookmetamethod, game, "__newindex", closure(callback))
    if ok and type(result) == "function" then
        originalIndex = result
        controller.recoilInstalled, state.recoilReady = true, true
    end
end

local function resolveTarget(shotOrigin, isShot)
    if isShot then state.resolutions = state.resolutions + 1 end
    state.camera = Workspace.CurrentCamera
    state.client = playerGui:FindFirstChild("Client")
    state.tool, state.fireRemote = weapon()
    state.eligible = false
    local function unavailable(reason)
        clearTarget()
        state.lastReason = reason
        if isShot then state.misses = state.misses + 1 end
        return nil
    end
    if not state.active then return unavailable("Desativado.") end
    if not state.supportedGame then return unavailable("Adaptado ao Custom Minigames informado.") end
    if not state.hookReady then return unavailable(state.hookError or "Captura indisponivel.") end
    if not state.enabled then return unavailable("Desligado. Equipe a M16.") end
    if not state.tool then return unavailable("Equipe a M16 para usar.") end
    if not state.client then return unavailable("Aguardando PlayerGui.Client.") end
    local camera = state.camera
    local character = player.Character
    local ownHumanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not camera or not ownHumanoid or ownHumanoid.Health <= 0 then return unavailable("Aguardando personagem.") end
    if camera.CameraType == Enum.CameraType.Scriptable or UIS:GetFocusedTextBox() then
        return unavailable("Pausado durante camera especial ou digitacao.")
    end
    updateQueryFilter(character, camera)
    local origin = originFor(state.tool, camera)
    local range = state.tool:GetAttribute("Range")
    local speed = state.tool:GetAttribute("BulletSpeed")
    range = type(range) == "number" and range > 0 and range or 1000
    speed = type(speed) == "number" and speed > 0 and speed or 1500
    local part, humanoid, distance, screen
    if state.targetPlayer and state.targetPlayer.Parent == Players then
        part, humanoid, distance, screen = candidate(state.targetPlayer, camera, origin, range, state.radius + 16)
    end
    if not part then
        state.targetPlayer = nil
        local closest = math.huge
        for _, other in ipairs(Players:GetPlayers()) do
            local found, health, score, point = candidate(other, camera, origin, range, state.radius)
            if found and score < closest then
                closest, part, humanoid, distance, screen = score, found, health, score, point
                state.targetPlayer = other
            end
        end
    end
    if not part then return unavailable("Nenhum alvo visivel dentro do circulo.") end
    state.targetPart, state.targetHumanoid = part, humanoid
    state.aimPosition = predict(part, origin, speed, range)
    if state.prediction and (not visible(shotOrigin or camera.CFrame.Position, state.aimPosition, part.Parent)
        or not visible(origin, state.aimPosition, part.Parent)) then state.aimPosition = part.Position end
    state.eligible = true
    state.targetScreen = screen
    state.lastReason = "Alvo: " .. state.targetPlayer.DisplayName .. " (" .. part.Name .. ")"
    return state.aimPosition
end
state.resolveShot = function(origin) return resolveTarget(origin, true) end

local function update()
    resolveTarget(nil, false)
    resizePanel()
    status.Text = state.lastReason
    counter.Text = string.format("Raios: %d | tiros: %d | recuo: %d\nHitboxes: %d | erros: %d", state.redirects, state.shots, state.recoilChanges, state.hitboxCount, state.errors)
    ring.Visible = state.enabled and state.supportedGame and state.hookReady
    dot.Visible = state.eligible
    ringStroke.Color = state.eligible and Color3.fromRGB(255, 205, 92) or Color3.fromRGB(97, 204, 242)
    if state.eligible and state.targetScreen then dot.Position = UDim2.fromOffset(state.targetScreen.X, state.targetScreen.Y) end
end

connect(toggleButton.Activated, function()
    if not state.supportedGame or not state.hookReady then update(); return end
    state.enabled = not state.enabled
    clearTarget()
    refreshControls()
    update()
end)
connect(teamButton.Activated, function() state.teamCheck = not state.teamCheck; clearTarget(); updateHitboxes(); refreshControls(); update() end)
connect(predictionButton.Activated, function() state.prediction = not state.prediction; refreshControls(); update() end)
connect(partButton.Activated, function() state.head = not state.head; clearTarget(); refreshControls(); update() end)
connect(radiusDown.Activated, function() state.radius = math.max(40, state.radius - 40); refreshControls(); update() end)
connect(radiusUp.Activated, function() state.radius = math.min(400, state.radius + 40); refreshControls(); update() end)
connect(recoilButton.Activated, function()
    if state.recoilReady then state.recoilEnabled = not state.recoilEnabled end
    refreshControls(); update()
end)
connect(hitboxButton.Activated, function()
    if not state.supportedGame then return end
    state.hitboxEnabled = not state.hitboxEnabled
    updateHitboxes(); refreshControls(); update()
end)
connect(hitboxDown.Activated, function()
    state.hitboxMultiplier = math.max(1, state.hitboxMultiplier - 0.5)
    updateHitboxes(); refreshControls(); update()
end)
connect(hitboxUp.Activated, function()
    state.hitboxMultiplier = math.min(6, state.hitboxMultiplier + 0.5)
    updateHitboxes(); refreshControls(); update()
end)
connect(showHitboxButton.Activated, function()
    state.showHitbox = not state.showHitbox
    updateHitboxes(); refreshControls(); update()
end)
connect(copyButton.Activated, function()
    local text = table.concat({
        "CM M16 v2 | PlaceId=" .. tostring(game.PlaceId),
        "Aim=" .. tostring(state.enabled) .. " FOV=" .. state.radius .. " torso=" .. tostring(not state.head),
        "Previsao=" .. tostring(state.prediction) .. " aliados=" .. tostring(state.teamCheck),
        "Hitbox=" .. tostring(state.hitboxEnabled) .. " tamanho=" .. state.hitboxMultiplier .. " quantidade=" .. state.hitboxCount,
        "Recuo=" .. tostring(state.recoilEnabled) .. " captura=" .. tostring(state.recoilReady) .. " correcoes=" .. state.recoilChanges,
        "Raios=" .. state.redirects .. " tiros=" .. state.shots .. " consultas-no-tiro=" .. state.resolutions .. " sem-alvo=" .. state.misses .. " erros=" .. state.errors,
        "Arma=" .. (state.tool and state.tool.Name or "nenhuma"), state.lastReason,
    }, "\n")
    local clipboard = type(setclipboard) == "function" and setclipboard or (type(toclipboard) == "function" and toclipboard or nil)
    if clipboard and pcall(clipboard, text) then
        status.Text = "Status copiado. Cole na conversa."
    else
        if not state.reportBox then
            state.reportBox = create("TextBox", {
                Position=UDim2.fromOffset(10, 410), Size=UDim2.new(1, -20, 0, 260),
                BackgroundColor3=Color3.fromRGB(16, 19, 28), TextColor3=Color3.fromRGB(235, 240, 248),
                MultiLine=true, ClearTextOnFocus=false, TextWrapped=true,
                TextXAlignment=Enum.TextXAlignment.Left, TextYAlignment=Enum.TextYAlignment.Top,
                Font=Enum.Font.Code, TextSize=11, ZIndex=7,
            }, extra)
        end
        state.reportBox.Text = text
        extra.CanvasSize = UDim2.fromOffset(0, 680)
        extra.CanvasPosition = Vector2.new(0, 410)
        state.reportBox:CaptureFocus()
        status.Text = "Segure no texto: Selecionar tudo > Copiar."
    end
end)
connect(minimizeButton.Activated, function()
    state.minimized = not state.minimized
    extra.Visible = not state.minimized
    resizePanel()
    minimizeButton.Text = state.minimized and "+" or "-"
end)
local function stop()
    if not state.active then return end
    state.active, state.enabled, state.eligible = false, false, false
    if controller.listener == state then controller.listener = nil end
    for _, connection in ipairs(state.connections) do connection:Disconnect() end
    restoreAllHitboxes()
    gui:Destroy()
    -- O hook fica inerte para preservar outros hooks na cadeia. Reentrar no jogo o remove.
end
state.stop = stop
connect(closeButton.Activated, stop)
connect(gui.Destroying, stop)
local elapsed, hitboxElapsed = 0, 0
connect(RunService.Heartbeat, function(dt)
    elapsed = elapsed + dt
    hitboxElapsed = hitboxElapsed + dt
    if hitboxElapsed >= 0.15 then hitboxElapsed = 0; updateHitboxes() end
    if elapsed >= 0.04 then elapsed = 0; update() end
end)
refreshControls()
update()
