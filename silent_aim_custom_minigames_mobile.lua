-- Custom Minigames / M16 - v5: disparo exclusivo pelo botao TIRO.
-- Execute no cliente. Comeca DESLIGADO; GUI por toque e botao [-] para minimizar.
-- Redireciona somente os raios da camera solicitados por PlayerGui.Client.
-- Recalcula o alvo no tiro; hitbox local opcional, restaurada ao desligar/fechar.
-- Reducao de recuo experimental: filtra pequenas rotacoes do Client apos disparar.
-- Filtra tiros/impactos sem toque de disparo; nunca cria relatos de acerto.
-- Validacao local com mocks; funcionamento no jogo ainda depende de teste.

if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local player = assert(Players.LocalPlayer, "Execute depois de entrar no jogo.")
local playerGui = player:WaitForChild("PlayerGui")
local playerScripts = player:WaitForChild("PlayerScripts", 10)
local environment = type(getgenv) == "function" and getgenv() or _G
local KEY = "__CM_M16_SILENT_AIM_V5"
local controller = rawget(environment, KEY)
if type(controller) ~= "table" then
    controller = {}
    rawset(environment, KEY, controller)
end
if controller.current and controller.current.stop then pcall(controller.current.stop) end
local previousVersion = rawget(environment, "__CM_M16_SILENT_AIM_V1")
if previousVersion and previousVersion.current and previousVersion.current.stop then pcall(previousVersion.current.stop) end
local secondVersion = rawget(environment, "__CM_M16_SILENT_AIM_V2")
if secondVersion and secondVersion.current and secondVersion.current.stop then pcall(secondVersion.current.stop) end
local thirdVersion = rawget(environment, "__CM_M16_SILENT_AIM_V3")
if thirdVersion and thirdVersion.current and thirdVersion.current.stop then pcall(thirdVersion.current.stop) end
local fourthVersion = rawget(environment, "__CM_M16_SILENT_AIM_V4")
if fourthVersion and fourthVersion.current and fourthVersion.current.stop then pcall(fourthVersion.current.stop) end
local diagnostic = rawget(environment, "__CM_M4_DIAGNOSTIC_V1")
if diagnostic and diagnostic.current and diagnostic.current.stop then pcall(diagnostic.current.stop) end
local previousAimGui = playerGui:FindFirstChild("AimbotToggleGui")
if previousAimGui then previousAimGui:Destroy() end

local state = {
    active=true, enabled=false, radius=180, teamCheck=false, prediction=false,
    head=false, minimized=false, redirects=0, errors=0, connections={},
    supportedGame=(game.GameId == 1617185934), eligible=false,
    hookReady=false, hookError=nil, targetPlayer=nil, targetPart=nil,
    hitboxEnabled=false, hitboxSize=6, showHitbox=true, hitboxes={}, hitboxCount=0,
    recoilEnabled=true, recoilReady=false, recoilChanges=0, lastFire=-100, lastKickAt=-100,
    shots=0, resolutions=0, misses=0, lastReason="Aguardando ativacao.",
    analogGuard=true, inputBindings={}, inputBindingCount=0, blockedInputs=0,
    touchOrigins={}, lastTouch=nil, inputStatus="Aguardando leitura dos controles.",
    inputThreads=setmetatable({}, {__mode="k"}), resolvingThreads=setmetatable({}, {__mode="k"}),
    lastRayAt=-100, raysSinceFire=0, cachedShots=0, nativeDirections=0,
    burst={active=false,lines={},cameraGroups={},ids={}},
    usingTouch=UIS.TouchEnabled, inputSequence=0, recentRelease=nil, blockedBullets={},
    blockedBulletOrder={},
    blockedShots=0, blockedHits=0, correctedTouchRays=0, screenOffset=Vector2.new(0,0),
    showFov=true, tab="Mira", stopScheduled=false,
    buttonPressed=false, fireInput=nil, presses=0, activations=0, managed=nil,
    forwardingThreads=setmetatable({}, {__mode="k"}), directReady=false,
    directCalls=0, shotsBySource={},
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
    AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.5),
    Size=UDim2.fromOffset(360,360), BackgroundTransparency=1, BorderSizePixel=0,
    Visible=false, Active=false, ZIndex=1,
},gui)
create("UICorner",{CornerRadius=UDim.new(1,0)},ring)
local ringStroke=create("UIStroke",{Color=Color3.fromRGB(142,148,160),Thickness=1,Transparency=0.35},ring)
local dot=create("Frame",{
    AnchorPoint=Vector2.new(0.5,0.5),Size=UDim2.fromOffset(4,4),BackgroundColor3=Color3.fromRGB(225,228,234),
    BorderSizePixel=0,Visible=false,Active=false,ZIndex=2,
},gui)
create("UICorner",{CornerRadius=UDim.new(1,0)},dot)
local panel=create("Frame",{
    Name="M16Panel",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-12,0,12),
    Size=UDim2.fromOffset(236,368),BackgroundColor3=Color3.fromRGB(14,15,18),BorderSizePixel=0,ZIndex=5,
},gui)
create("UICorner",{CornerRadius=UDim.new(0,12)},panel)
create("UIStroke",{Color=Color3.fromRGB(39,41,48),Thickness=1},panel)
local function button(text,parent,position,size)
    local result=create("TextButton",{
        Position=position,Size=size,BackgroundColor3=Color3.fromRGB(24,26,31),
        Text=text,TextSize=11,TextWrapped=true,Font=Enum.Font.Gotham,
        TextColor3=Color3.fromRGB(213,216,224),BorderSizePixel=0,ZIndex=6,
    },parent)
    create("UICorner",{CornerRadius=UDim.new(0,7)},result)
    return result
end
local title=create("TextLabel",{
    Position=UDim2.fromOffset(14,9),Size=UDim2.fromOffset(96,25),BackgroundTransparency=1,
    Text="M16",TextSize=16,Font=Enum.Font.GothamBold,TextColor3=Color3.fromRGB(236,238,242),
    TextXAlignment=Enum.TextXAlignment.Left,ZIndex=6,
},panel)
create("TextLabel",{
    Position=UDim2.fromOffset(55,12),Size=UDim2.fromOffset(26,20),BackgroundTransparency=1,
    Text="v5",TextSize=10,Font=Enum.Font.Gotham,TextColor3=Color3.fromRGB(100,105,118),ZIndex=6,
},panel)
local minimizeButton=button("-",panel,UDim2.new(1,-65,0,10),UDim2.fromOffset(24,24))
local closeButton=button("X",panel,UDim2.new(1,-36,0,10),UDim2.fromOffset(24,24))
local toggleButton=button("SILENT AIM: DESLIGADO",panel,UDim2.fromOffset(12,44),UDim2.new(1,-24,0,36))
local status=create("TextLabel",{
    Position=UDim2.fromOffset(14,85),Size=UDim2.new(1,-28,0,25),BackgroundTransparency=1,
    Text="Equipe a M16",TextSize=10,TextTruncate=Enum.TextTruncate.AtEnd,
    TextXAlignment=Enum.TextXAlignment.Left,Font=Enum.Font.Gotham,
    TextColor3=Color3.fromRGB(126,132,145),ZIndex=6,
},panel)
local combatTab=button("Mira",panel,UDim2.fromOffset(12,115),UDim2.new(0.5,-15,0,27))
local settingsTab=button("Ajustes",panel,UDim2.new(0.5,3,0,115),UDim2.new(0.5,-15,0,27))
local extra=create("ScrollingFrame",{
    Position=UDim2.fromOffset(0,151),Size=UDim2.new(1,0,1,-161),BackgroundTransparency=1,
    BorderSizePixel=0,ZIndex=6,ScrollBarThickness=2,ScrollBarImageColor3=Color3.fromRGB(63,67,77),
    CanvasSize=UDim2.fromOffset(0,206),
},panel)
local combat=create("Frame",{Size=UDim2.new(1,0,0,206),BackgroundTransparency=1},extra)
local settings=create("Frame",{Size=UDim2.new(1,0,0,300),BackgroundTransparency=1,Visible=false},extra)
local radiusDown=button("-",combat,UDim2.fromOffset(12,0),UDim2.fromOffset(30,29))
local radiusUp=button("+",combat,UDim2.new(1,-42,0,0),UDim2.fromOffset(30,29))
local radiusLabel=create("TextLabel",{
    Position=UDim2.fromOffset(47,0),Size=UDim2.new(1,-94,0,29),BackgroundTransparency=1,
    Text="FOV 180",TextSize=11,Font=Enum.Font.Gotham,TextColor3=Color3.fromRGB(174,180,193),ZIndex=6,
},combat)
local partButton=button("Alvo: TORSO",combat,UDim2.fromOffset(12,36),UDim2.new(1,-24,0,29))
local hitboxButton=button("Hitbox local: DESLIGADA",combat,UDim2.fromOffset(12,72),UDim2.new(1,-24,0,29))
local hitboxDown=button("-",combat,UDim2.fromOffset(12,108),UDim2.fromOffset(30,29))
local hitboxUp=button("+",combat,UDim2.new(1,-42,0,108),UDim2.fromOffset(30,29))
local hitboxLabel=create("TextLabel",{
    Position=UDim2.fromOffset(47,108),Size=UDim2.new(1,-94,0,29),BackgroundTransparency=1,
    Text="Torso 6 studs",TextSize=11,Font=Enum.Font.Gotham,TextColor3=Color3.fromRGB(174,180,193),ZIndex=6,
},combat)
local fovButton=button("Mostrar FOV: SIM",combat,UDim2.fromOffset(12,144),UDim2.new(1,-24,0,29))
create("TextLabel",{
    Position=UDim2.fromOffset(14,179),Size=UDim2.new(1,-28,0,20),BackgroundTransparency=1,
    Text="Visibilidade sempre ativa",TextSize=10,Font=Enum.Font.Gotham,
    TextXAlignment=Enum.TextXAlignment.Left,TextColor3=Color3.fromRGB(98,105,118),ZIndex=6,
},combat)
local teamButton=button("Ignorar aliados: NAO",settings,UDim2.fromOffset(12,0),UDim2.new(1,-24,0,29))
local predictionButton=button("Antecipar movimento: NAO",settings,UDim2.fromOffset(12,36),UDim2.new(1,-24,0,29))
local recoilButton=button("Reduzir recuo: SIM",settings,UDim2.fromOffset(12,72),UDim2.new(1,-24,0,29))
local showHitboxButton=button("Mostrar hitbox: SIM",settings,UDim2.fromOffset(12,108),UDim2.new(1,-24,0,29))
local inputButton=button("Entrada protegida",settings,UDim2.fromOffset(12,144),UDim2.new(1,-24,0,29))
local burstButton=button("Gravar diagnostico 6s",settings,UDim2.fromOffset(12,180),UDim2.new(1,-24,0,29))
local copyButton=button("Copiar status",settings,UDim2.fromOffset(12,216),UDim2.new(1,-24,0,29))
local counter=create("TextLabel",{
    Position=UDim2.fromOffset(14,252),Size=UDim2.new(1,-28,0,40),BackgroundTransparency=1,
    Text="",TextSize=10,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,
    Font=Enum.Font.Gotham,TextColor3=Color3.fromRGB(100,107,121),ZIndex=6,
},settings)
local pill=button("M16 / off",gui,UDim2.new(1,-12,0,12),UDim2.fromOffset(92,28))
pill.AnchorPoint=Vector2.new(1,0)
pill.Visible=false
pill.Name="M16Pill"
state.hudButton=pill
local fireButton=button("TIRO",gui,UDim2.new(1,-104,1,-104),UDim2.fromOffset(64,64))
fireButton.Name="M16FireButton"
fireButton.AnchorPoint=Vector2.new(0.5,0.5)
fireButton.Visible=false
fireButton.Active=true
fireButton.TextSize=11
fireButton.Font=Enum.Font.GothamBold
create("UICorner",{CornerRadius=UDim.new(1,0)},fireButton)
create("UIStroke",{Color=Color3.fromRGB(78,84,96),Thickness=1},fireButton)
state.fireButton=fireButton
local function resizePanel()
    local camera=Workspace.CurrentCamera
    local height=camera and camera.ViewportSize.Y or 420
    panel.Size=UDim2.fromOffset(236,math.min(384,math.max(240,height-28)))
    panel.Visible=not state.minimized
    pill.Visible=state.minimized
end
local function selectTab(tab)
    state.tab=tab
    combat.Visible=tab=="Mira"
    settings.Visible=tab=="Ajustes"
    extra.CanvasSize=UDim2.fromOffset(0,tab=="Mira" and 206 or (state.reportBox and 628 or 300))
    extra.CanvasPosition=Vector2.new(0,0)
    combatTab.BackgroundColor3=tab=="Mira" and Color3.fromRGB(36,39,46) or Color3.fromRGB(19,21,25)
    settingsTab.BackgroundColor3=tab=="Ajustes" and Color3.fromRGB(36,39,46) or Color3.fromRGB(19,21,25)
end

local function clearTarget()
    state.targetPlayer, state.targetPart, state.targetHumanoid, state.aimPosition = nil, nil, nil, nil
    state.eligible = false
    dot.Visible = false
end
local function refreshControls()
    toggleButton.Text = state.enabled and "SILENT AIM: LIGADO" or "SILENT AIM: DESLIGADO"
    toggleButton.BackgroundColor3 = state.enabled and Color3.fromRGB(48, 53, 63) or Color3.fromRGB(24, 26, 31)
    teamButton.Text = state.teamCheck and "Ignorar aliados: SIM" or "Ignorar aliados: NAO"
    predictionButton.Text = state.prediction and "Antecipar movimento: SIM" or "Antecipar movimento: NAO"
    partButton.Text = state.head and "Alvo: CABECA" or "Alvo: TORSO"
    recoilButton.Text = state.recoilReady and (state.recoilEnabled and "Reduzir recuo: SIM" or "Reduzir recuo: NAO") or "Recuo: captura indisponivel"
    hitboxButton.Text = state.hitboxEnabled and "Hitbox local: LIGADA" or "Hitbox local: DESLIGADA"
    hitboxLabel.Text = string.format("Torso: %d studs", state.hitboxSize)
    showHitboxButton.Text = state.showHitbox and "Mostrar hitbox: SIM" or "Mostrar hitbox: NAO"
    inputButton.Text = state.directReady and "Disparo exclusivo / TIRO" or "Disparo / protecao parcial"
    fovButton.Text = state.showFov and "Mostrar FOV: SIM" or "Mostrar FOV: NAO"
    pill.Text = state.burst.active and "REC / 6s" or (state.enabled and "M16 / aim" or (state.hitboxEnabled and "M16 / box" or "M16"))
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
local function knownGunOwner(owner)
    return owner and ((owner.Name=="Client" and owner.Parent==playerGui)
        or (owner.Name=="MainClient" and owner.Parent==playerScripts))
end
local function setManual(tool,value)
    state.settingManual=true
    local ok=pcall(function()tool.ManualActivationOnly=value end)
    state.settingManual=false
    return ok
end
local function endFire(input)
    if input and input~=state.fireInput then return end
    local wasPressed=state.buttonPressed
    state.buttonPressed=false
    state.pressActivated=false
    state.fireInput=nil
    state.buttonTouch=nil
    fireButton.BackgroundColor3=Color3.fromRGB(24,26,31)
    local tool=state.managed and state.managed.tool or state.tool
    if wasPressed and tool then pcall(function()tool:Deactivate()end)end
end
state.endFire=endFire
local function releaseManaged()
    endFire()
    local entry=state.managed
    state.managed=nil
    if entry and entry.tool.Parent then setManual(entry.tool,entry.desired)end
    restoreAllHitboxes()
end
local function activatePressed(tool)
    if not state.buttonPressed or state.pressActivated or not tool.Enabled then return end
    local mode=state.fireInput and state.fireInput.UserInputState
    if mode==Enum.UserInputState.End or mode==Enum.UserInputState.Cancel then return end
    state.pressActivated=true
    state.activations=state.activations+1
    local ok=pcall(function()tool:Activate()end)
    if not ok then state.errors=state.errors+1;endFire()end
end
local function updateManualTool()
    local tool=weapon()
    if state.managed and state.managed.tool~=tool then releaseManaged()end
    if state.active and state.supportedGame and state.hookReady and tool then
        if not state.managed then state.managed={tool=tool,desired=tool.ManualActivationOnly,stopped=false}end
        if not tool.ManualActivationOnly then setManual(tool,true)end
        if not state.managed.stopped and tool.Enabled then
            pcall(function()tool:Deactivate()end)
            state.managed.stopped=true
        end
        fireButton.Visible=true
        activatePressed(tool)
    else
        releaseManaged()
        fireButton.Visible=false
    end
end
state.beginFire=function(input)
    if not state.active or state.buttonPressed then return end
    if input.UserInputType~=Enum.UserInputType.Touch and input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
    updateManualTool()
    local tool=state.managed and state.managed.tool
    if not tool then return end
    state.buttonPressed=true
    state.pressActivated=false
    state.fireInput=input
    state.buttonTouch={input=input,fired=0}
    state.presses=state.presses+1
    state.tool=tool
    fireButton.BackgroundColor3=Color3.fromRGB(55,61,73)
    activatePressed(tool)
end
local function updateHitboxes()
    if not state.active or not state.supportedGame or not state.hitboxEnabled or not weapon() then
        restoreAllHitboxes(); return
    end
    local desired = {}
    for _, other in ipairs(Players:GetPlayers()) do
        local character = enemyData(other)
        local root = character and (character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso"))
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
            entry = { original={Size=part.Size, CanCollide=part.CanCollide, CanQuery=part.CanQuery, Massless=part.Massless, Transparency=part.Transparency}, applied={} }
            state.hitboxes[part] = entry
        end
        local values = {Size=Vector3.new(state.hitboxSize, state.hitboxSize, state.hitboxSize), CanCollide=false, CanQuery=true, Massless=true, Transparency=state.showHitbox and 0.88 or 1}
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
local function candidate(other, camera, origin, range, radius, metadataOnly)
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
                and (metadataOnly or visible(camera.CFrame.Position, part.Position, character) and visible(origin, part.Position, character)) then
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

local function burstLine(text)
    local burst = state.burst
    if burst.active and #burst.lines < 100 then
        table.insert(burst.lines, string.format("+%.3fs %s", os.clock() - burst.started, text))
    end
end
state.writeLog = burstLine
local function coordinates(position)
    return string.format("(%.2f,%.2f,%.2f)", position.X, position.Y, position.Z)
end
local function isMovementObject(object)
    local current = object
    for _ = 1, 12 do
        if not current or current == playerGui then break end
        local name = string.lower(current.Name)
        if name:find("thumbstick", 1, true) or name:find("thumbpad", 1, true) or name:find("dpad", 1, true) then return true end
        current = current.Parent
    end
    return false
end
local function protectedPosition(position)
    local ok, objects = pcall(function() return playerGui:GetGuiObjectsAtPosition(position.X, position.Y) end)
    if ok then
        for _, object in ipairs(objects) do
            if object==state.fireButton or object:IsDescendantOf(state.fireButton)then return true,"tiro"end
            if isMovementObject(object) then return true, "analogico" end
            if object == panel or object:IsDescendantOf(panel) then return true, "painel" end
            if object == state.hudButton then return true, "painel" end
        end
    end
    local trigger=state.fireButton
    if trigger and trigger.Visible then
        local corner,size=trigger.AbsolutePosition,trigger.AbsoluteSize
        if corner and size and position.X>=corner.X and position.X<=corner.X+size.X
            and position.Y>=corner.Y and position.Y<=corner.Y+size.Y then return true,"tiro"end
    end
    local touchGui = playerGui:FindFirstChild("TouchGui")
    if touchGui and touchGui.Enabled ~= false then
        for _, object in ipairs(touchGui:GetDescendants()) do
            local name = string.lower(object.Name)
            if (name == "dynamicthumbstickframe" or name == "thumbstickframe" or name == "thumbpadframe" or name == "dpadframe") and object.Visible then
                local corner, size = object.AbsolutePosition, object.AbsoluteSize
                if position.X >= corner.X and position.X <= corner.X + size.X
                    and position.Y >= corner.Y and position.Y <= corner.Y + size.Y then return true, "analogico" end
            end
        end
    end
    return false
end
local function inputPosition(input)
    local ok, position = pcall(function()
        if input.UserInputType == Enum.UserInputType.Touch then return input.Position end
    end)
    return ok and position or nil
end
local function rememberTouch(input)
    local position = inputPosition(input)
    if not position then
        if input.UserInputType == Enum.UserInputType.MouseButton1 and not next(state.touchOrigins)
            and (not state.lastTouch or os.clock() - state.lastTouch.time > 0.2) then state.usingTouch = false end
        return
    end
    state.usingTouch = true
    state.tool = weapon()
    local blocked, reason = protectedPosition(position)
    local known = state.touchOrigins[input]
    if known then blocked, reason = known.blocked, known.reason end
    if not known then
        state.inputSequence = state.inputSequence + 1
        known = {blocked=blocked, reason=reason, input=input, order=state.inputSequence, fired=0}
        state.touchOrigins[input] = known
        if blocked then state.recentRelease = nil end
    end
    state.lastTouch = {position=position, time=os.clock(), blocked=blocked}
    if not known then burstLine("TOUCH " .. (blocked and (reason or "UI") or "mundo") .. string.format(" x=%.0f y=%.0f", position.X, position.Y)) end
    if reason=="tiro"then state.beginFire(input)end
end
connect(UIS.TouchStarted, rememberTouch)
connect(UIS.InputBegan, rememberTouch)
connect(UIS.TouchEnded, function(input)
    local entry = state.touchOrigins[input]
    if entry and not entry.blocked and entry.fired == 0 and input.UserInputState ~= Enum.UserInputState.Cancel then
        entry.expires = os.clock() + 0.16
        state.recentRelease = entry
    end
    state.touchOrigins[input] = nil
    state.endFire(input)
end)
local function fireIntent()
    if state.buttonPressed and state.fireInput then
        local mode=state.fireInput.UserInputState
        if mode~=Enum.UserInputState.End and mode~=Enum.UserInputState.Cancel then return true,state.buttonTouch end
    end
    return false
end
state.fireIntent = fireIntent
state.cancelNative = function(tool)
    if state.stopScheduled then return end
    state.stopScheduled = true
    task.defer(function()
        state.stopScheduled = false
        if state.active and not fireIntent() and tool.Parent == player.Character then
            pcall(function() tool:Deactivate() end)
        end
    end)
end
state.touchRayArguments = function(args, entry, method)
    if not state.buttonPressed or not entry or method~="ViewportPointToRay"then return args end
    if type(args[1]) ~= "number" or type(args[2]) ~= "number" then return args end
    local camera=Workspace.CurrentCamera
    if not camera then return args end
    local x,y=camera.ViewportSize.X*0.5,camera.ViewportSize.Y*0.5
    if math.abs(x - args[1]) > 0.1 or math.abs(y - args[2]) > 0.1 then state.correctedTouchRays = state.correctedTouchRays + 1 end
    local forwarded = table.pack(table.unpack(args, 1, args.n))
    forwarded[1], forwarded[2] = x, y
    return forwarded
end

local function filterInput(kind, args)
    if not state.active or not state.analogGuard or not state.supportedGame or not weapon() then return true end
    local first = args[1]
    if kind == "Tool.Activated" then local allowed = fireIntent(); return allowed end
    if kind == "TouchTapInWorld" and typeof(first) == "Vector2" then
        return not protectedPosition(first)
    end
    if kind == "TouchTap" and type(first) == "table" then
        local positions = {}
        for _, position in ipairs(first) do
            if not protectedPosition(position) then table.insert(positions, position) end
        end
        if #positions == 0 then return false end
        local filtered = table.pack(table.unpack(args, 1, args.n))
        filtered[1] = positions
        return true, filtered
    end
    if kind == "Mouse.Button1Down" then
        if state.lastTouch and os.clock() - state.lastTouch.time < 0.15 then return not state.lastTouch.blocked end
        local ok, position = pcall(function() return UIS:GetMouseLocation() end)
        if ok and position then return not protectedPosition(position) end
        return true
    end
    local position = first and inputPosition(first)
    if not position then return true end
    local saved = state.touchOrigins[first]
    if saved then return not saved.blocked end
    return not protectedPosition(position)
end
state.filterInput = filterInput

local specs = {}
local function callbackOwner(callback)
    if type(getfenv) == "function" then
        local ok, owner = pcall(function() return getfenv(callback).script end)
        if ok and knownGunOwner(owner)then return owner end
    end
    if type(debug.info) == "function" then
        local ok, source = pcall(debug.info, callback, "s")
        if ok and type(source)=="string"then
            local candidates={}
            local client=playerGui:FindFirstChild("Client")
            local main=playerScripts and playerScripts:FindFirstChild("MainClient")
            if client then table.insert(candidates,client)end
            if main then table.insert(candidates,main)end
            for _,client in ipairs(candidates)do
                local fullName=client:GetFullName()
                if source==fullName or source=="@"..fullName then return client end
            end
        end
    end
end
local function refreshInputBindings()
    if not state.supportedGame or not state.hookReady then state.inputStatus="Controle nativo preservado; protecao nao suportada.";return end
    local equipped = weapon()
    if equipped and not state.inputToolSpecs then state.inputToolSpecs = setmetatable({}, {__mode="k"}) end
    if equipped and not state.inputToolSpecs[equipped] then
        state.inputToolSpecs[equipped] = true
        table.insert(specs, {name="Tool.Activated",signal=equipped.Activated,wrapped={},tool=equipped})
    end
    local active = {}
    for _, binding in ipairs(state.inputBindings) do
        if knownGunOwner(binding.owner) and (not binding.spec.tool or binding.spec.tool.Parent) then table.insert(active, binding)
        else
            binding.replacement:Disconnect()
            binding.spec.wrapped[binding.callback] = nil
            state.inputBindingCount = state.inputBindingCount - 1
        end
    end
    state.inputBindings = active
    if type(getconnections) ~= "function" then state.inputStatus = "Protecao por toque e envio; callbacks indisponiveis."; return end
    if type(getfenv) ~= "function" and type(debug.info) ~= "function" then state.inputStatus = "Protecao por envio; origem dos callbacks indisponivel."; return end
    for _, spec in ipairs(specs) do
        local ok, list = pcall(getconnections, spec.signal)
        if ok then
            for _, connection in ipairs(list) do
                local readable, callback, enabled = pcall(function() return connection.Function, connection.Enabled end)
                local owner = readable and type(callback) == "function" and callbackOwner(callback) or nil
                if owner and enabled ~= false and not spec.wrapped[callback] then
                    local disabled = pcall(function() connection:Disable() end)
                    if disabled then
                        local connected, replacement = pcall(function()
                            return spec.signal:Connect(function(...)
                                local args = table.pack(...)
                                local valid, allowed, filtered = pcall(filterInput, spec.name, args)
                                if valid and not allowed then
                                    state.blockedInputs = state.blockedInputs + 1
                                    burstLine("BLOQUEADO " .. spec.name)
                                    return
                                end
                                if not valid then state.errors = state.errors + 1 end
                                local forwarded = filtered or args
                                local thread = coroutine.running()
                                local previous = state.inputThreads[thread]
                                state.inputThreads[thread] = owner
                                local result = table.pack(pcall(callback, table.unpack(forwarded, 1, forwarded.n)))
                                state.inputThreads[thread] = previous
                                if not result[1] then error(result[2], 0) end
                                return table.unpack(result, 2, result.n)
                            end)
                        end)
                        if connected then
                            spec.wrapped[callback] = true
                            table.insert(state.inputBindings, {original=connection,replacement=replacement,owner=owner,spec=spec,callback=callback})
                            state.inputBindingCount = state.inputBindingCount + 1
                        else pcall(function() connection:Enable() end) end
                    end
                end
            end
        end
    end
    state.inputStatus = state.inputBindingCount > 0 and (state.inputBindingCount .. " callbacks do Client filtrados; movimento preservado.")
        or "Protecao por envio ativa; callbacks locais nao identificados (efeitos locais ainda podem aparecer)."
end
state.observeWrite = function(object, property, value)
    local burst = state.burst
    if not burst.active then return end
    local angle, displacement = 0, 0
    if property == "CFrame" and object == Workspace.CurrentCamera and typeof(value) == "CFrame" then
        local current = object.CFrame
        local _, delta = current.Rotation:ToObjectSpace(value.Rotation):ToAxisAngle()
        angle = math.deg(delta)
        displacement = (value.Position - current.Position).Magnitude
    elseif property == "CameraOffset" and object.Parent == player.Character and typeof(value) == "Vector3" then
        displacement = (value - object.CameraOffset).Magnitude
    elseif property == "FieldOfView" and object == Workspace.CurrentCamera and type(value) == "number" then
        displacement = math.abs(value - object.FieldOfView)
    else return end
    local source = "motor/indisponivel"
    if type(getcallingscript) == "function" then
        local ok, caller = pcall(getcallingscript)
        if ok and caller then
            local named, full = pcall(function() return caller:GetFullName() end)
            if named then source = full end
        end
    end
    local key = property .. " | " .. source
    local group = burst.cameraGroups[key]
    if not group then group = {count=0,angle=0,displacement=0,samples={}}; burst.cameraGroups[key] = group end
    group.count = group.count + 1
    group.angle, group.displacement = math.max(group.angle, angle), math.max(group.displacement, displacement)
    if #group.samples < 5 then
        table.insert(group.samples, string.format("+%.3fs graus=%.3f movimento=%.3f apos_tiro=%.3f", os.clock()-burst.started, angle, displacement, os.clock()-state.lastFire))
    end
end
local methodName, callingScript = getnamecallmethod, getcallingscript
local function clientCaller()
    local listener = controller.listener
    local owner = listener and listener.inputThreads[coroutine.running()]
    if knownGunOwner(owner)then return true end
    if type(callingScript) ~= "function" then return false end
    local ok, result = pcall(function()
        local caller = callingScript()
        return knownGunOwner(caller)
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
state.routeRemote=function(object,args,via)
    if typeof(object)~="Instance"then return true,false end
    if object.Name=="Hit"and object.Parent and object.Parent.Name=="Bullet"then
        local id=args[1]
        local expiry=type(id)=="string"and state.blockedBullets[id]or nil
        if expiry and expiry>=os.clock()then state.blockedHits=state.blockedHits+1;return false,true end
        if state.burst.active then
            state.burst.hits=state.burst.hits+1
            if state.burst.hits<=16 then
                local label=state.burst.ids[id]or "?"
                local part=typeof(args[2])=="Instance"and args[2].Name or "?"
                local direction=typeof(args[5])=="Vector3"and coordinates(args[5])or "?"
                state.writeLog("HIT #"..tostring(label).." part="..part.." d="..direction)
            end
        end
        return true,true
    end
    if object.Name~="Fire"then return true,false end
    local folder=object.Parent
    local tool=folder and folder.Parent
    if not folder or folder.Name~="Events"or not tool or tool.Parent~=player.Character
        or(tool.Name~="M16"and tool.Name~="M4")then return true,false end
    state.tool,state.fireRemote=tool,object
    state.lastKickAt=os.clock()
    if via=="direct"then state.directCalls=state.directCalls+1 end
    local allowed,touch=state.fireIntent()
    if not allowed then
        local id=args[3]
        if type(id)=="string"then
            if not state.blockedBullets[id]then table.insert(state.blockedBulletOrder,id)end
            state.blockedBullets[id]=os.clock()+12
            if #state.blockedBulletOrder>256 then state.blockedBullets[table.remove(state.blockedBulletOrder,1)]=nil end
        end
        state.blockedShots=state.blockedShots+1
        state.writeLog("FIRE BLOQUEADO: botao TIRO solto")
        state.cancelNative(tool)
        return false,true
    end
    if touch then touch.fired=touch.fired+1 end
    state.lastFire=os.clock()
    state.shots=state.shots+1
    local source="indisponivel"
    if type(getcallingscript)=="function"then
        local ok,caller=pcall(getcallingscript)
        if ok and caller then source=caller.Name end
    end
    state.shotsBySource[source]=(state.shotsBySource[source]or 0)+1
    if state.raysSinceFire==0 then state.cachedShots=state.cachedShots+1 end
    if state.burst.active then
        local number=state.shots-state.burst.baseShots
        if type(args[3])=="string"then state.burst.ids[args[3]]=number end
        if typeof(args[1])=="Vector3"and typeof(args[2])=="Vector3"then
            state.writeLog(string.format("FIRE #%d via=%s src=%s raios=%d o=%s d=%s",number,via,source,state.raysSinceFire,coordinates(args[1]),coordinates(args[2])))
        end
    end
    state.raysSinceFire=0
    return true,true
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
            if method=="FireServer"then
                local args=table.pack(...)
                local allowed,handled=listener.routeRemote(object,args,"namecall")
                if not allowed then return end
                if not handled then return original(object,...)end
                local thread=coroutine.running()
                local previous=listener.forwardingThreads[thread]
                listener.forwardingThreads[thread]=true
                local results=table.pack(pcall(original,object,table.unpack(args,1,args.n)))
                listener.forwardingThreads[thread]=previous
                if not results[1]then error(results[2],0)end
                return table.unpack(results,2,results.n)
            elseif (listener.enabled or listener.burst.active or listener.analogGuard) and object == Workspace.CurrentCamera
                and (method == "ViewportPointToRay" or method == "ScreenPointToRay") and clientCaller() then
                -- Chama o metodo original antes de fazer consultas ao mundo, preservando
                -- o contexto de __namecall e todos os retornos alem do raio.
                local args = table.pack(...)
                local allowed, touch = listener.fireIntent()
                if allowed and listener.tool and listener.tool.Parent == player.Character then args = listener.touchRayArguments(args, touch, method) end
                local results = table.pack(original(object, table.unpack(args, 1, args.n)))
                if allowed and method=="ScreenPointToRay"then
                    local camera=Workspace.CurrentCamera
                    local ok,center=pcall(function()return camera.ViewportPointToRay(camera,camera.ViewportSize.X*0.5,camera.ViewportSize.Y*0.5,args[3]or 0)end)
                    if ok then results[1]=center end
                end
                listener.lastRayAt = os.clock()
                listener.raysSinceFire = listener.raysSinceFire + 1
                local ok, replacement = pcall(function()
                    local ray = results[1]
                    if not allowed or not listener.enabled or typeof(ray) ~= "Ray" or not listener.resolveShot then return nil end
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
            elseif listener.burst.active and not listener.resolvingThreads[coroutine.running()] and clientCaller() then
                if method == "Raycast" and object == Workspace then
                    listener.burst.raycasts = listener.burst.raycasts + 1
                    if listener.burst.raycasts <= 8 then
                        local args = table.pack(...)
                        if typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then listener.writeLog("RAYCAST o=" .. coordinates(args[1]) .. " d=" .. coordinates(args[2])) end
                    end

                end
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

if controller.directInstalled then
    state.directReady=true
elseif state.hookReady and type(hookfunction)=="function"then
    local probe=Instance.new("RemoteEvent")
    local method=probe.FireServer
    local originalDirect
    local callback=function(object,...)
        local listener=controller.listener
        if listener and listener.active and listener.supportedGame and not listener.forwardingThreads[coroutine.running()]then
            local allowed=listener.routeRemote(object,table.pack(...),"direct")
            if not allowed then return end
        end
        return originalDirect(object,...)
    end
    local ok,result=pcall(hookfunction,method,closure(callback))
    if ok and type(result)=="function"then
        originalDirect=result
        controller.directInstalled,state.directReady=true,true
    end
    probe:Destroy()
end

if controller.recoilInstalled then
    state.recoilReady = true
elseif state.hookReady then
    local originalIndex
    local callback = function(object, property, value)
        local listener = controller.listener
        if property=="ManualActivationOnly"and listener and listener.active and listener.managed
            and object==listener.managed.tool and not listener.settingManual then
            listener.managed.desired=value
            return originalIndex(object,property,true)
        end
        if listener and listener.active and listener.burst.active and (property == "CFrame" or property == "CameraOffset" or property == "FieldOfView") then
            pcall(listener.observeWrite, object, property, value)
        end
        if property == "CFrame" and listener and listener.active and listener.supportedGame and listener.recoilEnabled
            and not listener.burst.active
            and object == Workspace.CurrentCamera and typeof(value) == "CFrame"
            and listener.tool and listener.tool.Parent == player.Character
            and os.clock() - listener.lastKickAt <= 0.05 and clientCaller() then
            local ok, replacement = pcall(function()
                local current = object.CFrame
                if (value.Position - current.Position).Magnitude > 0.02 then return nil end
                local _, angle = current.Rotation:ToObjectSpace(value.Rotation):ToAxisAngle()
                if angle < 0.00001 or angle > math.rad(2.25) then return nil end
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
    if not state.enabled then return unavailable(state.tool and "M16 pronta" or "Equipe a M16") end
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
        local ranked = {}
        for _, other in ipairs(Players:GetPlayers()) do
            local found, _, score = candidate(other, camera, origin, range, state.radius, true)
            if found then table.insert(ranked, {player=other,score=score}) end
        end
        table.sort(ranked, function(a,b) return a.score < b.score end)
        for _, entry in ipairs(ranked) do
            part, humanoid, distance, screen = candidate(entry.player, camera, origin, range, state.radius)
            if part then state.targetPlayer = entry.player; break end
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
local function performResolution(origin, isShot)
    local thread = coroutine.running()
    local previous = state.resolvingThreads[thread]
    state.resolvingThreads[thread] = true
    local results = table.pack(pcall(resolveTarget, origin, isShot))
    state.resolvingThreads[thread] = previous
    if not results[1] then error(results[2], 0) end
    return table.unpack(results, 2, results.n)
end
state.resolveShot = function(origin) return performResolution(origin, true) end

local function update()
    updateManualTool()
    performResolution(nil, false)
    resizePanel()
    status.Text = state.lastReason
    counter.Text = string.format("Raios: %d | tiros: %d | recuo: %d\nTorso: %d | toques bloqueados: %d | erros: %d", state.redirects, state.shots, state.recoilChanges, state.hitboxCount, state.blockedInputs, state.errors)
    ring.Visible = state.showFov and state.enabled and state.supportedGame and state.hookReady
    dot.Visible = state.showFov and state.eligible
    ringStroke.Color = state.eligible and Color3.fromRGB(224, 228, 237) or Color3.fromRGB(127, 134, 149)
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
    state.hitboxSize = math.max(2, state.hitboxSize - 1)
    updateHitboxes(); refreshControls(); update()
end)
connect(hitboxUp.Activated, function()
    state.hitboxSize = math.min(20, state.hitboxSize + 1)
    updateHitboxes(); refreshControls(); update()
end)
connect(showHitboxButton.Activated, function()
    state.showHitbox = not state.showHitbox
    updateHitboxes(); refreshControls(); update()
end)
connect(fovButton.Activated, function() state.showFov = not state.showFov; refreshControls(); update() end)
connect(combatTab.Activated, function() selectTab("Mira") end)
connect(settingsTab.Activated, function() selectTab("Ajustes") end)
connect(inputButton.Activated, function()
    refreshInputBindings(); refreshControls(); update()
    status.Text = state.inputStatus
end)
connect(burstButton.Activated, function()
    if state.burst.active then return end
    if not weapon() then status.Text = "Equipe a M16 antes de gravar."; return end
    local burst = {active=true,started=os.clock(),baseShots=state.shots,lines={},cameraGroups={},ids={},raycasts=0,hits=0,frames=0,peakAngle=0,previousMinimized=state.minimized}
    state.burst = burst
    state.minimized = true
    extra.Visible = false
    minimizeButton.Text = "+"
    title.Text = "Gravando 6s: segure tiro"
    resizePanel()
    task.delay(6, function()
        if not state.active or state.burst ~= burst then return end
        burst.active = false
        state.minimized = burst.previousMinimized
        extra.Visible = not state.minimized
        minimizeButton.Text = state.minimized and "+" or "-"
        title.Text = "M16"
        resizePanel()
        refreshControls()
        status.Text = "Gravacao concluida. Toque COPIAR STATUS."
    end)
end)
connect(copyButton.Activated, function()
    local report = {
        "CM M16 v5 | PlaceId=" .. tostring(game.PlaceId),
        "Aim=" .. tostring(state.enabled) .. " FOV=" .. state.radius .. " torso=" .. tostring(not state.head),
        "Previsao=" .. tostring(state.prediction) .. " aliados=" .. tostring(state.teamCheck),
        "Hitbox=" .. tostring(state.hitboxEnabled) .. " torso_studs=" .. state.hitboxSize .. " quantidade=" .. state.hitboxCount,
        "Recuo=" .. tostring(state.recoilEnabled) .. " captura=" .. tostring(state.recoilReady) .. " correcoes=" .. state.recoilChanges,
        "Raios=" .. state.redirects .. " tiros=" .. state.shots .. " consultas-no-tiro=" .. state.resolutions .. " sem-alvo=" .. state.misses .. " erros=" .. state.errors,
        "Arma=" .. (state.tool and state.tool.Name or "nenhuma"), state.lastReason,
        "Analogico=" .. tostring(state.analogGuard) .. " callbacks=" .. state.inputBindingCount .. " bloqueados=" .. state.blockedInputs,
        "Tiros_bloqueados=" .. state.blockedShots .. " impactos_bloqueados=" .. state.blockedHits .. " coordenadas_corrigidas=" .. state.correctedTouchRays,
        "Botao="..tostring(state.buttonPressed).." pressoes="..state.presses.." ativacoes="..state.activations.." manual="..tostring(state.managed~=nil),
        "FireServer_direto="..tostring(state.directReady).." chamadas_diretas="..state.directCalls,
        state.inputStatus,
        "Disparos_sem_novo_raio=" .. state.cachedShots .. " (pode indicar direcao reutilizada; nao indica acerto)",
    }
    for source,count in pairs(state.shotsBySource)do table.insert(report,"Origem_tiros "..source.."="..count)end
    if state.burst.started then
        table.insert(report, "\nRAJADA 6s | recuo suspenso durante a coleta")
        table.insert(report, string.format("frames=%d pico_delta_camera_graus=%.3f raycasts=%d impactos_reportados=%d", state.burst.frames, state.burst.peakAngle, state.burst.raycasts, state.burst.hits))
        for _, line in ipairs(state.burst.lines) do table.insert(report, line) end
        for name, group in pairs(state.burst.cameraGroups) do
            table.insert(report, string.format("CAMERA %s n=%d max_graus=%.3f max_mov=%.3f", name, group.count, group.angle, group.displacement))
            for _, line in ipairs(group.samples) do table.insert(report, "  " .. line) end
        end
    end
    local text = table.concat(report, "\n")
    local clipboard = type(setclipboard) == "function" and setclipboard or (type(toclipboard) == "function" and toclipboard or nil)
    if clipboard and pcall(clipboard, text) then
        status.Text = "Status copiado. Cole na conversa."
    else
        if not state.reportBox then
            state.reportBox = create("TextBox", {
                Position=UDim2.fromOffset(10, 304), Size=UDim2.new(1, -20, 0, 320),
                BackgroundColor3=Color3.fromRGB(16, 19, 28), TextColor3=Color3.fromRGB(235, 240, 248),
                MultiLine=true, ClearTextOnFocus=false, TextWrapped=true,
                TextXAlignment=Enum.TextXAlignment.Left, TextYAlignment=Enum.TextYAlignment.Top,
                Font=Enum.Font.Code, TextSize=11, ZIndex=7,
            }, settings)
        end
        state.reportBox.Text = text
        settings.Size = UDim2.new(1, 0, 0, 628)
        selectTab("Ajustes")
        extra.CanvasPosition = Vector2.new(0, 304)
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
connect(pill.Activated, function()
    state.minimized = false
    extra.Visible = true
    resizePanel()
end)
connect(fireButton.InputBegan,state.beginFire)
connect(fireButton.InputEnded,state.endFire)
local okEnded,endedSignal=pcall(function()return UIS.InputEnded end)
if okEnded and endedSignal then connect(endedSignal,state.endFire)end
local okFocus,focusSignal=pcall(function()return UIS.WindowFocusReleased end)
if okFocus and focusSignal then connect(focusSignal,function()state.endFire()end)end
local function stop()
    if not state.active then return end
    releaseManaged()
    state.active, state.enabled, state.eligible = false, false, false
    if controller.listener == state then controller.listener = nil end
    for _, connection in ipairs(state.connections) do connection:Disconnect() end
    for _, binding in ipairs(state.inputBindings) do
        binding.replacement:Disconnect()
        if knownGunOwner(binding.owner)then pcall(function() binding.original:Enable() end) end
    end
    state.inputBindings = {}
    restoreAllHitboxes()
    gui:Destroy()
    -- O hook fica inerte para preservar outros hooks na cadeia. Reentrar no jogo o remove.
end
state.stop = stop
connect(closeButton.Activated, stop)
connect(gui.Destroying, stop)
local elapsed, hitboxElapsed, inputElapsed = 0, 0, 0
connect(RunService.Heartbeat, function(dt)
    elapsed = elapsed + dt
    hitboxElapsed = hitboxElapsed + dt
    inputElapsed = inputElapsed + dt
    if state.burst.active and Workspace.CurrentCamera then
        local current = Workspace.CurrentCamera.CFrame
        if state.burst.previousCamera then
            local _, angle = state.burst.previousCamera.Rotation:ToObjectSpace(current.Rotation):ToAxisAngle()
            state.burst.peakAngle = math.max(state.burst.peakAngle, math.deg(angle))
        end
        state.burst.previousCamera = current
        state.burst.frames = state.burst.frames + 1
    end
    if hitboxElapsed >= 0.15 then hitboxElapsed = 0; updateHitboxes() end
    if inputElapsed >= 1 then inputElapsed = 0; refreshInputBindings(); refreshControls() end
    if elapsed >= 0.06 then elapsed = 0; update() end
end)
refreshInputBindings()
selectTab("Mira")
refreshControls()
update()
