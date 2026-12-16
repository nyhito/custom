-- V21 | PETS POR VALOR | BUILD V21-20261216-A
-- Pets por Valor v21 | Entrega e retorno, recuperação do mesmo pet, evasão AKZ, halo 40 e aviso sonoro.
-- Lê ProximityPrompt, BillboardGui, atributos e Values. Não lê scripts ou remotes.
-- Reexecute para reiniciar. Passe ("off") para remover tudo.
local VERSION = "V21"
local BUILD = "V21-20261216-A"
print("[Pets por Valor] " .. VERSION .. " | " .. BUILD .. " | INICIANDO")
local request = ...
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Prompts = game:GetService("ProximityPromptService")
local UIS = game:GetService("UserInputService")
local me = Players.LocalPlayer
local playerGui = me:WaitForChild("PlayerGui")
local ID = "PetsPorValorV21"
for _,id in ipairs({'PetsInfernaisV2','PetsPorValorV3','PetsPorValorV4','PetsPorValorV5','PetsPorValorV6','PetsPorValorV7','PetsPorValorV8','PetsPorValorV9','PetsPorValorV10','PetsPorValorV11','PetsPorValorV12','PetsPorValorV13','PetsPorValorV14','PetsPorValorV15','PetsPorValorV16','PetsPorValorV17','PetsPorValorV18','PetsPorValorV19','PetsPorValorV20',ID})do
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
local notificationsEnabled = true
local dirty, nearSnapshot = {}, {}
local alive, enabled, recording = true, true, false
local clickOwner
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
    Name="VersaoV21",AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,72),
    Size=UDim2.new(0.9,0,0,36),BorderSizePixel=0,
    BackgroundColor3=Color3.fromRGB(18,21,30),BackgroundTransparency=0.1,
    Text="PETS POR VALOR "..VERSION.." | "..BUILD,TextSize=14,
    Font=Enum.Font.GothamBold,TextColor3=Color3.fromRGB(158,238,193),
    Active=false,
},gui)
task.delay(6,function()if badge.Parent then badge:Destroy()end end)
local unload = ui("BindableEvent",{Name="Unload"},gui)
local effects=ui('Folder',{Name='PetsValorV21_Efeitos'},workspace)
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
    Size=UDim2.fromOffset(224,200),BackgroundTransparency=1,Active=false},gui)
local noticeSound=ui('Sound',{Name='SomAvisoPet',SoundId='rbxasset://sounds/electronicpingshort.wav',
    Volume=3,PlaybackSpeed=.85,Looped=false},gui)
local function notice(data)
    if not notificationsEnabled then return end
    pcall(function()noticeSound.TimePosition=0 noticeSound:Play()end)
    if #notices==3 then notices[1].card:Destroy()table.remove(notices,1)end
    noticeSerial=noticeSerial+1 noticeCount=noticeCount+1
    local card=ui('CanvasGroup',{Name='Aviso_'..noticeSerial,Size=UDim2.new(1,0,0,58),
        BackgroundColor3=Color3.fromRGB(0,0,0),BackgroundTransparency=0,
        BorderSizePixel=0,GroupTransparency=1,Active=false},noticeLayer)
    ui('UICorner',{CornerRadius=UDim.new(0,12)},card)
    ui('UIStroke',{Color=Color3.fromRGB(65,65,65),Transparency=0.3,Thickness=1},card)
    ui('Frame',{Position=UDim2.fromOffset(0,14),Size=UDim2.fromOffset(3,30),
        BorderSizePixel=0,BackgroundColor3=Color3.fromRGB(255,48,58)},card)
    ui('TextLabel',{Name='Valor',Position=UDim2.fromOffset(14,6),Size=UDim2.new(1,-28,0,25),
        BackgroundTransparency=1,Text='$'..rateText(data.income),Font=Enum.Font.GothamBold,TextSize=18,
        TextColor3=Color3.fromRGB(255,255,255),TextXAlignment=Enum.TextXAlignment.Left,Active=false},card)
    ui('TextLabel',{Name='Raridade',Position=UDim2.fromOffset(14,32),Size=UDim2.new(1,-28,0,18),
        BackgroundTransparency=1,Text=data.rarityText,Font=Enum.Font.GothamMedium,TextSize=11,
        TextColor3=Color3.fromRGB(255,255,255),TextTransparency=0.15,
        TextXAlignment=Enum.TextXAlignment.Left,Active=false},card)
    notices[#notices+1]={card=card,start=now}
end
local function tickNotices()
    local cam=workspace.CurrentCamera
    if cam then noticeLayer.Size=UDim2.fromOffset(math.min(224,math.max(160,cam.ViewportSize.X-32)),200)end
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
        row.card.Position=UDim2.fromOffset(math.floor(8*(1-alpha)),(i-1)*64)
    end
end
local function clearNotices()
    pcall(function()noticeSound:Stop()end)
    for _,row in ipairs(notices)do row.card:Destroy()end
    notices={}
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
        local tag=ui('BillboardGui',{Name='ValorPet',Adornee=anchor,AlwaysOnTop=true,MaxDistance=math.huge,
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
        and not inBase(root)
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
    local qualifies=data.confirmed and not inBase(root)
    if qualifies then
        if not record.notified then
            if not silent and notificationsEnabled then notice(data)end
            record.notified=true
        end
        if enabled then makeBox(root,data)else clear(root)end
    else clear(root)end

end
-- Auto Egg navega com Humanoid:Move; a picareta usa a ativação normal da Tool.
local Paths=game:GetService('PathfindingService')
local eggButton,eggStatus,petRun,minePrep,galaxyFence,petPickup,eggFloat,routeDiag,petTransit
local EGG_STANDOFF=2.5
local EGG_MIN_GAP=1.0
local eggRun={active=false,token=0,nextSearch=0,skips=setmetatable({},{__mode='k'}),trace={},state='Desligado'}
local EGG_BIND='PetsAutoEggV21_'..tostring(me.UserId)
local HEALTH={currenthealth=5,currenthp=5,healthremaining=5,health=4,hp=4,hitpoints=4,durability=3,egghealth=4}
local FLAGS={broken=true,isbroken=true,breaking=true,isbreaking=true,destroyed=true,isdestroyed=true,
    hatching=true,ishatching=true,opening=true,isopening=true,hatched=true,exploding=true,isexploding=true,exploded=true}
local DEAD_STATES={broken=true,breaking=true,destroyed=true,hatching=true,hatched=true,opening=true,opened=true,dead=true,exploding=true,exploded=true}
local function eggLog(text)
    if #eggRun.trace>=70 then table.remove(eggRun.trace,1)end
    eggRun.trace[#eggRun.trace+1]=string.format('+%.2f %s',now,clean(text))
end
local function avatarBody()
    local model=me.Character
    local hum=model and model:FindFirstChildOfClass('Humanoid')
    local root=model and model:FindFirstChild('HumanoidRootPart')
    if hum and root and hum.Health>0 then return hum,root end
end
local function eggFolder()return workspace:FindFirstChild('Realegg')end
local function galaxyEgg(root)
    local zone=tonumber(root:GetAttribute('ZoneIndex'))
    if zone then return zone==9 end
    local source=root:GetAttribute('ContentSource')
    return type(source)=='string'and source:lower():find('.galaxy eggs.',1,true)~=nil
end
local function eggInfo(root)
    local folder=eggFolder()
    if not folder or not root.Parent or not root:IsDescendantOf(folder)then return {done=true,reason='removido_local'}end
    if not galaxyEgg(root)then return {done=true,reason='fora_Galaxy'}end
    local cf,size=compact(root)
    if not cf then return {done=true,reason='sem_corpo_local'}end
    if not isEgg(root) and root:GetAttribute('IsEgg')~=true then return {done=true,reason='transformado_local'}end
    local nodes=root:GetDescendants()
    table.insert(nodes,1,root)
    local health,rank,source,done,visible=nil,0,nil,nil,false
    local signals={}
    local function setHealth(value,priority,origin)
        if type(value)=='number' and value==value and value~=math.huge and value~=-math.huge and priority>rank then
            health,rank,source=value,priority,origin
        end
    end
    for i,node in ipairs(nodes)do
        if i>160 then break end
        if node:IsA('BasePart') and node.Transparency<1 and node.LocalTransparencyModifier<1 then visible=true end
        if node==root or node:IsA('BasePart') or node:IsA('Model')then
            for key,value in pairs(node:GetAttributes())do
                local k=normalize(key):gsub(' ','')
                if node==root and #signals<16 and not k:find('owner',1,true)then signals[#signals+1]=key..'='..clean(value)end
                if HEALTH[k]then
                    setHealth(value,HEALTH[k]+(node==root and 10 or 0),'atributo '..key)
                    if node~=root then signals[#signals+1]=key..'='..tostring(value)end
                elseif FLAGS[k] and value==true then done=key
                elseif (k=='state' or k=='status' or k=='phase') and type(value)=='string' then
                    if DEAD_STATES[normalize(value)]then done=key..'='..value end
                end
            end
        end
        local k=normalize(node.Name):gsub(' ','')
        if node:IsA('Humanoid')then setHealth(node.Health,6,'Humanoid.Health')
        elseif (node:IsA('NumberValue') or node:IsA('IntValue'))and HEALTH[k]then
            setHealth(node.Value,HEALTH[k]+5,'Value '..node.Name)
        elseif node:IsA('BoolValue')and FLAGS[k]and node.Value==true then done='Value '..node.Name
        elseif node:IsA('StringValue')and (k=='state' or k=='status' or k=='phase')then
            if DEAD_STATES[normalize(node.Value)]then done='Value '..node.Name..'='..node.Value end
        elseif (node:IsA('TextLabel') or node:IsA('TextButton'))and
            (HEALTH[k]or k=='healthlabel' or k=='healthtext' or k=='hplabel')then
            local digits=node.Text:gsub('<.->',''):match('(%-?[%d][%d%.,]*)')
            if digits then setHealth(decimal(digits),1,'etiqueta '..node.Name)end
        end
    end
    if health and health<=0 then done='vida_zero '..tostring(source)end
    if not visible then done=done or 'corpo_invisivel_local'end
    return {root=root,cf=cf,size=size,health=health,source=source,done=done~=nil,reason=done,
        signals=signals,limited=#nodes>160}
end
local function eggGeometry(info,position,adaptive)
    local reach=adaptive and eggRun.reach
    local inset=reach and reach.target==info.root and reach.inset or 0
    local p=info.cf:PointToObjectSpace(position)
    local hx,hz=math.max(0,info.size.X/2-inset),math.max(0,info.size.Z/2-inset)
    local standoff=math.max(0,EGG_STANDOFF-inset)
    local minGap=inset>0 and 0 or EGG_MIN_GAP
    local x,z=math.clamp(p.X,-hx,hx),math.clamp(p.Z,-hz,hz)
    local outside=Vector3.new(p.X-x,0,p.Z-z)
    local gap=outside.Magnitude
    local vertical=math.abs(p.Y)<=info.size.Y/2+6
    local direction
    if gap>.001 then direction=outside.Unit
    elseif hx-math.abs(p.X)<hz-math.abs(p.Z)then
        direction=Vector3.new(p.X>=0 and 1 or -1,0,0)x=direction.X*hx
    else direction=Vector3.new(0,0,p.Z>=0 and 1 or -1)z=direction.Z*hz end
    local point=info.cf:PointToWorldSpace(Vector3.new(x,0,z)+direction*standoff)
    return gap>=minGap and gap<=standoff+(inset>0 and .7 or .2)and vertical,point,gap,vertical,minGap,standoff
end
local function releaseEggRoute()
    eggRun.token=eggRun.token+1
    local r=eggRun.route
    eggRun.route=nil
    if not r then return end
    if r.blocked then r.blocked:Disconnect()end
    if r.walking and r.hum.Parent then r.hum:Move(Vector3.zero,false)end
    if r.path and not r.pending then r.path:Destroy()end
end
local function planar(vector)return Vector3.new(vector.X,0,vector.Z)end
local function releaseEggPark()
    if eggRun.parked then eggLog('FREIO_LIBERADO')end
    eggRun.parked=nil
end
local function restoreEggFacing()
    local rotation=eggRun.rotation
    eggRun.rotation=nil
    if rotation then
        pcall(function()
            if rotation.hum.AutoRotate==false then rotation.hum.AutoRotate=rotation.before end
        end)
    end
end
local function faceEgg(hum,root,target)
    local flat=planar(target-root.Position)
    if flat.Magnitude<.01 then return end
    if not eggRun.rotation or eggRun.rotation.hum~=hum then
        restoreEggFacing()
        eggRun.rotation={hum=hum,before=hum.AutoRotate}
    end
    hum.AutoRotate=false
    -- A posição atual é preservada. Só muda a orientação horizontal.
    root.CFrame=CFrame.lookAt(root.Position,root.Position+flat.Unit)
    local spin=root.AssemblyAngularVelocity
    root.AssemblyAngularVelocity=Vector3.new(spin.X,0,spin.Z)
end
local function brakeEgg(hum,root)
    hum:Move(Vector3.zero,false)
    if not root.Anchored then
        local velocity=root.AssemblyLinearVelocity
        -- Mantém a componente vertical para a gravidade continuar funcionando.
        root.AssemblyLinearVelocity=Vector3.new(0,velocity.Y,0)
    end
end
local function parkableEgg(hum,root,info)
    local near,_,gap,vertical,minGap,standoff=eggGeometry(info,root.Position,true)
    local parked=eggRun.parked
    if parked and parked.root==root and parked.target==eggRun.target then
        return vertical and gap>=minGap and gap<=standoff+2
    end
    return near and hum.FloorMaterial~=Enum.Material.Air
end
local function parkEgg(hum,root,info)
    if not eggRun.parked then
        eggRun.parked={root=root,hum=hum,target=eggRun.target}
        eggLog('FREIO_PERTO '..eggRun.target.Name)
    end
    if eggRun.route then releaseEggRoute()end
    brakeEgg(hum,root)
    faceEgg(hum,root,info.cf.Position)
    eggRun.state=info.health and 'Parado · Auto Swing' or 'Parado · aguardando quebra'
end
function eggRun.noteSwing(info)
    local reach=eggRun.reach
    if not reach or reach.target~=info.root then return end
    reach.swings=reach.swings+1
    reach.started=reach.started or now
end
function eggRun.checkReach(info)
    local reach=eggRun.reach
    if not reach or reach.target~=info.root then return end
    if reach.health~=info.health then
        reach.health=info.health reach.swings=0 reach.started=nil reach.nativeStarted=nil
        return
    end
    local native=minePrep.mode=='Auto Swing do jogo'
    if native and eggRun.parked then reach.nativeStarted=reach.nativeStarted or now else reach.nativeStarted=nil end
    local attempted=native and reach.nativeStarted and now-reach.nativeStarted>=1.4
        or(not native and reach.swings>=3 and reach.started and now-reach.started>=1.1)
    -- Anéis decorativos ampliam a caixa. Só aproxima após tentativas reais sem queda de HP.
    if type(info.health)~='number'or math.max(info.size.X,info.size.Z)<12
        or not eggRun.parked or not minePrep.ready or not attempted then return end
    reach.swings=0 reach.started=nil reach.nativeStarted=nil
    local limit=math.max(info.size.X,info.size.Z)/2+EGG_STANDOFF
    local before=reach.inset
    reach.inset=math.min(limit,before+math.clamp((limit-before)*.5,6,24))
    if reach.inset<=before+.01 then
        if not reach.centerLogged then eggLog('EGG_SEM_DANO '..info.root.Name..' centro_alcancado')reach.centerLogged=true end
        return
    end
    minePrep.pause()
    releaseEggPark()releaseEggRoute()eggRun.attempts=0
    eggRun.state='Chegando mais perto · sem dano'
    eggLog(string.format('EGG_APROXIMAR %s avanco=%.1f recuo_anel=%.1f HP=%s',
        info.root.Name,reach.inset-before,reach.inset,tostring(info.health)))
end
local function driveEgg(hum,root,point,cornerSpeed,dt)
    local offset=planar(point-root.Position)
    local distance=offset.Magnitude
    if distance<.05 then brakeEgg(hum,root)return end
    local heading=offset.Unit
    local topSpeed=math.max(0,hum.WalkSpeed)
    local deceleration=math.max(60,topSpeed*8)
    local desired=math.min(topSpeed,math.sqrt(cornerSpeed*cornerSpeed+2*deceleration*math.max(0,distance-.08)))
    -- Evita passar do ponto em um frame quando o personagem está muito rápido.
    desired=math.min(desired,distance/math.max(dt*1.35,.035))
    local velocity=root.AssemblyLinearVelocity
    local forward=math.max(0,planar(velocity):Dot(heading))
    local speed=math.min(desired,forward+math.max(40,topSpeed*5)*dt)
    local motion=heading*speed
    if galaxyFence and galaxyFence.enforced()then motion=galaxyFence.limit(root.Position,motion,dt)end
    hum:Move(topSpeed>0 and motion*(1/topSpeed)or Vector3.zero,false)
    if hum.FloorMaterial~=Enum.Material.Air then
        -- Corrige o deslizamento lateral, sem reposicionar ou ancorar o corpo.
        root.AssemblyLinearVelocity=Vector3.new(motion.X,velocity.Y,motion.Z)
    end
    faceEgg(hum,root,point)
end

local function disconnectEggWatch()
    for _,connection in ipairs(eggRun.targetLinks or {})do connection:Disconnect()end
    eggRun.targetLinks={} eggRun.refreshWatch=false
end
local function watchEggTarget(root)
    disconnectEggWatch()
    local function wake()if alive and eggRun.active then eggRun.urgent=true end end
    local function listen(signal)eggRun.targetLinks[#eggRun.targetLinks+1]=signal:Connect(wake)end
    listen(root.AncestryChanged)
    local function structure()
        eggRun.refreshWatch=true wake()
    end
    eggRun.targetLinks[#eggRun.targetLinks+1]=root.DescendantAdded:Connect(structure)
    eggRun.targetLinks[#eggRun.targetLinks+1]=root.DescendantRemoving:Connect(structure)
    local nodes=root:GetDescendants()
    table.insert(nodes,1,root)
    for i,node in ipairs(nodes)do
        if i>160 then break end
        if node==root or node:IsA('Model')or node:IsA('BasePart')then listen(node.AttributeChanged)end
        if node:IsA('Humanoid')then listen(node:GetPropertyChangedSignal('Health'))end
        local key=normalize(node.Name):gsub(' ','')
        if HEALTH[key]or FLAGS[key]or key=='state'or key=='status'or key=='phase' then
            if node:IsA('NumberValue')or node:IsA('IntValue')or node:IsA('BoolValue')or node:IsA('StringValue')then
                listen(node:GetPropertyChangedSignal('Value'))
            elseif node:IsA('TextLabel')or node:IsA('TextButton')then
                listen(node:GetPropertyChangedSignal('Text'))
            end
        elseif key=='healthlabel'or key=='healthtext'or key=='hplabel'then
            if node:IsA('TextLabel')then listen(node:GetPropertyChangedSignal('Text'))end
        end
    end
end

local function setEggActive(value)
    eggRun.active=value
    if minePrep then minePrep.reset(value)end
    local hum,root=avatarBody()
    if hum and root then brakeEgg(hum,root)end
    releaseEggPark()
    restoreEggFacing()
    disconnectEggWatch()
    releaseEggRoute()
    eggRun.target=nil eggRun.info=nil eggRun.reach=nil eggRun.nextSearch=now
    eggRun.state=value and 'Procurando ovo' or 'Desligado'
    if eggButton then eggButton.Text=value and 'Auto Egg ON' or 'Auto Egg OFF'end
    if eggFloat then eggFloat.cancelTap()eggFloat.refresh()end
    eggLog('AUTO_EGG '..tostring(value))
end
local function finishEgg(reason,cooldown)
    local target=eggRun.target
    local hum,root=avatarBody()
    if hum and root then brakeEgg(hum,root)end
    releaseEggPark()
    disconnectEggWatch()
    if target then
        eggLog('EGG_FIM '..target.Name..' motivo='..reason)
        eggRun.skips[target]=now+(cooldown or 5)
    end
    releaseEggRoute()
    eggRun.target=nil eggRun.info=nil eggRun.reach=nil eggRun.nextSearch=now eggRun.attempts=0
end
local function selectEgg(root)
    local folder=eggFolder()
    if not folder then eggRun.state='Aguardando Realegg' return end
    local candidates={}
    for _,obj in ipairs(folder:GetChildren())do
        if (obj:IsA('Model')or obj:IsA('BasePart'))and isEgg(obj)and galaxyEgg(obj)
            and (not eggRun.skips[obj]or eggRun.skips[obj]<=now)then
            local cf=compact(obj)
            if cf and galaxyFence.ready and galaxyFence.allowed(cf.Position)then candidates[#candidates+1]={root=obj,d=(cf.Position-root.Position).Magnitude}end
        end
    end
    table.sort(candidates,function(a,b)return a.d<b.d end)
    for _,candidate in ipairs(candidates)do
        local info=eggInfo(candidate.root)
        if not info.done then
            eggRun.target,eggRun.info=candidate.root,info
            eggRun.reach={target=candidate.root,health=info.health,inset=0,swings=0}
            eggRun.attempts=0 eggRun.state='Indo ao ovo'
            watchEggTarget(candidate.root)
            eggLog('EGG_ALVO '..candidate.root.Name..' vida='..tostring(info.health)..' fonte='..tostring(info.source))
            for _,signal in ipairs(info.signals)do eggLog('EGG_SINAL '..signal)end
            if not info.health then eggLog('EGG_SEM_VIDA aguardando estado de quebra ou remocao local')end
            return
        end
    end
    eggRun.state='Sem ovo da Galaxy disponível'
end
local function planEggPath(hum,root,info)
    releaseEggRoute()
    brakeEgg(hum,root)
    eggRun.attempts=(eggRun.attempts or 0)+1
    local _,point=eggGeometry(info,root.Position,true)
    if not galaxyFence.allowed(point)then finishEgg('aproximacao_fora_Galaxy',15)return end
    local goal=Vector3.new(point.X,info.cf.Position.Y-info.size.Y/2+1,point.Z)
    pcall(function()
        local params=RaycastParams.new()
        params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={me.Character,info.root,effects}
        local origin=Vector3.new(point.X,info.cf.Position.Y+info.size.Y/2+12,point.Z)
        local hit=workspace:Raycast(origin,Vector3.new(0,-180,0),params)
        if hit then goal=hit.Position+Vector3.new(0,1,0)end
    end)
    local r={hum=hum,root=root,target=eggRun.target,origin=root.Position,pending=true,started=now,best=math.huge,stalled=0,index=2}
    local token=eggRun.token
    eggRun.route=r eggRun.state='Calculando rota'
    task.defer(function()
        local ok,points=pcall(function()
            r.path=Paths:CreatePath({AgentRadius=2,AgentHeight=5,WaypointSpacing=4,
                AgentCanJump=hum:GetStateEnabled(Enum.HumanoidStateType.Jumping)})
            r.path:ComputeAsync(root.Position,goal)
            if r.path.Status==Enum.PathStatus.Success then return r.path:GetWaypoints()end
        end)
        r.pending=false
        if not alive or not eggRun.active or eggRun.route~=r or token~=eggRun.token then
            if r.path then r.path:Destroy()end
            return
        end
        if not ok or not points or #points<2 then r.failed='sem_rota' return end
        if planar(root.Position-r.origin).Magnitude>4 then r.failed='origem_mudou' return end
        for i=2,#points do if not galaxyFence.allowed(points[i].Position)then r.failed='rota_sai_Galaxy'return end end
        r.points=points
        r.blocked=r.path.Blocked:Connect(function(index)
            if eggRun.route==r and index>=r.index then r.failed='obstaculo' end
        end)
        eggRun.state='Indo ao ovo'
    end)
end
local function tickEgg()
    if not eggRun.active then return end
    local hum,root=avatarBody()
    if not hum then
        releaseEggPark()restoreEggFacing()disconnectEggWatch()
        releaseEggRoute()eggRun.target=nil eggRun.state='Aguardando personagem' return
    end
    if eggRun.parked and eggRun.parked.root~=root then releaseEggPark()restoreEggFacing()end
    local ownedPark=eggRun.parked and eggRun.parked.root==root
    if hum.Sit or hum.PlatformStand or root.Anchored or(hum.WalkSpeed<=0 and not ownedPark)then
        releaseEggPark()restoreEggFacing()releaseEggRoute()eggRun.state='Movimento indisponivel' return
    end
    if eggRun.route and eggRun.route.hum~=hum then
        releaseEggPark()restoreEggFacing()disconnectEggWatch()releaseEggRoute()eggRun.target=nil
    end
    if not galaxyFence.ready then
        releaseEggPark()releaseEggRoute()restoreEggFacing()eggRun.state='Marque o limite em Limite'return
    end
    if not galaxyFence.allowed(root.Position)then
        releaseEggPark()releaseEggRoute()eggRun.state='Voltando para Galaxy'return
    end
    if minePrep and not minePrep.ready then eggRun.state=minePrep.state return end
    if not eggRun.target and now>=eggRun.nextSearch then
        eggRun.nextSearch=now+.6
        selectEgg(root)
    end
    if not eggRun.target then brakeEgg(hum,root)restoreEggFacing()return end
    if eggRun.refreshWatch then watchEggTarget(eggRun.target)end
    local info=eggInfo(eggRun.target)
    if info.done then
        finishEgg(info.reason)
        selectEgg(root)
        if not eggRun.target then return end
        info=eggRun.info
    end
    if info.health~=eggRun.lastHealth then
        eggRun.lastHealth=info.health
        eggLog('EGG_VIDA '..eggRun.target.Name..'='..tostring(info.health))
    end
    eggRun.info=info
    eggRun.checkReach(info)
    if parkableEgg(hum,root,info)then
        parkEgg(hum,root,info)return
    end
    releaseEggPark()
    local route=eggRun.route
    if route and route.pending then
        if now-route.started>8 then finishEgg('calculo_expirou',10)end
        return
    end
    if route and route.failed then
        local reason=route.failed
        releaseEggRoute()
        if (eggRun.attempts or 0)>=2 then finishEgg(reason,10)return end
    end
    if not eggRun.route then
        if hum.FloorMaterial==Enum.Material.Air then eggRun.state='Aguardando o chao' return end
        planEggPath(hum,root,info)
    end
end
local function moveEgg(dt)
    if not alive or not eggRun.active then return end
    local hum,root=avatarBody()
    if not hum then return end
    if not galaxyFence.ready then brakeEgg(hum,root)return end
    local recovery=galaxyFence.recovery(root.Position)
    if recovery and not hum.Sit and not hum.PlatformStand and not root.Anchored then
        releaseEggPark()driveEgg(hum,root,recovery,0,dt)eggRun.state='Voltando para Galaxy'return
    end
    if minePrep and not minePrep.ready then brakeEgg(hum,root)return end
    if not eggRun.target or not eggRun.target:IsDescendantOf(workspace)then
        brakeEgg(hum,root)restoreEggFacing()return
    end
    local ownedPark=eggRun.parked and eggRun.parked.root==root
    if hum.Sit or hum.PlatformStand or root.Anchored or(hum.WalkSpeed<=0 and not ownedPark)then return end
    local info=eggRun.info
    if info and info.root==eggRun.target and not info.done and parkableEgg(hum,root,info)then
        parkEgg(hum,root,info)return
    end
    releaseEggPark()
    local r=eggRun.route
    if not r or r.pending or r.failed or not r.points or hum~=r.hum or root~=r.root then
        brakeEgg(hum,root)return
    end
    local point=r.points[r.index]
    if not point then r.failed='fim_rota'brakeEgg(hum,root)return end
    local grounded=hum.FloorMaterial~=Enum.Material.Air
    while r.index<#r.points and grounded do
        local delta=point.Position-root.Position
        local distance=planar(delta).Magnitude
        local previous=r.points[r.index-1]
        local segment=previous and planar(point.Position-previous.Position)
        local crossed=false
        if segment and segment.Magnitude>.01 then
            local fromEnd=planar(root.Position-point.Position)
            local along=fromEnd:Dot(segment.Unit)
            crossed=along>=0 and (fromEnd-segment.Unit*along).Magnitude<=2.75
        end
        if math.abs(delta.Y)>4.5 or not(distance<=1.25 or crossed)then break end
        r.index=r.index+1 r.best=math.huge r.stalled=0
        point=r.points[r.index]
    end
    if point.Action==Enum.PathWaypointAction.Custom then r.failed='acao_manual'brakeEgg(hum,root)return end
    local distance=planar(point.Position-root.Position).Magnitude
    if distance<r.best-.15 then r.best=distance r.stalled=0
    else r.stalled=r.stalled+dt if r.stalled>2.5 then r.failed='sem_progresso'brakeEgg(hum,root)return end end
    if grounded and point.Action==Enum.PathWaypointAction.Jump and r.jumped~=r.index then
        r.jumped=r.index hum.Jump=true
    end
    local cornerSpeed=0
    local nextPoint=r.points[r.index+1]
    local previous=r.points[r.index-1]
    if nextPoint and previous then
        local incoming=planar(point.Position-previous.Position)
        local outgoing=planar(nextPoint.Position-point.Position)
        if incoming.Magnitude>.01 and outgoing.Magnitude>.01 then
            cornerSpeed=hum.WalkSpeed*math.clamp((incoming.Unit:Dot(outgoing.Unit)+1)/2,.15,1)
        end
    end
    r.walking=true
    driveEgg(hum,root,point.Position,cornerSpeed,dt)
end
Run:BindToRenderStep(EGG_BIND,Enum.RenderPriority.Character.Value+1,function(dt)
    if not alive then return end
    if petTransit and petTransit.active then
        local ok,err=safe(petTransit.move,dt)
        if not ok then petTransit.fail('Erro de transporte: '..clean(err))end
    elseif petRun and petRun.active then
        local ok=safe(petRun.move,dt)
        if not ok then petRun.setEnabled(false)petRun.state='Erro de movimento'end
    elseif eggRun.active then
        local ok=safe(moveEgg,dt)
        if not ok then setEggActive(false)eggRun.state='Erro de movimento'end
    end
    if galaxyFence and galaxyFence.enforced()then
        local ok=safe(galaxyFence.guard,dt)
        if not ok then setEggActive(false)eggRun.state='Erro no limite'end
    end
end)

-- Linha horizontal A/B e o semiplano do ponto Dentro. Limita farm e aproximação ao pet.
galaxyFence={ready=false,margin=4}
do
    local keys={'CMGalaxyLimitA','CMGalaxyLimitB','CMGalaxyLimitInside'}
    local presetKey,presetId='CMGalaxyLimitPreset','GalaxyAB-2830-v1'
    local function vector(v)
        return v~=nil and type(typeof)=='function'and typeof(v)=='Vector3'
            and v.X==v.X and v.Y==v.Y and v.Z==v.Z
            and math.abs(v.X)<1e7 and math.abs(v.Y)<1e7 and math.abs(v.Z)<1e7
    end
    local function fmt(v)return v and string.format('Vector3.new(%.3f, %.3f, %.3f)',v.X,v.Y,v.Z)or 'nao marcado'end
    function galaxyFence.distance(position)
        return galaxyFence.ready and planar(position-galaxyFence.a):Dot(galaxyFence.normal)or -math.huge
    end
    function galaxyFence.allowed(position)return galaxyFence.ready and galaxyFence.distance(position)>=galaxyFence.margin-.01 end
    function galaxyFence.enforced()return galaxyFence.ready and not(petTransit and petTransit.active)and(eggRun.active or(petRun and petRun.active))end
    function galaxyFence.limit(position,motion,dt)
        if not galaxyFence.enforced()then return motion end
        local normal=galaxyFence.normal
        local outward=motion:Dot(normal)
        if outward>=0 then return motion end
        local allowance=math.max(0,galaxyFence.distance(position)-galaxyFence.margin)/math.max(dt*1.5,.035)
        return motion+normal*(math.max(outward,-allowance)-outward)
    end
    function galaxyFence.guard(dt)
        if not galaxyFence.enforced()then return end
        local hum,root=avatarBody()
        if not hum or root.Anchored or hum.Sit or hum.PlatformStand then return end
        local velocity=root.AssemblyLinearVelocity
        local safe=galaxyFence.limit(root.Position,planar(velocity),dt)
        root.AssemblyLinearVelocity=Vector3.new(safe.X,velocity.Y,safe.Z)
    end
    function galaxyFence.recovery(position)
        if not galaxyFence.ready or galaxyFence.distance(position)>=galaxyFence.margin-.01 then return end
        return position+galaxyFence.normal*(galaxyFence.margin+6-galaxyFence.distance(position))
    end
    function galaxyFence.draw()
        if galaxyFence.visual then galaxyFence.visual:Destroy()galaxyFence.visual=nil end
        if not galaxyFence.ready then return end
        local folder=ui('Folder',{Name='LimiteGalaxy'},effects)galaxyFence.visual=folder
        local a,b=galaxyFence.a,galaxyFence.b
        local mid=(a+b)*.5
        local y=mid.Y-2.8
        pcall(function()
            local params=RaycastParams.new()params.FilterType=Enum.RaycastFilterType.Exclude
            local ignored={effects}if me.Character then ignored[#ignored+1]=me.Character end
            params.FilterDescendantsInstances=ignored
            local hit=workspace:Raycast(mid+Vector3.new(0,15,0),Vector3.new(0,-100,0),params)
            if hit then y=hit.Position.Y+.12 end
        end)
        local direction=planar(b-a)
        local center=Vector3.new(mid.X,y,mid.Z)
        ui('Part',{Name='Linha',Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,
            Material=Enum.Material.Neon,Color=Color3.fromRGB(255,40,50),Transparency=.15,
            Size=Vector3.new(.22,.15,math.min(2048,direction.Magnitude)),
            CFrame=CFrame.lookAt(center,center+direction.Unit)},folder)
    end
    function galaxyFence.configure(a,b,inside,save)
        if not vector(a)or not vector(b)or not vector(inside)then return false,'Marque A, B e Dentro'end
        local along=planar(b-a)
        if along.Magnitude<5 then return false,'A e B precisam ficar a pelo menos 5 studs'end
        local normal=Vector3.new(-along.Z,0,along.X).Unit
        local side=planar(inside-a):Dot(normal)
        if math.abs(side)<2 then return false,'Marque Dentro a mais de 2 studs da linha'end
        if side<0 then normal=normal*-1 end
        galaxyFence.a,galaxyFence.b,galaxyFence.inside=a,b,inside
        galaxyFence.normal=normal galaxyFence.ready=true
        if save then playerGui:SetAttribute(keys[1],a)playerGui:SetAttribute(keys[2],b)playerGui:SetAttribute(keys[3],inside)end
        galaxyFence.draw()
        return true,'Limite aplicado · margem de 4 studs'
    end
    function galaxyFence.clear()
        galaxyFence.ready=false galaxyFence.a=nil galaxyFence.b=nil galaxyFence.inside=nil
        for _,key in ipairs(keys)do playerGui:SetAttribute(key,nil)end
        galaxyFence.draw()
    end
    function galaxyFence.report()
        local _,root=avatarBody()
        local distance=root and galaxyFence.ready and string.format('%.3f',galaxyFence.distance(root.Position))or 'NA'
        return {'-- GALAXY | LIMITE V1 --','Marcado='..tostring(galaxyFence.ready)..' margem='..galaxyFence.margin,
            'Distancia_assinada='..distance..' personagem='..fmt(root and root.Position),
            'A='..fmt(galaxyFence.a),'B='..fmt(galaxyFence.b),'Dentro='..fmt(galaxyFence.inside),
            'O lado de Dentro e Galaxy. Auto Egg aguarda este limite antes de andar.',
            'A linha e infinita em X/Z; o trecho vermelho representa A/B. Guardado neste cliente.'}
    end
    if playerGui:GetAttribute(presetKey)~=presetId then
        -- Os dois pontos Dentro enviados ficam neste lado. A referência distante é (-3556.009, 0.424, 73.899).
        local ok=galaxyFence.configure(Vector3.new(-2830.277,3.150,79.582),
            Vector3.new(-2829.811,3.150,-40.648),Vector3.new(-2839.052,3.150,-47.196),true)
        if ok then playerGui:SetAttribute(presetKey,presetId)end
    else
        galaxyFence.configure(playerGui:GetAttribute(keys[1]),playerGui:GetAttribute(keys[2]),playerGui:GetAttribute(keys[3]),false)
    end
end

-- Interação normal: alcance/visada, HoldDuration original e confirmação local de posse.
petPickup={state='Aguardando',attempts=0,triggered=0}
do
    local function tools()
        local set={}
        for _,parent in pairs({me.Character,me:FindFirstChildOfClass('Backpack')})do
            for _,tool in ipairs(parent:GetChildren())do if tool:IsA('Tool')then set[tool]=true end end
        end
        return set
    end
    local function release(s)
        if not s or not s.held then return end s.held=false
        local ok,err=pcall(function()s.prompt:InputHoldEnd()end)
        if not ok then log('COLETA_HOLD_END '..clean(err))end
    end
    function petPickup.reset(reason)
        release(petPickup.pending)petPickup.pending=nil
        if reason then petPickup.state=reason end
    end
    local function anchor(prompt)
        local p=prompt and prompt.Parent
        if not p then return end
        if p:IsA('Attachment')then
            local ok,pos=pcall(function()return p.WorldPosition end)
            if ok and pos then return pos end
        end
        if p:IsA('BasePart')then return p.Position end
        local part=p:FindFirstAncestorWhichIsA('BasePart')
        return part and part.Position
    end
    local function visible(s,root,position)
        if not s.prompt.RequiresLineOfSight then return true end
        local camera=workspace.CurrentCamera
        local origin=camera and camera.CFrame and camera.CFrame.Position or root.Position
        if (position-origin).Magnitude<.05 then return true end
        local params=RaycastParams.new()params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={me.Character,effects}
        local hit=workspace:Raycast(origin,position-origin,params)
        return not hit or(hit.Instance and(hit.Instance==s.target or hit.Instance:IsDescendantOf(s.target)))
    end
    function petPickup.attached(target,hum)
        local character=me.Character
        if not character then return false end
        if target:IsDescendantOf(character)then return true end
        local seat=hum and hum.SeatPart
        if seat and seat:IsDescendantOf(target)then return true end
        for _,scope in ipairs({character,target})do
            for i,joint in ipairs(scope:GetDescendants())do
                if i>300 then break end
                if joint:IsA('WeldConstraint')or joint:IsA('JointInstance')then
                    local a,b=joint.Part0,joint.Part1
                    if a and b and((a:IsDescendantOf(character)and b:IsDescendantOf(target))
                        or(b:IsDescendantOf(character)and a:IsDescendantOf(target)))then return true end
                end
            end
        end
        return false
    end
    local function receipt(s,hum)
        local character=me.Character
        if character and s.target:IsDescendantOf(character)then return 'Modelo no personagem',nil end
        local seat=hum.SeatPart
        if seat and seat:IsDescendantOf(s.target)then return 'Montado no pet'end
        if petPickup.attached(s.target,hum)then return 'Pet ligado ao personagem'end
        local bag=me:FindFirstChildOfClass('Backpack')
        if bag and s.target:IsDescendantOf(bag)then return 'Modelo na mochila'end
        for tool in pairs(tools())do
            local name=normalize(tool.Name)
            if not s.before[tool]and(name==s.name or name==s.rootName)then return 'Nova Tool: '..tool.Name,tool end
        end
    end
    function petPickup.start(data)
        if petPickup.pending then return end
        local prompt=data and data.prompt
        if not prompt or not prompt:IsA('ProximityPrompt')then petPickup.state='Aguardando AnimalPickup'return end
        local duration=math.max(0,prompt.HoldDuration)
        petPickup.pending={target=petRun.target,prompt=prompt,before=tools(),name=normalize(data.name),
            rootName=normalize(petRun.target.Name),duration=duration,next=now,expires=now+math.max(10,duration*3+8),attempts=0}
        petPickup.receipt=nil petPickup.cargo=nil petPickup.state='Preparando interação'petPickup.targetName=data.name petPickup.duration=duration
    end
    function petPickup.owned(cargo,hum)
        if not cargo then return false end
        local character=me.Character local bag=me:FindFirstChildOfClass('Backpack')
        local function inHand(obj)return obj and((character and obj:IsDescendantOf(character))or(bag and obj:IsDescendantOf(bag)))end
        return inHand(cargo.item)or inHand(cargo.model)or(cargo.model and petPickup.attached(cargo.model,hum))or false
    end
    function petPickup.poll(hum,root,allowStart)
        local s=petPickup.pending if not s then return end
        local owned,item=receipt(s,hum)
        if owned then
            release(s)petPickup.receipt=owned petPickup.state='Coleta confirmada no cliente'
            petPickup.cargo={model=s.target,item=item,character=me.Character}
            petPickup.pending=nil return 'confirmed',owned
        end
        if now>s.expires then release(s)petPickup.state='Coleta sem confirmação'return 'failed',petPickup.state end
        if s.held and now+1e-6>=s.ends then release(s)s.next=now+1.5 end
        local world=workspace:FindFirstChild('WorldAnimals')
        if not world or not s.target:IsDescendantOf(world)then
            release(s)
            if s.attempts==0 or now>(s.ends or now)+2.5 then
                petPickup.state='Pet saiu do mapa sem confirmar posse'return 'failed',petPickup.state
            end
            petPickup.state='Aguardando confirmação de posse'return 'waiting'
        end
        if allowStart==false then release(s)petPickup.state='Voltando para Galaxy'return 'waiting'end
        local position=anchor(s.prompt)
        if not position or not s.prompt:IsDescendantOf(s.target)then
            release(s)petPickup.state='Aguardando interação do pet'return 'waiting'
        end
        local distance=(root.Position-position).Magnitude
        petPickup.distance=distance
        if distance>math.max(0,s.prompt.MaxActivationDistance-.1)then
            release(s)petPickup.state='Aproximando do alcance do Ride'return 'approach'
        end
        if not visible(s,root,position)then release(s)petPickup.state='Ride bloqueado por obstáculo'return 'waiting'end
        if s.held then petPickup.state='Segurando Ride'return 'holding'end
        if s.triggered then
            if now>(s.ends or now)+3 then petPickup.state='Ride acionado, posse sem confirmação'return 'failed',petPickup.state end
            petPickup.state='Ride acionado · aguardando posse'return 'waiting'
        end
        if now<s.next then petPickup.state='Aguardando coleta'return 'waiting'end
        if not s.prompt.Enabled then petPickup.state='Aguardando Ride habilitado'return 'waiting'end
        if s.attempts>=3 then petPickup.state='Ride sem confirmação de coleta'return 'failed',petPickup.state end
        s.attempts=s.attempts+1 petPickup.attempts=petPickup.attempts+1
        s.held=true s.ends=now+s.duration+.08
        local ok,err=pcall(function()s.prompt:InputHoldBegin()end)
        if not ok then release(s)petPickup.state='Interação recusada: '..clean(err)return 'failed',petPickup.state end
        petPickup.state='Segurando Ride'return 'holding'
    end
    connect(Prompts.PromptTriggered,function(prompt,player)
        local s=petPickup.pending
        if s and prompt==s.prompt and(player==me or player==nil)then s.triggered=true petPickup.triggered=petPickup.triggered+1 end
    end)
    function petPickup.report()
        return {'-- COLETA | RIDE --','Estado='..petPickup.state..' alvo='..tostring(petPickup.targetName),
            'HoldDuration='..tostring(petPickup.duration)..' distancia='..tostring(petPickup.distance),
            'Tentativas='..petPickup.attempts..' Triggered_observados='..petPickup.triggered..' posse='..tostring(petPickup.receipt),
            'Espera HoldDuration nativo. Nao muda Enabled, alcance ou visada. Triggered sozinho nao confirma posse.'}
    end
end

-- Etapa 1: pausa o Auto Egg, anda até o pet qualificado e para sem ancorar.
petRun={enabled=false,active=false,token=0,nextSearch=0,attempts=0,skips=setmetatable({},{__mode='k'}),trace={},state='Desligado'}
do
    local function trace(text)
        if #petRun.trace>=40 then table.remove(petRun.trace,1)end
        petRun.trace[#petRun.trace+1]=string.format('+%.2f %s',now,clean(text))
    end
    local function releaseRoute()
        petRun.token=petRun.token+1
        local route=petRun.route petRun.route=nil
        if not route then return end
        if route.blocked then route.blocked:Disconnect()end
        if route.walking and route.hum.Parent then route.hum:Move(Vector3.zero,false)end
        if route.path and not route.pending then route.path:Destroy()end
    end
    local function stop(reason,skip)
        if petPickup then petPickup.reset(reason)end
        local wasActive=petRun.active
        if skip and petRun.target then petRun.skips[petRun.target]=now+15 end
        releaseRoute()
        petRun.active=false petRun.target=nil petRun.info=nil petRun.arrived=false petRun.attempts=0
        if wasActive then
            local hum,root=avatarBody()
            if hum and root then brakeEgg(hum,root)end
            restoreEggFacing()
        end
        petRun.state=reason
        trace(reason)
    end
    function petRun.setEnabled(value)
        if petTransit and petTransit.active then petTransit.cancel('Interrompido pelo jogador')end
        petRun.enabled=value petRun.carrying=false petRun.collectedName=nil
        stop(value and 'Aguardando pet' or 'Desligado')
        petRun.nextSearch=now
        if petRun.button then petRun.button.Text=value and 'Ir ao Pet ON'or 'Ir ao Pet OFF'end
    end
    petRun.abort=stop
    function petRun.recover(model,name,income)
        stop('Recuperando o mesmo pet')
        petRun.enabled=true petRun.carrying=false petRun.target=model petRun.name=name petRun.income=income
        petRun.active=true petRun.arrived=false petRun.attempts=0 petRun.checkAt=now
    end
    local function worldPet(root)
        local folder=workspace:FindFirstChild('WorldAnimals')
        return folder and root and root:IsDescendantOf(folder)and not inBase(root)
    end
    local function choose()
        local folder=workspace:FindFirstChild('WorldAnimals')
        if not folder then petRun.state='Aguardando WorldAnimals'return end
        local best,data
        for _,root in ipairs(folder:GetChildren())do
            if (root:IsA('Model')or root:IsA('BasePart'))and(not petRun.skips[root]or petRun.skips[root]<=now)then
                local ok,info=safe(read,root)
                if ok and info.confirmed and galaxyFence.allowed(info.cf.Position)and not petPickup.attached(root,avatarBody())and(not data or info.income>data.income)then best,data=root,info end
            end
        end
        if not best then petRun.state='Aguardando pet ≥ '..rateText(minimum)return end
        petRun.eggWasActive=eggRun.active
        if eggRun.active then setEggActive(false)end
        petRun.target=best petRun.active=true petRun.arrived=false petRun.attempts=0
        petRun.info={root=best,cf=data.cf,size=data.size,done=false}
        petRun.income=data.income petRun.name=data.name
        petRun.state='Indo ao pet'
        trace('PET_ALVO '..path(best)..' valor='..rateText(data.income)..' AutoEgg_pausado='..tostring(petRun.eggWasActive))
    end
local function planPetPath(hum,root,info)
    releaseRoute()
    brakeEgg(hum,root)
    petRun.attempts=(petRun.attempts or 0)+1
    local _,point=eggGeometry(info,root.Position)
    if not(petTransit and petTransit.recovering)and not galaxyFence.allowed(point)then stop('Aproximação do pet fora da Galaxy',true)return end
    local goal=Vector3.new(point.X,info.cf.Position.Y-info.size.Y/2+1,point.Z)
    pcall(function()
        local params=RaycastParams.new()
        params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={me.Character,info.root,effects}
        local origin=Vector3.new(point.X,info.cf.Position.Y+info.size.Y/2+12,point.Z)
        local hit=workspace:Raycast(origin,Vector3.new(0,-180,0),params)
        if hit then goal=hit.Position+Vector3.new(0,1,0)end
    end)
    local r={hum=hum,root=root,target=petRun.target,origin=root.Position,pending=true,started=now,best=math.huge,stalled=0,index=2}
    local token=petRun.token
    petRun.route=r petRun.state='Calculando rota'
    task.defer(function()
        local ok,points=pcall(function()
            r.path=Paths:CreatePath({AgentRadius=2,AgentHeight=5,WaypointSpacing=4,
                AgentCanJump=hum:GetStateEnabled(Enum.HumanoidStateType.Jumping)})
            r.path:ComputeAsync(root.Position,goal)
            if r.path.Status==Enum.PathStatus.Success then return r.path:GetWaypoints()end
        end)
        r.pending=false
        if not alive or not petRun.active or petRun.route~=r or token~=petRun.token then
            if r.path then r.path:Destroy()end
            return
        end
        if not ok or not points or #points<2 then r.failed='sem_rota' return end
        if planar(root.Position-r.origin).Magnitude>4 then r.failed='origem_mudou' return end
        for i=2,#points do if not(petTransit and petTransit.recovering)and not galaxyFence.allowed(points[i].Position)then r.failed='rota_sai_Galaxy'return end end
        r.points=points
        r.blocked=r.path.Blocked:Connect(function(index)
            if petRun.route==r and index>=r.index then r.failed='obstaculo' end
        end)
        petRun.state='Indo ao pet'
    end)
end

    function petRun.tick()
        if not petRun.enabled then return end
        if petTransit and petTransit.active and not petTransit.recovering then return end
        if petRun.carrying then
            if petTransit then petTransit.monitorManual()end
            if petRun.carrying then petRun.state='Pet coletado · na mão'end
            return
        end
        if not galaxyFence.ready then petRun.state='Marque o limite em Limite'return end
        local hum,root=avatarBody()
        if not hum then
            if petRun.active then stop('Aguardando personagem')else petRun.state='Aguardando personagem'end
            return
        end
        if not petRun.active then
            if not galaxyFence.allowed(root.Position)then petRun.state='Volte para Galaxy ou ligue Auto Egg'return end
            if now>=petRun.nextSearch then petRun.nextSearch=now+.15 choose()end
            return
        end
        if petPickup.pending then
            local result,message=petPickup.poll(hum,root,(petTransit and petTransit.recovering)or galaxyFence.allowed(root.Position))
            if result=='confirmed'then
                local name,income=petRun.name,petRun.income
                local cargo=petPickup.cargo
                stop('Pet coletado · '..message)
                petRun.carrying=true petRun.collectedName=name
                if petTransit then petTransit.begin(cargo,name,income)end
                trace('COLETA_CONFIRMADA '..tostring(name)..' '..message)return
            elseif result=='failed'then
                stop(message,true)petRun.enabled=false
                if petTransit and petTransit.recovering then petTransit.fail(message)end
                if petRun.button then petRun.button.Text='Ir ao Pet OFF'end
                return
            elseif result=='approach'then petRun.arrived=false
            elseif not worldPet(petRun.target)then petRun.state=petPickup.state return end
        end
        if not(petTransit and petTransit.recovering)and not galaxyFence.allowed(root.Position)then releaseRoute()petRun.state='Voltando para Galaxy'return end
        if now<(petRun.checkAt or 0)then return end
        petRun.checkAt=now+.10
        if not worldPet(petRun.target)then stop('Pet saiu do mapa')return end
        local ok,data=safe(read,petRun.target)
        if not ok or(not data.confirmed and not(petTransit and petTransit.recovering))then stop('Pet deixou de atender ao filtro')return end
        petRun.info={root=petRun.target,cf=data.cf,size=data.size,done=false}
        petRun.income=data.income
        if hum.Sit or hum.PlatformStand or root.Anchored or hum.WalkSpeed<=0 then
            releaseRoute()restoreEggFacing()petRun.state='Movimento indisponível'return
        end
        if petRun.route and(petRun.route.hum~=hum or petRun.route.root~=root)then releaseRoute()restoreEggFacing()end
        if petRun.arrived then
            petPickup.start(data)
            if petPickup.pending then petPickup.poll(hum,root)petRun.state=petPickup.state
            else petRun.state='Chegou ao pet · aguardando Ride'end
            return
        end
        local route=petRun.route
        if route and route.pending then
            if now-route.started>8 then stop('Cálculo de rota expirou',true)end
            return
        end
        if route and route.failed then
            local reason=route.failed releaseRoute()
            if petRun.attempts>=2 then stop('Rota indisponível: '..reason,true)return end
        end
        if petRun.route and petRun.planCenter and planar(data.cf.Position-petRun.planCenter).Magnitude>4 then releaseRoute()end
        if not petRun.route and hum.FloorMaterial~=Enum.Material.Air then
            petRun.planCenter=data.cf.Position
            planPetPath(hum,root,petRun.info)
        end
    end
    function petRun.move(dt)
        if not alive or not petRun.active then return end
        local hum,root=avatarBody()
        if not hum then return end
        local recovery=not(petTransit and petTransit.recovering)and galaxyFence.recovery(root.Position)
        if recovery and not hum.Sit and not hum.PlatformStand and not root.Anchored then
            driveEgg(hum,root,recovery,0,dt)petRun.state='Voltando para Galaxy'return
        end
        if not worldPet(petRun.target)then brakeEgg(hum,root)return end
        if hum.Sit or hum.PlatformStand or root.Anchored or hum.WalkSpeed<=0 then return end
        local info=petRun.info
        if not info then brakeEgg(hum,root)return end
        local near,_,gap,vertical=eggGeometry(info,root.Position)
        local arrived=(near and hum.FloorMaterial~=Enum.Material.Air)
            or(petRun.arrived and vertical and gap>=EGG_MIN_GAP and gap<=EGG_STANDOFF+2)
        if arrived then
            if not petRun.arrived then trace('CHEGOU '..path(petRun.target))end
            petRun.arrived=true releaseRoute()
            brakeEgg(hum,root)faceEgg(hum,root,info.cf.Position)
            petRun.state=petPickup.pending and petPickup.state or 'Chegou ao pet · aguardando Ride'
            return
        end
        petRun.arrived=false
    local r=petRun.route
    if not r or r.pending or r.failed or not r.points or hum~=r.hum or root~=r.root then
        brakeEgg(hum,root)return
    end
    local point=r.points[r.index]
    if not point then r.failed='fim_rota'brakeEgg(hum,root)return end
    local grounded=hum.FloorMaterial~=Enum.Material.Air
    while r.index<#r.points and grounded do
        local delta=point.Position-root.Position
        local distance=planar(delta).Magnitude
        local previous=r.points[r.index-1]
        local segment=previous and planar(point.Position-previous.Position)
        local crossed=false
        if segment and segment.Magnitude>.01 then
            local fromEnd=planar(root.Position-point.Position)
            local along=fromEnd:Dot(segment.Unit)
            crossed=along>=0 and (fromEnd-segment.Unit*along).Magnitude<=2.75
        end
        if math.abs(delta.Y)>4.5 or not(distance<=1.25 or crossed)then break end
        r.index=r.index+1 r.best=math.huge r.stalled=0
        point=r.points[r.index]
    end
    if point.Action==Enum.PathWaypointAction.Custom then r.failed='acao_manual'brakeEgg(hum,root)return end
    local distance=planar(point.Position-root.Position).Magnitude
    if distance<r.best-.15 then r.best=distance r.stalled=0
    else r.stalled=r.stalled+dt if r.stalled>2.5 then r.failed='sem_progresso'brakeEgg(hum,root)return end end
    if grounded and point.Action==Enum.PathWaypointAction.Jump and r.jumped~=r.index then
        r.jumped=r.index hum.Jump=true
    end
    local cornerSpeed=0
    local nextPoint=r.points[r.index+1]
    local previous=r.points[r.index-1]
    if nextPoint and previous then
        local incoming=planar(point.Position-previous.Position)
        local outgoing=planar(nextPoint.Position-point.Position)
        if incoming.Magnitude>.01 and outgoing.Magnitude>.01 then
            cornerSpeed=hum.WalkSpeed*math.clamp((incoming.Unit:Dot(outgoing.Unit)+1)/2,.15,1)
        end
    end
    r.walking=true
    driveEgg(hum,root,point.Position,cornerSpeed,dt)
end
    function petRun.report()
        local out={'-- IR AO PET | COLETA --',
            'Ativo='..tostring(petRun.enabled)..' andando='..tostring(petRun.active)..' estado='..petRun.state,
            'Alvo='..(petRun.target and path(petRun.target)or 'nenhum')..' valor='..rateText((petRun.active or petRun.carrying)and petRun.income or nil),
            'Maior valor entre os pets de WorldAnimals no lado Galaxy e dentro dos filtros. Bases excluidas.',
            'Freio horizontal sem Anchored. Coleta confirmada='..tostring(petRun.carrying)..' pet='..tostring(petRun.collectedName)}
        for _,line in ipairs(petRun.trace)do out[#out+1]=line end
        return out
    end
end

-- Pontos da rota e leitura passiva de AKZ/coleta/entrega antes de automatizar o transporte.
routeDiag={enabled=false,recording=false,trace={},candidates={},state='Desligado',straight=true,radius=40}
do
    local exitKey,safeKey,straightKey='CMGalaxyRouteExit','CMGalaxyRouteSafe','CMGalaxyRouteStraight'
    local nextScan,nextRead,nextNpc=0,0,0
    local target,tool,toolBaseline,signature,lastHP,lastPosition,lastNpcPosition,lastNpcAt,nearSafe
    local ids,nextId=setmetatable({},{__mode='k'}),0
    local function identity(obj)
        if not ids[obj]then nextId=nextId+1 ids[obj]=nextId end
        return '#'..ids[obj]..' '..path(obj)
    end
    local function vector(v)
        return type(typeof)=='function'and typeof(v)=='Vector3'and v.X==v.X and v.Y==v.Y and v.Z==v.Z
            and math.abs(v.X)<1e7 and math.abs(v.Y)<1e7 and math.abs(v.Z)<1e7
    end
    local function fmt(v)return v and string.format('Vector3.new(%.3f, %.3f, %.3f)',v.X,v.Y,v.Z)or 'nao marcado'end
    local function add(text)
        if not routeDiag.recording then return end
        if #routeDiag.trace>=340 then table.remove(routeDiag.trace,1)end
        routeDiag.trace[#routeDiag.trace+1]=string.format('+%.2f %s',now-(routeDiag.started or now),tostring(text):sub(1,800))
    end
    local function inventory()
        local set={}
        for _,parent in pairs({me.Character,me:FindFirstChildOfClass('Backpack')})do
            for _,item in ipairs(parent:GetChildren())do if item:IsA('Tool')then set[item]=true end end
        end
        return set
    end
    function routeDiag.apply(a,b,straight,save)
        if not vector(a)or not vector(b)then return false,'Marque Saída e Safe'end
        local delta=planar(b-a)
        if delta.Magnitude<10 then return false,'Separe os pontos por pelo menos 10 studs'end
        if not galaxyFence.allowed(a)then return false,'Saída deve ficar dentro da Galaxy'end
        if galaxyFence.allowed(b)then return false,'Safe deve ficar fora da Galaxy'end
        routeDiag.exit,routeDiag.safe,routeDiag.straight=a,b,straight~=false
        routeDiag.axis=math.abs(delta.X)>=math.abs(delta.Z)and 'X'or 'Z'
        routeDiag.aligned=not routeDiag.straight and b or(routeDiag.axis=='X'and Vector3.new(b.X,b.Y,a.Z)or Vector3.new(a.X,b.Y,b.Z))
        routeDiag.ready=true
        if save then playerGui:SetAttribute(exitKey,a)playerGui:SetAttribute(safeKey,b)playerGui:SetAttribute(straightKey,routeDiag.straight)end
        return true,'Pontos guardados'
    end
    function routeDiag.clear()
        routeDiag.ready=false routeDiag.exit=nil routeDiag.safe=nil routeDiag.aligned=nil
        playerGui:SetAttribute(exitKey,nil)playerGui:SetAttribute(safeKey,nil)playerGui:SetAttribute(straightKey,nil)
    end
    function routeDiag.setEnabled(value)
        routeDiag.enabled=value nextScan=0
        if not value and routeDiag.markers then routeDiag.markers:Destroy()routeDiag.markers=nil end
        if routeDiag.refresh then routeDiag.refresh()end
    end
    function routeDiag.tracking()
        return routeDiag.enabled or(petTransit and petTransit.active and petTransit.phase~='RETURN')
    end
    local function findNpc()
        local node=workspace
        for _,name in ipairs({'Zones','Zones','Galaxy','Akz'})do node=node and node:FindFirstChild(name)end
        local cf=node and compact(node)
        if not cf then node=nil end
        if node~=routeDiag.npc then add('AKZ_SELECIONADO '..(node and path(node)or 'nenhum'))end
        routeDiag.npc=node routeDiag.candidates={}
        if node then routeDiag.candidates[1]=path(node)..' Humanoid='..tostring(node:FindFirstChildOfClass('Humanoid')~=nil)..' pos='..fmt(cf.Position)end
        if not routeDiag.recording then routeDiag.state=node and 'AKZ encontrado'or 'AKZ não encontrado'end
        if routeDiag.refresh then routeDiag.refresh()end
    end
    function routeDiag.getNpc()
        if not routeDiag.npc or not routeDiag.npc:IsDescendantOf(workspace)then findNpc()end
        return routeDiag.npc
    end
    local function visual()
        local npc=routeDiag.npc
        if not routeDiag.tracking()or not npc or not npc:IsDescendantOf(workspace)then
            if routeDiag.markers then routeDiag.markers:Destroy()routeDiag.markers=nil end
            return
        end
        local cf,size=compact(npc)if not cf then return end
        if not routeDiag.markers then
            local folder=ui('Folder',{Name='AKZ_Debug'},effects)routeDiag.markers=folder
            routeDiag.anchor=ui('Part',{Name='CaixaVisual',Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,
                Transparency=1,Size=size,CFrame=cf},folder)
            ui('SelectionBox',{Adornee=routeDiag.anchor,LineThickness=.06,Color3=Color3.fromRGB(255,45,55),SurfaceTransparency=1},folder)
            routeDiag.ring={}
            for i=1,32 do
                local a=(i-1)*math.pi*2/32 local b=i*math.pi*2/32
                local p=Vector3.new(math.cos(a)*routeDiag.radius,0,math.sin(a)*routeDiag.radius)
                local q=Vector3.new(math.cos(b)*routeDiag.radius,0,math.sin(b)*routeDiag.radius)
                local line=ui('Part',{Name='Halo_'..i,Anchored=true,CanCollide=false,CanTouch=false,CanQuery=false,
                    Material=Enum.Material.Neon,Color=Color3.fromRGB(255,40,50),Transparency=.15,
                    Size=Vector3.new(.2,.15,(q-p).Magnitude)},folder)
                routeDiag.ring[i]={part=line,a=p,b=q}
            end
        end
        routeDiag.anchor.CFrame=cf routeDiag.anchor.Size=size
        local center=Vector3.new(cf.Position.X,cf.Position.Y-size.Y/2+.18,cf.Position.Z)
        for _,line in ipairs(routeDiag.ring)do
            local a,b=center+line.a,center+line.b
            line.part.CFrame=CFrame.lookAt((a+b)*.5,b)
        end
    end
    local function snapshot(hum,root)
        local present=inventory()local parts={}
        if target then
            local key=normalize(target.Name)
            for item in pairs(present)do
                if not toolBaseline[item]and normalize(item.Name)==key then tool=item end
            end
            local attached=petPickup.attached(target,hum)
            parts[#parts+1]='PET='..identity(target)..' ligado='..tostring(attached)
            if tool then parts[#parts+1]='TOOL_PET='..identity(tool)..' presente='..tostring(present[tool]==true)end
            local bases,worlds={},{}
            for _,obj in ipairs(roots)do
                if obj.Parent and normalize(obj.Name)==key then
                    if inBase(obj)and #bases<8 then bases[#bases+1]=identity(obj)end
                    local world=workspace:FindFirstChild('WorldAnimals')
                    if world and obj:IsDescendantOf(world)and #worlds<8 then
                        local cf=compact(obj)
                        worlds[#worlds+1]=identity(obj)..(obj==target and attached and ' carregado'or ' pos='..fmt(cf and cf.Position))
                    end
                end
            end
            table.sort(bases)table.sort(worlds)
            parts[#parts+1]='BASES='..table.concat(bases,' | ')
            parts[#parts+1]='MAPA='..table.concat(worlds,' | ')
        end
        local newTools={}
        for item in pairs(present)do if not toolBaseline[item]and #newTools<24 then newTools[#newTools+1]=identity(item)end end
        table.sort(newTools)parts[#parts+1]='NOVAS_TOOLS='..table.concat(newTools,' | ')
        local equipped={}
        for item in pairs(present)do if item.Parent==me.Character then equipped[#equipped+1]=item.Name end end table.sort(equipped)
        parts[#parts+1]='EQUIP='..table.concat(equipped,',')
        parts[#parts+1]='Seat='..(hum.SeatPart and path(hum.SeatPart)or 'nil')..' Sit='..tostring(hum.Sit)
        local nextSignature=table.concat(parts,'\n')
        if nextSignature~=signature then signature=nextSignature add('ESTADO '..nextSignature)end
        if lastHP and hum.Health<lastHP then add(string.format('DANO %.1f->%.1f pos=%s',lastHP,hum.Health,fmt(root.Position)))end
        if lastPosition and planar(root.Position-lastPosition).Magnitude>20 then add('SALTO_POSICAO '..fmt(lastPosition)..' -> '..fmt(root.Position))end
        lastHP,lastPosition=hum.Health,root.Position
        if routeDiag.aligned then
            local distance=planar(root.Position-routeDiag.aligned).Magnitude
            local near=distance<=8 and math.abs(root.Position.Y-routeDiag.aligned.Y)<=10
            if near~=nearSafe then nearSafe=near add((near and 'ENTROU_SAFE_MARCADA 'or 'SAIU_SAFE_MARCADA ')..'d='..string.format('%.2f',distance))end
        end
    end
    function routeDiag.record()
        if routeDiag.recording then routeDiag.recording=false routeDiag.state='Parado'if routeDiag.refresh then routeDiag.refresh()end return end
        routeDiag.trace={}routeDiag.started=now routeDiag.expires=now+90 routeDiag.recording=true
        routeDiag.state='Gravando'routeDiag.setEnabled(true)
        target=petRun.target tool=nil toolBaseline=inventory()signature=nil lastHP=nil lastPosition=nil nearSafe=nil
        lastNpcPosition=nil lastNpcAt=nil nextRead=0 nextNpc=0
        add('INICIO personagem='..(me.Character and path(me.Character)or 'nil'))
        for item in pairs(toolBaseline)do add('TOOL_INICIAL '..identity(item))end
        if routeDiag.refresh then routeDiag.refresh()end
    end
    function routeDiag.tick()
        if not routeDiag.tracking()and not routeDiag.recording then return end
        if now>=nextScan then nextScan=now+3 findNpc()end
        if not routeDiag.recording then return end
        if now>=routeDiag.expires then routeDiag.recording=false routeDiag.state='Tempo encerrado'if routeDiag.refresh then routeDiag.refresh()end return end
        local hum,root=avatarBody()
        if not hum then add('SEM_PERSONAGEM_VIVO')routeDiag.recording=false routeDiag.state='Personagem indisponível'if routeDiag.refresh then routeDiag.refresh()end return end
        if not target and petRun.target then target=petRun.target signature=nil add('ALVO_AUTO '..identity(target))end
        if now>=nextRead then nextRead=now+.2 snapshot(hum,root)end
        if now>=nextNpc then
            nextNpc=now+.5
            local cf=routeDiag.npc and compact(routeDiag.npc)
            if cf then
                local velocity=lastNpcPosition and lastNpcAt and planar(cf.Position-lastNpcPosition)*(1/math.max(.01,now-lastNpcAt))or Vector3.zero
                add('AKZ pos='..fmt(cf.Position)..' v_medida='..fmt(velocity)..' eu='..fmt(root.Position)..' distancia='..string.format('%.1f',(cf.Position-root.Position).Magnitude))
                lastNpcPosition,lastNpcAt=cf.Position,now
            end
        end
    end
    local function observePrompt(prompt,player,kind)
        if not routeDiag.recording or(player~=nil and player~=me)or prompt.Name~='AnimalPickup'then return end
        local obj=rootOf(prompt)
        if obj and inBase(obj)then return end
        if obj then target=obj tool=nil signature=nil end
        add(kind..' '..(obj and identity(obj)or target and identity(target)or 'alvo removido')
            ..' prompt='..path(prompt)..' nome='..clean(prompt.ObjectText)..' hold='..tostring(prompt.HoldDuration))
    end
    connect(Prompts.PromptButtonHoldBegan,function(prompt,player)observePrompt(prompt,player,'RIDE_INICIO')end)
    connect(Prompts.PromptTriggered,function(prompt,player)observePrompt(prompt,player,'RIDE')end)
    connect(Run.RenderStepped,function()safe(visual)end)
    function routeDiag.report()
        local out={'CM GALAXY ROTA DBG V1 | BUILD='..BUILD..' | PlaceId='..game.PlaceId,
            'Saida='..fmt(routeDiag.exit),'Safe_marcada='..fmt(routeDiag.safe),'Safe_reta='..fmt(routeDiag.aligned),
            'Reto='..tostring(routeDiag.straight)..' eixo='..tostring(routeDiag.axis)..' pontos_prontos='..tostring(routeDiag.ready==true),
            'AKZ='..(routeDiag.npc and path(routeDiag.npc)or 'nao encontrado')..' estado='..routeDiag.state,
            'Gravador passivo; transporte usa movimento normal. Halo AKZ=40 studs. Entrega observa fim da posse perto da Safe.',
            '-- CANDIDATOS AKZ --'}
        for _,line in ipairs(routeDiag.candidates)do out[#out+1]=line end
        out[#out+1]='-- GRAVACAO --'
        for _,line in ipairs(routeDiag.trace)do out[#out+1]=line end
        if petTransit and petTransit.report then for _,line in ipairs(petTransit.report())do out[#out+1]=line end end
        return table.concat(out,'\n')
    end
    function routeDiag.close()routeDiag.recording=false routeDiag.setEnabled(false)end
    routeDiag.apply(playerGui:GetAttribute(exitKey),playerGui:GetAttribute(safeKey),playerGui:GetAttribute(straightKey),false)
    if not routeDiag.ready then
        routeDiag.apply(Vector3.new(-2984.795,3.150,-33.710),Vector3.new(-348.286,3.143,-41.428),true,true)
    end
end

-- Transporte normal, posse local e recuperação do mesmo pet. Sem teleporte ou alteração de colisões.
petTransit={enabled=playerGui:GetAttribute('CMGalaxyDeliverEnabled')~=false,active=false,recovering=false,
    phase='IDLE',trace={},delivered=0,recoveries=0,state='Aguardando coleta'}
do
    local npcRef,npcPosition,npcAt,npcVelocity
    local manualLost,nextSteer,steer,evadeSide=0,0,nil,nil
    local lastRoot,motionAt
    local function trace(text)
        if #petTransit.trace>=90 then table.remove(petTransit.trace,1)end
        petTransit.trace[#petTransit.trace+1]=string.format('+%.2f %s',now,clean(text))
    end
    local function phase(value,message)
        petTransit.phase=value petTransit.recovering=value=='RECOVER'
        petTransit.state=message petRun.state=message nextSteer=0 steer=nil
        trace(value..' '..message)
    end
    local function body()
        local hum,root=avatarBody()
        if not hum or me.Character~=(petTransit.cargo and petTransit.cargo.character)then return end
        return hum,root
    end
    local function owned(hum)return petPickup.owned(petTransit.cargo,hum)end
    local function safeDistance(position)
        if not routeDiag.ready then return math.huge end
        return math.min(planar(position-routeDiag.safe).Magnitude,planar(position-routeDiag.aligned).Magnitude)
    end
    local function nearSafe(root)
        return safeDistance(root.Position)<=10 and math.abs(root.Position.Y-routeDiag.safe.Y)<9
    end
    local function sampleNpc(root)
        local npc=routeDiag.getNpc()
        if not npc then npcRef=nil npcPosition=nil npcAt=nil npcVelocity=Vector3.zero return end
        local cf=compact(npc)if not cf then return end
        local position=cf.Position
        local part=bodyOf(npc)
        local velocity=part and part.AssemblyLinearVelocity
        if not velocity then velocity=Vector3.zero end
        if npcRef==npc and npcPosition and npcAt and now-npcAt>=.035 then
            local measured=planar(position-npcPosition)*(1/(now-npcAt))
            if measured.Magnitude<500 then velocity=measured end
        elseif velocity.Magnitude<1 then
            local hum=npc:FindFirstChildOfClass('Humanoid')
            local toward=planar(root.Position-position)
            if hum and type(hum.WalkSpeed)=='number'and toward.Magnitude>.1 then velocity=toward.Unit*hum.WalkSpeed end
        end
        if npcRef~=npc or not npcAt or now-npcAt>=.035 then
            npcRef,npcPosition,npcAt,npcVelocity=npc,position,now,planar(velocity)
        end
    end
    function petTransit.cancel(reason)
        local hum,root=avatarBody()
        if hum and root and not hum.PlatformStand then brakeEgg(hum,root)end
        petTransit.active=false petTransit.recovering=false petTransit.phase='IDLE'
        petTransit.state=reason or 'Desligado'petTransit.cargo=nil manualLost=0
        nextSteer=0 steer=nil evadeSide=nil restoreEggFacing()
    end
    function petTransit.fail(reason)
        petTransit.cancel(reason)petRun.abort(reason)
        petRun.enabled=false
        if petRun.button then petRun.button.Text='Ir ao Pet OFF'end
        trace('INTERROMPIDO '..reason)
    end
    function petTransit.setEnabled(value)
        petTransit.enabled=value playerGui:SetAttribute('CMGalaxyDeliverEnabled',value)
        if not value and petTransit.active then petTransit.cancel('Entrega automática desligada')end
        if routeDiag.refresh then routeDiag.refresh()end
    end
    function petTransit.begin(cargo,name,income)
        manualLost=0
        if not petTransit.enabled or not routeDiag.ready or not cargo then return end
        local returning=petTransit.active and petTransit.recovering
        petTransit.cargo=cargo petTransit.name=name petTransit.income=income
        petTransit.active=true petTransit.lostAt=nil petTransit.releaseAt=nil petTransit.atSafe=nil
        npcRef=nil npcPosition=nil npcAt=nil nextSteer=0 steer=nil
        local hum,root=body()
        if not hum then petTransit.fail('Personagem mudou após coleta')return end
        setEggActive(false)
        lastRoot=root.Position motionAt=now
        local axis=planar(routeDiag.aligned-routeDiag.exit).Unit
        local progress=planar(root.Position-routeDiag.exit):Dot(axis)
        if returning and progress>20 then phase('BASE','Levando pet à Safe')
        else phase('EXIT','Saindo da Galaxy com pet')end
        if returning then petTransit.recoveries=petTransit.recoveries+1 end
        trace('CARGA '..tostring(name)..' '..path(cargo.model))
    end
    function petTransit.monitorManual()
        local hum=avatarBody()
        if not hum or petPickup.owned(petPickup.cargo,hum)then manualLost=0 return end
        if manualLost==0 then manualLost=now return end
        if now-manualLost<.5 then return end
        petRun.carrying=false petRun.collectedName=nil petRun.nextSearch=now
        petRun.state='Aguardando próximo pet'petPickup.cargo=nil manualLost=0
    end
    local function deliver(root)
        local hum=avatarBody()if hum then brakeEgg(hum,root)end
        petTransit.delivered=petTransit.delivered+1 petTransit.releaseAt=nil
        petRun.carrying=false petRun.collectedName=nil petPickup.cargo=nil
        phase('RETURN','Voltando à Galaxy')
        trace('ENTREGA_LOCAL posse encerrou perto da Safe; pet='..tostring(petTransit.name))
        lastRoot=root.Position motionAt=now
    end
    function petTransit.tick()
        if not petTransit.active then return end
        local hum,root=body()
        if not hum then petTransit.fail('Personagem indisponível durante transporte')return end
        if not routeDiag.ready then petTransit.fail('Rota sem Saída/Safe')return end
        if petTransit.phase~='RETURN'then sampleNpc(root)end
        if petTransit.phase=='RECOVER'then
            if not petRun.active and not petPickup.pending then petTransit.fail('Recuperação interrompida: '..petRun.state)end
            return
        end
        if petTransit.phase~='RETURN'then
            local holding=owned(hum)
            if not holding then
                if nearSafe(root)and not hum.PlatformStand and hum.FloorMaterial~=Enum.Material.Air
                    and(not npcPosition or planar(npcPosition-root.Position).Magnitude>routeDiag.radius+5)then
                    petTransit.releaseAt=petTransit.releaseAt or now
                    if now-petTransit.releaseAt>=.35 then deliver(root)return end
                    petRun.state='Confirmando entrega local'return
                end
                petTransit.releaseAt=nil
                if petTransit.phase~='DROPPED'then
                    petTransit.lostAt=now
                    phase('DROPPED','Pet caiu · aguardando pouso')
                end
            elseif petTransit.phase=='DROPPED'then
                petTransit.lostAt=nil
                phase('BASE','Posse restabelecida · indo à Safe')
            end
        end
        if petTransit.phase=='DROPPED'then
            local world=workspace:FindFirstChild('WorldAnimals')local model=petTransit.cargo.model
            if now-petTransit.lostAt>12 then petTransit.fail('Pet perdido sem recuperação local')return end
            if now-petTransit.lostAt<.85 or hum.PlatformStand or hum.Sit or hum.FloorMaterial==Enum.Material.Air then return end
            if not world or not model:IsDescendantOf(world)then return end
            phase('RECOVER','Voltando ao mesmo pet derrubado')
            petRun.recover(model,petTransit.name,petTransit.income)
            return
        end
        if hum.Sit or hum.PlatformStand or root.Anchored or hum.WalkSpeed<=0 then
            petRun.state='Aguardando controle do personagem'return
        end
        if lastRoot and planar(root.Position-lastRoot).Magnitude>=1 then lastRoot=root.Position motionAt=now end
        if not petTransit.atSafe and motionAt and now-motionAt>5 and hum.FloorMaterial~=Enum.Material.Air then
            petTransit.fail('Transporte sem progresso; verifique o corredor')
        end
    end
    local function destination()
        if petTransit.phase=='EXIT'or petTransit.phase=='RETURN'then return routeDiag.exit end
        if petTransit.phase=='SAFE'then return routeDiag.safe end
        return routeDiag.aligned
    end
    local function heading(root,goal,hum)
        local delta=planar(goal-root.Position)
        if delta.Magnitude<.01 then return nil end
        local forward=delta.Unit
        if not npcPosition then return forward,false end
        local offset=planar(npcPosition-root.Position)local speed=math.max(0,hum.WalkSpeed)
        local velocity=npcVelocity or Vector3.zero
        local function clearance(direction)
            local relative=velocity-direction*speed
            local n=relative:Dot(relative)
            local t=n>.01 and math.clamp(-offset:Dot(relative)/n,0,.7)or 0
            return(offset+relative*t).Magnitude
        end
        local direct=clearance(forward)
        if direct>=routeDiag.radius+3 and offset.Magnitude>=routeDiag.radius then evadeSide=nil return forward,false end
        local side=Vector3.new(-forward.Z,0,forward.X)
        local best,bestScore,bestAngle
        for _,degrees in ipairs({0,45,-45,70,-70,90,-90})do
            local angle=math.rad(degrees)
            local direction=forward*math.cos(angle)+side*math.sin(angle)
            local separation=clearance(direction)
            local penalty=evadeSide and degrees*evadeSide<0 and 9 or 0
            local score=math.min(separation,routeDiag.radius+16)*5+math.cos(angle)*14-penalty
            if not bestScore or score>bestScore then best,bestScore,bestAngle=direction,score,degrees end
        end
        if bestAngle~=0 then evadeSide=bestAngle>0 and 1 or -1 end
        return best,bestAngle~=0
    end
    function petTransit.move(dt)
        if not petTransit.active then return end
        local hum,root=body()if not hum then return end
        if petTransit.phase=='RECOVER'then petRun.move(dt)return end
        if petTransit.phase=='DROPPED'then
            if not hum.PlatformStand and hum.FloorMaterial~=Enum.Material.Air then brakeEgg(hum,root)end
            return
        end
        if petTransit.releaseAt then brakeEgg(hum,root)return end
        if hum.Sit or hum.PlatformStand or root.Anchored or hum.WalkSpeed<=0 then return end
        if petTransit.phase=='EXIT'then
            local axis=planar(routeDiag.aligned-routeDiag.exit).Unit
            if planar(root.Position-routeDiag.exit):Dot(axis)>=-10 then
                phase('BASE','Levando pet à Safe')
            end
        end
        local goal=destination()if not goal then return end
        local distance=planar(goal-root.Position).Magnitude
        if distance<=1.3 and math.abs(root.Position.Y-goal.Y)<8 and hum.FloorMaterial~=Enum.Material.Air then
            brakeEgg(hum,root)
            if petTransit.phase=='EXIT'then phase('BASE','Levando pet à Safe')
            elseif petTransit.phase=='RETURN'then
                petTransit.cancel('Retomando Auto Egg')petRun.carrying=false petRun.collectedName=nil petRun.nextSearch=now
                setEggActive(true)
            elseif petTransit.phase=='BASE'and planar(routeDiag.safe-routeDiag.aligned).Magnitude>1 then
                phase('SAFE','Entrando no ponto exato da Safe')
            else
                petTransit.atSafe=petTransit.atSafe or now petRun.state='Safe · aguardando saída do pet da mão'
                if now-petTransit.atSafe>7 then petTransit.fail('Chegou à Safe mas a posse continua; copie o relatório')end
            end
            return
        end
        petTransit.atSafe=nil
        if petTransit.phase=='RETURN'then driveEgg(hum,root,goal,0,dt)return end
        if now>=nextSteer or not steer then
            nextSteer=now+.08
            local avoiding
            steer,avoiding=heading(root,goal,hum)
            petTransit.avoiding=avoiding
        end
        if not steer then brakeEgg(hum,root)return end
        if petTransit.avoiding then
            local step=math.max(8,math.min(30,hum.WalkSpeed*.25))
            driveEgg(hum,root,root.Position+steer*step,hum.WalkSpeed,dt)
            petRun.state='Desviando do AKZ · levando pet'
        else driveEgg(hum,root,goal,0,dt)petRun.state=petTransit.state end
    end
    function petTransit.report()
        local hum,root=avatarBody()
        local out={'-- TRANSPORTE / AKZ --','Ativo='..tostring(petTransit.active)..' habilitado='..tostring(petTransit.enabled)
            ..' fase='..petTransit.phase..' estado='..petTransit.state,
            'Entregas_locais='..petTransit.delivered..' recuperacoes='..petTransit.recoveries..' raio_AKZ='..routeDiag.radius,
            'Pet='..tostring(petTransit.name)..' posse='..tostring(hum~=nil and owned(hum))
                ..' distancia_Safe='..(root and string.format('%.1f',safeDistance(root.Position))or 'NA'),
            'Entrega: posse encerrada por 350ms perto da Safe, personagem vivo e AKZ distante. Nao confirma persistencia no servidor.'}
        for _,line in ipairs(petTransit.trace)do out[#out+1]=line end return out
    end
    function petTransit.close()petTransit.cancel('Fechado')end
end

-- Diagnóstico do primeiro botão de interface ativado após armar.
-- Eventos comuns de GUI e de toque. Não executa callbacks, remotes ou cliques artificiais.
local speedButton,speedStatus,auto2x
local speed={armed=false,serial=0,listeners={},captured=nil,pending=nil,watched={}}
local SPEED_SAMPLES={.1,.5,1,2}
local function speedOwn(obj)
    return obj==gui or obj:IsDescendantOf(gui)
end
local function speedVisible(obj)
    local node=obj
    while node and node~=playerGui do
        if node:IsA('GuiObject')and not node.Visible then return false end
        if node:IsA('LayerCollector')and not node.Enabled then return false end
        node=node.Parent
    end
    return node==playerGui
end
local function speedSnapshot(obj)
    local out={}
    local function add(k,v)out[#out+1]=k..'='..clean(v)end
    local ok=pcall(function()
        add('Caminho',path(obj))add('Classe',obj.ClassName)
        add('Parent',obj.Parent and path(obj.Parent)or 'nil')
        add('Visivel_logico',speedVisible(obj))
        if obj:IsA('GuiObject')then
            add('Visible',obj.Visible)add('Active',obj.Active)
            add('Posicao',string.format('%.1f,%.1f',obj.AbsolutePosition.X,obj.AbsolutePosition.Y))
            add('Tamanho',string.format('%.1f,%.1f',obj.AbsoluteSize.X,obj.AbsoluteSize.Y))
        end
        if obj:IsA('TextButton')or obj:IsA('TextLabel')then add('Texto',obj.Text)end
        if obj:IsA('ImageButton')or obj:IsA('ImageLabel')then add('Imagem',obj.Image)end
        if obj:IsA('GuiButton')then add('AutoButtonColor',obj.AutoButtonColor)add('Modal',obj.Modal)end
        local parent=obj.Parent
        for _=1,3 do
            if not parent or parent==playerGui then break end
            add('Ancestral',parent.ClassName..' '..path(parent))
            parent=parent.Parent
        end
        local descendants=obj:GetDescendants()
        local count=0
        for _,node in ipairs(descendants)do
            if node:IsA('TextLabel')or node:IsA('TextButton')then
                add('Etiqueta',path(node)..' '..node.Text)
                count=count+1 if count>=8 then break end
            end
        end
    end)
    if not ok then add('Leitura','objeto removido ou dado indisponivel')end
    return out
end
local function speedDetach()
    for _,c in ipairs(speed.listeners)do c:Disconnect()end
    speed.listeners={}speed.watched={}
end
local function speedListen(signal,callback)
    speed.listeners[#speed.listeners+1]=signal:Connect(callback)
end
local function speedFinish(obj,source,input,count,before,initialPath)
    if not alive or not speed.armed or speedOwn(obj)then return end
    speed.armed=false
    speedDetach()
    speed.captured={object=obj,path=initialPath or path(obj),source=source,input=tostring(input),clickCount=count,
        time=now,before=before or speedSnapshot(obj),samples={},nextSample=1}
    speed.pending=nil
    if speedButton then speedButton.Text='Gravar 2x'end
    if speedStatus then speedStatus.Text='Capturado · aguarde 2 s'end
end
local function speedWatch(obj)
    if not speed.armed or speed.watched[obj]or speedOwn(obj)or not obj:IsA('GuiButton')then return end
    speed.watched[obj]=true
    speedListen(obj.Activated,function(input,count)
        if not speed.armed then return end
        local pending=speed.pending
        local before=pending and pending.object==obj and pending.before
        local initialPath=pending and pending.object==obj and pending.path
        speedFinish(obj,'GuiButton.Activated',input and input.UserInputType or 'NA',count,before,initialPath)
    end)
end
local function speedHits(position)
    local ok,hits=pcall(function()return playerGui:GetGuiObjectsAtPosition(position.X,position.Y)end)
    if not ok then return end
    -- Nunca escolhe um botão do jogo que esteja por baixo do nosso painel.
    for _,obj in ipairs(hits)do if speedOwn(obj)then return end end
    local fallback
    for _,obj in ipairs(hits)do
        if speedVisible(obj)then
            local button=obj:IsA('GuiButton')and obj or obj:FindFirstAncestorWhichIsA('GuiButton')
            if button and not speedOwn(button)then return button end
            if not fallback and obj:IsA('GuiObject')and obj.Active then fallback=obj end
        end
    end
    return fallback
end
local function armSpeed()
    if auto2x then auto2x.pause()end
    if minePrep then minePrep.pause()end
    if speed.armed then
        speed.armed=false speed.pending=nil speed.serial=speed.serial+1 speedDetach()
        speedButton.Text='Gravar 2x'speedStatus.Text='Cancelado'
        return
    end
    speedDetach()speed.serial=speed.serial+1
    speed.armed=true speed.captured=nil speed.pending=nil
    speedButton.Text='Cancelar 2x'speedStatus.Text='Toque no 2x do jogo'
    speedListen(playerGui.DescendantAdded,speedWatch)
    speedListen(UIS.InputBegan,function(input)
        if not speed.armed then return end
        if input.UserInputType~=Enum.UserInputType.Touch and input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
        local hit=speedHits(input.Position)
        if not hit then return end
        speed.pending={input=input,object=hit,start=input.Position,path=path(hit),before=speedSnapshot(hit)}
    end)
    speedListen(UIS.InputEnded,function(input)
        local pending=speed.pending
        if not speed.armed or not pending or pending.input~=input then return end
        local delta=input.Position-pending.start
        if Vector2.new(delta.X,delta.Y).Magnitude>12 then speed.pending=nil return end
        local serial=speed.serial
        -- Dá prioridade ao Activated normal. O fallback registra apenas o toque observado.
        task.defer(function()
            if alive and speed.armed and speed.serial==serial and speed.pending==pending then
                speedFinish(pending.object,'Toque observado; Activated nao confirmado',input.UserInputType,nil,pending.before,pending.path)
            end
        end)
    end)
    for _,obj in ipairs(playerGui:GetDescendants())do speedWatch(obj)end
end
local function tickSpeed()
    local capture=speed.captured
    if not capture then return end
    local age=now-capture.time
    while capture.nextSample<=#SPEED_SAMPLES and age>=SPEED_SAMPLES[capture.nextSample]do
        local offset=SPEED_SAMPLES[capture.nextSample]
        capture.samples[#capture.samples+1]={offset=offset,rows=speedSnapshot(capture.object)}
        capture.nextSample=capture.nextSample+1
    end
    if speedStatus and capture.nextSample>#SPEED_SAMPLES then speedStatus.Text='Pronto · abra Relatorio'end
end
local function speedReport()
    local out={'-- SPEED 2X | PRIMEIRO CLIQUE --',
        'A leitura usa apenas UI local. Uma ativacao ou mudanca visual nao confirma o bonus no servidor.',
        'O gravador apenas observa. Teste 2x separado usa a API publica de entrada, quando disponivel.'}
    local c=speed.captured
    if not c then
        out[#out+1]=speed.armed and 'ARMADO aguardando primeiro botao fora do GUI' or 'Nenhum clique capturado'
        return out
    end
    out[#out+1]='CLIQUE_UNICO caminho='..c.path
    out[#out+1]='Fonte='..c.source..' entrada='..c.input..' contagem_nativa='..tostring(c.clickCount)
    out[#out+1]='-- LEITURA NO TOQUE / ATIVACAO --'
    for _,row in ipairs(c.before)do out[#out+1]=row end
    for _,sample in ipairs(c.samples)do
        out[#out+1]=string.format('-- DEPOIS +%.1fs --',sample.offset)
        for _,row in ipairs(sample.rows)do out[#out+1]=row end
    end
    if c.nextSample<=#SPEED_SAMPLES then out[#out+1]='Coleta posterior ainda em andamento; aguarde 2 segundos e reabra.'end
    return out
end

-- Detector do botão conhecido. Entrada somente pela API pública VirtualInput.
-- Essa API de testes pode estar indisponível no cliente publicado.
auto2x={enabled=false,appearances=0,attempts=0,activations=0}
do
    -- 0.50 = centro; 0.72 = mais à direita e para baixo, dentro do botão.
    local CLICK_X,CLICK_Y=.72,.72
    -- Ajuste acumulado do ×2: +34 px em cada eixo, preservado da V12.
    local CLICK_EXTRA_X,CLICK_EXTRA_Y=34,34
    local APPEAR_DELAY,HOLD_TIME,RETRY_GAP=.20,.08,.18
    local target,listener,virtual,lastVisible,hiddenAt,visibleAt
    local heldPoint,releaseAt,nextAttemptAt
    local availability='Não testada'
    local mode='Desligado'
    local function say(text)
        mode=text
        if auto2x.status then auto2x.status.Text=text end
    end
    local function findButton()
        local node=playerGui
        for _,name in ipairs({'TreadmillSpeedButton','Frame','AnimatedContent','Frame','2x Speed'})do
            node=node and node:FindFirstChild(name)
        end
        return node and node:IsA('GuiButton')and node or nil
    end
    local function visible(node)
        local opacity=1
        while node and node~=playerGui do
            if node:IsA('GuiObject')and not node.Visible then return false end
            if node:IsA('LayerCollector')and not node.Enabled then return false end
            if node:IsA('CanvasGroup')then opacity=opacity*(1-node.GroupTransparency)end
            node=node.Parent
        end
        return node==playerGui and opacity>.02
    end
    local function point(button)
        if not button.Active then return nil,'Botão inativo'end
        local interactable=true
        pcall(function()interactable=button.Interactable end)
        if interactable==false then return nil,'Botão inativo'end
        local pos,size=button.AbsolutePosition,button.AbsoluteSize
        if size.X<8 or size.Y<8 then return nil,'Aguardando animação'end
        local x,y=pos.X+size.X*CLICK_X,pos.Y+size.Y*CLICK_Y
        local node=button.Parent
        while node and node~=playerGui do
            if node:IsA('GuiObject')and node.ClipsDescendants then
                local p,s=node.AbsolutePosition,node.AbsoluteSize
                if x<p.X or y<p.Y or x>p.X+s.X or y>p.Y+s.Y then return nil,'Botão recortado'end
            end
            node=node.Parent
        end
        local points={Vector2.new(x,y)}
        local ok,inset=pcall(function()return game:GetService('GuiService'):GetGuiInset()end)
        if ok and (inset.X~=0 or inset.Y~=0)then points[#points+1]=Vector2.new(x+inset.X,y+inset.Y)end
        for _,p in ipairs(points)do
            local camera=workspace.CurrentCamera
            local viewport=camera and camera.ViewportSize
            if viewport and p.X>=0 and p.Y>=0 and p.X<viewport.X and p.Y<viewport.Y then
                local got,hits=pcall(function()return playerGui:GetGuiObjectsAtPosition(p.X,p.Y)end)
                if got then
                    for _,hit in ipairs(hits)do
                        if hit==button or hit:IsDescendantOf(button)then
                            -- A leitura da GUI mantém a referência original. Calibra somente a entrada.
                            local adjusted=Vector2.new(p.X+CLICK_EXTRA_X,p.Y+CLICK_EXTRA_Y)
                            if adjusted.X<0 or adjusted.Y<0 or adjusted.X>=viewport.X or adjusted.Y>=viewport.Y then
                                return nil,'Clique ajustado fora da tela'
                            end
                            return adjusted
                        end
                        if visible(hit)and speedOwn(hit)then return nil,'GUI do script cobre o botão'end
                        if visible(hit)and(hit:IsA('GuiButton')or hit.Active)then break end
                    end
                end
            end
        end
        return nil,'Botão coberto ou fora da tela'
    end
    auto2x.clickPoint=point
    auto2x.visible=visible
    local function releaseHeld()
        if not heldPoint then return true end
        local ok,err=pcall(function()virtual:SendMouseButton(heldPoint,Enum.UserInputType.MouseButton1,false)end)
        if not ok then
            releaseAt=now+.18
            say('Falha ao soltar clique · aguardando')
            log('2X_LIBERACAO_FALHOU '..clean(err))
            return false
        end
        heldPoint=nil releaseAt=nil
        if clickOwner=='2x'then clickOwner=nil end
        nextAttemptAt=now+RETRY_GAP
        return true
    end
    local function detach()
        if listener then listener:Disconnect()listener=nil end
        target=nil lastVisible=false hiddenAt=nil visibleAt=nil nextAttemptAt=0
    end
    function auto2x.pause()
        releaseHeld()
        visibleAt=nil
        nextAttemptAt=now+APPEAR_DELAY
    end
    function auto2x.setEnabled(value)
        if not releaseHeld()then
            auto2x.enabled=false
            if auto2x.button then auto2x.button.Text='2x OFF'end
            return
        end
        detach()
        auto2x.enabled=value
        virtual=nil
        if auto2x.button then auto2x.button.Text=value and '2x TESTE ON'or '2x OFF'end
        if not value then say('Desligado')return end
        local ok,result=pcall(function()return UIS:CreateVirtualInput()end)
        if ok and result then virtual=result availability='API de teste disponível'
        else availability='Clique indisponível neste cliente'end
        say(availability)
    end
    function auto2x.tick()
        local button=auto2x.enabled and findButton()or nil
        local paused=speed.armed or(popup and popup.Parent)
        if heldPoint then
            if not auto2x.enabled or button~=target or not visible(target)or paused or now+1e-6>=releaseAt then
                releaseHeld()
            end
            return
        end
        if not auto2x.enabled then return end
        if clickOwner and clickOwner~='2x'then say('Aguardando outro toque')return end
        if button~=target then
            detach()target=button
            if target then
                listener=target.Activated:Connect(function()
                    if not alive or not auto2x.enabled then return end
                    auto2x.activations=auto2x.activations+1
                    nextAttemptAt=now+RETRY_GAP
                    say('Ativação local observada · aguardando sumir')
                end)
            end
        end
        if not target or not visible(target)then
            visibleAt=nil
            hiddenAt=hiddenAt or now
            if now-hiddenAt>=.12 then lastVisible=false end
            say('Aguardando ×2 · '..availability)return
        end
        hiddenAt=nil
        if not lastVisible then
            lastVisible=true
            auto2x.appearances=auto2x.appearances+1
        end
        visibleAt=visibleAt or now
        if not virtual then say('×2 detectado · clique indisponível')return end
        if paused then visibleAt=nil say('×2 detectado · diagnóstico aberto')return end
        if now-visibleAt+1e-6<APPEAR_DELAY then say('Aguardando botão aparecer')return end
        if now+1e-6<(nextAttemptAt or 0)then say('Aguardando próximo clique')return end
        local p,reason=point(target)
        if not p then say(reason)return end
        -- Pressiona por 80 ms. Repete após a pausa enquanto o mesmo botão permanecer visível.
        auto2x.attempts=auto2x.attempts+1 auto2x.lastPoint=p
        clickOwner='2x'
        local ok,err=pcall(function()virtual:SendMouseButton(p,Enum.UserInputType.MouseButton1,true)end)
        if not ok then
            if clickOwner=='2x'then clickOwner=nil end
            nextAttemptAt=now+RETRY_GAP
            say('Clique recusado pela API')log('2X_ENTRADA_RECUSADA '..clean(err))return
        end
        heldPoint=p releaseAt=now+HOLD_TIME
        say('Clique pressionado')
    end
    function auto2x.report()
        return {'-- SPEED 2X | DETECTOR E TESTE --',
            'Ativo='..tostring(auto2x.enabled)..' estado='..mode,
            'API='..availability..' aparicoes='..auto2x.appearances..' tentativas='..auto2x.attempts..' ativacoes_locais='..auto2x.activations,
            'Repete cliques enquanto o botao estiver visivel; para ao sumir, desativar ou fechar.',
            string.format('Espera_inicial_ms=%.0f pressionado_ms=%.0f pausa_entre_ms=%.0f pressionado=%s',
                APPEAR_DELAY*1000,HOLD_TIME*1000,RETRY_GAP*1000,tostring(heldPoint~=nil)),
            string.format('Ponto_relativo=%.0f%%,%.0f%% extra_pixels=(%d,%d) ultimo_clique=%s',CLICK_X*100,CLICK_Y*100,CLICK_EXTRA_X,CLICK_EXTRA_Y,
                auto2x.lastPoint and string.format('(%.1f,%.1f)',auto2x.lastPoint.X,auto2x.lastPoint.Y)or 'nenhum'),
            'Usa somente CreateVirtualInput/SendMouseButton quando disponivel; nenhum bypass.',
            'Aparicao nao confirma esteira ativa. Activated nao confirma bonus no servidor.'}
    end
    function auto2x.close()
        auto2x.enabled=false
        releaseHeld()
        detach()
        if not heldPoint then virtual=nil end
    end
end

-- Auto Swing próprio pela ativação normal da Tool, validada no teste do usuário.
minePrep={ready=false,state='Desligado',equips=0,activations=0,events=0,trace={}}
do
    local nextEquip,nextSwing=0,0
    local heldTool,heldEgg,releaseAt,watchedTool,watch
    local function state(text)
        if minePrep.state==text then return end minePrep.state=text
        if #minePrep.trace>=30 then table.remove(minePrep.trace,1)end
        minePrep.trace[#minePrep.trace+1]=string.format('+%.2f %s',now,clean(text))
    end
    local function release()
        if not heldTool then return end local tool=heldTool heldTool=nil heldEgg=nil
        local ok,err=pcall(function()tool:Deactivate()end)
        if not ok then log('SWING_RELEASE '..clean(err))end
    end
    local function disconnect()
        if watch then watch:Disconnect()watch=nil end watchedTool=nil
    end
    function minePrep.reset(active)
        release()disconnect()minePrep.ready=false nextEquip=now nextSwing=now
        minePrep.toolName=nil state(active and 'Preparando picareta'or 'Desligado')
    end
    function minePrep.pause()release()nextSwing=now+.2 end
    local function pickaxe(character)
        local node=playerGui
        for _,name in ipairs({'MobileScatchel','HotBarUi','BottomHUD','WoodenPickaxe'})do node=node and node:FindFirstChild(name)end
        local wanted=node and node:GetAttribute('ToolName')local choices={}
        for _,parent in pairs({character,me:FindFirstChildOfClass('Backpack')})do for _,tool in ipairs(parent:GetChildren())do
            if tool:IsA('Tool')then
                if type(wanted)=='string'and wanted~=''then if tool.Name==wanted then return tool end
                elseif normalize(tool.Name):find('pickaxe',1,true)or normalize(tool.Name):find('picareta',1,true)then
                    choices[#choices+1]={tool=tool,rank=tonumber(tool.Name:match('^(%d+)'))or 0}
                end
            end
        end end
        table.sort(choices,function(a,b)if a.rank==b.rank then return a.tool.Name<b.tool.Name end return a.rank>b.rank end)
        return choices[1]and choices[1].tool
    end
    local function nativeState()
        local main=playerGui:FindFirstChild('MainUI')local button=main and main:FindFirstChild('AutoSwing')
        if button then return button:GetAttribute('AutoSwingEnabled')end
    end
    function minePrep.tick()
        if heldTool then
            if not eggRun.active or petRun.active or heldTool.Parent~=me.Character
                or eggRun.target~=heldEgg or nativeState()==true or now+1e-6>=releaseAt then release()else return end
        end
        if not eggRun.active then minePrep.ready=false return end
        minePrep.ready=false
        local hum,root=avatarBody()
        if not hum then release()disconnect()state('Aguardando personagem')return end
        local tool=pickaxe(me.Character)
        if not tool then state('Aguardando picareta no inventário')return end
        minePrep.toolName=tool.Name
        if tool.Parent~=me.Character then
            state('Equipando '..tool.Name)
            if now>=nextEquip then
                nextEquip=now+.8 minePrep.equips=minePrep.equips+1
                local ok,err=pcall(function()hum:EquipTool(tool)end)
                if not ok then state('Equipar recusado')log('SWING_EQUIP '..clean(err))end
            end
            return
        end
        minePrep.ready=true
        if watchedTool~=tool then
            disconnect()watchedTool=tool
            watch=tool.Activated:Connect(function()
                if alive then
                    minePrep.events=minePrep.events+1
                    if minePrep.mode=='Auto Swing do jogo'and eggRun.info then eggRun.noteSwing(eggRun.info)end
                end
            end)
        end
        if nativeState()==true then
            minePrep.mode='Auto Swing do jogo'
            state('Picareta pronta · Auto Swing do jogo')return
        end
        minePrep.mode='Tool:Activate'
        state('Picareta pronta · '..minePrep.mode)
        if minePrep.mode~='Tool:Activate'or petRun.active or now<nextSwing then return end
        if not galaxyFence.ready or not galaxyFence.allowed(root.Position)then return end
        local info=eggRun.info
        if not info or info.root~=eggRun.target or info.done or not info.root:IsDescendantOf(workspace)then return end
        local near=eggGeometry(info,root.Position,true)
        if not near or not tool.Enabled then return end
        nextSwing=now+.35 heldTool=tool heldEgg=eggRun.target releaseAt=now+.08
        minePrep.activations=minePrep.activations+1
        local ok,err=pcall(function()tool:Activate()end)
        if ok then eggRun.noteSwing(info)end
        if not ok then setEggActive(false)state('Ativação da Tool recusada')log('SWING_ACTIVATE '..clean(err))end
    end
    function minePrep.report()
        local tool=me.Character and pickaxe(me.Character)
        local out={'-- AUTO SWING | TOOL --','Pronto='..tostring(minePrep.ready)..' estado='..minePrep.state,
            'Picareta='..tostring(minePrep.toolName)..' equipada='..tostring(tool~=nil and tool.Parent==me.Character),
            'Modo='..tostring(minePrep.mode)..' pedidos='..minePrep.activations..' Activated='..minePrep.events..' equipar='..minePrep.equips,
            'Intervalo=350ms hold=80ms. Respeita Tool.Enabled. Nao altera dano, cooldown ou AutoSwingEnabled.'}
        for _,line in ipairs(minePrep.trace)do out[#out+1]=line end return out
    end
    function minePrep.close()release()disconnect()minePrep.ready=false end
end

local function report()
    recording=false
    local result={'PETS POR VALOR '..VERSION..' | BUILD='..BUILD..' | PlaceId='..game.PlaceId,
        'Candidatos='..#roots..' erros='..errors..' avisos='..noticeCount..' leituras_antigas_descartadas='..omitted,
        'Minimo='..rateText(minimum)..' raridade='..(infernalOnly and 'Infernal' or 'Todas')
            ..' nomes='..(namesOnly and '3 iniciais' or 'Todos')..' bases=excluidas distancia=sem_limite',
        'Valor lido do CashPerSecond dentro do AnimalOverhead. SelfDestructTimer nao e dinheiro.',
        '-- ULTIMA LEITURA PERTO / INTERACAO --'}
    for _,line in ipairs(nearSnapshot)do result[#result+1]=line end
    result[#result+1]='-- AUTO EGG | GALAXY ZoneIndex=9 --'
    result[#result+1]='Ativo='..tostring(eggRun.active)..' freando='..tostring(eggRun.parked~=nil)..' estado='..eggRun.state
    result[#result+1]='Aproximacao_adaptativa='..string.format('%.1f',eggRun.reach and eggRun.reach.inset or 0)..' studs; so apos golpes sem queda de HP em ovos largos.'
    for _,line in ipairs(eggRun.trace)do result[#result+1]=line end
    for _,row in ipairs(speedReport())do result[#result+1]=row end
    for _,row in ipairs(auto2x.report())do result[#result+1]=row end
    for _,row in ipairs(petRun.report())do result[#result+1]=row end
    for _,row in ipairs(minePrep.report())do result[#result+1]=row end
    for _,row in ipairs(galaxyFence.report())do result[#result+1]=row end
    for _,row in ipairs(petPickup.report())do result[#result+1]=row end
    result[#result+1]=routeDiag.report()
    result[#result+1]='-- EVENTOS RECENTES --'
    for _,line in ipairs(lines)do result[#result+1]=line end
    return table.concat(result,"\n")
end
local panel=ui("Frame",{Name="Painel",AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-104),
    Size=UDim2.fromOffset(312,384),BackgroundColor3=Color3.fromRGB(18,21,30),BorderSizePixel=0},gui)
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
local limitButton=button('Limite',208,166,92)
local footer=ui('Frame',{Name='ArrastarBase',Position=UDim2.fromOffset(6,358),Size=UDim2.fromOffset(300,22),
    BackgroundColor3=Color3.fromRGB(43,51,71),BackgroundTransparency=.35,BorderSizePixel=0,Active=true},panel)
ui('UICorner',{CornerRadius=UDim.new(0,6)},footer)
status=ui('TextLabel',{Text='Mínimo 10T/s · Todos',Position=UDim2.fromOffset(6,3),Size=UDim2.fromOffset(288,16),
    BackgroundTransparency=1,TextColor3=Color3.fromRGB(174,190,218),Font=Enum.Font.Gotham,TextSize=11,Active=true},footer)
local mini=button('Pets',12,130,60,gui)
mini.Visible=false

eggButton=button('Auto Egg OFF',12,205,128)
eggStatus=ui('TextLabel',{Text='Desligado',Position=UDim2.fromOffset(148,227),Size=UDim2.fromOffset(152,14),
    BackgroundTransparency=1,TextWrapped=false,TextColor3=Color3.fromRGB(203,218,238),Font=Enum.Font.Gotham,TextSize=10},panel)
function eggRun.toggle()
    if petRun.active or petTransit.active then petRun.setEnabled(false)end
    setEggActive(not eggRun.active)
end
connect(eggButton.Activated,eggRun.toggle)

-- Botão opcional: arrastar não ativa; duplo toque só altera a transparência.
eggFloat={enabled=false,hidden=false}
do
    local option=button('Flutuante OFF',148,205,152)
    option.Name='BotaoEgg'
    option.Size=UDim2.fromOffset(152,20)option.TextSize=11
    local box=ui('TextButton',{Name='AutoEggFlutuante',AnchorPoint=Vector2.new(.5,.5),
        Position=UDim2.fromScale(.82,.45),Size=UDim2.fromOffset(128,44),
        BackgroundColor3=Color3.fromRGB(100,27,35),BorderSizePixel=0,AutoButtonColor=false,
        Font=Enum.Font.GothamBold,Text='EGG OFF',TextSize=14,TextColor3=Color3.fromRGB(255,255,255),
        Visible=false,Active=false,Selectable=false,ZIndex=20},gui)
    ui('UICorner',{CornerRadius=UDim.new(0,12)},box)
    local pending,drag,moved,lastW,lastH
    local xKey,yKey='CMGalaxyEggButtonX','CMGalaxyEggButtonY'
    local function saved(key,fallback)
        local value=playerGui:GetAttribute(key)
        return type(value)=='number'and value>=0 and value<=1 and value or fallback
    end
    local x,y=saved(xKey,.82),saved(yKey,.45)
    local function view()
        local camera=workspace.CurrentCamera local v=camera and camera.ViewportSize
        if v and v.X>0 and v.Y>0 then return v end
    end
    local function place(px,py,v)
        local cx=math.clamp(px,math.min(64,v.X/2),math.max(v.X-64,v.X/2))
        local cy=math.clamp(py,math.min(22,v.Y/2),math.max(v.Y-22,v.Y/2))
        x,y=cx/v.X,cy/v.Y box.Position=UDim2.fromScale(x,y)
        playerGui:SetAttribute(xKey,x)playerGui:SetAttribute(yKey,y)
    end
    function eggFloat.cancelTap()pending=nil end
    function eggFloat.refresh()
        option.Text=eggFloat.enabled and 'Flutuante ON'or 'Flutuante OFF'
        box.Visible=eggFloat.enabled box.Active=eggFloat.enabled
        box.Text=eggRun.active and 'EGG ON'or 'EGG OFF'
        box.BackgroundColor3=eggRun.active and Color3.fromRGB(20,90,55)or Color3.fromRGB(100,27,35)
        box.BackgroundTransparency=eggFloat.hidden and 1 or .08
        box.TextTransparency=eggFloat.hidden and 1 or 0
    end
    function eggFloat.setEnabled(value)
        pending=nil drag=nil moved=false
        eggFloat.enabled=value eggFloat.hidden=false eggFloat.refresh()
    end
    function eggFloat.fit()
        local v=view()if not v then return end
        if v.X~=lastW or v.Y~=lastH then
            drag=nil place(x*v.X,y*v.Y,v)lastW,lastH=v.X,v.Y
        end
    end
    function eggFloat.tick()
        if pending and now>=pending then
            pending=nil
            if alive and eggFloat.enabled then eggRun.toggle()end
        end
    end
    function eggFloat.close()eggFloat.setEnabled(false)end
    connect(option.Activated,function()eggFloat.setEnabled(not eggFloat.enabled)end)
    connect(box.InputBegan,function(input)
        if not eggFloat.enabled or drag then return end
        if input.UserInputType~=Enum.UserInputType.Touch and input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
        eggFloat.fit()local v=view()if not v then return end
        moved=false
        drag={input=input,start=input.Position,x=x*v.X,y=y*v.Y,mouse=input.UserInputType==Enum.UserInputType.MouseButton1}
    end)
    connect(UIS.InputChanged,function(input)
        if not drag or not(input==drag.input or(drag.mouse and input.UserInputType==Enum.UserInputType.MouseMovement))then return end
        local delta=input.Position-drag.start
        if delta.Magnitude>=8 then moved=true pending=nil end
        if moved then local v=view()if v then place(drag.x+delta.X,drag.y+delta.Y,v)end end
    end)
    connect(UIS.InputEnded,function(input)
        if drag and input==drag.input then drag=nil end
    end)
    connect(box.Activated,function()
        if not alive or not eggFloat.enabled or moved then return end
        if pending and now<=pending+1e-6 then
            pending=nil eggFloat.hidden=not eggFloat.hidden eggFloat.refresh()
        else pending=now+.28 end
    end)
    connect(Run.RenderStepped,eggFloat.fit)
    eggFloat.fit()eggFloat.refresh()
end
speedButton=button('Gravar 2x',12,245,128)
speedStatus=ui('TextLabel',{Text='Primeiro clique do jogo',Position=UDim2.fromOffset(148,245),Size=UDim2.fromOffset(152,32),
    BackgroundTransparency=1,TextWrapped=true,TextColor3=Color3.fromRGB(203,218,238),Font=Enum.Font.Gotham,TextSize=11},panel)
connect(speedButton.Activated,armSpeed)
auto2x.button=button('2x OFF',12,285,128)
auto2x.status=ui('TextLabel',{Text='Detector + cliques repetidos',Position=UDim2.fromOffset(148,285),Size=UDim2.fromOffset(152,32),
    BackgroundTransparency=1,TextWrapped=true,TextColor3=Color3.fromRGB(203,218,238),Font=Enum.Font.Gotham,TextSize=11},panel)
connect(auto2x.button.Activated,function()auto2x.setEnabled(not auto2x.enabled)end)
petRun.button=button('Ir ao Pet OFF',12,325,128)
local routeButton=button('Rota / AKZ',148,325,152)
routeButton.Size=UDim2.fromOffset(152,20)routeButton.TextSize=11
petRun.status=ui('TextLabel',{Text='Aguardando ativação',Position=UDim2.fromOffset(148,347),Size=UDim2.fromOffset(152,10),
    BackgroundTransparency=1,TextWrapped=false,TextColor3=Color3.fromRGB(203,218,238),Font=Enum.Font.Gotham,TextSize=9},panel)
connect(petRun.button.Activated,function()petRun.setEnabled(not petRun.enabled)end)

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

local function showFence()
    if eggRun.active then setEggActive(false)end
    if petRun.enabled then petRun.setEnabled(false)end
    auto2x.pause()minePrep.pause()
    if popup then popup:Destroy()popup=nil end
    local modal=ui('Frame',{Name='LimiteGalaxy',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
        Size=UDim2.fromOffset(296,240),BackgroundColor3=Color3.fromRGB(18,21,30),BorderSizePixel=0},gui)
    popup=modal
    ui('UICorner',{CornerRadius=UDim.new(0,10)},modal)
    local title=ui('TextLabel',{Text='Limite · A/B na linha, Dentro na Galaxy',Position=UDim2.fromOffset(8,7),Size=UDim2.fromOffset(280,24),
        BackgroundTransparency=1,TextColor3=Color3.fromRGB(240,244,255),Font=Enum.Font.GothamBold,TextSize=12},modal)
    local a,b,inside=galaxyFence.a,galaxyFence.b,galaxyFence.inside
    local markA=button('A',8,40,88,modal)local markB=button('B',104,40,88,modal)local markInside=button('Dentro',200,40,88,modal)
    local apply=button('Aplicar',8,78,136,modal)local clear=button('Limpar',152,78,136,modal)
    local text=ui('TextBox',{Text='',TextWrapped=true,MultiLine=true,ClearTextOnFocus=false,TextEditable=false,
        Position=UDim2.fromOffset(8,116),Size=UDim2.fromOffset(280,76),BackgroundColor3=Color3.fromRGB(25,29,40),
        Font=Enum.Font.Code,TextSize=10,TextColor3=Color3.fromRGB(235,241,255),TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top},modal)
    local copy=button('Copiar',8,200,136,modal)local done=button('Fechar',152,200,136,modal)
    local ownLinks={}
    local function wire(signal,fn)ownLinks[#ownLinks+1]=signal:Connect(fn)end
    local function fmt(v)return v and string.format('Vector3.new(%.3f, %.3f, %.3f)',v.X,v.Y,v.Z)or 'nao marcado'end
    local function refresh()
        text.Text='CM GALAXY LIMITE V1\nA='..fmt(a)..'\nB='..fmt(b)..'\nDentro='..fmt(inside)..'\nMargem=4 studs'
    end
    local function mark(which)
        local _,root=avatarBody()
        if not root then title.Text='Aguardando personagem'return end
        if which=='A'then a=root.Position elseif which=='B'then b=root.Position else inside=root.Position end
        title.Text=which..' marcado'refresh()
    end
    wire(markA.Activated,function()mark('A')end)wire(markB.Activated,function()mark('B')end)
    wire(markInside.Activated,function()mark('Dentro')end)
    wire(apply.Activated,function()local _,message=galaxyFence.configure(a,b,inside,true)title.Text=message refresh()end)
    wire(clear.Activated,function()galaxyFence.clear()a=nil b=nil inside=nil title.Text='Limite limpo'refresh()end)
    wire(copy.Activated,function()
        local ok=false if type(setclipboard)=='function'then ok=pcall(setclipboard,text.Text)end
        if ok then title.Text='Copiado'else text.TextEditable=true text:CaptureFocus()text.SelectionStart=1 text.CursorPosition=#text.Text+1 title.Text='Selecionado · copie pelo celular'end
    end)
    wire(done.Activated,function()modal:Destroy()if popup==modal then popup=nil end end)
    wire(modal.Destroying,function()for _,c in ipairs(ownLinks)do c:Disconnect()end ownLinks={}if popup==modal then popup=nil end end)
    refresh()
end

local function showRoute()
    if eggRun.active then setEggActive(false)end
    if petRun.enabled then petRun.setEnabled(false)end
    auto2x.pause()minePrep.pause()
    if popup then popup:Destroy()popup=nil end
    local modal=ui('Frame',{Name='RotaGalaxy',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
        Size=UDim2.fromOffset(296,306),BackgroundColor3=Color3.fromRGB(18,21,30),BorderSizePixel=0},gui)
    popup=modal
    local camera=workspace.CurrentCamera local viewport=camera and camera.ViewportSize
    if viewport then ui('UIScale',{Scale=math.min(1,math.max(.1,(viewport.X-16)/296),math.max(.1,(viewport.Y-32)/306))},modal)end
    ui('UICorner',{CornerRadius=UDim.new(0,10)},modal)
    local title=ui('TextLabel',{Text='Rota e AKZ',Position=UDim2.fromOffset(8,7),Size=UDim2.fromOffset(280,24),
        BackgroundTransparency=1,TextColor3=Color3.fromRGB(240,244,255),Font=Enum.Font.GothamBold,TextSize=12},modal)
    local a,b,straight=routeDiag.exit,routeDiag.safe,routeDiag.straight
    local copying=false
    local markExit=button('Saída',8,38,88,modal)local markSafe=button('Safe',104,38,88,modal)
    local align=button('Reto ON',200,38,88,modal)
    local apply=button('Aplicar',8,78,88,modal)local clear=button('Limpar',200,78,88,modal)
    local deliver=button('Entrega ON',104,78,88,modal)deliver.TextSize=11
    local record=button('Gravar 90 s',8,118,136,modal)local npc=button('AKZ OFF',152,118,136,modal)
    local text=ui('TextBox',{Text='',TextWrapped=true,MultiLine=true,ClearTextOnFocus=false,TextEditable=false,
        Position=UDim2.fromOffset(8,158),Size=UDim2.fromOffset(280,90),BackgroundColor3=Color3.fromRGB(25,29,40),
        Font=Enum.Font.Code,TextSize=9,TextColor3=Color3.fromRGB(235,241,255),TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top},modal)
    local copy=button('Copiar',8,258,136,modal)local done=button('Fechar',152,258,136,modal)
    local ownLinks={}
    local function wire(signal,fn)ownLinks[#ownLinks+1]=signal:Connect(fn)end
    local function fmt(v)return v and string.format('(%.3f, %.3f, %.3f)',v.X,v.Y,v.Z)or 'não marcado'end
    local function refresh()
        if not modal.Parent then return end
        align.Text=straight and 'Reto ON'or 'Reto OFF'
        record.Text=routeDiag.recording and 'Parar gravação'or 'Gravar 90 s'
        npc.Text=routeDiag.enabled and 'AKZ ON'or 'AKZ OFF'
        deliver.Text=petTransit.enabled and 'Entrega ON'or 'Entrega OFF'
        if not copying then
            text.Text='Saída: '..fmt(a)..'\nSafe: '..fmt(b)..'\nSafe reta: '..fmt(routeDiag.aligned)
                ..'\nAKZ: '..(routeDiag.npc and path(routeDiag.npc)or 'não encontrado')..'\n'..routeDiag.state
        end
    end
    routeDiag.refresh=refresh
    local function mark(which)
        local _,root=avatarBody()if not root then title.Text='Aguardando personagem'return end
        copying=false text.TextEditable=false
        if which=='Saída'then a=root.Position else b=root.Position end title.Text=which..' marcado'refresh()
    end
    wire(markExit.Activated,function()mark('Saída')end)wire(markSafe.Activated,function()mark('Safe')end)
    wire(align.Activated,function()straight=not straight refresh()end)
    wire(apply.Activated,function()local _,message=routeDiag.apply(a,b,straight,true)title.Text=message refresh()end)
    wire(clear.Activated,function()routeDiag.clear()a=nil b=nil title.Text='Pontos limpos'refresh()end)
    wire(record.Activated,function()routeDiag.record()refresh()end)
    wire(npc.Activated,function()routeDiag.setEnabled(not routeDiag.enabled)refresh()end)
    wire(deliver.Activated,function()petTransit.setEnabled(not petTransit.enabled)refresh()end)
    wire(copy.Activated,function()
        local content=routeDiag.report()
        local ok=false if type(setclipboard)=='function'then ok=pcall(setclipboard,content)end
        if ok then title.Text='Copiado'else copying=true text.Text=content text.TextEditable=true text:CaptureFocus()text.SelectionStart=1 text.CursorPosition=#content+1 title.Text='Selecionado · copie pelo celular'end
    end)
    wire(done.Activated,function()modal:Destroy()end)
    wire(modal.Destroying,function()
        for _,c in ipairs(ownLinks)do c:Disconnect()end ownLinks={}
        if routeDiag.refresh==refresh then routeDiag.refresh=nil end
        if popup==modal then popup=nil end
    end)
    refresh()
end

local function showReport()
    auto2x.pause()
    minePrep.pause()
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
        local folder=eggFolder()
        if folder and item.root:IsDescendantOf(folder)then
            local info=eggInfo(item.root)
            nearSnapshot[#nearSnapshot+1]='OVO vida='..tostring(info.health)..' fonte='..tostring(info.source)..' fim='..tostring(info.reason)
            for _,signal in ipairs(info.signals or {})do nearSnapshot[#nearSnapshot+1]='OVO_ATR '..signal end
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
connect(limitButton.Activated,showFence)
connect(routeButton.Activated,showRoute)
connect(nearButton.Activated,readNear)
connect(miniButton.Activated,function()panel.Visible=false mini.Visible=true end)
connect(mini.Activated,function()panel.Visible=true mini.Visible=false end)
local drag
local panelScale=ui('UIScale',{Scale=1},panel)
local lastViewX,lastViewY
local function fitPanel()
    local camera=workspace.CurrentCamera
    local viewport=camera and camera.ViewportSize
    if not viewport or viewport.X<=16 or viewport.Y<=48 then return end
    local scale=math.min(1,(viewport.X-16)/312,(viewport.Y-48)/384)
    local width,height=312*scale,384*scale
    local p,a=panel.Position,panel.AnchorPoint
    local x=p.X.Scale*viewport.X+p.X.Offset-a.X*width
    local y=p.Y.Scale*viewport.Y+p.Y.Offset-a.Y*height
    panelScale.Scale=scale
    panel.AnchorPoint=Vector2.new(0,0)
    panel.Position=UDim2.fromOffset(math.clamp(x,8,math.max(8,viewport.X-width-8)),
        math.clamp(y,40,math.max(40,viewport.Y-height-8)))
    lastViewX,lastViewY=viewport.X,viewport.Y
end
local function beginDrag(input)
    if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
        fitPanel()
        drag={input=input,start=input.Position,position=panel.Position,mouse=input.UserInputType==Enum.UserInputType.MouseButton1}
    end
end
connect(title.InputBegan,beginDrag)
connect(footer.InputBegan,beginDrag)
connect(status.InputBegan,beginDrag)
connect(UIS.InputChanged,function(input)
    if drag and(input==drag.input or(drag.mouse and input.UserInputType==Enum.UserInputType.MouseMovement))then
        local delta=input.Position-drag.start
        panel.Position=UDim2.fromOffset(drag.position.X.Offset+delta.X,drag.position.Y.Offset+delta.Y)
        fitPanel()
    end
end)
connect(UIS.InputEnded,function(input)
    if drag and(input==drag.input or(drag.mouse and input.UserInputType==Enum.UserInputType.MouseButton1))then drag=nil end
end)
fitPanel()
connect(Run.RenderStepped,function()
    local camera=workspace.CurrentCamera
    local viewport=camera and camera.ViewportSize
    if viewport and(viewport.X~=lastViewX or viewport.Y~=lastViewY)then drag=nil fitPanel()end
end)

local function close()
    if not alive then return end
    petRun.setEnabled(false)
    setEggActive(false)
    Run:UnbindFromRenderStep(EGG_BIND)
    speed.armed=false speed.pending=nil speed.serial=speed.serial+1 speedDetach()
    auto2x.close()
    minePrep.close()
    eggFloat.close()
    petTransit.close()
    routeDiag.close()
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
    eggFloat.tick()
    local okRoute,errRoute=safe(routeDiag.tick)
    if not okRoute then routeDiag.recording=false routeDiag.state='Erro: '..clean(errRoute)end
    local okTransit,errTransit=safe(petTransit.tick)
    if not okTransit then petTransit.fail('Erro no transporte: '..clean(errTransit))end
    tickNotices()
    local okPet=safe(petRun.tick)
    if not okPet then petRun.setEnabled(false)petRun.state='Erro · veja relatório'end
    petRun.status.Text=petRun.state
    tickSpeed()
    local okPrep=safe(minePrep.tick)
    if not okPrep then setEggActive(false)minePrep.state='Erro na preparação · veja relatório'end
    local ok2x=safe(auto2x.tick)
    if not ok2x then auto2x.setEnabled(false)auto2x.status.Text="Erro no detector · veja relatório"end
    eggRun.controlElapsed=(eggRun.controlElapsed or 0)+dt
    if eggRun.active and (eggRun.urgent or eggRun.controlElapsed>=.05)then
        eggRun.urgent=false eggRun.controlElapsed=0
        local ok=safe(tickEgg)
        if not ok then setEggActive(false)eggRun.state='Erro, veja Relatorio'eggLog('ERRO_AUTO_EGG')end
    end
    eggStatus.Text=eggRun.state
    if recording and now>=expires then recording=false end
    capture.Text=recording and ("Parar "..math.max(0,math.ceil(expires-now))) or "Gravar 45 s"
    if elapsed<0.1 then return end
    elapsed=0
    local processed=0
    for root in pairs(dirty)do
        dirty[root]=nil
        if records[root] and root:IsDescendantOf(workspace)then inspect(root)processed=processed+1 end
        if processed>=20 then break end
    end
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
    status.Text=shownCount.." marcados · mínimo "..rateText(minimum).." · "..errors.." erros"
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
