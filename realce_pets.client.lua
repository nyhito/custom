-- V2 | PETS INFERNAIS | BUILD V2-20261216-B
-- Pets Infernais v2 | diagnóstico local + caixa para espécimes já presentes no mapa.
-- Lê ProximityPrompt, BillboardGui, atributos e Values. Não lê scripts ou remotes.
-- Reexecute para reiniciar. Passe ("off") para remover tudo.
local VERSION = "V2"
local BUILD = "V2-20261216-B"
print("[Pets Infernais] " .. VERSION .. " | " .. BUILD .. " | INICIANDO")
local request = ...
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Prompts = game:GetService("ProximityPromptService")
local UIS = game:GetService("UserInputService")
local me = Players.LocalPlayer
local playerGui = me:WaitForChild("PlayerGui")
local ID = "PetsInfernaisV2"
local old = playerGui:FindFirstChild(ID)
if old then
    local unload = old:FindFirstChild("Unload")
    if unload and unload:IsA("BindableEvent") then unload:Fire() else old:Destroy() end
end
if request == "off" then return end
local PETS = {
    beuzebu = {name="Beuzebu",color=Color3.fromRGB(255,88,108)},
    abdo = {name="Abdo",color=Color3.fromRGB(72,190,255)},
    akz = {name="AKZ",color=Color3.fromRGB(194,129,255)},
}
local ALIASES = {beuzebu="beuzebu",belzebu="beuzebu",beelzebu="beuzebu",abdo="abdo",akz="akz"}
local RARITIES = {infernal=true,inferno=true,cosmic=true,cosmico=true,common=true,rare=true,
    epic=true,legendary=true,mythic=true,secret=true,divine=true,celestial=true}
local LIMIT = 72
local alive, enabled, recording = true, true, false
local roots, records, markers, links = {}, {}, {}, {}
local now, elapsed, cursor, shownCount = 0, 0, 1, 0
local lines, omitted, errors, expires = {}, 0, 0, 0
local status, popup, reportBox

local function ui(class, props, parent)
    local obj = Instance.new(class)
    for key,value in pairs(props) do obj[key] = value end
    obj.Parent = parent
    return obj
end
local gui = ui("ScreenGui",{Name=ID,ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=50},playerGui)
pcall(function() gui.ScreenInsets=Enum.ScreenInsets.None end)
local badge = ui("TextLabel",{
    Name="VersaoV2",AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,72),
    Size=UDim2.new(0.9,0,0,36),BorderSizePixel=0,
    BackgroundColor3=Color3.fromRGB(18,21,30),BackgroundTransparency=0.1,
    Text="PETS INFERNAIS "..VERSION.." | "..BUILD,TextSize=14,
    Font=Enum.Font.GothamBold,TextColor3=Color3.fromRGB(158,238,193),
    Active=false,
},gui)
task.delay(6,function()if badge.Parent then badge:Destroy()end end)
local unload = ui("BindableEvent",{Name="Unload"},gui)
local overlay = ui("Frame",{Name="CaixasPet",Size=UDim2.fromScale(1,1),BackgroundTransparency=1},gui)
local function connect(signal,fn) links[#links+1]=signal:Connect(fn) end
local function safe(fn,...)
    local ok,a,b = pcall(fn,...)
    if not ok then errors=errors+1 end
    return ok,a,b
end
local function normalize(text)
    return tostring(text):gsub("<.->",""):gsub("Ú","u"):gsub("ú","u"):gsub("Í","i")
        :gsub("í","i"):gsub("Ô","o"):gsub("ô","o"):lower():gsub("[^a-z0-9]+"," ")
end
local function names(text)
    local found={}
    for word in normalize(text):gmatch("%S+") do if ALIASES[word] then found[ALIASES[word]]=true end end
    return found
end
local function one(set)
    local k
    for name in pairs(set) do if k then return nil,true end k=name end
    return k,false
end
local function rarities(text)
    local found={}
    for word in normalize(text):gmatch("%S+") do
        if RARITIES[word] then found[(word=="inferno" and "infernal") or word]=true end
    end
    return found
end
local function path(obj)
    local ok,s=pcall(function()return obj:GetFullName()end)
    return ok and s:sub(1,240) or "removido"
end
local function clean(value)
    return tostring(value):gsub("[%c]"," "):sub(1,180)
end
local function log(text)
    if not recording then return end
    if #lines>=260 then omitted=omitted+1 return end
    lines[#lines+1]=string.format("+%.2f %s",now,clean(text))
end
local containers={map=true,mapa=true,world=true,pets=true,animals=true,arena=true,characters=true,
    spawnedpets=true,livepets=true,npcs=true,eggs=true,workspace=true}
local function isEgg(obj)
    if obj:GetAttribute("IsEgg")==true or obj:GetAttribute("Hatching")==true
        or obj:GetAttribute("Hatched")==false or obj:GetAttribute("IsHatched")==false then return true end
    local s=normalize(obj.Name):gsub(" ","")
    return s=="egg" or s=="ovo" or s:match("^egg%d*$") or s:match("^ovo%d*$")
        or s=="eggmodel" or s=="petegg"
end
local function bounding(root)
    if root:IsA("BasePart") then return root.CFrame,root.Size end
    return root:GetBoundingBox()
end
local function compact(root)
    local ok,cf,size=pcall(bounding,root)
    if not ok then return end
    if size.X<=0 or size.Y<=0 or size.Z<=0 or math.max(size.X,size.Y,size.Z)>48 then return end
    return cf,size
end
local function rootOf(obj)
    local node=obj
    if obj:IsA("TextLabel") or obj:IsA("TextButton") then
        local board=obj:FindFirstAncestorWhichIsA("BillboardGui")
        if not board then return end
        node=board.Adornee or board.Parent
    end
    if not node or not node:IsDescendantOf(workspace) then return end
    local chosen,base
    while node and node~=workspace do
        if node:IsA("Tool") or node:IsA("Accessory") or node:IsA("Camera") then return end
        if node:IsA("Model") and Players:GetPlayerFromCharacter(node) then return end
        if node:IsA("BasePart") and not base then base=node end
        if node:IsA("Model") and not chosen and not containers[normalize(node.Name)] then chosen=node end
        node=node.Parent
    end
    return chosen or base
end
local function allowedField(name)
    local key=normalize(name):gsub(" ","")
    return key:find("pet",1,true) or key:find("name",1,true) or key:find("rar",1,true)
        or key:find("mutation",1,true) or key:find("variant",1,true) or key:find("tier",1,true)
        or key:find("species",1,true) or key:find("hatch",1,true) or key:find("isegg",1,true)
        or key=="type" or key=="nome" or key=="form"
end
local function read(root)
    local n,r,sources,prompts,visible = {},{},{},0,false
    local nodes=root:GetDescendants()
    table.insert(nodes,1,root)
    local function evidence(value,source,kind)
        if type(value)~="string" or #value>220 then return end
        local nn,rr=names(value),rarities(value)
        for k in pairs(nn)do n[k]=true end
        for k in pairs(rr)do r[k]=true end
        if #sources<38 then sources[#sources+1]=kind.." "..path(source).." = "..clean(value) end
    end
    local egg=false
    for i,obj in ipairs(nodes)do
        if i>320 then break end
        if obj==root or (obj:IsA("Model") and not containers[normalize(obj.Name)]) then
            evidence(obj.Name,obj,"NOME")
            if isEgg(obj) then egg=true end
        end
        if obj:IsA("BasePart") and obj.Transparency<1 and obj.LocalTransparencyModifier<1 then visible=true end
        if obj:IsA("ProximityPrompt") then
            prompts=prompts+1
            evidence(obj.ObjectText,obj,"OBJETO")
            if #sources<38 then sources[#sources+1]="ACAO "..clean(obj.ActionText).." segurar="..tostring(obj.HoldDuration)
                .." alcance="..tostring(obj.MaxActivationDistance).." ativo="..tostring(obj.Enabled) end
        elseif obj:IsA("TextLabel") or obj:IsA("TextButton") then
            local board=obj:FindFirstAncestorWhichIsA("BillboardGui")
            if board and board.Enabled then evidence(obj.Text,obj,"ETIQUETA") end
        elseif obj:IsA("StringValue") and allowedField(obj.Name) then evidence(obj.Value,obj,"VALOR") end
        if obj==root or obj:IsA("Model") or obj:IsA("BasePart") then
            for key,value in pairs(obj:GetAttributes()) do
                if allowedField(key) then evidence(value,obj,"ATR "..key) end
            end
        end
    end
    -- Uma etiqueta em PlayerGui pode apontar para a peça via Adornee.
    local record=records[root]
    if record then
        for label in pairs(record.labels)do
            if not label.Parent then record.labels[label]=nil
            else
                local board=label:FindFirstAncestorWhichIsA("BillboardGui")
                if board and board.Enabled and rootOf(label)==root then evidence(label.Text,label,"ETIQUETA_EXTERNA") end
            end
        end
    end
    local key,ambiguous=one(n)
    local rarity,rarityAmbiguous=one(r)
    local cf,size=compact(root)
    return {key=key,rarity=rarity,ambiguous=ambiguous or rarityAmbiguous,egg=egg,visible=visible,
        confirmed=key and rarity=="infernal" and not ambiguous and not rarityAmbiguous and not egg and visible
            and cf~=nil and rootOf(root)==root,
        sources=sources,prompts=prompts,cf=cf,size=size,truncated=#nodes>320}
end
local function add(obj,reason)
    if not alive or obj:IsDescendantOf(gui) then return end
    local root=rootOf(obj)
    if not root then return end
    local record=records[root]
    if not record then
        if #roots>=LIMIT then
            -- Abre espaço para uma interação nova sem descartar um alvo confirmado.
            for i,candidate in ipairs(roots)do
                local data=records[candidate].data
                if not records[candidate].pinned and (not data or not data.key) then
                    if markers[candidate]then markers[candidate]:Destroy()markers[candidate]=nil end
                    records[candidate]=nil table.remove(roots,i)
                    break
                end
            end
            if #roots>=LIMIT then log("LIMITE_CANDIDATOS 72") return end
        end
        record={labels={},signature="",last=-10,pinned=next(names(root.Name))~=nil}
        records[root]=record
        roots[#roots+1]=root
    end
    if obj:IsA("TextLabel") or obj:IsA("TextButton") then record.labels[obj]=true end
    record.last=-10
    if obj:IsA("ProximityPrompt") and next(names(obj.ObjectText)) then record.pinned=true end
    if reason then log(reason.." "..path(obj)) end
end
local function discover(obj)
    if not obj.Parent or obj:IsDescendantOf(gui) then return end
    if obj:IsA("ProximityPrompt") then add(obj)
    elseif obj:IsA("TextLabel") or obj:IsA("TextButton") then
        if obj:FindFirstAncestorWhichIsA("BillboardGui") then add(obj) end
    elseif obj:IsA("Model") and next(names(obj.Name)) then add(obj) end
end
local function clear(root)
    local marker=markers[root]
    if marker then marker:Destroy() markers[root]=nil end
end
local function makeBox(root,data)
    if markers[root] then return end
    local pet=PETS[data.key]
    local box=ui("Frame",{Name="Caixa_"..pet.name,BackgroundTransparency=1,BorderSizePixel=0,Visible=false},overlay)
    ui("UIStroke",{Color=pet.color,Thickness=2,Transparency=0},box)
    ui("TextLabel",{Name="Nome",BackgroundTransparency=0.15,BackgroundColor3=Color3.fromRGB(12,15,23),
        BorderSizePixel=0,Position=UDim2.new(0.5,0,0,-24),AnchorPoint=Vector2.new(0.5,0),
        Size=UDim2.fromOffset(160,22),Text=pet.name.." · Infernal",TextColor3=pet.color,
        Font=Enum.Font.GothamBold,TextSize=13},box)
    markers[root]=box
end
local function inspect(root,force)
    local record=records[root]
    if not record or not root:IsDescendantOf(workspace) then clear(root) return end
    local ok,data=safe(read,root)
    if not ok then return end
    record.data,record.last=data,now
    local signature=tostring(data.key).."/"..tostring(data.rarity).."/"..tostring(data.confirmed).."/"..tostring(data.ambiguous)
    if force or record.signature~=signature then
        record.signature=signature
        log("ALVO "..path(root).." nome="..tostring(data.key).." raridade="..tostring(data.rarity)
            .." confirmado="..tostring(data.confirmed).." ambiguo="..tostring(data.ambiguous))
        for _,line in ipairs(data.sources)do log(line)end
        if data.truncated then log("AMOSTRA_LIMITADA 320 objetos")end
    end
    if enabled and data.confirmed then
        if record.boxKey~=data.key then clear(root) record.boxKey=data.key end
        makeBox(root,data)
    else clear(root)end
end
local function report()
    recording=false
    local result={"PETS INFERNAIS DIAG "..VERSION.." | BUILD="..BUILD.." | PlaceId="..game.PlaceId,"Alvos="..#roots.." limite_alvos="..LIMIT.." erros="..errors.." omitidos="..omitted,
        "Nomes aceitos Beuzebu/Belzebu, Abdo, AKZ. Apenas Infernal/Inferno confirmado.",
        "Leitura local de interacoes, etiquetas e atributos. Ausencia de dado nao confirma ausencia do pet.",
        "Nao usa a animacao de abertura da tela. Nao observa remotes nem scripts. Nao interage automaticamente.",
        "Uma caixa exige nome e raridade no mesmo modelo. Agrupamento ainda precisa de validacao no jogo.","-- LEITURAS --"}
    for _,line in ipairs(lines)do result[#result+1]=line end
    return table.concat(result,"\n")
end
local panel=ui("Frame",{Name="Painel",AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-104),
    Size=UDim2.fromOffset(312,138),BackgroundColor3=Color3.fromRGB(18,21,30),BorderSizePixel=0},gui)
ui("UICorner",{CornerRadius=UDim.new(0,12)},panel)
local title=ui("TextLabel",{Text="Pets Infernais · "..VERSION,Position=UDim2.fromOffset(12,6),Size=UDim2.fromOffset(240,28),
    BackgroundTransparency=1,TextColor3=Color3.fromRGB(240,244,255),Font=Enum.Font.GothamBold,TextSize=16,
    TextXAlignment=Enum.TextXAlignment.Left,Active=true},panel)
local function button(text,x,y,width,parent)
    local obj=ui("TextButton",{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(width,32),
        BackgroundColor3=Color3.fromRGB(43,51,71),BorderSizePixel=0,Font=Enum.Font.GothamMedium,
        TextSize=13,TextColor3=Color3.fromRGB(242,246,255)},parent or panel)
    ui("UICorner",{CornerRadius=UDim.new(0,7)},obj)
    return obj
end
local closeButton=button("×",270,6,30)
local espButton=button("ESP ON",12,43,88)
local capture=button("Gravar 45 s",108,43,92)
local reportButton=button("Relatório",208,43,92)
local nearButton=button("Ler perto",12,84,88)
local miniButton=button("Ocultar",108,84,92)
status=ui("TextLabel",{Text="Aproxime-se até aparecer Ride",Position=UDim2.fromOffset(12,119),Size=UDim2.fromOffset(288,16),
    BackgroundTransparency=1,TextColor3=Color3.fromRGB(174,190,218),Font=Enum.Font.Gotham,TextSize=11},panel)
local mini=button("Pets",12,130,60,gui)
mini.Visible=false
local function showReport()
    local text=report()
    if popup then popup:Destroy()end
    popup=ui("Frame",{AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.new(0.92,0,0.78,0),
        BackgroundColor3=Color3.fromRGB(18,21,30),BorderSizePixel=0},gui)
    local copy=button("Selecionar",12,8,100,popup)
    local done=button("Fechar",120,8,80,popup)
    local scroll=ui("ScrollingFrame",{Position=UDim2.fromOffset(12,48),Size=UDim2.new(1,-24,1,-60),
        BackgroundColor3=Color3.fromRGB(26,30,41),BorderSizePixel=0,ScrollBarThickness=6,
        AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.fromOffset(0,0)},popup)
    reportBox=ui("TextBox",{Text=text,ClearTextOnFocus=false,MultiLine=true,BackgroundTransparency=1,TextWrapped=true,
        Size=UDim2.new(1,-14,0,0),AutomaticSize=Enum.AutomaticSize.Y,Font=Enum.Font.Code,TextSize=12,
        TextColor3=Color3.fromRGB(238,242,252),TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top},scroll)
    connect(copy.Activated,function()reportBox:CaptureFocus()reportBox.SelectionStart=1 reportBox.CursorPosition=#reportBox.Text+1 end)
    connect(done.Activated,function()popup:Destroy()popup=nil end)
end
local function startRecord()
    if recording then recording=false return end
    lines,omitted,errors={},0,0
    recording,expires=true,now+45
    for _,root in ipairs(roots)do inspect(root,true)end
end
local function readNear()
    local ch=me.Character
    local rootPart=ch and ch:FindFirstChild("HumanoidRootPart")
    if not rootPart then return end
    if not recording then startRecord()end
    local scored={}
    for _,root in ipairs(roots)do
        if root:IsDescendantOf(workspace)then
            local cf=compact(root)
            if cf then
                local d=(cf.Position-rootPart.Position).Magnitude
                if d<45 then scored[#scored+1]={root=root,d=d}end
            end
        end
    end
    table.sort(scored,function(a,b)return a.d<b.d end)
    if #scored==0 then log("PERTO sem candidato de interacao/etiqueta ate 45 studs")end
    for i=1,math.min(3,#scored)do
        local item=scored[i]
        log(string.format("PERTO d=%.1f %s",item.d,path(item.root)))
        inspect(item.root,true)
        local node=item.root.Parent
        for _=1,3 do
            if not node or node==workspace then break end
            log("PAI "..node.ClassName.." "..path(node))
            node=node.Parent
        end
    end
end
local function onPrompt(prompt,reason)
    if not prompt:IsDescendantOf(workspace)then return end
    add(prompt,reason)
    local root=rootOf(prompt)
    if root then inspect(root,true)end
end
connect(Prompts.PromptShown,function(prompt)onPrompt(prompt,"INTERACAO_VISIVEL")end)
connect(Prompts.PromptButtonHoldBegan,function(prompt,player)
    if player==me then onPrompt(prompt,"INICIO_SEGURAR")end
end)
connect(Prompts.PromptTriggered,function(prompt,player)
    if player==me then onPrompt(prompt,"INTERACAO_CONCLUIDA_LOCAL")end
end)
for _,scope in ipairs({workspace,playerGui})do connect(scope.DescendantAdded,discover)end
connect(espButton.Activated,function()
    enabled=not enabled espButton.Text=enabled and "ESP ON" or "ESP OFF"
    for _,root in ipairs(roots)do inspect(root)end
end)
connect(capture.Activated,startRecord)
connect(reportButton.Activated,showReport)
connect(nearButton.Activated,readNear)
connect(miniButton.Activated,function()panel.Visible=false mini.Visible=true end)
connect(mini.Activated,function()panel.Visible=true mini.Visible=false end)
local drag
connect(title.InputBegan,function(input)
    if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
        drag={input=input,start=input.Position,position=panel.Position}
    end
end)
connect(UIS.InputChanged,function(input)
    if drag and (input==drag.input or input.UserInputType==Enum.UserInputType.MouseMovement)then
        local delta=input.Position-drag.start
        panel.Position=UDim2.new(drag.position.X.Scale,drag.position.X.Offset+delta.X,
            drag.position.Y.Scale,drag.position.Y.Offset+delta.Y)
    end
end)
connect(UIS.InputEnded,function(input)if drag and input==drag.input then drag=nil end end)
local function close()
    if not alive then return end
    alive=false
    for _,c in ipairs(links)do c:Disconnect()end
    for root in pairs(markers)do clear(root)end
    gui:Destroy()
end
connect(unload.Event,close)
connect(closeButton.Activated,close)
connect(gui.Destroying,close)
connect(Run.Heartbeat,function(dt)
    now=now+dt elapsed=elapsed+dt
    if recording and now>=expires then recording=false end
    capture.Text=recording and ("Parar "..math.max(0,math.ceil(expires-now))) or "Gravar 45 s"
    if elapsed<0.1 then return end
    elapsed=0
    local processed=0
    for _=1,#roots do
        if #roots==0 then break end
        if cursor>#roots then cursor=1 end
        local root=roots[cursor]
        if not root:IsDescendantOf(workspace)then
            clear(root)records[root]=nil table.remove(roots,cursor)
        else
            cursor=cursor+1
            if now-records[root].last>=0.5 then
                inspect(root) processed=processed+1
                if processed>=6 then break end
            end
        end
    end
    shownCount=0
    for _ in pairs(markers)do shownCount=shownCount+1 end
    status.Text=shownCount.." infernais marcados · "..#roots.." candidatos · "..errors.." erros"
end)
connect(Run.RenderStepped,function()
    local cam=workspace.CurrentCamera
    if not cam then return end
    for root,box in pairs(markers)do
        box.Visible=false
        local cf,size=compact(root)
        if cf then
            local minX,minY,maxX,maxY=math.huge,math.huge,-math.huge,-math.huge
            local allFront=true
            for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
                local point=cam:WorldToViewportPoint(cf:PointToWorldSpace(Vector3.new(size.X*x/2,size.Y*y/2,size.Z*z/2)))
                if point.Z<=0.1 then allFront=false end
                minX=math.min(minX,point.X) minY=math.min(minY,point.Y)
                maxX=math.max(maxX,point.X) maxY=math.max(maxY,point.Y)
            end end end
            local view=cam.ViewportSize
            if allFront and maxX>=0 and maxY>=0 and minX<=view.X and minY<=view.Y then
                box.Position=UDim2.fromOffset(minX,minY)
                box.Size=UDim2.fromOffset(math.max(4,maxX-minX),math.max(4,maxY-minY))
                box.Visible=enabled
            end
        end
    end
end)
startRecord()
task.defer(function()
    for _,scope in ipairs({workspace,playerGui})do
        for i,obj in ipairs(scope:GetDescendants())do
            if not alive then return end
            discover(obj)
            if i%400==0 then Run.Heartbeat:Wait()end
        end
    end
end)
