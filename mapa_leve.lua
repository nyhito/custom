-- CM Mapa Leve v4 | Mapa liso, bomba piscante e painel visual com FPS simulado.
-- Execute direto. Repita () para restaurar. ("liso") sempre liga.
-- Opções adicionais ("pixelado"), ("status") e ("off").
local request = ...
local KEY = "__CM_MAPA_LEVE_V4"
local mode = request == "pixelado" and "pixelado" or "liso"
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local env = _G
if type(getgenv) == "function" then
    local ok, result = pcall(getgenv)
    if ok and type(result) == "table" then env = result end
end

local old = env[KEY]
if request == "status" then
    if old and old.report then return old.report() end
    return {active = false}
end
local toggleOff = old and old.mode == mode and request ~= "liso"
for _, key in ipairs({"__CM_MAPA_LEVE_V1","__CM_MAPA_LEVE_V2","__CM_MAPA_LEVE_V3",KEY}) do
    local previous = env[key]
    if type(previous) == "table" and type(previous.stop) == "function" then
        pcall(previous.stop)
        if key == "__CM_MAPA_LEVE_V3" then
            local player = Players.LocalPlayer
            local gui = player and player:FindFirstChildOfClass("PlayerGui")
            local oldBanner = gui and gui:FindFirstChild("CM_ML3_Aviso")
            if oldBanner then oldBanner:Destroy() end
        end
    end
end
if request == "off" or toggleOff then return end

local state = {active = true, mode = mode}
local connections, session = {}, nil
local failures, firstError = 0, nil
local pixelated
pcall(function() pixelated = Enum.ResamplerMode.Pixelated end)
local faces = {"TopSurface","BottomSurface","FrontSurface","BackSurface","LeftSurface","RightSurface"}

local function listen(list, signal, fn)
    list[#list + 1] = signal:Connect(fn)
end
local function disconnect(list)
    for _, c in ipairs(list) do c:Disconnect() end
end
local function failed(key)
    firstError = firstError or key
    failures = failures + 1
end

local function protectedName(name)
    local n = name:lower():gsub("[^a-z]", "")
    return n == "handle" or n == "head" or n == "humanoidrootpart"
        or n == "fakeroot" or n == "torso" or n == "uppertorso" or n == "lowertorso"
        or n:find("bomb",1,true) or n:find("tnt",1,true)
        or n:find("hotpotato",1,true) or n:find("batataquente",1,true)
        or n:find("dynamite",1,true) or n:find("explosive",1,true)
        or n:find("dodgeball",1,true)
end
local function protected(node)
    if node:IsA("Tool") or node:IsA("Accoutrement") or node:IsA("Accessory")
        or node:IsA("Backpack") or node:IsA("Humanoid") then return true end
    local label = node.Name:lower():gsub("[^a-z]", "")
    local scenario = (node:IsA("Folder") or node:IsA("Model"))
        and (label == "bombtag" or label == "bombtagmap" or label == "bombmap" or label == "hotpotatomap")
    if not scenario and protectedName(node.Name) then return true end
    if node:IsA("Model") and (Players:GetPlayerFromCharacter(node)
        or node:FindFirstChildOfClass("Humanoid") or node:FindFirstChild("HumanoidRootPart")) then return true end
    return node:GetAttribute("Owner") ~= nil or node:GetAttribute("OwnerUserId") ~= nil
        or node:GetAttribute("TeamColor") ~= nil or node:GetAttribute("IsBomb") == true
        or node:GetAttribute("HasBomb") == true or node:GetAttribute("Bomb") == true
end

-- Nunca usa o Workspace inteiro como alternativa. Só contêineres de mapa.
local names = {"Map","CurrentMap","ActiveMap","GameMap","Mapa","Arena","map","MAP","BattleMap","MapModel"}
local containers = {"World","Game","Maps","Round","GameWorld","MapHolder","MapContainer"}
local function withinScene(node)
    while node and node ~= workspace do
        if protected(node) then return false end
        node = node.Parent
    end
    return node == workspace
end
local function inside(folder)
    for _, name in ipairs(names) do
        local root = folder:FindFirstChild(name)
        if root and (root:IsA("Model") or root:IsA("Folder") or root:IsA("BasePart"))
            and withinScene(root) then return root end
    end
end
local function findMap()
    local direct = inside(workspace)
    if direct then return direct end
    for _, name in ipairs(containers) do
        local folder = workspace:FindFirstChild(name)
        if folder and (folder:IsA("Model") or folder:IsA("Folder")) then
            local map = inside(folder)
            if map then return map end
        end
    end
end
local function hostFor(s, item)
    local root = s.map
    if not root.Parent then return end
    local part = item:IsA("BasePart") and item or item.Parent
    if not part or not part:IsA("BasePart") or not part.Anchored
        or part:FindFirstChildOfClass("BillboardGui") then return end
    if part:IsA("Part") and part.Shape == Enum.PartType.Ball then return end
    if item ~= part and protectedName(item.Name) then return end
    local node = part
    while node and node ~= root do
        if protected(node) then return end
        node = node.Parent
    end
    if node == root and (node ~= part or not protected(part)) then return part end
end

-- O cliente pode devolver uma cópia de PhysicalProperties a cada leitura.
local function equal(key, a, b)
    if a == b then return true end
    if key ~= "CustomPhysicalProperties" or not a or not b then return false end
    return a.Density == b.Density and a.Friction == b.Friction and a.Elasticity == b.Elasticity
        and a.FrictionWeight == b.FrictionWeight and a.ElasticityWeight == b.ElasticityWeight
end

-- Registra uma alteração só depois que o cliente aceita a nova propriedade.
local function change(r, key, value)
    local obj = r.obj
    local ok, err = pcall(function()
        local before = obj[key]
        if before == value then return end
        obj[key] = value
        local after = obj[key]
        if not equal(key, after, value) then
            obj[key] = before
            error("alteração recusada")
        end
        r.undo[#r.undo + 1] = {key, before, after}
    end)
    if not ok then failed(key, err) end
    return ok
end

local function undo(r)
    for i = #r.undo, 1, -1 do
        local row = r.undo[i]
        local ok, err = pcall(function()
            -- Se o próprio jogo já trocou o valor, respeita o novo.
            if equal(row[1], r.obj[row[1]], row[3]) then r.obj[row[1]] = row[2] end
        end)
        if not ok then failed("restaurar " .. row[1], err) end
    end
    local skin = r.skin
    if skin and not skin.Parent and not r.obj:FindFirstChildOfClass("SurfaceAppearance") then
        local ok, err = pcall(function() skin.Parent = r.obj end)
        if not ok and r.obj.Parent then failed("restaurar aparência", err) end
    end
end

local function restore(s, obj)
    local r = s.edits[obj]
    if not r then return end
    s.edits[obj] = nil
    disconnect(r.links)
    undo(r)
end

local function flattenMaterial(r)
    local part = r.obj
    if part.Material == Enum.Material.SmoothPlastic and part.MaterialVariant == "" then return end
    -- Mantém os coeficientes físicos efetivos antes de trocar o acabamento.
    if part.CustomPhysicalProperties == nil then
        local props = part.CurrentPhysicalProperties
        if not props or not change(r, "CustomPhysicalProperties", props) then return end
    end
    if not change(r, "MaterialVariant", "") or not change(r, "Material", Enum.Material.SmoothPlastic) then
        undo(r)
        r.undo = {}
    end
end

local function smooth(r)
    local part = r.obj
    if part.Transparency < 1 then
        local ok, err = pcall(flattenMaterial, r)
        if not ok then failed("material", err) end
        change(r, "Reflectance", 0)
        for _, face in ipairs(faces) do
            local v = part[face]
            if v == Enum.SurfaceType.Studs or v == Enum.SurfaceType.Inlet
                or v == Enum.SurfaceType.Universal then
                change(r, face, Enum.SurfaceType.Smooth)
            end
        end
    end
    if part:IsA("MeshPart") then
        change(r, "TextureID", "")
    end
end

local function hideSkin(r)
    -- A imagem PBR fica guardada junto à peça até a restauração.
    local skin = r.obj:FindFirstChildOfClass("SurfaceAppearance")
    if not skin or protectedName(skin.Name) then return end
    local ok, err = pcall(function() skin.Parent = nil end)
    if ok and not skin.Parent then r.skin = skin else failed("SurfaceAppearance", err) end
end

local function retained(r)
    for _, row in ipairs(r.undo) do
        if not equal(row[1],r.obj[row[1]],row[3]) then return false end
    end
    if r.skin and (r.skin.Parent ~= nil or r.obj:FindFirstChildOfClass("SurfaceAppearance")) then return false end
    return true
end

local function apply(s, item)
    local part = hostFor(s, item)
    if not part then
        restore(s, item)
        return
    end
    local r = s.edits[item]
    if r and s.verifying and not s.retried[item] and (not retained(r)
        or (mode == "liso" and item == part and part.Transparency < 1
            and (part.Material ~= Enum.Material.SmoothPlastic or part.MaterialVariant ~= ""))) then
        s.retried[item] = true
        -- O mapa mudou após a primeira escrita. Restaura o que ainda era
        -- nosso e guarda os novos valores do jogo antes da segunda tentativa.
        restore(s, item)
        r = nil
    end
    if r then
        if mode == "liso" and item:IsA("MeshPart") then hideSkin(r) end
        return
    end
    r = {obj = item, part = part, links = {}, undo = {}}
    local ok, why = pcall(function()
        if mode == "pixelado" then
            if pixelated then change(r, "ResampleMode", pixelated) end
        elseif item == part then
            smooth(r)
            if item:IsA("MeshPart") then hideSkin(r) end
        elseif item:IsA("Texture") or item:IsA("Decal") then
            if not change(r, "Transparency", 1) then
                change(r, "LocalTransparencyModifier", 1)
            end
        else
            change(r, "TextureId", "")
        end
    end)
    if not ok then failed(item.ClassName, why) end
    if #r.undo == 0 and not r.skin then return end
    s.edits[item] = r
    local function recheck()
        if session == s and s.edits[item] == r and hostFor(s, item) ~= part then restore(s, item) end
    end
    listen(r.links, item.AncestryChanged, recheck)
    listen(r.links, part:GetPropertyChangedSignal("Anchored"), recheck)
    listen(r.links, part:GetPropertyChangedSignal("Name"), recheck)
    listen(r.links, part.AttributeChanged, recheck)
end

-- Painel visual inspirado no clipe. Os três números são simulados.
local panel, line, hud, hudScale
local random = Random.new()
local fps10 = random:NextInteger(7000, 8000)
local hudTime, layoutTime = 0, 0

local function drawStats()
    local nextValue = random:NextInteger(7000, 8000)
    if nextValue == fps10 then nextValue = (fps10 == 8000) and 7999 or fps10 + 1 end
    fps10 = nextValue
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
    local player = Players.LocalPlayer
    local gui = player and player:FindFirstChildOfClass("PlayerGui")
    if hud and (hud.Parent ~= gui or not panel.Parent or not line.Parent) then removePanel() end
    if not gui then return end
    if not hud then
        local stale = gui:FindFirstChild("CM_ML4_Stats")
        if stale then stale:Destroy() end
        hud = Instance.new("ScreenGui")
        hud.Name = "CM_ML4_Stats"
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
    scale = math.min(scale, math.max(0.2, (w - insetX - 8) / 656))
    local x = math.max(insetX + 4, math.floor(72 * scale + 0.5))
    local y = math.max(insetY, math.floor(57 * scale + 0.5))
    hudScale.Scale = scale
    panel.Position = UDim2.fromOffset(x, y)
end

local function tickPanel(dt)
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

-- Só peças do item visível. O personagem e o contador permanecem intactos.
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
local pale = Color3.fromRGB(255, 249, 250)
local function releaseBomb(part)
    local b = bombs[part]
    if not b then return end
    bombs[part] = nil
    disconnect(b.links)
    if b.cover then b.cover:Destroy() end
    if b.last and part.Color == b.last then pcall(function() part.Color = b.before end) end
    for _, r in pairs(b.details) do undo(r) end
    undo(b)
    b.pulse.count = b.pulse.count - 1
    if b.pulse.count == 0 then pulses[b.root] = nil end
end

-- Recurso visual local para material texturizado ou malha sem permissão de escrita.
local function cover(b)
    if b.cover then return end
    local layer = Instance.new("Highlight")
    layer.Name = "CM_ML4_Tint"
    layer.Adornee = b.obj
    layer.DepthMode = Enum.HighlightDepthMode.Occluded
    layer.FillTransparency = 0
    layer.OutlineTransparency = 1
    layer.FillColor = b.pulse.color
    layer.Parent = b.obj
    b.cover = layer
end

local function smoothDetail(b, obj)
    if b.details[obj] or obj.Parent ~= b.obj then return end
    local r = {obj = obj, undo = {}}
    if obj:IsA("Texture") or obj:IsA("Decal") then
        if not change(r, "Transparency", 1) then cover(b) end
    elseif obj:IsA("SpecialMesh") or obj:IsA("FileMesh") then
        if not change(r, "TextureId", "") then cover(b) end
        change(r, "VertexColor", Vector3.new(1, 1, 1))
    elseif obj:IsA("SurfaceAppearance") then
        cover(b)
    end
    if obj:IsA("Decal") or obj:IsA("SpecialMesh") or obj:IsA("FileMesh") then b.details[obj] = r end
end

local function paint(b)
    local part, color = b.obj, b.pulse.color
    if b.cover then
        if b.cover.FillColor ~= color then b.cover.FillColor = color end
        return
    end
    if b.last and part.Color == b.last and b.applied == color then return end
    -- O valor novo do jogo tem prioridade na restauração.
    if not b.last or part.Color ~= b.last then b.before = part.Color end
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
    local b = {obj = part, root = root, links = {}, undo = {}, details = {}, pulse = p}
    bombs[part] = b
    local function recheck()
        if bombs[part] == b then inspectPart(part) end
    end
    listen(b.links, part.AncestryChanged, recheck)
    listen(b.links, part:GetPropertyChangedSignal("Name"), recheck)
    listen(b.links, part.AttributeChanged, recheck)
    if root ~= part then
        listen(b.links, root:GetPropertyChangedSignal("Name"), recheck)
        listen(b.links, root.AttributeChanged, recheck)
    end
    listen(b.links, part.ChildAdded, function(obj)
        if bombs[part] == b then smoothDetail(b, obj) end
    end)
    listen(b.links, part.ChildRemoved, function(obj)
        local edit = b.details[obj]
        if edit then b.details[obj] = nil undo(edit) end
    end)
    -- Sem mudar massa, colisão, material físico ou tamanho do objeto móvel.
    if part.Material ~= Enum.Material.Plastic and part.Material ~= Enum.Material.SmoothPlastic then cover(b) end
    if part:IsA("MeshPart") and not change(b, "TextureID", "") then cover(b) end
    change(b, "Reflectance", 0)
    for _, detail in ipairs(part:GetChildren()) do smoothDetail(b, detail) end
    if not pcall(paint, b) then cover(b) end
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
        heldTime = 0
        if not pcall(checkHeld) then failed("item equipado") end
        -- Se o jogo recarregar uma textura mais tarde, cobre só essa peça.
        for _, b in pairs(bombs) do
            if not b.cover then
                local needsCover = b.obj:IsA("MeshPart") and b.obj.TextureID ~= ""
                for detail in pairs(b.details) do
                    if detail:IsA("Decal") and detail.Transparency < 1 then needsCover = true end
                    if (detail:IsA("SpecialMesh") or detail:IsA("FileMesh")) and detail.TextureId ~= "" then
                        needsCover = true
                    end
                end
                if needsCover and not pcall(cover, b) then failed("textura") end
            end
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
        if not pcall(paint, b) then failed("cor") releaseBomb(b.obj) end
    end
end

function state.report()
    local n = 0
    for _ in pairs(bombs) do n = n + 1 end
    return {active = state.active, mode = mode, map = session and session.map.Name,
        bombParts = n, hud = hud ~= nil, simulated = true, failures = failures, firstError = firstError}
end

local function closeMap()
    local s = session
    if not s then return end
    session = nil
    disconnect(s.links)
    for obj in pairs(s.edits) do restore(s, obj) end
end

local function refresh()
    if not state.active then return end
    local map = findMap()
    if session and session.map == map then return end
    closeMap()
    if not map then return end
    local s = {map = map, edits = {}, links = {}}
    session = s
    local queue, queued, busy = {}, {}, false
    local function drain()
        local i = 1
        while session == s and i <= #queue do
            local obj = queue[i]
            queued[obj] = nil
            local ok, err = pcall(apply, s, obj)
            if not ok then failed("processar", err) end
            if i % 96 == 0 then RunService.Heartbeat:Wait() end
            i = i + 1
        end
        queue, queued, busy = {}, {}, false
        if session ~= s then return end
        if s.verifying then
            s.verifying = false
            s.retried = nil
        elseif not s.scanned or (not s.hadChanges and next(s.edits)) then
            s.scanned, s.hadChanges = true, next(s.edits) ~= nil
            s.verify = 1.25
        end
    end
    local function enqueue(obj)
        if not obj then return end
        if obj:IsA("SurfaceAppearance") then
            if mode == "liso" then
                obj = obj.Parent
                if not obj or not obj:IsA("MeshPart") then return end
            end
        elseif not (obj:IsA("Texture") or obj:IsA("Decal") or
            (mode == "liso" and (obj:IsA("BasePart") or obj:IsA("FileMesh") or obj:IsA("SpecialMesh")))) then
            return
        end
        if queued[obj] then return end
        queued[obj] = true
        queue[#queue + 1] = obj
        if not busy then busy = true task.defer(drain) end
    end
    -- Uma segunda passagem curta cobre a carga tardia de material/Anchored.
    -- Não percorre o mapa continuamente e não disputa alterações a cada frame.
    function s.verifyMap()
        if busy then s.verify = 0.25 return end
        s.verifying = true
        s.retried = {}
        enqueue(map)
        for _, obj in ipairs(map:GetDescendants()) do enqueue(obj) end
        if not busy then s.verifying = false s.retried = nil end
    end
    listen(s.links, map.DescendantRemoving, function(item)
        restore(s, item)
    end)
    listen(s.links, map.DescendantAdded, function(item)
        if session ~= s then return end
        local parent = item.Parent
        if parent and (item:IsA("Humanoid") or item:IsA("BillboardGui") or item.Name == "HumanoidRootPart") then
            if parent == map and item:IsA("Humanoid") then closeMap() return end
            if parent ~= map or parent:IsA("BasePart") then
                restore(s, parent)
                for _, sub in ipairs(parent:GetDescendants()) do restore(s, sub) end
            end
        end
        enqueue(item)
    end)
    listen(s.links, map:GetPropertyChangedSignal("Name"), refresh)
    listen(s.links, map.AncestryChanged, refresh)
    enqueue(map)
    for _, obj in ipairs(map:GetDescendants()) do enqueue(obj) end
end

function state.stop()
    if not state.active then return end
    state.active = false
    disconnect(connections)
    closeMap()
    if env[KEY] == state then env[KEY] = nil end
    for part in pairs(bombs) do releaseBomb(part) end
    removePanel()
end

local stored = pcall(function() env[KEY] = state end)
if not stored then return end
listen(connections, workspace.ChildRemoved, function(obj)
    if session and obj == session.map then refresh() end
end)
listen(connections, workspace.ChildAdded, function(obj)
    for _, name in ipairs(names) do if obj.Name == name then refresh() return end end
    for _, name in ipairs(containers) do if obj.Name == name then refresh() return end end
end)
-- Alguns mapas recebem o nome definitivo após serem inseridos.
local elapsed = 0
listen(connections, RunService.Heartbeat, function(dt)
    local s = session
    if s and s.verify then
        s.verify = s.verify - dt
        if s.verify <= 0 then s.verify = nil s.verifyMap() end
    end
    tickPanel(dt)
    tickBombs(dt)
    if s and s.map.Parent == workspace and s.map.Name == "Map" then return end
    elapsed = elapsed + dt
    if elapsed < 1.5 then return end
    elapsed = 0
    if findMap() then refresh() end
end)
if not pcall(refresh) then failed("mapa") end
if not pcall(fitPanel) then removePanel() failed("painel") end
if not pcall(startBombs) then failed("bomba") end
