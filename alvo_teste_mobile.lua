-- Alvo de teste v1 | Execute na segunda conta.
-- Fique no centro da área, olhe para a outra conta e toque em Iniciar.
-- A medida no painel é a largura total. O centro só muda ao iniciar de novo.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local rng = Random.new()
local width = 20
local name = "CMAlvoTesteMobile"
local old = playerGui:FindFirstChild(name)
if old then old:Destroy() end

local function create(class, parent, props)
    local item = Instance.new(class)
    for key, value in pairs(props) do item[key] = value end
    item.Parent = parent
    return item
end

local rgb = Color3.fromRGB
local ui = create("ScreenGui", playerGui, {
    Name = name, ResetOnSpawn = false, DisplayOrder = 150,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
local panel = create("Frame", ui, {
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8),
    Size = UDim2.fromOffset(288, 98), BackgroundColor3 = rgb(21, 24, 32),
    BorderSizePixel = 0,
})
create("UICorner", panel, {CornerRadius = UDim.new(0, 14)})

local function control(id, text, x, y, w, h, button)
    local item = create(button and "TextButton" or "TextLabel", panel, {
        Name = id, Text = text, Font = Enum.Font.GothamBold,
        Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        TextColor3 = rgb(240, 244, 252), TextSize = 14,
        BackgroundColor3 = rgb(42, 47, 61), BackgroundTransparency = button and 0 or 1,
        BorderSizePixel = 0,
    })
    if button then create("UICorner", item, {CornerRadius = UDim.new(0, 10)}) end
    return item
end

local title = control("Title", "Alvo de teste", 14, 3, 110, 40, false)
title.TextXAlignment = Enum.TextXAlignment.Left
local status = control("Status", "Pronto", 122, 3, 112, 40, false)
status.TextSize = 12
status.TextColor3 = rgb(165, 181, 205)
local close = control("Close", "×", 242, 3, 42, 40, true)
close.BackgroundTransparency = 1
close.TextSize = 23
local minus = control("Minus", "−", 10, 44, 44, 44, true)
local size = control("Width", width .. " studs", 54, 44, 82, 44, false)
local plus = control("Plus", "+", 136, 44, 44, 44, true)
minus.TextSize, plus.TextSize = 22, 22
local toggle = control("Toggle", "Iniciar", 188, 44, 90, 44, true)
toggle.TextColor3 = rgb(16, 24, 30)
local green, red = rgb(107, 230, 184), rgb(255, 148, 139)
toggle.BackgroundColor3 = green

local function flat(v)
    return Vector3.new(v.X, 0, v.Z)
end

local session
local binding = name .. "_" .. game:GetService("HttpService"):GenerateGUID(false)
local function stop(reason)
    local s = session
    if not s then return end
    session = nil
    RunService:UnbindFromRenderStep(binding)
    if s.humanoid.Parent then
        s.humanoid:Move(Vector3.zero, false)
    end
    if ui.Parent then
        toggle.Text, toggle.BackgroundColor3 = "Iniciar", green
        status.Text = reason or "Parado"
    end
end

-- Confere a linha do percurso e amostra o piso para evitar paredes e vãos.
local function clearPath(s, position, step)
    if workspace:Raycast(position, step, s.params) then return false end
    local samples = math.max(1, math.ceil(step.Magnitude / 1.8))
    for i = 1, samples do
        local point = position + step * (i / samples)
        local floor = workspace:Raycast(point, Vector3.new(0, -9, 0), s.params)
        if not floor or floor.Normal.Y < 0.65 or math.abs(floor.Position.Y - s.floorY) > 1.6 then
            return false
        end
    end
    return true
end

local function chooseGoal(s, pos)
    local offset = flat(pos - s.center)
    local radius = width * 0.5
    local reach = radius - math.clamp(s.humanoid.WalkSpeed * 0.055, 0.65, radius * 0.25)
    if offset.Magnitude >= radius and clearPath(s, pos, -offset) then
        return s.center
    end

    -- Usa a orientação inicial mesmo que o avatar ou a câmera girem.
    local side = offset:Dot(s.right) > 0 and -1 or 1
    if offset.Magnitude < 0.5 then side = rng:NextInteger(0, 1) * 2 - 1 end
    local short = rng:NextNumber() < 0.24
    for i = 1, 10 do
        local angle, length
        if i <= 6 then
            angle = rng:NextNumber(-0.68, 0.68)
            length = reach * (short and rng:NextNumber(0.22, 0.52) or rng:NextNumber(0.66, 1))
        else
            -- Se um lado estiver obstruído, tenta um percurso livre mais curto.
            angle = rng:NextNumber(-math.pi, math.pi)
            length = reach * rng:NextNumber(0.35, 0.95)
        end
        local delta = (s.right * (side * math.cos(angle)) + s.forward * math.sin(angle)) * length
        local leg = delta - offset
        if leg.Magnitude > 1.8 and clearPath(s, pos, leg) then
            return s.center + delta
        end
    end
    return nil
end

local function frame(dt)
    local s = session
    if not s then return end
    local h, root = s.humanoid, s.root
    if not ui.Parent or player.Character ~= s.character or h.Health <= 0
        or not root:IsDescendantOf(workspace) or not h.Parent or h.Sit then
        stop("Parado")
        return
    end
    local pos = root.Position
    local offset = flat(pos - s.center)
    if offset.Magnitude > s.maxDistance or math.abs(pos.Y - s.center.Y) > 12 then
        stop("Fora da área")
        return
    end
    if root.Anchored or h.WalkSpeed <= 0 or h.FloorMaterial == Enum.Material.Air then
        h:Move(Vector3.zero, false)
        s.goal, s.probe = nil, 0
        status.Text = "Aguardando"
        return
    end
    s.maxDistance = math.max(width * 0.5 + 8, math.min(s.maxDistance, offset.Magnitude + 2))
    s.wait = s.wait - dt
    if s.wait > 0 then
        h:Move(Vector3.zero, false)
        return
    end

    local speed = h.WalkSpeed
    local threshold = math.clamp(speed * dt * 1.1, 0.42, 1.1)
    if s.goal then
        local distance = flat(s.goal - pos).Magnitude
        if distance < s.best - 0.15 then
            s.best, s.stuck = distance, 0
        else
            s.stuck = s.stuck + dt
        end
        if distance <= threshold or s.stuck > 0.45 then s.goal = nil end
    end

    if not s.goal then
        s.goal = chooseGoal(s, pos)
        s.best, s.stuck, s.probe = math.huge, 0, 0
        if not s.goal then
            h:Move(Vector3.zero, false)
            s.wait = 0.3
            status.Text = "Sem caminho"
            return
        end
        status.Text = "Andando"
    end

    local leg = flat(s.goal - pos)
    local direction = leg.Unit
    s.probe = s.probe - dt
    if s.probe <= 0 then
        s.probe = 0.06
        local ahead = math.min(leg.Magnitude, math.max(2.3, speed * 0.16))
        if not clearPath(s, pos, direction * ahead) then
            s.goal = nil
            h:Move(Vector3.zero, false)
            return
        end
    end
    -- Diminui o passo perto da borda. Se for empurrado, volta para dentro.
    local scale = math.min(1, leg.Magnitude / math.max(1.1, speed * dt * 1.5))
    if offset:Dot(direction) > 0 then
        scale = math.min(scale, math.clamp((width * 0.5 - offset.Magnitude) / 1.5, 0, 1))
    end
    h:Move(direction * scale, false)
end

local function start()
    local character = player.Character
    local h = character and character:FindFirstChildOfClass("Humanoid")
    local root = h and (h.RootPart or character:FindFirstChild("HumanoidRootPart"))
    if not root or h.Health <= 0 or h.Sit or root.Anchored or h.FloorMaterial == Enum.Material.Air then
        status.Text = "Fique de pé"
        return
    end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {character}
    params.RespectCanCollide = true
    params.IgnoreWater = true
    local center = root.Position
    local floor = workspace:Raycast(center, Vector3.new(0, -9, 0), params)
    if not floor then status.Text = "Sem piso" return end
    local camera = workspace.CurrentCamera
    local right = flat((camera and camera.CFrame or root.CFrame).RightVector)
    right = right.Magnitude > 0.01 and right.Unit or Vector3.new(1, 0, 0)
    session = {
        character = character, humanoid = h, root = root, center = center,
        right = right, forward = Vector3.new(right.Z, 0, -right.X),
        floorY = floor.Position.Y, params = params, maxDistance = width * 0.5 + 8,
        wait = 0, probe = 0,
    }
    toggle.Text, toggle.BackgroundColor3 = "Parar", red
    status.Text = "Andando"
    RunService:BindToRenderStep(binding, Enum.RenderPriority.Character.Value + 1, frame)
end

local function resize(change)
    local nextWidth = math.clamp(width + change, 10, 60)
    if nextWidth == width then return end
    width = nextWidth
    size.Text = width .. " studs"
    if session then
        session.goal, session.wait = nil, 0
        session.maxDistance = math.max(session.maxDistance, width * 0.5 + 8)
    end
end

minus.Activated:Connect(function() resize(-5) end)
plus.Activated:Connect(function() resize(5) end)
toggle.Activated:Connect(function()
    if session then stop() else start() end
end)
close.Activated:Connect(function()
    stop()
    ui:Destroy()
end)
ui.Destroying:Connect(function() stop() end)
print("[CM Alvo de teste v1] Pronto | 20 studs de largura | Iniciar fixa o centro")
