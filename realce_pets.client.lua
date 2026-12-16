-- V4 | PETS POR VALOR | BUILD V4-20261216-A
-- Pets por Valor v4 | Caixa 3D, realce vermelho e avisos de um segundo.
-- Lê ProximityPrompt, BillboardGui, atributos e Values. Não lê scripts ou remotes.
-- Reexecute para reiniciar. Passe ("off") para remover tudo.
local VERSION = "V4"
local BUILD = "V4-20261216-A"
print("[Pets por Valor] " .. VERSION .. " | " .. BUILD .. " | INICIANDO")
local request = ...
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Prompts = game:GetService("ProximityPromptService")
local UIS = game:GetService("UserInputService")
local me = Players.LocalPlayer
local playerGui = me:WaitForChild("PlayerGui")
local ID = "PetsPorValorV4"
for _,id in ipairs({'PetsInfernaisV2','PetsPorValorV3',ID})do
    local old=playerGui:FindFirstChild(id)
    if old then
        local unload=old:FindFirstChild('Unload')
        if unload and unload:IsA('BindableEvent')then unload:Fire()else old:Destroy()end
    end
end
if request == "off" then return end
local PETS = {
    beuzebu = {name="Beuzebu",color=Color3.fromRGB(255,88,108)},
    abdo = {name="Abdo",color=Color3.fromRGB(72,190,255)},
    akz = {name="AKZ",color=Color3.fromRGB(194,129,255)},
}
local ALIASES = {beuzebu="beuzebu",belzebu="beuzebu",beelzebu="beuzebu",abdo="abdo",akz="akz"}
local minimum, infernalOnly, namesOnly = 10e12, false, false
local IGNORE_RADIUS = 200
local notificationsEnabled = true
local dirty, nearSnapshot = {}, {}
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
    Name="VersaoV4",AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,72),
    Size=UDim2.new(0.9,0,0,36),BorderSizePixel=0,
    BackgroundColor3=Color3.fromRGB(18,21,30),BackgroundTransparency=0.1,
    Text="PETS POR VALOR "..VERSION.." | "..BUILD,TextSize=14,
    Font=Enum.Font.GothamBold,TextColor3=Color3.fromRGB(158,238,193),
    Active=false,
},gui)
task.delay(6,function()if badge.Parent then badge:Destroy()end end)
local unload = ui("BindableEvent",{Name="Unload"},gui)
local effects=ui('Folder',{Name='PetsValorV4_Efeitos'},workspace)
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
local function path(obj)
    local ok,s=pcall(function()return obj:GetFullName()end)
    return ok and s:sub(1,240) or "removido"
end
local function clean(value)
    return tostring(value):gsub("[%c]"," "):sub(1,180)
end
local function log(text)
    if not recording then return end
    if #lines>=300 then table.remove(lines,1)omitted=omitted+1 end
    lines[#lines+1]=string.format("+%.2f %s",now,clean(text))
end
local containers={map=true,mapa=true,world=true,pets=true,animals=true,arena=true,characters=true,
    spawnedpets=true,livepets=true,npcs=true,eggs=true,workspace=true,placedanimals=true,plots=true}
local function isEgg(obj)
    if obj:GetAttribute("IsEgg")==true or obj:GetAttribute("Hatching")==true
        or obj:GetAttribute("Hatched")==false or obj:GetAttribute("IsHatched")==false then return true end
    local s=normalize(obj.Name):gsub(" ","")
    return s=="egg" or s=="ovo" or s:match("^egg%d*$") or s:match("^ovo%d*$")
        or s:match("egg%d*$") or s:match("ovo%d*$") or s=="eggmodel" or s=="petegg"
end
local function bounding(root)
    if root:IsA("BasePart") then return root.CFrame,root.Size end
    return root:GetBoundingBox()
end
local function compact(root)
    local ok,cf,size=pcall(bounding,root)
    if not ok then return end
    if size.X<=0 or size.Y<=0 or size.Z<=0 then return end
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
local function decimal(text)
    local c,d=0,0
    for _ in text:gmatch(',')do c=c+1 end
    for _ in text:gmatch('%.')do d=d+1 end
    if c>0 and d>0 then
        local comma=text:match('.*(),') or 0
        local dot=text:match('.*()%.') or 0
        if comma>dot then text=text:gsub('%.',''):gsub(',','.') else text=text:gsub(',','') end
    elseif c>1 then text=text:gsub(',','')
    elseif d>1 then text=text:gsub('%.','')
    elseif c==1 then
        local before,after=text:match('^(%d+),(%d+)$')
        if before and #after==3 then text=before..after else text=text:gsub(',','.')end
    end
    return tonumber(text)
end
local UNITS={['']=1,K=1e3,M=1e6,B=1e9,T=1e12,QA=1e15,QI=1e18}
local function parseMoney(value,defaultUnit,needRate)
    if type(value)~='string' then return end
    local s=value:gsub('<.->',''):gsub('\194\160',''):upper():gsub('%s+','')
    s=s:gsub('^R%$',''):gsub('^%$','')
    if needRate and not s:match('/S$') then return end
    s=s:gsub('/S$','')
    local digits,unit=s:match('^([%d][%d%.,]*)([A-Z]*)$')
    if not digits then return end
    if unit=='' and defaultUnit then unit=defaultUnit end
    local n=decimal(digits)
    local scale=UNITS[unit]
    if not n or not scale or n<0 then return end
    n=n*scale
    if n~=n or n==math.huge then return end
    return n
end
local function rateText(value)
    if not value then return '?'end
    local unit,scale='',1
    if value>=1e18 then unit,scale='Qi',1e18
    elseif value>=1e15 then unit,scale='Qa',1e15
    elseif value>=1e12 then unit,scale='T',1e12
    elseif value>=1e9 then unit,scale='B',1e9
    elseif value>=1e6 then unit,scale='M',1e6
    elseif value>=1e3 then unit,scale='K',1e3 end
    return string.format('%.2f%s/s',value/scale,unit)
end
local function child(node,name)
    return node and node:FindFirstChild(name)
end
local function bodyOf(root)
    if root:IsA('BasePart')then return root end
    return child(root,'HumanoidRootPart') or (root:IsA('Model') and root.PrimaryPart)
end
local function overheadOf(root)
    local main=bodyOf(root)
    local over=child(child(main,'AnimalOverheadAttachment'),'AnimalOverhead')
    if over then return over end
    return root:FindFirstChild('AnimalOverhead',true)
end
local function inBase(root)
    local node=root.Parent
    while node and node~=workspace do
        if node.Name=='PlacedAnimals' or (node.Name=='Plots' and node.Parent==workspace) then return true end
        node=node.Parent
    end
    return false
end
local function canonRarity(text)
    if type(text)~='string' then return end
    local s=normalize(text):gsub(' ','')
    if s=='' then return end
    if s=='inferno' then return 'infernal' end
    return s
end
local function read(root)
    local record=records[root]
    local board=overheadOf(root)
    if not board and record then
        for label in pairs(record.labels)do
            if label.Parent and rootOf(label)==root then
                local b=label:FindFirstAncestorWhichIsA('BillboardGui')
                if b and b.Name=='AnimalOverhead' then board=b break end
            else record.labels[label]=nil end
        end
    end
    local moneyLabel=child(child(board,'CashPerSecond'),'CashPerSecond')
    local rarityLabel=child(child(board,'Rarity'),'RarityLabel')
    local main=bodyOf(root)
    local prompt=child(child(main,'PickupPoint'),'AnimalPickup')
    if not prompt then prompt=root:FindFirstChild('AnimalPickup',true)end
    local display=(prompt and prompt:IsA('ProximityPrompt') and prompt.ObjectText~='' and prompt.ObjectText)
        or root:GetAttribute('DisplayName') or root.Name
    display=clean(display)
    local key=one(names(display)) or one(names(root.Name))
    local rarityAttr=root:GetAttribute('Rarity')
    local rarityStr=type(rarityAttr)=='string' and rarityAttr or (rarityLabel and rarityLabel.Text)
    local rarity=canonRarity(rarityStr)
    local moneyStr=moneyLabel and (moneyLabel:IsA('TextLabel') or moneyLabel:IsA('TextButton')) and moneyLabel.Text
    local income=parseMoney(moneyStr,nil,true)
    local cf,size=compact(root)
    local egg=isEgg(root)
    local visible=false
    if root:IsA('BasePart') then
        visible=root.Transparency<1 and root.LocalTransparencyModifier<1
    elseif main then
        for _,part in ipairs(root:GetDescendants())do
            if part:IsA('BasePart') and part.Transparency<1 and part.LocalTransparencyModifier<1 then visible=true break end
        end
    end
    local base=inBase(root)
    local matched=income~=nil and income>=minimum and (not infernalOnly or rarity=='infernal')
        and (not namesOnly or key~=nil) and not base
    local sources={
        'MODELO '..path(root),
        'DINHEIRO '..(moneyLabel and path(moneyLabel) or 'ausente')..' = '..tostring(moneyStr),
        'RARIDADE '..tostring(rarityStr)..' origem='..(rarityAttr and 'atributo Rarity' or 'RarityLabel'),
        'LOCAL '..(base and 'base' or 'mapa'),
    }
    if prompt then sources[#sources+1]='INTERACAO '..clean(prompt.ActionText)..' '..clean(prompt.ObjectText)end
    return {key=key,name=display,rarity=rarity,rarityText=rarityStr or '?',income=income,moneyText=moneyStr,
        egg=egg,base=base,cf=cf,size=size,sources=sources,rateLabel=moneyLabel,rarityLabel=rarityLabel,prompt=prompt,
        confirmed=matched and not egg and visible and cf~=nil and rootOf(root)==root}
end

local function add(obj,reason,baseline)
    if not alive or obj:IsDescendantOf(gui) or obj:IsDescendantOf(effects) then return end
    local root=rootOf(obj)
    if not root then return end
    local record=records[root]
    if not record then
        record={labels={},signature="",last=-10,signals={},refs={},baseline=baseline==true}
        records[root]=record
        roots[#roots+1]=root
    end
    if obj:IsA("TextLabel") or obj:IsA("TextButton") then record.labels[obj]=true end
    record.last=-10 dirty[root]=true
    if reason then log(reason.." "..path(obj)) end
end
local function discover(obj,baseline)
    if not obj.Parent or obj:IsDescendantOf(gui) or obj:IsDescendantOf(effects) then return end
    if obj:IsA("ProximityPrompt") then add(obj,nil,baseline)
    elseif obj:IsA("TextLabel") or obj:IsA("TextButton") then
        if obj:FindFirstAncestorWhichIsA("BillboardGui") then add(obj,nil,baseline) end
    elseif obj:IsA("Model") and (next(names(obj.Name)) or obj:GetAttribute("Rarity")~=nil) then add(obj,nil,baseline) end
end
local function forgetRecord(root)
    local record=records[root]
    if record then for _,c in ipairs(record.signals)do c:Disconnect()end end
    records[root]=nil dirty[root]=nil
end
-- Três avisos no máximo, sem fila atrasada. Vida total de um segundo.
local notices, noticeSerial, noticeCount = {}, 0, 0
local noticeLayer=ui('Frame',{Name='Avisos',AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-16,0,78),
    Size=UDim2.fromOffset(288,260),BackgroundTransparency=1,Active=false},gui)
local function notice(data)
    if not notificationsEnabled then return end
    if #notices==3 then notices[1].card:Destroy()table.remove(notices,1)end
    noticeSerial=noticeSerial+1 noticeCount=noticeCount+1
    local card=ui('CanvasGroup',{Name='Aviso_'..noticeSerial,Size=UDim2.new(1,0,0,76),
        BackgroundColor3=Color3.fromRGB(0,0,0),BackgroundTransparency=0,
        BorderSizePixel=0,GroupTransparency=1,Active=false},noticeLayer)
    ui('UICorner',{CornerRadius=UDim.new(0,12)},card)
    ui('UIStroke',{Color=Color3.fromRGB(65,65,65),Transparency=0.3,Thickness=1},card)
    ui('Frame',{Position=UDim2.fromOffset(0,18),Size=UDim2.fromOffset(3,40),
        BorderSizePixel=0,BackgroundColor3=Color3.fromRGB(255,48,58)},card)
    ui('TextLabel',{Name='Valor',Position=UDim2.fromOffset(17,10),Size=UDim2.new(1,-34,0,30),
        BackgroundTransparency=1,Text='$'..rateText(data.income),Font=Enum.Font.GothamBold,TextSize=22,
        TextColor3=Color3.fromRGB(255,255,255),TextXAlignment=Enum.TextXAlignment.Left,Active=false},card)
    ui('TextLabel',{Name='Raridade',Position=UDim2.fromOffset(17,43),Size=UDim2.new(1,-34,0,20),
        BackgroundTransparency=1,Text=data.rarityText,Font=Enum.Font.GothamMedium,TextSize=13,
        TextColor3=Color3.fromRGB(255,255,255),TextTransparency=0.15,
        TextXAlignment=Enum.TextXAlignment.Left,Active=false},card)
    notices[#notices+1]={card=card,start=now}
end
local function tickNotices()
    local cam=workspace.CurrentCamera
    if cam then noticeLayer.Size=UDim2.fromOffset(math.min(288,math.max(160,cam.ViewportSize.X-32)),260)end
    for i=#notices,1,-1 do
        local row=notices[i]
        local age=now-row.start
        if age>=1 then row.card:Destroy()table.remove(notices,i)end
    end
    for i,row in ipairs(notices)do
        local age=now-row.start
        local alpha=age<0.1 and age/0.1 or (age>0.75 and (1-age)/0.25 or 1)
        alpha=math.clamp(alpha,0,1)
        row.card.GroupTransparency=1-alpha
        row.card.Position=UDim2.fromOffset(math.floor(8*(1-alpha)),(i-1)*84)
    end
end
local function clearNotices()
    for _,row in ipairs(notices)do row.card:Destroy()end
    notices={}
end

local function distanceAllowed(root,data)
    local avatar=me.Character
    local mine=avatar and avatar:FindFirstChild('HumanoidRootPart')
    if not mine then return false end
    local anchor=bodyOf(root)
    local position=anchor and anchor.Position or (data.cf and data.cf.Position)
    return position~=nil and (position-mine.Position).Magnitude>IGNORE_RADIUS
end
local function clear(root)
    local marker=markers[root]
    if marker then marker.group:Destroy()markers[root]=nil end
end
local function makeBox(root,data)
    local marker=markers[root]
    local anchor=bodyOf(root)
    if not anchor or not anchor:IsA('BasePart')then return end
    if marker and marker.anchor~=anchor then clear(root)marker=nil end
    if not marker then
        local red=Color3.fromRGB(255,48,58)
        local group=ui('Folder',{Name='PetVisual'},effects)
        local outline=ui('SelectionBox',{Name='Caixa3D',Adornee=root,Color3=red,
            LineThickness=0.035,SurfaceTransparency=1,Transparency=0,Visible=true},group)
        local light=ui('Highlight',{Name='Realce',Adornee=root,DepthMode=Enum.HighlightDepthMode.AlwaysOnTop,
            FillColor=red,OutlineColor=red,FillTransparency=0.86,OutlineTransparency=0.15,Enabled=true},group)
        local tag=ui('BillboardGui',{Name='ValorPet',Adornee=anchor,AlwaysOnTop=true,
            Size=UDim2.fromOffset(180,26),Enabled=true,Active=false},group)
        local value=ui('TextLabel',{Name='Valor',Size=UDim2.fromScale(1,1),Text='',BackgroundTransparency=1,
            Font=Enum.Font.GothamBold,TextSize=14,TextColor3=Color3.fromRGB(255,255,255),
            TextStrokeColor3=Color3.fromRGB(0,0,0),TextStrokeTransparency=0.2,Active=false},tag)
        marker={group=group,box=outline,highlight=light,tag=tag,value=value,anchor=anchor}
        markers[root]=marker
    end
    local text='$'..rateText(data.income)
    if marker.value.Text~=text then marker.value.Text=text end
    return marker
end
local function updateVisual(root,marker)
    local record=records[root]
    local data=record and record.data
    local show=enabled and data and data.confirmed and root:IsDescendantOf(workspace)
        and not inBase(root) and distanceAllowed(root,data)
    marker.box.Visible=show==true
    marker.highlight.Enabled=show==true
    marker.tag.Enabled=show==true
    if not show or not marker.anchor.Parent then return end
    local cf,size=compact(root)
    if not cf then return end
    -- O texto usa a mesma caixa 3D que o modelo, sem conversão para pixels.
    local top=cf:PointToWorldSpace(Vector3.new(0,size.Y/2+0.75,0))
    marker.tag.StudsOffsetWorldSpace=top-marker.anchor.Position
end

local function inspect(root,force,silent)
    local record=records[root]
    if not record or not root:IsDescendantOf(workspace) then clear(root) return end
    local ok,data=safe(read,root)
    if not ok then return end
    record.data,record.last=data,now
    -- Reagir ao dinheiro, nome e raridade sem esperar outra interação Ride.
    local refs={data.rateLabel or false,data.rarityLabel or false,data.prompt or false}
    local changed=not record.bound
    for i=1,3 do if refs[i]~=record.refs[i]then changed=true end end
    if changed then
        for _,c in ipairs(record.signals)do c:Disconnect()end
        record.signals,record.refs,record.bound={},refs,true
        local function touch()if alive and records[root]==record then dirty[root]=true end end
        local function watch(signal)record.signals[#record.signals+1]=signal:Connect(touch)end
        watch(root.AttributeChanged)watch(root:GetPropertyChangedSignal('Name'))watch(root.AncestryChanged)
        for i=1,2 do if refs[i]then watch(refs[i]:GetPropertyChangedSignal('Text'))end end
        if refs[3]then watch(refs[3]:GetPropertyChangedSignal('ObjectText'))end
    end
    local signature=data.name.."/"..tostring(data.rarity).."/"..tostring(data.income).."/"..tostring(data.confirmed).."/"..tostring(data.base)
    if force or record.signature~=signature then
        record.signature=signature
        log("ALVO "..path(root).." nome="..data.name.." raridade="..tostring(data.rarity)
            .." por_segundo="..rateText(data.income).." confirmado="..tostring(data.confirmed))
        for _,line in ipairs(data.sources)do log(line)end
    end
    if record.baseline and not record.firstRead and data.confirmed then record.notified=true end
    record.firstRead=true
    local qualifies=data.confirmed and not inBase(root) and distanceAllowed(root,data)
    if qualifies then
        if not record.notified then
            if not silent and notificationsEnabled then notice(data)end
            record.notified=true
        end
        if enabled then makeBox(root,data)else clear(root)end
    else clear(root)end

end
local function report()
    recording=false
    local result={'PETS POR VALOR '..VERSION..' | BUILD='..BUILD..' | PlaceId='..game.PlaceId,
        'Candidatos='..#roots..' erros='..errors..' avisos='..noticeCount..' leituras_antigas_descartadas='..omitted,
        'Minimo='..rateText(minimum)..' raridade='..(infernalOnly and 'Infernal' or 'Todas')
            ..' nomes='..(namesOnly and '3 iniciais' or 'Todos')..' bases=excluidas raio_ignorado='..IGNORE_RADIUS,
        'Valor lido do CashPerSecond dentro do AnimalOverhead. SelfDestructTimer nao e dinheiro.',
        '-- ULTIMA LEITURA PERTO / INTERACAO --'}
    for _,line in ipairs(nearSnapshot)do result[#result+1]=line end
    result[#result+1]='-- EVENTOS RECENTES --'
    for _,line in ipairs(lines)do result[#result+1]=line end
    return table.concat(result,"\n")
end
local panel=ui("Frame",{Name="Painel",AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-104),
    Size=UDim2.fromOffset(312,224),BackgroundColor3=Color3.fromRGB(18,21,30),BorderSizePixel=0},gui)
ui("UICorner",{CornerRadius=UDim.new(0,12)},panel)
local title=ui("TextLabel",{Text="Pets por Valor · "..VERSION,Position=UDim2.fromOffset(12,6),Size=UDim2.fromOffset(240,28),
    BackgroundTransparency=1,TextColor3=Color3.fromRGB(240,244,255),Font=Enum.Font.GothamBold,TextSize=16,
    TextXAlignment=Enum.TextXAlignment.Left,Active=true},panel)
local function button(text,x,y,width,parent)
    local obj=ui("TextButton",{Text=text,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(width,32),
        BackgroundColor3=Color3.fromRGB(43,51,71),BorderSizePixel=0,Font=Enum.Font.GothamMedium,
        TextSize=13,TextColor3=Color3.fromRGB(242,246,255)},parent or panel)
    ui("UICorner",{CornerRadius=UDim.new(0,7)},obj)
    return obj
end
local closeButton=button('×',270,6,30)
local espButton=button('ESP ON',12,43,88)
local capture=button('Gravar 45 s',108,43,92)
local reportButton=button('Relatório',208,43,92)
ui('TextLabel',{Text='Mín. T/s',Position=UDim2.fromOffset(12,86),Size=UDim2.fromOffset(74,28),
    BackgroundTransparency=1,TextColor3=Color3.fromRGB(225,236,251),Font=Enum.Font.Gotham,TextSize=13},panel)
local minBox=ui('TextBox',{Name='Minimo',Text='10',PlaceholderText='10',ClearTextOnFocus=false,
    Position=UDim2.fromOffset(88,84),Size=UDim2.fromOffset(70,32),BackgroundColor3=Color3.fromRGB(32,40,58),
    BorderSizePixel=0,TextColor3=Color3.fromRGB(235,242,255),Font=Enum.Font.GothamBold,TextSize=14},panel)
ui('UICorner',{CornerRadius=UDim.new(0,7)},minBox)
local rarityButton=button('Raridade Todas',166,84,134)
local namesButton=button('Nomes Todos',12,125,140)
local noticesButton=button('Avisos ON',160,125,140)
local nearButton=button('Ler perto',12,166,88)
local miniButton=button('Ocultar',108,166,92)
status=ui('TextLabel',{Text='Mínimo 10T/s · Todos',Position=UDim2.fromOffset(12,204),Size=UDim2.fromOffset(288,16),
    BackgroundTransparency=1,TextColor3=Color3.fromRGB(174,190,218),Font=Enum.Font.Gotham,TextSize=11},panel)
local mini=button('Pets',12,130,60,gui)
mini.Visible=false
local function refreshFilters()
    for _,root in ipairs(roots)do inspect(root,false,true)end
end
connect(minBox.FocusLost,function()
    local value=parseMoney(minBox.Text,'T',false)
    if value then minimum=value else minBox.Text=string.format('%.4g',minimum/1e12)end
    refreshFilters()
end)
connect(rarityButton.Activated,function()
    infernalOnly=not infernalOnly
    rarityButton.Text=infernalOnly and 'Só Infernal' or 'Raridade Todas'
    refreshFilters()
end)
connect(namesButton.Activated,function()
    namesOnly=not namesOnly
    namesButton.Text=namesOnly and 'Nomes 3 iniciais' or 'Nomes Todos'
    refreshFilters()
end)
connect(noticesButton.Activated,function()
    notificationsEnabled=not notificationsEnabled
    noticesButton.Text=notificationsEnabled and 'Avisos ON' or 'Avisos OFF'
    if not notificationsEnabled then clearNotices()end
end)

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
    for _,root in ipairs(roots)do dirty[root]=true end
end
local function readNear()
    local ch=me.Character
    local rootPart=ch and ch:FindFirstChild("HumanoidRootPart")
    if not rootPart then return end
    if not recording then startRecord()end
    nearSnapshot={}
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
        local title=string.format('PERTO d=%.1f %s',item.d,path(item.root))
        log(title)
        inspect(item.root,true)
        nearSnapshot[#nearSnapshot+1]=title
        local data=records[item.root]and records[item.root].data
        if data then
            nearSnapshot[#nearSnapshot+1]='NOME '..data.name..' | VALOR '..rateText(data.income)..' | RARIDADE '..data.rarityText
            for _,line in ipairs(data.sources)do nearSnapshot[#nearSnapshot+1]=line end
        end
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
    if root then
        inspect(root,true)
        local data=records[root]and records[root].data
        if data then
            nearSnapshot={reason..' '..path(root),'NOME '..data.name..' | VALOR '..rateText(data.income)..' | RARIDADE '..data.rarityText}
            for _,line in ipairs(data.sources)do nearSnapshot[#nearSnapshot+1]=line end
        end
    end
end
connect(Prompts.PromptShown,function(prompt)onPrompt(prompt,"INTERACAO_VISIVEL")end)
connect(Prompts.PromptButtonHoldBegan,function(prompt,player)
    if player==me then onPrompt(prompt,"INICIO_SEGURAR")end
end)
connect(Prompts.PromptTriggered,function(prompt,player)
    if player==me then onPrompt(prompt,"INTERACAO_CONCLUIDA_LOCAL")end
end)
for _,scope in ipairs({workspace,playerGui})do connect(scope.DescendantAdded,function(obj)discover(obj,false)end)end
connect(espButton.Activated,function()
    enabled=not enabled espButton.Text=enabled and "ESP ON" or "ESP OFF"
    for _,root in ipairs(roots)do inspect(root,false,true)end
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
    for root in pairs(records)do forgetRecord(root)end
    clearNotices()
    effects:Destroy()
    gui:Destroy()
end
connect(unload.Event,close)
connect(closeButton.Activated,close)
connect(gui.Destroying,close)
connect(Run.Heartbeat,function(dt)
    now=now+dt elapsed=elapsed+dt
    tickNotices()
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
            clear(root)forgetRecord(root)table.remove(roots,cursor)
        else
            cursor=cursor+1
            if dirty[root] or now-records[root].last>=1 then
                dirty[root]=nil inspect(root) processed=processed+1
                if processed>=6 then break end
            end
        end
    end
    shownCount=0
    for _ in pairs(markers)do shownCount=shownCount+1 end
    status.Text=shownCount.." marcados · mínimo "..rateText(minimum).." · >"..IGNORE_RADIUS.." studs"
end)
connect(Run.RenderStepped,function()
    for root,marker in pairs(markers)do
        local ok=safe(updateVisual,root,marker)
        if not ok then clear(root)end
    end
end)
task.defer(function()
    for _,scope in ipairs({workspace,playerGui})do
        for i,obj in ipairs(scope:GetDescendants())do
            if not alive then return end
            discover(obj,true)
            if i%400==0 then Run.Heartbeat:Wait()end
        end
    end
end)
