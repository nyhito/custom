-- CM CAMERA AIM v1 | M16/M4 | mira pela camera; disparo normal do jogo.
-- A mira so atua em primeira pessoa/shiftlock. Paredes verificadas da camera e da arma.
local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local me=Players.LocalPlayer if not me then return end
local env=_G
if type(getgenv)=="function"then local ok,v=pcall(getgenv)if ok and type(v)=="table"then env=v end end
for _,key in ipairs({"__CM_M16_SILENT_AIM_V1","__CM_M16_SILENT_AIM_V2","__CM_M16_SILENT_AIM_V3","__CM_M16_SILENT_AIM_V4","__CM_M16_SILENT_AIM_V5"})do
    local c=env[key]local previous=type(c)=="table"and(c.current or c.listener)
    if type(previous)=="table"and type(previous.stop)=="function"then pcall(previous.stop)end
end
local KEY="__CM_CAMERA_AIM_V1"
local old=env[KEY]if type(old)=="table"and type(old.close)=="function"then pcall(old.close)end
local state={alive=true,enabled=false,hitboxEnabled=false,hitboxSize=6,showHitbox=true,teamCheck=false,recoil=true,
    connections={},toolConnections={},hitboxes={},hitboxCount=0,errors=0,writes=0,wallRejects=0,mode="aguardando",modeSource="NA",
    nextSelect=0,nextBoxes=0,nextUI=0,nextModule=0,focused=true,supported=game.GameId==1617185934}
env[KEY]=state
local gui,status,toggle,boxButton,boxSizeLabel,teamButton,recoilButton,showBoxButton,mini,popup
local function read(o,k)if not o then return nil end local ok,v=pcall(function()return o[k]end)if ok then return v end end
local function fmt(v)return type(v)=="number"and string.format("%.2f",v)or"NA"end
local function disconnect(list)for _,c in ipairs(list)do c:Disconnect()end for i=#list,1,-1 do list[i]=nil end end
local function restoreBox(part,entry)
    for key,value in pairs(entry.original)do pcall(function()if part[key]==entry.applied[key]then part[key]=value end end)end
    if entry.box then entry.box:Destroy()end state.hitboxes[part]=nil
end
local function restoreAll()
    local parts={}for part in pairs(state.hitboxes)do table.insert(parts,part)end
    for _,part in ipairs(parts)do restoreBox(part,state.hitboxes[part])end state.hitboxCount=0
end
local function clearTarget()state.target=nil state.part=nil state.targetDistance=nil state.aimAt=nil state.targetSince=nil end
local function guarded(callback)
    return function(...)
        if not state.alive then return end
        local ok,problem=pcall(callback,...)
        if not ok then
            state.errors=state.errors+1 state.lastError=tostring(problem):sub(1,180)state.enabled=false state.hitboxEnabled=false
            clearTarget()restoreAll()state.message="Pausado por erro"
        end
    end
end
local function connect(signal,callback,bucket)local c=signal:Connect(guarded(callback))table.insert(bucket or state.connections,c)return c end
local function weapon()
    local char=me.Character
    if char then for _,tool in ipairs(char:GetChildren())do
        if tool:IsA("Tool")and(tool.Name=="M16"or tool.Name=="M4")then return tool end
    end end
end
local function enemy(other)
    if other==me then return nil end
    if state.teamCheck and me.Team~=nil and not me.Neutral and not other.Neutral and me.Team==other.Team then return nil end
    local char=other.Character local hum=char and char:FindFirstChildOfClass("Humanoid")
    if not char or not char:IsDescendantOf(Workspace)or not hum or hum.Health<=0 or char:FindFirstChildOfClass("ForceField")then return nil end
    return char,hum
end
local function updateHitboxes()
    if not state.supported or not state.hitboxEnabled or not weapon()then restoreAll()return end
    local desired={}
    for _,other in ipairs(Players:GetPlayers())do
        local char=enemy(other)local torso=char and(char:FindFirstChild("Torso")or char:FindFirstChild("UpperTorso"))
        if torso and torso:IsA("BasePart")then desired[torso]=true end
    end
    local remove={}for part in pairs(state.hitboxes)do if not desired[part]then table.insert(remove,part)end end
    for _,part in ipairs(remove)do restoreBox(part,state.hitboxes[part])end
    local count=0
    for part in pairs(desired)do
        local entry=state.hitboxes[part]
        if not entry then
            entry={original={Size=part.Size,CanCollide=part.CanCollide,CanQuery=part.CanQuery,Massless=part.Massless,Transparency=part.Transparency},applied={}}
            state.hitboxes[part]=entry
        end
        local size=Vector3.new(state.hitboxSize,state.hitboxSize,state.hitboxSize)
        local values={Size=size,CanCollide=false,CanQuery=true,Massless=true,Transparency=state.showHitbox and .88 or 1}
        for key,value in pairs(values)do part[key]=value entry.applied[key]=value end
        if not entry.box then
            local box=Instance.new("BoxHandleAdornment")box.Name="CM_Aim_Hitbox"box.Adornee=part box.AlwaysOnTop=false box.ZIndex=1
            box.Transparency=.82 box.Color3=Color3.fromRGB(255,194,84)box.Parent=gui entry.box=box
        end
        entry.box.Size=size entry.box.Visible=state.showHitbox count=count+1
    end
    state.hitboxCount=count
end
local function moduleLock()
    local module=state.playerModule
    if type(module)~="table"or type(module.GetCameras)~="function"then return false end
    local ok,value=pcall(function()
        local cameras=module:GetCameras()
        local control=cameras.activeMouseLockController or cameras.mouseLockController
        if not control and type(cameras.GetMouseLockController)=="function"then control=cameras:GetMouseLockController()end
        if control and type(control.GetIsMouseLocked)=="function"then return control:GetIsMouseLocked()==true end
        local active=cameras.activeCameraController
        return active and type(active.GetIsMouseLocked)=="function"and active:GetIsMouseLocked()==true or false
    end)
    return ok and value==true
end
local function gate(camera,char,hum,root)
    if not camera or camera.CameraType==Enum.CameraType.Scriptable then return false,"camera especial"end
    local subject=camera.CameraSubject
    if subject and subject~=hum and subject~=char and not subject:IsDescendantOf(char)then return false,"observando outro personagem"end
    local head=char:FindFirstChild("Head")or root
    local distance=(camera.CFrame.Position-head.Position).Magnitude state.headDistance=distance
    local focus=read(camera,"Focus")local focusDistance=focus and(camera.CFrame.Position-focus.Position).Magnitude or math.huge
    if distance<=1.15 or(focusDistance<=.9 and distance<=2)then return true,"primeira pessoa"end
    if UIS.MouseBehavior==Enum.MouseBehavior.LockCenter then return true,"shiftlock / cursor central"end
    if moduleLock()then return true,"shiftlock / PlayerModule"end
    for _,object in ipairs({me,char,me:FindFirstChild("PlayerScripts")or false,me:FindFirstChild("PlayerGui")or false})do if object then
        for _,name in ipairs({"ShiftLockActive","IsShiftLocked","IsMouseLocked","MouseLocked","ShiftLocked"})do
            if object:GetAttribute(name)==true then return true,"shiftlock / "..name end
        end
    end end
    -- Shiftlock mobile customizado costuma deslocar o ombro e controlar a rotacao do corpo.
    local offset=read(hum,"CameraOffset")
    if typeof(offset)=="Vector3"and math.abs(offset.X)>=.6 and math.abs(offset.X)<=4 and hum.AutoRotate==false then
        local a=root.CFrame.LookVector local b=camera.CFrame.LookVector
        local ah=math.sqrt(a.X*a.X+a.Z*a.Z)local bh=math.sqrt(b.X*b.X+b.Z*b.Z)
        if ah>.01 and bh>.01 and(a.X*b.X+a.Z*b.Z)/(ah*bh)>.97 then return true,"shiftlock / ombro mobile"end
    end
    return false,"terceira pessoa livre"
end
local params=RaycastParams.new()params.FilterType=Enum.RaycastFilterType.Exclude params.IgnoreWater=true
local function updateFilter(camera)
    local ignore={camera}
    for _,player in ipairs(Players:GetPlayers())do if player.Character then table.insert(ignore,player.Character)end end
    -- Ignorar os personagens faz a caixa ampliada nunca esconder uma parede do teste de visibilidade.
    params.FilterDescendantsInstances=ignore
end
local function originFor(tool,camera)
    local muzzle=tool:FindFirstChild("Muzzle",true)
    if muzzle and muzzle:IsA("Attachment")then return muzzle.WorldPosition end
    local handle=tool:FindFirstChild("ToolHandle")or tool:FindFirstChild("Handle")
    if handle and handle:IsA("BasePart")then return handle.Position end
    return camera.CFrame.Position
end
local function lineClear(origin,point)
    local direction=point-origin
    if direction.Magnitude<.01 then return true end
    return Workspace:Raycast(origin,direction,params)==nil
end
local function pointFor(other,camera,origin)
    local char=enemy(other)if not char then return nil end
    for _,name in ipairs({"Torso","UpperTorso","Head","HumanoidRootPart"})do
        local part=char:FindFirstChild(name)
        if part and part:IsA("BasePart")then
            local screen,onScreen=camera:WorldToViewportPoint(part.Position)
            if onScreen and screen.Z>0 then
                if lineClear(camera.CFrame.Position,part.Position)and lineClear(origin,part.Position)then return part end
                state.wallRejects=state.wallRejects+1
            end
        end
    end
end
local function selectTarget(root,camera,origin)
    local candidates={}
    for _,other in ipairs(Players:GetPlayers())do
        local char=enemy(other)
        local part=char and(char:FindFirstChild("HumanoidRootPart")or char:FindFirstChild("Torso")or char:FindFirstChild("UpperTorso"))
        if part then
            local distance=(part.Position-root.Position).Magnitude
            if distance<=600 then table.insert(candidates,{player=other,distance=distance})end
        end
    end
    table.sort(candidates,function(a,b)
        if math.abs(a.distance-b.distance)<.001 then return a.player.UserId<b.player.UserId end
        return a.distance<b.distance
    end)
    for _,item in ipairs(candidates)do
        local part=pointFor(item.player,camera,origin)
        if part then return item.player,part,item.distance end
    end
end
local function bindTool(tool)
    if tool==state.tool then return end
    disconnect(state.toolConnections)state.tool=tool state.firing=false state.fireUntil=0 clearTarget()state.nextSelect=0
    if not tool then restoreAll()return end
    local activated=read(tool,"Activated")local deactivated=read(tool,"Deactivated")
    if activated then connect(activated,function()state.firing=true state.fireUntil=os.clock()+.18 end,state.toolConnections)end
    if deactivated then connect(deactivated,function()state.firing=false state.fireUntil=os.clock()+.12 end,state.toolConnections)end
end
local function step(dt)
    local char=me.Character local hum=char and char:FindFirstChildOfClass("Humanoid")
    local root=char and char:FindFirstChild("HumanoidRootPart")local camera=Workspace.CurrentCamera
    local tool=weapon()bindTool(tool)
    local allowed,source=false,"aguardando personagem"
    if root and hum and hum.Health>0 and camera then allowed,source=gate(camera,char,hum,root)end
    state.mode=allowed and"permitido"or"em espera"state.modeSource=source
    if not state.supported then clearTarget()state.message="Jogo diferente"return end
    if not state.enabled then clearTarget()state.message="Mira desligada"return end
    if not tool then clearTarget()state.message="Equipe M16/M4"return end
    if not root or not hum or hum.Health<=0 or hum.PlatformStand or hum.Sit then clearTarget()state.message="Aguardando personagem"return end
    if not state.focused or UIS:GetFocusedTextBox()then clearTarget()state.message="Pausado ao digitar/fora da tela"return end
    if not allowed then clearTarget()state.message="Armado | ative 1a pessoa ou shiftlock"return end
    updateFilter(camera)local origin=originFor(tool,camera)local now=os.clock()
    local part
    if state.target then part=pointFor(state.target,camera,origin)end
    if not part or now>=state.nextSelect then
        local target,newPart,distance=selectTarget(root,camera,origin)state.nextSelect=now+.05
        if target~=state.target then state.targetSince=now end
        state.target=target state.part=newPart state.targetDistance=distance part=newPart
    else state.part=part end
    if not part then clearTarget()state.message="Sem jogador visivel"return end
    local position=camera.CFrame.Position local delta=part.Position-position
    if delta.Magnitude<.01 then clearTarget()return end
    local current=camera.CFrame local dot=math.clamp(current.LookVector:Dot(delta.Unit),-1,1)
    local errorAngle=math.deg(math.acos(dot))
    local response=25
    if state.recoil then
        if state.firing or now<(state.fireUntil or 0)then response=110
        elseif errorAngle<=4 and now-(state.targetSince or now)>.06 then response=75 end
    end
    local alpha=1-math.exp(-response*math.clamp(dt or 1/60,.001,.1))
    camera.CFrame=current:Lerp(CFrame.lookAt(position,part.Position),alpha)
    state.writes=state.writes+1 state.lastAngle=errorAngle state.aimAt=part.Position
    state.message=state.target.Name.." | "..fmt(state.targetDistance).." studs"
end
local function ui(class,properties,parent)local o=Instance.new(class)for k,v in pairs(properties)do o[k]=v end o.Parent=parent return o end
local function corners(o)ui("UICorner",{CornerRadius=UDim.new(0,8)},o)end
gui=ui("ScreenGui",{Name="CM_Camera_Aim",ResetOnSpawn=false,DisplayOrder=960,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},me:WaitForChild("PlayerGui"))
local panel=ui("Frame",{Position=UDim2.fromOffset(14,78),Size=UDim2.fromOffset(296,252),BackgroundColor3=Color3.fromRGB(17,19,24),BorderSizePixel=0},gui)corners(panel)
local function label(text,x,y,w,h,parent)return ui("TextLabel",{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,Font=Enum.Font.Gotham,TextSize=12,
    TextColor3=Color3.fromRGB(184,195,213),TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left},parent or panel)end
local function button(name,text,x,y,w,parent)local b=ui("TextButton",{Name=name,Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,30),BorderSizePixel=0,BackgroundColor3=Color3.fromRGB(32,36,44),
    TextColor3=Color3.fromRGB(231,237,246),Font=Enum.Font.Gotham,TextSize=12},parent or panel)corners(b)return b end
local title=label("M16 / CAMERA AIM",12,0,204,36)title.Active=true title.Font=Enum.Font.GothamBold
local hide=button("Hide","−",228,3,26)local close=button("Close","×",260,3,25)
status=label("Ative e use 1a pessoa/shiftlock.",12,40,272,42)
toggle=button("Toggle","Ativar",12,89,272)
boxButton=button("Hitbox","Hitbox: OFF",12,130,122)
boxSizeLabel=label("6 studs",141,130,77,30)
local down=button("BoxDown","−",221,130,27)local up=button("BoxUp","+",257,130,27)
recoilButton=button("Recoil","Estabilizar: ON",12,170,130)
teamButton=button("Team","Aliados: incluir",154,170,130)
local reportButton=button("Report","Informacoes",12,210,130)
showBoxButton=button("ShowBox","Caixas: SIM",154,210,130)
mini=button("Mini","AIM / OFF",14,78,108,gui)mini.Visible=false
local function refresh()
    toggle.Text=state.enabled and"Desativar"or"Ativar"
    toggle.BackgroundColor3=state.enabled and Color3.fromRGB(32,67,56)or Color3.fromRGB(32,36,44)
    mini.Text=not state.enabled and"AIM / OFF"or state.target and"AIM / ON"or"AIM / ESPERA"
    local mode=state.mode=="permitido"and(state.modeSource=="primeira pessoa"and"Primeira pessoa"or"Shiftlock ativo")or"Em espera"
    status.Text=tostring(state.message or"Aguardando").."\n"..mode
    boxButton.Text=state.hitboxEnabled and"Hitbox: ON"or"Hitbox: OFF"boxSizeLabel.Text=state.hitboxSize.." studs"
    recoilButton.Text=state.recoil and"Estabilizar: ON"or"Estabilizar: OFF"
    teamButton.Text=state.teamCheck and"Aliados: ignorar"or"Aliados: incluir"
    showBoxButton.Text=state.showHitbox and"Caixas: SIM"or"Caixas: NAO"
end
state.report=function()return"CM CAMERA AIM v1 | PlaceId="..game.PlaceId.."\nativo="..tostring(state.enabled).." modo="..state.mode.." fonte="..state.modeSource
    .." distancia_camera_cabeca="..fmt(state.headDistance).." MouseBehavior="..tostring(UIS.MouseBehavior)
    .."\nalvo="..tostring(state.target and state.target.Name).." distancia="..fmt(state.targetDistance).." erro_angular="..fmt(state.lastAngle)
    .."\nestabilizar="..tostring(state.recoil).." escritas_camera="..state.writes.." bloqueios_visibilidade="..state.wallRejects
    .." hitboxes="..state.hitboxCount.." tamanho="..state.hitboxSize.." erros="..state.errors
    .."\nSelecao pelo menor afastamento no mundo entre jogadores visiveis na tela. Parede checada da camera e da arma."
    .."\nDisparo manual do jogo; sem hooks de tiro, sem remotes e sem alteracao da direcao de projeteis."
    .."\nEstabilizacao corrige a camera enquanto ha alvo; nao remove dispersao da arma. Hitbox e local e nao confirma aceite no servidor."
    ..(state.lastError and"\nUltimo_erro="..state.lastError or"")end
local function showReport()
    if popup then popup:Destroy()end
    local view=Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(840,420)
    local w,h=math.min(650,view.X-24),math.min(330,view.Y-28)
    popup=ui("Frame",{Position=UDim2.fromScale(.5,.5),AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(w,h),BackgroundColor3=Color3.fromRGB(17,19,24),BorderSizePixel=0},gui)corners(popup)
    local text=state.report()
    local box=ui("TextBox",{Text=text,ClearTextOnFocus=false,MultiLine=true,TextWrapped=true,Position=UDim2.fromOffset(12,48),Size=UDim2.new(1,-24,1,-60),BackgroundColor3=Color3.fromRGB(24,27,33),
        TextColor3=Color3.fromRGB(220,228,239),Font=Enum.Font.Code,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top},popup)
    local copy=button("Copy","Copiar",12,8,100,popup)local done=button("Done","Fechar",w-112,8,100,popup)
    copy.Activated:Connect(function()if type(setclipboard)=="function"then local ok=pcall(setclipboard,text)if ok then copy.Text="Copiado"return end end box:CaptureFocus()box.CursorPosition=#box.Text+1 box.SelectionStart=1 end)
    done.Activated:Connect(function()if popup then popup:Destroy()popup=nil end end)
end
connect(toggle.Activated,function()state.enabled=not state.enabled if not state.enabled then clearTarget()end state.nextSelect=0 refresh()end)
connect(boxButton.Activated,function()state.hitboxEnabled=not state.hitboxEnabled updateHitboxes()refresh()end)
connect(down.Activated,function()state.hitboxSize=math.max(2,state.hitboxSize-1)updateHitboxes()refresh()end)
connect(up.Activated,function()state.hitboxSize=math.min(20,state.hitboxSize+1)updateHitboxes()refresh()end)
connect(showBoxButton.Activated,function()state.showHitbox=not state.showHitbox updateHitboxes()refresh()end)
connect(recoilButton.Activated,function()state.recoil=not state.recoil refresh()end)
connect(teamButton.Activated,function()state.teamCheck=not state.teamCheck clearTarget()state.nextSelect=0 updateHitboxes()refresh()end)
connect(reportButton.Activated,showReport)
connect(hide.Activated,function()panel.Visible=false mini.Position=panel.Position mini.Visible=true end)
connect(mini.Activated,function()panel.Visible=true mini.Visible=false end)
local focusLost=read(UIS,"WindowFocusReleased")local focusGained=read(UIS,"WindowFocused")
if focusLost then connect(focusLost,function()state.focused=false clearTarget()end)end
if focusGained then connect(focusGained,function()state.focused=true end)end
local dragging
connect(title.InputBegan,function(input)if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then dragging={input=input,start=input.Position,position=panel.Position}end end)
connect(UIS.InputChanged,function(input)
    if not dragging or input~=dragging.input and input.UserInputType~=Enum.UserInputType.MouseMovement then return end
    local delta=input.Position-dragging.start local view=Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(840,420)
    panel.Position=UDim2.fromOffset(math.clamp(dragging.position.X.Offset+delta.X,0,math.max(0,view.X-296)),math.clamp(dragging.position.Y.Offset+delta.Y,0,math.max(0,view.Y-36)))
end)
connect(UIS.InputEnded,function(input)if dragging and input==dragging.input then dragging=nil end end)
connect(RunService.Heartbeat,function()
    local now=os.clock()
    if now>=state.nextBoxes then state.nextBoxes=now+.15 updateHitboxes()end
    if now>=state.nextUI then state.nextUI=now+.15 refresh()end
    if not state.moduleAttempted and now>=state.nextModule then
        state.nextModule=now+1
        local scripts=me:FindFirstChild("PlayerScripts")local module=scripts and scripts:FindFirstChild("PlayerModule")
        if module and module:IsA("ModuleScript")then state.moduleAttempted=true local ok,value=pcall(require,module)if ok then state.playerModule=value end end
    end
end)
local binding="CM_Camera_Aim_"..tostring(me.UserId)
RunService:BindToRenderStep(binding,Enum.RenderPriority.Last.Value+1,guarded(step))
state.close=function()
    if not state.alive then return end
    state.alive=false state.enabled=false clearTarget()RunService:UnbindFromRenderStep(binding)
    disconnect(state.connections)disconnect(state.toolConnections)restoreAll()gui:Destroy()
    if env[KEY]==state then env[KEY]=nil end
end
connect(close.Activated,state.close)connect(gui.Destroying,state.close)
refresh()
print("[CM CAMERA AIM v1] carregado | 1a pessoa/shiftlock | disparo manual | toque Ativar")
