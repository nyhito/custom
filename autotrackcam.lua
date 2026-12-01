-- AutoTrackCam / Custom Minigames v1
-- Camera horizontal, alvo fixo por posse da bomba. Sem limite angular de giro manual.
-- Nome automatico da bomba e uma heuristica; o campo Nome da bomba aceita o nome exato.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local GuiService=game:GetService("GuiService")
local Workspace=game:GetService("Workspace")
local me=Players.LocalPlayer
if not me then return end
local playerGui=me:WaitForChild("PlayerGui")
local env=_G
if type(getgenv)=="function"then
    local ok,value=pcall(getgenv)
    if ok and type(value)=="table"then env=value end
end
local KEY="__CM_AUTO_CAMERA_V1"
local BIND="CM_AutoCamera_"..tostring(me.UserId)
for _,key in ipairs({KEY,"__cerber_w_autocamera_main"})do
    local old=env[key]
    if type(old)=="table"and type(old.cleanup)=="function"then pcall(old.cleanup)end
end
pcall(function()RunService:UnbindFromRenderStep(BIND)end)
local state={alive=true,enabled=false,focused=true,hidden=false,panelOpen=false,
    connections={},containerConnections={},bomb=nil,cycle=0,target=nil,lockedCharacter=nil,
    acquired=false,nextAcquire=0,nextScan=0,dirty=true,manualOffset=0,smoothSeconds=0.22,
    teamCheck=false,bombName="",cameraWrites=0,errors=0,status="Desligado",lastUI=-math.huge}
env[KEY]=state
local uiRefresh=function()end
local review
local function log(message,isError)
    local output=isError and warn or print
    if type(output)=="function"then pcall(output,"[CM AUTO CAMERA] "..message)end
end
local function disconnect(list)
    for _,connection in ipairs(list)do connection:Disconnect()end
    for i=#list,1,-1 do list[i]=nil end
end
local function resetCamera(clearManual)
    state.cameraMemory=nil
    if clearManual then state.manualOffset=0 end
end
local function guarded(callback)
    return function(...)
        if not state.alive then return end
        local ok,problem=pcall(callback,...)
        if not ok then
            state.errors=state.errors+1 state.enabled=false resetCamera(false)
            state.status="Erro; consulte o console"
            log(tostring(problem):sub(1,220),true)
        end
    end
end
local function connect(signal,callback,bucket)
    local connection=signal:Connect(guarded(callback))
    table.insert(bucket or state.connections,connection)return connection
end
local function rootOf(character)
    if not character then return nil end
    local humanoid=character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health<=0 then return nil end
    local root=humanoid.RootPart or character:FindFirstChild("HumanoidRootPart")or character.PrimaryPart
    if root and root:IsA("BasePart")then return root,humanoid end
end
local function currentCharacter()
    local character=me.Character
    return character~=state.removingCharacter and character or nil
end
local function normalize(text)return tostring(text or""):lower():gsub("[^%w]","")end
local BOMB_NAMES={bomb=true,bomba=true,timebomb=true,tickingtimebomb=true,tnt=true,hotpotato=true,bombtool=true}
local function looksLikeBomb(object)
    if not(object:IsA("Tool")or object:IsA("Model")or object:IsA("BasePart"))then return false end
    if state.bombName~=""then return object.Name==state.bombName end
    if BOMB_NAMES[normalize(object.Name)]then return true end
    local marker=object:FindFirstChild("BombHandle")
    return(object:IsA("Tool")or object:IsA("Model"))and marker~=nil and marker:IsA("BasePart")
end
local function isOwned(object)
    if not object or not object.Parent then return false end
    local char=currentCharacter()
    local bag=me:FindFirstChildOfClass("Backpack")
    return(char~=nil and object:IsDescendantOf(char))or(bag~=nil and object:IsDescendantOf(bag))
end
local function findBomb()
    if not currentCharacter()then return nil end
    if state.bomb and isOwned(state.bomb)and looksLikeBomb(state.bomb)then return state.bomb end
    local function scan(container)
        if not container then return nil end
        for _,object in ipairs(container:GetChildren())do if looksLikeBomb(object)then return object end end
        for _,object in ipairs(container:GetDescendants())do
            if object:IsA("Tool")and looksLikeBomb(object)then return object end
        end
    end
    return scan(currentCharacter())or scan(me:FindFirstChildOfClass("Backpack"))
end
local function eligible(player)
    if player==me or player.Parent~=Players then return false end
    if state.teamCheck and not me.Neutral and not player.Neutral and me.Team and player.Team==me.Team then return false end
    local root=rootOf(player.Character)
    return root~=nil,root
end
local function acquire()
    if not state.enabled or not state.bomb or not isOwned(state.bomb)or state.acquired then return end
    local ownRoot=rootOf(currentCharacter())
    if not ownRoot then return end
    local closest,closestDistance
    for _,player in ipairs(Players:GetPlayers())do
        local valid,root=eligible(player)
        if valid then
            local distance=(root.Position-ownRoot.Position).Magnitude
            if not closest or distance<closestDistance or distance==closestDistance and player.UserId<closest.UserId then
                closest=player closestDistance=distance
            end
        end
    end
    if closest then
        state.target=closest state.lockedCharacter=closest.Character state.acquired=true
        resetCamera(true)
        log("Bomba #"..state.cycle.." | alvo fixado: "..closest.Name)
    end
end
local function changeBomb(bomb)
    if bomb==state.bomb then return end
    local previous=state.bomb
    state.bomb=bomb state.target=nil state.lockedCharacter=nil state.acquired=false state.nextAcquire=0
    resetCamera(true)
    if bomb then
        state.cycle=state.cycle+1
        log("Bomba recebida #"..state.cycle..": "..bomb.Name)
        acquire()
    elseif previous then log("Bomba entregue/removida | camera liberada")end
end
local function containersChanged()
    local char=currentCharacter()
    local bag=me:FindFirstChildOfClass("Backpack")
    if char==state.character and bag==state.backpack then return end
    disconnect(state.containerConnections)
    state.character=char state.backpack=bag state.dirty=true
    local function changed()
        state.dirty=true
        if review then review()end
    end
    if char then
        connect(char.ChildAdded,changed,state.containerConnections)
        connect(char.ChildRemoved,changed,state.containerConnections)
    end
    if bag then
        connect(bag.ChildAdded,changed,state.containerConnections)
        connect(bag.ChildRemoved,changed,state.containerConnections)
    end
end
review=function()
    containersChanged()
    state.dirty=false state.nextScan=os.clock()+0.15
    changeBomb(findBomb())
end
local function angle(vector)
    if vector.X*vector.X+vector.Z*vector.Z<0.000001 then return nil end
    return math.atan2(-vector.X,-vector.Z)
end
local function delta(a,b)return(a-b+math.pi)%(2*math.pi)-math.pi end
local function forward(yaw)return Vector3.new(-math.sin(yaw),0,-math.cos(yaw))end
local function spring(position,velocity,goal,omega,dt)
    local offset=position-goal
    local change=(velocity+omega*offset)*dt
    local decay=math.exp(-omega*dt)
    return goal+(offset+change)*decay,(velocity-omega*change)*decay
end
local function followCamera(ownRoot,targetRoot,camera,dt)
    local focus=camera.Focus.Position
    local native=camera.CFrame
    local offset=native.Position-focus
    local radius=math.sqrt(offset.X*offset.X+offset.Z*offset.Z)
    local nativeYaw=angle(radius>0.08 and(focus-native.Position)or native.LookVector)
    local rawGoal=angle(targetRoot.Position-ownRoot.Position)
    if not nativeYaw or not rawGoal then resetCamera(false)return end
    local memory=state.cameraMemory
    if not memory or memory.camera~=camera or dt<=0 or dt>0.25 then
        memory={camera=camera,followYaw=nativeYaw-state.manualOffset,velocity=0,
            goal=rawGoal,lastOutput=nil}
        state.cameraMemory=memory
    end
    if memory.lastOutput then
        -- The native CameraModule has just run. Preserve its whole sampled manual delta.
        -- No +/-60-degree arc and no per-frame degree cap.
        state.manualOffset=state.manualOffset+delta(nativeYaw,memory.lastOutput)
    end
    memory.goal=memory.goal+delta(rawGoal,memory.goal)
    local springGoal=memory.followYaw+delta(memory.goal,memory.followYaw)
    memory.followYaw,memory.velocity=spring(memory.followYaw,memory.velocity,springGoal,
        4/state.smoothSeconds,math.max(dt,0))
    local outputYaw=memory.followYaw+state.manualOffset
    local direction=forward(outputYaw)
    if radius>0.08 then
        local desired=focus-direction*radius+Vector3.new(0,offset.Y,0)
        -- Collision check for the camera's orbit; never moves the character.
        local ray=desired-focus
        if ray.Magnitude>0.01 then
            local params=RaycastParams.new()
            params.FilterType=Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances={currentCharacter(),camera}
            local hit=Workspace:Raycast(focus,ray,params)
            if hit then desired=focus+ray.Unit*math.max(0.05,math.min(ray.Magnitude,hit.Distance-0.25))end
        end
        camera.CFrame=CFrame.lookAt(desired,focus,Vector3.new(0,1,0))
    else
        local look=native.LookVector
        local horizontal=math.sqrt(look.X*look.X+look.Z*look.Z)
        local pitched=direction*horizontal+Vector3.new(0,look.Y,0)
        camera.CFrame=CFrame.lookAt(native.Position,native.Position+pitched,Vector3.new(0,1,0))
    end
    memory.lastOutput=angle(camera.CFrame.LookVector)or outputYaw
    state.cameraWrites=state.cameraWrites+1
end
local function update(dt)
    containersChanged()
    if state.dirty or os.clock()>=state.nextScan or state.bomb and not isOwned(state.bomb)then review()end
    if state.enabled and state.bomb and not state.acquired and os.clock()>=state.nextAcquire then
        state.nextAcquire=os.clock()+0.1 acquire()
    end
    local camera=Workspace.CurrentCamera
    local ownRoot=rootOf(currentCharacter())
    local target=state.target
    local targetRoot=target and target.Character==state.lockedCharacter and rootOf(state.lockedCharacter)or nil
    if not state.enabled then state.status="Desligado"
    elseif not state.bomb then state.status="Armado · aguardando bomba"
    elseif not ownRoot then state.status="Pausado · personagem indisponivel"
    elseif not state.acquired then state.status="Bomba recebida · procurando alvo"
    elseif not target or not targetRoot then state.status="Alvo indisponivel · aguardando nova bomba"
    elseif not state.focused then state.status="Pausado · sem foco"
    elseif not camera or camera.CameraType==Enum.CameraType.Scriptable then state.status="Pausado · camera do jogo"
    else
        state.status="Seguindo: "..target.Name
        followCamera(ownRoot,targetRoot,camera,dt)
        if os.clock()-state.lastUI>=0.15 then state.lastUI=os.clock()uiRefresh()end
        return
    end
    resetCamera(false)
    if os.clock()-state.lastUI>=0.15 then state.lastUI=os.clock()uiRefresh()end
end

-- Mobile button matches the reference: 140x50, red/green, hold 0.5 s to drag.
local function ui(class,properties,parent)
    local object=Instance.new(class)
    for key,value in pairs(properties)do object[key]=value end
    object.Parent=parent return object
end
local gui=ui("ScreenGui",{Name="CM_AutoCamera",ResetOnSpawn=false,DisplayOrder=1000,
    IgnoreGuiInset=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},playerGui)
local function rounded(object,radius)ui("UICorner",{CornerRadius=UDim.new(0,radius or 10)},object)end
local function button(name,text,x,y,w,h,parent)
    local object=ui("TextButton",{Name=name,Text=text,Position=UDim2.fromOffset(x,y),
        Size=UDim2.fromOffset(w,h),BackgroundColor3=Color3.fromRGB(28,29,34),BorderSizePixel=0,
        Font=Enum.Font.GothamBold,TextSize=13,TextColor3=Color3.fromRGB(238,239,243),
        TextStrokeTransparency=1,AutoButtonColor=false,Active=true,ZIndex=10},parent or gui)
    rounded(object,12)return object
end
local inset=GuiService:GetGuiInset()
local initialY=math.max(6,inset.Y-6)
local main=button("AutoCameraButton","Auto Camera Off",150,initialY,140,50)
main.TextScaled=true main.BackgroundColor3=Color3.fromRGB(180,38,45)
ui("UITextSizeConstraint",{MinTextSize=10,MaxTextSize=17},main)
local menu=button("MenuButton","≡",86,initialY,54,54)
menu.BackgroundColor3=Color3.fromRGB(0,0,0)menu.TextSize=22 rounded(menu,27)
local panel=ui("Frame",{Name="Panel",Position=UDim2.fromOffset(14,80),Size=UDim2.fromOffset(272,278),
    BackgroundColor3=Color3.fromRGB(15,16,19),BorderSizePixel=0,Visible=false,Active=true,ZIndex=20},gui)
rounded(panel,14)
ui("UIStroke",{Color=Color3.fromRGB(44,45,52),Thickness=1},panel)
local function label(name,text,x,y,w,h,parent)
    return ui("TextLabel",{Name=name,Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),
        BackgroundTransparency=1,TextColor3=Color3.fromRGB(200,203,213),Font=Enum.Font.Gotham,
        TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true,ZIndex=21},parent or panel)
end
local title=label("DragHandle","AUTO CAMERA",14,5,164,32)
title.Active=true title.Font=Enum.Font.GothamBold
local hide=button("Hide","−",201,8,26,26,panel)hide.ZIndex=22
local close=button("Close","×",233,8,26,26,panel)close.ZIndex=22
local status=label("Status","Desligado",14,44,244,34)
local bombLabel=label("BombStatus","Bomba: nenhuma",14,80,244,22)
local targetLabel=label("TargetStatus","Alvo: nenhum",14,103,244,22)
label("SmoothLabel","Suavidade (s)",14,137,144,28)
local function input(name,text,x,y,w)
    local box=ui("TextBox",{Name=name,Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,28),
        BackgroundColor3=Color3.fromRGB(27,28,34),BorderSizePixel=0,ClearTextOnFocus=false,
        Font=Enum.Font.Gotham,TextSize=12,TextColor3=Color3.fromRGB(230,232,239),ZIndex=22},panel)
    rounded(box,7)return box
end
local smoothBox=input("SmoothSeconds","0.22",185,137,73)
label("BombNameLabel","Nome da bomba",14,174,122,28)
local bombBox=input("BombName","",140,174,118)bombBox.PlaceholderText="Automatico"
local team=button("TeamCheck","Ignorar aliados: OFF",14,212,244,28,panel)team.ZIndex=22
local recenter=button("Recenter","Recentrar",14,248,116,22,panel)recenter.ZIndex=22 recenter.TextSize=11
local console=button("Console","Console",142,248,116,22,panel)console.ZIndex=22 console.TextSize=11
local mini=button("Mini","CAM · OFF",150,initialY,100,30)mini.Visible=false
local function clampPosition(object)
    local camera=Workspace.CurrentCamera
    local view=camera and camera.ViewportSize or Vector2.new(845,420)
    local w,h=object.Size.X.Offset,object.Size.Y.Offset
    object.Position=UDim2.fromOffset(math.clamp(object.Position.X.Offset,0,math.max(0,view.X-w)),
        math.clamp(object.Position.Y.Offset,0,math.max(0,view.Y-h)))
end
local drags={}
local function drag(handle,object,hold)
    connect(handle.InputBegan,function(event)
        if event.UserInputType~=Enum.UserInputType.Touch and event.UserInputType~=Enum.UserInputType.MouseButton1 then return end
        drags[handle]={input=event,start=event.Position,position=object.Position,
            since=os.clock(),moved=false,cancelled=false,object=object,hold=hold or 0}
    end)
end
connect(UIS.InputChanged,function(event)
    for handle,record in pairs(drags)do
        if event==record.input or record.input.UserInputType==Enum.UserInputType.MouseButton1
            and event.UserInputType==Enum.UserInputType.MouseMovement then
            local movement=event.Position-record.start
            if os.clock()-record.since<record.hold then
                if movement.Magnitude>=10 then record.cancelled=true handle:SetAttribute("LastDrag",os.clock())end
            elseif not record.cancelled and movement.Magnitude>=3 then
                record.moved=true handle:SetAttribute("LastDrag",os.clock())
                record.object.Position=UDim2.fromOffset(record.position.X.Offset+movement.X,record.position.Y.Offset+movement.Y)
                clampPosition(record.object)
            end
        end
    end
end)
connect(UIS.InputEnded,function(event)
    for handle,record in pairs(drags)do
        if event==record.input then
            if record.moved or record.cancelled then handle:SetAttribute("LastDrag",os.clock())end
            drags[handle]=nil
        end
    end
end)
local function tapped(object)return os.clock()-(object:GetAttribute("LastDrag")or-math.huge)>0.32 end
drag(main,main,0.5)drag(menu,menu,0)drag(title,panel,0)drag(mini,mini,0.5)
uiRefresh=function()
    main.Text=state.enabled and"Auto Camera On"or"Auto Camera Off"
    main.BackgroundColor3=state.enabled and Color3.fromRGB(34,177,76)or Color3.fromRGB(180,38,45)
    mini.Text=state.enabled and(state.bomb and"CAM · ON"or"CAM · WAIT")or"CAM · OFF"
    status.Text=state.status
    bombLabel.Text="Bomba: "..(state.bomb and state.bomb.Name or"nenhuma")
    targetLabel.Text="Alvo: "..(state.target and state.target.Name or(state.acquired and"indisponivel"or"nenhum"))
    team.Text="Ignorar aliados: "..(state.teamCheck and"ON"or"OFF")
end
connect(main.Activated,function()
    if not tapped(main)then return end
    state.enabled=not state.enabled resetCamera(false)review()acquire()
    state.status=state.enabled and"Armado"or"Desligado"
    log(state.enabled and"Ativado; aguarda posse da bomba"or"Desativado")uiRefresh()
end)
connect(menu.Activated,function()
    if not tapped(menu)then return end
    state.panelOpen=not state.panelOpen panel.Visible=state.panelOpen clampPosition(panel)
end)
connect(hide.Activated,function()
    state.hidden=true state.panelOpen=false
    panel.Visible=false main.Visible=false menu.Visible=false
    mini.Position=main.Position clampPosition(mini)mini.Visible=true
end)
connect(mini.Activated,function()
    if not tapped(mini)then return end
    state.hidden=false mini.Visible=false main.Visible=true menu.Visible=true
    state.panelOpen=true panel.Visible=true clampPosition(panel)
end)
connect(team.Activated,function()
    state.teamCheck=not state.teamCheck
    -- An existing lock survives setting changes, too.
    if not state.acquired then acquire()end
    uiRefresh()
end)
connect(recenter.Activated,function()resetCamera(true)log("Giro manual recentrado")end)
connect(smoothBox.FocusLost,function()
    local value=tonumber((smoothBox.Text:gsub(",",".")))
    if value and value==value and value<math.huge then state.smoothSeconds=math.clamp(value,0.08,0.8)end
    smoothBox.Text=string.format("%.2f",state.smoothSeconds)
end)
connect(bombBox.FocusLost,function()
    state.bombName=bombBox.Text:match("^%s*(.-)%s*$")or""
    state.dirty=true review()uiRefresh()
    log(state.bombName==""and"Deteccao automatica da bomba"or"Nome exato da bomba: "..state.bombName)
end)
connect(console.Activated,function()
    local names={}
    local function scan(container)
        if container then for _,child in ipairs(container:GetChildren())do
            if child:IsA("Tool")or child:IsA("Model")or child:IsA("BasePart")then
                table.insert(names,child.Name.." ["..child.ClassName.."]")
            end
        end end
    end
    scan(currentCharacter())scan(me:FindFirstChildOfClass("Backpack"))
    log("Status="..state.status.." | bomba="..(state.bomb and state.bomb.Name or"nenhuma")
        .." | ciclo="..state.cycle.." | escritas_camera="..state.cameraWrites.." | erros="..state.errors
        .." | inventario="..table.concat(names,", "))
end)
state.cleanup=function()
    if not state.alive then return end
    state.alive=false state.enabled=false resetCamera(true)
    RunService:UnbindFromRenderStep(BIND)
    disconnect(state.connections)disconnect(state.containerConnections)
    drags={}
    gui:Destroy()
    if env[KEY]==state then env[KEY]=nil end
    log("Encerrado")
end
connect(close.Activated,state.cleanup)
connect(gui.Destroying,state.cleanup)
connect(me.CharacterRemoving,function(character)
    state.removingCharacter=character changeBomb(nil)containersChanged()
end)
connect(me.CharacterAdded,function()
    state.removingCharacter=nil changeBomb(nil)resetCamera(true)review()
end)
connect(me.ChildAdded,function(child)if child:IsA("Backpack")then review()end end)
connect(me.ChildRemoved,function(child)if child:IsA("Backpack")then review()end end)
connect(Players.PlayerRemoving,function(player)
    if player==state.target then
        state.target=nil resetCamera(false)
        log("Alvo saiu; aguarda a proxima bomba, sem trocar de jogador")
    end
end)
connect(UIS.WindowFocusReleased,function()state.focused=false resetCamera(false)end)
connect(UIS.WindowFocused,function()state.focused=true resetCamera(false)end)
RunService:BindToRenderStep(BIND,Enum.RenderPriority.Camera.Value+1,guarded(update))
review()uiRefresh()clampPosition(main)clampPosition(menu)clampPosition(panel)clampPosition(mini)
log("Carregado | toque em Auto Camera Off para armar | bomba automatica ou nome exato no menu")
