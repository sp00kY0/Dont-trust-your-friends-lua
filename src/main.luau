-- ============================================================
--  CHEAT MENU: Stamina + Speed + Monster ESP (включая маскировку) + Loot ESP
-- ============================================================
getgenv().cheat = getgenv().cheat or {}
if getgenv().cheat.unload then
    getgenv().cheat.unload()
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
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
local monsterESPFolder = Instance.new("Folder")
monsterESPFolder.Name = "MonsterESP"
monsterESPFolder.Parent = lp:WaitForChild("PlayerGui")

local lootESPFolder = Instance.new("Folder")
lootESPFolder.Name = "LootESP"
lootESPFolder.Parent = lp:WaitForChild("PlayerGui")

local monsterActive = {}
local lootActive = {}

local lootNames = { Coin = true, Coins = true, CoinPile = true, GoldBar = true, GoldBars = true }

local function clearTable(tbl)
    for model, objs in pairs(tbl) do
        for _, obj in objs do
            if obj and obj.Parent then pcall(function() obj:Destroy() end) end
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
    highlight.FillTransparency = 0.45
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = folder

    local bill = Instance.new("BillboardGui")
    bill.Adornee = root
    bill.Size = UDim2.fromOffset(180, 50)
    bill.StudsOffset = Vector3.new(0, 7, 0)
    bill.AlwaysOnTop = true
    bill.Parent = root

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = color
    label.TextStrokeTransparency = 0
    label.Font = Enum.Font.SourceSansBold
    label.TextSize = 20
    label.Parent = bill

    activeTbl[model] = {highlight, bill}

    model.AncestryChanged:Connect(function()
        if not model.Parent and activeTbl[model] then
            for _, o in activeTbl[model] do if o then o:Destroy() end end
            activeTbl[model] = nil
        end
    end)
end

local function isDisguisedMonster(model)
    if not model or not model:IsA("Model") then return false end

    -- прямой монстр
    if model.Name == "Monster" then return true end

    -- замаскированный (есть SkinOf или Skinned)
    if model:GetAttribute("Skinned") == true or model:GetAttribute("SkinOf") then
        return true
    end

    -- дочерняя модель Skin
    if model.Name == "Skin" and model.Parent and model.Parent.Name == "Monster" then
        return true
    end

    return false
end

local function forceVisible(model)
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("BasePart") then
            d.LocalTransparencyModifier = 0
            if d.Transparency > 0.9 then
                d.Transparency = 0.3
            end
        end
    end
end

local function refreshESP()
    if settings.monsterESP then
        local monsterModel = workspace:FindFirstChild("Monster")
        
        if monsterModel then
            forceVisible(monsterModel)
            createESP(monsterModel, monsterESPFolder, Color3.fromRGB(255, 40, 40), "MONSTER", monsterActive)

            local skin = monsterModel:FindFirstChild("Skin")
            if skin and skin:IsA("Model") then
                forceVisible(skin)
                createESP(skin, monsterESPFolder, Color3.fromRGB(255, 40, 40), "MONSTER", monsterActive)
            end

            -- даже если игрока уже нет, пробуем найти любую модель с тем же SkinOf
            local skinOfId = monsterModel:GetAttribute("SkinOf")
            if skinOfId then
                for _, obj in workspace:GetDescendants() do
                    if obj:IsA("Model") and obj:GetAttribute("SkinOf") == skinOfId then
                        forceVisible(obj)
                        createESP(obj, monsterESPFolder, Color3.fromRGB(255, 40, 40), "MONSTER", monsterActive)
                    end
                end
            end
        end
    else
        clearTable(monsterActive)
    end

    -- loot ESP остаётся без изменений
    if settings.lootESP then
        for _, obj in workspace:GetDescendants() do
            if obj:IsA("Model") and lootNames[obj.Name] then
                createESP(obj, lootESPFolder, Color3.fromRGB(255, 200, 50), obj.Name:upper(), lootActive)
            end
        end
    else
        clearTable(lootActive)
    end
end

-- ===================== MAIN =====================
connect(RunService.RenderStepped, function()
    -- агрессивно форсим мышь, когда меню открыто
    if menuOpen then
        UserInputService.MouseBehavior = Enum.MouseBehavior.Default
        UserInputService.MouseIconEnabled = true
        -- дополнительный форс на случай если игра перезаписывает
        pcall(function()
            game:GetService("GuiService").SelectedObject = nil
        end)
    end

    local char = lp.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            if settings.speed ~= 16 then
                hum.WalkSpeed = settings.speed
            end
            if settings.infiniteStamina then
                pcall(function()
                    lp:SetAttribute("Stamina", 100)
                    lp:SetAttribute("Up_Stamina", 10)
                end)
            end
        end
    end

    refreshESP()
end)

-- ===================== GUI =====================
local gui = Instance.new("ScreenGui")
gui.Name = "CheatMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.IgnoreGuiInset = true
gui.Parent = lp:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(240, 280)
frame.Position = UDim2.new(0, 12, 0.5, -140)
frame.BackgroundColor3 = Color3.fromRGB(18, 18, 18)
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = gui

local corner = Instance.new("UICorner", frame)
corner.CornerRadius = UDim.new(0, 8)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 32)
title.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
title.Text = "MENU  [RightShift]"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.SourceSansBold
title.TextSize = 15
title.Active = true
title.Parent = frame

local titleCorner = Instance.new("UICorner", title)
titleCorner.CornerRadius = UDim.new(0, 8)

local dragging, dragStart, startPos
title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = frame.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end)

local function makeToggle(text, y, key)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 30)
    btn.Position = UDim2.fromOffset(10, y)
    btn.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
    btn.Text = text .. ": OFF"
    btn.TextColor3 = Color3.new(1, 1, 1)
    btn.Font = Enum.Font.SourceSans
    btn.TextSize = 14
    btn.Parent = frame
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    btn.Activated:Connect(function()
        settings[key] = not settings[key]
        btn.Text = text .. ": " .. (settings[key] and "ON" or "OFF")
        btn.BackgroundColor3 = settings[key] and Color3.fromRGB(40, 130, 40) or Color3.fromRGB(45, 45, 45)
        refreshESP()
    end)
end

makeToggle("Infinite Stamina", 42, "infiniteStamina")
makeToggle("Monster ESP", 78, "monsterESP")
makeToggle("Loot ESP", 114, "lootESP")

local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.new(1, -20, 0, 20)
speedLabel.Position = UDim2.fromOffset(10, 154)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = "Speed: 16"
speedLabel.TextColor3 = Color3.new(1, 1, 1)
speedLabel.Font = Enum.Font.SourceSans
speedLabel.TextSize = 14
speedLabel.Parent = frame

local slider = Instance.new("TextButton")
slider.Size = UDim2.new(1, -20, 0, 22)
slider.Position = UDim2.fromOffset(10, 178)
slider.BackgroundColor3 = Color3.fromRGB(55, 55, 55)
slider.Text = ""
slider.Parent = frame
Instance.new("UICorner", slider).CornerRadius = UDim.new(0, 6)

local fill = Instance.new("Frame")
fill.Size = UDim2.new(0, 0, 1, 0)
fill.BackgroundColor3 = Color3.fromRGB(70, 150, 255)
fill.BorderSizePixel = 0
fill.Parent = slider
Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 6)

slider.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        local conn
        conn = UserInputService.InputChanged:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseMovement then
                local rel = math.clamp((inp.Position.X - slider.AbsolutePosition.X) / slider.AbsoluteSize.X, 0, 1)
                settings.speed = math.floor(16 + rel * 84)
                fill.Size = UDim2.new(rel, 0, 1, 0)
                speedLabel.Text = "Speed: " .. settings.speed
            end
        end)
        UserInputService.InputEnded:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 and conn then
                conn:Disconnect()
            end
        end)
    end
end)

local unloadBtn = Instance.new("TextButton")
unloadBtn.Size = UDim2.new(1, -20, 0, 30)
unloadBtn.Position = UDim2.fromOffset(10, 220)
unloadBtn.BackgroundColor3 = Color3.fromRGB(160, 40, 40)
unloadBtn.Text = "UNLOAD"
unloadBtn.TextColor3 = Color3.new(1, 1, 1)
unloadBtn.Font = Enum.Font.SourceSansBold
unloadBtn.TextSize = 14
unloadBtn.Parent = frame
Instance.new("UICorner", unloadBtn).CornerRadius = UDim.new(0, 6)

local function setMenu(open)
    menuOpen = open
    frame.Visible = open
end

connect(UserInputService.InputBegan, function(input)
    if input.KeyCode == Enum.KeyCode.RightShift then
        setMenu(not menuOpen)
    end
end)

local function unload()
    for _, c in connections do pcall(function() c:Disconnect() end) end
    clearTable(monsterActive)
    clearTable(lootActive)
    monsterESPFolder:Destroy()
    lootESPFolder:Destroy()
    gui:Destroy()
    getgenv().cheat.unload = nil
end

getgenv().cheat.unload = unload
unloadBtn.Activated:Connect(unload)

setMenu(true)
print("[Cheat] Loaded. RightShift to toggle menu.")