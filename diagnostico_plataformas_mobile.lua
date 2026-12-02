-- CM EMPURRAR DIAG v1 | Custom Minigames | observacao, sem auto empurrar.
-- Nao ativa/equipa itens, nao envia remotes e nao modifica movimento/cooldowns.
local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local me=Players.LocalPlayer
if not me then return end
local playerGui=me:WaitForChild("PlayerGui")
local env=_G
if type(getgenv)=="function"then local ok,value=pcall(getgenv)if ok and type(value)=="table"then env=value end end
local KEY="__CM_PUSH_DIAG_V1"
local old=env[KEY]if type(old)=="table"and type(old.close)=="function"then pcall(old.close)end
local state={alive=true,connections={},duration=45,selected=nil,tools={},errors=0,report=nil,lastInput=nil}
env[KEY]=state
local status,selectButton,captureButton,gui,popup
local finish,refreshTools
local function read(object,key)
    if not object then return nil end
    local ok,value=pcall(function()return object[key]end)if ok then return value end
end
local function path(object)
    if not object then return"nil"end
    local ok,value=pcall(function()return object:GetFullName()end)return ok and tostring(value):sub(1,220)or"<removido>"
end
local function fmt(value,precision)return type(value)=="number"and string.format("%."..tostring(precision or 2).."f",value)or"NA"end
local function vector(value)return typeof(value)=="Vector3"and string.format("(%.1f,%.1f,%.1f)",value.X,value.Y,value.Z)or"NA"end
local function serverTime()local ok,value=pcall(function()return Workspace:GetServerTimeNow()end)return ok and value or nil end
local function relevant(name)
    local n=tostring(name):lower()
    for _,word in ipairs({"push","punch","shove","slap","empurr","knock","cool","debounce","ready","enabled","range","reach","radius","distance","power","force","hit","target","team","stun","ragdoll","attack","use","active","delay","wait"})do
        if n:find(word,1,true)then return true end
    end
    return false
end
local function pushWord(value)
    local normalized=tostring(value):gsub("(%l)(%u)","%1 %2"):lower()
    for token in normalized:gmatch("%a+")do
        if token=="push"or token=="punch"or token=="shove"or token=="slap"or token=="empurrar"or token=="knockback"or token=="hit"or token=="attack"then return true end
    end
    return false
end
local function excluded(object)
    local p=path(object):lower()
    for _,word in ipairs({"chat","voice","payment","purchase","marketplace","auth","token","password","secret"})do
        if p:find(word,1,true)then return true end
    end
    return false
end
local function describe(value,depth,seen)
    local kind=typeof(value)
    if value==nil then return"nil"end
    if kind=="Instance"then return value.ClassName.."("..path(value)..")"end
    if kind=="Vector3"then return vector(value)end
    if kind=="CFrame"then return"CFrame(pos="..vector(value.Position)..",frente="..vector(value.LookVector)..")"end
    if kind=="number"then return fmt(value,3)end
    if kind=="boolean"then return tostring(value)end
    if kind=="string"then return #value<=80 and pushWord(value)and string.format("%q",value)or"<string:"..#value..">"end
    if kind=="table"then
        depth=depth or 0 seen=seen or{}
        if depth>=2 or seen[value]then return"<table>"end seen[value]=true
        local values={}local key,item=next(value)local count=0
        while key~=nil and count<10 do
            count=count+1
            local label=type(key)=="number"and tostring(key)or type(key)=="string"and relevant(key)and key:sub(1,40)or"campo"
            table.insert(values,label.."="..describe(item,depth+1,seen))key,item=next(value,key)
        end
        if key~=nil then table.insert(values,"...")end
        return"{"..table.concat(values,",").."}"
    end
    return"<"..kind..">"
end
local function attrs(object)
    if not object then return""end
    local ok,values=pcall(function()return object:GetAttributes()end)if not ok then return""end
    local keys={}for key in pairs(values)do if relevant(key)then table.insert(keys,key)end end table.sort(keys)
    local parts={}for _,key in ipairs(keys)do table.insert(parts,key.."="..describe(values[key]))end
    return table.concat(parts," "):sub(1,650)
end
local function disconnect(list)for _,c in ipairs(list)do c:Disconnect()end for i=#list,1,-1 do list[i]=nil end end
local function guarded(callback)
    return function(...)
        if not state.alive then return end
        local ok,problem=pcall(callback,...)
        if not ok then
            state.errors=state.errors+1
            if state.session then state.session.errors=state.session.errors+1 state.session.lastError=tostring(problem):sub(1,180)end
        end
    end
end
local function connect(signal,callback,bucket)
    local c=signal:Connect(guarded(callback))table.insert(bucket or state.connections,c)return c
end
local function property(object,key,callback,bucket)
    local ok,event=pcall(function()return object:GetPropertyChangedSignal(key)end)
    if ok then connect(event,callback,bucket)end
end
local function log(kind,text,priority)
    local s=state.session if not s then return end
    if #s.events>=(priority and 600 or 480)then s.omitted=s.omitted+1 return end
    table.insert(s.events,"+"..fmt(os.clock()-s.start,3).." srv="..fmt(serverTime(),3).." "..kind.." "..text)
end
local function rootOf(player)
    local char=player.Character
    return char and char:FindFirstChild("HumanoidRootPart"),char and char:FindFirstChildOfClass("Humanoid"),char
end
local function snapshot(player)
    local root,hum,char=rootOf(player)
    if not root or not hum then return nil end
    return {player=player,root=root,char=char,position=root.Position,velocity=read(root,"AssemblyLinearVelocity")or Vector3.new(0,0,0),
        facing=root.CFrame.LookVector,health=hum.Health,platform=hum.PlatformStand,sit=hum.Sit,anchored=root.Anchored,
        walk=hum.WalkSpeed,auto=hum.AutoRotate,move=player==me and hum.MoveDirection or nil}
end
local function neighbors(limit)
    local own=snapshot(me)if not own then return nil,{}end
    local list={}
    for _,player in ipairs(Players:GetPlayers())do if player~=me then
        local other=snapshot(player)
        if other then
            local offset=other.position-own.position
            other.distance=offset.Magnitude other.horizontal=math.sqrt(offset.X*offset.X+offset.Z*offset.Z)other.height=offset.Y
            local facing=own.facing local f=math.sqrt(facing.X*facing.X+facing.Z*facing.Z)
            local cosine=other.horizontal>.001 and f>.001 and(facing.X*offset.X+facing.Z*offset.Z)/(f*other.horizontal)or 0
            other.angle=math.deg(math.acos(math.clamp(cosine,-1,1)))
            other.sameTeam=me.Team~=nil and me.Team==player.Team and not me.Neutral and not player.Neutral
            table.insert(list,other)
        end
    end end
    table.sort(list,function(a,b)return a.distance<b.distance end)
    while #list>(limit or 6)do table.remove(list)end
    return own,list
end
local function playerLine(other)
    return other.player.Name.." uid="..tostring(other.player.UserId).." d="..fmt(other.distance).." h="..fmt(other.horizontal)
        .." dy="..fmt(other.height).." angulo="..fmt(other.angle,1).." mesmo_time="..tostring(other.sameTeam)
        .." pos="..vector(other.position).." v="..vector(other.velocity).." vida="..fmt(other.health)
        .." PlatformStand="..tostring(other.platform).." Sit="..tostring(other.sit)
end
local function gapSummary(values)
    if #values==0 then return"n=0"end
    local copy={}for _,value in ipairs(values)do table.insert(copy,value)end table.sort(copy)
    return"n="..#copy.." minimo="..fmt(copy[1],3).." mediana="..fmt(copy[math.ceil(#copy/2)],3).." maximo="..fmt(copy[#copy],3)
end
local function addGap(values,value)if value and value>=0 and #values<200 then table.insert(values,value)end end
local function selectedEquipped()
    local tool=state.selected return tool and tool.Parent==me.Character and tool
end
local function remoteAllowed(object,args,caller)
    local s=state.session local tool=selectedEquipped()
    if not s or not tool or excluded(object)then return false end
    if object:IsDescendantOf(tool)then return true end
    if not object:IsDescendantOf(RS)then return false end
    if typeof(caller)=="Instance"and(caller==tool or caller:IsDescendantOf(tool))then return true end
    if pushWord(object.Name)then return true end
    for i=1,math.min(args.n or #args,4)do
        local value=args[i]
        if type(value)=="string"and #value<=80 and pushWord(value)then return true end
        if typeof(value)=="Instance"and(value==tool or value:IsDescendantOf(tool))then return true end
        if type(value)=="table"then
            local count=0
            for _,item in next,value do
                count=count+1 if count>10 then break end
                if type(item)=="string"and #item<=80 and pushWord(item)then return true end
            end
        end
    end
    -- Remoto compartilhado do jogo: janela curta para capturar tambem protocolos sem nome de acao.
    local p=path(object)
    if p=="ReplicatedStorage.Events.RemoteEvent"or p=="ReplicatedStorage.Events.RemoteFunction"then
        local now=os.clock()local input=state.lastInput
        if s.lastActivation and now-s.lastActivation<=.3 then return true end
        if input and not input.processed and now-input.time<=.25 then return true end
    end
    return false
end
local function observeRemote(object,method,args,direction,caller)
    local s=state.session if not s or not remoteAllowed(object,args,caller)then return end
    local key=direction.."/"..path(object)
    local record=s.remoteStats[key]
    if not record then
        if s.remoteCount>=64 then s.remoteOmitted=s.remoteOmitted+1 return end
        record={name=path(object),direction=direction,count=0,gaps={}}s.remoteStats[key]=record s.remoteCount=s.remoteCount+1
    end
    local now=os.clock()record.count=record.count+1
    if record.last then addGap(record.gaps,now-record.last)end record.last=now
    if direction=="SAIDA"then s.outgoing=s.outgoing+1 else s.incoming=s.incoming+1 end
    if not record.window or now-record.window>=1 then record.window=now record.inWindow=0 end
    record.inWindow=record.inWindow+1
    if record.inWindow>20 then s.remoteOmitted=s.remoteOmitted+1 return end
    local parts={}
    for i=1,math.min(args.n or #args,8)do table.insert(parts,"a"..i.."="..describe(args[i]))end
    log("REMOTE_"..direction,record.name.." "..method.." "..table.concat(parts," ").." caller="..path(caller),true)
end
-- Ponte de observacao unica. Sempre retorna a chamada original com argumentos/retornos intactos.
-- Depois de fechar fica sem listener (pass-through), sem sobrescrever hooks instalados por terceiros.
local HOOK_KEY="__CM_PUSH_PASSIVE_NAMECALL_V1"
local bridge=env[HOOK_KEY]
if type(bridge)~="table"then bridge={installed=false}env[HOOK_KEY]=bridge end
if not bridge.installed then
    if type(hookmetamethod)=="function"and type(getnamecallmethod)=="function"then
        local original
        local ok,result=pcall(function()
            return hookmetamethod(game,"__namecall",function(object,...)
                local method=getnamecallmethod()
                if bridge.listener and not bridge.busy and(method=="FireServer"or method=="InvokeServer")then
                    bridge.busy=true
                    pcall(bridge.listener,object,method,table.pack(...))
                    bridge.busy=false
                end
                return original(object,...)
            end)
        end)
        if ok and type(result)=="function"then original=result bridge.installed=true
        else bridge.problem=tostring(result):sub(1,140)end
    else bridge.problem="hookmetamethod/getnamecallmethod indisponiveis"end
end
state.remoteObserver=bridge.installed and"ativo (encaminha original)"or"indisponivel: "..tostring(bridge.problem)
local listener=guarded(function(object,method,args)
    local caller
    if type(getcallingscript)=="function"then local ok,value=pcall(getcallingscript)if ok then caller=value end end
    observeRemote(object,method,args,"SAIDA",caller)
end)
bridge.listener=listener
local function onActivation(tool)
    local s=state.session if not s or tool~=state.selected then return end
    local now=os.clock()s.activations=s.activations+1
    local gap=s.lastActivation and now-s.lastActivation or nil addGap(s.activationGaps,gap)s.lastActivation=now
    local own,near=neighbors(4)
    local shot={index=s.activations,time=now,tool=tool.Name,gap=gap,lines={},post=0,marked=false}
    if #s.shots<60 then table.insert(s.shots,shot)else s.shotsOmitted=s.shotsOmitted+1 end
    s.latestShot=shot
    table.insert(shot.lines,"ATIVACAO #"..shot.index.." +"..fmt(now-s.start,3).." intervalo="..fmt(gap,3).." Tool="..tool.Name.." Enabled="..tostring(tool.Enabled))
    if own then table.insert(shot.lines,"  EU pos="..vector(own.position).." frente="..vector(own.facing).." v="..vector(own.velocity).." MoveDirection="..vector(own.move))end
    for _,other in ipairs(near)do table.insert(shot.lines,"  PERTO "..playerLine(other))end
    local input=state.lastInput
    log("ATIVACAO","#"..s.activations.." intervalo="..fmt(gap,3).." Enabled="..tostring(tool.Enabled)
        .." equipado="..tostring(tool.Parent==me.Character).." ultimo_input="..(input and input.kind.." idade="..fmt(now-input.time,3).." processado="..tostring(input.processed)or"NA"),true)
end
local function watchTool(tool)
    local s=state.session if not s or s.toolRecords[tool]then return end
    if s.toolCount>=12 then return end s.toolCount=s.toolCount+1
    local record={connections={},disabledAt=nil,values={}}s.toolRecords[tool]=record
    table.insert(s.initial,"TOOL "..path(tool).." Enabled="..tostring(tool.Enabled).." ManualActivationOnly="..tostring(tool.ManualActivationOnly)
        .." RequiresHandle="..tostring(tool.RequiresHandle).." CanBeDropped="..tostring(tool.CanBeDropped).." ATR "..attrs(tool))
    local descendantsCount=0
    local function child(object)
        if excluded(object)then return end
        if s.watchRemote and object:IsA("RemoteEvent")then s.watchRemote(object)end
        if object:IsA("Script")or object:IsA("LocalScript")or object:IsA("ModuleScript")or object:IsA("RemoteEvent")or object:IsA("RemoteFunction")then
            descendantsCount=descendantsCount+1
            if descendantsCount<=60 then table.insert(s.initial,"  "..object.ClassName.." "..path(object))end
        elseif object:IsA("BasePart")then
            if descendantsCount<60 then descendantsCount=descendantsCount+1 table.insert(s.initial,"  PECA "..path(object).." size="..vector(object.Size).." CanTouch="..tostring(object.CanTouch).." CanCollide="..tostring(object.CanCollide))end
        elseif object:IsA("Animation")then
            table.insert(s.initial,"  ANIMATION "..path(object).." id="..(tostring(read(object,"AnimationId")):match("%d+")or"NA"))
        end
        if object:IsA("ValueBase")and not record.values[object]and #record.connections<100 then
            record.values[object]=true
            local function changed()log("TOOL_VALUE",path(object).."="..describe(read(object,"Value")))end
            property(object,"Value",changed,record.connections)changed()
        elseif object:IsA("Sound")and not record.values[object]and #record.connections<100 then
            record.values[object]=true
            property(object,"IsPlaying",function()
                if object.IsPlaying then log("SOM",path(object).." id="..(tostring(read(object,"SoundId")):match("%d+")or"NA"))end
            end,record.connections)
        end
    end
    for _,object in ipairs(tool:GetDescendants())do child(object)end
    connect(tool.DescendantAdded,child,record.connections)
    for _,event in ipairs({"Equipped","Unequipped","Activated","Deactivated"})do
        local signal=read(tool,event)
        if signal then connect(signal,function()
            if event=="Activated"then onActivation(tool)else log("TOOL_"..event,path(tool))end
        end,record.connections)end
    end
    property(tool,"Enabled",function()
        if not tool.Enabled then record.disabledAt=os.clock()
        elseif record.disabledAt then addGap(s.enabledWindows,os.clock()-record.disabledAt)record.disabledAt=nil end
        log("ENABLED",tool.Name.."="..tostring(tool.Enabled))
    end,record.connections)
    property(tool,"Parent",function()log("TOOL_PARENT",tool.Name.." -> "..path(tool.Parent))end,record.connections)
    connect(tool.AttributeChanged,function(key)if relevant(key)then log("TOOL_ATR",key.."="..describe(tool:GetAttribute(key)))end end,record.connections)
end
refreshTools=function()
    local bag=me:FindFirstChildOfClass("Backpack")local char=me.Character local options={}
    for _,container in ipairs({char or false,bag or false})do if container then
        for _,tool in ipairs(container:GetChildren())do if tool:IsA("Tool")then table.insert(options,tool)end end
    end end
    table.sort(options,function(a,b)if(a.Parent==char)~=(b.Parent==char)then return a.Parent==char end return a.Name<b.Name end)
    state.tools=options
    local found=false for _,tool in ipairs(options)do if tool==state.selected then found=true end end
    if not found then
        local name=state.session and state.session.selectionName
        state.selected=nil
        for _,tool in ipairs(options)do if not name or tool.Name==name then state.selected=tool break end end
    end
    if selectButton then selectButton.Text="Item: "..(state.selected and state.selected.Name or"equipe o item de empurrar")end
    if state.session and state.selected then
        state.session.selectionName=state.session.selectionName or state.selected.Name watchTool(state.selected)
    end
end
local function installActors(s)
    local actors={}s.actorRecords=actors
    local function watch(player)
        local root,hum,char=rootOf(player)local animator=hum and hum:FindFirstChildOfClass("Animator")
        local oldRecord=actors[player]
        if oldRecord and oldRecord.char==char and oldRecord.humanoid==hum and oldRecord.animator==animator and oldRecord.root==root then return end
        if oldRecord then disconnect(oldRecord.connections)end
        local record={char=char,humanoid=hum,animator=animator,root=root,connections={}}actors[player]=record
        if not hum then return end
        if player==me then
            table.insert(s.initial,"EU "..path(char).." WalkSpeed="..fmt(hum.WalkSpeed).." JumpPower="..fmt(hum.JumpPower).." ATR "..attrs(char))
        end
        if animator then connect(animator.AnimationPlayed,function(track)
            if not selectedEquipped()then return end
            local localRoot=rootOf(me)
            if player~=me and(not localRoot or not root or(root.Position-localRoot.Position).Magnitude>35 or not s.lastActivation or os.clock()-s.lastActivation>1)then return end
            s.animations=s.animations+1
            if s.animations>100 then return end
            local animation=read(track,"Animation")
            log("ANIMACAO",player.Name.." id="..(tostring(animation and read(animation,"AnimationId")or""):match("%d+")or"NA")
                .." nome="..tostring(read(track,"Name")).." duracao="..fmt(read(track,"Length")).." velocidade="..fmt(read(track,"Speed")).." prioridade="..tostring(read(track,"Priority")))
        end,record.connections)end
        local lastHealth=hum.Health
        property(hum,"Health",function()
            if player==me or(s.lastActivation and os.clock()-s.lastActivation<1)then log("VIDA",player.Name.." "..fmt(lastHealth).." -> "..fmt(hum.Health),true)end
            lastHealth=hum.Health
        end,record.connections)
        for _,prop in ipairs({"PlatformStand","Sit","AutoRotate","WalkSpeed"})do property(hum,prop,function()
            if player==me or(s.lastActivation and os.clock()-s.lastActivation<1)then log("HUMANOID",player.Name.." "..prop.."="..describe(read(hum,prop)))end
        end,record.connections)end
    end
    s.watchActors=function()
        local present={}
        for _,player in ipairs(Players:GetPlayers())do present[player]=true watch(player)end
        for player,record in pairs(actors)do if not present[player]then disconnect(record.connections)actors[player]=nil end end
    end
    s.watchActors()
end
local function enrollRemotes(s)
    local function watch(object)
        if not object:IsA("RemoteEvent")or s.remotes[object]or excluded(object)then return end
        local tool=state.selected
        local inside=tool and object:IsDescendantOf(tool)
        if not inside and not pushWord(object.Name)and path(object)~="ReplicatedStorage.Events.RemoteEvent"then return end
        if s.enrolledRemotes>=80 then return end
        s.remotes[object]=true s.enrolledRemotes=s.enrolledRemotes+1
        connect(object.OnClientEvent,function(...)
            observeRemote(object,"OnClientEvent",table.pack(...),"ENTRADA",nil)
        end,s.connections)
    end
    for _,object in ipairs(RS:GetDescendants())do watch(object)end
    if state.selected then for _,object in ipairs(state.selected:GetDescendants())do watch(object)end end
    connect(RS.DescendantAdded,watch,s.connections)
    s.watchRemote=watch
end
local function start()
    if state.session then finish("interrompido")return end
    refreshTools()
    local now=os.clock()
    local s={start=now,serverStart=serverTime(),deadline=now+state.duration,selectionName=state.selected and state.selected.Name,
        connections={},toolRecords={},toolCount=0,initial={},events={},omitted=0,errors=0,shots={},shotsOmitted=0,
        activationGaps={},enabledWindows={},remoteStats={},remoteCount=0,remoteOmitted=0,remotes={},enrolledRemotes=0,
        activations=0,outgoing=0,incoming=0,animations=0,marksHit=0,marksMiss=0,movement={},samples=0,
        nextSample=0,nextSlow=0,lastMotionLog={}}
    state.session=s
    if state.selected then watchTool(state.selected)end installActors(s)enrollRemotes(s)
    local seenMessages={}
    local function watchMessage(object)
        if seenMessages[object]or object.Name~="Message"or not object:IsA("TextLabel")then return end
        local holder=object.Parent local core=holder and holder.Parent
        if not holder or holder.Name~="MessageHolder"or not core or core.Name~="Core"or core.Parent~=playerGui then return end
        seenMessages[object]=true
        local function changed()
            local text=read(object,"Text")or""
            if text~=""then log("MENSAGEM_JOGO",string.format("%q",text:sub(1,180)).." Visible="..tostring(object.Visible))end
        end
        property(object,"Text",changed,s.connections)changed()
    end
    for _,object in ipairs(playerGui:GetDescendants())do watchMessage(object)end
    connect(playerGui.DescendantAdded,watchMessage,s.connections)
    log("INICIO","Item="..tostring(s.selectionName).." observador_saida="..state.remoteObserver)
    captureButton.Text="Parar"status.Text="Gravando. Empurre normalmente e marque o resultado."
end
local function mark(success)
    local s=state.session if not s then status.Text="Comece a gravar primeiro."return end
    if success then s.marksHit=s.marksHit+1 else s.marksMiss=s.marksMiss+1 end
    local shot=s.latestShot
    local own,near=neighbors(2)
    local text=success and"EMPURROU (marca manual)"or"SEM_EFEITO (marca manual)"
    if shot then
        shot.marked=true table.insert(shot.lines,"  MARCA +"..fmt(os.clock()-s.start,3).." "..text.." idade_ativacao="..fmt(os.clock()-shot.time,3))
    end
    log("MARCA",text.." ativacao="..tostring(shot and shot.index or"NA"),true)
    for _,other in ipairs(near)do log("MARCA_PERTO",playerLine(other),true)end
    status.Text="Marcado: "..(success and"empurrou"or"sem efeito")
end
local function sample(s)
    s.samples=s.samples+1
    local own,near=neighbors(6)if not own then return end
    local now=os.clock()
    local nearLines={}
    for _,other in ipairs(near)do if other.distance<=35 then
        local old=s.movement[other.player]
        if old and old.char==other.char then
            local dt=now-old.time
            local vx=other.velocity.X-old.velocity.X local vz=other.velocity.Z-old.velocity.Z
            local kick=math.sqrt(vx*vx+vz*vz)
            if s.lastActivation and now-s.lastActivation<=.85 and kick>=10 and now-(s.lastMotionLog[other.player]or-10)>.2 then
                s.lastMotionLog[other.player]=now
                log("IMPULSO_CANDIDATO",other.player.Name.." apos_ativacao="..fmt(now-s.lastActivation,3).." deltaVH="..fmt(kick)
                    .." deslocamento="..fmt((other.position-old.position).Magnitude).." dt="..fmt(dt,3).." "..playerLine(other),true)
            end
        end
        s.movement[other.player]={char=other.char,time=now,position=other.position,velocity=other.velocity}
        if #nearLines<3 then table.insert(nearLines,other.player.Name.." d="..fmt(other.distance).." angulo="..fmt(other.angle,1).." v="..vector(other.velocity).." pos="..vector(other.position))end
    end end
    for _,shot in ipairs(s.shots)do
        local after=now-shot.time local schedule={.12,.4,.85}
        if shot.post<3 and after>=schedule[shot.post+1]then
            shot.post=shot.post+1
            table.insert(shot.lines,"  DEPOIS +"..fmt(after,3).." EU="..vector(own.position).." "..table.concat(nearLines," | "))
        end
    end
    s.nearest=#near>0 and near[1].distance or nil
end
local function report(s,reason)
    local lines={"CM EMPURRAR DIAG v1 | PlaceId="..tostring(game.PlaceId).." GameId="..tostring(game.GameId),
        "Inicio_srv="..fmt(s.serverStart,3).." duracao="..fmt(os.clock()-s.start,3).."s fim="..reason,
        "Item="..tostring(s.selectionName).." ativacoes="..s.activations.." animacoes="..s.animations.." amostras="..s.samples,
        "Envios_observados="..s.outgoing.." entradas_observadas="..s.incoming.." fontes="..s.remoteCount.." eventos_omitidos="..s.omitted
            .." remotes_omitidos="..s.remoteOmitted.." ativacoes_omitidas="..s.shotsOmitted.." erros="..s.errors,
        "Marcas_empurrou="..s.marksHit.." marcas_sem_efeito="..s.marksMiss,
        "Intervalos_ativacao: "..gapSummary(s.activationGaps),"Janelas_Enabled_false_true: "..gapSummary(s.enabledWindows),
        "Observador_saida="..state.remoteObserver,
        "LEITURA: nao ativa/equipa itens, nao envia chamadas artificiais e nao altera movimento/cooldown.",
        "Saida: ponte __namecall apenas encaminha argumentos e retornos originais. Ao fechar, listener sai; ponte fica pass-through.",
        "Escopo: item equipado selecionado e remotes relacionados a empurrar. Nao observa chat/voz/pagamentos/autenticacao.",
        "Remoto compartilhado tambem e lido em janela curta de toque/ativacao; pode incluir trafego nao relacionado.",
        "Chamadas via ponto ou mecanismo nao suportado podem nao ser capturadas. Zero envios nao prova ausencia de envio.",
        "Activated e envio indicam tentativas, nao acertos. Intervalos nao confirmam cooldown aceito no servidor.",
        "Movimento, animacao e marcas manuais sao pistas. Outro jogador/evento pode causar o impulso.",
        "Distancias sao entre centros das raizes; angulo horizontal 0=frente e 180=atras. Alcance real ainda desconhecido.",
        "-- ITEM E CONTEXTO --"}
    local function append(items,budget)
        local used,omitted=0,0
        for _,item in ipairs(items)do if used+#item+1<=budget then table.insert(lines,item)used=used+#item+1 else omitted=omitted+1 end end
        if omitted>0 then table.insert(lines,"["..omitted.." registros omitidos desta secao]")end
    end
    append(s.initial,5000)
    table.insert(lines,"-- FONTES DE REMOTES --")
    local sources={}
    for _,r in pairs(s.remoteStats)do table.insert(sources,r.direction.." "..r.name.." n="..r.count.." intervalos: "..gapSummary(r.gaps))end
    table.sort(sources)append(sources,3500)
    table.insert(lines,"-- ATIVACOES; MARCADAS PRIMEIRO --")
    local shots={}for _,shot in ipairs(s.shots)do if shot.marked then table.insert(shots,table.concat(shot.lines,"\n"))end end
    for _,shot in ipairs(s.shots)do if not shot.marked then table.insert(shots,table.concat(shot.lines,"\n"))end end
    append(shots,20000)
    table.insert(lines,"-- LINHA DO TEMPO --")append(s.events,14000)
    if s.lastError then table.insert(lines,"Ultimo_erro="..s.lastError)end
    return table.concat(lines,"\n")
end
finish=function(reason)
    local s=state.session if not s then return end
    state.report=report(s,reason)state.session=nil
    disconnect(s.connections)
    for _,r in pairs(s.toolRecords)do disconnect(r.connections)end
    for _,r in pairs(s.actorRecords)do disconnect(r.connections)end
    captureButton.Text="Gravar "..state.duration.." s"status.Text="Pronto. Abra Relatorio e copie. Erros="..s.errors
    print("[CM EMPURRAR DIAG v1] coleta pronta | ativacoes="..s.activations.." envios="..s.outgoing.." erros="..s.errors)
end
local function ui(class,properties,parent)
    local object=Instance.new(class)for key,value in pairs(properties)do object[key]=value end object.Parent=parent return object
end
local function corners(object)ui("UICorner",{CornerRadius=UDim.new(0,9)},object)end
gui=ui("ScreenGui",{Name="CM_Push_Diag",ResetOnSpawn=false,DisplayOrder=950,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},playerGui)
local panel=ui("Frame",{Size=UDim2.fromOffset(306,278),Position=UDim2.fromOffset(14,75),BackgroundColor3=Color3.fromRGB(17,19,24),BorderSizePixel=0},gui)corners(panel)
local function label(text,x,y,w,h,parent)
    return ui("TextLabel",{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,Font=Enum.Font.Gotham,TextSize=12,
        TextColor3=Color3.fromRGB(184,194,211),TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left},parent or panel)
end
local function button(name,text,x,y,w,parent)
    local b=ui("TextButton",{Name=name,Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,30),BorderSizePixel=0,Font=Enum.Font.Gotham,TextSize=12,
        BackgroundColor3=Color3.fromRGB(32,36,44),TextColor3=Color3.fromRGB(230,236,245)},parent or panel)corners(b)return b
end
local title=label("EMPURRAR / DIAG V1",13,0,210,36)title.Active=true title.Font=Enum.Font.GothamBold
local hide=button("Hide","−",236,3,26)local close=button("Close","×",268,3,25)
selectButton=button("SelectTool","Item: equipe o item de empurrar",13,44,280)
status=label("Equipe o item. Grave e empurre normalmente; marque o resultado observado.",13,84,280,63)
label("Duracao (s)",13,155,170,27)
local duration=ui("TextBox",{Name="Duration",Text="45",ClearTextOnFocus=false,Position=UDim2.fromOffset(233,155),Size=UDim2.fromOffset(60,28),BorderSizePixel=0,
    BackgroundColor3=Color3.fromRGB(28,31,38),TextColor3=Color3.fromRGB(232,238,245),Font=Enum.Font.Gotham,TextSize=12},panel)corners(duration)
captureButton=button("Capture","Gravar 45 s",13,195,134)
local reportButton=button("Report","Relatorio",159,195,134)
local hit=button("MarkHit","Empurrou",13,235,134)local miss=button("MarkMiss","Sem efeito",159,235,134)
local mini=button("Mini","PUSH / DIAG",14,75,115,gui)mini.Visible=false
local function showReport()
    if state.session then finish("relatorio solicitado")end
    if not state.report then status.Text="Primeiro grave uma coleta."return end
    if popup then popup:Destroy()end
    local camera=Workspace.CurrentCamera local view=camera and camera.ViewportSize or Vector2.new(840,420)
    local w,h=math.min(700,view.X-24),math.min(350,view.Y-32)
    popup=ui("Frame",{Position=UDim2.fromScale(.5,.5),AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(w,h),BackgroundColor3=Color3.fromRGB(17,19,24),BorderSizePixel=0},gui)corners(popup)
    local copy=button("Copy","Copiar",12,8,100,popup)local done=button("Done","Fechar",w-112,8,100,popup)
    local scroll=ui("ScrollingFrame",{Position=UDim2.fromOffset(12,48),Size=UDim2.new(1,-24,1,-60),CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,
        ScrollBarThickness=4,BackgroundColor3=Color3.fromRGB(24,27,34),BorderSizePixel=0},popup)
    local box=ui("TextBox",{Text=state.report,ClearTextOnFocus=false,MultiLine=true,TextWrapped=true,Size=UDim2.new(1,-10,0,0),AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundTransparency=1,Font=Enum.Font.Code,TextSize=11,TextColor3=Color3.fromRGB(219,227,240),TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top},scroll)
    copy.Activated:Connect(function()
        if type(setclipboard)=="function"then local ok=pcall(setclipboard,state.report)if ok then copy.Text="Copiado"return end end
        box:CaptureFocus()box.CursorPosition=#box.Text+1 box.SelectionStart=1 copy.Text="Selecionado"
    end)
    done.Activated:Connect(function()if popup then popup:Destroy()popup=nil end end)
end
connect(captureButton.Activated,start)connect(reportButton.Activated,showReport)
connect(hit.Activated,function()mark(true)end)connect(miss.Activated,function()mark(false)end)
connect(selectButton.Activated,function()
    if state.session then status.Text="Pare a coleta antes de trocar o item."return end
    refreshTools()local current=0
    for i,tool in ipairs(state.tools)do if tool==state.selected then current=i break end end
    if #state.tools>0 then state.selected=state.tools[current%#state.tools+1]refreshTools()end
end)
connect(duration.FocusLost,function()
    if not state.session then
        local n=tonumber(duration.Text)if n and n==n then state.duration=math.floor(math.clamp(n,15,90))end
    end
    duration.Text=tostring(state.duration)if not state.session then captureButton.Text="Gravar "..state.duration.." s"end
end)
connect(hide.Activated,function()panel.Visible=false mini.Position=panel.Position mini.Visible=true end)
connect(mini.Activated,function()panel.Visible=true mini.Visible=false end)
connect(UIS.InputBegan,function(input,processed)
    if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
        state.lastInput={kind=tostring(input.UserInputType),time=os.clock(),processed=processed}
    end
end)
local dragging
connect(title.InputBegan,function(input)
    if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then dragging={input=input,start=input.Position,position=panel.Position}end
end)
connect(UIS.InputChanged,function(input)
    if not dragging or input~=dragging.input and input.UserInputType~=Enum.UserInputType.MouseMovement then return end
    local delta=input.Position-dragging.start local camera=Workspace.CurrentCamera local view=camera and camera.ViewportSize or Vector2.new(840,420)
    panel.Position=UDim2.fromOffset(math.clamp(dragging.position.X.Offset+delta.X,0,math.max(0,view.X-306)),math.clamp(dragging.position.Y.Offset+delta.Y,0,math.max(0,view.Y-36)))
end)
connect(UIS.InputEnded,function(input)if dragging and input==dragging.input then dragging=nil end end)
local nextRefresh=0
connect(RunService.Heartbeat,function()
    local now=os.clock()local s=state.session
    if now>=nextRefresh then
        nextRefresh=now+.2 refreshTools()
        if s then
            s.watchActors()
            if state.selected then for _,object in ipairs(state.selected:GetDescendants())do s.watchRemote(object)end end
        end
    end
    if not s then return end
    if now>=s.deadline then finish("tempo encerrado")return end
    if now>=s.nextSample then
        s.nextSample=now+.05 sample(s)
        status.Text="Ativacoes: "..s.activations.." | envios: "..s.outgoing.." | animacoes: "..s.animations
            .."\nMais proximo: "..fmt(s.nearest).." studs | "..math.ceil(s.deadline-now).."s"
            .."\nEnvios: "..(bridge.installed and"observador ativo"or"observador indisponivel")
    end
end)
state.close=function()
    if not state.alive then return end
    if state.session then finish("fechado")end
    state.alive=false if bridge.listener==listener then bridge.listener=nil end
    disconnect(state.connections)gui:Destroy()if env[KEY]==state then env[KEY]=nil end
end
connect(close.Activated,state.close)connect(gui.Destroying,state.close)
refreshTools()
print("[CM EMPURRAR DIAG v1] carregado | somente observacao | equipe o item e grave | saida="..state.remoteObserver)
