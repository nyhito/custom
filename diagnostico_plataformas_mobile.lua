-- CM PLATAFORMAS DIAG v1: leitura local, sem mover personagem ou alterar plataformas.
-- Selecione um piso, grave a rodada e copie o relatorio. Nao preve dados do servidor.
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
local KEY="__CM_PLATFORM_DIAG_V1"
local previous=env[KEY]
if type(previous)=="table"and type(previous.close)=="function"then pcall(previous.close)end
local state={alive=true,picking=false,parts={},connections={},duration=30,report=nil,errors=0}
env[KEY]=state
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
    local current=object
    while current and current~=playerGui do
        if current:IsA("GuiObject")and not current.Visible then return false end
        if current:IsA("ScreenGui")and not current.Enabled then return false end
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
local finish
local function start()
    if state.session then finish("interrompido")return end
    if not state.picked or not state.picked.Parent then status.Text="Selecione um piso primeiro."return end
    state.picking=false
    local session={start=os.clock(),serverStart=serverTime(),events={},initial={},connections={},lastEvent={},
        omitted=0,throttled=0,errors=0,textCount=0,stateCount=0,cues=0,watched={},texts={},partCount=0,lastPoll=0}
    state.session=session session.deadline=session.start+state.duration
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
        if not part.Parent then return end
        session.partCount=session.partCount+1
        table.insert(session.initial,partInfo(part,index))
        watchAttributes(part)
        for _,property in ipairs({"Color","BrickColor","Transparency","LocalTransparencyModifier","CanCollide","CanTouch","CanQuery","CFrame","Size","Parent"})do
            signal(part,property,function()
                event("P"..index,property.."="..summary(read(part,property)),"P"..index..property,property=="CFrame"and .3 or .02)
            end,session.connections)
        end
    end
    for index,part in ipairs(state.parts)do watchPart(part,index)end
    local scope={}
    local ancestor=state.picked.Parent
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
    local map=state.picked.Parent
    if map and map~=Workspace then for _,object in ipairs(map:GetDescendants())do watchState(object)end end
    connect(RS.DescendantAdded,watchState,session.connections)
    if map and map~=Workspace then connect(map.DescendantAdded,watchState,session.connections)end
    local function inspectText(object,source)
        local record=session.texts[object]
        if not record then return end
        local detail,cue,shown=textSnapshot(object)
        record.poll=detail~=nil or relevant(object.Name)or normalize(object.Name):find("message",1,true)~=nil
        if detail and detail~=record.last then
            event("GUI",detail.." origem="..source)
            local signature=cue and shown and cue or nil
            if signature and signature~=record.lastCue then
                session.cues=session.cues+1 session.lastCue=cue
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
        for _,property in ipairs({"Text","ContentText","LocalizedText","Visible","TextColor3"})do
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
    event("INICIO","coleta de leitura local")
    capture.Text="Parar coleta"status.Text="Gravando. Espere anunciar a cor e sumirem os pisos."
    print("[CM PLAT DIAG] gravando "..state.duration.."s | partes="..session.partCount)
end
local function report(session,reason)
    local lines={"CM PLATAFORMAS DIAG v1 | PlaceId="..tostring(game.PlaceId).." GameId="..tostring(game.GameId),
        "Inicio_srv="..fmt(session.serverStart).." fim_srv="..fmt(serverTime()).." duracao="..fmt(os.clock()-session.start).."s fim="..reason,
        "Piso_selecionado="..path(state.picked).." partes="..session.partCount.." candidatos_excedentes="..tostring(state.selectionOmitted or 0),
        "Textos_observados="..session.textCount.." objetos_estado="..session.stateCount.." anuncios_candidatos="..session.cues,
        "Eventos="..#session.events.." omitidos="..session.omitted.." atualizacoes_agrupadas="..session.throttled.." erros="..session.errors,
        "Leitura do cliente; sinais e sondagens nao revelam o instante da decisao no servidor.",
        "Uma cor em atributo/Value antes do aviso e uma pista, nao prova que seja a proxima cor.",
        "Ausencia de sinal nao prova ausencia de dados: ha limites de escopo, amostragem e objetos.",
        "Nao observa remotes, scripts, chat ou codigo do servidor. Nao move personagem nem altera pisos.",
        "Partes proximas sao candidatas por geometria; podem incluir decoracao. RGB pode diferir de textura.",
        "-- ESTADO INICIAL --"}
    local function appendBounded(items,budget)
        local used,omitted=0,0
        for _,line in ipairs(items)do
            if used+#line+1<=budget then table.insert(lines,line)used=used+#line+1 else omitted=omitted+1 end
        end
        if omitted>0 then table.insert(lines,"["..omitted.." registros omitidos por limite desta secao]")end
    end
    appendBounded(session.initial,12000)
    table.insert(lines,"-- LINHA DO TEMPO --")
    appendBounded(session.events,26000)
    if session.lastError then table.insert(lines,"Ultimo_erro="..session.lastError)end
    local output=table.concat(lines,"\n")
    if #output>42000 then output=output:sub(1,41800).."\n[RELATORIO TRUNCADO POR LIMITE DE TAMANHO]"end
    return output
end
finish=function(reason)
    local session=state.session
    if not session then return end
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
local title=label("PLATAFORMAS / DIAG",14,0,200,36)title.Active=true title.Font=Enum.Font.GothamBold
local hide=button("Hide","−",224,4,26)
local close=button("Close","×",256,4,26)
local choose=button("SelectFloor","1. Selecionar piso",14,43,266)
status=label("Toque em Selecionar piso e depois em um dos hexagonos.",14,83,266,46)
local lengthLabel=label("Duracao (s)",14,136,135,28)
local lengthBox=ui("TextBox",{Name="Duration",Text="30",Position=UDim2.fromOffset(222,136),Size=UDim2.fromOffset(58,28),
    ClearTextOnFocus=false,BackgroundColor3=Color3.fromRGB(29,31,38),BorderSizePixel=0,Font=Enum.Font.Gotham,
    TextSize=12,TextColor3=Color3.fromRGB(230,233,241)},panel)rounded(lengthBox,7)
capture=button("Capture","Gravar 30 s",14,181,128)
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
    if value and value==value then state.duration=math.floor(math.clamp(value,10,60))end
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
    if session.poll then session.poll()end
    status.Text="Gravando: "..math.ceil(session.deadline-os.clock()).."s | partes="..session.partCount
        .." | avisos="..session.cues..(session.lastCue and" ("..session.lastCue..")"or"")
end)
state.close=function()
    if not state.alive then return end
    if state.session then finish("fechado")end
    state.alive=false disconnect(state.connections)gui:Destroy()
    if env[KEY]==state then env[KEY]=nil end
end
connect(close.Activated,state.close)
connect(gui.Destroying,state.close)
print("[CM PLAT DIAG] carregado | selecione um piso, grave e copie o relatorio")
