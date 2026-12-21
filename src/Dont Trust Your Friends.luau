-- ============================================================
--  Dont Trust Your Friends script
-- ============================================================
getgenv().cheat = getgenv().cheat or {}
if getgenv().cheat.unload then
    getgenv().cheat.unload()
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local CollectionService = game:GetService("CollectionService")
local lp = Players.LocalPlayer

local settings = {
    infiniteStamina = false,
    speed = 16,
    monsterESP = false,
    lootESP = false
}

local menuOpen = true
local connections = {}

local function connect(signal, fn)
    local c = signal:Connect(fn)
    table.insert(connections, c)
    return c
end

-- ===================== ESP =====================
local monsterESPFolder = Instance.new("Folder", lp:WaitForChild("PlayerGui"))
monsterESPFolder.Name = "MonsterESP"

local lootESPFolder = Instance.new("Folder", lp:WaitForChild("PlayerGui"))
lootESPFolder.Name = "LootESP"

local monsterActive = {}
local lootActive = {}

local function clearTable(tbl)
    for model, objs in pairs(tbl) do
        for _, obj in ipairs(objs) do
            pcall(function() obj:Destroy() end)
        end
    end
    table.clear(tbl)
end

local function createESP(model, folder, color, text, activeTbl)
    if activeTbl[model] then return end
    local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
    if not root then return end

    local highlight = Instance.new("Highlight")
    highlight.Adornee = model
    highlight.FillColor = color
    highlight.OutlineColor = color:Lerp(Color3.new(1,1,1), 0.3)
    highlight.FillTransparency = 0.5
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = folder

    local bill = Instance.new("BillboardGui")
    bill.Adornee = root
    bill.Size = UDim2.fromOffset(160, 40)
    bill.StudsOffset = Vector3.new(0, 6, 0)
    bill.AlwaysOnTop = true
    bill.Parent = root

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = color
    label.TextStrokeTransparency = 0.4
    label.Font = Enum.Font.ArialBold
    label.TextSize = 13
    label.Parent = bill

    activeTbl[model] = {highlight, bill}

    model.AncestryChanged:Connect(function()
        if not model.Parent and activeTbl[model] then
            for _, o in ipairs(activeTbl[model]) do
                pcall(function() o:Destroy() end)
            end
            activeTbl[model] = nil
        end
    end)
end

local function forceVisible(model)
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then
            d.LocalTransparencyModifier = 0
        end
    end
end

-- Loot ESP
local function updateLootESP()
    if not settings.lootESP then
        clearTable(lootActive)
        return
    end

    local pickups = workspace:FindFirstChild("Pickups")
    if not pickups then return end

    for _, child in ipairs(pickups:GetChildren()) do
        if child:IsA("Model") and not child:GetAttribute("Sucking") and not lootActive[child] then
            local color = Color3.fromRGB(80, 255, 120)
            if child.Name == "Teeth" then color = Color3.fromRGB(255, 80, 80)
            elseif child.Name == "MusicBox" then color = Color3.fromRGB(180, 100, 255)
            elseif child.Name:find("Coin") or child.Name:find("Gold") then color = Color3.fromRGB(255, 200, 50) end
            createESP(child, lootESPFolder, color, child.Name:upper(), lootActive)
        end
    end
end

-- Monster ESP
local function updateMonsterESP()
    if not settings.monsterESP then
        clearTable(monsterActive)
        return
    end

    local monsterModel = workspace:FindFirstChild("Monster")
    if monsterModel and not monsterActive[monsterModel] then
        forceVisible(monsterModel)
        createESP(monsterModel, monsterESPFolder, Color3.fromRGB(255, 40, 40), "MONSTER", monsterActive)
    end

    for _, model in ipairs(workspace:GetChildren()) do
        if model:IsA("Model") 
            and model:FindFirstChildOfClass("Humanoid")
            and model:FindFirstChild("HumanoidRootPart")
            and model ~= lp.Character
            and model ~= monsterModel
            and model.Name ~= "Viewmodel"
            and not Players:GetPlayerFromCharacter(model)   -- <-- вот это вернул
            and not monsterActive[model]
        then
            forceVisible(model)
            createESP(model, monsterESPFolder, Color3.fromRGB(255, 140, 40), "FAKE", monsterActive)
        end
    end
end

connect(workspace.DescendantAdded, function(desc)
    if not settings.monsterESP then return end
    if desc:IsA("Model") and desc:FindFirstChildOfClass("Humanoid") then
        task.defer(updateMonsterESP)
    end
end)

task.spawn(function()
    local pickups = workspace:WaitForChild("Pickups", 15)
    if pickups then
        connect(pickups.ChildAdded, function()
            if settings.lootESP then task.defer(updateLootESP) end
        end)
    end
end)

connect(workspace.ChildAdded, function(child)
    if child.Name == "Pickups" and settings.lootESP then
        task.delay(0.6, updateLootESP)
    end
end)

-- ===================== MAIN LOOP =====================
local lastESP = 0
local lastLight = 0

connect(RunService.Heartbeat, function()
    local now = os.clock()

    -- ESP реже
    if now - lastESP > 0.25 then
        lastESP = now
        if settings.monsterESP then updateMonsterESP() end
        if settings.lootESP then updateLootESP() end
    end

    -- Fullbright
    if now - lastLight > 0.5 then
        lastLight = now
        Lighting.Ambient = Color3.fromRGB(90, 90, 100)
        Lighting.OutdoorAmbient = Color3.fromRGB(110, 110, 120)
        Lighting.ExposureCompensation = 0.15
        Lighting.Brightness = 1.8

        local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
        if atmo then
            atmo.Density = 0.08
            atmo.Haze = 0
        end

        for _, light in ipairs(CollectionService:GetTagged("CeilingLight")) do
            if light:IsA("BasePart") then
                local sl = light:FindFirstChildOfClass("SurfaceLight")
                if sl then
                    sl.Enabled = true
                    sl.Brightness = 1.4
                end
                light.Material = Enum.Material.Neon
            end
        end
    end
end)

-- Weapon
local weaponEvent
for _, obj in ipairs(game.ReplicatedStorage:GetDescendants()) do
    if obj:IsA("RemoteEvent") and obj.Name:lower():find("weapon") then
        weaponEvent = obj
        break
    end
end

local shooting = false
local lastShot = 0

UserInputService.InputBegan:Connect(function(input, gpe)
    if not gpe and input.UserInputType == Enum.UserInputType.MouseButton1 then
        shooting = true
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        shooting = false
    end
end)

connect(RunService.RenderStepped, function()
    if menuOpen then
        UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        UserInputService.MouseIconEnabled = true
        pcall(function()
            game:GetService("GuiService").SelectedObject = nil
        end)
    end

    -- Speed / Stamina
    local char = lp.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health > 0 then
        if settings.speed ~= 16 then
             hum.WalkSpeed = settings.speed
        end
        if settings.infiniteStamina then
            lp:SetAttribute("Stamina", 100)
        end
    end

    if not weaponEvent or not shooting then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then return end
    local item = tool:GetAttribute("Item")
    if item ~= "Pistol" and item ~= "Minigun" then return end

    if os.clock() - lastShot > 0.03 then
        lastShot = os.clock()
        local head = char:FindFirstChild("Head")
        if head then
            local dir = workspace.CurrentCamera.CFrame.LookVector * 200
            weaponEvent:FireServer("Shoot", item, dir)
        end
    end
end)

-- ===================== GUI =====================
local gui = Instance.new("ScreenGui", lp.PlayerGui)
gui.Name = "CheatMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999

local frame = Instance.new("Frame", gui)
frame.Size = UDim2.fromOffset(220, 260)
frame.Position = UDim2.new(0, 10, 0.4, 0)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
frame.Active = true
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel", frame)
title.Size = UDim2.new(1, 0, 0, 28)
title.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
title.Text = "MENU [RightShift]"
title.TextColor3 = Color3.new(1,1,1)
title.Font = Enum.Font.SourceSansBold
title.TextSize = 14
Instance.new("UICorner", title).CornerRadius = UDim.new(0, 8)

-- Drag
local dragging, dragStart, startPos
title.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = i.Position
        startPos = frame.Position
    end
end)
UserInputService.InputChanged:Connect(function(i)
    if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
        local d = i.Position - dragStart
        frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end)
UserInputService.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end)

local function makeToggle(text, y, key)
    local btn = Instance.new("TextButton", frame)
    btn.Size = UDim2.new(1, -16, 0, 28)
    btn.Position = UDim2.fromOffset(8, y)
    btn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
    btn.Text = text .. ": OFF"
    btn.TextColor3 = Color3.new(1,1,1)
    btn.Font = Enum.Font.SourceSans
    btn.TextSize = 13
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    btn.Activated:Connect(function()
        settings[key] = not settings[key]
        btn.Text = text .. ": " .. (settings[key] and "ON" or "OFF")
        btn.BackgroundColor3 = settings[key] and Color3.fromRGB(40, 120, 40) or Color3.fromRGB(50, 50, 50)
        if key == "monsterESP" or key == "lootESP" then
            updateMonsterESP()
            updateLootESP()
        end
    end)
end

makeToggle("Infinite Stamina", 38, "infiniteStamina")
makeToggle("Monster ESP", 72, "monsterESP")
makeToggle("Loot ESP", 106, "lootESP")

local speedLabel = Instance.new("TextLabel", frame)
speedLabel.Size = UDim2.new(1, -16, 0, 18)
speedLabel.Position = UDim2.fromOffset(8, 142)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = "Speed: 16"
speedLabel.TextColor3 = Color3.new(1,1,1)
speedLabel.Font = Enum.Font.SourceSans
speedLabel.TextSize = 13

local slider = Instance.new("TextButton", frame)
slider.Size = UDim2.new(1, -16, 0, 18)
slider.Position = UDim2.fromOffset(8, 162)
slider.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
slider.Text = ""
Instance.new("UICorner", slider).CornerRadius = UDim.new(0, 4)

local fill = Instance.new("Frame", slider)
fill.Size = UDim2.new(0, 0, 1, 0)
fill.BackgroundColor3 = Color3.fromRGB(80, 140, 255)
Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 4)

slider.InputBegan:Connect(function(input)
    if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
    local conn
    conn = UserInputService.InputChanged:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseMovement then
            local rel = math.clamp((inp.Position.X - slider.AbsolutePosition.X) / slider.AbsoluteSize.X, 0, 1)
            settings.speed = math.floor(16 + rel * 80)
            fill.Size = UDim2.new(rel, 0, 1, 0)
            speedLabel.Text = "Speed: " .. settings.speed
        end
    end)
    UserInputService.InputEnded:Once(function()
        if conn then conn:Disconnect() end
    end)
end)

local unloadBtn = Instance.new("TextButton", frame)
unloadBtn.Size = UDim2.new(1, -16, 0, 26)
unloadBtn.Position = UDim2.fromOffset(8, 192)
unloadBtn.BackgroundColor3 = Color3.fromRGB(150, 40, 40)
unloadBtn.Text = "UNLOAD"
unloadBtn.TextColor3 = Color3.new(1,1,1)
unloadBtn.Font = Enum.Font.SourceSansBold
Instance.new("UICorner", unloadBtn).CornerRadius = UDim.new(0, 6)

local function unload()
    for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
    clearTable(monsterActive)
    clearTable(lootActive)
    monsterESPFolder:Destroy()
    lootESPFolder:Destroy()
    gui:Destroy()
    getgenv().cheat.unload = nil
end

unloadBtn.Activated:Connect(unload)
getgenv().cheat.unload = unload

connect(UserInputService.InputBegan, function(input)
    if input.KeyCode == Enum.KeyCode.RightShift then
        menuOpen = not menuOpen
        frame.Visible = menuOpen
    end
end)