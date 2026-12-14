-- CM Mapa Leve v1 | Somente no cliente. Não altera o Auto Track.
-- () liga o modo liso. Repita para restaurar. Também aceita ("pixelado") e ("off").
-- Limite intencional: apenas texturas de peças fixas em Workspace.Map.
local request = ...
local mode = request == "pixelado" and "pixelado" or "liso"
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TAG = "[CM Mapa Leve] "
local KEY = "__CM_MAPA_LEVE_V1"
local env = _G
if type(getgenv) == "function" then env = getgenv() end

local old = env[KEY]
if old and type(old.stop) == "function" then
    old.stop()
    if old.mode == mode or request == "off" then return end
end
if request == "off" then return end

local state = {active = true, mode = mode}
local connections = {}
local session
local pixelated
pcall(function() pixelated = Enum.ResamplerMode.Pixelated end)

-- Só modifica superfícies do cenário. Uma peça sem identificação fica
-- de fora se estiver solta, fizer parte de um personagem ou parecer um item.
local function protectedName(name)
    local n = string.lower(name):gsub("[^a-z]", "")
    return n == "handle" or n == "head" or n == "humanoidrootpart"
        or n == "fakeroot" or n == "torso" or n == "uppertorso" or n == "lowertorso"
        or n:find("bomb", 1, true) or n:find("tnt", 1, true)
        or n:find("hotpotato", 1, true) or n:find("batataquente", 1, true)
        or n:find("dynamite", 1, true) or n:find("explosive", 1, true)
        or n:find("dodgeball", 1, true)
end

local function protected(node)
    if node:IsA("Tool") or node:IsA("Accoutrement") or node:IsA("Accessory")
        or node:IsA("Backpack") or node:IsA("Humanoid") or protectedName(node.Name) then
        return true
    end
    if node:IsA("Model") and (Players:GetPlayerFromCharacter(node)
        or node:FindFirstChildOfClass("Humanoid") or node:FindFirstChild("HumanoidRootPart")) then
        return true
    end
    return node:GetAttribute("Owner") ~= nil or node:GetAttribute("OwnerUserId") ~= nil
        or node:GetAttribute("TeamColor") ~= nil or node:GetAttribute("IsBomb") == true
        or node:GetAttribute("HasBomb") == true or node:GetAttribute("Bomb") == true
end

local function hostFor(map, item)
    if map.Parent ~= workspace or map.Name ~= "Map" then return nil end
    local part = item:IsA("MeshPart") and item or item.Parent
    if not part or not part:IsA("BasePart") or not part.Anchored
        or part.Transparency >= 0.99 or part:FindFirstChildOfClass("BillboardGui") then
        return nil
    end
    if part:IsA("Part") and part.Shape == Enum.PartType.Ball then return nil end
    if item ~= part and protectedName(item.Name) then return nil end
    local node = part
    while node and node ~= map do
        if protected(node) then return nil end
        node = node.Parent
    end
    if node == map then return part end
end

local function editFor(item)
    if item:IsA("Texture") or item:IsA("Decal") then
        if mode == "liso" then return "LocalTransparencyModifier", 1 end
        if pixelated then return "ResampleMode", pixelated end
    elseif item:IsA("SurfaceAppearance") then
        -- As imagens PBR são preservadas, só muda a filtragem quando disponível.
        if pixelated then return "ResampleMode", pixelated end
    elseif mode == "liso" then
        if item:IsA("MeshPart") then
            if not item:FindFirstChildOfClass("SurfaceAppearance") then return "TextureID", "" end
        elseif item:IsA("SpecialMesh") or item:IsA("FileMesh") then
            return "TextureId", ""
        end
    end
end

local function listen(list, signal, fn)
    list[#list + 1] = signal:Connect(fn)
end
local function disconnect(list)
    for _, conn in ipairs(list) do conn:Disconnect() end
end

local function restore(s, item)
    local saved = s.edits[item]
    if not saved then return end
    s.edits[item] = nil
    disconnect(saved.links)
    s.count = s.count - 1
    -- Não substitui uma textura nova configurada pelo próprio jogo.
    pcall(function()
        if item[saved.key] == saved.applied then item[saved.key] = saved.original end
    end)
end

local function apply(s, item)
    if s.edits[item] then return end
    local key, value = editFor(item)
    if not key then return end
    local part = hostFor(s.map, item)
    if not part then return end
    local original = item[key]
    if original == nil or original == value then return end
    item[key] = value
    if item[key] ~= value then return end
    local saved = {key = key, original = original, applied = value, links = {}}
    s.edits[item] = saved
    s.count = s.count + 1

    local function recheck()
        if session ~= s or s.edits[item] ~= saved then return end
        if hostFor(s.map, item) ~= part then restore(s, item) end
    end
    listen(saved.links, item.AncestryChanged, recheck)
    listen(saved.links, part:GetPropertyChangedSignal("Anchored"), recheck)
    listen(saved.links, part:GetPropertyChangedSignal("Name"), recheck)
    listen(saved.links, part.AttributeChanged, recheck)
end

local function closeMap()
    local s = session
    if not s then return end
    session = nil
    disconnect(s.links)
    for item in pairs(s.edits) do restore(s, item) end
end

local function bindMap(map)
    if not state.active or (session and session.map == map) then return end
    closeMap()
    if not map or not (map:IsA("Model") or map:IsA("Folder")) or protected(map) then
        print(TAG .. "Aguardando Workspace.Map")
        return
    end

    local s = {map = map, edits = {}, links = {}, count = 0, errors = 0}
    session = s
    local queue, queued, busy = {}, {}, false
    local function drain()
        local i = 1
        while session == s and i <= #queue do
            local item = queue[i]
            queued[item] = nil
            local ok = pcall(apply, s, item)
            if not ok then s.errors = s.errors + 1 end
            if i % 160 == 0 then RunService.Heartbeat:Wait() end
            i = i + 1
        end
        queue, queued, busy = {}, {}, false
        if session == s and not s.reported then
            s.reported = true
            print(TAG .. mode .. " | ajustes iniciais " .. s.count .. " | indisponíveis " .. s.errors)
        end
    end
    local function enqueue(item)
        if queued[item] or s.edits[item] then return end
        queued[item] = true
        queue[#queue + 1] = item
        if not busy then
            busy = true
            task.defer(drain)
        end
    end

    listen(s.links, map.DescendantRemoving, function(item) restore(s, item) end)
    listen(s.links, map.DescendantAdded, function(item)
        if session ~= s then return end
        -- Se o avatar ou o indicador de um item terminou de carregar depois,
        -- devolve a aparência dos objetos que passaram a ser protegidos.
        local parent = item.Parent
        if parent and (item:IsA("Humanoid") or item:IsA("BillboardGui")
            or item.Name == "HumanoidRootPart") then
            if parent == map and item:IsA("Humanoid") then closeMap() return end
            if parent ~= map then
                restore(s, parent)
                for _, sub in ipairs(parent:GetDescendants()) do restore(s, sub) end
            end
        elseif parent and item:IsA("SurfaceAppearance") then
            restore(s, parent)
        end
        enqueue(item)
    end)
    listen(s.links, map:GetPropertyChangedSignal("Name"), function()
        if session == s then bindMap(workspace:FindFirstChild("Map")) end
    end)
    for _, item in ipairs(map:GetDescendants()) do enqueue(item) end
    if not busy then print(TAG .. "Mapa carregando | " .. mode) end
end

function state.stop()
    if not state.active then return end
    state.active = false
    disconnect(connections)
    closeMap()
    if env[KEY] == state then env[KEY] = nil end
    print(TAG .. "Desligado | texturas restauradas")
end

env[KEY] = state
listen(connections, workspace.ChildAdded, function(item)
    if item.Name == "Map" then bindMap(item) end
end)
listen(connections, workspace.ChildRemoved, function(item)
    if session and item == session.map then bindMap(workspace:FindFirstChild("Map")) end
end)
bindMap(workspace:FindFirstChild("Map"))
