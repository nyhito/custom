-- V35 | PETS POR VALOR | BUILD V35-20261217-A
-- Pets por Valor v35 | Primeira interação rápida no alvo escolhido, com duração nativa e retentativas normais.
-- Lê ProximityPrompt, BillboardGui, atributos e Values. Não lê scripts ou remotes.
-- Reexecute para reiniciar. Passe ("off") para remover tudo.
local VERSION = "V35"
local BUILD = "V35-20261217-A"
local request = ...
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Prompts = game:GetService("ProximityPromptService")
local UIS = game:GetService("UserInputService")
local me = Players.LocalPlayer
local playerGui = me:WaitForChild("PlayerGui")
local ID = "PetsPorValorV35"
for _,id in ipairs({'PetsInfernaisV2','PetsPorValorV3','PetsPorValorV4','PetsPorValorV5','PetsPorValorV6','PetsPorValorV7','PetsPorValorV8','PetsPorValorV9','PetsPorValorV10','PetsPorValorV11','PetsPorValorV12','PetsPorValorV13','PetsPorValorV14','PetsPorValorV15','PetsPorValorV16','PetsPorValorV17','PetsPorValorV18','PetsPorValorV19','PetsPorValorV20','PetsPorValorV21','PetsPorValorV22','PetsPorValorV23','PetsPorValorV24','PetsPorValorV25','PetsPorValorV26','PetsPorValorV27','PetsPorValorV28','PetsPorValorV29','PetsPorValorV30','PetsPorValorV31','PetsPorValorV32','PetsPorValorV33','PetsPorValorV34',ID})do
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
local raritySet,moneyNumber,moneyUnit=nil,'10','T'
local farmArea,farmJournal,farmPrefs,autoIndex
local notificationsEnabled = true
local dirty, nearSnapshot = {}, {}
local alive, enabled, recording = true, true, false
local clickOwner
local roots, records, markers, links = {}, {}, {}, {}
local now, elapsed, cursor, shownCount = 0, 0, 1, 0
local filterEpoch = 0
local lines, omitted, errors, expires = {}, 0, 0, 0
local status={Text=''}
local close,serverGuard,farmWatch,consoleCare
local farmRevision,lastFarmEgg=0,nil
local function farmProgress()farmRevision=farmRevision+1 end
local hub={controls={},labels={},last={},loaded=false,muting=false}

local function ui(class, props, parent)
    local obj = Instance.new(class)
    for key,value in pairs(props) do obj[key] = value end
    obj.Parent = parent
    return obj
end
local gui = ui("ScreenGui",{Name=ID,ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=50},playerGui)
pcall(function() gui.ScreenInsets=Enum.ScreenInsets.None end)
local unload = ui("BindableEvent",{Name="Unload"},gui)
local effects=ui('Folder',{Name='PetsValorV35_Efeitos'},workspace)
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
-- Perfis da captura akz.rbxl. O piso carregado pode atualizar os limites desta sessão.
farmArea={name='Galaxy',index=9,useBounds=false,orders={},pending=nil,safeThreshold=-349.651337}
do
    local definitions={
        {'Forest','Rzze',-474.703979,-349.703979,{'ForestEgg','RockEgg','SwampEgg'}},
        {'Desert','lao',-630.953979,-474.703979,{'CactusEgg','BonesEgg','ScorpionEgg'}},
        {'Snowy','Litch',-826.266479,-630.953979,{'FrozenEgg','FrostyEgg','YetiEgg'}},
        {'Candy','LELOUCH',-1070.407104,-826.266479,{'RainbowEgg','EasterBunnyEgg','CandyEgg'}},
        {'Lake','NINJABR',-1375.582993,-1070.406998,{'GooeyEgg','TreeEgg','LakeEgg'}},
        {'Under Water','GENULAS',-1757.052612,-1375.582886,{'SeaStonesEgg','SeaEgg','WaterEgg'}},
        {'Volcano','Realestk',-2233.889893,-1757.052734,{'AngelEgg','FallenAngelEgg','VolcanicEgg'}},
        {'Blossom','HISOKA',-2829.936310,-2233.889862,{'BambooEgg','BlossomEgg','FortuneEgg'}},
        {'Galaxy','Akz',-3574.994354,-2829.936310,{'StarryEgg','SunEgg','BlackHoleEgg'}},
    }
    farmArea.catalog={}farmArea.names={}farmArea.eggSlots=0
    for index,def in ipairs(definitions)do
        local profile={index=index,name=def[1],boss=def[2],xmin=def[3],xmax=def[4],zmin=-48.952148,zmax=81.047852,eggs=def[5]}
        farmArea.catalog[profile.name]=profile farmArea.names[index]=profile.name
        farmArea.eggSlots=math.max(farmArea.eggSlots,#profile.eggs)
    end
    farmArea.profile=farmArea.catalog.Galaxy
    function farmArea.node()
        local a=workspace:FindFirstChild('Zones')local b=a and a:FindFirstChild('Zones')
        return b and b:FindFirstChild(farmArea.name)
    end
    function farmArea.kind(name)
        local k=normalize(name:gsub('^%s*%d+%s*:%s*','')):gsub(' ','')
        if k=='staregg'then k='starryegg'end
        for _,egg in ipairs(farmArea.profile.eggs)do
            if normalize(egg):gsub(' ','')==k then
                if egg=='StarryEgg'then return 'Star'end
                if egg=='SunEgg'then return 'Sun'end
                return egg
            end
        end
    end
    function farmArea.queue()
        if autoIndex and autoIndex.enabled and farmArea.name==autoIndex.area then return autoIndex.eggs()end
        local q=farmArea.orders[farmArea.name]
        if not q then
            q={}
            for _,egg in ipairs(farmArea.profile.eggs)do
                if farmArea.name~='Galaxy'or egg~='BlackHoleEgg'then q[#q+1]=farmArea.kind(egg)end
            end
            farmArea.orders[farmArea.name]=q
        end
        return q
    end
    function farmArea.includes(kind)
        for _,v in ipairs(farmArea.queue())do if v==kind then return true end end
        return false
    end
    function farmArea.contains(position,margin)
        local p=farmArea.profile local m=margin or 0
        return position.X>=p.xmin+m and position.X<=p.xmax-m and position.Z>=p.zmin+m and position.Z<=p.zmax-m
    end
    function farmArea.zoneOf(root,cf)
        local index=root and tonumber(root:GetAttribute('ZoneIndex'))
        if index and farmArea.names[index]then return farmArea.names[index]end
        local pos=cf and cf.Position
        if pos then for _,name in ipairs(farmArea.names)do
            local p=farmArea.catalog[name]
            if pos.X>=p.xmin and pos.X<=p.xmax and pos.Z>=p.zmin and pos.Z<=p.zmax then return name end
        end end
        return '?'
    end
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
    local chosen,base,worldRoot
    local world=workspace:FindFirstChild('WorldAnimals')
    while node and node~=workspace do
        if node:IsA("Tool") or node:IsA("Accessory") or node:IsA("Camera") then return end
        if node:IsA("Model") and Players:GetPlayerFromCharacter(node) then return end
        if node:IsA("BasePart") and not base then base=node end
        if node.Parent==world and(node:IsA('Model')or node:IsA('BasePart'))then worldRoot=node end
        if node:IsA("Model") and not chosen and not containers[normalize(node.Name)] then chosen=node end
        node=node.Parent
    end
    return worldRoot or chosen or base
end
local function decimal(text,abbreviated)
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
        if before and #after==3 and not abbreviated then text=before..after else text=text:gsub(',','.')end
    end
    return tonumber(text)
end
local UNITS={['']=1,K=1e3,M=1e6,B=1e9,T=1e12,Q=1e15,QA=1e15,QI=1e18}
local function parseMoney(value,defaultUnit,needRate)
    if type(value)~='string' then return end
    local s=value:gsub('<.->',''):gsub('\194\160',''):gsub('\226\128\175',''):gsub('\226\128\137',''):gsub('\226\128\139',''):upper():gsub('%s+','')
    s=s:gsub('^R%$',''):gsub('^%$','')
    if needRate and not s:match('/S$') then return end
    s=s:gsub('/S$','')
    local digits,unit=s:match('^([%d][%d%.,]*)([A-Z]*)$')
    if not digits then return end
    if unit=='' and defaultUnit then unit=defaultUnit end
    local n=decimal(digits,unit~='')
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
    local main=child(root,'HumanoidRootPart')or(root:IsA('Model')and root.PrimaryPart)
        or root:FindFirstChild('HumanoidRootPart',true)or root:FindFirstChildWhichIsA('BasePart',true)
    return main and main:IsA('BasePart')and main or nil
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
local function acceptsRarity(rarity)return not raritySet or raritySet[rarity]==true end
local function textObject(obj)return obj and(obj:IsA('TextLabel')or obj:IsA('TextButton'))end
local function cashLabel(board)
    local section=child(board,'CashPerSecond')
    local exact=child(section,'CashPerSecond')
    if textObject(exact)then return exact end
    if textObject(section)then return section end
    if not section then return end
    local chosen,amount,fallback
    for _,label in ipairs(section:GetDescendants())do
        if textObject(label)then
            local node,blocked=label.Parent,false
            while node and node~=section do
                if node.Name=='SelfDestructTimer'then blocked=true break end
                node=node.Parent
            end
            if not blocked then
                fallback=fallback or label
                local value=parseMoney(label.Text,nil,true)
                if value then
                    if amount and amount~=value then return end
                    chosen,amount=label,value
                end
            end
        end
    end
    return chosen or fallback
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
    local moneyLabel=cashLabel(board)
    local raritySection=child(board,'Rarity')
    local rarityLabel=child(raritySection,'RarityLabel')or child(board,'RarityLabel')or(textObject(raritySection)and raritySection)
    local main=bodyOf(root)
    local prompt=child(child(main,'PickupPoint'),'AnimalPickup')
    if not prompt then prompt=root:FindFirstChild('AnimalPickup',true)end
    local display=(prompt and prompt:IsA('ProximityPrompt') and prompt.ObjectText~='' and prompt.ObjectText)
        or root:GetAttribute('DisplayName') or root.Name
    display=clean(display)
    local key=one(names(display)) or one(names(root.Name))
    local rarityAttr=root:GetAttribute('Rarity')
    local rarityStr=type(rarityAttr)=='string'and normalize(rarityAttr)~=''and rarityAttr or (rarityLabel and rarityLabel.Text)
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
    local matched=income~=nil and income>=minimum and acceptsRarity(rarity)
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
        validPet=not base and not egg and visible and cf~=nil and rootOf(root)==root,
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
    local world=workspace:FindFirstChild('WorldAnimals')
    if obj.Parent==world and(obj:IsA('Model')or obj:IsA('BasePart'))then add(obj,nil,baseline)
    elseif obj:IsA("ProximityPrompt") then add(obj,nil,baseline)
    elseif obj:IsA("TextLabel") or obj:IsA("TextButton") then
        if obj:FindFirstAncestorWhichIsA("BillboardGui") then add(obj,nil,baseline) end
    elseif obj:IsA("Model") and (next(names(obj.Name)) or obj:GetAttribute("Rarity")~=nil) then add(obj,nil,baseline) end
end
local function forgetRecord(root)
    local record=records[root]
    if record then for _,c in ipairs(record.signals)do c:Disconnect()end end
    records[root]=nil dirty[root]=nil
end
-- Avisos nativos do Obsidian, com som e duração curta.
local notices, noticeCount = {}, 0
local noticeSound=ui('Sound',{Name='SomAvisoPet',SoundId='rbxasset://sounds/electronicpingshort.wav',
    Volume=3,PlaybackSpeed=.85,Looped=false},gui)
local function dismissNotice(row)
    if row.native and type(row.native.Destroy)=='function'then pcall(function()row.native:Destroy('manual')end)end
end
local function notice(data)
    if not notificationsEnabled or not hub.loaded or not hub.library or hub.library.Unloaded then return end
    pcall(function()noticeSound.TimePosition=0 noticeSound:Play()end)
    if #notices==3 then dismissNotice(table.remove(notices,1))end
    local ok,native=pcall(function()return hub.library:Notify({Title='$'..rateText(data.income),Description=data.rarityText,Time=1})end)
    if ok then notices[#notices+1]={native=native,start=now}noticeCount=noticeCount+1 end
    return ok
end
local function tickNotices()
    for i=#notices,1,-1 do
        if now-notices[i].start>=1.5 then dismissNotice(table.remove(notices,i))end
    end
end
local function clearNotices()
    pcall(function()noticeSound:Stop()end)
    for _,row in ipairs(notices)do dismissNotice(row)end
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
        local function touch()
            if alive and records[root]==record then dirty[root]=true if hub.petWake then hub.petWake(root)end end
        end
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
    record.firstRead=true
    local qualifies=data.confirmed and not inBase(root)
    if qualifies then
        if farmJournal and farmJournal.detect then farmJournal.detect(root,data)end
        if record.alertEpoch~=filterEpoch and not silent and notificationsEnabled then
            if notice(data)then record.alertEpoch=filterEpoch record.notified=true end
        end
        if enabled then makeBox(root,data)else clear(root)end
    else clear(root)end

end
-- Auto Egg navega com Humanoid:Move; a picareta usa a ativação normal da Tool.
local Paths=game:GetService('PathfindingService')
local eggButton,eggStatus,petRun,minePrep,galaxyFence,petPickup,eggFloat,routeDiag,petTransit
local EGG_STANDOFF=2.5
local EGG_MIN_GAP=1.0
local eggRun={active=false,token=0,nextSearch=0,skips=setmetatable({},{__mode='k'}),trace={},state='Desligado',
    order='Fila',roundKind='Star'}
local EGG_BIND='PetsAutoEggV35_'..tostring(me.UserId)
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
    if zone then return zone==farmArea.index end
    local source=root:GetAttribute('ContentSource')
    local key=type(source)=='string'and source:lower():gsub('%s+','')
    return key and key:find('.'..farmArea.name:lower():gsub('%s+','')..'eggs.',1,true)~=nil
end
local function titanicEgg(root)
    if root:GetAttribute('Titanic')==true or root:GetAttribute('SpawnTitanic')==true then return true end
    if normalize(root:GetAttribute('SpawnSizeClass'))=='titanic'then return true end
    local function named(value)
        if type(value)~='string'then return false end
        local text=normalize(value:gsub('([a-z])([A-Z])','%1 %2'))
        return text:match('%f[%w]titanic%f[%W]')~=nil or text=='titanicegg'
    end
    if named(root.Name)then return true end
    for _,attribute in ipairs({'EggType','DisplayName','SourceAssetName','ContentSource'})do
        if named(root:GetAttribute(attribute))then return true end
    end
    return false
end
local function farmEggKind(root)
    if titanicEgg(root)then return 'Titanic'end
    local function identify(value,sourcePath)
        if type(value)~='string'then return end
        if sourcePath then value=value:match('([^%.]+)$')or value end
        return farmArea.kind(value)
    end
    local kind=identify(root.Name)
    if kind then return farmArea.includes(kind)and kind or nil end
    for _,attribute in ipairs({'EggType','DisplayName','SourceAssetName','ContentSource'})do
        local detected=identify(root:GetAttribute(attribute),attribute=='ContentSource')
        if detected then return farmArea.includes(detected)and detected or nil end
    end
    return kind
end
local function allowedFarmEgg(root)return farmEggKind(root)~=nil end
function eggRun.setOrder(value)
    eggRun.order='Fila'
    eggRun.round=nil eggRun.roundIndex=1 eggRun.roundKind=farmArea.queue()[1]eggRun.nextSearch=now
    playerGui:SetAttribute('CMGalaxyEggOrder',eggRun.order)
end
local function eggInfo(root)
    local folder=eggFolder()
    if not folder or not root.Parent or not root:IsDescendantOf(folder)then return {done=true,reason='removido_local'}end
    if not galaxyEgg(root)then return {done=true,reason='fora_bioma'}end
    if not allowedFarmEgg(root)then return {done=true,reason='tipo_ignorado_so_Sun_Star_Titanic'}end
    local cf,size=compact(root)
    if not cf then return {done=true,reason='sem_corpo_local'}end
    if not isEgg(root)and not titanicEgg(root)then return {done=true,reason='transformado_local'}end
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
local function releaseEggRoute(keepInput)
    eggRun.token=eggRun.token+1
    local r=eggRun.route
    eggRun.route=nil
    if not r then return end
    if r.blocked then r.blocked:Disconnect()end
    if not keepInput and r.walking and r.hum.Parent then r.hum:Move(Vector3.zero,false)end
    if r.path and not r.pending then r.path:Destroy()end
end
local function planar(vector)return Vector3.new(vector.X,0,vector.Z)end
local function simplifyWalk(points)
    local result,original={points[1]},{1}
    for i=2,#points-1 do
        local a,b,c=result[#result],points[i],points[i+1]
        local incoming,outgoing=planar(b.Position-a.Position),planar(c.Position-b.Position)
        local straight=a.Action==Enum.PathWaypointAction.Walk and b.Action==Enum.PathWaypointAction.Walk
            and c.Action==Enum.PathWaypointAction.Walk and incoming.Magnitude>.01 and outgoing.Magnitude>.01
            and incoming.Unit:Dot(outgoing.Unit)>.995 and math.abs(a.Position.Y-b.Position.Y)<.75
            and math.abs(b.Position.Y-c.Position.Y)<.75
        if not straight then result[#result+1]=b original[#original+1]=i end
    end
    result[#result+1]=points[#points]original[#original+1]=#points
    return result,original
end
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
    local elapsed=math.clamp(now-(reach.checkedAt or now),0,.2)
    reach.checkedAt=now
    local damaged=type(info.health)=='number'and(type(reach.health)~='number'or info.health<reach.health)
    reach.health=info.health
    if damaged then
        farmProgress()
        reach.swings=0 reach.started=nil reach.nativeStarted=nil reach.idle=0 reach.recovered=nil
        return
    end
    local native=minePrep.mode=='Auto Swing do jogo'
    local trying=eggRun.parked and minePrep.ready and(minePrep.canRetry()or reach.started~=nil)
    if not trying then reach.nativeStarted=nil return end
    reach.idle=(reach.idle or 0)+elapsed
    if native then reach.nativeStarted=reach.nativeStarted or now else reach.nativeStarted=nil end
    if native and reach.idle>=1.4 then
        minePrep.forceTarget=info.root
        eggLog('SWING_RETOMADA '..info.root.Name)
    end
    if reach.idle>=(type(info.health)=='number'and 12 or 45)then return 'sem_progresso_de_mineracao' end
    if reach.idle>=4.5 and not reach.recovered then
        reach.recovered=true minePrep.retry(info.root)
        eggLog('SWING_REEQUIPAR '..info.root.Name)
        return
    end
    local attempted=native and reach.nativeStarted and now-reach.nativeStarted>=1.4
        or(not native and reach.swings>=3 and reach.started and now-reach.started>=1.1)
    -- Anéis decorativos ampliam a caixa. Só aproxima após tentativas reais sem queda de HP.
    if type(info.health)~='number'or not attempted then return end
    local wide=math.max(info.size.X,info.size.Z)>=12
    if not wide and reach.idle<2.8 then return end
    reach.swings=0 reach.started=nil reach.nativeStarted=nil
    local limit=math.max(info.size.X,info.size.Z)/2+EGG_STANDOFF
    local before=reach.inset
    reach.inset=math.min(limit,before+(wide and math.clamp((limit-before)*.5,6,24)or 1.5))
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
local function driveEgg(hum,root,point,cornerSpeed,dt,glide)
    local offset=planar(point-root.Position)
    local distance=offset.Magnitude
    if distance<.05 then brakeEgg(hum,root)return end
    local heading=offset.Unit
    local velocity=root.AssemblyLinearVelocity
    local horizontal=planar(velocity)
    local actualSpeed=horizontal.Magnitude
    local arrivalDistance=math.max(7,actualSpeed*math.max(dt,1/120)*2+2)
    if glide and distance>arrivalDistance then
        -- Preserva a velocidade real; corrige só o rumo quando o gelo carrega para o lado.
        hum:Move(heading,false)
        local accelerate=actualSpeed<hum.WalkSpeed
        if hum.FloorMaterial~=Enum.Material.Air and(accelerate or(actualSpeed>.1 and horizontal.Unit:Dot(heading)<.995))then
            local speed=accelerate and math.min(hum.WalkSpeed,actualSpeed+math.max(40,hum.WalkSpeed*5)*dt)or actualSpeed
            local motion=heading*speed
            if galaxyFence and galaxyFence.enforced()then motion=galaxyFence.limit(root.Position,motion,dt)end
            root.AssemblyLinearVelocity=Vector3.new(motion.X,velocity.Y,motion.Z)
        end
        restoreEggFacing()
        return
    end
    local topSpeed=math.max(0,hum.WalkSpeed,glide and actualSpeed or 0)
    local deceleration=math.max(60,topSpeed*8)
    local desired=math.min(topSpeed,math.sqrt(cornerSpeed*cornerSpeed+2*deceleration*math.max(0,distance-.08)))
    -- Evita passar do ponto em um frame quando o personagem está muito rápido.
    desired=math.min(desired,distance/math.max(dt*1.35,.035))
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

local function keepEggInRound()
    if eggRun.round and eggRun.target and farmEggKind(eggRun.target)==eggRun.roundKind then
        eggRun.round[eggRun.target]=true
    end
end
local function setEggActive(value,coast)
    if not value then keepEggInRound()end
    eggRun.active=value
    if minePrep then minePrep.reset(value)end
    local hum,root=avatarBody()
    if not value and not coast and hum and root then brakeEgg(hum,root)end
    releaseEggPark()
    restoreEggFacing()
    disconnectEggWatch()
    releaseEggRoute(coast)
    eggRun.target=nil eggRun.info=nil eggRun.reach=nil eggRun.nextSearch=now eggRun.priorityAt=0
    eggRun.state=value and 'Procurando ovo' or 'Desligado'
    if eggButton then eggButton.Text=value and 'Auto Egg ON' or 'Auto Egg OFF'end
    if eggFloat then eggFloat.cancelTap()eggFloat.refresh()end
    eggLog('AUTO_EGG '..tostring(value))
end
local function finishEgg(reason,cooldown,coast)
    local target=eggRun.target
    local hum,root=avatarBody()
    if not coast and hum and root then brakeEgg(hum,root)end
    releaseEggPark()
    disconnectEggWatch()
    if target then
        eggLog('EGG_FIM '..target.Name..' motivo='..reason)
        eggRun.skips[target]=now+(cooldown or 5)
    end
    releaseEggRoute(coast)
    eggRun.target=nil eggRun.info=nil eggRun.reach=nil eggRun.nextSearch=now eggRun.attempts=0
end
local function takeEgg(target,info)
    if target~=lastFarmEgg then lastFarmEgg=target farmProgress()end
    eggRun.target,eggRun.info=target,info
    eggRun.reach={target=target,health=info.health,inset=0,swings=0}
    eggRun.attempts=0 eggRun.state=titanicEgg(target)and 'Indo ao Titanic'or 'Indo ao ovo'
    watchEggTarget(target)
    eggLog('EGG_ALVO '..target.Name..' vida='..tostring(info.health)..' fonte='..tostring(info.source))
    for _,signal in ipairs(info.signals)do eggLog('EGG_SINAL '..signal)end
    if not info.health then eggLog('EGG_SEM_VIDA aguardando estado de quebra ou remocao local')end
end
function eggRun.findTitanic(root)
    local folder=eggFolder()
    if not folder or not galaxyFence.ready then return end
    if now<(eggRun.titanicScanAt or 0)then
        local cached=eggRun.titanicCached
        if not cached then return end
        if cached.root:IsDescendantOf(folder)and(not eggRun.skips[cached.root]or eggRun.skips[cached.root]<=now)then
            local info=eggInfo(cached.root)
            if not info.done then cached.info=info return cached end
        end
    end
    eggRun.titanicScanAt=now+.15
    local best,distance
    for _,obj in ipairs(folder:GetChildren())do
        if (obj:IsA('Model')or obj:IsA('BasePart'))and titanicEgg(obj)and galaxyEgg(obj)
            and(not eggRun.skips[obj]or eggRun.skips[obj]<=now)then
            local cf=compact(obj)
            if cf and galaxyFence.allowed(cf.Position)then
                local d=(cf.Position-root.Position).Magnitude
                if not distance or d<distance then
                    local info=eggInfo(obj)
                    if not info.done then best={root=obj,info=info}distance=d end
                end
            end
        end
    end
    eggRun.titanicCached=best return best
end
local function selectEgg(root)
    local folder=eggFolder()
    if not folder then eggRun.state='Aguardando Realegg' return end
    local candidates={}
    for _,obj in ipairs(folder:GetChildren())do
        if (obj:IsA('Model')or obj:IsA('BasePart'))and(isEgg(obj)or titanicEgg(obj))and galaxyEgg(obj)and allowedFarmEgg(obj)
            and (not eggRun.skips[obj]or eggRun.skips[obj]<=now)then
            local cf=compact(obj)
            if cf and galaxyFence.ready and galaxyFence.allowed(cf.Position)then
                candidates[#candidates+1]={root=obj,d=(cf.Position-root.Position).Magnitude,kind=farmEggKind(obj)}
            end
        end
    end
    table.sort(candidates,function(a,b)return a.d<b.d end)
    local function take(candidate)
        local info=eggInfo(candidate.root)
        if not info.done then
            takeEgg(candidate.root,info)
            return true
        end
    end
    for _,candidate in ipairs(candidates)do
        if candidate.kind=='Titanic'and take(candidate)then return end
    end
    do
        -- Cada rodada captura os ovos disponíveis. Respawns aguardam a próxima rodada,
        -- evitando que Star novos impeçam para sempre a passagem pelos Sun.
        local queue=farmArea.queue()
        for _=1,#queue+1 do
            eggRun.roundIndex=math.clamp(eggRun.roundIndex or 1,1,math.max(1,#queue))
            eggRun.roundKind=queue[eggRun.roundIndex]
            if not eggRun.roundKind then break end
            if not eggRun.round then
                eggRun.round={}
                for _,candidate in ipairs(candidates)do
                    if candidate.kind==eggRun.roundKind then eggRun.round[candidate.root]=true end
                end
                eggLog('EGG_RODADA '..eggRun.roundKind)
            end
            for _,candidate in ipairs(candidates)do
                if candidate.kind==eggRun.roundKind and eggRun.round[candidate.root]then
                    eggRun.round[candidate.root]=nil
                    if take(candidate)then return end
                end
            end
            eggRun.round=nil eggRun.roundIndex=(eggRun.roundIndex%#queue)+1 eggRun.roundKind=queue[eggRun.roundIndex]
        end
        eggRun.round=nil
    end
    eggRun.state='Sem ovos disponíveis · '..farmArea.name
end
local function planEggPath(hum,root,info)
    releaseEggRoute(true)
    eggRun.attempts=(eggRun.attempts or 0)+1
    local _,point=eggGeometry(info,root.Position,true)
    if not galaxyFence.allowed(point)then finishEgg('aproximacao_fora_bioma',15)return end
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
    local clear,hit=pcall(function()
        local params=RaycastParams.new()params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={me.Character,info.root,effects}
        pcall(function()params.RespectCanCollide=true end)
        return workspace:Raycast(root.Position,Vector3.new(goal.X,root.Position.Y,goal.Z)-root.Position,params)
    end)
    if clear and not hit then
        r.pending=false r.direct=true
        r.points={{Position=root.Position,Action=Enum.PathWaypointAction.Walk},{Position=goal,Action=Enum.PathWaypointAction.Walk}}
        eggRun.state='Indo ao ovo'return
    end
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
        local drift=planar(root.Position-r.origin).Magnitude
        local tolerance=math.max(12,planar(root.AssemblyLinearVelocity).Magnitude*.5)
        if drift>tolerance then r.failed='origem_mudou' return end
        for i=2,#points do if not galaxyFence.allowed(points[i].Position)then r.failed='rota_sai_bioma'return end end
        r.points,r.original=simplifyWalk(points)
        r.blocked=r.path.Blocked:Connect(function(index)
            if eggRun.route==r and index>(r.original[r.index-1]or r.index-1)then r.failed='obstaculo' end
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
        releaseEggPark()releaseEggRoute()eggRun.state='Indo ao bioma · '..farmArea.name return
    end
    if minePrep and not minePrep.ready then eggRun.state=minePrep.state return end
    if now>=(eggRun.priorityAt or 0)then
        eggRun.priorityAt=now+.15
        if not eggRun.target or not titanicEgg(eggRun.target)then
            local candidate=eggRun.findTitanic(root)
            if candidate and candidate.root~=eggRun.target then
                keepEggInRound()minePrep.pause()
                releaseEggPark()restoreEggFacing()disconnectEggWatch()releaseEggRoute(true)
                takeEgg(candidate.root,candidate.info)
                eggLog('TITANIC_PRIORIDADE '..farmArea.name)
            end
        end
    end
    if not eggRun.target and now>=eggRun.nextSearch then
        eggRun.nextSearch=now+.6
        selectEgg(root)
    end
    if not eggRun.target then brakeEgg(hum,root)restoreEggFacing()return end
    if eggRun.refreshWatch then watchEggTarget(eggRun.target)end
    local info=eggInfo(eggRun.target)
    if info.done then
        finishEgg(info.reason,nil,true)
        selectEgg(root)
        if not eggRun.target then return end
        info=eggRun.info
    end
    if info.health~=eggRun.lastHealth then
        eggRun.lastHealth=info.health
        eggLog('EGG_VIDA '..eggRun.target.Name..'='..tostring(info.health))
    end
    eggRun.info=info
    local stuck=eggRun.checkReach(info)
    if stuck then
        minePrep.pause()finishEgg(stuck,30)
        selectEgg(root)
        if not eggRun.target then return end
        info=eggRun.info
    end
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
        releaseEggPark()driveEgg(hum,root,recovery,0,dt,true)eggRun.state='Indo ao bioma · '..farmArea.name return
    end
    if minePrep and not minePrep.ready then
        if eggRun.parked then brakeEgg(hum,root)else hum:Move(Vector3.zero,false)restoreEggFacing()end
        return
    end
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
        hum:Move(Vector3.zero,false)restoreEggFacing()return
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
    driveEgg(hum,root,point.Position,cornerSpeed,dt,r.index==#r.points)
end
Run:BindToRenderStep(EGG_BIND,Enum.RenderPriority.Character.Value+1,function(dt)
    if not alive then return end
    if petTransit and petTransit.active then
        local ok,err=safe(petTransit.move,dt)
        if not ok then petTransit.fail('Erro de transporte: '..clean(err))end
    elseif petRun and petRun.active then
        local ok=safe(petRun.move,dt)
        if not ok then
            if autoIndex and autoIndex.enabled then autoIndex.setEnabled(false)end
            petRun.setEnabled(false)petRun.state='Erro de movimento'
        end
    elseif farmArea.move and petRun.enabled and not eggRun.active then
        local ok=safe(farmArea.move,dt)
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
    function galaxyFence.allowed(position)
        if not galaxyFence.ready then return false end
        if farmArea.useBounds then return farmArea.contains(position,galaxyFence.margin-.01)end
        return galaxyFence.distance(position)>=galaxyFence.margin-.01
    end
    function galaxyFence.enforced()return galaxyFence.ready and not(petTransit and petTransit.active)and(eggRun.active or(petRun and petRun.active))end
    function galaxyFence.limit(position,motion,dt)
        if not galaxyFence.enforced()then return motion end
        if farmArea.useBounds then
            local p=farmArea.profile local m=galaxyFence.margin local span=math.max(dt*1.5,.035)
            return Vector3.new(math.clamp(motion.X,-math.max(0,position.X-p.xmin-m)/span,math.max(0,p.xmax-m-position.X)/span),0,
                math.clamp(motion.Z,-math.max(0,position.Z-p.zmin-m)/span,math.max(0,p.zmax-m-position.Z)/span))
        end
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
        if math.abs(safe.X-velocity.X)+math.abs(safe.Z-velocity.Z)>.001 then
            root.AssemblyLinearVelocity=Vector3.new(safe.X,velocity.Y,safe.Z)
        end
    end
    function galaxyFence.recovery(position)
        if galaxyFence.ready and farmArea.useBounds then
            if farmArea.contains(position,galaxyFence.margin-.01)then return end
            local p=farmArea.profile local m=galaxyFence.margin+6
            return Vector3.new(math.clamp(position.X,p.xmin+m,p.xmax-m),position.Y,math.clamp(position.Z,p.zmin+m,p.zmax-m))
        end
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
        if not farmArea.applying then farmArea.useBounds=false end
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
petPickup={state='Aguardando',attempts=0,triggered=0,retryInterval=5,missingTimeout=40,fastFirst=false,
    shown=setmetatable({},{__mode='k'}),joints=setmetatable({},{__mode='k'})}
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
    function petPickup.suspend()release(petPickup.pending)end
    function petPickup.pause()
        local s=petPickup.pending
        if s then release(s)s.moving=true end
    end
    function petPickup.resume()
        local s=petPickup.pending
        if s then
            s.moving=false s.triggered=nil s.next=now
            s.reviewAt=now+math.max(petPickup.retryInterval,s.duration+.25)
        end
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
    function petPickup.location(prompt)
        if not prompt or not prompt:IsA('ProximityPrompt')or not prompt.Parent then return end
        return anchor(prompt),math.max(0,prompt.MaxActivationDistance-.25)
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
        local cached=petPickup.joints[target]
        if cached and cached.character==character and cached.joint.Parent then
            local a,b=cached.joint.Part0,cached.joint.Part1
            if a and b and((a:IsDescendantOf(character)and b:IsDescendantOf(target))
                or(b:IsDescendantOf(character)and a:IsDescendantOf(target)))then return true end
        end
        petPickup.joints[target]=nil
        for _,scope in ipairs({character,target})do
            for i,joint in ipairs(scope:GetDescendants())do
                if i>300 then break end
                if joint:IsA('WeldConstraint')or joint:IsA('JointInstance')then
                    local a,b=joint.Part0,joint.Part1
                    if a and b and((a:IsDescendantOf(character)and b:IsDescendantOf(target))
                        or(b:IsDescendantOf(character)and a:IsDescendantOf(target)))then
                        petPickup.joints[target]={character=character,joint=joint}return true
                    end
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
        if s.attempts==0 and not s.triggered then return end
        for tool in pairs(tools())do
            local name=normalize(tool.Name)
            if not s.before[tool]and(name==s.name or name==s.rootName)then return 'Nova Tool: '..tool.Name,tool end
        end
    end
    local function validPrompt(prompt,target)
        return prompt and prompt:IsA('ProximityPrompt')and prompt:IsDescendantOf(target)and rootOf(prompt)==target
    end
    local function refresh(s,data)
        local best,score
        local function consider(prompt)
            if not validPrompt(prompt,s.target)then return end
            local rank=(prompt.Enabled and 4 or 0)+(petPickup.shown[prompt]==true and 8 or 0)
            if not best or rank>score then best,score=prompt,rank end
        end
        consider(data and data.prompt)
        for i,node in ipairs(s.target:GetDescendants())do
            if i>160 then break end
            if node.Name=='AnimalPickup'then consider(node)end
        end
        if best~=s.prompt then release(s)s.prompt=best s.triggered=nil end
        s.duration=best and math.max(0,best.HoldDuration)or 0
        s.refreshAt=now+petPickup.retryInterval
        petRun.prompt=best petPickup.duration=s.duration
    end
    function petPickup.start(data)
        if petPickup.pending or not petRun.target then return end
        local s={target=petRun.target,before=tools(),name=normalize(data.name),
            rootName=normalize(petRun.target.Name),duration=0,next=now,attempts=0}
        petPickup.pending=s refresh(s,data)
        petPickup.receipt=nil petPickup.cargo=nil petPickup.state='Preparando interação'petPickup.targetName=data.name
    end
    function petPickup.fastReady(hum,root)
        local s=petPickup.pending
        if not s or s.moving then return false end
        local first=petPickup.fastFirst and s.attempts==0
        local finishing=s.firstFast and s.attempts==1 and(s.held or s.triggered)
        if not(first or finishing)or hum.PlatformStand or hum.Sit or root.Anchored or hum.FloorMaterial==Enum.Material.Air then return false end
        if not validPrompt(s.prompt,s.target)or not s.prompt.Enabled or petPickup.shown[s.prompt]==false then return false end
        local point,range=petPickup.location(s.prompt)
        return point~=nil and(root.Position-point).Magnitude<=range and visible(s,root,point)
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
            farmProgress()
            if farmJournal then farmJournal.collect(s.target)end
            release(s)petPickup.receipt=owned petPickup.state='Coleta confirmada no cliente'
            petPickup.cargo={model=s.target,item=item,character=me.Character}
            petPickup.pending=nil return 'confirmed',owned
        end
        if hum.PlatformStand or hum.Sit or hum.FloorMaterial==Enum.Material.Air then
            release(s)petPickup.state='Aguardando controle para interagir'return 'waiting'
        end
        if s.held and now+1e-6>=s.ends then release(s)end
        local world=workspace:FindFirstChild('WorldAnimals')
        if not world or not s.target:IsDescendantOf(world)then
            release(s)
            petPickup.state='Pet ausente · aguardando confirmação'return 'missing'
        end
        if now>=(s.refreshAt or 0)or not validPrompt(s.prompt,s.target)then
            local ok,data=safe(read,s.target)refresh(s,ok and data or nil)
        end
        if allowStart==false or s.moving then release(s)petPickup.state='Aproximando do pet'return 'waiting'end
        s.reviewAt=s.reviewAt or now+math.max(petPickup.retryInterval,s.duration+.25)
        if not s.held and now+1e-6>=s.reviewAt then
            local ok,data=safe(read,s.target)refresh(s,ok and data or nil)
            s.triggered=nil s.firstFast=nil s.reviewAt=now+math.max(petPickup.retryInterval,s.duration+.25)
            petPickup.state='Reidentificando o mesmo pet'return 'retry'
        end
        local position=anchor(s.prompt)
        if not position or not validPrompt(s.prompt,s.target)then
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
            petPickup.state='Ride acionado · aguardando posse'return 'waiting'
        end
        if now<s.next then petPickup.state='Aguardando coleta'return 'waiting'end
        if not s.prompt.Enabled then petPickup.state='Aguardando Ride habilitado'return 'waiting'end
        if petPickup.shown[s.prompt]==false then petPickup.state='Aguardando interação visível do alvo'return 'waiting'end
        s.attempts=s.attempts+1 petPickup.attempts=petPickup.attempts+1
        if s.attempts==1 and petPickup.fastFirst then s.firstFast=true end
        s.next=now+math.max(petPickup.retryInterval,s.duration+.25)s.reviewAt=s.next
        s.held=true s.ends=now+s.duration+.08
        local ok,err=pcall(function()s.prompt:InputHoldBegin()end)
        if not ok then release(s)petPickup.state='Interação recusada · nova tentativa em 5s'log('RIDE_RECUSADO '..clean(err))return 'waiting'end
        petPickup.state='Segurando Ride'return 'holding'
    end
    connect(Prompts.PromptTriggered,function(prompt,player)
        local s=petPickup.pending
        if s and prompt==s.prompt and(player==me or player==nil)then s.triggered=true petPickup.triggered=petPickup.triggered+1 end
    end)
    connect(Prompts.PromptShown,function(prompt)petPickup.shown[prompt]=true end)
    connect(Prompts.PromptHidden,function(prompt)petPickup.shown[prompt]=false end)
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
        petRun.prompt=nil petRun.promptApproach=nil petRun.retryAt=nil
        petRun.reposition=nil petRun.missingAt=nil
        if wasActive then
            local hum,root=avatarBody()
            if hum and root then brakeEgg(hum,root)end
            restoreEggFacing()
        end
        petRun.state=reason
        trace(reason)
    end
    local function resumeAfterLoss(reason)
        local resume=petRun.eggWasActive
        stop(reason)petRun.eggWasActive=nil petRun.nextSearch=now+.3
        if resume then setEggActive(true)end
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
        local _,body=avatarBody()
        if not(autoIndex and autoIndex.enabled)and eggRun.active and body and eggRun.findTitanic(body)then
            petRun.state='Titanic primeiro'return
        end
        local folder=workspace:FindFirstChild('WorldAnimals')
        if not folder then petRun.state='Aguardando WorldAnimals'return end
        local best,data
        for _,root in ipairs(folder:GetChildren())do
            if (root:IsA('Model')or root:IsA('BasePart'))and(not petRun.skips[root]or petRun.skips[root]<=now)then
                local ok,info=safe(read,root)
                local matched=ok and(autoIndex and autoIndex.enabled and autoIndex.matches(root,info)or(not(autoIndex and autoIndex.enabled)and info.confirmed))
                if matched and galaxyFence.allowed(info.cf.Position)and (not farmArea.useBounds or farmArea.zoneOf(root,info.cf)==farmArea.name)
                    and not petPickup.attached(root,avatarBody())and(not data or(info.income or 0)>(data.income or 0))then best,data=root,info end
            end
        end
        if not best then petRun.state='Aguardando pet ≥ '..rateText(minimum)return end
        petRun.eggWasActive=eggRun.active
        if eggRun.active then setEggActive(false,true)end
        petRun.target=best petRun.active=true petRun.arrived=false petRun.attempts=0
        if petPickup.fastFirst then petRun.checkAt=now end
        petRun.info={root=best,cf=data.cf,size=data.size,done=false}
        petRun.income=data.income petRun.name=data.name
        if autoIndex and autoIndex.enabled then autoIndex.claim(best,data)data.confirmed=true end
        if farmJournal then farmJournal.detect(best,data)end
        farmProgress()
        petPickup.start(data)
        petRun.state='Indo ao pet'
        trace('PET_ALVO '..path(best)..' valor='..rateText(data.income)..' AutoEgg_pausado='..tostring(petRun.eggWasActive))
    end
local function planPetPath(hum,root,info)
    releaseRoute()
    petRun.attempts=(petRun.attempts or 0)+1
    local _,point=eggGeometry(info,root.Position)
    if not(petTransit and petTransit.recovering)and not galaxyFence.allowed(point)then resumeAfterLoss('Aproximação do pet fora do bioma')return end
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
    local clear,hit=pcall(function()
        local params=RaycastParams.new()params.FilterType=Enum.RaycastFilterType.Exclude
        params.FilterDescendantsInstances={me.Character,info.root,effects}params.RespectCanCollide=true
        return workspace:Raycast(root.Position,Vector3.new(goal.X,root.Position.Y,goal.Z)-root.Position,params)
    end)
    if clear and not hit then
        r.pending=false r.points={{Position=root.Position,Action=Enum.PathWaypointAction.Walk},{Position=goal,Action=Enum.PathWaypointAction.Walk}}
        return
    end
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
        if planar(root.Position-r.origin).Magnitude>math.max(12,planar(root.AssemblyLinearVelocity).Magnitude*.5)then r.failed='origem_mudou' return end
        for i=2,#points do if not(petTransit and petTransit.recovering)and not galaxyFence.allowed(points[i].Position)then r.failed='rota_sai_bioma'return end end
        r.points,r.original=simplifyWalk(points)
        r.blocked=r.path.Blocked:Connect(function(index)
            if petRun.route==r and index>(r.original[r.index-1]or r.index-1)then r.failed='obstaculo' end
        end)
        petRun.state='Indo ao pet'
    end)
end

    local function reposition(hum,root)
        releaseRoute()petPickup.pause()petRun.arrived=false
        local target,range=petPickup.location(petRun.prompt)
        target=target or(petRun.info and petRun.info.cf.Position)
        if not target then petPickup.resume()return end
        local delta=planar(target-root.Position)
        local forward=delta.Magnitude>.01 and delta.Unit or Vector3.new(1,0,0)
        local side=Vector3.new(-forward.Z,0,forward.X)
        petRun.retries=(petRun.retries or 0)+1
        local sign=petRun.retries%2==1 and 1 or -1
        local length=math.clamp((range or 12)+2,6,18)
        for _,direction in ipairs({side*sign,side*-sign,forward*-1})do
            local goal=root.Position+direction*length
            if(petTransit and petTransit.recovering)or galaxyFence.allowed(goal)then
                local ok,safePoint=pcall(function()
                    local params=RaycastParams.new()params.FilterType=Enum.RaycastFilterType.Exclude
                    params.FilterDescendantsInstances={me.Character,effects}params.RespectCanCollide=true
                    if workspace:Raycast(root.Position,goal-root.Position,params)then return false end
                    local ground=workspace:Raycast(goal+Vector3.new(0,6,0),Vector3.new(0,-18,0),params)
                    return ground~=nil and math.abs(ground.Position.Y-(root.Position.Y-3))<6
                end)
                if ok and safePoint then
                    local back=Vector3.new(target.X,root.Position.Y,target.Z)+direction*math.min(2,(range or 4)*.5)
                    if not(petTransit and petTransit.recovering)and not galaxyFence.allowed(back)then back=root.Position end
                    petRun.reposition={point=goal,back=back,phase='out',started=now,target=target}
                    trace('REPOSICIONAR '..path(petRun.target))return
                end
            end
        end
        petRun.promptApproach=true petPickup.resume()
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
            if not galaxyFence.allowed(root.Position)then petRun.state='Vá ao bioma ou ligue Auto Egg'return end
            if now>=petRun.nextSearch then petRun.nextSearch=now+.15 choose()end
            if not petPickup.fastFirst or not petRun.active then return end
        end
        if not petRun.arrived and not petRun.reposition and petPickup.fastReady(hum,root)then
            petRun.arrived=true releaseRoute()brakeEgg(hum,root)
            if petRun.info then faceEgg(hum,root,petRun.info.cf.Position)end
        end
        if petPickup.pending then
            local result,message=petPickup.poll(hum,root,petRun.arrived and not petRun.reposition
                and((petTransit and petTransit.recovering)or galaxyFence.allowed(root.Position)))
            if result=='confirmed'then
                local name,income=petRun.name,petRun.income
                local cargo=petPickup.cargo
                if autoIndex and autoIndex.enabled then autoIndex.collected(cargo)end
                stop('Pet coletado · '..message)
                petRun.carrying=true petRun.collectedName=name
                if petTransit then petTransit.begin(cargo,name,income)end
                trace('COLETA_CONFIRMADA '..tostring(name)..' '..message)return
            elseif result=='retry'then
                reposition(hum,root)petRun.state='Retentando o mesmo pet'
            elseif result=='approach'then petRun.arrived=false petRun.promptApproach=true
            end
        end
        if not(petTransit and petTransit.recovering)and not galaxyFence.allowed(root.Position)then releaseRoute()petRun.state='Indo ao bioma · '..farmArea.name return end
        if now<(petRun.retryAt or 0)then petRun.state='Aguardando nova rota'return end
        if now<(petRun.checkAt or 0)then return end
        petRun.checkAt=now+.10
        if not worldPet(petRun.target)then
            releaseRoute()petPickup.suspend()petRun.reposition=nil
            petRun.missingAt=petRun.missingAt or now
            petRun.arrived=false petRun.state='Pet ausente · aguardando até 40s'
            if now-petRun.missingAt>=petPickup.missingTimeout and not(petTransit and petTransit.recovering)then
                resumeAfterLoss('Pet não voltou · retomando farm')
            end
            return
        end
        local ok,data=safe(read,petRun.target)
        if not ok then petRun.state='Aguardando dados do pet'return end
        if not(petTransit and petTransit.recovering)then
            if autoIndex and autoIndex.enabled then
                if not autoIndex.matches(petRun.target,data)then resumeAfterLoss('Pet fora da lista do Index')autoIndex.abandon()return end
            elseif(data.income and data.income<minimum)or(data.rarity and not acceptsRarity(data.rarity))then
                resumeAfterLoss('Pet deixou de atender ao filtro')return
            end
        end
        if not data.cf or not data.size then
            releaseRoute()petRun.missingAt=petRun.missingAt or now
            petRun.state='Aguardando corpo do pet'
            if now-petRun.missingAt>=petPickup.missingTimeout and not(petTransit and petTransit.recovering)then
                resumeAfterLoss('Pet não voltou · retomando farm')
            end
            return
        end
        petRun.missingAt=nil
        petRun.info={root=petRun.target,cf=data.cf,size=data.size,done=false}
        if not petPickup.pending then petPickup.start(data)end
        petRun.prompt=petPickup.pending and petPickup.pending.prompt or data.prompt
        petRun.income=data.income or petRun.income
        if hum.Sit or hum.PlatformStand or root.Anchored or hum.WalkSpeed<=0 then
            releaseRoute()restoreEggFacing()petRun.state='Movimento indisponível'return
        end
        if petRun.route and(petRun.route.hum~=hum or petRun.route.root~=root)then releaseRoute()restoreEggFacing()end
        if petRun.reposition then petRun.state='Reposicionando para o mesmo pet'return end
        if petRun.arrived then
            petPickup.start(data)
            if petPickup.pending then petRun.state=petPickup.state
            else petRun.state='Chegou ao pet · aguardando Ride'end
            return
        end
        local route=petRun.route
        if route and route.pending then
            if now-route.started>8 then releaseRoute()petRun.retryAt=now+5 petRun.attempts=0 end
            return
        end
        if route and route.failed then
            local reason=route.failed releaseRoute()
            if petRun.attempts>=2 then petRun.retryAt=now+5 petRun.attempts=0 petRun.state='Recalculando caminho ao pet'return end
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
            driveEgg(hum,root,recovery,0,dt,true)petRun.state='Indo ao bioma · '..farmArea.name return
        end
        if not worldPet(petRun.target)then brakeEgg(hum,root)return end
        if hum.Sit or hum.PlatformStand or root.Anchored or hum.WalkSpeed<=0 then return end
        local info=petRun.info
        if not info then brakeEgg(hum,root)return end
        local retry=petRun.reposition
        if retry then
            if planar(root.Position-retry.point).Magnitude<=.8 or now-retry.started>3 then
                brakeEgg(hum,root)
                if retry.phase=='out'then retry.phase='return'retry.point=retry.back retry.started=now
                else petRun.reposition=nil petRun.promptApproach=true petPickup.resume()end
            else driveEgg(hum,root,retry.point,0,dt)return end
            if petRun.reposition then return end
        end
        local near,_,gap,vertical=eggGeometry(info,root.Position)
        local nativeReady=not petRun.reposition and petPickup.fastReady(hum,root)
        local arrived=(near and hum.FloorMaterial~=Enum.Material.Air)
            or(petRun.arrived and vertical and gap>=EGG_MIN_GAP and gap<=EGG_STANDOFF+2)or nativeReady
        local point,range=petPickup.location(petRun.prompt)
        if point then
            local inRange=(root.Position-point).Magnitude<=range
            if not inRange then
                arrived=false
                if near or petRun.arrived then petRun.promptApproach=true end
            elseif petRun.promptApproach and hum.FloorMaterial~=Enum.Material.Air then arrived=true end
        end
        if arrived then
            local firstArrival=not petRun.arrived
            if firstArrival then trace('CHEGOU '..path(petRun.target))end
            petRun.arrived=true releaseRoute()
            brakeEgg(hum,root)faceEgg(hum,root,info.cf.Position)
            petRun.state=petPickup.pending and petPickup.state or 'Chegou ao pet · aguardando Ride'
            if firstArrival and nativeReady then petRun.tick()end
            return
        end
        petRun.arrived=false
        if petRun.promptApproach and point then
            releaseRoute()driveEgg(hum,root,point,0,dt,true)
            petRun.state='Aproximando da interação'return
        end
    local r=petRun.route
    if not r or r.pending or r.failed or not r.points or hum~=r.hum or root~=r.root then
        hum:Move(Vector3.zero,false)restoreEggFacing()return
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
    driveEgg(hum,root,point.Position,cornerSpeed,dt,r.index==#r.points)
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
        if not galaxyFence.allowed(a)then return false,'Saída deve ficar dentro do bioma'end
        if galaxyFence.allowed(b)then return false,'Safe deve ficar fora do bioma'end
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
        local zone=farmArea.node()
        local named=zone and zone:GetAttribute('BossName')
        local boss=type(named)=='string'and named~=''and named or farmArea.profile.boss
        local node=zone and zone:FindFirstChild(boss)
        routeDiag.boss=boss
        local cf=node and compact(node)
        if not cf then node=nil end
        if node~=routeDiag.npc then add('AKZ_SELECIONADO '..(node and path(node)or 'nenhum'))end
        routeDiag.npc=node routeDiag.candidates={}
        if node then routeDiag.candidates[1]=path(node)..' Humanoid='..tostring(node:FindFirstChildOfClass('Humanoid')~=nil)..' pos='..fmt(cf.Position)end
        if not routeDiag.recording then routeDiag.state=node and(boss..' encontrado')or(boss..' não encontrado')end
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
    phase='IDLE',trace={},delivered=0,recoveries=0,state='Aguardando coleta',wallMargin=8}
do
    local npcRef,npcPosition,npcAt,npcVelocity
    local manualLost,nextSteer,steer,evadeSide=0,0,nil,nil
    local lastRoot,motionAt
    local function trace(text)
        if #petTransit.trace>=90 then table.remove(petTransit.trace,1)end
        petTransit.trace[#petTransit.trace+1]=string.format('+%.2f %s',now,clean(text))
    end
    local function phase(value,message)
        if petTransit.phase~=value then farmProgress()end
        petTransit.phase=value petTransit.recovering=value=='RECOVER'
        petTransit.state=message petRun.state=message nextSteer=0 steer=nil
        trace(value..' '..message)
    end
    local function corridor()
        if not routeDiag.ready or not galaxyFence.ready then return end
        local delta=planar(routeDiag.aligned-routeDiag.exit)
        if delta.Magnitude<1 then return end
        local axis=delta.Unit local side=Vector3.new(-axis.Z,0,axis.X)
        local a,b=galaxyFence.a:Dot(side),galaxyFence.b:Dot(side)
        local low,high=math.min(a,b),math.max(a,b)
        if high-low<20 then return end
        local margin=math.min(petTransit.wallMargin,(high-low)*.2)
        return {axis=axis,side=side,low=low+margin,high=high-margin,center=(low+high)*.5}
    end
    petTransit.corridor=corridor
    local function lanePoint(point,lateral,c)
        return point+c.side*(math.clamp(lateral,c.low,c.high)-point:Dot(c.side))
    end
    local function centerSafe()
        local c=corridor()
        return c and lanePoint(routeDiag.safe,c.center,c)or routeDiag.aligned
    end
    local function keepInside(root,dt)
        local c=corridor()if not c then return end
        local velocity=root.AssemblyLinearVelocity local speed=velocity:Dot(c.side)
        local position=root.Position:Dot(c.side)local span=math.max(dt*1.5,.035)
        local allowed=math.clamp(speed,-math.max(0,position-c.low)/span,math.max(0,c.high-position)/span)
        if math.abs(allowed-speed)>.001 then root.AssemblyLinearVelocity=velocity+c.side*(allowed-speed)end
    end
    local function body()
        local hum,root=avatarBody()
        if not hum or me.Character~=(petTransit.cargo and petTransit.cargo.character)then return end
        return hum,root
    end
    local function owned(hum)return petPickup.owned(petTransit.cargo,hum)end
    local function safeDistance(position)
        if not routeDiag.ready then return math.huge end
        return math.min(planar(position-routeDiag.safe).Magnitude,planar(position-routeDiag.aligned).Magnitude,
            planar(position-centerSafe()).Magnitude)
    end
    local function nearSafe(root)
        local outside=not farmArea.useBounds or root.Position.X>=farmArea.safeThreshold
        return outside and safeDistance(root.Position)<=10 and math.abs(root.Position.Y-routeDiag.safe.Y)<9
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
        petTransit.behind=false petTransit.stalls=0
        nextSteer=0 steer=nil evadeSide=nil restoreEggFacing()
    end
    function petTransit.fail(reason)
        if autoIndex and autoIndex.enabled then autoIndex.setEnabled(false)end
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
        petTransit.cargo=cargo petTransit.name=name petTransit.income=income petTransit.missingAt=nil
        petTransit.behind=false petTransit.stalls=0
        petTransit.active=true petTransit.lostAt=nil petTransit.releaseAt=nil petTransit.atSafe=nil
        npcRef=nil npcPosition=nil npcAt=nil nextSteer=0 steer=nil
        local hum,root=body()
        if not hum then petTransit.fail('Personagem mudou após coleta')return end
        setEggActive(false)
        lastRoot=root.Position motionAt=now
        phase('BASE','Levando pet à Safe')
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
        if farmJournal and petTransit.cargo then farmJournal.mark(petTransit.cargo.model,'Entregue')end
        if autoIndex and autoIndex.enabled and petTransit.cargo then autoIndex.delivered(petTransit.cargo.model)end
        local hum=avatarBody()if hum then brakeEgg(hum,root)end
        petTransit.delivered=petTransit.delivered+1 petTransit.releaseAt=nil
        petRun.carrying=false petRun.collectedName=nil petPickup.cargo=nil
        phase('RETURN','Voltando ao bioma · '..farmArea.name)
        trace('ENTREGA_LOCAL posse encerrou perto da Safe; pet='..tostring(petTransit.name))
        lastRoot=root.Position motionAt=now
    end
    local function returnWithoutCargo(root,reason)
        if autoIndex and autoIndex.enabled and petTransit.cargo then autoIndex.lost(petTransit.cargo.model)end
        petRun.abort(reason)petRun.carrying=false petRun.collectedName=nil petPickup.cargo=nil
        petTransit.releaseAt=nil petTransit.atSafe=nil
        phase('RETURN',reason..' · voltando ao bioma')
        lastRoot=root.Position motionAt=now
    end
    function petTransit.watchGoal()
        if petTransit.phase=='RETURN'then
            local c=corridor()
            return c and lanePoint(routeDiag.exit,c.center,c)or routeDiag.exit
        end
        return centerSafe()
    end
    function petTransit.goHome()
        local hum,root=avatarBody()
        if not hum or not routeDiag.ready then return false end
        petRun.abort('Retomando caminho ao bioma')
        petRun.carrying=false petRun.collectedName=nil petPickup.cargo=nil
        setEggActive(false)
        petTransit.cargo={character=me.Character}
        petTransit.active=true petTransit.releaseAt=nil petTransit.atSafe=nil
        petTransit.behind=false nextSteer=0 steer=nil evadeSide=nil
        phase('RETURN','Retomando farm · '..farmArea.name)
        lastRoot=root.Position motionAt=now
        return true
    end
    function petTransit.replan(cargo)
        local hum,root=avatarBody()
        if not hum or not cargo or not petPickup.owned(cargo,hum)then return false end
        if not petTransit.active then
            petTransit.begin(cargo,petRun.collectedName or(cargo.model and cargo.model.Name),petRun.income)
            return petTransit.active
        end
        petTransit.cargo=cargo petTransit.lostAt=nil petTransit.releaseAt=nil petTransit.atSafe=nil
        petTransit.behind=false nextSteer=0 steer=nil evadeSide=nil
        phase('BASE','Retomando entrega do pet')
        lastRoot=root.Position motionAt=now
        return true
    end
    function petTransit.tick()
        if not petTransit.active then return end
        local hum,root=body()
        if not hum then petTransit.fail('Personagem indisponível durante transporte')return end
        if not routeDiag.ready then petTransit.fail('Rota sem Saída/Safe')return end
        if petTransit.phase~='RETURN'then sampleNpc(root)end
        if petTransit.phase=='RECOVER'then
            if owned(hum)then
                local cargo=petTransit.cargo
                if farmJournal then farmJournal.collect(cargo.model)end
                petRun.abort('Posse restabelecida')petRun.carrying=true petRun.collectedName=petTransit.name
                petPickup.cargo=cargo petTransit.begin(cargo,petTransit.name,petTransit.income)
                return
            end
            local world=workspace:FindFirstChild('WorldAnimals')local model=petTransit.cargo.model
            if not world or not model:IsDescendantOf(world)or not compact(model)then
                petTransit.missingAt=petTransit.missingAt or now
                if now-petTransit.missingAt>=petPickup.missingTimeout then returnWithoutCargo(root,'Pet indisponível no mapa')end
                return
            end
            petTransit.missingAt=nil
            if not petRun.active and not petPickup.pending then petRun.recover(model,petTransit.name,petTransit.income)end
            return
        end
        if petTransit.phase~='RETURN'then
            local holding=owned(hum)
            if not holding then
                local world=workspace:FindFirstChild('WorldAnimals')
                local model=petTransit.cargo.model
                local removed=world and model and not model:IsDescendantOf(world)
                if nearSafe(root)and not hum.PlatformStand and hum.FloorMaterial~=Enum.Material.Air
                    and(removed or inBase(model)or not npcPosition or planar(npcPosition-root.Position).Magnitude>routeDiag.radius+5)then
                    petTransit.releaseAt=petTransit.releaseAt or now
                    if now-petTransit.releaseAt>=.35 then deliver(root)return end
                    petRun.state='Confirmando entrega local'return
                end
                petTransit.releaseAt=nil
                if petTransit.phase~='DROPPED'then
                    petTransit.lostAt=now
                    if farmJournal then farmJournal.mark(petTransit.cargo.model,'Derrubado')end
                    phase('DROPPED','Pet caiu · aguardando pouso')
                end
            elseif petTransit.phase=='DROPPED'then
                petTransit.lostAt=nil
                phase('BASE','Posse restabelecida · indo à Safe')
            end
        end
        if petTransit.phase=='DROPPED'then
            local world=workspace:FindFirstChild('WorldAnimals')local model=petTransit.cargo.model
            if now-petTransit.lostAt>=petPickup.missingTimeout and(not world or not model:IsDescendantOf(world)or not compact(model))then
                returnWithoutCargo(root,'Pet indisponível no mapa')return
            end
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
            petTransit.stalls=(petTransit.stalls or 0)+1
            motionAt=now nextSteer=0 steer=nil evadeSide=nil
            petTransit.state='Recalculando passagem à Safe'
            trace('ROTA_RECALCULO '..petTransit.stalls)
        end
    end
    local function destination(root)
        local c=corridor()
        if not c then
            if petTransit.phase=='RETURN'then return routeDiag.exit end
            return routeDiag.aligned
        end
        if petTransit.phase=='RETURN'then return lanePoint(routeDiag.exit,c.center,c)end
        if petTransit.phase=='SAFE'then return lanePoint(routeDiag.safe,routeDiag.safe:Dot(c.side),c)end
        local safe=centerSafe()
        local remaining=planar(safe-root.Position):Dot(c.axis)
        if remaining<=120 then return safe end
        local current=root.Position:Dot(c.side)
        local central=petTransit.behind or remaining<=300
        local lateral=central and c.center or math.clamp(current,c.low,c.high)
        local lookahead=math.min(math.max(0,remaining),petTransit.behind and 240 or 120)
        return lanePoint(root.Position+c.axis*lookahead,lateral,c)+Vector3.new(0,safe.Y-root.Position.Y,0)
    end
    local function heading(root,goal,hum)
        local delta=planar(goal-root.Position)
        if delta.Magnitude<.01 then return nil end
        local forward=delta.Unit
        if not npcPosition then petTransit.behind=true return forward,false end
        local c=corridor()
        local offset=planar(npcPosition-root.Position)
        local along=c and offset:Dot(c.axis)or offset:Dot(forward)
        if along < -10 then petTransit.behind=true elseif along>8 then petTransit.behind=false end
        if petTransit.behind then evadeSide=nil return forward,false end
        local speed=math.max(0,hum.WalkSpeed,planar(root.AssemblyLinearVelocity).Magnitude)
        local velocity=npcVelocity or Vector3.zero
        local horizon=math.clamp(.65+speed/500,.7,1.1)
        local function clearance(direction)
            local relative=velocity-direction*speed
            local n=relative:Dot(relative)
            local t=n>.01 and math.clamp(-offset:Dot(relative)/n,0,horizon)or 0
            return(offset+relative*t).Magnitude
        end
        local direct=clearance(forward)
        if direct>=routeDiag.radius+3 and offset.Magnitude>=routeDiag.radius then return forward,false end
        if not evadeSide and c then
            local lateral=npcPosition:Dot(c.side)
            if math.abs(lateral-c.center)>3 then evadeSide=lateral>c.center and -1 or 1
            else evadeSide=root.Position:Dot(c.side)<=c.center and 1 or -1 end
        end
        local side=Vector3.new(-forward.Z,0,forward.X)
        local best,bestScore,bestAngle
        for _,degrees in ipairs({0,10,-10,15,-15,25,-25,45,-45,65,-65,80,-80})do
            local angle=math.rad(degrees)
            local direction=forward*math.cos(angle)+side*math.sin(angle)
            local within=true
            if c then
                local current=root.Position:Dot(c.side)
                local projected=current+direction:Dot(c.side)*speed*math.min(horizon,.35)
                within=projected>=math.min(current,c.low)-.01 and projected<=math.max(current,c.high)+.01
            end
            local separation=clearance(direction)
            local penalty=evadeSide and degrees*evadeSide<0 and 150 or 0
            local score=math.min(separation,routeDiag.radius+16)*5+math.cos(angle)*20-penalty
            if not within then score=score-1000 end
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
        local goal=destination(root)if not goal then return end
        petTransit.lastGoal=goal
        local distance=planar(goal-root.Position).Magnitude
        if distance<=1.3 and math.abs(root.Position.Y-goal.Y)<8 and hum.FloorMaterial~=Enum.Material.Air then
            brakeEgg(hum,root)
            if petTransit.phase=='RETURN'then
                petTransit.cancel('Retomando Auto Egg')petRun.carrying=false petRun.collectedName=nil petRun.nextSearch=now
                setEggActive(true)
            else
                petTransit.atSafe=petTransit.atSafe or now petRun.state='Safe · aguardando saída do pet da mão'
                if petTransit.phase=='BASE'and now-petTransit.atSafe>1.2 then
                    petTransit.atSafe=nil phase('SAFE','Conferindo ponto salvo da Safe')
                elseif now-petTransit.atSafe>7 then petRun.state='Safe · posse ainda não encerrou'end
            end
            return
        end
        petTransit.atSafe=nil
        if petTransit.phase=='RETURN'then driveEgg(hum,root,goal,0,dt,true)keepInside(root,dt)return end
        if now>=nextSteer or not steer then
            nextSteer=now+.08
            local avoiding
            steer,avoiding=heading(root,goal,hum)
            petTransit.avoiding=avoiding
        end
        if not steer then brakeEgg(hum,root)return end
        if petTransit.avoiding then
            local step=math.max(16,math.min(60,math.max(hum.WalkSpeed,planar(root.AssemblyLinearVelocity).Magnitude)*.3))
            driveEgg(hum,root,root.Position+steer*step,hum.WalkSpeed,dt,true)
            petRun.state='Desviando de '..(routeDiag.boss or 'Boss')..' · levando pet'
        else driveEgg(hum,root,goal,0,dt,true)petRun.state=petTransit.behind and 'Reto à Safe · boss atrás'or petTransit.state end
        keepInside(root,dt)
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

-- Seleção de bioma: muda somente a navegação e os alvos da sessão.
do
    local function liveBounds(profile)
        local zone=farmArea.node()local floor=zone and zone:FindFirstChild('Baseplate')
        if not floor or not floor:IsA('BasePart')then return end
        local ok,bounds=pcall(function()
            local size,cf=floor.Size,floor.CFrame
            if size.X<=20 or size.Z<=20 then return end
            local b={xmin=math.huge,xmax=-math.huge,zmin=math.huge,zmax=-math.huge}
            for _,x in ipairs({-1,1})do for _,z in ipairs({-1,1})do
                local p=cf:PointToWorldSpace(Vector3.new(x*size.X/2,0,z*size.Z/2))
                b.xmin=math.min(b.xmin,p.X)b.xmax=math.max(b.xmax,p.X)
                b.zmin=math.min(b.zmin,p.Z)b.zmax=math.max(b.zmax,p.Z)
            end end
            if b.xmax-b.xmin>20 and b.zmax-b.zmin>20 and b.xmax-b.xmin<1e5 and b.zmax-b.zmin<1e5 then return b end
        end)
        if ok and bounds then for k,v in pairs(bounds)do profile[k]=v end end
    end
    function farmArea.apply(name,returning,initial)
        local profile=farmArea.catalog[name]if not profile then return false end
        local resume=eggRun.active
        local wanted=petRun.enabled
        if not initial and not returning then
            petRun.abort('Mudando de bioma')petRun.eggWasActive=nil
            if petTransit.active then petTransit.cancel('Mudando de bioma')end
            setEggActive(false,true)
        end
        farmArea.name=name farmArea.index=profile.index farmArea.profile=profile farmArea.pending=nil
        liveBounds(profile)
        pcall(function()
            local divider=workspace:FindFirstChild('Séparateurplotzone')
            if divider and divider:IsA('BasePart')then
                local a=divider.CFrame:PointToWorldSpace(Vector3.new(divider.Size.X/2,0,0))
                local b=divider.CFrame:PointToWorldSpace(Vector3.new(-divider.Size.X/2,0,0))
                local edge=math.max(a.X,b.X)
                if math.abs(edge-farmArea.catalog.Forest.xmax)<30 then farmArea.safeThreshold=edge end
            end
        end)
        farmArea.useBounds=true farmArea.applying=true
        local cy=(profile.zmin+profile.zmax)/2 local cx=(profile.xmin+profile.xmax)/2
        local high=name=='Galaxy'and cy+63.534148 or profile.zmax
        local low=name=='Galaxy'and cy-56.695852 or profile.zmin
        local ok=galaxyFence.configure(Vector3.new(profile.xmax,3.15,high),Vector3.new(profile.xmax,3.15,low),Vector3.new(cx,3.15,cy),false)
        farmArea.applying=false
        if not ok then farmArea.useBounds=false return false end
        local exit=name=='Galaxy'and Vector3.new(-2984.795,3.15,-33.710)or Vector3.new(cx,3.15,cy)
        if not farmArea.contains(exit,12)then exit=Vector3.new(cx,3.15,cy)end
        local safe=routeDiag.safe or Vector3.new(-348.286,3.143,-41.428)
        if safe.X<=farmArea.catalog.Forest.xmax then safe=Vector3.new(farmArea.catalog.Forest.xmax+3,3.15,cy)end
        routeDiag.apply(exit,safe,true,false)
        routeDiag.npc=nil routeDiag.boss=profile.boss
        if routeDiag.markers then routeDiag.markers:Destroy()routeDiag.markers=nil end
        eggRun.round=nil eggRun.roundIndex=1 eggRun.roundKind=farmArea.queue()[1]
        eggRun.priorityAt=0 eggRun.titanicScanAt=0 eggRun.nextSearch=now
        petRun.nextSearch=now
        if not initial and not returning then petRun.enabled=wanted if resume then setEggActive(true)end end
        if hub.refreshArea then hub.refreshArea()end
        farmProgress()
        return true
    end
    function farmArea.select(name)
        if not farmArea.catalog[name]then hub.notify('Bioma indisponível')return false end
        if name==farmArea.name then farmArea.pending=nil if hub.refreshArea then hub.refreshArea()end return true end
        if petRun.active or petRun.carrying or(petTransit.active and petTransit.phase~='RETURN')then
            farmArea.pending=name if hub.refreshArea then hub.refreshArea()end return true
        end
        return farmArea.apply(name,petTransit.active and petTransit.phase=='RETURN')
    end
    function farmArea.tick()
        if farmArea.pending and not petRun.active and not petRun.carrying and(not petTransit.active or petTransit.phase=='RETURN')then
            farmArea.apply(farmArea.pending,petTransit.active)
        end
    end
    function farmArea.move(dt)
        local hum,root=avatarBody()
        if not hum or not galaxyFence.ready or hum.Sit or hum.PlatformStand or root.Anchored or hum.WalkSpeed<=0 then return end
        local recovery=galaxyFence.recovery(root.Position)
        if recovery then
            farmArea.travel=true driveEgg(hum,root,recovery,0,dt,true)
        elseif farmArea.travel then
            farmArea.travel=nil brakeEgg(hum,root)restoreEggFacing()
        end
    end
    function farmArea.setEgg(slot,value)
        local egg=farmArea.profile.eggs[slot]if not egg then return end
        local kind=farmArea.kind(egg)local queue=farmArea.queue()
        for i=#queue,1,-1 do if queue[i]==kind then table.remove(queue,i)end end
        if value then queue[#queue+1]=kind end
        eggRun.round=nil eggRun.roundIndex=1 eggRun.roundKind=queue[1]eggRun.nextSearch=now eggRun.urgent=true
        if hub.refreshArea then hub.refreshArea()end
    end
    function farmArea.selection(value)
        if type(value)~='table'then return end
        local queue=farmArea.queue()
        local selected={}
        for _,egg in ipairs(farmArea.profile.eggs)do
            local label=egg:gsub('(%l)(%u)','%1 %2')
            if value[label]==true then selected[farmArea.kind(egg)]=true end
        end
        for i=#queue,1,-1 do if not selected[queue[i]]then table.remove(queue,i)end end
        for _,egg in ipairs(farmArea.profile.eggs)do
            local kind=farmArea.kind(egg)
            if selected[kind]and not farmArea.includes(kind)then queue[#queue+1]=kind end
        end
        eggRun.round=nil eggRun.roundIndex=1 eggRun.roundKind=queue[1]eggRun.nextSearch=now eggRun.urgent=true
        if hub.refreshArea then hub.refreshArea()end
    end
    function farmArea.init()
        -- Conserva limites personalizados de instalações antigas; selecionar um bioma passa ao perfil completo.
        if farmArea.name=='Galaxy'and galaxyFence.ready and math.abs(galaxyFence.a.X-farmArea.profile.xmax)>25 then return end
        farmArea.apply(farmArea.name,false,true)
    end
end

-- Supervisão opcional. Tentativas sem efeito não contam como avanço.
farmWatch={enabled=false,state='Desligado',recoveries=0,interval=60}
do
    local sampleAt,auditAt,lastProgress,revision=0,0,0,0
    local taskKind,target,bestDistance,character
    local function reset()
        sampleAt=now+1 auditAt=now+farmWatch.interval lastProgress=now revision=farmRevision
        taskKind=nil target=nil bestDistance=nil character=me.Character
    end
    local function arm()
        petTransit.setEnabled(true)
        if not petRun.enabled then
            if petTransit.active then petRun.enabled=true else petRun.setEnabled(true)end
        end
        if not petTransit.active and not petRun.active and not petRun.carrying and not eggRun.active then setEggActive(true)end
    end
    function farmWatch.setEnabled(value)
        farmWatch.enabled=value reset()
        farmWatch.state=value and 'Observando progresso · 60s'or 'Desligado'
        if value then arm()end
    end
    local function job()
        if petTransit.active and petTransit.phase~='RECOVER'then
            return petTransit.phase,petTransit.cargo and petTransit.cargo.model,petTransit.watchGoal()
        end
        if petRun.active then
            local cf=petRun.info and petRun.info.cf
            return 'PET',petRun.target,cf and cf.Position
        end
        if eggRun.active then
            local cf=eggRun.info and eggRun.info.cf
            return 'EGG',eggRun.target,cf and cf.Position
        end
        return 'IDLE'
    end
    function farmWatch.tick()
        if not alive or not farmWatch.enabled or now<sampleAt then return end
        sampleAt=now+1
        local hum,root=avatarBody()
        if not hum then farmWatch.state='Aguardando personagem'reset()return end
        if character~=me.Character then reset()arm()return end
        local kind,current,goal=job()
        if kind=='EGG'and not current and #farmArea.queue()==0 then
            lastProgress=now auditAt=now+farmWatch.interval
            farmWatch.idleFor=0 farmWatch.state='Aguardando ovos selecionados ou Titanic'return
        end
        if kind~=taskKind or current~=target or revision~=farmRevision then
            taskKind=kind target=current bestDistance=nil lastProgress=now revision=farmRevision
        end
        if goal then
            local distance=planar(goal-root.Position).Magnitude
            if not bestDistance then bestDistance=distance
            elseif distance<=bestDistance-2 then bestDistance=distance lastProgress=now end
        end
        farmWatch.idleFor=math.max(0,now-lastProgress)
        if now>=auditAt then arm()auditAt=now+farmWatch.interval end
        if farmWatch.idleFor+1e-6<farmWatch.interval then
            farmWatch.state='Observando progresso · 60s'return
        end
        local cargo=petTransit.cargo or petPickup.cargo
        local holding=cargo and petPickup.owned(cargo,hum)
        local recovered
        if holding then
            recovered=petTransit.replan(cargo)
        else
            local pet,egg=petRun.target,eggRun.target
            if pet then petRun.skips[pet]=now+60 end
            if egg then eggRun.skips[egg]=now+30 end
            recovered=petTransit.goHome()
            if not recovered then
                petRun.abort('Retomando farm')petRun.carrying=false petPickup.cargo=nil
                setEggActive(true)recovered=true
            end
        end
        if recovered then farmWatch.recoveries=farmWatch.recoveries+1 end
        reset()arm()farmWatch.state=holding and 'Entrega retomada'or 'Retomando bioma · '..farmArea.name
    end
    function farmWatch.close()farmWatch.setEnabled(false)end
end

-- Histórico de farm limitado. Não escreve no console nem grava configuração do farm.
farmJournal={enabled=true,rows={},limit=500,page=1,revision=0,state='Sessão'}
do
    local tracked=setmetatable({},{__mode='k'})
    local manual,nextManual={},0
    local serial,dirtyAt,nextSave=0,nil,0
    local storageKey,filename='CMPetsFarmLog','PetsPorValor_farm_logs.json'
    local kinds={Detectado=true,Coletado=true,Recuperado=true,Derrubado=true,Entregue=true}
    local service,reader,writer
    local function capability(name)
        local env
        if type(getgenv)=='function'then local ok,v=pcall(getgenv)if ok and type(v)=='table'then env=v end end
        local ok,fn=pcall(function()return(env and env[name])or _G[name]or(name=='readfile'and readfile)or(name=='writefile'and writefile)end)
        return ok and type(fn)=='function'and fn or nil
    end
    local function changed()
        farmJournal.revision=farmJournal.revision+1
        dirtyAt=dirtyAt or now nextSave=math.max(nextSave,now+2)
    end
    local function metadata(root,data)
        local entry=tracked[root]
        if not entry then serial=serial+1 entry={id=serial}tracked[root]=entry end
        if data then
            entry.name=clean(data.name)entry.rarity=clean(data.rarityText)entry.value=data.income
            if not entry.area or entry.area=='?'then entry.area=farmArea.zoneOf(root,data.cf)end
        end
        return entry
    end
    local function append(entry,kind)
        if not farmJournal.enabled or not entry or not entry.value then return end
        local epoch=os.time()local stamp=os.date('%d/%m %H:%M:%S',epoch)
        farmJournal.rows[#farmJournal.rows+1]={id=entry.id,time=epoch,stamp=stamp,kind=kind,
            name=entry.name,rarity=entry.rarity,value=entry.value,area=entry.area}
        while #farmJournal.rows>farmJournal.limit do table.remove(farmJournal.rows,1)end
        farmJournal.page=1 changed()
    end
    function farmJournal.detect(root,data)
        local world=workspace:FindFirstChild('WorldAnimals')
        if not farmJournal.enabled or not world or not root:IsDescendantOf(world)or not data.confirmed then return end
        local entry=metadata(root,data)
        if entry.detectedEpoch~=filterEpoch then entry.detectedEpoch=filterEpoch entry.detected=true append(entry,'Detectado')end
    end
    function farmJournal.collect(root)
        if not farmJournal.enabled then return end
        local entry=tracked[root]
        if not entry then
            local ok,data=pcall(read,root)
            if not ok or not data.income or data.income<minimum or not acceptsRarity(data.rarity)then return end
            entry=metadata(root,data)
        end
        if entry.state=='carregado'then return end
        append(entry,entry.state=='derrubado'and 'Recuperado'or 'Coletado')entry.state='carregado'
    end
    function farmJournal.watch(root,data)
        if not farmJournal.enabled or not root or not data.income or data.income<minimum or not acceptsRarity(data.rarity)then return end
        local count=0 for _ in pairs(manual)do count=count+1 end
        if count>=8 and not manual[root]then return end
        metadata(root,data)
        local duration=data.prompt and data.prompt.HoldDuration or 0
        manual[root]=now+math.clamp(duration+2,4,30)
    end
    function farmJournal.mark(root,kind)
        local entry=root and tracked[root]if not entry or not farmJournal.enabled then return end
        if kind=='Derrubado'and entry.state~='carregado'then return end
        if kind=='Entregue'and entry.state=='entregue'then return end
        append(entry,kind)entry.state=kind=='Entregue'and 'entregue'or 'derrubado'
    end
    function farmJournal.text()
        local out={'FARM LOGS | '..VERSION..' | horários do aparelho'}
        for _,row in ipairs(farmJournal.rows)do
            out[#out+1]=string.format('%s | %s | %s | %s | %s | %s',row.stamp,row.kind,row.name,row.rarity,rateText(row.value),row.area)
        end
        return table.concat(out,'\n')
    end
    function farmJournal.save()
        if not dirtyAt then return end
        if not service then farmJournal.state='Sessão · JSON indisponível'dirtyAt=nil return end
        local ok,blob=pcall(function()return service:JSONEncode({version=1,rows=farmJournal.rows})end)
        if not ok or type(blob)~='string'or #blob>512000 then farmJournal.state='Sessão · não foi possível salvar'dirtyAt=nil return end
        if #blob<=200000 then pcall(function()playerGui:SetAttribute(storageKey,blob)end)end
        if writer then
            local done=pcall(writer,filename,blob)
            farmJournal.state=done and 'Salvo no aparelho'or 'Sessão · arquivo indisponível'
        else farmJournal.state='Sessão · sem API de arquivo'end
        dirtyAt=nil
    end
    function farmJournal.init()
        pcall(function()service=game:GetService('HttpService')end)
        reader=capability('readfile')writer=capability('writefile')
        if not service then return end
        local blob=playerGui:GetAttribute(storageKey)
        if reader then
            local ok,v=pcall(reader,filename)
            if ok and type(v)=='string'and #v<=512000 then blob=v end
        end
        if type(blob)~='string'or #blob>512000 then farmJournal.state=writer and 'Salvamento local disponível'or 'Sessão'return end
        local ok,value=pcall(function()return service:JSONDecode(blob)end)
        if not ok or type(value)~='table'or value.version~=1 or type(value.rows)~='table'then return end
        for i=math.max(1,#value.rows-farmJournal.limit+1),#value.rows do
            local row=value.rows[i]
            if type(row)=='table'and kinds[row.kind]and type(row.time)=='number'and row.time==row.time and row.time>=0 and row.time<1e12
                and type(row.value)=='number'and row.value==row.value and row.value>=0 and row.value<math.huge
                and type(row.id)=='number'and row.id>=0 and row.id%1==0 and row.id<1e12
                and type(row.name)=='string'and type(row.rarity)=='string'and type(row.area)=='string'then
                farmJournal.rows[#farmJournal.rows+1]={id=row.id,time=row.time,stamp=os.date('%d/%m %H:%M:%S',row.time),
                    kind=row.kind,name=clean(row.name),rarity=clean(row.rarity),value=row.value,area=clean(row.area)}
                serial=math.max(serial,row.id)
            end
        end
        farmJournal.state=writer and 'Histórico local carregado'or 'Histórico da sessão'
        farmJournal.revision=farmJournal.revision+1
    end
    function farmJournal.clear()
        farmJournal.rows={}farmJournal.page=1 changed()farmJournal.save()
    end
    function farmJournal.tick()
        if next(manual)and now>=nextManual then
            nextManual=now+.2
            local hum=avatarBody()
            for root,untilAt in pairs(manual)do
                if now>untilAt or not root.Parent then manual[root]=nil
                elseif hum and petPickup.owned({model=root,character=me.Character},hum)then farmJournal.collect(root)manual[root]=nil end
            end
        end
        if dirtyAt and(now>=nextSave or now-dirtyAt>=10)then farmJournal.save()end
    end
    function farmJournal.close()farmJournal.save()end
end

-- Auto Index: uma coleta por nome selecionado, com transporte e recuperação normais.
autoIndex={enabled=false,area='Galaxy',selected={},catalog={},complete=false,ready=false}
do
    autoIndex.catalog["Forest"]={"Ronaldo","Desigual","Corpse","Snug","SnowBall","Boleira","Lessa","Rzze","Diretor Theo"}
    autoIndex.catalog["Desert"]={"lao","Inext","Splendore","TRYHARD","N4H","qaizen","hxz","LoveBoy"}
    autoIndex.catalog["Snowy"]={"Guest","drey","Litch","Why","Rindouto","LU1STX","Katar","Skzyx"}
    autoIndex.catalog["Candy"]={"SODAN","DLUX","TINUNE","nickxz","REVOLTZ","mosquito","NEBLINA","LELOUCH"}
    autoIndex.catalog["Lake"]={"LUAN","fardel","Felipe","maxxine","SPINORE","Gunter","KATAN","NINJABR"}
    autoIndex.catalog["Under Water"]={"GX","Artu21","kato","Lewis","ENIGMA","chs","andre","GENULAS"}
    autoIndex.catalog["Volcano"]={"Strake","Heki","FABIANO","PALADIM","Gunter07","Bubu","Nonadax","Realestk"}
    autoIndex.catalog["Blossom"]={"Gracie","NT","ERISON","Fabiano","Decadron","ART","Zika","HISOKA"}
    autoIndex.catalog["Galaxy"]={"DANN","PANIC","Zyron","CasadorDeCopias","dchavei","BebeMilGrau","GENERAL","Belzebu","abdo","Akz"}
    local function key(name)
        local k=normalize(name):gsub(' ','')
        if k=='beuzebu'or k=='beelzebu'then return 'belzebu'end
        return k
    end
    local function changed()
        if farmPrefs then farmPrefs.touch()end
        if alive and hub.refreshIndex then hub.refreshIndex()end
        if alive and hub.controls.EggTypes then hub.refreshArea()end
    end
    function autoIndex.list(area)
        area=area or autoIndex.area
        if not autoIndex.selected[area]then autoIndex.selected[area]={}end
        return autoIndex.selected[area]
    end
    function autoIndex.pending()
        local count=0 for _ in pairs(autoIndex.list())do count=count+1 end return count
    end
    function autoIndex.eggs()
        local queue={}
        for _,egg in ipairs(farmArea.profile.eggs)do queue[#queue+1]=farmArea.kind(egg)end
        return queue
    end
    function autoIndex.matches(root,data)
        local world=workspace:FindFirstChild('WorldAnimals')
        if not root or not world or not root:IsDescendantOf(world)or not data.validPet
            or farmArea.zoneOf(root,data.cf)~=autoIndex.area then return end
        local a,b=key(root.Name),key(data.name)
        for _,name in ipairs(autoIndex.catalog[autoIndex.area]or {})do
            if autoIndex.list()[name]and(key(name)==a or key(name)==b)then return name end
        end
    end
    function autoIndex.claim(root,data)
        local name=autoIndex.matches(root,data)
        if name then autoIndex.mission={root=root,name=name,area=autoIndex.area,picked=false}end
    end
    function autoIndex.abandon()
        local m=autoIndex.mission
        if m and not m.picked then autoIndex.mission=nil end
    end
    function autoIndex.collected(cargo)
        local m=autoIndex.mission
        if not m or not cargo or cargo.model~=m.root or m.picked then return end
        m.picked=true autoIndex.list(m.area)[m.name]=nil changed()
    end
    function autoIndex.delivered(root)
        local m=autoIndex.mission
        if m and m.root==root then autoIndex.mission=nil changed()end
    end
    function autoIndex.lost(root)
        local m=autoIndex.mission
        if m and m.root==root then
            if m.picked then autoIndex.list(m.area)[m.name]=true end
            autoIndex.mission=nil changed()
        end
    end
    function autoIndex.selectArea(name)
        if not autoIndex.catalog[name]then return end
        autoIndex.area=name autoIndex.complete=false
        local m=autoIndex.mission
        if m and not m.picked then petRun.abort('Mudando ilha do Index')autoIndex.mission=nil end
        if not m or not m.picked then autoIndex.ready=false end
        changed()
    end
    function autoIndex.selection(value)
        if type(value)~='table'then return end
        local picked={}
        for _,name in ipairs(autoIndex.catalog[autoIndex.area]or {})do if value[name]==true then picked[name]=true end end
        autoIndex.selected[autoIndex.area]=picked autoIndex.complete=false
        local m=autoIndex.mission
        if m and not m.picked and m.area==autoIndex.area and not picked[m.name]then
            petRun.abort('Pet removido do Index')autoIndex.mission=nil
        end
        changed()
    end
    function autoIndex.setEnabled(value)
        value=value==true
        if value==autoIndex.enabled then return end
        if value then
            farmWatch.setEnabled(false)
            autoIndex.previousDelivery=petTransit.enabled
            autoIndex.enabled=true autoIndex.ready=false autoIndex.complete=false
            if petRun.carrying and not petTransit.active and petPickup.cargo then
                petTransit.enabled=true petTransit.begin(petPickup.cargo,petRun.collectedName,petRun.income)
            elseif not petRun.carrying and not petTransit.active then petRun.setEnabled(false)setEggActive(false)end
        else
            local m=autoIndex.mission
            if m then autoIndex.lost(m.root)end
            autoIndex.enabled=false autoIndex.ready=false autoIndex.complete=false
            petRun.setEnabled(false)setEggActive(false)
            if type(autoIndex.previousDelivery)=='boolean'then petTransit.enabled=autoIndex.previousDelivery end
        end
        changed()
    end
    function autoIndex.saved()
        local selected={}
        for area,names in pairs(autoIndex.catalog)do
            local set=autoIndex.list(area)local row={}
            local m=autoIndex.mission
            for _,name in ipairs(names)do
                if set[name]or(m and m.picked and m.area==area and m.name==name)then row[#row+1]=name end
            end
            selected[area]=row
        end
        return selected
    end
    function autoIndex.restore(area,selected)
        autoIndex.area=autoIndex.catalog[area]and area or farmArea.name
        if type(selected)~='table'then return end
        for name,known in pairs(autoIndex.catalog)do
            local saved=selected[name]
            if type(saved)=='table'then
                local set={}
                for i=1,math.min(#saved,30)do
                    local item=saved[i]
                    for _,pet in ipairs(known)do if item==pet then set[pet]=true break end end
                end
                autoIndex.selected[name]=set
            end
        end
    end
    function autoIndex.tick()
        if not autoIndex.enabled then return end
        local hum,root=avatarBody()if not hum then return end
        local m=autoIndex.mission
        if m and m.picked then
            if petTransit.active or petRun.carrying then return end
            autoIndex.lost(m.root)
        elseif m and not petRun.active then autoIndex.mission=nil end
        if petRun.carrying or(petTransit.active and petTransit.phase~='RETURN')then return end
        if autoIndex.pending()==0 then
            if not autoIndex.complete then
                petRun.setEnabled(false)setEggActive(false)
                autoIndex.complete=true autoIndex.ready=false
                if type(autoIndex.previousDelivery)=='boolean'then petTransit.enabled=autoIndex.previousDelivery end
            end
            return
        end
        autoIndex.complete=false
        if not autoIndex.ready then
            if petTransit.active then petTransit.cancel('Preparando Auto Index')end
            petRun.setEnabled(false)setEggActive(false)
            farmArea.apply(autoIndex.area,false)
            autoIndex.ready=true
        elseif farmArea.name~=autoIndex.area then
            farmArea.apply(autoIndex.area,petTransit.active)
        end
        petTransit.enabled=true petRun.enabled=true
        if not petTransit.active and not petRun.active and not eggRun.active then setEggActive(true)end
    end
end

-- Preferências de seleção. Não restaura automações ativas.
farmPrefs={}
do
    local service,reader,writer,dirtyAt,due
    local filename,key='PetsPorValor_settings.json','CMPetsPreferences'
    local rarityKeys={common=true,uncommon=true,rare=true,epic=true,legendary=true,mythic=true,
        divine=true,cosmic=true,secret=true,celestial=true,infernal=true}
    local units={['Unid.']=true,K=true,M=true,B=true,T=true,Qa=true,Qi=true}
    local function capability(name)
        local env
        if type(getgenv)=='function'then local ok,v=pcall(getgenv)if ok and type(v)=='table'then env=v end end
        local ok,fn=pcall(function()return(env and env[name])or _G[name]or(name=='readfile'and readfile)or(name=='writefile'and writefile)end)
        return ok and type(fn)=='function'and fn or nil
    end
    local function eggKey(egg)return egg=='StarryEgg'and 'Star'or(egg=='SunEgg'and 'Sun'or egg)end
    function farmPrefs.touch()dirtyAt=dirtyAt or now due=now+.5 end
    function farmPrefs.save()
        if not dirtyAt or not service then return end
        local orders,rarities={},{}
        for name,queue in pairs(farmArea.orders)do
            orders[name]={}for i,kind in ipairs(queue)do orders[name][i]=kind end
        end
        if raritySet then for rarity in pairs(raritySet)do rarities[#rarities+1]=rarity end table.sort(rarities)end
        local settings={version=1,area=farmArea.pending or farmArea.name,orders=orders,
            number=moneyNumber,unit=moneyUnit,rarities=rarities,
            indexArea=autoIndex.area,indexPets=autoIndex.saved(),
            quitNames=serverGuard.names,quitExcept=serverGuard.exceptions,quitMode=serverGuard.mode}
        local ok,blob=pcall(function()return service:JSONEncode(settings)end)
        if not ok or type(blob)~='string'or #blob>30000 then return end
        pcall(function()playerGui:SetAttribute(key,blob)end)
        if writer then pcall(writer,filename,blob)end
        dirtyAt=nil
    end
    function farmPrefs.init()
        pcall(function()service=game:GetService('HttpService')end)
        reader=capability('readfile')writer=capability('writefile')
        if not service then return end
        local blob=playerGui:GetAttribute(key)
        if reader then local ok,v=pcall(reader,filename)if ok and type(v)=='string'and #v<=30000 then blob=v end end
        if type(blob)~='string'or #blob>30000 then return end
        local ok,v=pcall(function()return service:JSONDecode(blob)end)
        if not ok or type(v)~='table'or v.version~=1 then return end
        if type(v.area)=='string'and farmArea.catalog[v.area]then
            farmArea.name=v.area farmArea.profile=farmArea.catalog[v.area]farmArea.index=farmArea.profile.index
        end
        autoIndex.restore(v.indexArea,v.indexPets)
        if type(v.orders)=='table'then
            for name,profile in pairs(farmArea.catalog)do
                local saved=v.orders[name]
                if type(saved)=='table'then
                    local valid,seen,queue={},{},{}
                    for _,egg in ipairs(profile.eggs)do valid[eggKey(egg)]=true end
                    for i=1,math.min(#saved,12)do
                        local kind=saved[i]
                        if type(kind)=='string'and valid[kind]and not seen[kind]then seen[kind]=true queue[#queue+1]=kind end
                    end
                    farmArea.orders[name]=queue
                end
            end
        end
        if type(v.number)=='string'and #v.number<=32 and units[v.unit]then
            local parsed=parseMoney(v.number,v.unit=='Unid.'and ''or v.unit:upper(),false)
            if parsed and parsed>=0 then moneyNumber=v.number moneyUnit=v.unit minimum=parsed end
        end
        if type(v.rarities)=='table'then
            local selected,count={},0
            for i=1,math.min(#v.rarities,11)do
                local rarity=v.rarities[i]
                if type(rarity)=='string'and rarityKeys[rarity]and not selected[rarity]then selected[rarity]=true count=count+1 end
            end
            if count>0 then raritySet=selected else raritySet=nil end
            infernalOnly=count==1 and selected.infernal==true
        end
        if type(v.quitNames)=='string'and #v.quitNames<=2000 then serverGuard.setNames(v.quitNames,false)end
        if type(v.quitExcept)=='string'and #v.quitExcept<=2000 then serverGuard.setNames(v.quitExcept,true)end
        if v.quitMode=='Todos'or v.quitMode=='Selecionados'then serverGuard.setMode(v.quitMode)end
    end
    function farmPrefs.tick()
        if dirtyAt and(now>=due or now-dirtyAt>=2)then farmPrefs.save()end
    end
end

-- Limpa as fontes acessíveis sem abrir painéis. Uma API nativa não comprova o Clear do Delta.
consoleCare={enabled=true,state='A cada 5 min',clears=0,interval=300}
do
    local nextClear=300
    local function history(service)
        local ok,rows=pcall(function()return service:GetLogHistory()end)
        if ok and type(rows)=='table'then return rows end
    end
    local function lookup(env,name)
        local ok,fn=pcall(function()return env and env[name]end)
        if ok and type(fn)=='function'then return fn end
    end
    function consoleCare.setEnabled(value)
        consoleCare.enabled=value nextClear=now+consoleCare.interval
        consoleCare.state=value and 'A cada 5 min'or 'Desligado'
    end
    function consoleCare.clearNow()
        if not alive then return end
        nextClear=now+consoleCare.interval
        local env
        if type(getgenv)=='function'then local ok,value=pcall(getgenv)if ok and type(value)=='table'then env=value end end
        local seen,native={},0
        for _,name in ipairs({'rconsoleclear','consoleclear','clearconsole'})do
            for _,scope in ipairs({env or {},_G})do
                local fn=lookup(scope,name)
                if fn and not seen[fn]then
                    seen[fn]=true
                    local ok,value=pcall(fn)
                    if ok and value~=false then native=native+1 end
                end
            end
        end
        consoleCare.nativeCalls=native
        local service
        pcall(function()service=game:GetService('LogService')end)
        local before=service and history(service)
        local ok,value=pcall(function()return service:ClearOutput()end)
        local after=service and history(service)
        consoleCare.verified=false
        if ok and value~=false then
            if after and #after==0 then
                consoleCare.verified=true consoleCare.state='Histórico Roblox vazio'
            elseif before and #before>0 and after then
                local remaining=false
                -- Verifica só o histórico limitado; não guarda cópias nem cria outro gravador de logs.
                local previous={}
                for _,row in ipairs(before)do
                    if row.timestamp~=nil and type(row.message)=='string'then
                        local group=previous[row.timestamp]or {} previous[row.timestamp]=group group[row.message]=true
                    end
                end
                for _,row in ipairs(after)do
                    local group=previous[row.timestamp]
                    if group and group[row.message]then remaining=true break end
                end
                consoleCare.verified=not remaining
                consoleCare.state=remaining and 'Roblox: limpeza não confirmada'or 'Histórico Roblox renovado'
            else consoleCare.state='Roblox: chamada sem verificação'end
            consoleCare.clears=consoleCare.clears+1
        else consoleCare.state='Roblox: limpeza indisponível'end
        consoleCare.state=consoleCare.state..(native>0 and ' · nativa acionada'or ' · sem API nativa')
    end
    function consoleCare.tick()
        if not alive or not consoleCare.enabled or now<nextClear then return end
        consoleCare.clearNow()
    end
    function consoleCare.close()consoleCare.setEnabled(false)end
end

local auto2x
local function speedOwn(obj)
    return obj==gui or obj:IsDescendantOf(gui)or(hub.root and(obj==hub.root or obj:IsDescendantOf(hub.root)))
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
                            if hub.covers and(hub.covers(p)or hub.covers(adjusted))then return nil,'Interface cobre o ×2'end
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
        if ok and result then virtual=result availability='Pronto'
        else availability='Indisponível neste aparelho'end
        say(availability)
    end
    function auto2x.tick()
        local button=auto2x.enabled and findButton()or nil
        local paused=false
        pcall(function()paused=UIS:GetFocusedTextBox()~=nil end)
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
        if paused then visibleAt=nil say('Editando texto')return end
        if now-visibleAt+1e-6<APPEAR_DELAY then say('Aguardando botão aparecer')return end
        if now+1e-6<(nextAttemptAt or 0)then say('Aguardando próximo clique')return end
        local p,reason=point(target)
        if not p then nextAttemptAt=now+.12 say(reason)return end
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

-- Reação ao Idled adaptada do Infinite Yield (EdgeIY/infiniteyield, comando antiafk).
-- Gerencia somente a própria conexão; descarregar remove a rotina inteira.
local antiAfk={enabled=true,pending=false,state='Ligado · aguardando inatividade',pulses=0,failures=0}
do
    local nextAttempt=0
    local held
    local function dispose(input)if input.dispose then pcall(input.dispose)end end
    local function releaseHeld()
        if not held then return true end
        if not pcall(held.send,false)then return false end
        dispose(held)held=nil
        if clickOwner=='anti-afk'then clickOwner=nil end
        return true
    end
    local function send(input)
        if not pcall(input.send,true)then dispose(input)return false,nil,false end
        held=input
        return releaseHeld(),input.method,true
    end
    local function pulse()
        local ok,manager=pcall(function()return Instance.new('VirtualInputManager')end)
        if ok and manager then
            local done,method,accepted=send({method='Infinite Yield',
                send=function(down)manager:SendMouseButtonEvent(0,0,0,down,game,0)end,
                dispose=function()manager:Destroy()end})
            if accepted then return done,method end
        end
        local made,virtual=pcall(function()return UIS:CreateVirtualInput()end)
        if not made or not virtual then return false end
        local point=Vector2.new(0,0)
        return send({method='VirtualInput',send=function(down)
            virtual:SendMouseButton(point,Enum.UserInputType.MouseButton1,down)
        end})
    end
    function antiAfk.setEnabled(value)
        antiAfk.enabled=value antiAfk.pending=false nextAttempt=now
        antiAfk.state=value and 'Ligado · aguardando inatividade'or 'Desligado'
        if not value and not releaseHeld()then antiAfk.state='Aguardando liberação da entrada'end
    end
    function antiAfk.tick()
        if held then
            if now<nextAttempt then return end
            nextAttempt=now+.2
            if releaseHeld()then
                antiAfk.pulses=antiAfk.pulses+1 antiAfk.pending=false
                antiAfk.state=antiAfk.enabled and 'Ligado'or 'Desligado'
            end
            return
        end
        if not alive or not antiAfk.enabled or not antiAfk.pending or now<nextAttempt then return end
        if clickOwner then antiAfk.state='Aguardando outro toque'return end
        local focused=false pcall(function()focused=UIS:GetFocusedTextBox()~=nil end)
        if focused then antiAfk.state='Aguardando fim da edição'return end
        clickOwner='anti-afk'
        local ok,method=pulse()
        if held then
            antiAfk.method=method nextAttempt=now+.2
            antiAfk.state='Aguardando liberação da entrada'return
        end
        if clickOwner=='anti-afk'then clickOwner=nil end
        nextAttempt=now+15 antiAfk.pending=false
        if ok then
            antiAfk.pulses=antiAfk.pulses+1 antiAfk.method=method antiAfk.state='Ligado'
        else
            antiAfk.failures=antiAfk.failures+1 antiAfk.state='Entrada indisponível neste aparelho'
        end
    end
    function antiAfk.close()
        antiAfk.setEnabled(false)
        if held and not releaseHeld()then dispose(held)held=nil end
        if clickOwner=='anti-afk'then clickOwner=nil end
    end
    connect(me.Idled,function()
        if alive and antiAfk.enabled then antiAfk.pending=true end
    end)
end

-- Auto Swing próprio pela ativação normal da Tool, validada no teste do usuário.
minePrep={ready=false,state='Desligado',equips=0,activations=0,events=0,trace={}}
do
    local nextEquip,nextSwing,reEquipAt=0,0,0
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
        minePrep.forceTarget=nil reEquipAt=0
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
    function minePrep.canRetry()
        return watchedTool~=nil and watchedTool.Parent==me.Character and watchedTool.Enabled==true
    end
    function minePrep.retry(target)
        release()nextSwing=now+.2
        local hum=avatarBody()
        if not hum or eggRun.target~=target then return end
        minePrep.ready=false reEquipAt=now+.15 nextEquip=reEquipAt
        local ok=pcall(function()hum:UnequipTools()end)
        if not ok then
            local tool=pickaxe(me.Character)
            if tool then pcall(function()hum:EquipTool(tool)end)end
        end
        state('Retomando picareta')
    end
    function minePrep.tick()
        if heldTool then
            if not eggRun.active or petRun.active or heldTool.Parent~=me.Character
                or eggRun.target~=heldEgg or(heldEgg and not allowedFarmEgg(heldEgg))
                or(nativeState()==true and minePrep.forceTarget~=heldEgg)or now+1e-6>=releaseAt then release()else return end
        end
        if not eggRun.active then minePrep.ready=false return end
        minePrep.ready=false
        local hum,root=avatarBody()
        if not hum then release()disconnect()state('Aguardando personagem')return end
        if now<reEquipAt then state('Retomando picareta')return end
        if minePrep.forceTarget~=eggRun.target then minePrep.forceTarget=nil end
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
        if nativeState()==true and not(minePrep.forceTarget and minePrep.forceTarget==eggRun.target)then
            minePrep.mode='Auto Swing do jogo'
            state('Picareta pronta · Auto Swing do jogo')return
        end
        minePrep.mode=minePrep.forceTarget and 'Tool:Activate (retomada)'or 'Tool:Activate'
        state('Picareta pronta · '..minePrep.mode)
        if petRun.active or now<nextSwing then return end
        if not galaxyFence.ready or not galaxyFence.allowed(root.Position)then return end
        local info=eggRun.info
        if not info or info.root~=eggRun.target or info.done or not info.root:IsDescendantOf(workspace)or not allowedFarmEgg(info.root)then return end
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
    local rarities={}
    if raritySet then for rarity in pairs(raritySet)do rarities[#rarities+1]=rarity end table.sort(rarities)end
    local result={'PETS POR VALOR '..VERSION..' | BUILD='..BUILD..' | PlaceId='..game.PlaceId,
        'Candidatos='..#roots..' erros='..errors..' avisos='..noticeCount..' leituras_antigas_descartadas='..omitted,
        'Minimo='..rateText(minimum)..' raridade='..(#rarities>0 and table.concat(rarities,',')or 'Todas')
            ..' nomes='..(namesOnly and '3 iniciais' or 'Todos')..' bases=excluidas distancia=sem_limite',
        'Valor lido do CashPerSecond dentro do AnimalOverhead. SelfDestructTimer nao e dinheiro.',
        '-- ULTIMA LEITURA PERTO / INTERACAO --'}
    for _,line in ipairs(nearSnapshot)do result[#result+1]=line end
    result[#result+1]='-- AUTO EGG | '..farmArea.name..' ZoneIndex='..farmArea.index..' --'
    result[#result+1]='Tipos=Titanic(prioridade)/'..table.concat(farmArea.queue(),'/')
    result[#result+1]='Ordem='..eggRun.order..' rodada='..tostring(eggRun.roundKind or '-')
    result[#result+1]='Ativo='..tostring(eggRun.active)..' freando='..tostring(eggRun.parked~=nil)..' estado='..eggRun.state
    result[#result+1]='Aproximacao_adaptativa='..string.format('%.1f',eggRun.reach and eggRun.reach.inset or 0)..' studs; so apos tentativas sem queda de HP. Retomada e troca de alvo se travar.'
    for _,line in ipairs(eggRun.trace)do result[#result+1]=line end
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
-- Interface Obsidian: callbacks oficiais, sem OnChanged em tabelas de elementos.
eggStatus={Text='Desligado'}petRun.status={Text='Desligado'}auto2x.status={Text='Desligado'}
function eggRun.toggle()
    local wanted=not eggRun.active
    if autoIndex.enabled then autoIndex.setEnabled(false)end
    if farmWatch.enabled and(eggRun.active or petRun.active or petTransit.active)then farmWatch.setEnabled(false)end
    if petRun.active or petTransit.active then petRun.setEnabled(false)end
    setEggActive(wanted)
end

-- O botão flutuante mantém tamanho, aparência, posição e gestos da V19.
eggFloat={enabled=false,hidden=false}
do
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
        if v.X~=lastW or v.Y~=lastH then drag=nil place(x*v.X,y*v.Y,v)lastW,lastH=v.X,v.Y end
    end
    function eggFloat.tick()
        if pending and now>=pending then pending=nil if alive and eggFloat.enabled then eggRun.toggle()end end
    end
    function eggFloat.close()eggFloat.setEnabled(false)end
    connect(box.InputBegan,function(input)
        if not eggFloat.enabled or drag then return end
        if input.UserInputType~=Enum.UserInputType.Touch and input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
        eggFloat.fit()local v=view()if not v then return end
        moved=false drag={input=input,start=input.Position,x=x*v.X,y=y*v.Y,mouse=input.UserInputType==Enum.UserInputType.MouseButton1}
    end)
    connect(UIS.InputChanged,function(input)
        if not drag or not(input==drag.input or(drag.mouse and input.UserInputType==Enum.UserInputType.MouseMovement))then return end
        local delta=input.Position-drag.start
        if delta.Magnitude>=8 then moved=true pending=nil end
        if moved then local v=view()if v then place(drag.x+delta.X,drag.y+delta.Y,v)end end
    end)
    connect(UIS.InputEnded,function(input)if drag and input==drag.input then drag=nil end end)
    connect(box.Activated,function()
        if not alive or not eggFloat.enabled or moved then return end
        if pending and now<=pending+1e-6 then pending=nil eggFloat.hidden=not eggFloat.hidden eggFloat.refresh()
        else pending=now+.28 end
    end)
    connect(Run.RenderStepped,eggFloat.fit)
    eggFloat.fit()eggFloat.refresh()
end

serverGuard={enabled=false,mode=playerGui:GetAttribute('CMGalaxyQuitMode')=='Selecionados'and 'Selecionados'or 'Todos',
    selected={},except={},names=playerGui:GetAttribute('CMGalaxyQuitNames')or '',
    exceptions=playerGui:GetAttribute('CMGalaxyQuitExcept')or '',leaving=false,state='Desligado'}
do
    local function parse(value)
        local set={}
        for token in tostring(value):gmatch('[^,%s;]+')do
            local name=token:gsub('^@+','')
            if #name<1 or #name>64 or not name:match('^[A-Za-z0-9_]+$')then return nil,'Use @nomes de usuário separados por vírgula'end
            set[name:lower()]=true
        end
        return set
    end
    function serverGuard.setNames(value,except)
        local set,message=parse(value)
        if not set then hub.notify(message)return false end
        if except then serverGuard.except=set serverGuard.exceptions=value playerGui:SetAttribute('CMGalaxyQuitExcept',value)
        else serverGuard.selected=set serverGuard.names=value playerGui:SetAttribute('CMGalaxyQuitNames',value)end
        return true
    end
    function serverGuard.setEnabled(value)
        serverGuard.enabled=value serverGuard.state=value and 'Novas entradas'or 'Desligado'
    end
    function serverGuard.setMode(value)
        serverGuard.mode=value=='Selecionados'and 'Selecionados'or 'Todos'
        playerGui:SetAttribute('CMGalaxyQuitMode',serverGuard.mode)
    end
    serverGuard.selected=parse(serverGuard.names)or {}
    serverGuard.except=parse(serverGuard.exceptions)or {}
    connect(Players.PlayerAdded,function(player)
        if not alive or not serverGuard.enabled or serverGuard.leaving or player==me or player.UserId==me.UserId then return end
        local name=tostring(player.Name or '')local key=name:lower()
        if key==''or serverGuard.except[key]then return end
        if serverGuard.mode=='Selecionados'and not serverGuard.selected[key]then return end
        serverGuard.leaving=true
        local message='Saída automática: @'..name..' entrou no servidor.'
        serverGuard.reason=message serverGuard.state=message
        hub.notify(message)
        local ok,err=pcall(function()me:Kick(message)end)
        if ok then close()else
            serverGuard.leaving=false serverGuard.enabled=false serverGuard.state='Falha ao sair'
            hub.notify('Não foi possível sair: '..clean(err))
        end
    end)
end

function hub.notify(text)
    if hub.library and not hub.library.Unloaded then pcall(function()hub.library:Notify(text,3)end)end
end
function hub.covers(point)
    if not hub.root or not hub.root.Parent then return false end
    for _,obj in ipairs(hub.root:GetDescendants())do
        if obj:IsA('GuiObject')and(obj:IsA('GuiButton')or obj.Active)then
            local node=obj local visible=true
            while node and node~=hub.root.Parent do
                if(node:IsA('GuiObject')and not node.Visible)or(node:IsA('LayerCollector')and not node.Enabled)then visible=false break end
                node=node.Parent
            end
            if visible then
                local p,s=obj.AbsolutePosition,obj.AbsoluteSize
                if point.X>=p.X and point.Y>=p.Y and point.X<=p.X+s.X and point.Y<=p.Y+s.Y then return true end
            end
        end
    end
    return false
end
function hub.compactText(obj)
    if not(obj:IsA('TextLabel')or obj:IsA('TextButton')or obj:IsA('TextBox'))then return end
    if type(obj.TextSize)=='number'and obj.TextSize>12 then obj.TextSize=12 end
    if not obj.TextWrapped then obj.TextTruncate=Enum.TextTruncate.AtEnd end
end
function hub.compact(root)
    for _,obj in ipairs(root:GetDescendants())do hub.compactText(obj)end
end
function hub.petWake(root)
    if not alive or not petPickup.fastFirst or not petRun.enabled or petRun.active or petRun.carrying
        or(petTransit.active and not petTransit.recovering)then return end
    local world=workspace:FindFirstChild('WorldAnimals')
    if world and(not root or root==world or root:IsDescendantOf(world))then petRun.nextSearch=now end
end
function hub.scanWorld()
    local world=workspace:FindFirstChild('WorldAnimals')
    if not world then return end
    for _,root in ipairs(world:GetChildren())do
        if(root:IsA('Model')or root:IsA('BasePart'))and not records[root]then add(root,nil,false)hub.petWake(root)end
    end
end
function hub.refreshFilters(edited)
    if edited then filterEpoch=filterEpoch+1 end
    hub.scanWorld()
    for _,root in ipairs(roots)do
        if records[root]and root:IsDescendantOf(workspace)then
            dirty[root]=nil
            local ok=safe(inspect,root,false,false)
            if not ok then dirty[root]=true end
        end
    end
    if edited then hub.petWake()end
end
function hub.refreshArea()
    if not hub.controls.Area then return end
    local before=hub.muting hub.muting=true
    local wanted=farmArea.pending or farmArea.name
    if hub.controls.Area.Value~=wanted then hub.controls.Area:SetValue(wanted)end
    local values,selected,added={},{},{}
    for _,kind in ipairs(farmArea.queue())do
        for _,egg in ipairs(farmArea.profile.eggs)do
            if farmArea.kind(egg)==kind then
                local label=egg:gsub('(%l)(%u)','%1 %2')
                values[#values+1]=label selected[label]=true added[label]=true
            end
        end
    end
    for _,egg in ipairs(farmArea.profile.eggs)do
        local label=egg:gsub('(%l)(%u)','%1 %2')
        if not added[label]then values[#values+1]=label end
    end
    hub.controls.EggTypes:SetValues(values)
    hub.controls.EggTypes:SetValue(selected)
    hub.muting=before
end
function hub.refreshLogs()
    if not hub.labels.Log1 then return end
    local pages=math.max(1,math.ceil(#farmJournal.rows/8))farmJournal.page=math.clamp(farmJournal.page,1,pages)
    local signature=farmJournal.revision..'/'..farmJournal.page..'/'..farmJournal.state
    if hub.logSignature==signature then return end hub.logSignature=signature
    for i=1,8 do
        local row=farmJournal.rows[#farmJournal.rows-(farmJournal.page-1)*8-i+1]
        local text=row and string.format('%s · %s · %s\n%s · %s',os.date('%H:%M:%S',row.time),row.kind,
            row.name,row.rarity,rateText(row.value))or ''
        hub.labels['Log'..i]:SetText(text)
    end
end
function hub.refreshIndex()
    if not hub.controls.IndexArea then return end
    local before=hub.muting hub.muting=true
    if hub.controls.IndexArea.Value~=autoIndex.area then hub.controls.IndexArea:SetValue(autoIndex.area)end
    hub.controls.IndexPets:SetValues(autoIndex.catalog[autoIndex.area]or {})
    local selected={}
    for name in pairs(autoIndex.list())do selected[name]=true end
    hub.controls.IndexPets:SetValue(selected)
    hub.muting=before
end
function hub.sync()
    if not hub.loaded or hub.library.Unloaded then return end
    local values={AutoEgg=eggRun.active,AutoPet=petRun.enabled,Entrega=petTransit.enabled,ESP=enabled,
        Avisos=notificationsEnabled,FloatEgg=eggFloat.enabled,Speed2X=auto2x.enabled,SairAoEntrar=serverGuard.enabled,
        AntiAFK=antiAfk.enabled,AutoCheck=farmWatch.enabled,ConsoleClear=consoleCare.enabled,LogFarm=farmJournal.enabled,
        AutoIndex=autoIndex.enabled,FastInteract=petPickup.fastFirst}
    hub.muting=true
    local ok,err=pcall(function()
        for id,value in pairs(values)do local control=hub.controls[id]if control and control.Value~=value then control:SetValue(value)end end
        hub.refreshLogs()
    end)
    hub.muting=false
    if not ok then error(err)end
end
function hub.build()
    hub.building=true
    local source=game:HttpGet('https://raw.githubusercontent.com/deividcomsono/Obsidian/main/Library.lua')
    local chunk,message=loadstring(source,'Obsidian_UI')assert(chunk,message)
    local library=chunk()
    assert(type(library)=='table'and type(library.CreateWindow)=='function'and type(library.OnUnload)=='function',
        'Não foi possível carregar Obsidian UI')
    hub.library=library library.ShowToggleFrameInKeybinds=true
    library:OnUnload(function()hub.unloading=true close()end)
    local v=workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(800,600)
    local window=library:CreateWindow({Title='Pet Farm',Footer='made by NT',Center=true,AutoShow=true,Resizable=true,
        Size=UDim2.fromOffset(math.max(280,math.min(560,v.X-24)),math.max(180,math.min(410,v.Y-48))),
        ShowMobileButtons=true,MobileButtonsSide='Right',ShowCustomCursor=false,NotifySide='TopRight',Font=Enum.Font.Gotham,
        DisableSearch=true,MinContainerWidth=160,MinSidebarWidth=90,EnableCompacting=true})
    hub.window=window
    local farm=window:AddTab('Farm')local pets=window:AddTab('Pets')
    local indexTab=window:AddTab('Auto Index')
    local logs=window:AddTab('Logs')
    local speed=window:AddTab('Speed')local server=window:AddTab('Servidor')
    local farmBox=farm:AddLeftGroupbox('Automação')local filters=pets:AddLeftGroupbox('Filtros')
    local eggs=farm:AddRightGroupbox('Ovos')
    local visuals=pets:AddRightGroupbox('Visual')
    local treadmill=speed:AddLeftGroupbox('Esteira')local guard=server:AddLeftGroupbox('Saída automática')
    local lists=server:AddRightGroupbox('Pessoas')local session=server:AddRightGroupbox('Sessão')
    local history=logs:AddLeftGroupbox('Histórico')local historyActions=logs:AddRightGroupbox('Controle')
    local indexBox=indexTab:AddLeftGroupbox('Coleção')
    local function callback(fn)return function(value)if alive and not hub.building and not hub.muting then fn(value)if farmPrefs then farmPrefs.touch()end hub.sync()end end end
    local function normal(fn)return function(value)
        if autoIndex.enabled then autoIndex.setEnabled(false)end
        fn(value)
    end end
    local function toggle(box,id,text,default,fn)
        hub.controls[id]=box:AddToggle(id,{Text=text,Default=default,Callback=callback(fn)})
    end
    local function refreshFilters(edited)hub.refreshFilters(edited==true)end
    hub.controls.Area=farmBox:AddDropdown('Area',{Text='Bioma',Values=farmArea.names,Default=farmArea.name,Multi=false,
        Callback=callback(normal(farmArea.select))})
    toggle(farmBox,'AutoEgg','Auto Egg',false,function(value)
        if autoIndex.enabled then autoIndex.setEnabled(false)end
        if not value and farmWatch.enabled then farmWatch.setEnabled(false)end
        if value~=eggRun.active then if petRun.active or petTransit.active then petRun.setEnabled(false)end setEggActive(value)end
    end)
    toggle(farmBox,'AutoPet','Auto Pet',false,function(value)
        if autoIndex.enabled then autoIndex.setEnabled(false)end
        if not value and farmWatch.enabled then farmWatch.setEnabled(false)end
        petRun.setEnabled(value)
    end)
    toggle(farmBox,'FastInteract','Interagir rápido',false,function(value)petPickup.fastFirst=value if value then hub.petWake()end end)
    toggle(farmBox,'Entrega','Entregar',petTransit.enabled,function(value)
        if autoIndex.enabled then autoIndex.setEnabled(false)end
        if not value and farmWatch.enabled then farmWatch.setEnabled(false)end
        petTransit.setEnabled(value)
    end)
    toggle(farmBox,'AutoCheck','Auto Check',false,normal(farmWatch.setEnabled))
    toggle(farmBox,'FloatEgg','Botão Egg 1',false,function(value)eggFloat.setEnabled(value)end)
    hub.controls.EggTypes=eggs:AddDropdown('EggTypes',{Text='Ovos',Values={},Default={},Multi=true,AllowNull=true,
        Callback=callback(normal(farmArea.selection))})
    hub.controls.IndexArea=indexBox:AddDropdown('IndexArea',{Text='Ilha',Values=farmArea.names,Default=autoIndex.area,Multi=false,
        Callback=callback(autoIndex.selectArea)})
    hub.controls.IndexPets=indexBox:AddDropdown('IndexPets',{Text='Pets',Values=autoIndex.catalog[autoIndex.area],Default={},Multi=true,AllowNull=true,
        Callback=callback(autoIndex.selection)})
    toggle(indexBox,'AutoIndex','Auto Index',false,autoIndex.setEnabled)
    local function moneyView()
        local before=hub.muting hub.muting=true
        hub.controls.Minimum:SetValue(moneyNumber)
        if hub.controls.MoneyUnit then hub.controls.MoneyUnit:SetValue(moneyUnit)end
        hub.muting=before
    end
    hub.controls.Minimum=filters:AddInput('Minimum',{Text='Mínimo /s',Default=moneyNumber,Numeric=false,Finished=true,
        ClearTextOnFocus=false,Callback=callback(function(value)
            local parsed=parseMoney(value,moneyUnit=='Unid.'and ''or moneyUnit:upper(),false)
            if not parsed or parsed<0 then
                hub.notify('Informe um valor válido')moneyView()return
            end
            local unit=tostring(value):upper():gsub('%s+',''):gsub('/S$',''):match('([A-Z]+)$')
            if unit and UNITS[unit]then moneyUnit=unit=='Q'and 'Qa'or(unit=='QA'and 'Qa'or(unit=='QI'and 'Qi'or unit))end
            minimum=parsed moneyNumber=string.format('%.12g',minimum/UNITS[moneyUnit=='Unid.'and ''or moneyUnit:upper()])
            moneyView()refreshFilters(true)
        end)})
    hub.controls.MoneyUnit=filters:AddDropdown('MoneyUnit',{Text='Unidade',Values={'Unid.','K','M','B','T','Qa','Qi'},Default=moneyUnit,Multi=false,
        Callback=callback(function(value)
            local unit=value=='Unid.'and ''or tostring(value):upper()
            local n=parseMoney(moneyNumber,unit,false)
            if n then moneyUnit=value minimum=n refreshFilters(true)else moneyView()end
        end)})
    local rarityNames={'Todas','Common','Uncommon','Rare','Epic','Legendary','Mythic','Divine','Cosmic','Secret','Celestial','Inferno'}
    local rarityDefault={}
    if raritySet then for _,name in ipairs(rarityNames)do if raritySet[canonRarity(name)]then rarityDefault[#rarityDefault+1]=name end end else rarityDefault={'Todas'}end
    hub.controls.Rarity=filters:AddDropdown('Rarity',{Text='Raridades',Values=rarityNames,Default=rarityDefault,Multi=true,
        Callback=callback(function(value)
            local picked={}local count=0 local all=type(value)=='string'and value=='Todas'or type(value)=='table'and value.Todas
            for _,name in ipairs(rarityNames)do
                if name~='Todas'and(type(value)=='string'and canonRarity(value)==canonRarity(name)or type(value)=='table'and value[name])then
                    picked[canonRarity(name)]=true count=count+1
                end
            end
            local beforeAll=raritySet==nil
            if count==0 or(all and not beforeAll)then raritySet=nil else raritySet=picked end
            infernalOnly=raritySet~=nil and raritySet.infernal==true and count==1
            local view={}
            if not raritySet then view.Todas=true else for _,name in ipairs(rarityNames)do if raritySet[canonRarity(name)]then view[name]=true end end end
            local before=hub.muting hub.muting=true hub.controls.Rarity:SetValue(view)hub.muting=before
            refreshFilters(true)
        end)})
    toggle(visuals,'ESP','ESP',true,function(value)enabled=value refreshFilters()end)
    toggle(visuals,'Avisos','Avisos',true,function(value)
        notificationsEnabled=value
        if value then refreshFilters(false)else clearNotices()end
    end)
    toggle(treadmill,'Speed2X','Speed 2X',false,function(value)auto2x.setEnabled(value)end)
    toggle(guard,'SairAoEntrar','Sair ao entrar',false,function(value)serverGuard.setEnabled(value)end)
    toggle(session,'AntiAFK','Anti-AFK',true,antiAfk.setEnabled)
    toggle(session,'ConsoleClear','Limpar console',true,consoleCare.setEnabled)
    toggle(historyActions,'LogFarm','Registrar',true,function(value)farmJournal.enabled=value end)
    for i=1,8 do
        local label=history:AddLabel({Text='',DoesWrap=true,Size=11})
        if label.Holder then label.Holder.RichText=false end
        hub.labels['Log'..i]=label
    end
    historyActions:AddButton({Text='Mais antigos',Func=function()farmJournal.page=farmJournal.page+1 hub.refreshLogs()end})
    historyActions:AddButton({Text='Mais novos',Func=function()farmJournal.page=math.max(1,farmJournal.page-1)hub.refreshLogs()end})
    historyActions:AddButton({Text='Copiar',Func=function()
        if type(setclipboard)=='function'and pcall(setclipboard,farmJournal.text())then hub.notify('Logs copiados')else hub.notify('Área de transferência indisponível')end
    end})
    historyActions:AddButton({Text='Limpar',Func=function()farmJournal.clear()hub.refreshLogs()end})
    hub.controls.QuitMode=guard:AddDropdown('QuitMode',{Text='Modo',Values={'Todos','Selecionados'},
        Default=serverGuard.mode,Multi=false,Callback=callback(serverGuard.setMode)})
    hub.controls.QuitNames=lists:AddInput('QuitNames',{Text='Monitorados',Default=serverGuard.names,
        Placeholder='@nome1, @nome2',Finished=true,ClearTextOnFocus=false,AllowEmpty=true,
        Callback=callback(function(value)serverGuard.setNames(value,false)end)})
    hub.controls.QuitExcept=lists:AddInput('QuitExcept',{Text='Exceções',Default=serverGuard.exceptions,
        Placeholder='@nome1, @nome2',Finished=true,ClearTextOnFocus=false,AllowEmpty=true,
        Callback=callback(function(value)serverGuard.setNames(value,true)end)})
    session:AddButton({Text='Limpar agora',Func=function()consoleCare.clearNow()hub.sync()end})
    session:AddButton({Text='Descarregar',Func=function()close()end})
    local holder=hub.controls.AutoEgg.Holder
    if holder then hub.root=holder:FindFirstAncestorWhichIsA('ScreenGui')end
    if hub.root then hub.compact(hub.root)connect(hub.root.DescendantAdded,hub.compactText)end
    hub.building=false hub.loaded=true hub.refreshArea()hub.refreshIndex()hub.scanWorld()hub.sync()
end


local function onPrompt(prompt,reason)
    if not prompt:IsDescendantOf(workspace)then return end
    add(prompt,reason)
    local root=rootOf(prompt)
    if root then
        inspect(root,true)
        local data=records[root]and records[root].data
        if data then
            if farmJournal and(reason=='INICIO_SEGURAR'or reason=='INTERACAO_CONCLUIDA_LOCAL')and prompt.Name=='AnimalPickup'then farmJournal.watch(root,data)end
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
for _,scope in ipairs({workspace,playerGui})do connect(scope.DescendantAdded,function(obj)
    discover(obj,false)
    if scope==workspace then hub.petWake(obj)end
    if eggRun.active then
        local folder=eggFolder()
        if folder and obj:IsDescendantOf(folder)then eggRun.priorityAt=0 eggRun.titanicScanAt=0 eggRun.urgent=true end
    end
end)end
close=function()
    if not alive then return end
    alive=false
    serverGuard.enabled=false
    if autoIndex.enabled then autoIndex.setEnabled(false)end
    farmWatch.close()
    farmJournal.close()
    farmPrefs.save()
    consoleCare.close()
    petRun.setEnabled(false)
    setEggActive(false)
    Run:UnbindFromRenderStep(EGG_BIND)
    antiAfk.close()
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
    if hub.library and not hub.library.Unloaded and not hub.unloading then
        hub.unloading=true pcall(function()hub.library:Unload()end)
    end
    gui:Destroy()
end
connect(unload.Event,close)
connect(gui.Destroying,close)
farmPrefs.init()
farmArea.init()
farmJournal.init()
local uiOk,uiError=pcall(hub.build)
if not uiOk then close()error('Obsidian UI: '..tostring(uiError))end
connect(Run.Heartbeat,function(dt)
    now=now+dt elapsed=elapsed+dt
    eggFloat.tick()
    local okRoute,errRoute=safe(routeDiag.tick)
    if not okRoute then routeDiag.recording=false routeDiag.state='Erro: '..clean(errRoute)end
    local okTransit,errTransit=safe(petTransit.tick)
    if not okTransit then petTransit.fail('Erro no transporte: '..clean(errTransit))end
    local okArea=safe(farmArea.tick)
    if not okArea then farmArea.pending=nil end
    local okIndex=safe(autoIndex.tick)
    if not okIndex then autoIndex.setEnabled(false)end
    tickNotices()
    local okPet=safe(petRun.tick)
    if not okPet then
        if autoIndex.enabled then autoIndex.setEnabled(false)end
        petRun.setEnabled(false)petRun.state='Erro · tente novamente'
    end
    petRun.status.Text=petRun.state
    local okPrep=safe(minePrep.tick)
    if not okPrep then setEggActive(false)minePrep.state='Erro na preparação · tente novamente'end
    local ok2x=safe(auto2x.tick)
    if not ok2x then auto2x.setEnabled(false)auto2x.status.Text="Erro no detector · tente novamente"end
    local okIdle=safe(antiAfk.tick)
    if not okIdle then antiAfk.state='Erro na entrada de inatividade'end
    eggRun.controlElapsed=(eggRun.controlElapsed or 0)+dt
    if eggRun.active and (eggRun.urgent or eggRun.controlElapsed>=.05)then
        eggRun.urgent=false eggRun.controlElapsed=0
        local ok=safe(tickEgg)
        if not ok then setEggActive(false)eggRun.state='Erro, tente novamente'eggLog('ERRO_AUTO_EGG')end
    end
    eggStatus.Text=eggRun.state
    local okCheck=safe(farmWatch.tick)
    if not okCheck then farmWatch.state='Checagem aguardando nova tentativa'end
    local okConsole=safe(consoleCare.tick)
    if not okConsole then consoleCare.state='Limpeza indisponível neste aparelho'end
    safe(farmJournal.tick)
    safe(farmPrefs.tick)
    if recording and now>=expires then recording=false end
    if elapsed<0.1 then return end
    elapsed=0
    if now>=(hub.nextWorldScan or 0)then hub.nextWorldScan=now+.5 hub.scanWorld()end
    local processed=0
    for root in pairs(dirty)do
        dirty[root]=nil
        if records[root] and root:IsDescendantOf(workspace)then safe(inspect,root)processed=processed+1 end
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
                dirty[root]=nil safe(inspect,root) processed=processed+1
                if processed>=6 then break end
            end
        end
    end
    shownCount=0
    for _ in pairs(markers)do shownCount=shownCount+1 end
    status.Text=shownCount.." marcados"
    safe(hub.sync)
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
