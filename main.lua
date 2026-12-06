-- AutoStickBug: standalone Stick Bug controller. No Atlas loader or bundled framework.
if not game:IsLoaded() then game.Loaded:Wait() end
local env=(getgenv and getgenv()) or _G
if env.AutoStickBugStop then pcall(env.AutoStickBugStop) end
-- Remove the obsolete Atlas-based AutoStickBug window and its connected engine.
local oldAtlas=_G.atlas
if typeof(oldAtlas)=="Instance" and oldAtlas:IsA("ScreenGui") then
    local isOldStickBug=false
    for _,obj in ipairs(oldAtlas:GetDescendants()) do
        if obj:IsA("TextLabel") and obj.Text=="AutoStickBug" then isOldStickBug=true;break end
    end
    if isOldStickBug then pcall(function() oldAtlas:Destroy() end) end
end
local Players=game:GetService('Players')
local RS=game:GetService('ReplicatedStorage')
local Run=game:GetService('RunService')
local Tween=game:GetService('TweenService')
local Http=game:GetService('HttpService')
local UIS=game:GetService('UserInputService')
local player=Players.LocalPlayer
local cfg={enabled=false,circle=true,totem=true,loot=false,spawn=false,tickets=false,maintain=false,
    amulet=false,keepold=false,flighttokens=false,tokenrange=70,speed=40,height=20,stingers=false,
    amuletTier='Any',amuletFilters={}}
local file='autostickbug_'..player.UserId..'.json'
pcall(function()
    local saved=Http:JSONDecode(readfile(file))
    for key in pairs(cfg) do if saved[key]~=nil and type(saved[key])==type(cfg[key]) then cfg[key]=saved[key] end end
end)
cfg.enabled=false -- Starting never spends tickets or moves the character without enabling Start.
local function save() if writefile then pcall(writefile,file,Http:JSONEncode(cfg)) end end
local alive=true
local connections={}
local moving=nil
local platform=nil
local status
local function root() return player.Character and player.Character:FindFirstChild('HumanoidRootPart') end
local function screen() return player.PlayerGui:FindFirstChild('ScreenGui') end
local function cancelMove() if moving then moving:Cancel();moving=nil end end
local function stopMovement()
    cancelMove()
    if platform then platform:Destroy();platform=nil end
end
local function move(pos)
    local r=root();if not r or not cfg.enabled or not alive then return false end
    cancelMove()
    local duration=math.clamp((r.Position-pos).Magnitude/math.clamp(tonumber(cfg.speed) or 40,10,100),0.08,12)
    moving=Tween:Create(r,TweenInfo.new(duration,Enum.EasingStyle.Linear),{CFrame=CFrame.new(pos)})
    moving:Play()
    local start=os.clock()
    while alive and cfg.enabled and root()==r and os.clock()-start<duration+0.1 do
        if (r.Position-pos).Magnitude<1.5 then break end
        task.wait(0.05)
    end
    cancelMove()
    return alive and cfg.enabled and root()==r
end
local function visible(gui)
    if not gui or not gui:IsA('GuiObject') then return false end
    local p=gui
    while p and p~=player.PlayerGui do
        if p:IsA('GuiObject') and not p.Visible then return false end
        p=p.Parent
    end
    return true
end
local function click(button)
    if not visible(button) or not button:IsA('GuiButton') then return false end
    if firesignal then firesignal(button.MouseButton1Click);return true end
    local input=game:GetService('VirtualInputManager')
    local xy=button.AbsolutePosition+button.AbsoluteSize/2
    input:SendMouseButtonEvent(xy.X,xy.Y,0,true,game,0)
    input:SendMouseButtonEvent(xy.X,xy.Y,0,false,game,0)
    return true
end
local function fieldAt(pos)
    local folder=workspace:FindFirstChild('FlowerZones');if not folder then return end
    for _,part in ipairs(folder:GetChildren()) do
        if part:IsA('BasePart') then
            local p=part.CFrame:PointToObjectSpace(pos)
            if math.abs(p.X)<=part.Size.X/2 and math.abs(p.Z)<=part.Size.Z/2 then return part end
        end
    end
end
-- Atlas's Stick Bug targets are models with HumanoidRootPart; totems are StickBugTotem particles.
local bugs,totems,tokens={},{},{}
local function classify(obj)
    if obj:IsA('Model') and obj.Name:find('Stick Bug',1,true) then bugs[obj]=true end
    if obj.Name=='StickBugTotem' then totems[obj]=true end
end
for _,obj in ipairs(workspace:GetDescendants()) do classify(obj) end
connections[#connections+1]=workspace.DescendantAdded:Connect(classify)
connections[#connections+1]=workspace.DescendantRemoving:Connect(function(obj) bugs[obj]=nil;totems[obj]=nil end)
local collectibles=workspace:FindFirstChild('Collectibles')
if collectibles then
    for _,obj in ipairs(collectibles:GetChildren()) do tokens[obj]=true end
    connections[#connections+1]=collectibles.ChildAdded:Connect(function(obj) tokens[obj]=true end)
    connections[#connections+1]=collectibles.ChildRemoved:Connect(function(obj) tokens[obj]=nil end)
end
local abilityIds={}
for _,id in ipairs({'1629649299','1629547638','2319938240','8173559749','1442863423','1442859163','65867881',
    '1472256444','253828517','8083436978','8083943936','4889322534','4889470194','4519549299','4528208186',
    '4528414666','4519523935','2499540966','2499514197','4528379338','1874564120','3582519526',
    '1442898821','1442764904','1442725244','2000457501'}) do abilityIds[id]=true end
for _,name in ipairs({'AbilityTokens','BeeAbilities'}) do
    local module=RS:FindFirstChild(name)
    if module then pcall(function()
        local defs=require(module)
        if type(defs.GetTypes)=='function' then defs=defs.GetTypes() end
        for _,info in pairs(defs) do
            if type(info)=='table' then
                local id=tostring(info.TokenIcon or info.Icon or ''):match('%d+')
                if id then abilityIds[id]=true end
            end
        end
    end) end
end
local attempted=setmetatable({},{__mode='k'})
local function tokenTarget(field,abilitiesOnly)
    local r=root();if not r or not field then return end
    local best,dist=nil,math.clamp(tonumber(cfg.tokenrange) or 70,15,120)
    for obj in pairs(tokens) do
        if obj.Parent and obj:IsA('BasePart') and obj.Transparency<0.9 and fieldAt(obj.Position)==field
            and (not attempted[obj] or os.clock()-attempted[obj]>2) then
            local decal=obj:FindFirstChildWhichIsA('Decal')
            local id=decal and tostring(decal.Texture):match('%d+')
            local d=(obj.Position-r.Position).Magnitude
            if id and (not abilitiesOnly or abilityIds[id]) and d<dist then best=obj;dist=d end
        end
    end
    return best
end
local function collect(obj)
    attempted[obj]=os.clock()
    if platform then platform.CanCollide=false end
    local pos=obj.Position
    move(pos+Vector3.new(0,1.5,0))
    if obj.Parent and cfg.enabled then task.wait(0.15) end
end
local function npcSpawn()
    if not cfg.spawn then return end
    local sc=screen();if not sc then return end
    if cfg.maintain then
        for _,obj in ipairs(sc:GetDescendants()) do
            if obj.Name=='NymphBlessing' then
                local text=obj:FindFirstChild('Text')
                local percent=obj:FindFirstChild('Percent')
                if text and text:IsA('TextLabel') and text.Text=='x250' and percent and percent.Size.Y.Scale>=0.1 then return end
            end
        end
    end
    if not cfg.tickets then
        local ok,stats=pcall(function() return require(RS.ClientStatCache).Get() end)
        local t=ok and stats.SystemTimes and stats.SystemTimes.StickBugFreeEntry
        if not ok or not t then status.Text='Cannot verify free entry; tickets protected';return end
        if workspace:GetServerTimeNow()-t<129600 then status.Text='Waiting for free challenge';return end
    end
    local npc=workspace:FindFirstChild('NPCs') and workspace.NPCs:FindFirstChild('Stick Bug')
    local pad=npc and npc:FindFirstChild('Platform');if not pad then return end
    status.Text='Starting Stick Bug challenge'
    if not move(pad.Position+Vector3.new(0,3,0)) then return end
    local vim=game:GetService('VirtualInputManager')
    vim:SendKeyEvent(true,Enum.KeyCode.E,false,game);vim:SendKeyEvent(false,Enum.KeyCode.E,false,game)
    task.wait(0.5)
    local dialog=sc:FindFirstChild('NPC');local options=dialog and dialog:FindFirstChild('OptionFrame')
    if options then
        local first=options:FindFirstChild('Option1')
        if first and visible(first) then click(first) end
        task.wait(0.3)
        local second=options:FindFirstChild('Option2')
        if second and visible(second) then click(second) end
    end
    local q=sc:FindFirstChild('QuestionBox')
    if q and visible(q) and cfg.tickets then
        local box=q:FindFirstChild('Box');if box and box:FindFirstChild('YesButton') then click(box.YesButton) end
    end
end
local function handleAmulet()
    if not cfg.amulet then return end
    local sc=screen();local popup=sc and sc:FindFirstChild('RewardsPopUp')
    local frame=popup and popup:FindFirstChild('AmuletFrame')
    local title=frame and frame:FindFirstChild('Title')
    if not title or not title.Text:find('Stick Bug Amulet',1,true) or not visible(popup) then return end
    local accept=not cfg.keepold
    if cfg.amuletTier~='Any' and not title.Text:find(cfg.amuletTier,1,true) then accept=false end
    if accept then
        local full=''
        for _,obj in ipairs(frame:GetDescendants()) do if obj:IsA('TextLabel') then full..='\n'..obj.Text end end
        for name,min in pairs(cfg.amuletFilters) do
            local value
            for line in full:gmatch('[^\n]+') do
                if line:lower():find(tostring(name):lower(),1,true) then value=tonumber(line:match('([%d%.]+)'));break end
            end
            if not value or value<(tonumber(min) or math.huge) then accept=false;break end
        end
    end
    click(popup:FindFirstChild(accept and 'YesButton' or 'NoButton'))
    if accept then
        task.wait(0.2)
        local q=sc:FindFirstChild('QuestionBox');local box=q and q:FindFirstChild('Box')
        if visible(q) and box then click(box:FindFirstChild('YesButton')) end
    end
end
local function make(class,props,parent)
    local o=Instance.new(class);for k,v in pairs(props) do o[k]=v end;o.Parent=parent;return o
end
local gui=make('ScreenGui',{Name='AutoStickBug',ResetOnSpawn=false},(gethui and gethui()) or player.PlayerGui)
local win=make('Frame',{Size=UDim2.fromOffset(360,480),Position=UDim2.new(0.5,-180,0.5,-240),BackgroundColor3=Color3.fromRGB(18,19,26),BorderSizePixel=0,Active=true},gui)
make('UICorner',{CornerRadius=UDim.new(0,12)},win)
local title=make('TextLabel',{Text='AutoStickBug · Standalone',Font=Enum.Font.GothamBold,TextSize=16,TextColor3=Color3.new(1,1,1),BackgroundTransparency=1,Size=UDim2.new(1,-50,0,42)},win)
local close=make('TextButton',{Text='X',Size=UDim2.fromOffset(30,28),Position=UDim2.new(1,-36,0,7),BackgroundColor3=Color3.fromRGB(35,37,49),TextColor3=Color3.new(1,1,1),BorderSizePixel=0},win)
local list=make('ScrollingFrame',{Position=UDim2.fromOffset(10,48),Size=UDim2.new(1,-20,1,-84),AutomaticCanvasSize=Enum.AutomaticSize.Y,CanvasSize=UDim2.new(),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3},win)
make('UIListLayout',{Padding=UDim.new(0,5),SortOrder=Enum.SortOrder.LayoutOrder},list)
local order=0
local function row(label)
    order+=1
    local frame=make('Frame',{Size=UDim2.new(1,-4,0,33),BackgroundColor3=Color3.fromRGB(29,31,42),BorderSizePixel=0,LayoutOrder=order},list)
    make('UICorner',{CornerRadius=UDim.new(0,7)},frame)
    make('TextLabel',{Text=label,Size=UDim2.new(1,-85,1,0),Position=UDim2.fromOffset(9,0),BackgroundTransparency=1,Font=Enum.Font.GothamBold,TextSize=10,TextColor3=Color3.fromRGB(231,234,243),TextXAlignment=Enum.TextXAlignment.Left},frame)
    return frame
end
for _,entry in ipairs({{'Start','enabled'},{'Tween In Circle','circle'},{'Destroy Totems','totem'},{'Collect Loot','loot'},
    {'Auto Spawn','spawn'},{'Use Tickets','tickets'},{'Maintain Nymph Blessing','maintain'},{'Auto Stick Bug Amulet','amulet'},
    {'Auto Keep Old','keepold'},{'Collect Bee Tokens In Flight','flighttokens'},{'Use Stingers','stingers'}}) do
    local frame=row(entry[1]);local key=entry[2]
    local button=make('TextButton',{Size=UDim2.fromOffset(58,23),Position=UDim2.new(1,-64,0.5,-11),Font=Enum.Font.GothamBold,TextSize=10,TextColor3=Color3.new(1,1,1),BorderSizePixel=0},frame)
    make('UICorner',{CornerRadius=UDim.new(1,0)},button)
    local function refresh() button.Text=cfg[key] and 'ON' or 'OFF';button.BackgroundColor3=cfg[key] and Color3.fromRGB(55,178,111) or Color3.fromRGB(56,59,76) end
    button.Activated:Connect(function() cfg[key]=not cfg[key];if key=='enabled' and not cfg.enabled then stopMovement() end;save();refresh() end);refresh()
end
for _,entry in ipairs({{'Flight Token Radius','tokenrange',15,120},{'Tween Speed','speed',10,100},{'Flight Height','height',10,40}}) do
    local frame=row(entry[1]);local key=entry[2]
    local box=make('TextBox',{Text=tostring(cfg[key]),Size=UDim2.fromOffset(64,23),Position=UDim2.new(1,-70,0.5,-11),ClearTextOnFocus=false,BackgroundColor3=Color3.fromRGB(43,45,61),TextColor3=Color3.new(1,1,1),TextSize=11,BorderSizePixel=0},frame)
    box.FocusLost:Connect(function() cfg[key]=math.clamp(tonumber(box.Text) or cfg[key],entry[3],entry[4]);box.Text=tostring(cfg[key]);save() end)
end
local tierRow=row('Amulet Tier')
local tier=make('TextButton',{Text=cfg.amuletTier,Size=UDim2.fromOffset(72,23),Position=UDim2.new(1,-78,0.5,-11),BackgroundColor3=Color3.fromRGB(43,45,61),TextColor3=Color3.new(1,1,1),TextSize=10,BorderSizePixel=0},tierRow)
tier.Activated:Connect(function() local values={'Any','Bronze','Silver','Gold','Diamond'};local i=table.find(values,cfg.amuletTier) or 1;cfg.amuletTier=values[i%#values+1];tier.Text=cfg.amuletTier;save() end)
local filterRow=row('Amulet minimum stats (JSON)');filterRow.Size=UDim2.new(1,-4,0,62)
local filter=make('TextBox',{Text=Http:JSONEncode(cfg.amuletFilters),PlaceholderText='{"Bee Attack":2}',Size=UDim2.new(1,-16,0,26),Position=UDim2.fromOffset(8,31),ClearTextOnFocus=false,BackgroundColor3=Color3.fromRGB(43,45,61),TextColor3=Color3.new(1,1,1),TextSize=10,BorderSizePixel=0},filterRow)
filter.FocusLost:Connect(function() local ok,value=pcall(Http.JSONDecode,Http,filter.Text);if ok and type(value)=='table' then cfg.amuletFilters=value;save() else filter.Text=Http:JSONEncode(cfg.amuletFilters) end end)
status=make('TextLabel',{Text='Stopped',Size=UDim2.new(1,-20,0,28),Position=UDim2.new(0,10,1,-30),BackgroundTransparency=1,TextColor3=Color3.fromRGB(170,170,210),Font=Enum.Font.GothamBold,TextSize=10},win)
local reopen=make('TextButton',{Text='SB',Visible=false,Size=UDim2.fromOffset(38,32),Position=UDim2.fromOffset(20,120),BackgroundColor3=Color3.fromRGB(35,37,49),TextColor3=Color3.new(1,1,1)},gui)
close.Activated:Connect(function() win.Visible=false;reopen.Visible=true end)
reopen.Activated:Connect(function() win.Visible=true;reopen.Visible=false end)
local drag,origin,initial
connections[#connections+1]=title.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then drag=input;origin=input.Position;initial=win.Position end end)
connections[#connections+1]=UIS.InputChanged:Connect(function(input) if drag and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then local d=input.Position-origin;win.Position=initial+UDim2.fromOffset(d.X,d.Y) end end)
connections[#connections+1]=UIS.InputEnded:Connect(function(input) if input==drag or input.UserInputType==Enum.UserInputType.MouseButton1 then drag=nil end end)
env.AutoStickBugStop=function() alive=false;cfg.enabled=false;stopMovement();for _,c in ipairs(connections) do c:Disconnect() end;gui:Destroy() end
local lastSpawn,lastStinger,lastField,lootUntil=0,0,nil,0
local hadChallenge=false
local phase=0
local lastError=0
task.spawn(function()
    while alive do
        if cfg.enabled then
            local ok,err=pcall(function()
                handleAmulet()
                local sc=screen();local info=sc and sc:FindFirstChild('ChallengeInfo');info=info and info:FindFirstChild('SBChallengeInfo')
                local active=info and visible(info) and info.Position.X.Scale<0.9
                if not active then
                    stopMovement()
                    if hadChallenge and cfg.loot then lootUntil=os.clock()+6 end
                    hadChallenge=false
                    if cfg.loot and os.clock()<lootUntil then
                        local t=tokenTarget(lastField,false);if t then collect(t) end
                        status.Text='Collecting challenge loot';return
                    end
                    status.Text='Waiting for Stick Bug'
                    if cfg.spawn and os.clock()-lastSpawn>15 then lastSpawn=os.clock();npcSpawn() end
                    return
                end
                hadChallenge=true
                local target
                if cfg.totem then for obj in pairs(totems) do if obj.Parent then target=obj:FindFirstChild('Part') or (obj:IsA('BasePart') and obj);if target then break end end end end
                local totem=target~=nil
                if not target then for obj in pairs(bugs) do if obj.Parent then local r=obj:FindFirstChild('HumanoidRootPart');local h=obj:FindFirstChildOfClass('Humanoid');if r and (not h or h.Health>0) then target=r;break end end end end
                if not target then status.Text='Waiting for next Stick Bug field';return end
                lastField=fieldAt(target.Position) or lastField
                if cfg.flighttokens then local t=tokenTarget(lastField,true);if t then status.Text='Collecting bee ability';collect(t);return end end
                if cfg.stingers and os.clock()-lastStinger>31 then
                    lastStinger=os.clock();local events=RS:FindFirstChild('Events');local event=events and events:FindFirstChild('PlayerActivesCommand')
                    if event then event:FireServer({Name='Stinger'}) end
                end
                local r=root();if not r then return end
                if not platform then platform=make('Part',{Name='AutoStickBugPlatform',Anchored=true,CanCollide=true,Transparency=1,Size=Vector3.new(12,1,12)},workspace) end
                phase+=math.pi/2
                local offset=totem and Vector3.new(0,3,0) or (cfg.circle and Vector3.new(math.cos(phase)*20,cfg.height,math.sin(phase)*20) or Vector3.new(0,cfg.height,25))
                local dest=target.Position+offset
                platform.CanCollide=true;platform.Position=dest-Vector3.new(0,3.5,0)
                status.Text=totem and 'Destroying totem' or 'Stick Bug: flying'
                move(dest)
                local hum=player.Character and player.Character:FindFirstChildOfClass('Humanoid');if hum then hum:ChangeState(Enum.HumanoidStateType.Running) end
                local tool=player.Character and player.Character:FindFirstChildOfClass('Tool');if tool then tool:Activate() end
            end)
            if not ok and os.clock()-lastError>5 then lastError=os.clock();warn('[AutoStickBug] '..tostring(err));status.Text='Error: see executor console';stopMovement() end
        else status.Text='Stopped' end
        task.wait(0.2)
    end
end)
