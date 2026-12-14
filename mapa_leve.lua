-- CM Mapa Leve v3 | Cores originais e acabamento liso nas peças fixas do mapa.
-- Execute direto. Repita () para restaurar. ("liso") sempre liga.
-- Opções adicionais ("pixelado"), ("status") e ("off").
local request = ...
local TAG = "[CM Mapa Leve v3] "
local KEY = "__CM_MAPA_LEVE_V3"
local mode = request == "pixelado" and "pixelado" or "liso"
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local env = _G
if type(getgenv) == "function" then
    local ok, result = pcall(getgenv)
    if ok and type(result) == "table" then env = result end
end

-- Uma faixa temporária, sem capturar toques e sem depender do console.
local latest = 0
local function notice(message, attempt)
    if not attempt then
        latest = latest + 1
        print(TAG .. message)
    end
    local shown = pcall(function()
        local player = Players.LocalPlayer
        local gui = player and player:FindFirstChildOfClass("PlayerGui")
        assert(gui, "PlayerGui indisponível")
        local id = "CM_ML3_Aviso"
        local oldGui = gui:FindFirstChild(id)
        if oldGui then oldGui:Destroy() end
        local box = Instance.new("ScreenGui")
        box.Name = id
        box.DisplayOrder = 9000
        box.ResetOnSpawn = false
        local label = Instance.new("TextLabel")
        label.AnchorPoint = Vector2.new(0.5, 0)
        label.Position = UDim2.new(0.5, 0, 0, 8)
        label.Size = UDim2.new(0.92, 0, 0, 60)
        local bounds = Instance.new("UISizeConstraint")
        bounds.MaxSize = Vector2.new(420,60)
        bounds.Parent = label
        label.BackgroundColor3 = Color3.fromRGB(19,23,32)
        label.BackgroundTransparency = 0.07
        label.BorderSizePixel = 0
        label.TextColor3 = Color3.fromRGB(231,245,255)
        label.TextSize = 14
        label.Font = Enum.Font.GothamMedium
        label.TextWrapped = true
        label.Active = false
        label.Text = "MAPA LEVE  v3   •   " .. message
        label.Parent = box
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0,12)
        corner.Parent = label
        box.Parent = gui
        game:GetService("Debris"):AddItem(box, 7)
    end)
    if not shown then
        local sent = pcall(function()
            game:GetService("StarterGui"):SetCore("SendNotification",
                {Title="Mapa Leve v3", Text=message, Duration=7})
        end)
        -- Autoexec pode rodar antes da interface do jogador existir.
        if not sent and (attempt or 0) < 8 then
            local ticket = latest
            task.delay(1, function()
                if latest == ticket then notice(message, (attempt or 0) + 1) end
            end)
        end
    end
end

local old = env[KEY]
if request == "status" then
    if old and old.report then old.report() else notice("Desligado") end
    return
end
local toggleOff = old and old.mode == mode and request ~= "liso"
for _, key in ipairs({"__CM_MAPA_LEVE_V1","__CM_MAPA_LEVE_V2",KEY}) do
    local previous = env[key]
    if type(previous) == "table" and type(previous.stop) == "function" then
        local ok, why = pcall(previous.stop)
        if not ok then warn(TAG .. "Ao encerrar a versão anterior | " .. tostring(why)) end
    end
end
if request == "off" or toggleOff then
    if not old then notice("Desligado") end
    return
end
notice("Iniciando • " .. mode)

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
local function failed(key, why)
    firstError = firstError or key
    failures = failures + 1
    if failures <= 3 then warn(TAG .. key .. " | " .. tostring(why)) end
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
-- Uma pista do local real do piso se a cena estiver organizada de outro jeito.
-- A sondagem nunca autoriza editar um contêiner desconhecido.
local function floorHint()
    local ok, path = pcall(function()
        local avatar = Players.LocalPlayer.Character
        local anchor = avatar and avatar:FindFirstChild("HumanoidRootPart")
        if not anchor then return end
        local filter = RaycastParams.new()
        filter.FilterType = Enum.RaycastFilterType.Exclude
        filter.FilterDescendantsInstances = {avatar}
        local hit = workspace:Raycast(anchor.Position, Vector3.new(0, -120, 0), filter)
        if not hit or not withinScene(hit.Instance) then return end
        return hit.Instance:GetFullName():sub(1,62)
    end)
    return ok and path or nil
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
local function change(r, key, value, kind)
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
        r.undo[#r.undo + 1] = {key, before, after, kind}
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
        change(r, "Reflectance", 0, "brilho")
        for _, face in ipairs(faces) do
            local v = part[face]
            if v == Enum.SurfaceType.Studs or v == Enum.SurfaceType.Inlet
                or v == Enum.SurfaceType.Universal then
                change(r, face, Enum.SurfaceType.Smooth, "faces")
            end
        end
    end
    if part:IsA("MeshPart") then
        change(r, "TextureID", "", "malhas")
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
    s.checked[part] = true
    local r = s.edits[item]
    if r and s.verifying and not s.retried[item] and (not retained(r)
        or (mode == "liso" and item == part and part.Transparency < 1
            and (part.Material ~= Enum.Material.SmoothPlastic or part.MaterialVariant ~= ""))) then
        s.retried[item] = true
        -- O mapa mudou após a primeira escrita. Restaura o que ainda era
        -- nosso e guarda os novos valores do jogo antes da segunda tentativa.
        restore(s, item)
        s.reapplied = s.reapplied + 1
        r = nil
    end
    if r then
        if mode == "liso" and item:IsA("MeshPart") then hideSkin(r) end
        return
    end
    r = {obj = item, part = part, links = {}, undo = {}}
    local ok, why = pcall(function()
        if mode == "pixelado" then
            if pixelated then change(r, "ResampleMode", pixelated, "imagens") end
        elseif item == part then
            smooth(r)
            if item:IsA("MeshPart") then hideSkin(r) end
        elseif item:IsA("Texture") or item:IsA("Decal") then
            if not change(r, "Transparency", 1, "imagens") then
                change(r, "LocalTransparencyModifier", 1, "imagens")
            end
        else
            change(r, "TextureId", "", "malhas")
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

function state.report()
    local s = session
    if not s or not s.map.Parent then
        local hint = floorHint()
        notice("Aguardando mapa" .. (hint and ("\nPiso • " .. hint) or " • entre na rodada"))
        return
    end
    local count, materials, images, touched, lost = 0, 0, 0, 0, 0
    local seen = {}
    for part in pairs(s.checked) do
        if part.Parent and hostFor(s,part) then count = count + 1 end
    end
    for _, r in pairs(s.edits) do
        local ok, kept = pcall(retained, r)
        if ok and kept then
            if not seen[r.part] then
                seen[r.part] = true
                touched = touched + 1
            end
            if r.skin then images = images + 1 end
            local mat = false
            for _, row in ipairs(r.undo) do
                if row[4] == "imagens" or row[4] == "malhas" then images = images + 1 end
                if row[1] == "Material" or row[1] == "MaterialVariant" then mat = true end
            end
            if mat then materials = materials + 1 end
        else
            lost = lost + 1
        end
    end
    local place = s.map.Parent == workspace and "Workspace." .. s.map.Name
        or "Workspace." .. s.map.Parent.Name .. "." .. s.map.Name
    local label = mode == "liso" and "Liso" or "Pixelado"
    if count == 0 and touched == 0 then label = "Sem peças elegíveis"
    elseif touched == 0 and failures == 0 and lost == 0 then label = "Sem textura a alterar"
    elseif lost > 0 then label = "Mudanças desfeitas pelo jogo"
    elseif failures > 0 then label = "Falha em " .. (firstError or "aplicar") end
    notice(label .. " • " .. place .. "\n" .. touched .. "/" .. count
        .. " peças alteradas • " .. images .. " imagens • " .. failures .. " erros")
    print(TAG .. "materiais=" .. materials .. " reaplicados=" .. s.reapplied .. " revertidos=" .. lost)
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
    if not map then state.report() return end
    local s = {map = map, edits = {}, links = {}, checked = setmetatable({}, {__mode="k"}), reapplied = 0}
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
            s.confirm = 0.6
        elseif not s.reported or (not s.hadChanges and next(s.edits)) then
            s.reported, s.hadChanges = true, next(s.edits) ~= nil
            s.verify = 1.25
            state.report()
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
        if not busy then s.verifying = false state.report() end
    end
    listen(s.links, map.DescendantRemoving, function(item)
        s.checked[item] = nil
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
    if not busy then notice("Aguardando peças • " .. map.Name) end
end

function state.stop()
    if not state.active then return end
    state.active = false
    disconnect(connections)
    closeMap()
    if env[KEY] == state then env[KEY] = nil end
    notice("Desligado • erros registrados " .. failures)
end

local stored = pcall(function() env[KEY] = state end)
if not stored then notice("Não foi possível guardar o estado local") return end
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
    elseif s and s.confirm then
        s.confirm = s.confirm - dt
        if s.confirm <= 0 then s.confirm = nil state.report() end
    end
    if s and s.map.Parent == workspace and s.map.Name == "Map" then return end
    elapsed = elapsed + dt
    if elapsed < 1.5 then return end
    elapsed = 0
    if findMap() then refresh() end
end)
local success, problem = pcall(refresh)
if not success then
    state.stop()
    notice("Erro ao iniciar • " .. tostring(problem):sub(1,90))
end
