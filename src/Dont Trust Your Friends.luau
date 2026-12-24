-- Dont Trust Your Friends cheat
getgenv().cheat = getgenv().cheat or {}
if getgenv().cheat.unload then getgenv().cheat.unload() end

local Players = game:GetService("Players")
local RS = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local CS = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local SharedConfig = game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config")
local lp = Players.LocalPlayer

local settings = {
    infiniteStamina = false,
    speed = 16,
    monsterESP = false,
    lootESP = false,
    giftESP = true,
}
local menuOpen = true
local connections = {}

local origLighting = {
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    ExposureCompensation = Lighting.ExposureCompensation,
    Brightness = Lighting.Brightness,
}

local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(connections, c)
    return c
end

-- ===================== ESP =====================
local folders = {
    monster = Instance.new("Folder", lp:WaitForChild("PlayerGui")),
    loot    = Instance.new("Folder", lp:WaitForChild("PlayerGui")),
    gift    = Instance.new("Folder", lp:WaitForChild("PlayerGui")),
}
folders.monster.Name = "MonsterESP"
folders.loot.Name = "LootESP"
folders.gift.Name = "GiftESP"

local active = { monster = {}, loot = {}, gift = {} }

local function clearTable(tbl)
    for _, objs in pairs(tbl) do
        for _, o in ipairs(objs) do pcall(o.Destroy, o) end
    end
    table.clear(tbl)
end

local function clearOne(tbl, model)
    local objs = tbl[model]
    if not objs then return end
    for _, o in ipairs(objs) do pcall(o.Destroy, o) end
    tbl[model] = nil
end

local function createESP(model, folder, color, text, activeTbl)
    if activeTbl[model] then return end
    local root = model:FindFirstChild("HumanoidRootPart")
        or model.PrimaryPart
        or model:FindFirstChildWhichIsA("BasePart")
    if not root then return end

    local h = Instance.new("Highlight")
    h.Adornee = model
    h.FillColor = color
    h.OutlineColor = color:Lerp(Color3.new(1,1,1), 0.3)
    h.FillTransparency = 0.5
    h.OutlineTransparency = 0
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.Parent = folder

    local b = Instance.new("BillboardGui")
    b.Adornee = root
    b.Size = UDim2.fromOffset(160, 40)
    b.StudsOffset = Vector3.new(0, 6, 0)
    b.AlwaysOnTop = true
    b.MaxDistance = 500
    b.Parent = folder

    local l = Instance.new("TextLabel")
    l.Size = UDim2.fromScale(1, 1)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = color
    l.TextStrokeTransparency = 0.4
    l.Font = Enum.Font.ArialBold
    l.TextSize = 13
    l.Parent = b

    activeTbl[model] = { h, b }

    connect(model.AncestryChanged, function()
        if not model.Parent and activeTbl[model] then
            clearOne(activeTbl, model)
        end
    end)
end

local ESP_CONFIG = {
    loot = {
        folder = folders.loot, activeTbl = active.loot,
        getList = function()
            local p = workspace:FindFirstChild("Pickups")
            return p and p:GetChildren() or {}
        end,
        filter = function(m)
            if not m:IsA("Model") then return false end
            return not m:GetAttributes().Sucking
        end,
        color = function(m)
            local a = m:GetAttributes()
            if a.Rarity == "Rainbow" then return Color3.fromRGB(180, 100, 255)
            elseif a.Rarity == "Golden"  then return Color3.fromRGB(255, 200, 50) 
            elseif (tonumber(a.Value) or 0) >= 200 then return Color3.fromRGB(255, 50, 50) end
            return Color3.fromRGB(80, 255, 120)
        end,
        text = function(m) return m.Name:upper() end,
    },
    gift = {
        folder = folders.gift, activeTbl = active.gift,
        getList = function()
            local g = workspace:FindFirstChild("Gifts")
            return g and g:GetChildren() or {}
        end,
        filter = function(m)
            return m:IsA("Model") and m:FindFirstChild("Box") and m:FindFirstChild("Lid")
        end,
        color = function() return Color3.fromRGB(80, 120, 255) end,
        text = function() return "GIFT" end,
    },
    monster = {
        folder = folders.monster, activeTbl = active.monster,
        getList = function() return workspace:GetChildren() end,
        filter = function(m)
            if not m:IsA("Model") then return false end
            if not m:FindFirstChildOfClass("Humanoid") then return false end
            if not m:FindFirstChild("HumanoidRootPart") then return false end
            if m == lp.Character or m.Name == "Viewmodel" then return false end
            if Players:GetPlayerFromCharacter(m) then return false end
            return true
        end,
        color = function(m)
            return m.Name == "Monster" and Color3.fromRGB(255, 40, 40) or Color3.fromRGB(255, 140, 40)
        end,
        text = function(m)
            return m.Name == "Monster" and "MONSTER" or "FAKE"
        end,
    },
}

local function scanESP(kind)
    local cfg = ESP_CONFIG[kind]
    if not settings[kind.."ESP"] then
        clearTable(cfg.activeTbl)
        return
    end
    local list = cfg.getList()
    local seen = {}
    for _, m in ipairs(list) do
        if cfg.filter(m) then
            seen[m] = true
            if not cfg.activeTbl[m] then
                createESP(m, cfg.folder, cfg.color(m), cfg.text(m), cfg.activeTbl)
            end
        end
    end
    for model in pairs(cfg.activeTbl) do
        if not seen[model] then clearOne(cfg.activeTbl, model) end
    end
end

local updateLootESP    = function() scanESP("loot")    end
local updateGiftESP    = function() scanESP("gift")    end
local updateMonsterESP = function() scanESP("monster") end

-- ===================== FPS FIX =====================
local function killFx(model)
    if not model or not model:IsA("Model") then return end
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("PointLight") or d:IsA("ParticleEmitter") then
            d.Enabled = false
        end
    end
end

local function killFxAll(folder)
    if not folder then return end
    for _, c in ipairs(folder:GetChildren()) do killFx(c) end
end

local monsterPending = false
connect(workspace.DescendantAdded, function()
    if not settings.monsterESP or monsterPending then return end
    monsterPending = true
    task.delay(0.1, function()
        monsterPending = false
        updateMonsterESP()
    end)
end)

task.spawn(function()
    local pickups = workspace:WaitForChild("Pickups", 15)
    if pickups then
        killFxAll(pickups)
        connect(pickups.ChildAdded, function(child)
            killFx(child)
            task.defer(updateLootESP)
        end)
        connect(pickups.ChildRemoved, function(child)
            clearOne(active.loot, child)
        end)
    end

    local gifts = workspace:WaitForChild("Gifts", 15)
    if gifts then
        connect(gifts.ChildAdded, function()
            task.defer(updateGiftESP)
        end)
        connect(gifts.ChildRemoved, function(child)
            clearOne(active.gift, child)
        end)
    end
end)

-- ===================== FULLBRIGHT + CULL =====================
local MAX_DIST = 100
local lastLight = 0
connect(RS.Heartbeat, function()

    local cam = workspace.CurrentCamera
    if not cam then return end
    local camPos = cam.CFrame.Position
    for _, objs in pairs(active.loot) do
        local b = objs[2]
        if b and b.Adornee then
            local dist = (b.Adornee.Position - camPos).Magnitude
            b.Enabled = dist <= MAX_DIST
        end
    end
    local now = os.clock()
    if now - lastLight < 0.5 then return end
    lastLight = now

    --[[local cam = workspace.CurrentCamera
    local pickups = workspace:FindFirstChild("Pickups")
    if pickups and cam then
        local camPos = cam.CFrame.Position
        for _, c in ipairs(pickups:GetChildren()) do
            if c:IsA("Model") then
                local ok, pivot = pcall(c.GetPivot, c)
                if ok then
                    local vis = (pivot.Position - camPos).Magnitude <= MAX_DIST
                    for _, d in ipairs(c:GetDescendants()) do
                        if d:IsA("BillboardGui") and d.Enabled ~= vis then
                            d.Enabled = vis
                        end
                    end
                end
            end
        end
    end]]

    Lighting.Ambient = Color3.fromRGB(90, 90, 100)
    Lighting.OutdoorAmbient = Color3.fromRGB(110, 110, 120)
    Lighting.ExposureCompensation = 0.15
    Lighting.Brightness = 1.8
    local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
    if atmo then
        atmo.Density = 0.08
        atmo.Haze = 0
    end
    for _, light in ipairs(CS:GetTagged("CeilingLight")) do
        if light:IsA("BasePart") then
            local sl = light:FindFirstChildOfClass("SurfaceLight")
            if sl then
                sl.Enabled = true
                sl.Brightness = 1.4
            end
            light.Material = Enum.Material.Neon
        end
    end
end)

-- ===================== WEAPON AUTO-FIRE =====================
local weaponEvent
for _, obj in ipairs(game.ReplicatedStorage:GetDescendants()) do
    if obj:IsA("RemoteEvent") and obj.Name:lower():find("weapon") then
        weaponEvent = obj
        break
    end
end

local shooting, lastShot = false, 0
connect(UIS.InputBegan, function(input, gpe)
    if not gpe and not menuOpen and input.UserInputType == Enum.UserInputType.MouseButton1 then
        shooting = true
    end
end)
connect(UIS.InputEnded, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        shooting = false
    end
end)

-- ===================== STAMINA =====================
local staminaCfg, origDrain, origRegen
pcall(function()
    local Config = require(SharedConfig)
    if Config and Config.Player then
        staminaCfg  = Config.Player
        origDrain   = staminaCfg.StaminaDrain
        origRegen   = staminaCfg.StaminaRegen
    end
end)

local function applyInfiniteStamina(on)
    if not staminaCfg then return end
    pcall(function()
        if on then
            staminaCfg.StaminaDrain = 1
            staminaCfg.StaminaRegen = 1000
        else
            staminaCfg.StaminaDrain = origDrain or staminaCfg.StaminaDrain
            staminaCfg.StaminaRegen = origRegen or staminaCfg.StaminaRegen
        end
    end)
end

-- ===================== MAIN LOOP =====================
connect(RS.RenderStepped, function()
    if menuOpen then
        UIS.MouseBehavior = Enum.MouseBehavior.Default
        UIS.MouseIconEnabled = true
        GuiService.SelectedObject = nil
    end

    local char = lp.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health > 0 and hum.WalkSpeed ~= settings.speed then
        hum.WalkSpeed = settings.speed
    end

    if not weaponEvent or not shooting or menuOpen then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then return end
    local item = tool:GetAttribute("Item")
    if item ~= "Pistol" and item ~= "Minigun" then return end
    if os.clock() - lastShot < 0.03 then return end
    lastShot = os.clock()
    if char:FindFirstChild("Head") then
        weaponEvent:FireServer("Shoot", item, workspace.CurrentCamera.CFrame.LookVector)
    end
end)

-- ===================== GUI =====================
local gui = Instance.new("ScreenGui")
gui.Name = "CheatMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.Parent = lp.PlayerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(220, 240)
frame.Position = UDim2.new(0, 10, 0.4, 0)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
frame.Active = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 28)
title.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
title.Text = "MENU [RightShift]"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.SourceSansBold
title.TextSize = 14
title.Parent = frame
Instance.new("UICorner", title).CornerRadius = UDim.new(0, 8)

local dragging, dragStart, startPos
connect(title.InputBegan, function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = i.Position
        startPos = frame.Position
    end
end)
connect(UIS.InputChanged, function(i)
    if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
        local d = i.Position - dragStart
        frame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + d.X,
            startPos.Y.Scale, startPos.Y.Offset + d.Y
        )
    end
end)
connect(UIS.InputEnded, function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

local function makeToggle(text, y, key, onChange)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 28)
    btn.Position = UDim2.fromOffset(8, y)
    btn.BackgroundColor3 = settings[key] and Color3.fromRGB(40, 120, 40) or Color3.fromRGB(50, 50, 50)
    btn.Text = text .. ": " .. (settings[key] and "ON" or "OFF")
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.SourceSans
    btn.TextSize = 13
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    btn.Activated:Connect(function()
        settings[key] = not settings[key]
        btn.Text = text .. ": " .. (settings[key] and "ON" or "OFF")
        btn.BackgroundColor3 = settings[key] and Color3.fromRGB(40, 120, 40) or Color3.fromRGB(50, 50, 50)
        if onChange then onChange() end
    end)
end

local function refreshESPs()
    updateMonsterESP(); updateLootESP(); updateGiftESP()
end

makeToggle("Infinite Stamina", 38, "infiniteStamina",
    function() applyInfiniteStamina(settings.infiniteStamina) end)
makeToggle("Monster ESP", 72, "monsterESP", refreshESPs)
makeToggle("Loot ESP", 106, "lootESP", refreshESPs)

local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.new(1, -16, 0, 18)
speedLabel.Position = UDim2.fromOffset(8, 142)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = "Speed: 16"
speedLabel.TextColor3 = Color3.new(1, 1, 1)
speedLabel.Font = Enum.Font.SourceSans
speedLabel.TextSize = 13
speedLabel.Parent = frame

local slider = Instance.new("TextButton")
slider.Size = UDim2.new(1, -16, 0, 18)
slider.Position = UDim2.fromOffset(8, 162)
slider.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
slider.Text = ""
slider.Parent = frame
Instance.new("UICorner", slider).CornerRadius = UDim.new(0, 4)

local fill = Instance.new("Frame")
fill.Size = UDim2.new(0, 0, 1, 0)
fill.BackgroundColor3 = Color3.fromRGB(80, 140, 255)
fill.Parent = slider
Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 4)

connect(slider.InputBegan, function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
    local conn
    conn = UIS.InputChanged:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseMovement then
            local rel = math.clamp(
                (inp.Position.X - slider.AbsolutePosition.X) / slider.AbsoluteSize.X, 0, 1
            )
            settings.speed = math.floor(16 + rel * 80)
            fill.Size = UDim2.new(rel, 0, 1, 0)
            speedLabel.Text = "Speed: " .. settings.speed
        end
    end)
    UIS.InputEnded:Once(function()
        if conn then conn:Disconnect() end
    end)
end)

local unloadBtn = Instance.new("TextButton")
unloadBtn.Size = UDim2.new(1, -16, 0, 26)
unloadBtn.Position = UDim2.fromOffset(8, 192)
unloadBtn.BackgroundColor3 = Color3.fromRGB(150, 40, 40)
unloadBtn.Text = "UNLOAD"
unloadBtn.TextColor3 = Color3.new(1, 1, 1)
unloadBtn.Font = Enum.Font.SourceSansBold
unloadBtn.Parent = frame
Instance.new("UICorner", unloadBtn).CornerRadius = UDim.new(0, 6)

local function unload()
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    clearTable(active.monster)
    clearTable(active.loot)
    clearTable(active.gift)
    folders.monster:Destroy()
    folders.loot:Destroy()
    folders.gift:Destroy()
    gui:Destroy()

    -- откат
    if staminaCfg and origDrain then
        staminaCfg.StaminaDrain = origDrain
        staminaCfg.StaminaRegen = origRegen
    end
    Lighting.Ambient = origLighting.Ambient
    Lighting.OutdoorAmbient = origLighting.OutdoorAmbient
    Lighting.ExposureCompensation = origLighting.ExposureCompensation
    Lighting.Brightness = origLighting.Brightness

    local char = lp.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = 16 end
    end

    getgenv().cheat.unload = nil
end

unloadBtn.Activated:Connect(unload)
getgenv().cheat.unload = unload

connect(UIS.InputBegan, function(input)
    if input.KeyCode == Enum.KeyCode.RightShift then
        menuOpen = not menuOpen
        frame.Visible = menuOpen
    end
end)