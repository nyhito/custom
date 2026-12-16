-- Realce de pets | LocalScript em StarterPlayer > StarterPlayerScripts
-- Para ver as detecções no Output do Studio, mude DEBUG para true.
local DEBUG = false
local SHOW_NAMES = true
local PETS = {
    belzebu = {text = "Belzebu", color = Color3.fromRGB(255, 75, 88)},
    abdo = {text = "Abdo", color = Color3.fromRGB(59, 179, 255)},
    akz = {text = "AKZ", color = Color3.fromRGB(184, 112, 255)},
}
local FIELDS = {"PetName", "PetType", "Species", "NomePet", "PetId", "Pet", "DisplayName", "Nome"}
local fields = {}
for _, field in ipairs(FIELDS) do fields[field:lower()] = true end

local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
local effects = Instance.new("Folder")
effects.Name = "RealcePetsLocal"
effects.Parent = workspace

local sources, watches, markers, connections = {}, {}, {}, {}
local dirty, closed, elapsed = false, false, 0
local function listen(list, signal, callback)
    list[#list + 1] = signal:Connect(callback)
end
local function disconnect(list)
    for _, c in ipairs(list) do c:Disconnect() end
end
local function debugLine(...)
    if DEBUG then print("[Realce Pets]", ...) end
end

local function words(text)
    return text:gsub("<.->", ""):gsub("Ú", "u"):gsub("ú", "u"):lower()
        :gsub("[^a-z0-9]+", " "):match("^%s*(.-)%s*$")
end
local function egg(text)
    local s = " " .. text .. " "
    return s:find(" egg ", 1, true) or s:find(" ovo ", 1, true)
        or s:find(" hatching ", 1, true) or s:find(" preview ", 1, true)
        or text:match("egg%d*$") or text:match("^egg%d+") or text:match("^ovo%d+")
        or text == "eggmodel" or text == "ovomodel"
end
local function identify(text)
    if type(text) ~= "string" or #text > 140 or text:find("%", 1, true) then return end
    local key = words(text)
    if PETS[key] then return key end
    if egg(key) then return end
    -- Exemplos aceitos incluem "AKZ [Lv. 4]" e "Pet_Abdo_2".
    local found
    for token in key:gmatch("%S+") do
        if PETS[token] then
            if found and found ~= token then return end
            found = token
        elseif not token:match("^%d+$") and token ~= "pet" and token ~= "lvl"
            and token ~= "level" and token ~= "lv" and token ~= "nv" and token ~= "shiny"
            and token ~= "golden" and token ~= "rainbow" then
            return
        end
    end
    return found
end

local function readSource(obj, kind)
    if kind == "label" then return identify(obj.Text), "etiqueta" end
    if kind == "value" then
        if fields[obj.Name:lower()] then return identify(obj.Value), obj.Name end
        return
    end
    for _, field in ipairs(FIELDS) do
        local value = obj:GetAttribute(field)
        if value then
            local key = identify(value)
            if key then return key, field end
        end
    end
    return identify(obj.Name), "Name"
end

local function forget(obj)
    if watches[obj] then disconnect(watches[obj]) watches[obj] = nil end
    if sources[obj] then sources[obj] = nil dirty = true end
end

local function watch(obj)
    if closed or watches[obj] or not obj.Parent or obj:IsDescendantOf(effects) then return end
    local kind
    if obj:IsA("TextLabel") or obj:IsA("TextButton") then
        if obj:FindFirstAncestorWhichIsA("BillboardGui") then kind = "label" end
    elseif obj:IsA("StringValue") and fields[obj.Name:lower()] and obj:IsDescendantOf(workspace) then
        kind = "value"
    elseif (obj:IsA("Model") or obj:IsA("BasePart")) and obj:IsDescendantOf(workspace) then
        kind = "world"
    end
    if not kind then return end
    local function refresh()
        if closed or not obj.Parent then return end
        local key, via = readSource(obj, kind)
        if key then
            sources[obj] = {kind = kind, key = key, via = via}
            dirty = true
        elseif sources[obj] then
            sources[obj] = nil
            dirty = true
        end
    end
    refresh()
    -- Não instalar conexões em cada bloco fixo do cenário.
    if kind == "world" and obj:IsA("BasePart") and obj.Anchored and not sources[obj]
        and not obj:GetAttribute("IsPet") and not obj.Parent.Name:lower():find("pet",1,true) then
        return
    end
    local list = {}
    watches[obj] = list
    if kind == "label" then
        listen(list, obj:GetPropertyChangedSignal("Text"), refresh)
    else
        listen(list, obj:GetPropertyChangedSignal("Name"), refresh)
        if kind == "world" then
            listen(list, obj.AttributeChanged, function(name)
                if fields[name:lower()] then refresh() end
            end)
        else
            listen(list, obj:GetPropertyChangedSignal("Value"), refresh)
        end
    end
end

-- Nunca usar o mapa inteiro ou o avatar como alvo de uma etiqueta.
local containers = {map=true, mapa=true, world=true, pets=true, animals=true, arena=true, scene=true}
local function resolve(obj, source)
    local node = obj
    if source.kind == "label" then
        local board = obj:FindFirstAncestorWhichIsA("BillboardGui")
        if not board or not board.Enabled or not obj.Visible then return end
        node = board.Adornee or board.Parent
    elseif source.kind == "value" then
        node = obj.Parent
    end
    if not node or not node:IsDescendantOf(workspace) then return end

    local target
    while node and node ~= workspace do
        if node:IsA("Tool") or node:IsA("Accessory") or node:IsA("Camera") then return end
        if node:IsA("Model") and Players:GetPlayerFromCharacter(node) then
            -- Aceita o modelo separado de um pet equipado, nunca o próprio avatar.
            if target and target:IsA("Model") then return target end
            return
        end
        if node:IsA("Model") or node:IsA("BasePart") then
            local name = words(node.Name)
            if egg(name) or node:GetAttribute("IsEgg") == true or node:GetAttribute("Hatching") == true
                or node:GetAttribute("Hatched") == false or node:GetAttribute("IsHatched") == false then
                return
            end
            if not containers[name] then
                if not target or (target:IsA("BasePart") and node:IsA("Model")
                    and (source.kind ~= "world" or node:GetAttribute("IsPet") or name == "pet")) then
                    target = node
                end
                local parentSource = sources[node]
                if parentSource and parentSource.key == source.key then target = node end
            end
        end
        node = node.Parent
    end
    return target
end

local function visible(obj)
    return obj and obj:IsA("BasePart") and obj.Transparency < 1 and obj.LocalTransparencyModifier < 1
end
local function anchorOf(target, prior)
    if target:IsA("BasePart") then
        if visible(target) then return target end
        return
    end
    if prior and prior:IsDescendantOf(target) and visible(prior) then return prior end
    if visible(target.PrimaryPart) then return target.PrimaryPart end
    for _, obj in ipairs(target:GetDescendants()) do
        if visible(obj) then return obj end
    end
end

local function addMarker(target, anchor, data)
    local pet = PETS[data.key]
    local light = Instance.new("Highlight")
    light.Name = "Realce_" .. pet.text
    light.Adornee = target
    light.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    light.FillColor = pet.color
    light.OutlineColor = pet.color
    light.FillTransparency = 0.68
    light.OutlineTransparency = 0
    light.Parent = effects
    local tag
    if SHOW_NAMES and not data.hasLabel then
        tag = Instance.new("BillboardGui")
        tag.Name = "Nome_" .. pet.text
        tag.Adornee = anchor
        tag.AlwaysOnTop = true
        tag.Size = UDim2.fromOffset(84, 24)
        tag.StudsOffsetWorldSpace = Vector3.new(0, anchor.Size.Y / 2 + 1.1, 0)
        local text = Instance.new("TextLabel")
        text.Size = UDim2.fromScale(1, 1)
        text.BackgroundColor3 = Color3.fromRGB(14, 17, 25)
        text.BackgroundTransparency = 0.12
        text.BorderSizePixel = 0
        text.Font = Enum.Font.GothamBold
        text.TextSize = 14
        text.TextColor3 = pet.color
        text.Text = pet.text
        text.Parent = tag
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 10)
        corner.Parent = text
        tag.Parent = effects
    end
    markers[target] = {key=data.key, light=light, tag=tag, hasLabel=data.hasLabel, anchor=anchor}
    if DEBUG then debugLine("Detectado", pet.text, data.via, target:GetFullName()) end
end

local function clearMarker(target)
    local mark = markers[target]
    mark.light:Destroy()
    if mark.tag then mark.tag:Destroy() end
    markers[target] = nil
    debugLine("Removido", PETS[mark.key].text)
end

local function update()
    dirty = false
    local live, labels = {}, {}
    for obj, source in pairs(sources) do
        local target = resolve(obj, source)
        if target then
            if source.kind == "label" then labels[target] = source.key end
            local priority = source.kind == "label" and 1 or (source.kind == "value" and 2 or 3)
            local prev = live[target]
            if not prev or priority > prev.priority then
                live[target] = {key=source.key, via=source.via, priority=priority}
            end
        end
    end
    for target, data in pairs(live) do
        local mark = markers[target]
        data.hasLabel = labels[target] == data.key
        data.anchor = anchorOf(target, mark and mark.anchor)
    end
    for target, mark in pairs(markers) do
        local data = live[target]
        if not data or data.key ~= mark.key or data.anchor ~= mark.anchor
            or data.hasLabel ~= mark.hasLabel or mark.light.Parent ~= effects then
            clearMarker(target)
        end
    end
    for target, data in pairs(live) do
        if data.anchor and not markers[target] then addMarker(target, data.anchor, data) end
    end
end

local function close()
    if closed then return end
    closed = true
    disconnect(connections)
    for obj in pairs(watches) do forget(obj) end
    for target in pairs(markers) do clearMarker(target) end
    effects:Destroy()
end
listen(connections, script.Destroying, close)
for _, scope in ipairs({workspace, gui}) do
    listen(connections, scope.DescendantAdded, watch)
    listen(connections, scope.DescendantRemoving, forget)
end
listen(connections, Run.Heartbeat, function(dt)
    elapsed = elapsed + dt
    if dirty or (elapsed >= 0.2 and (next(sources) or next(markers))) then
        elapsed = 0
        update()
    end
end)
debugLine("Ativo", "Belzebu / Abdo / AKZ")
for _, scope in ipairs({workspace, gui}) do
    for index, obj in ipairs(scope:GetDescendants()) do
        if closed then return end
        if obj:IsDescendantOf(scope) then watch(obj) end
        if index % 500 == 0 then Run.Heartbeat:Wait() end
    end
end
