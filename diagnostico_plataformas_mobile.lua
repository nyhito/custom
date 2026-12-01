-- CM DODGEBALL AUTO v2 | Custom Minigames | mesmo nome de upload do diagnostico.
-- Bolas: trajetoria linear. Movimento: Humanoid:Move e pulo normal, sem alterar CFrame/WalkSpeed.
local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local me=Players.LocalPlayer
if not me then return end
local env=_G
if type(getgenv)=="function"then local ok,value=pcall(getgenv)if ok and type(value)=="table"then env=value end end
local KEY="__CM_DODGEBALL_AUTO_V2"
for _,key in ipairs({KEY,"__CM_DODGEBALL_AUTO_V1","__CM_DODGEBALL_DIAG_V1","__CM_PLATFORM_DIAG_V3","__CM_PLATFORM_DIAG_V2","__CM_PLATFORM_DIAG_V1"})do
    local old=env[key]if type(old)=="table"and type(old.close)=="function"then pcall(old.close)end
end
local ZERO=Vector3.new(0,0,0)
local state={alive=true,enabled=false,connections={},balls={},ids=setmetatable({},{__mode="k"}),nextId=0,command=nil,
    dodges=0,jumps=0,jumpRequests=0,jumpMissed=0,blocked=0,errors=0,ignoredGray=0,ignoredOwn=0,frames=0,
    stalled=0,planMsMax=0,frameInterval=.017,bodyParts={},nextBody=0,
    log={},team="desconhecido",lastScan=-10,lastUI=-10,lastJump=-10,lastAction=-10}
env[KEY]=state
local status,toggle,mini,gui,popup
local function read(object,key)
    if not object then return nil end
    local ok,value=pcall(function()return object[key]end)if ok then return value end
end
local function fmt(v)return type(v)=="number"and string.format("%.2f",v)or"NA"end
local function vector(v)return v and string.format("(%.1f,%.1f,%.1f)",v.X,v.Y,v.Z)or"NA"end
local function dot(a,b)return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
local function horizontal(v)return Vector3.new(v.X,0,v.Z)end
local function log(message)
    local line="+"..fmt(os.clock()).." "..message
    table.insert(state.log,line)if #state.log>55 then table.remove(state.log,1)end
end
local function colorClass(color)
    if typeof(color)~="Color3"then return"desconhecida"end
    if math.max(color.R,color.G,color.B)-math.min(color.R,color.G,color.B)<=.10 then return"cinza"end
    if color.R>=.30 and color.R>color.G+.18 and color.R>color.B+.10 then return"vermelho"end
    if color.B>=.30 and color.B>color.R+.16 and color.B>color.G+.08 then return"azul"end
    return"desconhecida"
end
local function teamWord(name)
    local red,blue=false,false
    for word in tostring(name):lower():gmatch("%a+")do
        if word=="red"or word=="vermelho"or word=="vermelha"then red=true end
        if word=="blue"or word=="azul"then blue=true end
    end
    if red and not blue then return"vermelho"end
    if blue and not red then return"azul"end
end
local function teamState()
    if me.Neutral then return"desconhecido"end
    local team=me.Team
    if not team then return"desconhecido"end
    local name=teamWord(team.Name)
    local color=read(team,"TeamColor")
    color=colorClass(typeof(color)=="BrickColor"and color.Color or nil)
    if name and(color=="vermelho"or color=="azul")and name~=color then return"desconhecido"end
    return name or((color=="vermelho"or color=="azul")and color)or"desconhecido"
end
local function held(part)
    local node=part.Parent
    for _=1,8 do
        if not node or node==Workspace then break end
        if node:IsA("Tool")or node:IsA("Accessory")then return true end
        node=node.Parent
    end
    for _,player in ipairs(Players:GetPlayers())do
        if player.Character and part:IsDescendantOf(player.Character)then return true end
    end
    return false
end
local function namedBall(name)
    name=tostring(name):lower()
    return name:find("dodgeball",1,true)~=nil or name=="ball"or name=="bola"
end
local function candidate(part)
    if not part:IsA("BasePart")then return false end
    local size=part.Size local high=math.max(size.X,size.Y,size.Z)local low=math.min(size.X,size.Y,size.Z)
    if low<.3 or high>8 or high/low>2 then return false end
    if namedBall(part.Name)or namedBall(part.Parent and part.Parent.Name)then return true end
    -- Assinatura observada no relatorio: Handle de 3 studs, Owner e TeamColor; BallScript.
    local owner=part:GetAttribute("Owner")local color=part:GetAttribute("TeamColor")
    return part.Name=="Handle"and typeof(color)=="BrickColor"and type(owner)=="string"
        and(part:FindFirstChild("BallScript")~=nil or read(part,"Shape")==Enum.PartType.Ball)
end
local function enroll(part)
    if state.balls[part]or not candidate(part)then return end
    local count=0 for _ in pairs(state.balls)do count=count+1 end
    if count>=48 then return end
    local id=state.ids[part]
    if not id then state.nextId=state.nextId+1 id="B"..state.nextId state.ids[part]=id end
    state.balls[part]={part=part,id=id}
end
local function scan()
    for part in pairs(state.balls)do if not part:IsDescendantOf(Workspace)then state.balls[part]=nil end end
    local map=Workspace:FindFirstChild("Map")
    if map then for _,object in ipairs(map:GetDescendants())do if object:IsA("BasePart")then enroll(object)end end end
    for _,player in ipairs(Players:GetPlayers())do
        if player.Character then for _,object in ipairs(player.Character:GetDescendants())do
            if object:IsA("BasePart")then enroll(object)end
        end end
    end
    state.lastScan=os.clock()
end
local function bodyBox(char,root)
    local minX,minY,minZ=math.huge,math.huge,math.huge
    local maxX,maxY,maxZ=-math.huge,-math.huge,-math.huge
    local count=0
    if os.clock()>=state.nextBody or char~=state.bodyChar then
        state.bodyChar=char state.nextBody=os.clock()+.25 state.bodyParts={}
        for _,part in ipairs(char:GetDescendants())do if part:IsA("BasePart")then
            local node=part.Parent local excluded=false
            while node and node~=char do
                if node:IsA("Tool")or node:IsA("Accessory")then excluded=true break end
                node=node.Parent
            end
            if not excluded then table.insert(state.bodyParts,part)end
        end end
    end
    for _,part in ipairs(state.bodyParts)do
        if part:IsDescendantOf(char)then
                local half=part.Size*.5 local cf=part.CFrame local pos=part.Position
                local r,u,l=cf.RightVector,cf.UpVector,cf.LookVector
                local x=math.abs(r.X)*half.X+math.abs(u.X)*half.Y+math.abs(l.X)*half.Z
                local y=math.abs(r.Y)*half.X+math.abs(u.Y)*half.Y+math.abs(l.Y)*half.Z
                local z=math.abs(r.Z)*half.X+math.abs(u.Z)*half.Y+math.abs(l.Z)*half.Z
                minX=math.min(minX,pos.X-x)minY=math.min(minY,pos.Y-y)minZ=math.min(minZ,pos.Z-z)
                maxX=math.max(maxX,pos.X+x)maxY=math.max(maxY,pos.Y+y)maxZ=math.max(maxZ,pos.Z+z)count=count+1
        end
    end
    if count==0 then return root.Position,root.Size*.5 end
    return Vector3.new((minX+maxX)/2,(minY+maxY)/2,(minZ+maxZ)/2),Vector3.new((maxX-minX)/2,(maxY-minY)/2,(maxZ-minZ)/2)
end
-- Intersecao continua em cada trecho: evita depender de uma bola aparecer dentro do corpo num frame.
local function boxHit(position,velocity,half,duration)
    local enter,leave=0,duration
    for _,axis in ipairs({"X","Y","Z"})do
        local p,v,h=position[axis],velocity[axis],half[axis]
        if math.abs(v)<.0001 then if math.abs(p)>h then return nil end
        else
            local a,b=(-h-p)/v,(h-p)/v if a>b then a,b=b,a end
            enter=math.max(enter,a)leave=math.min(leave,b)if enter>leave then return nil end
        end
    end
    return enter
end
local HORIZON=1.05
local TIMES={0,.025,.06,.11,.18,.28,.42,.60,.8,HORIZON}
local function displacement(t,plan,own,speed,gravity,jumpVelocity)
    if not plan then return own*t end
    local desired=plan.direction*speed local initial=horizontal(own)
    local ramp=t<.09 and .5*t*t/.09 or t-.045
    local pos=initial*t+(desired-initial)*ramp
    local y=own.Y*t
    if plan.jump then
        local air=t-plan.delay
        y=air>0 and math.max(0,jumpVelocity*air-.5*gravity*air*air)or 0
    end
    return Vector3.new(pos.X,y,pos.Z)
end
local function predict(ball,center,half,own,plan,speed,gravity,jumpVelocity)
    local padding=.65+math.min(1.5,ball.velocity.Magnitude*.01)
    local expanded=half+Vector3.new(ball.radius+padding,ball.radius+padding,ball.radius+padding)
    if not plan then
        if dot(ball.position-center,ball.velocity-own)>=0 then return nil end
        return boxHit(ball.position-center,ball.velocity-own,expanded,HORIZON)
    end
    for i=2,#TIMES do
        local a,b=TIMES[i-1],TIMES[i]
        local pa=ball.position+ball.velocity*a-center-displacement(a,plan,own,speed,gravity,jumpVelocity)
        local pb=ball.position+ball.velocity*b-center-displacement(b,plan,own,speed,gravity,jumpVelocity)
        local hit=boxHit(pa,(pb-pa)/(b-a),expanded,b-a)
        if hit then return a+hit end
    end
end
local function rayParams(char)
    local params=RaycastParams.new()params.FilterType=Enum.RaycastFilterType.Exclude
    local ignore={char}for part in pairs(state.balls)do table.insert(ignore,part)end
    params.FilterDescendantsInstances=ignore params.RespectCanCollide=true return params
end
local function pathSafe(root,center,half,plan,params,speed,ttc)
    local distance=math.max(2,speed*math.clamp(ttc+.08,.18,.55))
    local travel=plan.direction*distance
    if travel.Magnitude>.1 then
        -- Tres raios cobrem o centro e as bordas laterais do corpo.
        local side=Vector3.new(-plan.direction.Z,0,plan.direction.X)*math.max(half.X,half.Z)*.85
        for _,offset in ipairs({ZERO,side,-1*side})do
            if Workspace:Raycast(center+offset,travel,params)then return false,"parede"end
        end
    end
    local current=Workspace:Raycast(root.Position+Vector3.new(0,1,0),Vector3.new(0,-24,0),params)
    if not current then return false,"solo indisponivel"end
    -- Verifica o caminho inteiro para nao aceitar um destino depois de um vao.
    for _,fraction in ipairs({.35,.7,1})do
        local floor=Workspace:Raycast(root.Position+travel*fraction+Vector3.new(0,1,0),Vector3.new(0,-24,0),params)
        if not floor or floor.Normal.Y<.5 or floor.Distance>current.Distance+2.5 then return false,"borda"end
    end
    if plan.jump then
        local rise=math.min(8,state.jumpHeight or 7)
        if Workspace:Raycast(center+Vector3.new(0,half.Y,0),Vector3.new(0,rise,0),params)then return false,"teto"end
    end
    return true
end
local function stop(reason)
    local cmd=state.command
    if cmd then
        local root=cmd.root
        local distance=root and root.Parent and horizontal(root.Position-cmd.startPosition).Magnitude or 0
        log("FIM_ESQUIVA "..reason.." duracao="..fmt(os.clock()-cmd.started).." deslocamento="..fmt(distance))
    end
    state.command=nil
    if state.pendingJump then state.pendingJump.cancelled=true end
end
local function collect(now,root,team)
    local result={}
    for part,record in pairs(state.balls)do
        if not part:IsDescendantOf(Workspace)then state.balls[part]=nil
        else
            local color=colorClass(part.Color)local inHand=held(part)
            local native=read(part,"AssemblyLinearVelocity")or ZERO
            local measured local previous=record.previous
            local signature=tostring(part.Parent).."/"..color.."/"..tostring(inHand)
            local same=previous and previous.signature==signature
            if same then
                local dt=now-previous.time
                if dt>=.015 and dt<=.2 then measured=(part.Position-previous.position)/dt end
            end
            local velocity,source=native,"fisica"
            -- CFrame: exige duas leituras coerentes quando a velocidade fisica nao esta disponivel.
            if native.Magnitude<2 and measured and measured.Magnitude>=2 and measured.Magnitude<=220
                and record.measured and(record.measured-measured).Magnitude<=math.max(8,measured.Magnitude*.25)then
                velocity,source=measured,"medida_consistente"
            end
            record.measured=measured
            record.previous={position=part.Position,time=now,signature=signature}
            if not inHand then
                if color=="cinza"then state.ignoredGray=state.ignoredGray+1
                elseif color==team then state.ignoredOwn=state.ignoredOwn+1
                elseif(team=="vermelho"and color=="azul")or(team=="azul"and color=="vermelho")then
                    if(part.Position-root.Position).Magnitude<=200 then
                        -- Margem de um frame e 25ms para a posicao local recebida/interpolada.
                        -- Nao representa medicao do ping nem remove atraso de rede.
                        local lead=math.clamp(state.frameInterval+.025,.035,.09)
                        table.insert(result,{part=part,id=record.id,color=color,position=part.Position+velocity*lead,velocity=velocity,
                            source=source,lead=lead,radius=math.max(part.Size.X,part.Size.Y,part.Size.Z)*.5})
                    end
                end
            end
        end
    end
    return result
end
local function think()
    local now=os.clock()
    local char=me.Character local root=char and char:FindFirstChild("HumanoidRootPart")
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    state.root=root
    local team=teamState()
    if team~=state.team then state.team=team log("TIME "..team)stop("troca de time")end
    if char~=state.character or hum~=state.humanoid then
        state.character=char state.humanoid=hum state.lastHealth=hum and hum.Health or nil stop("personagem")
        if char then
            local info={}
            for _,part in ipairs(char:GetDescendants())do
                if part:IsA("BasePart")and part.Parent==char then table.insert(info,part.Name..":"..vector(part.Size))end
            end
            log("CORPO "..table.concat(info," "))
        end
    end
    if hum then
        if state.lastHealth and hum.Health<state.lastHealth then log("DANO "..fmt(state.lastHealth).."->"..fmt(hum.Health).." time="..team)end
        state.lastHealth=hum.Health
    end
    if not root or not hum or hum.Health<=0 or hum.Sit or root.Anchored or team=="desconhecido"then
        stop("aguardando rodada")state.message="Aguardando time e personagem"return
    end
    local balls=collect(now,root,team)state.hostileCount=#balls state.frames=state.frames+1
    if not state.enabled then stop("desligado")state.message="Pronto para ativar"return end
    local cmd=state.command
    if cmd and(colorClass(cmd.ball.Color)=="cinza"or not cmd.ball:IsDescendantOf(Workspace)or held(cmd.ball)
        or colorClass(cmd.ball.Color)==team or now>cmd.untilTime)then stop("bola inativa/fora da janela")cmd=nil end
    local center,half=bodyBox(char,root)state.bodyHalf=half
    local own=read(root,"AssemblyLinearVelocity")or ZERO
    local grounded=hum.FloorMaterial~=Enum.Material.Air
    if grounded then own=Vector3.new(own.X,0,own.Z)end
    local speed=math.max(0,hum.WalkSpeed)
    local gravity=math.max(1,Workspace.Gravity)
    local jumpVelocity=hum.UseJumpPower and hum.JumpPower or math.sqrt(2*gravity*hum.JumpHeight)
    state.jumpHeight=jumpVelocity*jumpVelocity/(2*gravity)
    local first,ttc
    for _,ball in ipairs(balls)do
        local hit=predict(ball,center,half,own,nil,speed,gravity,jumpVelocity)
        if hit and(not ttc or hit<ttc)then first,ttc=ball,hit end
    end
    if not first then
        state.message=state.command and"Concluindo esquiva"or"Sem bola em rota de colisao"return
    end
    local flight=horizontal(first.velocity-own)
    if flight.Magnitude<.5 then flight=horizontal(first.position-center)end
    if flight.Magnitude<.5 or speed<1 then stop("movimento indisponivel")state.message="Sem deslocamento disponivel"return end
    local forward=flight.Unit local lateral=Vector3.new(-forward.Z,0,forward.X)
    local directions={lateral,-1*lateral,(lateral+forward*.65).Unit,(-1*lateral+forward*.65).Unit}
    local params=rayParams(char)local best,bestScore,bestHits,bestHitTime
    -- Pulo imediato e preferido em toda nova esquiva, se houver chao/altura livre.
    local jumpEnabled=true
    local okJump,enabled=pcall(function()return hum:GetStateEnabled(Enum.HumanoidStateType.Jumping)end)
    if okJump then jumpEnabled=enabled end
    local canJump=grounded and now-state.lastJump>.3 and jumpVelocity>1 and jumpEnabled
        and(not cmd or cmd.ball~=first.part or(cmd.jumpAttempts or 0)<2)
    if cmd and cmd.ball==first.part and now<(cmd.planUntil or 0)then
        state.message="Esquivando"return
    end
    local function evaluate(direction,jump)
        local plan={direction=direction,jump=jump,delay=0}
        local safe=pathSafe(root,center,half,plan,params,speed,ttc)
        if not safe then return end
        local hits,earliest=0,HORIZON
        for _,ball in ipairs(balls)do
            local hit=predict(ball,center,half,own,plan,speed,gravity,jumpVelocity)
            if hit then hits=hits+1 earliest=math.min(earliest,hit)end
        end
        local offset=dot(first.position-center,lateral)
        local side=dot(direction,lateral)
        local need=math.max(0,math.max(half.X,half.Z)+first.radius+1.2+offset*(side>=0 and 1 or -1))
        local escape=math.abs(side)>.1 and need/(speed*math.abs(side))or 1
        local score=hits*1000-earliest*100+escape*10+(jump and 0 or 30)
        if cmd and dot(cmd.direction,direction)>.9 then score=score-3 end
        if not bestScore or score<bestScore then best,bestScore,bestHits,bestHitTime=plan,score,hits,earliest end
        return hits==0
    end
    -- Testa primeiro o lado que requer menor deslocamento para sair da linha da bola.
    if dot(first.position-center,lateral)>0 then
        directions={-1*lateral,lateral,(-1*lateral+forward*.65).Unit,(lateral+forward*.65).Unit}
    end
    local foundSafe=false
    if canJump then
        for _,direction in ipairs(directions)do if evaluate(direction,true)then foundSafe=true break end end
    end
    if not foundSafe then
        for _,direction in ipairs(directions)do if evaluate(direction,false)then foundSafe=true break end end
    end
    if not foundSafe and canJump then evaluate(ZERO,true)end
    if not best then
        stop("rotas bloqueadas")state.message="Rotas bloqueadas por parede/borda"
        if now-state.lastAction>.7 then state.lastAction=now state.blocked=state.blocked+1 log("SEM_ROTA "..first.id.." t="..fmt(ttc))end
        return
    end
    local fresh=not cmd or dot(cmd.direction,best.direction)<.8
    best.ball=first.part best.untilTime=now+math.clamp(ttc+.10,.16,.65)
    best.jumpAt=now best.jumpDone=false best.planUntil=now+.065
    best.root=root best.started=cmd and cmd.started or now
    best.startPosition=cmd and cmd.startPosition or root.Position
    best.motionChecked=cmd and cmd.motionChecked or false
    best.jumpRequested=cmd and cmd.ball==first.part and cmd.jumpRequested or false
    best.jumpAttempts=cmd and cmd.ball==first.part and cmd.jumpAttempts or 0
    state.command=best state.message=bestHits==0 and"Esquivando"or"Reagindo: margem curta"
    if fresh then
        state.dodges=state.dodges+1
        log("ESQUIVA "..first.id.." "..first.color.." t="..fmt(ttc).." dir="..vector(best.direction)
            .." pulo="..tostring(best.jump).." fonte="..first.source.." v="..vector(first.velocity)
            .." margem_posicao="..fmt(first.lead).." riscos_previstos="..bestHits.." primeiro="..fmt(bestHitTime))
    end
end
local function guarded(callback)
    return function(...)
        if not state.alive then return end
        local ok,problem=pcall(callback,...)
        if not ok then
            state.errors=state.errors+1 state.enabled=false state.command=nil state.message="Pausado por erro"
            log("ERRO "..tostring(problem):sub(1,160))warn("[CM DODGEBALL AUTO] "..tostring(problem))
        end
    end
end
local function connect(signal,callback)
    local c=signal:Connect(guarded(callback))table.insert(state.connections,c)return c
end
local function ui(class,properties,parent)
    local object=Instance.new(class)for key,value in pairs(properties)do object[key]=value end object.Parent=parent return object
end
local function corners(object)ui("UICorner",{CornerRadius=UDim.new(0,8)},object)end
local function button(name,text,x,y,width,parent)
    local b=ui("TextButton",{Name=name,Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(width,30),BorderSizePixel=0,
        BackgroundColor3=Color3.fromRGB(32,36,44),TextColor3=Color3.fromRGB(227,232,241),Font=Enum.Font.Gotham,TextSize=12},parent)
    corners(b)return b
end
gui=ui("ScreenGui",{Name="CM_Dodgeball_Auto",ResetOnSpawn=false,DisplayOrder=930,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},me:WaitForChild("PlayerGui"))
local panel=ui("Frame",{Position=UDim2.fromOffset(14,80),Size=UDim2.fromOffset(278,158),BackgroundColor3=Color3.fromRGB(17,19,24),BorderSizePixel=0},gui)corners(panel)
local title=ui("TextLabel",{Text="DODGEBALL / AUTO V2",Position=UDim2.fromOffset(12,0),Size=UDim2.fromOffset(195,35),BackgroundTransparency=1,
    TextColor3=Color3.fromRGB(225,229,237),Font=Enum.Font.GothamBold,TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,Active=true},panel)
local hide=button("Hide","−",211,3,27,panel)local close=button("Close","×",242,3,25,panel)
status=ui("TextLabel",{Text="Aguardando...",Position=UDim2.fromOffset(12,40),Size=UDim2.fromOffset(254,66),BackgroundTransparency=1,
    TextColor3=Color3.fromRGB(161,173,192),Font=Enum.Font.Gotham,TextSize=12,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left},panel)
toggle=button("Toggle","Ativar",12,116,122,panel)
local reportButton=button("Report","Relatorio",144,116,122,panel)
mini=button("Mini","DODGE / OFF",14,80,112,gui)mini.Visible=false
local function renderUI()
    toggle.Text=state.enabled and"Desativar"or"Ativar"
    toggle.BackgroundColor3=state.enabled and Color3.fromRGB(32,68,57)or Color3.fromRGB(32,36,44)
    mini.Text=state.enabled and"DODGE / ON"or"DODGE / OFF"
    status.Text="Time: "..state.team.." | bolas adversarias: "..tostring(state.hostileCount or 0)
        .."\n"..tostring(state.message or"Aguardando rodada").."\nEsquivas: "..state.dodges.." | pulos: "..state.jumps.." | erros: "..state.errors
end
state.report=function()
    return"CM DODGEBALL AUTO v2 | PlaceId="..tostring(game.PlaceId).."\nativo="..tostring(state.enabled).." time="..state.team
        .." esquivas="..state.dodges.." pulos_confirmados="..state.jumps.." pedidos_pulo="..state.jumpRequests
        .." pulos_sem_confirmacao="..state.jumpMissed.." rotas_bloqueadas="..state.blocked.." erros="..state.errors
        .."\nCorpo_meias_dimensoes="..vector(state.bodyHalf).." horizonte="..HORIZON
        .."\nControle=PreSimulation por frame | intervalo_frame_ms="..fmt(state.frameInterval*1000)
        .." calculo_max_ms="..fmt(state.planMsMax).." movimento_baixo="..state.stalled
        .."\nCinzas e mesma equipe ignoradas. TeamColor da bola nao indica atividade.\nBolas lineares; movimento/pulo normais. Previsao local aproximada, nao confirma esquiva no servidor.\n"
        ..table.concat(state.log,"\n")
end
local function showReport()
    if popup then popup:Destroy()end
    local view=Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(840,420)
    local w,h=math.min(650,view.X-24),math.min(330,view.Y-28)
    popup=ui("Frame",{Position=UDim2.fromScale(.5,.5),AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(w,h),BackgroundColor3=Color3.fromRGB(17,19,24),BorderSizePixel=0},gui)corners(popup)
    local report=state.report()
    local box=ui("TextBox",{Text=report,ClearTextOnFocus=false,MultiLine=true,TextWrapped=true,Position=UDim2.fromOffset(12,48),Size=UDim2.new(1,-24,1,-60),
        BackgroundColor3=Color3.fromRGB(23,26,32),TextColor3=Color3.fromRGB(216,224,237),TextSize=11,Font=Enum.Font.Code,
        TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top},popup)
    local copy=button("Copy","Copiar",12,8,100,popup)local done=button("Done","Fechar",w-112,8,100,popup)
    copy.Activated:Connect(function()
        if type(setclipboard)=="function"then local ok=pcall(setclipboard,report)if ok then copy.Text="Copiado"return end end
        box:CaptureFocus()box.CursorPosition=#box.Text+1 box.SelectionStart=1 copy.Text="Selecionado"
    end)
    done.Activated:Connect(function()if popup then popup:Destroy()popup=nil end end)
end
connect(toggle.Activated,function()state.enabled=not state.enabled if not state.enabled then stop("desativado")end log("ATIVO "..tostring(state.enabled))renderUI()end)
connect(reportButton.Activated,showReport)
connect(hide.Activated,function()panel.Visible=false mini.Position=panel.Position mini.Visible=true end)
connect(mini.Activated,function()panel.Visible=true mini.Visible=false end)
local dragging
connect(title.InputBegan,function(input)
    if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then dragging={input=input,start=input.Position,position=panel.Position}end
end)
connect(UIS.InputChanged,function(input)
    if not dragging or input~=dragging.input and input.UserInputType~=Enum.UserInputType.MouseMovement then return end
    local delta=input.Position-dragging.start local view=Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(840,420)
    panel.Position=UDim2.fromOffset(math.clamp(dragging.position.X.Offset+delta.X,0,math.max(0,view.X-278)),math.clamp(dragging.position.Y.Offset+delta.Y,0,math.max(0,view.Y-35)))
end)
connect(UIS.InputEnded,function(input)if dragging and input==dragging.input then dragging=nil end end)
connect(Workspace.DescendantAdded,function(object)
    if object:IsA("BasePart")then
        enroll(object)
        if me.Character and object:IsDescendantOf(me.Character)then state.nextBody=0 end
    elseif object.Name=="BallScript"and object.Parent then enroll(object.Parent)end
end)
connect(RunService.Heartbeat,function()
    local now=os.clock()
    if now-state.lastScan>=1 then scan()end
    if now-state.lastUI>=.15 then state.lastUI=now renderUI()end
end)
local function applyCommand()
    local command=state.command local hum=state.humanoid
    if not state.enabled or not command or not hum or hum.Health<=0 then return end
    if os.clock()>command.untilTime or teamState()~=state.team or held(command.ball)
        or not command.ball:IsDescendantOf(Workspace)or colorClass(command.ball.Color)~= (state.team=="vermelho"and"azul"or"vermelho")then stop("estado mudou")return end
    hum:Move(command.direction,false)
    local now=os.clock()local root=state.root
    if not command.motionChecked and now-command.started>=.09 then
        command.motionChecked=true
        local distance=horizontal(root.Position-command.startPosition).Magnitude
        local velocity=read(root,"AssemblyLinearVelocity")or ZERO
        if distance<.15 and horizontal(velocity).Magnitude<2 then state.stalled=state.stalled+1 end
        log("MOVIMENTO_90MS deslocamento="..fmt(distance).." velocidade="..vector(velocity))
    end
    if command.jump and not command.jumpRequested and hum.FloorMaterial~=Enum.Material.Air and now-state.lastJump>.3 then
        command.jumpRequested=true command.jumpAttempts=(command.jumpAttempts or 0)+1
        state.lastJump=now state.jumpRequests=state.jumpRequests+1
        state.pendingJump={time=now,humanoid=hum,root=root,y=root.Position.Y}
        hum.Jump=true
        local ok,problem=pcall(function()hum:ChangeState(Enum.HumanoidStateType.Jumping)end)
        log("PULO_PEDIDO imediato=true ChangeState="..tostring(ok)..(not ok and" "..tostring(problem):sub(1,90)or""))
    end
end
local function updateJump()
    local pending=state.pendingJump
    if pending then
        local hum,root=pending.humanoid,pending.root
        if hum~=state.humanoid or root~=state.root or not root.Parent then state.pendingJump=nil return end
        local now=os.clock()
        local velocity=read(root,"AssemblyLinearVelocity")or ZERO
        if velocity.Y>5 and root.Position.Y-pending.y>.03 then
            state.jumps=state.jumps+1 state.pendingJump=nil
            log("PULO_CONFIRMADO apos_ms="..fmt((now-pending.time)*1000).." velocidadeY="..fmt(velocity.Y))
        elseif now-pending.time>.18 then
            state.jumpMissed=state.jumpMissed+1 state.pendingJump=nil
            if state.command then state.command.jumpRequested=false end
            log("PULO_SEM_CONFIRMACAO estado="..tostring(hum:GetState()).." velocidadeY="..fmt(velocity.Y))
        elseif state.enabled and state.command and not pending.cancelled and now-pending.time<.14
            and hum.FloorMaterial~=Enum.Material.Air then
            hum.Jump=true
        end
    end
end
connect(RunService.PreSimulation,function(dt)
    local now=os.clock()
    if state.lastControl then state.frameInterval=math.clamp(now-state.lastControl,.005,.1)
    elseif type(dt)=="number"then state.frameInterval=math.clamp(dt,.005,.1)end
    state.lastControl=now
    think()applyCommand()updateJump()
    state.planMsMax=math.max(state.planMsMax,(os.clock()-now)*1000)
end)
state.close=function()
    if not state.alive then return end
    state.alive=false state.enabled=false state.command=nil state.pendingJump=nil
    for _,connection in ipairs(state.connections)do connection:Disconnect()end
    gui:Destroy()if env[KEY]==state then env[KEY]=nil end
end
connect(close.Activated,state.close)connect(gui.Destroying,state.close)
log("CARREGADO desligado; toque Ativar")renderUI()
scan()
print("[CM DODGEBALL AUTO v2] carregado | por frame antes da fisica | pulo imediato | toque Ativar")
