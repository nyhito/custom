-- CM PISOS v1. Usa o aviso observado em PlayerGui.Core.MessageHolder.Message.
-- Destaca a plataforma de Workspace.Map.Platforms pelo nome; nao preve a proxima cor.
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
local KEY="__CM_COLOR_PLATFORMS_V1"
local previous=env[KEY]
if type(previous)=="table"and type(previous.close)=="function"then pcall(previous.close)end
local state={alive=true,enabled=true,connections={},messageConnections={},labels={},serial=0,
    accepted=0,platforms=nil,holder=nil,cue=nil,target=nil,errors=0,lastPoll=-math.huge,status="Aguardando cor"}
env[KEY]=state
local COLORS={Brown="MARROM",Pink="ROSA",White="BRANCO",Purple="ROXO",Yellow="AMARELO",Blue="AZUL",Green="VERDE"}
local WORDS={brown="Brown",marrom="Brown",pink="Pink",rosa="Pink",white="White",branco="White",branca="White",
    purple="Purple",roxo="Purple",roxa="Purple",violeta="Purple",lilas="Purple",
    yellow="Yellow",amarelo="Yellow",amarela="Yellow",blue="Blue",azul="Blue",green="Green",verde="Green"}
local refresh=function()end
local resolve,bindTarget
local function log(text)
    if type(print)=="function"then pcall(print,"[CM PISOS] "..text)end
end
local function normalize(text)
    local n=tostring(text or""):lower():gsub("<[^>]->","")
    for from,to in pairs({["á"]="a",["ã"]="a",["â"]="a",["é"]="e",["ê"]="e",["í"]="i",["ó"]="o",["ô"]="o",["ú"]="u"})do n=n:gsub(from,to)end
    return(n:gsub("[^%a]"," "):gsub("%s+"," "):match("^%s*(.-)%s*$"))
end
local function read(object,key)
    local ok,value=pcall(function()return object[key]end)
    return ok and value or nil
end
local function disconnect(list)
    for _,connection in ipairs(list)do connection:Disconnect()end
    for i=#list,1,-1 do list[i]=nil end
end
local function connect(signal,callback,bucket)
    local connection=signal:Connect(function(...)
        if not state.alive then return end
        local ok,problem=pcall(callback,...)
        if not ok then state.errors=state.errors+1 log("Erro local: "..tostring(problem):sub(1,160))end
    end)
    table.insert(bucket or state.connections,connection)return connection
end
local function property(object,name,callback,bucket)
    local ok,signal=pcall(function()return object:GetPropertyChangedSignal(name)end)
    if ok then connect(signal,callback,bucket)end
end
local function ui(class,properties,parent)
    local object=Instance.new(class)
    for key,value in pairs(properties)do object[key]=value end
    object.Parent=parent return object
end
local visuals=ui("Folder",{Name="CM_PlatformVisuals"},Workspace)
local highlight=ui("Highlight",{Name="CorrectPlatform",Enabled=false,FillColor=Color3.fromRGB(35,245,160),
    FillTransparency=.42,OutlineColor=Color3.fromRGB(255,255,255),OutlineTransparency=0,
    DepthMode=Enum.HighlightDepthMode.AlwaysOnTop},visuals)
local marker=ui("BillboardGui",{Name="CM_PlatformMarker",Enabled=false,AlwaysOnTop=true,
    Size=UDim2.fromOffset(174,36),MaxDistance=5000,LightInfluence=0},playerGui)
local markerText=ui("TextLabel",{Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.fromRGB(10,21,19),
    BackgroundTransparency=.12,TextColor3=Color3.fromRGB(100,255,195),Text="",TextSize=15,Font=Enum.Font.GothamBold,
    BorderSizePixel=0},marker)
ui("UICorner",{CornerRadius=UDim.new(0,9)},markerText)
ui("UIStroke",{Color=Color3.fromRGB(60,240,170),Thickness=1},markerText)
local function clear(reason)
    state.cue=nil state.target=nil state.status=reason or"Aguardando cor"
    highlight.Enabled=false highlight.Adornee=nil marker.Enabled=false marker.Adornee=nil refresh()
end
local function show()
    local target=state.target
    local enabled=state.enabled and target~=nil and target.Parent~=nil
    highlight.Enabled=enabled marker.Enabled=enabled
    highlight.Adornee=target marker.Adornee=target
    if target then
        marker.StudsOffsetWorldSpace=Vector3.new(0,target.Size.Y/2+1,0)
        markerText.Text="AQUI · "..COLORS[state.cue.color]
    end
    refresh()
end
bindTarget=function()
    local cue=state.cue local floor=state.platforms
    if not cue or not floor then return end
    local part=floor:FindFirstChild(cue.color)
    if not part or not part:IsA("BasePart")then state.target=nil show()return end
    state.target=part cue.floor=floor
    if not cue.baseline then
        cue.baseline={}
        for name in pairs(COLORS)do
            local other=floor:FindFirstChild(name)
            if other and other:IsA("BasePart")then cue.baseline[name]=other.Position.Y end
        end
    end
    state.status=COLORS[cue.color]
    show()
end
local function floorNow()
    local map=Workspace:FindFirstChild("Map")
    local floor=map and map:FindFirstChild("Platforms")
    if not floor then return nil end
    local matches=0
    for name in pairs(COLORS)do
        local part=floor:FindFirstChild(name)
        if part and part:IsA("BasePart")then matches=matches+1 end
    end
    return matches>=3 and floor or nil
end
local function visible(label)
    if(read(label,"TextTransparency")or 0)>=.98 then return false end
    local node=label
    while node and node~=playerGui do
        if node:IsA("GuiObject")and not node.Visible then return false end
        if node:IsA("ScreenGui")and not node.Enabled then return false end
        node=node.Parent
    end
    return node==playerGui
end
local function cueText(label)
    local raw=read(label,"Text")or""
    if normalize(raw)==""then return nil,""end
    local color=WORDS[normalize(raw)]or WORDS[normalize(read(label,"ContentText"))]
        or WORDS[normalize(read(label,"LocalizedText"))]
    return color,normalize(raw)
end
local function inspect(label)
    local record=state.labels[label]
    if not record then return end
    local color,text=cueText(label)
    local key=color or text
    if key~=record.key then
        state.serial=state.serial+1 record.serial=state.serial record.key=key record.sent=false
    end
    if not visible(label)or record.sent or record.serial<state.accepted then return end
    if text==""then return end -- The announcement may vanish before the floors start moving.
    record.sent=true state.accepted=record.serial
    if not color then clear("Aguardando cor")return end
    state.cue={color=color,received=os.clock(),expires=os.clock()+12,floor=state.platforms,fallen=false}
    state.target=nil state.status=COLORS[color].." · procurando piso"
    highlight.Enabled=false marker.Enabled=false
    bindTarget()
    log("Cor anunciada: "..COLORS[color].." | plataforma: "..color)
    refresh()
end
local function watchLabel(label)
    if label.Name~="Message"or state.labels[label]or not(label:IsA("TextLabel")or label:IsA("TextButton")or label:IsA("TextBox"))then return end
    local count=0 for _ in pairs(state.labels)do count=count+1 end
    if count>=32 then return end
    state.serial=state.serial+1
    local record={serial=state.serial,connections={},sent=false}
    state.labels[label]=record
    for _,name in ipairs({"Text","ContentText","LocalizedText","Visible","TextTransparency"})do
        property(label,name,function()inspect(label)end,record.connections)
    end
    inspect(label)
end
local function unwatchLabel(label)
    local record=state.labels[label]
    if record then disconnect(record.connections)state.labels[label]=nil end
end
local function holderNow()
    local core=playerGui:FindFirstChild("Core")
    return core and core:FindFirstChild("MessageHolder")or nil
end
resolve=function()
    local floor=floorNow()
    if floor~=state.platforms then
        local old=state.platforms
        state.platforms=floor
        if old then clear("Aguardando cor")end
        if floor and state.cue and not state.cue.floor then bindTarget()end
    end
    local holder=holderNow()
    if holder~=state.holder then
        disconnect(state.messageConnections)
        local labels={}for label in pairs(state.labels)do table.insert(labels,label)end
        for _,label in ipairs(labels)do unwatchLabel(label)end
        if state.holder then clear("Aguardando cor")end
        state.holder=holder
        if holder then
            connect(holder.DescendantAdded,watchLabel,state.messageConnections)
            connect(holder.DescendantRemoving,unwatchLabel,state.messageConnections)
            for _,label in ipairs(holder:GetDescendants())do watchLabel(label)end
        end
    end
end
local gui=ui("ScreenGui",{Name="CM_ColorPlatforms",ResetOnSpawn=false,DisplayOrder=905,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling},playerGui)
local panel=ui("Frame",{Size=UDim2.fromOffset(244,120),Position=UDim2.fromOffset(14,82),
    BackgroundColor3=Color3.fromRGB(17,19,23),BorderSizePixel=0,Active=true},gui)
ui("UICorner",{CornerRadius=UDim.new(0,11)},panel)
ui("UIStroke",{Color=Color3.fromRGB(46,50,57),Thickness=1},panel)
local function button(name,text,x,y,w,parent)
    local b=ui("TextButton",{Name=name,Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,28),
        BackgroundColor3=Color3.fromRGB(33,37,43),BorderSizePixel=0,TextColor3=Color3.fromRGB(230,237,239),
        Font=Enum.Font.Gotham,TextSize=12,AutoButtonColor=true},parent or panel)
    ui("UICorner",{CornerRadius=UDim.new(0,7)},b)return b
end
local title=ui("TextLabel",{Text="PISOS",Size=UDim2.fromOffset(152,34),Position=UDim2.fromOffset(12,0),
    BackgroundTransparency=1,TextColor3=Color3.fromRGB(218,225,234),Font=Enum.Font.GothamBold,
    TextSize=12,TextXAlignment=Enum.TextXAlignment.Left,Active=true},panel)
local hide=button("Hide","−",176,3,26)
local close=button("Close","×",207,3,26)
local toggle=button("Toggle","Destaque ligado",12,39,220)
local status=ui("TextLabel",{Text="Aguardando cor",Size=UDim2.fromOffset(220,30),Position=UDim2.fromOffset(12,77),
    BackgroundTransparency=1,TextColor3=Color3.fromRGB(138,235,194),Font=Enum.Font.Gotham,
    TextSize=13,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left},panel)
local mini=button("Mini","PISOS",14,82,122,gui)mini.Visible=false
refresh=function()
    toggle.Text=state.enabled and"Destaque ligado"or"Destaque desligado"
    local message=state.enabled and state.status or"Desligado"
    status.Text=message mini.Text=state.enabled and(state.cue and COLORS[state.cue.color]or"PISOS · WAIT")or"PISOS · OFF"
end
connect(toggle.Activated,function()state.enabled=not state.enabled show()end)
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
    panel.Position=UDim2.fromOffset(math.clamp(dragging.position.X.Offset+shift.X,0,math.max(0,view.X-244)),
        math.clamp(dragging.position.Y.Offset+shift.Y,0,math.max(0,view.Y-34)))
end)
connect(UIS.InputEnded,function(input)if dragging and dragging.input==input then dragging=nil end end)
local function relevantObject(object)
    return object.Name=="Map"or object.Name=="Platforms"or COLORS[object.Name]~=nil
end
connect(Workspace.DescendantAdded,function(object)
    if relevantObject(object)then resolve()if state.cue and not state.target then bindTarget()end end
end)
connect(Workspace.DescendantRemoving,function(object)
    if object==state.platforms or state.platforms and state.platforms:IsDescendantOf(object)then
        state.platforms=nil clear("Aguardando cor")
    elseif object==state.target then
        state.target=nil highlight.Enabled=false marker.Enabled=false
    end
end)
connect(playerGui.DescendantAdded,function(object)
    if object.Name=="Core"or object.Name=="MessageHolder"then resolve()end
end)
connect(RunService.Heartbeat,function()
    if os.clock()-state.lastPoll<.1 then return end
    state.lastPoll=os.clock()resolve()
    for label in pairs(state.labels)do if label.Parent then inspect(label)end end
    local cue=state.cue
    if not cue then return end
    if os.clock()>=cue.expires then clear("Aguardando proxima cor")return end
    if not state.target or state.target.Parent~=state.platforms then bindTarget()end
    if cue.baseline and state.platforms then
        local checked,returned=0,true
        for name,height in pairs(cue.baseline)do
            if name~=cue.color then
                local part=state.platforms:FindFirstChild(name)
                if part and part:IsA("BasePart")then
                    checked=checked+1
                    local difference=part.Position.Y-height
                    if difference<-.75 then cue.fallen=true end
                    if difference<-.25 then returned=false end
                else returned=false end
            end
        end
        if cue.fallen and checked>=3 and returned then clear("Aguardando proxima cor")end
    end
end)
state.close=function()
    if not state.alive then return end
    state.alive=false disconnect(state.connections)disconnect(state.messageConnections)
    for _,record in pairs(state.labels)do disconnect(record.connections)end
    state.labels={}state.cue=nil state.target=nil
    visuals:Destroy()marker:Destroy()gui:Destroy()
    if env[KEY]==state then env[KEY]=nil end
end
connect(close.Activated,state.close)
connect(gui.Destroying,state.close)
resolve()refresh()
log("Carregado | aguarda anuncio da cor | destaque por nome da plataforma")
