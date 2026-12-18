-- CM Bomba | BUILD=BOMBA-20261218-D | Sem menu; mapa original.
-- Executar: 1) bomba + FPS; 2) só bomba; 3) desliga tudo; depois repete.
-- Os números de FPS/ms/% são apenas visuais, simulados.
local request = ...
local KEY = "__CM_BOMBA_PAINEL_ORIGINAL"
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local env = _G
if type(getgenv) == "function" then
    local ok, result = pcall(getgenv)
    if ok and type(result) == "table" then env = result end
end
local old = env[KEY]
if request == "status" then
    if type(old) == "table" and type(old.report) == "function" then return old.report() end
    return {active = false}
end
if request == nil and type(old) == "table" and old.active and old.cycleVersion == 3 then
    if old.hudEnabled then old.hideFPS() else old.stop() end
    return old
end
local failures, firstError = 0, nil
local state = {active = true, hudEnabled = true, cycleVersion = 3}
local connections = {}
local function listen(list, signal, fn)
    list[#list + 1] = signal:Connect(fn)
end
local function disconnect(list)
    for _, c in ipairs(list) do c:Disconnect() end
end
local function failed(key, detail)
    firstError = firstError or (detail and (key .. ": " .. tostring(detail)) or key)
    failures = failures + 1
end

for _, key in ipairs({"__CM_MAPA_LEVE_V1", "__CM_MAPA_LEVE_V2", "__CM_MAPA_LEVE_V3",
    "__CM_MAPA_LEVE_V4", "__CM_MAPA_LEVE_V5", KEY}) do
    local previous = env[key]
    if type(previous) == "table" and type(previous.stop) == "function" then
        if not pcall(previous.stop) then failed("restaurar versão anterior") end
    end
end
local player = Players.LocalPlayer
local gui = player and player:FindFirstChildOfClass("PlayerGui")
local banner = gui and gui:FindFirstChild("CM_ML3_Aviso")
if banner then banner:Destroy() end
if request == "off" then return end

-- Painel visual inspirado no clipe. Os três números são simulados.
local panel, line, hud, hudScale
local random = Random.new()
local fps10
local hudTime, layoutTime = 0, 0

local function drawStats()
    -- 82% entre 470 e 490, 10% abaixo e 8% acima.
    local roll = random:NextInteger(1, 100)
    local low, high = 4700, 4900
    if roll > 92 then
        low, high = 4901, 5000
    elseif roll > 82 then
        low, high = 4000, 4699
    end
    local value = random:NextInteger(low, high)
    if value == fps10 then value = (value == high) and low or value + 1 end
    fps10 = value
    local fps = fps10 / 10
    local ms = random:NextInteger(6, 16) / 100
    if random:NextInteger(1, 9) == 1 then ms = random:NextInteger(17, 30) / 100 end
    local portion = math.floor(fps * ms / 10 + 0.5)
    line.Text = string.format('<font color="#BDBDBD">FPS:</font> %.1f/s %.1f msec %d%%', fps, ms, portion)
end

local function removePanel()
    if hud then hud:Destroy() end
    panel, line, hud, hudScale = nil, nil, nil, nil
end

local function fitPanel()
    if not state.hudEnabled then return end
    local player = Players.LocalPlayer
    local gui = player and player:FindFirstChildOfClass("PlayerGui")
    if hud and (hud.Parent ~= gui or not panel.Parent or not line.Parent) then removePanel() end
    if not gui then return end
    if not hud then
        local stale = gui:FindFirstChild("CM_BombaPainel_Stats")
        if stale then stale:Destroy() end
        hud = Instance.new("ScreenGui")
        hud.Name = "CM_BombaPainel_Stats"
        hud.ResetOnSpawn = false
        hud.DisplayOrder = 30
        hud.IgnoreGuiInset = true
        pcall(function() hud.ScreenInsets = Enum.ScreenInsets.None end)

        panel = Instance.new("Frame")
        panel.Name = "Stats"
        panel.Size = UDim2.fromOffset(584, 65)
        panel.BackgroundColor3 = Color3.fromRGB(12, 12, 12)
        panel.BackgroundTransparency = 0.34
        panel.BorderSizePixel = 0
        panel.Active = false
        panel.Parent = hud
        hudScale = Instance.new("UIScale")
        hudScale.Parent = panel

        line = Instance.new("TextLabel")
        line.Name = "FPS"
        line.Position = UDim2.fromOffset(8, 0)
        line.Size = UDim2.fromOffset(570, 26)
        line.BackgroundTransparency = 1
        line.Active = false
        line.AutoLocalize = false
        line.RichText = true
        line.TextColor3 = Color3.fromRGB(247, 247, 247)
        line.TextStrokeTransparency = 0.69
        line.TextXAlignment = Enum.TextXAlignment.Left
        line.Font = Enum.Font.Code
        line.TextSize = 24
        line.Parent = panel
        drawStats()
        hud.Parent = gui
    end
    local cam = workspace.CurrentCamera
    local size = cam and cam.ViewportSize
    local w, h = size and size.X or 1280, size and size.Y or 576
    if w < 2 or h < 2 then return end
    local insetX, insetY = 0, 0
    pcall(function()
        local tl = game:GetService("GuiService"):GetGuiInset()
        insetX, insetY = tl.X, tl.Y
    end)
    -- Mesmas proporções dos dois recortes, com margem para telas estreitas.
    local ratio = math.clamp((w / h - 1.25) / 0.9722, 0, 1)
    local scale = math.clamp((0.39 + 0.61 * ratio) * h / 576, 0.45, 1.35)
    scale = math.min(scale, math.max(0.2, (w - insetX - 8) / 672))
    local x = math.max(insetX + 4, math.floor(72 * scale + 0.5))
    x = x + math.floor(16 * scale + 0.5)
    local y = math.max(insetY, math.floor(57 * scale + 0.5))
    hudScale.Scale = scale
    panel.Position = UDim2.fromOffset(x, y)
end

local function tickPanel(dt)
    if not state.hudEnabled then return end
    layoutTime = layoutTime + dt
    if layoutTime >= 0.5 then
        layoutTime = 0
        local ok = pcall(fitPanel)
        if not ok then removePanel() failed("painel") end
    end
    hudTime = hudTime + dt
    if hudTime >= 0.1 then
        hudTime = hudTime % 0.1
        if line and line.Parent then drawStats() end
    end
end

local bombs, pulses = {}, {}
local aliases = {
    bomb=true, bomba=true, timebomb=true, timedbomb=true, hotbomb=true,
    bombtool=true, bombitem=true, bombmodel=true, bombtimer=true, bombhandle=true,
    tickingbomb=true, tickingtimebomb=true, dynamite=true, tnt=true,
    explosive=true, hotpotato=true, batataquente=true, bombarelogio=true,
}
local function marked(node)
    local key = node.Name:lower():gsub("[^a-z]", "")
    return aliases[key] or node:GetAttribute("IsBomb") == true or node:GetAttribute("Bomb") == true
end
local function findBombRoot(part)
    if not part:IsDescendantOf(workspace) then return end
    local node, root, tool = part, nil, nil
    local parent = part.Parent
    if parent and parent:IsA("Model") and (Players:GetPlayerFromCharacter(parent)
        or parent:FindFirstChildOfClass("Humanoid")) then
        -- Um atributo de posse em uma parte do avatar não identifica o item.
        local name = part.Name:lower():gsub("[^a-z]", "")
        if not aliases[name] and name ~= "handle" then return end
    end
    while node and node ~= workspace do
        if node:IsA("Accoutrement") or node:IsA("Accessory") or node:IsA("Backpack") then return end
        if node:IsA("Model") and (Players:GetPlayerFromCharacter(node)
            or node:FindFirstChildOfClass("Humanoid") or node:FindFirstChild("HumanoidRootPart")) then
            break
        end
        if node:IsA("Tool") then tool = node end
        if node:IsA("Tool") or node:IsA("BasePart") or node:IsA("Model") then
            if marked(node) then root = node end
        end
        if tool then break end
        node = node.Parent
    end
    if not root then return end
    -- Não confundir peças fixas do cenário com um item.
    if part.Anchored and not tool and not root:FindFirstChildWhichIsA("BillboardGui", true) then return end
    return root
end

local function remaining(p)
    local label = p.timer
    if not label or not label:IsDescendantOf(p.root) then
        p.timer = nil
        local board = p.root:FindFirstChildWhichIsA("BillboardGui", true)
        if not board then return end
        for _, obj in ipairs(board:GetDescendants()) do
            if obj:IsA("TextLabel") and obj.Text:find("%d") then
                p.timer = obj
                break
            end
        end
        label = p.timer
    end
    if label then
        local number = label.Text:gsub("<.->",""):gsub(",","."):match("%d+%.?%d*")
        return tonumber(number)
    end
end

local pink = Color3.fromRGB(255, 127, 150)
local pale = Color3.fromRGB(255, 55, 75)

-- Guarda um valor por propriedade. Atualizações do jogo são respeitadas ao restaurar.
local function change(r, key, value)
    local ok, err = pcall(function()
        local before = r.obj[key]
        if before == value then return end
        local row = r.props[key]
        local restore = before
        if row and before == row.applied then restore = row.before end
        r.obj[key] = value
        local applied = r.obj[key]
        if applied ~= value then
            r.obj[key] = before
            error("propriedade recusada: " .. key)
        end
        if not row then
            row = {key = key}
            r.props[key] = row
            r.order[#r.order + 1] = row
        end
        row.before, row.applied = restore, applied
    end)
    if not ok then failed(key, err) end
    return ok
end
local function undo(r)
    for i = #r.order, 1, -1 do
        local row = r.order[i]
        pcall(function()
            if r.obj[row.key] == row.applied then r.obj[row.key] = row.before end
        end)
    end
end
local function releaseBomb(part)
    local b = bombs[part]
    if not b then return end
    bombs[part] = nil
    disconnect(b.links)
    pcall(function()
        if b.last ~= nil and part.Color == b.last then part.Color = b.before end
    end)
    for _, detail in pairs(b.details) do undo(detail) end
    undo(b)
    b.pulse.count = b.pulse.count - 1
    if b.pulse.count == 0 then pulses[b.root] = nil end
end
local function smoothDetail(b, obj)
    if obj.Parent ~= b.obj then return end
    if not (obj:IsA("Texture") or obj:IsA("Decal") or obj:IsA("SpecialMesh")
        or obj:IsA("FileMesh") or obj:IsA("SurfaceAppearance")) then return end
    local r = b.details[obj]
    if not r then
        r = {obj = obj, props = {}, order = {}}
        b.details[obj] = r
    end
    if obj:IsA("Texture") or obj:IsA("Decal") then
        change(r, "Transparency", 1)
    elseif obj:IsA("SpecialMesh") or obj:IsA("FileMesh") then
        change(r, "TextureId", "")
        change(r, "VertexColor", Vector3.new(1, 1, 1))
    else
        -- PBR também é textura: retira temporariamente, sem destruir o objeto.
        change(r, "Parent", nil)
    end
end
local function smoothPart(b)
    local part = b.obj
    if part:IsA("MeshPart") then change(b, "TextureID", "") end
    -- Preserva as propriedades físicas ao trocar apenas a aparência do material.
    if part.Material ~= Enum.Material.SmoothPlastic then
        local preserved = true
        if part.CustomPhysicalProperties == nil then
            preserved = change(b, "CustomPhysicalProperties", part.CurrentPhysicalProperties)
        end
        if preserved then change(b, "Material", Enum.Material.SmoothPlastic) end
    end
    change(b, "MaterialVariant", "")
    change(b, "Reflectance", 0)
    for _, obj in ipairs(part:GetChildren()) do smoothDetail(b, obj) end
end
local function paint(b)
    local part, color = b.obj, b.pulse.color
    if b.last ~= nil and part.Color == b.last and b.applied == color then return end
    if b.last == nil or part.Color ~= b.last then b.before = part.Color end
    part.Color = color
    b.last, b.applied = part.Color, color
end
local function inspectPart(part)
    if not state.active then return end
    local root = findBombRoot(part)
    local prior = bombs[part]
    if prior and prior.root == root then return end
    if prior then releaseBomb(part) end
    if not root then return end
    local p = pulses[root]
    if not p then
        p = {root = root, count = 0, color = pink, phase = 0, step = 0.28, sample = 0}
        pulses[root] = p
    end
    p.count = p.count + 1
    local b = {obj = part, root = root, links = {}, pulse = p,
        props = {}, order = {}, details = {}}
    bombs[part] = b
    local function recheck()
        if state.active and bombs[part] == b then inspectPart(part) end
    end
    listen(b.links, part.AncestryChanged, recheck)
    listen(b.links, part:GetPropertyChangedSignal("Name"), recheck)
    listen(b.links, part.AttributeChanged, recheck)
    if root ~= part then
        listen(b.links, root:GetPropertyChangedSignal("Name"), recheck)
        listen(b.links, root.AttributeChanged, recheck)
    end
    listen(b.links, part.ChildAdded, function(obj)
        if state.active and bombs[part] == b then smoothDetail(b, obj) end
    end)
    smoothPart(b)
    if not pcall(paint, b) then releaseBomb(part) failed("cor") end
end

local function consider(part)
    if not part:IsA("BasePart") then return end
    if not pcall(inspectPart, part) then
        releaseBomb(part)
        failed("peça da bomba")
    end
end

local pending, scheduled = {}, false
local function scanAdded()
    if not state.active then return end
    local batch = pending
    pending, scheduled = {}, false
    for part in pairs(batch) do consider(part) end
end
local function added(obj)
    if not state.active or not obj.Parent then return end
    if obj:IsA("BillboardGui") then
        local parent = obj.Parent
        if parent and parent:IsA("BasePart") then obj = parent else return end
    end
    if not obj:IsA("BasePart") then return end
    if obj.Anchored and not marked(obj) and not (obj.Parent and marked(obj.Parent)) then return end
    pending[obj] = true
    if not scheduled then scheduled = true task.defer(scanAdded) end
end
local function startBombs()
    listen(connections, workspace.DescendantAdded, added)
    listen(connections, workspace.DescendantRemoving, function(obj)
        pending[obj] = nil
        if bombs[obj] then releaseBomb(obj) end
    end)
    -- O carregamento inicial é parcelado. Depois disso bastam as adições
    -- e a conferência dos itens equipados.
    task.defer(function()
        if not state.active then return end
        for i, obj in ipairs(workspace:GetDescendants()) do
            if not state.active then return end
            added(obj)
            if i % 512 == 0 then RunService.Heartbeat:Wait() end
        end
    end)
end

-- Reconfere somente os itens dos personagens para cobrir nomes tardios e trocas de dono.
local function checkHeld()
    for _, player in ipairs(Players:GetPlayers()) do
        local ch = player.Character
        if ch and ch.Parent then
            for _, item in ipairs(ch:GetChildren()) do
                if item:IsA("Tool") or (item:IsA("Model") and marked(item)) then
                    for _, obj in ipairs(item:GetDescendants()) do
                        if obj:IsA("BasePart") and not bombs[obj] then consider(obj) end
                    end
                elseif item:IsA("BasePart") and not bombs[item] and marked(item) then
                    consider(item)
                end
            end
        end
    end
end
local heldTime = 0
local function tickBombs(dt)
    heldTime = heldTime + dt
    if heldTime >= 0.5 then
        heldTime = heldTime % 0.5
        if not pcall(checkHeld) then failed("item equipado") end
        for _, b in pairs(bombs) do
            local ok, err = pcall(smoothPart, b)
            if not ok then failed("textura da bomba", err) end
        end
    end
    for _, p in pairs(pulses) do
        p.sample = p.sample - dt
        if p.sample <= 0 then
            p.sample = 0.15
            local ok, seconds = pcall(remaining, p)
            p.step = ok and seconds and math.clamp(seconds * 0.093, 0.18, 0.38) or 0.28
        end
        p.phase = (p.phase + dt / p.step) % 2
        p.color = p.phase < 1 and pink or pale
    end
    for _, b in pairs(bombs) do
        if not pcall(paint, b) then releaseBomb(b.obj) failed("cor") end
    end
end
function state.hideFPS()
    state.hudEnabled = false
    removePanel()
end
function state.report()
    local n = 0
    for _ in pairs(bombs) do n = n + 1 end
    return {active = state.active, stage = state.active and (state.hudEnabled and 1 or 2) or 0,
        hud = hud ~= nil, bombParts = n, build = "BOMBA-20261218-D", highlight = false,
        simulated = true, failures = failures, firstError = firstError}
end
function state.stop()
    if not state.active then return end
    state.active = false
    state.hudEnabled = false
    disconnect(connections)
    local parts = {}
    for part in pairs(bombs) do parts[#parts + 1] = part end
    for _, part in ipairs(parts) do releaseBomb(part) end
    pending = {}
    removePanel()
    if env[KEY] == state then env[KEY] = nil end
end
if not pcall(function() env[KEY] = state end) then return end
listen(connections, RunService.Heartbeat, function(dt)
    if not state.active then return end
    tickPanel(dt)
    tickBombs(dt)
end)
if not pcall(fitPanel) then removePanel() failed("painel") end
if not pcall(startBombs) then failed("bomba") end
return state
