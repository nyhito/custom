-- CM AUTO EMPURRAR v1 | Punch | ativacao normal do item, sem chamadas diretas de remotes.
local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local me=Players.LocalPlayer if not me then return end
local env=_G
if type(getgenv)=="function"then local ok,value=pcall(getgenv)if ok and type(value)=="table"then env=value end end
for _,key in ipairs({"__CM_PUSH_DIAG_V1","__CM_PUSH_DIAG_V2","__CM_AUTO_PUSH_V1"})do
    local previous=env[key]if type(previous)=="table"and type(previous.close)=="function"then pcall(previous.close)end
end
local oldBridge=env.__CM_PUSH_PASSIVE_NAMECALL_V1
if type(oldBridge)=="table"then oldBridge.listener=nil end
local KEY="__CM_AUTO_PUSH_V1"
local state={alive=true,enabled=false,range=5,cooldown=1.65,turn=true,connections={},toolConnections={},attempts=0,swings=0,
    errors=0,nextAt=0,lastUpdate=-1,logs={},supported=game.GameId==1617185934}
env[KEY]=state
local gui,status,toggle,rangeBox,cooldownBox,popup
local function read(object,key)if not object then return nil end local ok,v=pcall(function()return object[key]end)if ok then return v end end
local function fmt(n)return type(n)=="number"and string.format("%.2f",n)or"NA"end
local function log(text)table.insert(state.logs,"+"..fmt(os.clock()).." "..text)if #state.logs>40 then table.remove(state.logs,1)end end
local function disconnect(list)for _,c in ipairs(list)do c:Disconnect()end for i=#list,1,-1 do list[i]=nil end end
local function rootOf(player)
    local char=player.Character return char and char:FindFirstChild("HumanoidRootPart"),char and char:FindFirstChildOfClass("Humanoid"),char
end
local function endFacing()
    local lock=state.facing state.facing=nil
    if lock and lock.hum.Parent and lock.hum.AutoRotate==false then pcall(function()lock.hum.AutoRotate=lock.auto end)end
end
local function release()
    local pending=state.releaseTool state.releaseTool=nil
    if pending and pending.tool.Parent then pcall(function()pending.tool:Deactivate()end)end
    endFacing()
end
local function guarded(callback)
    return function(...)
        if not state.alive then return end
        local ok,problem=pcall(callback,...)
        if not ok then state.errors=state.errors+1 state.enabled=false release()log("ERRO "..tostring(problem):sub(1,150))end
    end
end
local function connect(signal,callback,bucket)local c=signal:Connect(guarded(callback))table.insert(bucket or state.connections,c)return c end
local function weapon()
    local char=me.Character
    if char then for _,tool in ipairs(char:GetChildren())do if tool:IsA("Tool")and tool.Name=="Punch"then return tool end end end
end
local function toolChanged(tool,hum)
    local animator=hum and hum:FindFirstChildOfClass("Animator")
    if tool==state.tool and animator==state.animator then return end
    release()disconnect(state.toolConnections)state.tool=tool state.animator=animator
    if tool then
        connect(tool.Activated,function()state.nextAt=math.max(state.nextAt,os.clock()+state.cooldown)end,state.toolConnections)
        if animator then connect(animator.AnimationPlayed,function(track)
            local animation=read(track,"Animation")
            local id=tostring(animation and read(animation,"AnimationId")or""):match("%d+")
            if id=="7073107295"then
                state.swings=state.swings+1 state.nextAt=math.max(state.nextAt,os.clock()+state.cooldown)
                log("SWING observado")
            end
        end,state.toolConnections)end
    end
end
local function visible(origin,targetPosition)
    local params=RaycastParams.new()params.FilterType=Enum.RaycastFilterType.Exclude params.IgnoreWater=true
    local ignore={}for _,player in ipairs(Players:GetPlayers())do if player.Character then table.insert(ignore,player.Character)end end
    if Workspace.CurrentCamera then table.insert(ignore,Workspace.CurrentCamera)end
    params.FilterDescendantsInstances=ignore
    return Workspace:Raycast(origin,targetPosition-origin,params)==nil
end
local function nearest(root)
    local best,distance
    for _,player in ipairs(Players:GetPlayers())do if player~=me then
        local other,hum,char=rootOf(player)
        if other and hum and hum.Health>0 and char:IsDescendantOf(Workspace)and not char:FindFirstChildOfClass("ForceField")then
            local delta=other.Position-root.Position local d=delta.Magnitude
            local horizontal=Vector3.new(delta.X,0,delta.Z)
            local inFront=true
            if not state.turn and horizontal.Magnitude>.001 then
                local f=root.CFrame.LookVector local h=math.sqrt(f.X*f.X+f.Z*f.Z)
                inFront=h>.001 and(f.X*delta.X+f.Z*delta.Z)/(h*horizontal.Magnitude)>=math.cos(math.rad(75))
            end
            if d<=state.range and math.abs(delta.Y)<=4 and inFront and(not distance or d<distance)
                and visible(root.Position,other.Position)then best={player=player,root=other,hum=hum}distance=d end
        end
    end end
    return best,distance
end
local function faceTarget()
    local lock=state.facing if not lock then return end
    local root,hum=rootOf(me)
    if os.clock()>lock.untilTime or not state.enabled or root~=lock.root or hum~=lock.hum or hum.Health<=0
        or not state.tool or state.tool.Parent~=me.Character or not lock.target.Parent then endFacing()return end
    local position=root.Position local to=lock.target.Position
    if Vector3.new(to.X-position.X,0,to.Z-position.Z).Magnitude>.05 then
        root.CFrame=CFrame.lookAt(position,Vector3.new(to.X,position.Y,to.Z))
    end
end
local function tick()
    local now=os.clock()local root,hum= rootOf(me)local tool=weapon()
    toolChanged(tool,hum)
    if state.releaseTool and now>=state.releaseTool.at then
        local pending=state.releaseTool state.releaseTool=nil
        if pending.tool.Parent then pcall(function()pending.tool:Deactivate()end)end
    end
    faceTarget()
    if not state.supported then state.message="Jogo diferente"return end
    if not state.enabled then state.message="Desligado"return end
    if not tool then state.message="Equipe Punch"return end
    if not root or not hum or hum.Health<=0 or hum.Sit or hum.PlatformStand or root.Anchored then state.message="Aguardando personagem"return end
    if UIS:GetFocusedTextBox()then state.message="Pausado ao digitar"return end
    if now<state.nextAt then state.message="Intervalo: "..fmt(state.nextAt-now).."s"return end
    if not tool.Enabled then state.message="Item indisponivel"return end
    local target,distance=nearest(root)
    if not target then state.message="Aguardando jogador proximo"return end
    state.nextAt=now+state.cooldown
    if state.turn then
        state.facing={root=root,hum=hum,auto=hum.AutoRotate,target=target.root,untilTime=now+.28}
        hum.AutoRotate=false faceTarget()
    end
    state.attempts=state.attempts+1 state.message="Tentativa: "..target.player.Name
    log("ATIVAR alvo="..target.player.Name.." distancia="..fmt(distance).." intervalo="..fmt(state.cooldown).." virar="..tostring(state.turn))
    state.releaseTool={tool=tool,at=now+.06}
    tool:Activate()
end
local function ui(class,properties,parent)local o=Instance.new(class)for k,v in pairs(properties)do o[k]=v end o.Parent=parent return o end
local function corners(o)ui("UICorner",{CornerRadius=UDim.new(0,8)},o)end
gui=ui("ScreenGui",{Name="CM_Auto_Push",ResetOnSpawn=false,DisplayOrder=955,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},me:WaitForChild("PlayerGui"))
local panel=ui("Frame",{Size=UDim2.fromOffset(286,254),Position=UDim2.fromOffset(14,78),BackgroundColor3=Color3.fromRGB(17,19,24),BorderSizePixel=0},gui)corners(panel)
local function label(text,x,y,w,h,parent)return ui("TextLabel",{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,
    Font=Enum.Font.Gotham,TextSize=12,TextColor3=Color3.fromRGB(183,194,212),TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left},parent or panel)end
local function button(name,text,x,y,w,parent)local b=ui("TextButton",{Name=name,Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,30),BackgroundColor3=Color3.fromRGB(32,36,44),
    BorderSizePixel=0,Font=Enum.Font.Gotham,TextSize=12,TextColor3=Color3.fromRGB(230,236,245)},parent or panel)corners(b)return b end
local title=label("PUNCH / AUTO V1",12,0,190,36)title.Active=true title.Font=Enum.Font.GothamBold
local hide=button("Hide","−",218,3,27)local close=button("Close","×",249,3,25)
status=label("Equipe Punch e ative.",12,40,262,43)
toggle=button("Toggle","Ativar",12,90,262)
label("Alcance (studs)",12,131,178,27)
label("Intervalo (s)",12,166,178,27)
local function box(name,text,y)local b=ui("TextBox",{Name=name,Text=text,ClearTextOnFocus=false,Position=UDim2.fromOffset(209,y),Size=UDim2.fromOffset(65,28),BackgroundColor3=Color3.fromRGB(27,31,38),
    BorderSizePixel=0,TextColor3=Color3.fromRGB(233,239,246),Font=Enum.Font.Gotham,TextSize=12},panel)corners(b)return b end
rangeBox=box("Range","5",131)cooldownBox=box("Cooldown","1.65",166)
local turnButton=button("Turn","Virar: SIM",12,210,125)local reportButton=button("Report","Relatorio",149,210,125)
local mini=button("Mini","PUNCH / OFF",14,78,112,gui)mini.Visible=false
local function refresh()
    toggle.Text=state.enabled and"Desativar"or"Ativar"mini.Text=state.enabled and"PUNCH / ON"or"PUNCH / OFF"
    toggle.BackgroundColor3=state.enabled and Color3.fromRGB(32,67,56)or Color3.fromRGB(32,36,44)
    turnButton.Text=state.turn and"Virar: SIM"or"Virar: NAO"
    status.Text=tostring(state.message or"Equipe Punch").."\nTentativas: "..state.attempts.." | animacoes: "..state.swings.." | erros: "..state.errors
end
state.report=function()return"CM AUTO EMPURRAR v1 | PlaceId="..game.PlaceId.."\nativo="..tostring(state.enabled).." alcance="..fmt(state.range).." intervalo="..fmt(state.cooldown)
    .." virar="..tostring(state.turn).." tentativas="..state.attempts.." swings="..state.swings.." erros="..state.errors
    .."\nAtiva Punch pelo caminho normal; sem FireServer/InvokeServer diretos e sem hooks.\nAlcance e intervalo sao configuracoes de teste, nao limites confirmados do servidor.\n"..table.concat(state.logs,"\n")end
local function showReport()
    if popup then popup:Destroy()end
    local view=Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(840,420)
    local w,h=math.min(650,view.X-24),math.min(330,view.Y-28)
    popup=ui("Frame",{Position=UDim2.fromScale(.5,.5),AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(w,h),BackgroundColor3=Color3.fromRGB(17,19,24),BorderSizePixel=0},gui)corners(popup)
    local report=state.report()
    local text=ui("TextBox",{Text=report,ClearTextOnFocus=false,MultiLine=true,TextWrapped=true,Position=UDim2.fromOffset(12,48),Size=UDim2.new(1,-24,1,-60),BackgroundColor3=Color3.fromRGB(24,27,33),
        TextColor3=Color3.fromRGB(220,228,239),Font=Enum.Font.Code,TextSize=11,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top},popup)
    local copy=button("Copy","Copiar",12,8,100,popup)local done=button("Done","Fechar",w-112,8,100,popup)
    copy.Activated:Connect(function()if type(setclipboard)=="function"then local ok=pcall(setclipboard,report)if ok then copy.Text="Copiado"return end end text:CaptureFocus()text.CursorPosition=#text.Text+1 text.SelectionStart=1 end)
    done.Activated:Connect(function()if popup then popup:Destroy()popup=nil end end)
end
connect(toggle.Activated,function()state.enabled=not state.enabled if not state.enabled then release()end refresh()end)
connect(turnButton.Activated,function()state.turn=not state.turn if not state.turn then endFacing()end refresh()end)
connect(rangeBox.FocusLost,function()local n=tonumber(rangeBox.Text)if n and n==n then state.range=math.clamp(n,1,8)end rangeBox.Text=tostring(state.range)end)
connect(cooldownBox.FocusLost,function()local n=tonumber(cooldownBox.Text)if n and n==n then state.cooldown=math.clamp(n,.8,3)end cooldownBox.Text=fmt(state.cooldown)end)
connect(reportButton.Activated,showReport)
connect(hide.Activated,function()panel.Visible=false mini.Position=panel.Position mini.Visible=true end)
connect(mini.Activated,function()panel.Visible=true mini.Visible=false end)
local dragging
connect(title.InputBegan,function(input)if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then dragging={input=input,start=input.Position,position=panel.Position}end end)
connect(UIS.InputChanged,function(input)
    if not dragging or input~=dragging.input and input.UserInputType~=Enum.UserInputType.MouseMovement then return end
    local delta=input.Position-dragging.start local view=Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(840,420)
    panel.Position=UDim2.fromOffset(math.clamp(dragging.position.X.Offset+delta.X,0,math.max(0,view.X-286)),math.clamp(dragging.position.Y.Offset+delta.Y,0,math.max(0,view.Y-36)))
end)
connect(UIS.InputEnded,function(input)if dragging and input==dragging.input then dragging=nil end end)
connect(RunService.PreSimulation,function()tick()end)
connect(RunService.Heartbeat,function()if os.clock()-state.lastUpdate>.15 then state.lastUpdate=os.clock()refresh()end end)
state.close=function()
    if not state.alive then return end
    state.enabled=false release()state.alive=false disconnect(state.connections)disconnect(state.toolConnections)
    gui:Destroy()if env[KEY]==state then env[KEY]=nil end
end
connect(close.Activated,state.close)connect(gui.Destroying,state.close)
refresh()
print("[CM AUTO EMPURRAR v1] carregado | equipe Punch | alcance 5 | intervalo 1.65 | toque Ativar")
