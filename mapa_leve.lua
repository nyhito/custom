-- CM Mapa Leve v2 | Visual local do cenário. Mesmo modo novamente restaura.
-- () ou ("liso") • ("pixelado") • ("status") • ("off")
local request = ...
local mode = request == "pixelado" and "pixelado" or "liso"
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TAG = "[CM Mapa Leve v2] "
local KEY = "__CM_MAPA_LEVE_V2"
local env = type(getgenv) == "function" and getgenv() or _G
local old = env[KEY]
if request == "status" then
    if old and old.report then old.report() else print(TAG .. "Desligado") end
    return
end
local v1 = env.__CM_MAPA_LEVE_V1
if type(v1) == "table" and type(v1.stop) == "function" then v1.stop() end
if old and old.stop then
    old.stop()
    if old.mode == mode then return end
end
if request == "off" then return end

local state = {active = true, mode = mode}
local connections, session = {}, nil
local failures = 0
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
local names = {"Map", "CurrentMap", "ActiveMap", "GameMap", "Mapa", "Arena", "map"}
local function findMap()
    for _, name in ipairs(names) do
        local root = workspace:FindFirstChild(name)
        if root and (root:IsA("Model") or root:IsA("Folder") or root:IsA("BasePart"))
            and not protected(root) then return root end
    end
end
local function hostFor(s, item)
    local root = s.map
    if root.Parent ~= workspace then return end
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
    if node == root then return part end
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

local function apply(s, item)
    local part = hostFor(s, item)
    if not part then return end
    local r = s.edits[item]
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
    if not s then print(TAG .. "Aguardando Workspace.Map ou outro mapa reconhecido") return end
    local n = {imagens = 0, malhas = 0, faces = 0, brilho = 0}
    local seen, parts, materials, skins = {}, 0, 0, 0
    for _, r in pairs(s.edits) do
        if not seen[r.part] then
            parts = parts + 1
            seen[r.part] = true
        end
        if r.skin then skins = skins + 1 end
        local mat = false
        for _, row in ipairs(r.undo) do
            if row[4] then n[row[4]] = n[row[4]] + 1 end
            if row[1] == "Material" or row[1] == "MaterialVariant" then mat = true end
        end
        if mat then materials = materials + 1 end
    end
    print(TAG .. mode .. " | Workspace." .. s.map.Name .. " | peças alteradas=" .. parts
        .. " materiais=" .. materials .. " imagens=" .. n.imagens .. " malhas=" .. n.malhas
        .. " PBR=" .. skins .. " faces=" .. n.faces .. " reflexos=" .. n.brilho .. " erros=" .. failures)
    if not next(s.edits) then print(TAG .. "Sem alterações aplicáveis neste mapa por enquanto.") end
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
        if session == s and (not s.reported or (not s.hadChanges and next(s.edits))) then
            s.reported, s.hadChanges = true, next(s.edits) ~= nil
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
    listen(s.links, map.DescendantRemoving, function(item) restore(s, item) end)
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
    enqueue(map)
    for _, obj in ipairs(map:GetDescendants()) do enqueue(obj) end
    if not busy then print(TAG .. "Aguardando peças em Workspace." .. map.Name) end
end

function state.stop()
    if not state.active then return end
    state.active = false
    disconnect(connections)
    closeMap()
    if env[KEY] == state then env[KEY] = nil end
    print(TAG .. "Desligado | restauração concluída | erros=" .. failures)
end

env[KEY] = state
print(TAG .. "Ligado | " .. mode)
listen(connections, workspace.ChildRemoved, function(obj)
    if session and obj == session.map then refresh() end
end)
listen(connections, workspace.ChildAdded, function(obj)
    for _, name in ipairs(names) do if obj.Name == name then refresh() return end end
end)
-- Alguns mapas recebem o nome definitivo após serem inseridos.
local elapsed = 0
listen(connections, RunService.Heartbeat, function(dt)
    if session and session.map.Name == "Map" then return end
    elapsed = elapsed + dt
    if elapsed < 1.5 then return end
    elapsed = 0
    if findMap() then refresh() end
end)
refresh()
