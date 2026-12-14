-- Camera Track Mobile / Custom Minigames | Assist v3
-- 1 toque liga ou desliga. 2 toques ocultam ou mostram. Segure para arrastar.
-- A câmera só atua enquanto a bomba estiver equipada. Sem condição de tempo.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local GLOBAL_STATE_NAME = "__cm_camera_track_mobile"
local SCREEN_GUI_NAME = "CMCameraTrackMobile"
local MOVE_BIND_NAME = "CM_CameraTrackMovement_" .. tostring(LocalPlayer.UserId)
local TAG = "[CM Camera Track Assist v3] "

-- Frações da largura da tela, medidas do centro para cada lado.
local START_HALF_WIDTH = 0.14
local STOP_HALF_WIDTH = 0.075
local MAX_TURN_SPEED = math.rad(1080)
local RESPONSE = 32
local RELEASE_GRACE = 0.022
local MANUAL_LOOK_DOT = math.cos(math.rad(0.16))
local DRAG_HOLD_TIME = 0.5
local BUTTON_DOUBLE_TAP_WINDOW = 0.28

local environment = _G
pcall(function()
    if getgenv then environment = getgenv() end
end)
for _, key in ipairs({GLOBAL_STATE_NAME, "__CM_AUTO_CAMERA_V1", "__cerber_w_autocamera_main"}) do
    local previous = environment[key]
    if type(previous) == "table" and type(previous.cleanup) == "function" then
        pcall(previous.cleanup)
    end
end
pcall(function() RunService:UnbindFromRenderStep(MOVE_BIND_NAME) end)
local oldGui = PlayerGui:FindFirstChild(SCREEN_GUI_NAME)
if oldGui then oldGui:Destroy() end

local state = {
    alive = true, enabled = false, buttonHidden = false, connections = {},
    correcting = false, freeUntil = 0, nextSearch = 0,
}
environment[GLOBAL_STATE_NAME] = state

local function connect(signal, fn)
    table.insert(state.connections, signal:Connect(fn))
end

-- Somente itens equipados no próprio Character. Nomes adicionais podem ser
-- incluídos aqui em minúsculas, sem espaços ou pontuação.
local bombNames = {
    bomb = true, bomba = true, timebomb = true, hotbomb = true,
    bombtool = true, bombitem = true, bombtimer = true, bombmodel = true,
    tickingbomb = true, tickingtimebomb = true, dynamite = true, tnt = true,
    explosive = true, hotpotato = true, batataquente = true, bombarelogio = true,
}
local function bombName(name)
    local key = string.lower(name):gsub("[^a-z]", "")
    return bombNames[key] == true
end

local function bombItem(item)
    return bombName(item.Name) or item:GetAttribute("IsBomb") == true
        or item:GetAttribute("Bomb") == true
end

local function equippedToolIsBomb(tool)
    if bombItem(tool) then return true end
    -- Alguns itens têm um nome genérico e identificam a bomba no Handle.
    for _, part in ipairs(tool:GetChildren()) do
        if (part:IsA("BasePart") or part:IsA("Model")) and bombItem(part) then
            return true
        end
    end
    return false
end

-- Aceita também um modelo preso à mão por uma junta. Uma decoração solta
-- ou um contador sobre a cabeça não basta para ativar a câmera.
local function handJointBomb(character, hand)
    if not hand then return nil end
    for _, joint in ipairs(hand:GetJoints()) do
        if joint:IsA("JointInstance") or joint:IsA("WeldConstraint") then
            local part
            if joint.Part0 == hand then part = joint.Part1
            elseif joint.Part1 == hand then part = joint.Part0 end
            if part and part:IsDescendantOf(character) then
                local owner = part
                while owner.Parent and owner.Parent ~= character do owner = owner.Parent end
                if owner.Parent == character and (owner:IsA("Model") or owner:IsA("BasePart"))
                    and (bombItem(owner) or bombItem(part)) then
                    return owner
                end
            end
        end
    end
end

local function equippedBomb(character)
    local held = state.item
    if held and held.Parent == character and held:IsA("Tool") and equippedToolIsBomb(held) then
        return held
    end
    local checkHands = false
    for _, item in ipairs(character:GetChildren()) do
        if item:IsA("Tool") then
            if equippedToolIsBomb(item) then return item end
        elseif item:IsA("Model") or (item:IsA("BasePart") and bombName(item.Name)) then
            checkHands = true
        end
    end
    if checkHands then
        return handJointBomb(character, character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
            or handJointBomb(character, character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm"))
    end
    return nil
end

local function livingRoot(character)
    if not character or not character:IsDescendantOf(workspace) then return nil end
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return nil end
    local root = humanoid.RootPart or character:FindFirstChild("HumanoidRootPart")
        or character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
        or character.PrimaryPart
    if root and root:IsA("BasePart") and root:IsDescendantOf(character) then return root end
end

local function nearest(localRoot)
    local bestPlayer, bestRoot, bestDistance = nil, nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Parent == Players then
            local root = livingRoot(p.Character)
            if root then
                local v = root.Position - localRoot.Position
                local d = v.X * v.X + v.Z * v.Z
                if d < bestDistance then
                    bestPlayer, bestRoot, bestDistance = p, root, d
                end
            end
        end
    end
    return bestPlayer, bestRoot
end

-- O toque tem prioridade. Um arraste de câmera suspende a correção até
-- soltar o dedo. O joystick e o botão Track continuam independentes.
local activeInput
local touches = {}
local function cancelTurn()
    state.correcting = false
    state.turnSign = nil
end

local function resetCamera()
    cancelTurn()
    state.lastCamera = nil
    state.lastLook = nil
end

local function release()
    if state.item and state.enabled then print(TAG .. "Câmera livre | aguardando bomba equipada") end
    state.item, state.character, state.target, state.targetRoot = nil, nil, nil, nil
    state.nextSearch = 0
    resetCamera()
end

local function manualCameraInput()
    cancelTurn()
    state.freeUntil = os.clock() + RELEASE_GRACE
end

connect(UserInputService.InputBegan, function(input, processed)
    if processed or input.UserInputType ~= Enum.UserInputType.Touch or input == activeInput then return end
    local camera = workspace.CurrentCamera
    if not camera then return end
    local pos, view = input.Position, camera.ViewportSize
    if pos.X < view.X * 0.45 and pos.Y > view.Y * 0.42 then return end
    touches[input] = {origin = pos, dragging = false}
end)

connect(UserInputService.InputChanged, function(input)
    local touch = touches[input]
    if not touch or input == activeInput then return end
    if not touch.dragging and (input.Position - touch.origin).Magnitude >= 3 then
        touch.dragging = true
        manualCameraInput()
    end
end)

connect(UserInputService.InputEnded, function(input)
    local touch = touches[input]
    if touch and touch.dragging then manualCameraInput() end
    touches[input] = nil
end)

connect(UserInputService.WindowFocusReleased, function()
    touches = {}
    resetCamera()
end)

local function fingerDragging()
    for _, touch in pairs(touches) do
        if touch.dragging then return true end
    end
    return false
end

local function horizontal(v)
    return Vector3.new(v.X, 0, v.Z)
end

local function updateTrackingCamera(localRoot, targetRoot, dt)
    local camera = workspace.CurrentCamera
    if not camera then resetCamera() return end
    if state.lastCamera ~= camera then
        resetCamera()
        state.lastCamera = camera
    end

    local cf = camera.CFrame
    local look = cf.LookVector
    -- Leitura após a câmera nativa. Compara com a última saída, incluindo
    -- nossa própria curva, para não interpretar a assistência como um flick.
    local previousLook = state.lastLook
    state.lastLook = look
    if previousLook and previousLook:Dot(look) < MANUAL_LOOK_DOT then
        manualCameraInput()
    end
    if fingerDragging() or os.clock() < state.freeUntil then
        cancelTurn()
        return
    end

    local width = camera.ViewportSize.X
    local goal = targetRoot.Position
    if width < 1 or horizontal(goal - localRoot.Position).Magnitude < 0.35 then
        cancelTurn()
        return
    end

    -- Só o eixo horizontal participa. A faixa menor encerra a correção
    -- antes do centro. Para iniciar outra, o alvo precisa sair da faixa maior.
    local point = camera:WorldToViewportPoint(goal)
    local band = state.correcting and STOP_HALF_WIDTH or START_HALF_WIDTH
    if point.Z > 0 and math.abs(point.X / width - 0.5) <= band then
        cancelTurn()
        return
    end

    -- Em terceira pessoa gira a órbita. Em primeira pessoa gira no lugar.
    local pivot = camera.Focus.Position
    if (cf.Position - pivot).Magnitude < 0.85 then pivot = cf.Position end
    local from = horizontal(look)
    local to = horizontal(goal - pivot)
    if from.Magnitude < 0.01 or to.Magnitude < 0.05 then
        cancelTurn()
        return
    end

    -- Caminho angular mais curto, sem restringir o giro manual.
    local angle = math.atan2(from:Cross(to).Y, from:Dot(to))
    if math.abs(angle) < 0.0001 then cancelTurn() return end
    if state.turnSign and math.abs(angle) > math.rad(177) and angle * state.turnSign < 0 then
        angle = angle + state.turnSign * 2 * math.pi
    end
    local elapsed = math.clamp(dt, 0, 0.05)
    if elapsed <= 0 then return end
    local limit = MAX_TURN_SPEED * elapsed
    local turn = math.clamp(angle * (1 - math.exp(-RESPONSE * elapsed)), -limit, limit)
    local rotation = CFrame.fromAxisAngle(Vector3.new(0, 1, 0), turn)
    local result = CFrame.new(pivot) * rotation * (cf - pivot)
    camera.CFrame = result
    state.lastLook = result.LookVector
    state.correcting = true
    state.turnSign = turn < 0 and -1 or 1
end

local function movementStep(dt)
    if not state.alive or not state.enabled then return end
    local character = LocalPlayer.Character
    if character ~= state.watchedCharacter then
        if state.item then release() end
        return
    end
    local localRoot = livingRoot(character)
    local item = localRoot and equippedBomb(character)
    if not item then
        if state.item then release() end
        return
    end

    if item ~= state.item or character ~= state.character then
        release()
        state.item, state.character = item, character
        print(TAG .. "Bomba equipada | " .. item.Name)
    end

    -- Escolhe o mais próximo ao equipar e mantém enquanto for válido.
    local target = state.target
    local targetRoot = target and target.Parent == Players and livingRoot(target.Character)
    if not targetRoot or targetRoot ~= state.targetRoot then
        if state.target then
            state.target, state.targetRoot = nil, nil
            state.nextSearch = 0
            resetCamera()
        end
        local now = os.clock()
        if now < state.nextSearch then return end
        target, targetRoot = nearest(localRoot)
        if not targetRoot then
            state.nextSearch = now + 0.12
            return
        end
        state.target, state.targetRoot = target, targetRoot
        resetCamera()
        print(TAG .. "Alvo | " .. target.Name)
    end

    updateTrackingCamera(localRoot, targetRoot, dt)
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = SCREEN_GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 1000
ScreenGui.IgnoreGuiInset = true
ScreenGui.Enabled = true
pcall(function()
    ScreenGui.ScreenInsets = Enum.ScreenInsets.None
    ScreenGui.ClipToDeviceSafeArea = false
end)
ScreenGui.Parent = PlayerGui

local MobileButton = Instance.new("TextButton")
MobileButton.Name = "TrackButton"
MobileButton.Size = UDim2.new(0, 140, 0, 50)
MobileButton.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
MobileButton.BorderSizePixel = 0
MobileButton.AutoButtonColor = false
MobileButton.Text = "Track Off"
MobileButton.TextColor3 = Color3.fromRGB(255, 255, 255)
MobileButton.Font = Enum.Font.GothamBold
MobileButton.TextSize = 17
MobileButton.TextWrapped = true
MobileButton.TextStrokeTransparency = 1
MobileButton.Active = true
MobileButton.Visible = true
MobileButton.Selectable = false
MobileButton.ZIndex = 10
MobileButton.Parent = ScreenGui
MobileButton:SetAttribute("LastDragTime", 0)

local inset = GuiService:GetGuiInset()
MobileButton.Position = UDim2.new(0, 150, 0, math.max(8, inset.Y - 8))
local buttonCorner = Instance.new("UICorner")
buttonCorner.CornerRadius = UDim.new(0, 12)
buttonCorner.Parent = MobileButton
local buttonScale = Instance.new("UIScale")
buttonScale.Scale = 1
buttonScale.Parent = MobileButton

local buttonShadowVisuals = {}
for _, layer in ipairs({{9, 0.82, 2}, {18, 0.90, 4}, {27, 0.95, 6}}) do
    local shadow = Instance.new("Frame")
    shadow.Name = "TrueShadow"
    shadow.AnchorPoint = Vector2.new(0.5, 0.5)
    shadow.Position = UDim2.new(0.5, 0, 0.5, layer[3])
    shadow.Size = UDim2.new(1, layer[1], 1, layer[1])
    shadow.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    shadow.BackgroundTransparency = layer[2]
    shadow.BorderSizePixel = 0
    shadow.ZIndex = MobileButton.ZIndex - 1
    shadow.Active = false
    shadow.Parent = MobileButton
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 14 + math.floor(layer[1] / 2.1))
    corner.Parent = shadow
    table.insert(buttonShadowVisuals, {object = shadow, transparency = layer[2]})
end

local function setButtonHidden(hidden)
    state.buttonHidden = hidden
    MobileButton.BackgroundTransparency = hidden and 1 or 0
    MobileButton.TextTransparency = hidden and 1 or 0
    for _, shadow in ipairs(buttonShadowVisuals) do
        shadow.object.BackgroundTransparency = hidden and 1 or shadow.transparency
    end
end

local function toggleTrack()
    state.enabled = not state.enabled
    MobileButton.Text = state.enabled and "Track On" or "Track Off"
    TweenService:Create(MobileButton, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundColor3 = state.enabled and Color3.fromRGB(8, 8, 8) or Color3.fromRGB(0, 0, 0),
    }):Play()
    if state.enabled then
        print(TAG .. "Track On | aguardando bomba equipada")
    else
        release()
        print(TAG .. "Track Off")
    end
end

local pendingButtonTap = nil
local function handleButtonTap()
    local currentTime = os.clock()
    local previousTap = pendingButtonTap
    if previousTap and currentTime - previousTap.at <= BUTTON_DOUBLE_TAP_WINDOW then
        pendingButtonTap = nil
        setButtonHidden(not state.buttonHidden)
        return
    end
    local tap = {at = currentTime}
    pendingButtonTap = tap
    task.delay(BUTTON_DOUBLE_TAP_WINDOW, function()
        if state.alive and pendingButtonTap == tap then
            pendingButtonTap = nil
            toggleTrack()
        end
    end)
end

local function animateButtonPress(pressed)
    TweenService:Create(buttonScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        {Scale = pressed and 0.96 or 1}):Play()
end

local function clampButtonToScreen(position)
    local viewport = ScreenGui.AbsoluteSize
    if viewport.X <= 0 or viewport.Y <= 0 then
        local camera = workspace.CurrentCamera
        if not camera then return position end
        viewport = camera.ViewportSize
    end
    return UDim2.new(0, math.clamp(position.X.Offset, 0, math.max(0, viewport.X - 140)),
        0, math.clamp(position.Y.Offset, 0, math.max(0, viewport.Y - 50)))
end

local function keepTrackButtonAvailable()
    if not state.alive or not ScreenGui.Parent then return end
    ScreenGui.Enabled = true
    MobileButton.Visible = true
    MobileButton.Active = true
    MobileButton.Position = clampButtonToScreen(MobileButton.Position)
end
connect(ScreenGui:GetPropertyChangedSignal("Enabled"), keepTrackButtonAvailable)
connect(MobileButton:GetPropertyChangedSignal("Visible"), keepTrackButtonAvailable)
connect(MobileButton:GetPropertyChangedSignal("Active"), keepTrackButtonAvailable)
connect(ScreenGui:GetPropertyChangedSignal("AbsoluteSize"), function() task.defer(keepTrackButtonAvailable) end)
keepTrackButtonAvailable()

local dragStart, startPosition
local dragUnlocked, touchMoved = false, false
connect(MobileButton.InputBegan, function(input)
    if activeInput or (input.UserInputType ~= Enum.UserInputType.Touch
        and input.UserInputType ~= Enum.UserInputType.MouseButton1) then return end
    activeInput = input
    touches[input] = nil
    dragStart = input.Position
    startPosition = MobileButton.Position
    dragUnlocked, touchMoved = false, false
    animateButtonPress(true)
    task.delay(DRAG_HOLD_TIME, function()
        if state.alive and activeInput == input and not touchMoved then
            dragUnlocked = true
            MobileButton:SetAttribute("LastDragTime", tick())
        end
    end)
end)

connect(UserInputService.InputChanged, function(input)
    if not activeInput or not dragStart then return end
    if input ~= activeInput and not (activeInput.UserInputType == Enum.UserInputType.MouseButton1
        and input.UserInputType == Enum.UserInputType.MouseMovement) then return end
    local delta = input.Position - dragStart
    if not dragUnlocked then
        if delta.Magnitude >= 8 then touchMoved = true end
        return
    end
    MobileButton.Position = clampButtonToScreen(UDim2.new(
        0, startPosition.X.Offset + delta.X, 0, startPosition.Y.Offset + delta.Y))
end)

connect(UserInputService.InputEnded, function(input)
    if input ~= activeInput then return end
    local tap = not dragUnlocked and not touchMoved
    activeInput, dragStart, startPosition = nil, nil, nil
    dragUnlocked, touchMoved = false, false
    animateButtonPress(false)
    if tap then handleButtonTap() end
end)

-- O render confere a posse antes de qualquer escrita. O evento também detecta
-- a saída e a volta do mesmo item entre dois quadros.
local itemRemovedConnection
local function watchCharacter(character)
    if itemRemovedConnection then itemRemovedConnection:Disconnect() end
    release()
    state.watchedCharacter = character
    if character then
        itemRemovedConnection = character.ChildRemoved:Connect(function(item)
            if state.alive and item == state.item and state.character == character then release() end
        end)
    else
        itemRemovedConnection = nil
    end
end
connect(LocalPlayer.CharacterAdded, watchCharacter)
connect(LocalPlayer.CharacterRemoving, function() watchCharacter(nil) end)
watchCharacter(LocalPlayer.Character)

function state.cleanup(fromDestroy)
    if not state.alive then return end
    state.alive, state.enabled = false, false
    pendingButtonTap = nil
    touches = {}
    if environment[GLOBAL_STATE_NAME] == state then
        RunService:UnbindFromRenderStep(MOVE_BIND_NAME)
        environment[GLOBAL_STATE_NAME] = nil
    end
    if itemRemovedConnection then itemRemovedConnection:Disconnect() end
    state.watchedCharacter = nil
    for _, connection in ipairs(state.connections) do connection:Disconnect() end
    state.connections = {}
    release()
    if not fromDestroy then ScreenGui:Destroy() end
end

connect(ScreenGui.Destroying, function() state.cleanup(true) end)
RunService:BindToRenderStep(MOVE_BIND_NAME, Enum.RenderPriority.Last.Value, movementStep)
print(TAG .. "Track Off | bomba na mão | flick livre | toque duplo oculta/mostra")
