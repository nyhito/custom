-- CM DODGEBALL DIAG v1. Este arquivo usa o mesmo nome de upload do diagnostico anterior.
-- Leitura de time, cor, trajetoria, dano e inventario. Nao move/equipa/coleta bolas.
local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local RunService=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local me=Players.LocalPlayer
if not me then return end
local playerGui=me:WaitForChild("PlayerGui")
local env=_G
if type(getgenv)=="function"then
    local ok,value=pcall(getgenv)
    if ok and type(value)=="table"then env=value end
end
local KEY="__CM_DODGEBALL_DIAG_V1"
for _,key in ipairs({KEY,"__CM_PLATFORM_DIAG_V3","__CM_PLATFORM_DIAG_V2","__CM_PLATFORM_DIAG_V1"})do
    local old=env[key]
    if type(old)=="table"and type(old.close)=="function"then pcall(old.close)end
end
local state={version=1,alive=true,connections={},duration=45,partsSample=nil,picking=false,errors=0,report=nil}
env[KEY]=state
local gui,status,recordButton,popup
local refresh=function()end
local function read(object,key)
    if not object then return nil end
    local ok,value=pcall(function()return object[key]end)
    if ok then return value end
end
local function path(object)
    if not object then return"nil"end
    local ok,value=pcall(function()return object:GetFullName()end)
    return ok and value or"<removido>"
end
local function fmt(value,decimals)return value and string.format("%."..tostring(decimals or 2).."f",value)or"NA"end
local function vector(value)
    return typeof(value)=="Vector3"and string.format("(%.2f,%.2f,%.2f)",value.X,value.Y,value.Z)or"NA"
end
local function rgb(value)
    if typeof(value)~="Color3"then return"NA"end
    return string.format("#%02X%02X%02X",math.floor(value.R*255+.5),math.floor(value.G*255+.5),math.floor(value.B*255+.5))
end
local function serverTime()
    local ok,value=pcall(function()return Workspace:GetServerTimeNow()end)
    return ok and value or nil
end
local function clean(value)
    return tostring(value or""):lower():gsub("[^%w]"," ")
end
local function teamWord(value)
    local red,blue=false,false
    for word in clean(value):gmatch("%S+")do
        if word=="red"or word=="vermelho"or word=="vermelha"then red=true end
        if word=="blue"or word=="azul"then blue=true end
    end
    if red and not blue then return"vermelho"end
    if blue and not red then return"azul"end
end
local function colorClass(color)
    if typeof(color)~="Color3"then return"desconhecida"end
    local high=math.max(color.R,color.G,color.B)local low=math.min(color.R,color.G,color.B)
    if high-low<=.10 then return"cinza"end
    if color.R>=.30 and color.R>color.G+.18 and color.R>color.B+.10 then return"vermelho"end
    if color.B>=.30 and color.B>color.R+.16 and color.B>color.G+.08 then return"azul"end
    return"desconhecida"
end
local function ballName(value)
    local n=tostring(value or""):lower()
    return n:find("ball",1,true)~=nil or n:find("bola",1,true)~=nil or n:find("dodge",1,true)~=nil
end
local function relevant(name)
    local n=tostring(name):lower()
    for _,key in ipairs({"team","equipe","faction","side","owner","throw","active","danger","lethal","kill",
        "count","amount","stack","max","limit","ammo","ball","bola","pick","carry","held","equip","dead","hit"})do
        if n:find(key,1,true)then return true end
    end
    return n=="time"
end
local function describe(value)
    local t=typeof(value)
    if t=="Color3"then return rgb(value)
    elseif t=="BrickColor"then return value.Name.."/"..rgb(value.Color)
    elseif t=="Vector3"then return vector(value)
    elseif t=="CFrame"then return"pos="..vector(value.Position)
    elseif t=="Instance"then return value.ClassName.."("..path(value)..")"
    elseif t=="number"then return fmt(value,3)
    elseif t=="boolean"or value==nil then return tostring(value)
    elseif t=="string"then
        if #value<=80 and(teamWord(value)or ballName(value))then return string.format("%q",value)end
        return"<string:"..#value..">"
    end
    return"<"..t..">"
end
local function attributes(object)
    local ok,values=pcall(function()return object:GetAttributes()end)
    if not ok then return""end
    local keys={}for key in pairs(values)do if relevant(key)then table.insert(keys,key)end end table.sort(keys)
    local entries={}for _,key in ipairs(keys)do table.insert(entries,key.."="..describe(values[key]))end
    return table.concat(entries," "):sub(1,800)
end
local function disconnect(list)
    for _,connection in ipairs(list)do connection:Disconnect()end
    for i=#list,1,-1 do list[i]=nil end
end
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
    local connection=signal:Connect(guarded(callback))
    table.insert(bucket or state.connections,connection)return connection
end
local function property(object,key,callback,bucket)
    local ok,event=pcall(function()return object:GetPropertyChangedSignal(key)end)
    if ok then connect(event,callback,bucket)end
end
local function log(kind,text,critical)
    local s=state.session if not s then return end
    if #s.events>=(critical and 360 or 300)then s.omitted=s.omitted+1 return end
    table.insert(s.events,"+"..fmt(os.clock()-s.start,3).." srv="..fmt(serverTime(),3).." "..kind.." "..text)
end
local function selfRoot()
    local char=me.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    return root,hum,char
end
local function teamState()
    local team=read(me,"Team")local neutral=read(me,"Neutral")
    local teamColor=team and read(team,"TeamColor")or read(me,"TeamColor")
    local color=typeof(teamColor)=="BrickColor"and teamColor.Color or nil
    local byName=team and teamWord(team.Name)or nil
    local byColor=colorClass(color)
    if team and neutral~=true then
        if byName and(byColor=="vermelho"or byColor=="azul")and byName~=byColor then
            return"desconhecido","conflito Team.Name/TeamColor"
        end
        if byName then return byName,"Player.Team.Name"end
        if byColor=="vermelho"or byColor=="azul"then return byColor,"Player.Team.TeamColor"end
    end
    local found,source
    for _,object in ipairs({me,me.Character})do
        if object then
            for _,key in ipairs({"Team","TeamName","TeamColor","Side","Faction","Equipe","Time"})do
                local ok,value=pcall(function()return object:GetAttribute(key)end)
                if ok and value~=nil then
                    local candidate=type(value)=="string"and teamWord(value)or nil
                    if typeof(value)=="Color3"then candidate=colorClass(value)end
                    if typeof(value)=="BrickColor"then candidate=colorClass(value.Color)end
                    if candidate=="vermelho"or candidate=="azul"then
                        if found and found~=candidate then return"desconhecido","atributos em conflito"end
                        found=candidate source=path(object)..".ATR."..key
                    end
                end
            end
        end
    end
    return found or"desconhecido",source or"sem indicador confirmado"
end
local function carrier(part)
    for _,player in ipairs(Players:GetPlayers())do
        if player.Character and part:IsDescendantOf(player.Character)then return player end
    end
end
local function sphereLike(part)
    local size=part.Size local high=math.max(size.X,size.Y,size.Z)local low=math.min(size.X,size.Y,size.Z)
    return low>=.1 and high<=16 and high/low<=3
end
local function ballCandidate(part)
    if not part:IsA("BasePart")or not sphereLike(part)then return false end
    local current=part
    for _=1,5 do
        if not current or current==Workspace then break end
        if current:IsA("Accessory")then return false end
        current=current.Parent
    end
    local owner=carrier(part)
    if owner then
        local node=part.Parent local tool
        while node and node~=owner.Character do if node:IsA("Tool")then tool=node break end node=node.Parent end
        if not tool then return false end
    end
    if ballName(part.Name)or ballName(part.Parent and part.Parent.Name)then return true,"nome"end
    local parent=part.Parent
    if parent and parent:IsA("Tool")and ballName(parent.Name)then return true,"Tool"end
    local sample=state.partsSample
    if sample then
        if part==sample.part then return true,"amostra"end
        local ratio=part.Size.Magnitude/sample.size.Magnitude
        if ratio>=.65 and ratio<=1.5 then
            local mesh=read(part,"MeshId")
            if sample.mesh and sample.mesh~=""and mesh==sample.mesh then return true,"MeshId da amostra"end
            if part.Name==sample.name and part.Parent==sample.parent then return true,"familia da amostra"end
            if sample.shape==Enum.PartType.Ball and read(part,"Shape")==sample.shape then return true,"esfera da amostra"end
        end
    end
    return false
end
local function relation(team,color,held)
    if held then return"em_posse"end
    if color=="cinza"then return"inativa"end
    if(team~="vermelho"and team~="azul")or(color~="vermelho"and color~="azul")then return"indeterminada"end
    return team==color and"aliada"or"adversaria"
end
local function trajectory(position,velocity,root,ownVelocity,radius,hum)
    local r=position-root.Position local v=velocity-ownVelocity
    local speed2=v.X*v.X+v.Z*v.Z
    if speed2<1 then speed2=v.X*v.X+v.Y*v.Y+v.Z*v.Z end
    if speed2<1 then return nil end
    local t
    if v.X*v.X+v.Z*v.Z>=1 then t=-(r.X*v.X+r.Z*v.Z)/(v.X*v.X+v.Z*v.Z)
    else t=-(r.X*v.X+r.Y*v.Y+r.Z*v.Z)/speed2 end
    local closest=r+v*math.clamp(t,0,1.2)
    local miss=math.sqrt(closest.X*closest.X+closest.Z*closest.Z)
    local playerRadius=math.max(root.Size.X,root.Size.Z)/2+.5
    local playerHalfHeight=math.max(2.5,(read(hum,"HipHeight")or 2)+root.Size.Y/2)
    local closing=r.X*v.X+r.Y*v.Y+r.Z*v.Z<0
    return {time=t,miss=miss,vertical=math.abs(closest.Y),distance=r.Magnitude,closing=closing,
        candidate=closing and t>=0 and t<=1.2 and miss<=playerRadius+radius+.5
            and math.abs(closest.Y)<=playerHalfHeight+radius,
        relativeVelocity=v,clearRadius=playerRadius+radius+.5}
end
local function partDetail(part,id)
    local lines={id.." "..path(part).." ["..part.ClassName.."] cor="..colorClass(part.Color).." RGB="..rgb(part.Color),
        "  size="..vector(part.Size).." pos="..vector(part.Position).." velocidade_nativa="..vector(read(part,"AssemblyLinearVelocity"))
        .." ancora="..tostring(part.Anchored).." transparencia="..tostring(part.Transparency)
        .." CanCollide="..tostring(part.CanCollide).." CanTouch="..tostring(read(part,"CanTouch"))
        .." montagem="..path(read(part,"AssemblyRootPart")),
        "  ATR "..attributes(part).." | PAI "..attributes(part.Parent)}
    local n=0
    for _,object in ipairs(part:GetDescendants())do
        if object:IsA("SpecialMesh")or object:IsA("Texture")or object:IsA("Decal")or object:IsA("Trail")or object:IsA("Beam")then
            n=n+1 if n<=4 then
                local texture=read(object,"TextureId")or read(object,"Texture")or""
                local asset=tostring(texture):match("(%d%d%d%d+)")or"NA"
                table.insert(lines,"  VISUAL "..object.ClassName.." "..object.Name.." Color3="..rgb(read(object,"Color3"))
                    .." VertexColor="..vector(read(object,"VertexColor")).." asset="..asset.." Enabled="..tostring(read(object,"Enabled")))
            end
        end
    end
    return table.concat(lines,"\n")
end
local finish
local function start()
    if state.session then finish("interrompido")return end
    local s={start=os.clock(),serverStart=serverTime(),events={},initial={},connections={},actorConnections={},inventoryConnections={},
        balls={},catalog={},tools={},toolIds={},nextTool=0,peakTools=0,peakBalls=0,team="desconhecido",teamSource="NA",
        errors=0,omitted=0,ballOmitted=0,toolOmitted=0,inventoryEvents=0,samples=0,candidateSamples=0,
        ignoredOwn=0,ignoredGray=0,unknown=0,damage=0,threats={},nextSample=0,nextScan=0,nextInventory=0,
        nextActor=0,scanDirty=true,inventoryDirty=true,toolSerial=0,actorSerial=0,markers=0}
    state.session=s s.deadline=s.start+state.duration
    local function inventory(reason)
        s.inventoryDirty=false s.nextInventory=os.clock()+.3
        local char=me.Character local bag=me:FindFirstChildOfClass("Backpack")
        if char~=s.inventoryChar or bag~=s.inventoryBag then
            disconnect(s.inventoryConnections)s.inventoryChar=char s.inventoryBag=bag
            local function changed(object)
                if object:IsA("Tool")then s.inventoryDirty=true inventory("mudanca de Tool: "..object.Name)end
            end
            if char then connect(char.ChildAdded,changed,s.inventoryConnections)connect(char.ChildRemoved,changed,s.inventoryConnections)end
            if bag then connect(bag.ChildAdded,changed,s.inventoryConnections)connect(bag.ChildRemoved,changed,s.inventoryConnections)end
        end
        local owned={}local count,ballCount=0,0 local names={}
        local function scan(container)
            if not container then return end
            for _,tool in ipairs(container:GetChildren())do
                if tool:IsA("Tool")then
                    owned[tool]=true count=count+1
                    local possible=ballName(tool.Name)
                    if not possible then for _,part in ipairs(tool:GetDescendants())do
                        if part:IsA("BasePart")and ballCandidate(part)then possible=true break end
                    end end
                    if possible then ballCount=ballCount+1 end
                    local id=s.toolIds[tool]
                    if not id then s.nextTool=s.nextTool+1 id="T"..s.nextTool s.toolIds[tool]=id end
                    table.insert(names,id..":"..tool.Name..(container==char and"[EQUIPADA]"or"[BOLSA]")..(possible and"[BOLA?]"or""))
                    local record=s.tools[tool]
                    if not record and s.nextTool<=48 then
                        record={connections={},parent=container,values={},valueCount=0} s.tools[tool]=record
                        log("TOOL_NOVA",id.." "..path(tool).." ATR "..attributes(tool))
                        if #s.initial<60 then
                            table.insert(s.initial,"TOOL "..id.." "..path(tool).." Enabled="..tostring(tool.Enabled)
                                .." ManualActivationOnly="..tostring(tool.ManualActivationOnly).." RequiresHandle="..tostring(read(tool,"RequiresHandle"))
                                .." ATR "..attributes(tool))
                            local n=0 for _,child in ipairs(tool:GetDescendants())do
                                if child:IsA("RemoteEvent")or child:IsA("RemoteFunction")or child:IsA("Script")or child:IsA("LocalScript")or child:IsA("ValueBase")then
                                    n=n+1 if n<=12 then table.insert(s.initial,"  "..child.ClassName.." "..path(child)
                                        ..(child:IsA("ValueBase")and"="..describe(read(child,"Value"))or""))end
                                end
                            end
                        end
                        for _,eventName in ipairs({"Equipped","Unequipped","Activated","Deactivated"})do
                            local event=read(tool,eventName)
                            if event then connect(event,function()
                                s.inventoryEvents=s.inventoryEvents+1
                                if s.inventoryEvents<=120 then log("TOOL_"..eventName,id.." "..tool.Name.." parent="..path(tool.Parent))end
                                s.inventoryDirty=true
                            end,record.connections)end
                        end
                        connect(tool.AttributeChanged,function(name)
                            if relevant(name)then log("TOOL_ATR",id.." "..name.."="..describe(tool:GetAttribute(name)))end
                        end,record.connections)
                        local function watchValue(child)
                            if record.values[child]or not child:IsA("ValueBase")or record.valueCount>=12 then return end
                            record.values[child]=true record.valueCount=record.valueCount+1
                            local function valueChanged()log("TOOL_VALUE",id.." "..path(child).."="..describe(read(child,"Value")))end
                            property(child,"Value",valueChanged,record.connections)valueChanged()
                        end
                        for _,child in ipairs(tool:GetDescendants())do watchValue(child)end
                        connect(tool.DescendantAdded,watchValue,record.connections)
                    elseif record and record.parent~=container then
                        record.parent=container log("TOOL_TRANSFERIDA",id.." -> "..path(container))
                    end
                end
            end
        end
        scan(bag)scan(char)
        local lost={}for tool in pairs(s.tools)do if not owned[tool]then table.insert(lost,tool)end end
        for _,tool in ipairs(lost)do log("TOOL_SAIU",s.toolIds[tool].." "..tool.Name)disconnect(s.tools[tool].connections)s.tools[tool]=nil end
        table.sort(names)
        local signature=table.concat(names,", ")
        if signature~=s.inventorySignature then
            s.inventorySignature=signature
            log("INVENTARIO","total="..count.." bolas_candidatas="..ballCount.." "..signature)
        end
        if ballCount>s.peakBalls then
            s.peakBalls=ballCount log("PICO_BOLAS_NO_CLIENTE",ballCount.." "..signature,true)
        end
        s.peakTools=math.max(s.peakTools,count)s.toolCount=count s.ballToolCount=ballCount
    end
    s.inventory=inventory
    local function watchBall(part)
        if s.balls[part]then return end
        local yes,hint=ballCandidate(part)
        if not yes then return end
        local active=0 for _ in pairs(s.balls)do active=active+1 end
        if active>=64 or #s.catalog>=160 then s.ballOmitted=s.ballOmitted+1 return end
        local record={part=part,id="B"..(#s.catalog+1),connections={},created=os.clock(),samples={},maxSpeed=0,
            minDistance=math.huge,approaches=0,ignoredOwn=0,ignoredGray=0,gaps=0,lastThreat=-math.huge,hint=hint}
        s.balls[part]=record table.insert(s.catalog,record)
        record.detail=partDetail(part,record.id).."\n  CANDIDATO_POR="..tostring(hint)
        log("BOLA_CANDIDATA",record.id.." "..path(part).." RGB="..rgb(part.Color).." cor="..colorClass(part.Color))
        local function changed()
            local signature=rgb(part.Color).."/"..path(part.Parent)
            if signature~=record.signature then
                record.signature=signature log("BOLA_ESTADO",record.id.." cor="..colorClass(part.Color).." RGB="..rgb(part.Color)
                    .." parent="..path(part.Parent).." ATR "..attributes(part))
            end
        end
        for _,key in ipairs({"Color","BrickColor","Parent"})do property(part,key,changed,record.connections)end
        connect(part.AttributeChanged,function(name)if relevant(name)then log("BOLA_ATR",record.id.." "..name.."="..describe(part:GetAttribute(name)))end end,record.connections)
        local touched=read(part,"Touched")
        if touched then connect(touched,function(other)
            if me.Character and other and other:IsDescendantOf(me.Character)then
                log("TOQUE_LOCAL",record.id.." cor="..colorClass(part.Color).." peca="..other.Name,true)
            end
        end,record.connections)end
    end
    s.watchBall=watchBall
    local function scanWorld()
        s.scanDirty=false s.nextScan=os.clock()+2
        for _,object in ipairs(Workspace:GetDescendants())do if object:IsA("BasePart")then watchBall(object)end end
    end
    s.scan=scanWorld
    local function sideProbe(root,velocity,radius)
        local horizontal=Vector3.new(-velocity.Z,0,velocity.X)
        if horizontal.Magnitude<1 then return"laterais=NA"end
        local direction=horizontal.Unit
        local params=RaycastParams.new()params.FilterType=Enum.RaycastFilterType.Exclude
        local ignore={me.Character}
        for part in pairs(s.balls)do table.insert(ignore,part)end
        params.FilterDescendantsInstances=ignore
        pcall(function()params.RespectCanCollide=true end)
        local result={}
        for _,sign in ipairs({-1,1})do
            local travel=direction*(radius+1)*sign
            local wall=Workspace:Raycast(root.Position,travel,params)
            local ground=Workspace:Raycast(root.Position+travel,Vector3.new(0,-20,0),params)
            table.insert(result,(sign==-1 and"ladoA"or"ladoB").." dir="..vector(direction*sign)
                .." obstaculo="..(wall and path(wall.Instance).."@"..fmt(wall.Distance)or"nenhum")
                .." solo="..(ground and path(ground.Instance).."@"..fmt(ground.Distance)or"NA"))
        end
        return table.concat(result," | ")
    end
    local function actor()
        local root,hum,char=selfRoot()
        local team,source=teamState()
        local signature=team.."/"..source.."/"..path(read(me,"Team")).."/"..tostring(read(me,"Neutral"))
        s.team=team s.teamSource=source
        if signature~=s.teamSignature then
            s.teamSignature=signature
            log("TIME",team.." fonte="..source.." Team="..path(read(me,"Team")).." TeamColor="..describe(read(me,"TeamColor"))
                .." Neutral="..tostring(read(me,"Neutral")).." ATR "..attributes(me),true)
        end
        if char~=s.character or hum~=s.humanoid then
            disconnect(s.actorConnections)s.character=char s.humanoid=hum s.mePrevious=nil
            s.actorSerial=s.actorSerial+1 s.lastHealth=hum and hum.Health or nil
            log("PERSONAGEM",path(char).." ATR "..attributes(char))
            if hum then
                table.insert(s.initial,"MOVIMENTO "..path(char).." WalkSpeed="..describe(read(hum,"WalkSpeed"))
                    .." JumpPower="..describe(read(hum,"JumpPower")).." JumpHeight="..describe(read(hum,"JumpHeight"))
                    .." UseJumpPower="..describe(read(hum,"UseJumpPower")).." HipHeight="..describe(read(hum,"HipHeight")))
                property(hum,"Health",function()
                    local health=hum.Health
                    if s.lastHealth and health<s.lastHealth then
                        s.damage=s.damage+1
                        local nearby={}
                        for _,item in ipairs(s.threats)do if os.clock()-item.time<=1 then table.insert(nearby,item.id..":"..item.color.." t="..fmt(item.ttc))end end
                        log("DANO",fmt(s.lastHealth).." -> "..fmt(health).." time="..s.team.." riscos_recentes="..table.concat(nearby,","),true)
                    end
                    s.lastHealth=health
                end,s.actorConnections)
            end
        end
        return root,hum,char
    end
    local function sample()
        local now=os.clock()
        local root,hum,char=actor()
        if not root or not hum or hum.Health<=0 then s.mePrevious=nil return end
        s.samples=s.samples+1
        local ownVelocity=read(root,"AssemblyLinearVelocity")or Vector3.new(0,0,0)
        local previous=s.mePrevious
        if previous and previous.root==root then
            local dt=now-previous.time
            if dt>=.005 and dt<=.35 and(root.Position-previous.position).Magnitude<40 then ownVelocity=(root.Position-previous.position)/dt end
        end
        s.mePrevious={root=root,time=now,position=root.Position}
        local lost={}
        for part,record in pairs(s.balls)do
            if not part:IsDescendantOf(Workspace)then table.insert(lost,part)
            else
                local position=part.Position local native=read(part,"AssemblyLinearVelocity")or Vector3.new(0,0,0)
                local measured
                if record.previous then
                    local dt=now-record.previous.time local displacement=position-record.previous.position
                    if dt>=.005 and dt<=.35 and displacement.Magnitude<=80 then measured=displacement/dt else record.gaps=record.gaps+1 end
                end
                record.previous={time=now,position=position}
                local used=measured or native
                local color=colorClass(part.Color) local held=carrier(part)
                local role=relation(s.team,color,held)
                record.lastColor=color record.lastRole=role
                record.maxSpeed=math.max(record.maxSpeed,used.Magnitude)
                record.minDistance=math.min(record.minDistance,(position-root.Position).Magnitude)
                local radius=math.max(part.Size.X,part.Size.Y,part.Size.Z)/2
                local estimate=trajectory(position,used,root,ownVelocity,radius,hum)
                if estimate and estimate.closing and estimate.time>=0 and estimate.time<=1.2 then
                    local line="+"..fmt(now-s.start,3).." cor="..color.." classe="..role.." pos="..vector(position)
                        .." v_nativa="..vector(native).." v_medida="..vector(measured).." v_usada="..vector(used)
                        .." t="..fmt(estimate.time,3).." missH="..fmt(estimate.miss).." missY="..fmt(estimate.vertical)
                    if #record.samples<6 then table.insert(record.samples,line)end
                    if role=="aliada"then record.ignoredOwn=record.ignoredOwn+1 s.ignoredOwn=s.ignoredOwn+1 end
                    if role=="inativa"then record.ignoredGray=record.ignoredGray+1 s.ignoredGray=s.ignoredGray+1 end
                    if role=="indeterminada"then s.unknown=s.unknown+1 end
                    if role=="adversaria"and estimate.candidate then
                        s.candidateSamples=s.candidateSamples+1 record.approaches=record.approaches+1
                        if now-record.lastThreat>=.4 then
                            record.lastThreat=now
                            table.insert(s.threats,{id=record.id,color=color,time=now,ttc=estimate.time})
                            if #s.threats>40 then table.remove(s.threats,1)end
                            log("APROXIMACAO_CANDIDATA",record.id.." "..line,true)
                            if not record.probed then
                                record.probed=true
                                log("LATERAIS",record.id.." WalkSpeed="..fmt(read(hum,"WalkSpeed")).." "..sideProbe(root,used-ownVelocity,estimate.clearRadius),true)
                            end
                        end
                    end
                end
            end
        end
        for _,part in ipairs(lost)do
            local record=s.balls[part]record.removed=now
            log("BOLA_SAIU",record.id.." parent="..path(part.Parent))disconnect(record.connections)s.balls[part]=nil
        end
    end
    s.sample=sample
    s.mark=function()
        s.markers=s.markers+1 inventory("marca manual")
        log("MARCA_TERCEIRA_BOLA","tentativa="..s.markers.." tools="..s.toolCount.." bolas_candidatas="..s.ballToolCount,true)
    end
    inventory("inicio")actor()scanWorld()
    connect(Workspace.DescendantAdded,function(object)
        if object:IsA("BasePart")then watchBall(object)end
    end,s.connections)
    local seenText={}
    local function watchText(object)
        if seenText[object]or object.Name~="Message"or not object:IsA("TextLabel")then return end
        local holder=object.Parent local core=holder and holder.Parent
        if not holder or holder.Name~="MessageHolder"or not core or core.Name~="Core"or core.Parent~=playerGui then return end
        seenText[object]=true
        local function changed()
            local text=read(object,"Text")or""
            if text~=""then log("MENSAGEM_JOGO",string.format("%q",text:sub(1,180)))end
        end
        property(object,"Text",changed,s.connections)changed()
    end
    for _,object in ipairs(playerGui:GetDescendants())do watchText(object)end
    connect(playerGui.DescendantAdded,watchText,s.connections)
    log("INICIO","time="..s.team.." fonte="..s.teamSource.." bolas_candidatas="..#s.catalog)
    recordButton.Text="Parar"status.Text="Gravando. Faca os testes de bola e inventario."
end
local function buildReport(s,reason)
    local lines={"CM DODGEBALL DIAG v1 | PlaceId="..tostring(game.PlaceId).." GameId="..tostring(game.GameId),
        "Inicio_srv="..fmt(s.serverStart,3).." duracao="..fmt(os.clock()-s.start,3).."s fim="..reason,
        "Time_final="..s.team.." fonte="..s.teamSource.." Team="..path(read(me,"Team")).." TeamColor="..describe(read(me,"TeamColor")),
        "Bolas_catalogadas="..#s.catalog.." limite_bolas="..s.ballOmitted.." amostras="..s.samples
            .." aproximacoes_candidatas="..s.candidateSamples.." dano_eventos="..s.damage,
        "Amostras_ignoradas_aliadas="..s.ignoredOwn.." ignoradas_cinzas="..s.ignoredGray.." indefinidas="..s.unknown,
        "Tools_max_local="..s.peakTools.." bolas_Tool_max_local="..s.peakBalls.." eventos_equip_ativacao="..s.inventoryEvents
            .." marcas_terceira="..s.markers,
        "Eventos="..#s.events.." omitidos="..s.omitted.." erros="..s.errors,
        "REGRA: vermelho x azul; azul x vermelho. Cinzas e mesma equipe ignoradas como ameaca.",
        "READONLY: nao move/pula/equipa/coleta, nao cria Tools e nao envia remotes; nao instala hooks de callbacks.",
        "Coloracao e time sao inferidos dos dados locais. RGB neutro sugere cinza; texturas/atributos podem mudar a interpretacao.",
        "APROXIMACAO_CANDIDATA usa velocidade relativa, janela 1.2s e volumes aproximados. Nao prova colisao/morte.",
        "Velocidade medida pode divergir da nativa com CFrame/interpolacao. Amostragem20Hz pode perder eventos entre quadros.",
        "Touched/dano proximos sao correlacao. Laterais sao sondagens locais de obstaculo/solo, sem decisao automatica.",
        "Bolas no inventario sao candidatas por nome/amostra. Contagem local nao comprova capacidade aceita pelo servidor.",
        "Limites:64 bolas ativas/160 catalogadas;6 amostras por bola;eventos de baixa prioridade param em300 e total360.",
        "-- CONTEXTO E TOOLS --"}
    local function append(items,budget)
        local used,omitted=0,0
        for _,line in ipairs(items)do if used+#line+1<=budget then table.insert(lines,line)used=used+#line+1 else omitted=omitted+1 end end
        if omitted>0 then table.insert(lines,"["..omitted.." registros omitidos nesta secao]")end
    end
    append(s.initial,6000)
    table.insert(lines,"-- BOLAS E TRAJETORIAS --")
    local balls={}
    for _,record in ipairs(s.catalog)do
        local lines={record.detail,"  FIM cor="..tostring(record.lastColor).." classe="..tostring(record.lastRole)
            .." velocidade_pico="..fmt(record.maxSpeed).." distancia_min="..fmt(record.minDistance)
            .." riscos="..record.approaches.." aliadas_ignoradas="..record.ignoredOwn.." cinzas_ignoradas="..record.ignoredGray.." lacunas="..record.gaps}
        for _,sample in ipairs(record.samples)do table.insert(lines,"  "..sample)end
        table.insert(balls,table.concat(lines,"\n"))
    end
    append(balls,14000)
    table.insert(lines,"-- LINHA DO TEMPO --")append(s.events,18000)
    if s.lastError then table.insert(lines,"Ultimo_erro="..s.lastError)end
    return table.concat(lines,"\n")
end
finish=function(reason)
    local s=state.session if not s then return end
    state.report=buildReport(s,reason)state.session=nil
    disconnect(s.connections)disconnect(s.actorConnections)disconnect(s.inventoryConnections)
    for _,record in pairs(s.balls)do disconnect(record.connections)end
    for _,record in pairs(s.tools)do disconnect(record.connections)end
    recordButton.Text="Gravar "..state.duration.." s"
    status.Text="Pronto. Abra Relatorio e copie. Erros="..s.errors
end
local function ui(class,properties,parent)
    local object=Instance.new(class)for key,value in pairs(properties)do object[key]=value end object.Parent=parent return object
end
local function round(object)ui("UICorner",{CornerRadius=UDim.new(0,9)},object)end
gui=ui("ScreenGui",{Name="CM_Dodgeball_Diag",ResetOnSpawn=false,DisplayOrder=920,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},playerGui)
local panel=ui("Frame",{Position=UDim2.fromOffset(14,76),Size=UDim2.fromOffset(300,274),BackgroundColor3=Color3.fromRGB(17,19,24),BorderSizePixel=0,Active=true},gui)round(panel)
local function label(text,x,y,w,h,parent)
    return ui("TextLabel",{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,
        Font=Enum.Font.Gotham,TextSize=12,TextColor3=Color3.fromRGB(211,217,230),TextXAlignment=Enum.TextXAlignment.Left,TextWrapped=true},parent or panel)
end
local function button(name,text,x,y,w,parent)
    local b=ui("TextButton",{Name=name,Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,30),BorderSizePixel=0,
        BackgroundColor3=Color3.fromRGB(33,37,46),TextColor3=Color3.fromRGB(235,240,247),Font=Enum.Font.Gotham,TextSize=12},parent or panel)
    round(b)return b
end
local title=label("DODGEBALL / DIAG V1",14,0,200,36)title.Active=true title.Font=Enum.Font.GothamBold
local hide=button("Hide","−",230,4,25)local close=button("Close","×",262,4,25)
local select=button("SelectBall","Selecionar bola (se nao detectar)",14,43,272)
status=label("Grave e teste bolas azuis/vermelhas/cinzas. Marque a tentativa da terceira bola.",14,81,272,70)
label("Duracao (s)",14,157,160,28)
local duration=ui("TextBox",{Name="Duration",Text="45",Position=UDim2.fromOffset(226,157),Size=UDim2.fromOffset(60,28),ClearTextOnFocus=false,
    BackgroundColor3=Color3.fromRGB(29,32,39),TextColor3=Color3.fromRGB(231,237,244),TextSize=12,Font=Enum.Font.Gotham,BorderSizePixel=0},panel)round(duration)
recordButton=button("Capture","Gravar 45 s",14,196,130)
local reportButton=button("Report","Relatorio",156,196,130)
local mark=button("MarkThird","Marcar tentativa da 3a bola",14,234,272)
local mini=button("Mini","DODGE / DIAG",14,76,126,gui)mini.Visible=false
refresh=function()select.Text=state.picking and"Toque numa bola cinza no chao..."or"Selecionar bola (se nao detectar)"end
local function pick(position,processed)
    if not state.picking or processed then return end
    local camera=Workspace.CurrentCamera if not camera then return end
    local ray=camera:ScreenPointToRay(position.X,position.Y)
    local params=RaycastParams.new()params.FilterType=Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances=me.Character and{me.Character}or{}
    local hit=Workspace:Raycast(ray.Origin,ray.Direction*2000,params)
    local part=hit and hit.Instance
    if not part or not part:IsA("BasePart")or not sphereLike(part)or carrier(part)then status.Text="Toque numa bola no chao, nao no piso/personagem."return end
    state.partsSample={part=part,size=part.Size,mesh=read(part,"MeshId"),shape=read(part,"Shape"),name=part.Name,parent=part.Parent}
    state.picking=false refresh()status.Text="Amostra: "..path(part).." RGB="..rgb(part.Color)
    if state.session then state.session.scanDirty=true state.session.watchBall(part)end
end
local function showReport()
    if state.session then finish("relatorio solicitado")end
    if not state.report then status.Text="Primeiro grave uma rodada."return end
    if popup then popup:Destroy()end
    local camera=Workspace.CurrentCamera local view=camera and camera.ViewportSize or Vector2.new(845,420)
    local w,h=math.min(700,view.X-24),math.min(350,view.Y-36)
    popup=ui("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(w,h),BackgroundColor3=Color3.fromRGB(17,19,24),BorderSizePixel=0},gui)round(popup)
    local copy=button("Copy","Copiar",12,8,100,popup)local done=button("Done","Fechar",w-112,8,100,popup)
    local scroll=ui("ScrollingFrame",{Position=UDim2.fromOffset(12,47),Size=UDim2.new(1,-24,1,-59),CanvasSize=UDim2.new(),
        AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4,BackgroundColor3=Color3.fromRGB(23,26,33),BorderSizePixel=0},popup)
    local box=ui("TextBox",{Text=state.report,ClearTextOnFocus=false,MultiLine=true,BackgroundTransparency=1,Size=UDim2.new(1,-10,0,0),
        AutomaticSize=Enum.AutomaticSize.Y,Font=Enum.Font.Code,TextSize=11,TextColor3=Color3.fromRGB(220,226,238),TextWrapped=true,
        TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top},scroll)
    copy.Activated:Connect(function()
        if type(setclipboard)=="function"then local ok=pcall(setclipboard,state.report)if ok then copy.Text="Copiado"return end end
        box:CaptureFocus()box.CursorPosition=#box.Text+1 box.SelectionStart=1 copy.Text="Texto selecionado"
    end)
    done.Activated:Connect(function()if popup then popup:Destroy()popup=nil end end)
end
connect(select.Activated,function()state.picking=not state.picking refresh()end)
connect(UIS.TouchTapInWorld,pick)
connect(UIS.InputBegan,function(input,processed)if input.UserInputType==Enum.UserInputType.MouseButton1 then pick(UIS:GetMouseLocation(),processed)end end)
connect(recordButton.Activated,start)connect(reportButton.Activated,showReport)
connect(mark.Activated,function()
    if not state.session then status.Text="Comece a gravar antes de marcar a tentativa."return end
    state.session.mark()status.Text="Tentativa marcada. Tente pegar a terceira bola normalmente."
end)
connect(duration.FocusLost,function()
    if state.session then duration.Text=tostring(state.duration)return end
    local value=tonumber(duration.Text)if value and value==value then state.duration=math.floor(math.clamp(value,15,90))end
    duration.Text=tostring(state.duration)recordButton.Text="Gravar "..state.duration.." s"
end)
connect(hide.Activated,function()panel.Visible=false mini.Position=panel.Position mini.Visible=true end)
connect(mini.Activated,function()panel.Visible=true mini.Visible=false end)
local dragging
connect(title.InputBegan,function(input)
    if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then dragging={input=input,start=input.Position,position=panel.Position}end
end)
connect(UIS.InputChanged,function(input)
    if not dragging or input~=dragging.input and input.UserInputType~=Enum.UserInputType.MouseMovement then return end
    local shift=input.Position-dragging.start local camera=Workspace.CurrentCamera local view=camera and camera.ViewportSize or Vector2.new(845,420)
    panel.Position=UDim2.fromOffset(math.clamp(dragging.position.X.Offset+shift.X,0,math.max(0,view.X-300)),math.clamp(dragging.position.Y.Offset+shift.Y,0,math.max(0,view.Y-36)))
end)
connect(UIS.InputEnded,function(input)if dragging and input==dragging.input then dragging=nil end end)
connect(RunService.Heartbeat,function()
    local s=state.session if not s then return end
    local now=os.clock()if now>=s.deadline then finish("tempo encerrado")return end
    if s.inventoryDirty or now>=s.nextInventory then s.inventory("sondagem")end
    if s.scanDirty or now>=s.nextScan then s.scan()end
    if now>=s.nextSample then
        s.nextSample=now+.05 s.sample()
        local active=0 for _ in pairs(s.balls)do active=active+1 end
        status.Text="Time: "..s.team.."\nBolas candidatas: "..active.." | aproximacoes: "..s.candidateSamples
            .."\nTools: "..(s.toolCount or 0).." | bolas no inventario: "..(s.ballToolCount or 0).." | "..math.ceil(s.deadline-now).."s"
    end
end)
state.close=function()
    if not state.alive then return end
    if state.session then finish("fechado")end
    state.alive=false disconnect(state.connections)gui:Destroy()
    if env[KEY]==state then env[KEY]=nil end
end
connect(close.Activated,state.close)connect(gui.Destroying,state.close)
print("[CM DODGEBALL DIAG v1] carregado | apenas leitura | grave e marque a tentativa da terceira bola")
