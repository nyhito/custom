-- CM PLATAFORMAS DIAG v3: OnClientEvent + OnClientInvoke de Events.RemoteFunction.
-- Encaminha o callback original, sem chamadas artificiais; tenta restaurar ao encerrar.
-- Pode iniciar antes do mapa. Dados ausentes do cliente nao sao previstos.
local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local RS=game:GetService("ReplicatedStorage")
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
local KEY="__CM_PLATFORM_DIAG_V3"
-- Referencias antigas somente para encerrar as coletas anteriores ao atualizar.
for _,key in ipairs({KEY,"__CM_PLATFORM_DIAG_V2","__CM_PLATFORM_DIAG_V1"})do
    local previous=env[key]
    if type(previous)=="table"and type(previous.close)=="function"then pcall(previous.close)end
end
local state={version=3,alive=true,picking=false,parts={},connections={},duration=90,report=nil,errors=0}
env[KEY]=state
local REGISTRY_KEY="__CM_PLATFORM_DIAG_RF_RECORDS"
local rfRegistry=env[REGISTRY_KEY]
if type(rfRegistry)~="table"then rfRegistry=setmetatable({},{__mode="k"})env[REGISTRY_KEY]=rfRegistry end
local status,capture,gui,popup
local refresh=function()end
local function normalize(value)
    local text=tostring(value or""):lower():gsub("<[^>]->","")
    for from,to in pairs({["á"]="a",["ã"]="a",["â"]="a",["à"]="a",["é"]="e",["ê"]="e",
        ["í"]="i",["ó"]="o",["ô"]="o",["õ"]="o",["ú"]="u",["ç"]="c"})do text=text:gsub(from,to)end
    return(text:gsub("[^%w]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$"))
end
local COLOR_WORDS={rosa="rosa",pink="rosa",roxo="roxo",purple="roxo",violet="roxo",violeta="roxo",lilas="roxo",
    vermelho="vermelho",vermelha="vermelho",red="vermelho",azul="azul",blue="azul",verde="verde",green="verde",
    amarelo="amarelo",amarela="amarelo",yellow="amarelo",laranja="laranja",orange="laranja",
    branco="branco",branca="branco",white="branco",preto="preto",preta="preto",black="preto",
    cinza="cinza",gray="cinza",grey="cinza",marrom="marrom",brown="marrom",magenta="magenta",cyan="ciano",ciano="ciano"}
local function colorWord(text)
    for word in normalize(text):gmatch("%S+")do if COLOR_WORDS[word]then return COLOR_WORDS[word]end end
end
local function relevant(text)
    local n=normalize(text):gsub(" ","")
    if n=="cor"then return true end
    for _,key in ipairs({"color","colour","platform","plataforma","tile","round","rodada","stage","fase",
        "selected","chosen","target","safe","correta","minigame"})do
        if n:find(key,1,true)then return true end
    end
    return false
end
local function path(object)
    if not object then return"nil"end
    local ok,value=pcall(function()return object:GetFullName()end)
    return ok and value or"<removido>"
end
local function read(object,key)
    local ok,value=pcall(function()return object[key]end)
    if ok then return value end
end
local function serverTime()
    local ok,value=pcall(function()return Workspace:GetServerTimeNow()end)
    return ok and value or nil
end
local function fmt(value,digits)return value and string.format("%."..tostring(digits or 3).."f",value)or"NA"end
local function rgb(value)
    return string.format("#%02X%02X%02X",math.floor(value.R*255+.5),math.floor(value.G*255+.5),math.floor(value.B*255+.5))
end
local function asset(value)
    local text=tostring(value or"")
    if text==""then return"nenhum"end
    local id=text:match("rbxassetid://(%d+)")or text:match("[?&]id=(%d+)")or text:match("^(%d+)$")
    if id then return"id:"..id end
    if text:match("^rbxasset://[%w/_%.%-]+$")then return text:sub(1,110)end
    return"<asset:"..#text..">"
end
local function summary(value)
    local kind=typeof(value)
    if kind=="Color3"then return rgb(value)
    elseif kind=="BrickColor"then return value.Name.."/"..rgb(value.Color)
    elseif kind=="Vector3"then return string.format("(%.2f,%.2f,%.2f)",value.X,value.Y,value.Z)
    elseif kind=="CFrame"then return"pos="..summary(value.Position)
    elseif kind=="Instance"then return value.ClassName.."("..path(value)..")"
    elseif kind=="number"then return fmt(value)
    elseif kind=="boolean"or value==nil then return tostring(value)
    elseif kind=="EnumItem"then return tostring(value)
    elseif kind=="string"then
        local text=value:gsub("[\r\n]"," ")
        if colorWord(text)or relevant(text)then return string.format("%q",text:sub(1,140))end
        return"<string:"..#value..">"
    end
    return"<"..kind..">"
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
            if state.session then state.session.errors=state.session.errors+1 state.session.lastError=tostring(problem):sub(1,140)end
        end
    end
end
local function connect(signal,callback,bucket)
    local connection=signal:Connect(guarded(callback))
    table.insert(bucket or state.connections,connection)return connection
end
local function signal(object,property,callback,bucket)
    local ok,event=pcall(function()return object:GetPropertyChangedSignal(property)end)
    if ok then connect(event,callback,bucket)end
end
local function event(kind,detail,key,interval)
    local session=state.session
    if not session then return end
    local now=os.clock()
    if key and interval and now-(session.lastEvent[key]or-math.huge)<interval then
        session.throttled=session.throttled+1 return
    end
    if key then session.lastEvent[key]=now end
    if #session.events>=300 then session.omitted=session.omitted+1 return end
    table.insert(session.events,"+"..fmt(now-session.start).." srv="..fmt(serverTime()).." "..kind.." "..detail)
end
local function attributes(object)
    local ok,values=pcall(function()return object:GetAttributes()end)
    if not ok then return""end
    local keys={}for name,value in pairs(values)do
        if relevant(name)or typeof(value)=="Color3"or typeof(value)=="BrickColor"then table.insert(keys,name)end
    end
    table.sort(keys)
    local items={}for _,name in ipairs(keys)do table.insert(items,name.."="..summary(values[name]))end
    return table.concat(items," "):sub(1,650)
end
local function excluded(object)
    for _,player in ipairs(Players:GetPlayers())do
        if player.Character and object:IsDescendantOf(player.Character)then return true end
    end
    local ancestor=object.Parent
    while ancestor and ancestor~=Workspace do
        if ancestor:FindFirstChildOfClass("Humanoid")then return true end
        ancestor=ancestor.Parent
    end
    return false
end
local function nearby(part,picked)
    if not part:IsA("BasePart")or excluded(part)then return false end
    local position,size=part.Position,part.Size
    local p,s=picked.Position,picked.Size
    local span=math.max(s.X,s.Z)
    local dx,dz=position.X-p.X,position.Z-p.Z
    return math.abs(position.Y-p.Y)<=math.max(3,s.Y*1.5)
        and dx*dx+dz*dz<=math.min(300,math.max(70,span*5))^2
        and size.Magnitude>=s.Magnitude*.4 and size.Magnitude<=s.Magnitude*2.5
end
local function selectFloor(part)
    if state.session then status.Text="Pare a coleta antes de selecionar outro piso."return end
    if not part or not part:IsA("BasePart")or excluded(part)then status.Text="Toque diretamente numa plataforma."return end
    state.picking=false state.picked=part
    local parts={part}
    for _,object in ipairs(Workspace:GetDescendants())do
        if object~=part and nearby(object,part)then table.insert(parts,object)end
    end
    table.sort(parts,function(a,b)
        if a==b then return false end
        if a==part then return true elseif b==part then return false end
        return(a.Position-part.Position).Magnitude<(b.Position-part.Position).Magnitude
    end)
    state.selectionOmitted=math.max(0,#parts-24)
    while #parts>24 do table.remove(parts)end
    state.parts=parts
    status.Text=#parts.." partes candidatas. Grave antes de a cor ser anunciada."
    refresh()
end
local function autoFloor()
    local map=Workspace:FindFirstChild("Map")
    local floor=map and map:FindFirstChild("Platforms")
    if not floor then return false end
    local parts={}
    for _,name in ipairs({"Brown","Pink","White","Purple","Yellow","Blue","Green"})do
        local part=floor:FindFirstChild(name)
        if part and part:IsA("BasePart")then table.insert(parts,part)end
    end
    if #parts<3 then return false end
    state.picked=parts[1]state.parts=parts state.selectionOmitted=0 state.picking=false
    return true
end
local function pickScreen(position,processed)
    if not state.picking or processed then return end
    local camera=Workspace.CurrentCamera
    if not camera then return end
    local ray=camera:ScreenPointToRay(position.X,position.Y)
    local params=RaycastParams.new()
    params.FilterType=Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances=me.Character and{me.Character}or{}
    local hit=Workspace:Raycast(ray.Origin,ray.Direction*3000,params)
    if hit then selectFloor(hit.Instance)else status.Text="Nenhum piso atingido. Toque na plataforma de novo."end
end
local function visible(object)
    if(read(object,"TextTransparency")or 0)>=.98 then return false end
    local current=object
    while current and current~=playerGui do
        if current:IsA("GuiObject")and not current.Visible then return false end
        if current:IsA("ScreenGui")and not current.Enabled then return false end
        if current:IsA("CanvasGroup")and(read(current,"GroupTransparency")or 0)>=.98 then return false end
        current=current.Parent
    end
    return current==playerGui
end
local function gameText(object)
    if not(object:IsA("TextLabel")or object:IsA("TextButton")or object:IsA("TextBox"))then return false end
    if object:IsDescendantOf(gui)then return false end
    local p=path(object):lower()
    return not p:find("chat",1,true)and not p:find("bubble",1,true)
end
local function textSnapshot(object)
    local raw=read(object,"Text")or""
    local content=read(object,"ContentText")or raw
    local localized=read(object,"LocalizedText")or""
    local interesting=colorWord(raw)or colorWord(content)or colorWord(localized)
        or relevant(raw)or relevant(content)or relevant(localized)
    if not interesting then return nil end
    local shown=visible(object)
    local rawClean=normalize(raw)
    local cue=COLOR_WORDS[rawClean]or COLOR_WORDS[normalize(content)]or COLOR_WORDS[normalize(localized)]
    local detail=path(object).." visivel="..tostring(shown).." Text="..string.format("%q",raw:sub(1,150))
    if content~=raw then detail=detail.." Content="..string.format("%q",content:sub(1,120))end
    if localized~=""and localized~=content and localized~=raw then detail=detail.." Localized="..string.format("%q",localized:sub(1,120))end
    local tint=read(object,"TextColor3")
    if typeof(tint)=="Color3"then detail=detail.." textoRGB="..rgb(tint)end
    return detail,cue,shown
end
local function partInfo(part,index)
    local lines={"P"..index.." "..path(part).." ["..part.ClassName.."]",
        "  RGB="..summary(part.Color).." BrickColor="..summary(part.BrickColor)
        .." pos="..summary(part.Position).." size="..summary(part.Size)
        .." material="..tostring(part.Material).." transparencia="..tostring(part.Transparency)
        .." colisao="..tostring(part.CanCollide).." ancora="..tostring(part.Anchored)}
    if part:IsA("MeshPart")then
        table.insert(lines,"  MESH "..asset(read(part,"MeshId")).." TEXTURE "..asset(read(part,"TextureID")))
    end
    local attrs=attributes(part)if attrs~=""then table.insert(lines,"  ATR "..attrs)end
    local count=0
    for _,descendant in ipairs(part:GetDescendants())do
        if descendant:IsA("Texture")or descendant:IsA("Decal")or descendant:IsA("SurfaceAppearance")then
            count=count+1
            if count<=4 then
                table.insert(lines,"  VISUAL "..descendant.ClassName.." "..descendant.Name
                    .." Color3="..summary(read(descendant,"Color3")).." Color="..summary(read(descendant,"Color"))
                    .." Texture="..asset(read(descendant,"Texture")).." ColorMap="..asset(read(descendant,"ColorMap")))
            end
        end
    end
    return table.concat(lines,"\n")
end
local function roundLabel(object)
    local core=playerGui:FindFirstChild("Core")
    local holder=core and core:FindFirstChild("MessageHolder")
    return holder~=nil and object.Name=="Message"and object:IsDescendantOf(holder)
end
local function payloadInfo(args,session)
    local found,seen,indices={},{},{}
    local budget,limited=80,false
    local hasRGB=false
    local function foundAt(color,location)
        if not color then return end
        if not found[color]then found[color]={}end
        if #found[color]<4 then table.insert(found[color],location)end
    end
    local function matchRGB(value,location)
        hasRGB=true
        for _,entry in ipairs(session.palette)do
            local d=(value.R-entry.rgb.R)^2+(value.G-entry.rgb.G)^2+(value.B-entry.rgb.B)^2
            if d<=.00015 then foundAt(entry.color,location..":RGB-proximo")end
        end
    end
    local safeKeys={color=true,colour=true,cor=true,message=true,text=true,args=true,data=true,payload=true,
        selected=true,chosen=true,target=true,safe=true,index=true,duration=true,delay=true,time=true,timestamp=true,round=true}
    local function keyName(key,index)
        if type(key)=="number"then return tostring(key)end
        if type(key)=="string"then
            local clean=normalize(key):gsub(" ","")
            if #clean<=32 and(safeKeys[clean]or relevant(clean))then return clean end
        end
        return"k"..index
    end
    local visit
    visit=function(value,location,depth)
        budget=budget-1
        if budget<0 then limited=true return"<limite>"end
        local kind=typeof(value)
        if kind=="string"then
            local text=normalize(value:sub(1,384))
            local literal=COLOR_WORDS[text]
            if literal then foundAt(literal,location..":literal")return"cor:"..literal end
            local words={}for word in text:gmatch("%S+")do
                local color=COLOR_WORDS[word]
                if color and not words[color]then words[color]=true foundAt(color,location..":texto")end
            end
            local list={}for color in pairs(words)do table.insert(list,color)end table.sort(list)
            return"<string:"..#value..(#list>0 and" cores="..table.concat(list,",")or"")..">"
        elseif kind=="Color3"then matchRGB(value,location)return rgb(value)
        elseif kind=="BrickColor"then
            matchRGB(value.Color,location)
            foundAt(COLOR_WORDS[normalize(value.Name)],location..":BrickColor")
            return"BrickColor("..rgb(value.Color)..")"
        elseif kind=="Instance"then
            local floor=state.picked and state.picked.Parent
            if floor and value:IsDescendantOf(floor)then
                foundAt(COLOR_WORDS[normalize(value.Name)],location..":plataforma")
                return value.ClassName.."("..path(value)..")"
            end
            return"<Instance:"..value.ClassName..">"
        elseif kind=="number"then
            if value>=0 and value<=7 and value==math.floor(value)and #indices<8 then table.insert(indices,location.."="..value)end
            return value==value and math.abs(value)<math.huge and fmt(value)or"<numero-nao-finito>"
        elseif kind=="boolean"or value==nil then return tostring(value)
        elseif kind=="table"then
            if seen[value]then return"<referencia-repetida>"end
            if depth>=3 then limited=true return"<tabela:limite-profundidade>"end
            seen[value]=true
            local entries={}local count=0
            for key,item in next,value do
                count=count+1
                if count>20 then limited=true break end
                local name=keyName(key,count)
                table.insert(entries,name.."="..visit(item,location.."."..name,depth+1))
                if budget<=0 then limited=true break end
            end
            return"{"..table.concat(entries,",").."}"
        end
        return"<"..kind..">"
    end
    local items={}
    for i=1,math.min(args.n,8)do table.insert(items,"a"..i.."="..visit(args[i],"a"..i,0))end
    if args.n>8 then limited=true end
    local colors={}for color in pairs(found)do table.insert(colors,color)end table.sort(colors)
    local locations={}for _,color in ipairs(colors)do table.insert(locations,color..":"..table.concat(found[color],"/"))end
    return {colors=found,colorNames=colors,description=table.concat(items," "):sub(1,900),
        locations=table.concat(locations," "):sub(1,650),limited=limited,hasRGB=hasRGB,indices=indices}
end
local function recordPacket(session,info,args,kind)
    if state.session~=session or not session.active then return end
    local now=os.clock()
    info.received=info.received+1 session.received=session.received+1
    if kind=="RF_ENTRADA"then session.rfCalls=session.rfCalls+1 end
    if now-info.window>=1 then info.window=now info.windowCount=0 end
    info.windowCount=info.windowCount+1
    if info.windowCount>30 then info.sampledOut=info.sampledOut+1 session.remoteSampledOut=session.remoteSampledOut+1 return end
    local result=payloadInfo(args,session)
    info.parsed=info.parsed+1
    if result.limited then session.payloadLimited=session.payloadLimited+1 end
    local candidate=#result.colorNames>0 or result.hasRGB or #result.indices>0 and(relevant(info.name)or info.parsed<=4)
    if candidate then
        info.candidates=info.candidates+1
        local item={time=now,source=info.name,kind=kind,colors=result.colors,colorNames=result.colorNames,
            description=result.description,locations=result.locations,limited=result.limited,indices=result.indices}
        if #session.remoteCandidates<180 then table.insert(session.remoteCandidates,item)
        else session.remoteCandidateOmitted=session.remoteCandidateOmitted+1 end
        event(kind=="RF_ENTRADA"and"RF_SINAL"or"REMOTE_SINAL",info.name.." cores="..table.concat(result.colorNames,",")
            .." indices="..table.concat(result.indices,",").." campos="..result.locations.." "..result.description)
    elseif kind=="RF_ENTRADA"and session.rfGeneric<40 then
        session.rfGeneric=session.rfGeneric+1 event("RF_RECEBIDO",info.name.." "..result.description)
    elseif kind~="RF_ENTRADA"and info.parsed<=2 and session.genericPackets<32 then
        session.genericPackets=session.genericPackets+1 event("REMOTE_TIPOS",info.name.." "..result.description)
    end
end
local function readCallback(object)
    if type(getcallbackvalue)=="function"then
        local ok,value=pcall(getcallbackvalue,object,"OnClientInvoke")
        if ok then return true,value,getcallbackvalue,"getcallbackvalue"end
    end
    local function direct(instance)return instance.OnClientInvoke end
    local ok,value=pcall(direct,object)
    if ok then return true,value,direct,"leitura-direta"end
    return false,nil,nil,"callback nao legivel; getcallbackvalue ausente/indisponivel"
end
local function observeRemoteFunction(session)
    local bindings={}
    local lastCheck=-math.huge
    local info={name="ReplicatedStorage.Events.RemoteFunction",received=0,parsed=0,candidates=0,
        sampledOut=0,window=-math.huge,windowCount=0}
    session.rfInfo=info session.rfStatus="Aguardando RemoteFunction"
    local function status(text)
        if text==session.rfStatus then return end
        session.rfStatus=text event("RF_STATUS",text)
        print("[CM PLAT DIAG v3] RF: "..text)
    end
    local function restore(object,record)
        record.listener=nil
        local ok,current=pcall(record.reader,object,"OnClientInvoke")
        if not ok then session.rfRestoreErrors=session.rfRestoreErrors+1 return end
        if current~=record.wrapper then
            session.rfChanged=session.rfChanged+1
            if rfRegistry[object]==record then rfRegistry[object]=nil end
            return
        end
        local written=pcall(function()object.OnClientInvoke=record.original end)
        if not written then session.rfRestoreErrors=session.rfRestoreErrors+1 return end
        local verified,value=pcall(record.reader,object,"OnClientInvoke")
        if verified and value==record.original then
            session.rfRestored=session.rfRestored+1
            if rfRegistry[object]==record then rfRegistry[object]=nil end
        else session.rfRestoreErrors=session.rfRestoreErrors+1 end
    end
    session.rfStop=function()
        session.rfLastStatus=session.rfStatus
        for object,record in pairs(bindings)do restore(object,record)end
        bindings={}session.rfStatus="Coleta encerrada"
    end
    session.rfPoll=function(force)
        if not session.active then return end
        local now=os.clock()
        if not force and now-lastCheck<.25 then return end
        lastCheck=now
        local events=RS:FindFirstChild("Events")
        local object=events and events:FindFirstChild("RemoteFunction")
        if object and not object:IsA("RemoteFunction")then object=nil end
        local removed={}
        for instance in pairs(bindings)do if instance~=object then table.insert(removed,instance)end end
        for _,instance in ipairs(removed)do restore(instance,bindings[instance])bindings[instance]=nil end
        if not object then status("Aguardando ReplicatedStorage.Events.RemoteFunction")return end
        local ok,current,reader,method=readCallback(object)
        if not ok then status("Indisponivel: "..method)return end
        local active=bindings[object]
        if active and current==active.wrapper and active.listener then return end
        if active then active.listener=nil bindings[object]=nil session.rfReplaced=session.rfReplaced+1 end
        if type(current)~="function"then status("Aguardando callback original; nada foi substituido")return end
        local record=rfRegistry[object]
        if record and current==record.wrapper then
            -- Reuse a previously neutralized wrapper if restoring it had failed.
            record.reader=reader
        else
            record={original=current,reader=reader,listener=nil}
            record.wrapper=function(...)
                local listener=record.listener
                if listener then pcall(listener,table.pack(...))end
                -- Direct forwarding preserves nil arguments, multiple returns, errors and yielding.
                return record.original(...)
            end
        end
        local stable,value=pcall(reader,object,"OnClientInvoke")
        if not stable or value~=current then status("Callback mudou durante a leitura; nova tentativa pendente")return end
        record.listener=function(args)
            local recorded,problem=pcall(recordPacket,session,info,args,"RF_ENTRADA")
            if not recorded then
                session.errors=session.errors+1 state.errors=state.errors+1
                session.lastError=tostring(problem):sub(1,140)
            end
        end
        local written=pcall(function()object.OnClientInvoke=record.wrapper end)
        if not written then record.listener=nil status("Indisponivel: atribuicao do callback recusada")return end
        bindings[object]=record rfRegistry[object]=record session.rfInstalled=session.rfInstalled+1
        local verified,observed=pcall(reader,object,"OnClientInvoke")
        if not verified or observed~=record.wrapper then
            record.listener=nil status("Instalacao nao confirmada; coleta RF desativada")return
        end
        session.rfGetter=method
        local source="NA"
        if debug and type(debug.info)=="function"then
            local inspected,value=pcall(debug.info,record.original,"s")
            if inspected and type(value)=="string"then source=value:sub(1,160)end
        end
        event("RF_ORIGINAL","leitor="..method.." origem="..source)
        status("Ativa: argumentos observados antes do callback original")
    end
    session.rfPoll(true)
end
local function observeRemotes(session,roots)
    local seen={}
    local function watch(object)
        if seen[object]then return end
        local eventObject=object:IsA("RemoteEvent")or object:IsA("UnreliableRemoteEvent")
        local callbackObject=object:IsA("RemoteFunction")
        if not eventObject and not callbackObject then return end
        seen[object]=true
        local name=path(object)
        local lower=name:lower()
        for _,skip in ipairs({"chat","whisper","bubble","voice","voip","purchase","receipt","auth"})do
            if lower:find(skip,1,true)then session.remoteExcluded=session.remoteExcluded+1 return end
        end
        if callbackObject then
            session.remoteFunctions=session.remoteFunctions+1
            if session.remoteFunctions<=12 then table.insert(session.initial,"RemoteFunction encontrada "..name)end
            if session.rfPoll then session.rfPoll(true)end
            return
        end
        if #session.remotes>=200 then session.remoteLimit=session.remoteLimit+1 return end
        local inbound=read(object,"OnClientEvent")
        if not inbound then session.remoteUnavailable=session.remoteUnavailable+1 return end
        local info={name=name,received=0,parsed=0,candidates=0,sampledOut=0,window=-math.huge,windowCount=0}
        table.insert(session.remotes,info)
        connect(inbound,function(...)
            recordPacket(session,info,table.pack(...),"EVENTO")
        end,session.connections)
    end
    for _,root in ipairs(roots)do
        for _,object in ipairs(root:GetDescendants())do watch(object)end
        connect(root.DescendantAdded,watch,session.connections)
    end
    connect(Workspace.DescendantAdded,function(object)
        if object:IsA("RemoteEvent")or object:IsA("UnreliableRemoteEvent")or object:IsA("RemoteFunction")then
            local map=Workspace:FindFirstChild("Map")
            if map and object:IsDescendantOf(map)then watch(object)end
        end
    end,session.connections)
end
local function comparisonLines(session)
    local lines={"-- COMPARACAO DE CORES RECEBIDAS E AVISOS --",
        "Delta positivo: callback com cor observado antes do aviso; nao prova escolha da rodada.",
        "Ate 50ms de diferenca: quase simultaneo/ordem dos callbacks, sem antecipacao demonstrada.",
        "Avisos detectados por sondagem podem atrasar ate 200ms; JANELA_SONDAGEM nao demonstra antecipacao.",
        "Paletas com varias cores nao identificam uma escolha unica. Confirme em rodadas diferentes."}
    local previous=session.start-.051
    for index,cue in ipairs(session.cueEntries)do
        table.insert(lines,"AVISO #"..index.." "..cue.color.." +"..fmt(cue.time-session.start).."s"
            .." origem="..cue.source..(cue.initial and" [JA VISIVEL NO INICIO; recepcao anterior nao capturada]"or""))
        local matches,indices={},{}
        for _,packet in ipairs(session.remoteCandidates)do
            if packet.time>previous+.05 and packet.time<=cue.time+.05 then
                if packet.colors[cue.color]then table.insert(matches,packet)
                elseif #packet.colorNames==0 and #packet.indices>0 then table.insert(indices,packet)end
            end
        end
        table.sort(matches,function(a,b)return a.time>b.time end)
        if #matches==0 then table.insert(lines,"  Nenhum pacote com essa cor correspondeu neste intervalo/escopo.")end
        for i=1,math.min(5,#matches)do
            local packet=matches[i]
            local delta=cue.time-packet.time
            local classification=math.abs(delta)<=.05 and"QUASE_SIMULTANEO"
                or delta<=(cue.pollWindow+.05)and"JANELA_SONDAGEM"or"CANDIDATO_ANTERIOR"
            table.insert(lines,"  "..classification.." delta="..fmt(delta).."s "..packet.source
                .." origem="..tostring(packet.kind)
                .." cores="..table.concat(packet.colorNames,",")..(#packet.colorNames>1 and" [VARIAS_CORES]"or"")
                .." campos="..packet.locations..(packet.limited and" [PAYLOAD_LIMITADO]"or""))
        end
        table.sort(indices,function(a,b)return a.time>b.time end)
        for i=1,math.min(3,#indices)do
            local packet=indices[i]
            table.insert(lines,"  NUMERO_NAO_MAPEADO delta="..fmt(cue.time-packet.time).."s "..packet.source
                .." "..table.concat(packet.indices,",").." [SEM ASSOCIACAO DE COR CONFIRMADA]")
        end
        previous=cue.time
    end
    if #session.cueEntries==0 then table.insert(lines,"Nenhum aviso de cor foi observado em Core.MessageHolder.Message.")end
    table.insert(lines,"-- REMOTES OBSERVADOS (max 40 nesta lista) --")
    for i=1,math.min(40,#session.remotes)do
        local item=session.remotes[i]
        table.insert(lines,item.name.." recebidos="..item.received.." lidos="..item.parsed
            .." candidatos="..item.candidates.." limite_taxa="..item.sampledOut)
    end
    return lines
end
local finish
local function start()
    if state.session then finish("interrompido")return end
    autoFloor()
    if not state.picked or not state.picked.Parent then state.picked=nil state.parts={}end
    state.picking=false
    local session={start=os.clock(),serverStart=serverTime(),events={},initial={},connections={},lastEvent={},
        omitted=0,throttled=0,errors=0,textCount=0,stateCount=0,cues=0,watched={},texts={},partCount=0,lastPoll=0,
        remotes={},remoteCandidates={},cueEntries={},palette={},received=0,remoteExcluded=0,remoteFunctions=0,
        remoteLimit=0,remoteUnavailable=0,remoteSampledOut=0,payloadLimited=0,remoteCandidateOmitted=0,genericPackets=0,
        bootstrapping=true,active=true,seenParts={},rfCalls=0,rfGeneric=0,rfInstalled=0,rfRestored=0,
        rfChanged=0,rfReplaced=0,rfRestoreErrors=0,rfGetter="NA",partOmitted=0}
    state.session=session session.deadline=session.start+state.duration
    -- Known RGB values from the user's captured map, available even before map replication.
    for _,entry in ipairs({{"marrom",160,132,79},{"rosa",255,152,220},{"branco",202,203,209},
        {"roxo",140,91,159},{"amarelo",253,234,141},{"azul",123,176,255},{"verde",138,171,133}})do
        table.insert(session.palette,{color=entry[1],rgb=Color3.fromRGB(entry[2],entry[3],entry[4])})
    end
    for _,part in ipairs(state.parts)do
        local color=COLOR_WORDS[normalize(part.Name)]
        if color then for _,entry in ipairs(session.palette)do if entry.color==color then entry.rgb=part.Color end end end
    end
    observeRemoteFunction(session)
    local roots={RS,playerGui}
    local mapRoot=Workspace:FindFirstChild("Map")or(state.picked and state.picked.Parent)
    if mapRoot and mapRoot~=Workspace then table.insert(roots,mapRoot)end
    observeRemotes(session,roots)
    local function watchAttributes(object)
        local text=attributes(object)
        if text~=""then table.insert(session.initial,"ATR "..path(object).." "..text)end
        connect(object.AttributeChanged,function(name)
            local value=object:GetAttribute(name)
            if relevant(name)or typeof(value)=="Color3"or typeof(value)=="BrickColor"then
                event("ATR",path(object).." "..name.."="..summary(value))
            end
        end,session.connections)
    end
    local function watchPart(part,index)
        if session.seenParts[part]or not part.Parent then return end
        if session.partCount>=24 then session.partOmitted=session.partOmitted+1 return end
        session.seenParts[part]=true index=session.partCount+1
        session.partCount=session.partCount+1
        table.insert(session.initial,partInfo(part,index))
        watchAttributes(part)
        for _,property in ipairs({"Color","BrickColor","Transparency","LocalTransparencyModifier","CanCollide","CanTouch","CanQuery","CFrame","Size","Parent"})do
            signal(part,property,function()
                event("P"..index,property.."="..summary(read(part,property)),"P"..index..property,property=="CFrame"and .75 or .02)
            end,session.connections)
        end
    end
    for index,part in ipairs(state.parts)do watchPart(part,index)end
    local scope={}
    local ancestor=state.picked and state.picked.Parent
    for _=1,7 do
        if not ancestor then break end
        if not scope[ancestor]then scope[ancestor]=true watchAttributes(ancestor)end
        if ancestor==Workspace then break end
        ancestor=ancestor.Parent
    end
    for _,object in ipairs({game,RS})do if not scope[object]then scope[object]=true watchAttributes(object)end end
    local function watchState(object)
        if session.watched[object]or session.stateCount>=140 then return end
        local valueObject=object:IsA("ValueBase")
        local wantValue=valueObject and(relevant(object.Name)or object:IsA("Color3Value")or object:IsA("BrickColorValue"))
        local wantAttributes=not valueObject and relevant(object.Name)
            and(object:IsA("Folder")or object:IsA("Model")or object:IsA("Configuration"))
        if not wantValue and not wantAttributes then return end
        session.watched[object]=true session.stateCount=session.stateCount+1
        if not scope[object]then scope[object]=true watchAttributes(object)end
        if wantValue then
            table.insert(session.initial,"VALUE "..path(object).."="..summary(read(object,"Value")))
            signal(object,"Value",function()event("VALUE",path(object).."="..summary(read(object,"Value")))end,session.connections)
        end
    end
    for _,object in ipairs(RS:GetDescendants())do watchState(object)end
    -- The selected map's ancestor chain is searched without observing player inventory or chat.
    local map=state.picked and state.picked.Parent
    if map and map~=Workspace then for _,object in ipairs(map:GetDescendants())do watchState(object)end end
    connect(RS.DescendantAdded,watchState,session.connections)
    if map and map~=Workspace then connect(map.DescendantAdded,watchState,session.connections)end
    local attachedMaps={}
    if map then attachedMaps[map]=true end
    local nextFloorScan=-math.huge
    session.refreshFloor=function()
        if os.clock()<nextFloorScan then return end
        nextFloorScan=os.clock()+.5
        if not autoFloor()then return end
        for _,part in ipairs(state.parts)do watchPart(part)end
        local current=state.picked.Parent
        if current and not attachedMaps[current]then
            attachedMaps[current]=true
            local parent=current
            for _=1,7 do
                if not parent then break end
                if not scope[parent]then scope[parent]=true watchAttributes(parent)end
                if parent==Workspace then break end
                parent=parent.Parent
            end
            for _,object in ipairs(current:GetDescendants())do watchState(object)end
            connect(current.DescendantAdded,watchState,session.connections)
            event("MAPA_IDENTIFICADO",path(current).." partes="..session.partCount)
        end
    end
    local function inspectText(object,source)
        local record=session.texts[object]
        if not record then return end
        local detail,cue,shown=textSnapshot(object)
        record.poll=detail~=nil or relevant(object.Name)or normalize(object.Name):find("message",1,true)~=nil
        if detail and detail~=record.last then
            event("GUI",detail.." origem="..source)
            local signature=cue and shown and roundLabel(object)and cue or nil
            if signature and signature~=record.lastCue then
                session.cues=session.cues+1 session.lastCue=cue
                if #session.cueEntries<32 then
                    table.insert(session.cueEntries,{color=cue,time=os.clock(),initial=session.bootstrapping,
                        source=source,pollWindow=source=="sondagem200ms"and .2 or 0})
                else session.cueOmitted=(session.cueOmitted or 0)+1 end
                event("ANUNCIO_CANDIDATO",cue.." label="..path(object))
                print("[CM PLAT DIAG] aviso candidato: "..cue.." | "..fmt(os.clock()-session.start).."s")
            end
            record.lastCue=signature
        elseif not detail then record.lastCue=nil end
        record.last=detail
    end
    local function watchText(object)
        if session.texts[object]or session.textCount>=384 or not gameText(object)then return end
        session.textCount=session.textCount+1 session.texts[object]={}
        for _,property in ipairs({"Text","ContentText","LocalizedText","Visible","TextColor3","TextTransparency"})do
            signal(object,property,function()inspectText(object,"sinal:"..property)end,session.connections)
        end
        inspectText(object,"inicial")
    end
    for _,object in ipairs(playerGui:GetDescendants())do watchText(object)end
    connect(playerGui.DescendantAdded,watchText,session.connections)
    connect(playerGui.DescendantRemoving,function(object)
        local record=session.texts[object]
        if record then
            if record.last then event("GUI_REMOVIDA",path(object))end
            record.last=nil record.lastCue=nil
        end
    end,session.connections)
    session.poll=function()
        if os.clock()-session.lastPoll<.2 then return end
        session.lastPoll=os.clock()
        for object,record in pairs(session.texts)do
            if object.Parent and record.poll then inspectText(object,"sondagem200ms")end
        end
    end
    session.bootstrapping=false
    session.refreshFloor()
    event("INICIO","coleta de leitura local")
    capture.Text="Parar coleta"status.Text="Gravando eventos recebidos. Espere algumas cores."
    print("[CM PLAT DIAG] gravando "..state.duration.."s | partes="..session.partCount)
end
local function report(session,reason)
    local lines={"CM PLATAFORMAS DIAG v3 | PlaceId="..tostring(game.PlaceId).." GameId="..tostring(game.GameId),
        "Inicio_srv="..fmt(session.serverStart).." fim_srv="..fmt(serverTime()).." duracao="..fmt(os.clock()-session.start).."s fim="..reason,
        "Piso_selecionado="..path(state.picked).." partes="..session.partCount.." candidatos_excedentes="..tostring(state.selectionOmitted or 0),
        "Textos_observados="..session.textCount.." objetos_estado="..session.stateCount.." anuncios_candidatos="..session.cues,
        "Eventos="..#session.events.." omitidos="..session.omitted.." atualizacoes_agrupadas="..session.throttled.." erros="..session.errors,
        "Remotes_observados="..#session.remotes.." pacotes_recebidos="..session.received.." sinais_candidatos="..#session.remoteCandidates,
        "RF_status="..tostring(session.rfLastStatus or session.rfStatus).." leitor="..session.rfGetter,
        "RF_invocacoes="..session.rfCalls.." instalacoes="..session.rfInstalled.." restauracoes="..session.rfRestored
            .." callback_ja_alterado="..session.rfChanged.." reconfiguracoes="..session.rfReplaced.." erros_restauracao="..session.rfRestoreErrors,
        "Excluidos="..session.remoteExcluded.." RemoteFunctions_encontradas="..session.remoteFunctions
            .." indisponiveis="..session.remoteUnavailable.." limite_remotes="..session.remoteLimit,
        "Pacotes_fora_limite_taxa="..session.remoteSampledOut.." payloads_limitados="..session.payloadLimited
            .." candidatos_omitidos="..session.remoteCandidateOmitted.." avisos_fora_da_comparacao="..(session.cueOmitted or 0),
        "Leitura do cliente; sinais e sondagens nao revelam o instante da decisao no servidor.",
        "Uma cor em atributo/Value antes do aviso e uma pista, nao prova que seja a proxima cor.",
        "Ausencia de sinal nao prova ausencia de dados: ha limites de escopo, amostragem e objetos.",
        "OnClientEvent e passivo. Events.RemoteFunction.OnClientInvoke recebe wrapper temporario se o original for legivel.",
        "O wrapper muda a identidade do callback e acrescenta trabalho local; encaminha argumentos/retornos/erros ao original.",
        "Nao envia remotes nem faz invocacoes artificiais. Retornos nao sao inspecionados.",
        "RF_invocacoes=0 ou RF indisponivel nao prova ausencia de informacao. Trocas de callback sao verificadas a cada 250ms.",
        "Ao encerrar, restaura somente se o callback ainda for o wrapper do diagnostico; erros ficam nos contadores.",
        "Horarios medem execucao de callbacks no cliente; nao demonstram ordem dos pacotes ou decisao no servidor.",
        "Visibilidade logica da GUI nao mede o instante do primeiro pixel renderizado.",
        "Exclui caminhos de chat/voz/pagamentos/autenticacao. Strings dos pacotes sao omitidas, exceto nomes de cores.",
        "Escopo: ReplicatedStorage, PlayerGui e mapa; RF instrumentada somente em ReplicatedStorage.Events.RemoteFunction.",
        "Max 200 eventos, 30 leituras/s por fonte e 180 candidatos. RGB sem mapa usa a paleta do relatorio anterior.",
        "Nao move personagem nem altera pisos. Sem dados locais antes do aviso, nao ha previsao demonstrada.",
        "Partes proximas sao candidatas por geometria; podem incluir decoracao. RGB pode diferir de textura.",
        "-- ESTADO INICIAL --"}
    local function appendBounded(items,budget)
        local used,omitted=0,0
        for _,line in ipairs(items)do
            if used+#line+1<=budget then table.insert(lines,line)used=used+#line+1 else omitted=omitted+1 end
        end
        if omitted>0 then table.insert(lines,"["..omitted.." registros omitidos por limite desta secao]")end
    end
    appendBounded(comparisonLines(session),9000)
    table.insert(lines,"RF alvo "..session.rfInfo.name.." recebidos="..session.rfInfo.received.." lidos="..session.rfInfo.parsed
        .." candidatos="..session.rfInfo.candidates.." limite_taxa="..session.rfInfo.sampledOut)
    table.insert(lines,"-- ESTADO INICIAL (CONTINUACAO) --")
    appendBounded(session.initial,8000)
    table.insert(lines,"-- LINHA DO TEMPO --")
    appendBounded(session.events,20000)
    if session.lastError then table.insert(lines,"Ultimo_erro="..session.lastError)end
    local output=table.concat(lines,"\n")
    if #output>42000 then output=output:sub(1,41800).."\n[RELATORIO TRUNCADO POR LIMITE DE TAMANHO]"end
    return output
end
finish=function(reason)
    local session=state.session
    if not session then return end
    session.active=false
    if session.rfStop then session.rfStop()end
    state.report=report(session,reason)
    state.session=nil disconnect(session.connections)
    capture.Text="Gravar "..state.duration.." s"
    status.Text="Pronto: "..session.cues.." avisos candidatos. Abra Relatorio."
    print("[CM PLAT DIAG] coleta pronta | eventos="..#session.events.." erros="..session.errors)
end

local function ui(class,properties,parent)
    local object=Instance.new(class)
    for key,value in pairs(properties)do object[key]=value end
    object.Parent=parent return object
end
local function rounded(object,radius)ui("UICorner",{CornerRadius=UDim.new(0,radius or 10)},object)end
gui=ui("ScreenGui",{Name="CM_Platform_Diag",ResetOnSpawn=false,DisplayOrder=910,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling},playerGui)
local panel=ui("Frame",{Size=UDim2.fromOffset(294,234),Position=UDim2.fromOffset(14,90),
    BackgroundColor3=Color3.fromRGB(17,18,22),BorderSizePixel=0,Active=true},gui)
rounded(panel,12)
ui("UIStroke",{Color=Color3.fromRGB(46,48,56),Thickness=1},panel)
local function label(text,x,y,w,h,parent)
    return ui("TextLabel",{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,
        Font=Enum.Font.Gotham,TextSize=12,TextColor3=Color3.fromRGB(207,210,219),TextWrapped=true,
        TextXAlignment=Enum.TextXAlignment.Left},parent or panel)
end
local function button(name,text,x,y,w,parent)
    local object=ui("TextButton",{Name=name,Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,30),
        BorderSizePixel=0,BackgroundColor3=Color3.fromRGB(33,35,42),Font=Enum.Font.Gotham,
        TextSize=12,TextColor3=Color3.fromRGB(235,237,242),AutoButtonColor=true},parent or panel)
    rounded(object,8)return object
end
local title=label("PISOS / DIAG V3 · RF",14,0,200,36)title.Active=true title.Font=Enum.Font.GothamBold
local hide=button("Hide","−",224,4,26)
local close=button("Close","×",256,4,26)
local choose=button("SelectFloor","1. Selecionar piso",14,43,266)
status=label("Pode gravar antes de carregar o mapa. V3 observa Events.RemoteFunction se o Delta permitir.",14,83,266,46)
local lengthLabel=label("Duracao (s)",14,136,135,28)
local lengthBox=ui("TextBox",{Name="Duration",Text="90",Position=UDim2.fromOffset(222,136),Size=UDim2.fromOffset(58,28),
    ClearTextOnFocus=false,BackgroundColor3=Color3.fromRGB(29,31,38),BorderSizePixel=0,Font=Enum.Font.Gotham,
    TextSize=12,TextColor3=Color3.fromRGB(230,233,241)},panel)rounded(lengthBox,7)
capture=button("Capture","Gravar 90 s",14,181,128)
local reportButton=button("Report","Relatorio",152,181,128)
local mini=button("Mini","PISOS / DIAG",14,90,118,gui)mini.Visible=false
refresh=function()choose.Text=state.picking and"Toque em um hexagono..."or"1. Selecionar piso"end
local function showReport()
    if state.session then finish("relatorio solicitado")end
    if not state.report then status.Text="Primeiro grave uma rodada."return end
    if popup then popup:Destroy()end
    local camera=Workspace.CurrentCamera
    local view=camera and camera.ViewportSize or Vector2.new(845,420)
    local w,h=math.min(680,view.X-24),math.min(350,view.Y-40)
    popup=ui("Frame",{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(w,h),
        BackgroundColor3=Color3.fromRGB(17,18,22),BorderSizePixel=0},gui)rounded(popup,10)
    local copy=button("Copy","Copiar",12,8,100,popup)
    local done=button("Done","Fechar",w-112,8,100,popup)
    local scroll=ui("ScrollingFrame",{Position=UDim2.fromOffset(12,48),Size=UDim2.new(1,-24,1,-60),
        CanvasSize=UDim2.new(),AutomaticCanvasSize=Enum.AutomaticSize.Y,ScrollBarThickness=4,
        BackgroundColor3=Color3.fromRGB(24,25,31),BorderSizePixel=0},popup)
    local box=ui("TextBox",{Text=state.report,ClearTextOnFocus=false,MultiLine=true,BackgroundTransparency=1,
        Size=UDim2.new(1,-10,0,0),AutomaticSize=Enum.AutomaticSize.Y,Font=Enum.Font.Code,TextSize=11,
        TextColor3=Color3.fromRGB(218,221,229),TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Top,TextWrapped=true},scroll)
    copy.Activated:Connect(function()
        if type(setclipboard)=="function"then
            local ok=pcall(setclipboard,state.report)
            if ok then copy.Text="Copiado"return end
        end
        box:CaptureFocus()box.CursorPosition=#box.Text+1 box.SelectionStart=1 copy.Text="Texto selecionado"
    end)
    done.Activated:Connect(function()if popup then popup:Destroy()popup=nil end end)
end
connect(choose.Activated,function()
    if state.session then status.Text="Pare a coleta antes de selecionar."return end
    state.picking=not state.picking refresh()
    status.Text=state.picking and"Toque numa plataforma, fora deste painel."or"Selecao cancelada."
end)
connect(UIS.TouchTapInWorld,pickScreen)
connect(UIS.InputBegan,function(input,processed)
    if input.UserInputType==Enum.UserInputType.MouseButton1 then pickScreen(UIS:GetMouseLocation(),processed)end
end)
connect(lengthBox.FocusLost,function()
    if state.session then lengthBox.Text=tostring(state.duration)return end
    local value=tonumber(lengthBox.Text)
    if value and value==value then state.duration=math.floor(math.clamp(value,10,180))end
    lengthBox.Text=tostring(state.duration)capture.Text="Gravar "..state.duration.." s"
end)
connect(capture.Activated,start)
connect(reportButton.Activated,showReport)
connect(hide.Activated,function()panel.Visible=false mini.Position=panel.Position mini.Visible=true end)
connect(mini.Activated,function()panel.Visible=true mini.Visible=false end)
local dragging
connect(title.InputBegan,function(input)
    if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
        dragging={input=input,start=input.Position,position=panel.Position}
    end
end)
connect(UIS.InputChanged,function(input)
    if not dragging or input~=dragging.input and input.UserInputType~=Enum.UserInputType.MouseMovement then return end
    local shift=input.Position-dragging.start
    local camera=Workspace.CurrentCamera local view=camera and camera.ViewportSize or Vector2.new(845,420)
    panel.Position=UDim2.fromOffset(math.clamp(dragging.position.X.Offset+shift.X,0,math.max(0,view.X-294)),
        math.clamp(dragging.position.Y.Offset+shift.Y,0,math.max(0,view.Y-36)))
end)
connect(UIS.InputEnded,function(input)if dragging and dragging.input==input then dragging=nil end end)
connect(RunService.Heartbeat,function()
    local session=state.session
    if not session then return end
    if os.clock()>=session.deadline then finish("tempo encerrado")return end
    if session.rfPoll then session.rfPoll()end
    if session.refreshFloor then session.refreshFloor()end
    if session.poll then session.poll()end
    status.Text="Gravando "..math.ceil(session.deadline-os.clock()).."s | RF="..session.rfCalls.." | avisos="..session.cues
        .."\n"..tostring(session.rfStatus)
end)
state.close=function()
    if not state.alive then return end
    if state.session then finish("fechado")end
    state.alive=false disconnect(state.connections)gui:Destroy()
    if env[KEY]==state then env[KEY]=nil end
end
connect(close.Activated,state.close)
connect(gui.Destroying,state.close)
autoFloor()refresh()
print("[CM PLAT DIAG v3] carregado | RF + eventos | pode iniciar antes do mapa")
