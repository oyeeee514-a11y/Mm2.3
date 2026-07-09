local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local Settings = {
    Enabled = false,
    TargetPart = "Head",
    MaxDistance = 200,
    FOV = 300,
    Smoothness = 0.2,
    TeamCheck = true,
    OnlySheriff = true,
    ESP = false
}

local menuOpen = false
local menuColor = Color3.fromRGB(20, 20, 35)
local currentTarget = nil
local espObjects = {}

local function GetClosestPlayer()
    local closest = nil
    local shortestDist = Settings.FOV
    local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    
    for _, player in pairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if not player.Character then continue end
        
        if Settings.OnlySheriff then
            local character = player.Character
            local isSheriff = false
            for _, tool in pairs(character:GetChildren()) do
                if tool:IsA("Tool") and (tool.Name == "Gun" or tool.Name == "Pistol" or tool.Name == "SheriffGun" or tool.Name == "Gun") then
                    isSheriff = true
                    break
                end
            end
            if not isSheriff then continue end
        end
        
        if Settings.TeamCheck and player.Team == LocalPlayer.Team then
            continue
        end
        
        local targetPart = player.Character:FindFirstChild(Settings.TargetPart)
        if not targetPart then 
            targetPart = player.Character:FindFirstChild("Head") or player.Character:FindFirstChild("UpperTorso") or player.Character:FindFirstChild("HumanoidRootPart")
        end
        if not targetPart then continue end
        
        local screenPos, onScreen = Camera:WorldToScreenPoint(targetPart.Position)
        
        if onScreen then
            local dist = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude
            local distance = (Camera.CFrame.Position - targetPart.Position).Magnitude
            
            if dist < shortestDist and distance <= Settings.MaxDistance then
                closest = player
                shortestDist = dist
            end
        end
    end
    return closest
end

local function IsTouchingScreen()
    return UserInputService:GetCurrentInputType() == Enum.UserInputType.Touch
end

RunService.RenderStepped:Connect(function()
    if not Settings.Enabled then 
        currentTarget = nil
        return 
    end
    if not IsTouchingScreen() then return end
    
    local target = GetClosestPlayer()
    if not target or not target.Character then 
        currentTarget = nil
        return 
    end
    
    local targetPart = target.Character:FindFirstChild(Settings.TargetPart)
    if not targetPart then 
        targetPart = target.Character:FindFirstChild("Head") or target.Character:FindFirstChild("UpperTorso") or target.Character:FindFirstChild("HumanoidRootPart")
    end
    if not targetPart then 
        currentTarget = nil
        return 
    end
    
    currentTarget = target
    
    local targetPos = targetPart.Position
    local cameraPos = Camera.CFrame.Position
    
    local lookVector = (targetPos - cameraPos).Unit
    local newCFrame = CFrame.new(cameraPos, cameraPos + lookVector)
    
    if Settings.Smoothness < 1 then
        Camera.CFrame = Camera.CFrame:Lerp(newCFrame, 1 - Settings.Smoothness)
    else
        Camera.CFrame = newCFrame
    end
end)

local function GetPlayerRole(player)
    local character = player.Character
    if not character then return "Innocent" end
    
    local isMurderer = false
    local isSheriff = false
    
    for _, tool in pairs(character:GetChildren()) do
        if tool:IsA("Tool") then
            if tool.Name == "Knife" or tool.Name == "MurdererKnife" then
                isMurderer = true
            elseif tool.Name == "Gun" or tool.Name == "Pistol" or tool.Name == "SheriffGun" then
                isSheriff = true
            end
        end
    end
    
    if isMurderer then return "Murderer" end
    if isSheriff then return "Sheriff" end
    return "Innocent"
end

local function GetRoleColor(player)
    local role = GetPlayerRole(player)
    if role == "Murderer" then return Color3.fromRGB(255, 0, 0) end
    if role == "Sheriff" then return Color3.fromRGB(0, 150, 255) end
    return Color3.fromRGB(0, 255, 0)
end

local function CreateESP()
    for _, player in pairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if not player.Character then continue end
        
        local character = player.Character
        local head = character:FindFirstChild("Head")
        if not head then continue end
        
        if espObjects[player] then
            espObjects[player]:Destroy()
            espObjects[player] = nil
        end
        
        local billboard = Instance.new("BillboardGui")
        billboard.Size = UDim2.new(0, 200, 0, 50)
        billboard.Adornee = head
        billboard.AlwaysOnTop = true
        billboard.StudsOffset = Vector3.new(0, 2, 0)
        billboard.Parent = head
        
        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(1, 0, 1, 0)
        frame.BackgroundColor3 = GetRoleColor(player)
        frame.BackgroundTransparency = 0.5
        frame.BorderSizePixel = 0
        frame.Parent = billboard
        
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = frame
        
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, 0, 0.5, 0)
        label.Position = UDim2.new(0, 0, 0.25, 0)
        label.BackgroundTransparency = 1
        label.Text = player.Name
        label.TextColor3 = Color3.fromRGB(255, 255, 255)
        label.TextSize = 14
        label.Font = Enum.Font.GothamBold
        label.TextStrokeTransparency = 0.5
        label.Parent = frame
        
        espObjects[player] = billboard
    end
end

local function UpdateESP()
    for player, esp in pairs(espObjects) do
        if not player or not player.Character or not player.Character:FindFirstChild("Head") then
            esp:Destroy()
            espObjects[player] = nil
        else
            local frame = esp:FindFirstChildWhichIsA("Frame")
            if frame then
                frame.BackgroundColor3 = GetRoleColor(player)
            end
        end
    end
end

local function ClearESP()
    for _, esp in pairs(espObjects) do
        esp:Destroy()
    end
    espObjects = {}
end

Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        if Settings.ESP then
            task.wait(0.5)
            CreateESP()
        end
    end)
end)

Players.PlayerRemoving:Connect(function(player)
    if espObjects[player] then
        espObjects[player]:Destroy()
        espObjects[player] = nil
    end
end)

RunService.RenderStepped:Connect(function()
    if Settings.ESP then
        UpdateESP()
    end
end)

local function CreateMenu()
    local screenGui = Instance.new("ScreenGui")
    screenGui.Parent = LocalPlayer.PlayerGui
    screenGui.Name = "AimMenu"
    screenGui.ResetOnSpawn = false
    
    local mainFrame = Instance.new("Frame")
    mainFrame.Size = UDim2.new(0, 400, 0, 500)
    mainFrame.Position = UDim2.new(0.5, -200, 0.5, -250)
    mainFrame.BackgroundColor3 = menuColor
    mainFrame.BackgroundTransparency = 0.05
    mainFrame.BorderSizePixel = 0
    mainFrame.Active = true
    mainFrame.Draggable = true
    mainFrame.Visible = false
    mainFrame.Parent = screenGui
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 16)
    corner.Parent = mainFrame
    
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 200, 50)
    stroke.Thickness = 1.5
    stroke.Transparency = 0.5
    stroke.Parent = mainFrame
    
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 50)
    title.Position = UDim2.new(0, 0, 0, 0)
    title.BackgroundColor3 = Color3.fromRGB(255, 200, 50)
    title.BackgroundTransparency = 0.3
    title.BorderSizePixel = 0
    title.Text = "🔫 MM2 AIM ASSIST"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextSize = 24
    title.Font = Enum.Font.GothamBold
    title.Parent = mainFrame
    
    local titleCorner = Instance.new("UICorner")
    titleCorner.CornerRadius = UDim.new(0, 16)
    titleCorner.Parent = title
    
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 35, 0, 35)
    closeBtn.Position = UDim2.new(1, -42, 0, 7)
    closeBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
    closeBtn.BackgroundTransparency = 0.7
    closeBtn.BorderSizePixel = 0
    closeBtn.Text = "✕"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 18
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.Parent = mainFrame
    
    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(1, 0)
    closeCorner.Parent = closeBtn
    
    local container = Instance.new("ScrollingFrame")
    container.Size = UDim2.new(1, -20, 0, 420)
    container.Position = UDim2.new(0, 10, 0, 60)
    container.BackgroundTransparency = 1
    container.BorderSizePixel = 0
    container.CanvasSize = UDim2.new(0, 0, 0, 600)
    container.ScrollBarThickness = 4
    container.Parent = mainFrame
    
    local function createToggle(yPos, labelText, getValue, setValue)
        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(1, 0, 0, 45)
        frame.Position = UDim2.new(0, 0, 0, yPos)
        frame.BackgroundTransparency = 1
        frame.Parent = container
        
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(0, 200, 1, 0)
        label.Position = UDim2.new(0, 0, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = labelText
        label.TextColor3 = Color3.fromRGB(220, 220, 240)
        label.TextSize = 17
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Font = Enum.Font.Gotham
        label.Parent = frame
        
        local toggleBtn = Instance.new("TextButton")
        toggleBtn.Size = UDim2.new(0, 60, 0, 30)
        toggleBtn.Position = UDim2.new(1, -70, 0.5, -15)
        toggleBtn.BackgroundColor3 = getValue() and Color3.fromRGB(0, 220, 100) or Color3.fromRGB(70, 70, 90)
        toggleBtn.BorderSizePixel = 0
        toggleBtn.Text = ""
        toggleBtn.Parent = frame
        
        local toggleCorner = Instance.new("UICorner")
        toggleCorner.CornerRadius = UDim.new(1, 0)
        toggleCorner.Parent = toggleBtn
        
        local indicator = Instance.new("Frame")
        indicator.Size = UDim2.new(0, 24, 0, 24)
        indicator.Position = getValue() and UDim2.new(1, -28, 0.5, -12) or UDim2.new(0, 4, 0.5, -12)
        indicator.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        indicator.BackgroundTransparency = 0.3
        indicator.BorderSizePixel = 0
        indicator.Parent = toggleBtn
        
        local indCorner = Instance.new("UICorner")
        indCorner.CornerRadius = UDim.new(1, 0)
        indCorner.Parent = indicator
        
        toggleBtn.MouseButton1Click:Connect(function()
            setValue(not getValue())
            toggleBtn.BackgroundColor3 = getValue() and Color3.fromRGB(0, 220, 100) or Color3.fromRGB(70, 70, 90)
            local targetPos = getValue() and UDim2.new(1, -28, 0.5, -12) or UDim2.new(0, 4, 0.5, -12)
            TweenService:Create(indicator, TweenInfo.new(0.2), {Position = targetPos}):Play()
            if labelText == "ESP" then
                if getValue() then
                    CreateESP()
                else
                    ClearESP()
                end
            end
        end)
        
        return toggleBtn
    end
    
    local function createSlider(yPos, labelText, minVal, maxVal, getValue, setValue, format)
        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(1, 0, 0, 50)
        frame.Position = UDim2.new(0, 0, 0, yPos)
        frame.BackgroundTransparency = 1
        frame.Parent = container
        
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(0, 150, 1, 0)
        label.Position = UDim2.new(0, 0, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = labelText
        label.TextColor3 = Color3.fromRGB(220, 220, 240)
        label.TextSize = 16
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Font = Enum.Font.Gotham
        label.Parent = frame
        
        local valueLabel = Instance.new("TextLabel")
        valueLabel.Size = UDim2.new(0, 60, 1, 0)
        valueLabel.Position = UDim2.new(0, 155, 0, 0)
        valueLabel.BackgroundTransparency = 1
        valueLabel.Text = format and format(getValue()) or tostring(getValue())
        valueLabel.TextColor3 = Color3.fromRGB(255, 200, 50)
        valueLabel.TextSize = 16
        valueLabel.Font = Enum.Font.GothamBold
        valueLabel.Parent = frame
        
        local slider = Instance.new("Frame")
        slider.Size = UDim2.new(0, 120, 0, 5)
        slider.Position = UDim2.new(1, -130, 0.5, -2.5)
        slider.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
        slider.BorderSizePixel = 0
        slider.Parent = frame
        
        local sliderCorner = Instance.new("UICorner")
        sliderCorner.CornerRadius = UDim.new(1, 0)
        sliderCorner.Parent = slider
        
        local fill = Instance.new("Frame")
        fill.Size = UDim2.new((getValue() - minVal) / (maxVal - minVal), 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(255, 200, 50)
        fill.BorderSizePixel = 0
        fill.Parent = slider
        
        local fillCorner = Instance.new("UICorner")
        fillCorner.CornerRadius = UDim.new(1, 0)
        fillCorner.Parent = fill
        
        local dragBtn = Instance.new("TextButton")
        dragBtn.Size = UDim2.new(0, 18, 0, 18)
        dragBtn.Position = UDim2.new((getValue() - minVal) / (maxVal - minVal), -9, 0.5, -9)
        dragBtn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        dragBtn.BackgroundTransparency = 0.2
        dragBtn.BorderSizePixel = 0
        dragBtn.Text = ""
        dragBtn.Parent = slider
        
        local dragCorner = Instance.new("UICorner")
        dragCorner.CornerRadius = UDim.new(1, 0)
        dragCorner.Parent = dragBtn
        
        local dragging = false
        
        dragBtn.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
            end
        end)
        
        dragBtn.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)
        
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local mousePos = UserInputService:GetMouseLocation()
                local sliderPos = slider.AbsolutePosition
                local sliderSize = slider.AbsoluteSize.X
                
                local percent = math.clamp((mousePos.X - sliderPos.X) / sliderSize, 0, 1)
                local value = math.round(minVal + (maxVal - minVal) * percent)
                
                setValue(value)
                valueLabel.Text = format and format(value) or tostring(value)
                fill.Size = UDim2.new(percent, 0, 1, 0)
                dragBtn.Position = UDim2.new(percent, -9, 0.5, -9)
            end
        end)
        
        return dragBtn
    end
    
    local function createDropdown(yPos, labelText, options, getValue, setValue)
        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(1, 0, 0, 50)
        frame.Position = UDim2.new(0, 0, 0, yPos)
        frame.BackgroundTransparency = 1
        frame.Parent = container
        
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(0, 150, 1, 0)
        label.Position = UDim2.new(0, 0, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = labelText
        label.TextColor3 = Color3.fromRGB(220, 220, 240)
        label.TextSize = 16
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Font = Enum.Font.Gotham
        label.Parent = frame
        
        local dropdownBtn = Instance.new("TextButton")
        dropdownBtn.Size = UDim2.new(0, 120, 0, 30)
        dropdownBtn.Position = UDim2.new(1, -130, 0.5, -15)
        dropdownBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
        dropdownBtn.BorderSizePixel = 0
        dropdownBtn.Text = getValue()
        dropdownBtn.TextColor3 = Color3.fromRGB(255, 200, 50)
        dropdownBtn.TextSize = 16
        dropdownBtn.Font = Enum.Font.GothamBold
        dropdownBtn.Parent = frame
        
        local dropdownCorner = Instance.new("UICorner")
        dropdownCorner.CornerRadius = UDim.new(0, 8)
        dropdownCorner.Parent = dropdownBtn
        
        local isOpen = false
        local optionFrame = Instance.new("Frame")
        optionFrame.Size = UDim2.new(0, 120, 0, #options * 35)
        optionFrame.Position = UDim2.new(1, -130, 0, 30)
        optionFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
        optionFrame.BorderSizePixel = 0
        optionFrame.Visible = false
        optionFrame.Parent = frame
        
        local optionCorner = Instance.new("UICorner")
        optionCorner.CornerRadius = UDim.new(0, 8)
        optionCorner.Parent = optionFrame
        
        for i, option in pairs(options) do
            local btn = Instance.new("TextButton")
            btn.Size = UDim2.new(1, 0, 0, 35)
            btn.Position = UDim2.new(0, 0, 0, (i-1) * 35)
            btn.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
            btn.BackgroundTransparency = 0.3
            btn.BorderSizePixel = 0
            btn.Text = option
            btn.TextColor3 = Color3.fromRGB(255, 255, 255)
            btn.TextSize = 16
            btn.Font = Enum.Font.Gotham
            btn.Parent = optionFrame
            
            btn.MouseButton1Click:Connect(function()
                setValue(option)
                dropdownBtn.Text = option
                isOpen = false
                optionFrame.Visible = false
            end)
        end
        
        dropdownBtn.MouseButton1Click:Connect(function()
            isOpen = not isOpen
            optionFrame.Visible = isOpen
        end)
        
        return dropdownBtn
    end
    
    local aimToggle = createToggle(0, "Silent Aim", function() return Settings.Enabled end, function(v) Settings.Enabled = v end)
    local espToggle = createToggle(50, "ESP", function() return Settings.ESP end, function(v) Settings.ESP = v end)
    local sheriffToggle = createToggle(100, "Only Sheriff", function() return Settings.OnlySheriff end, function(v) Settings.OnlySheriff = v end)
    local teamToggle = createToggle(150, "Team Check", function() return Settings.TeamCheck end, function(v) Settings.TeamCheck = v end)
    local targetDropdown = createDropdown(205, "Target Part", {"Head", "UpperTorso", "HumanoidRootPart"}, function() return Settings.TargetPart end, function(v) Settings.TargetPart = v end)
    local fovSlider = createSlider(260, "FOV", 50, 500, function() return Settings.FOV end, function(v) Settings.FOV = v end)
    local smoothSlider = createSlider(315, "Smoothness", 0, 10, function() return Settings.Smoothness * 10 end, function(v) Settings.Smoothness = v / 10 end)
    local distSlider = createSlider(370, "Max Distance", 50, 500, function() return Settings.MaxDistance end, function(v) Settings.MaxDistance = v end)
    
    -- ===== НОВАЯ КНОПКА С ПЕРЕТАСКИВАНИЕМ =====
    local menuBtn = Instance.new("TextButton")
    menuBtn.Size = UDim2.new(0, 60, 0, 60)
    menuBtn.Position = UDim2.new(0, 10, 1, -70)
    menuBtn.BackgroundColor3 = Color3.fromRGB(255, 200, 50)
    menuBtn.BackgroundTransparency = 0.2
    menuBtn.BorderSizePixel = 0
    menuBtn.Text = "🔫"
    menuBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    menuBtn.TextSize = 30
    menuBtn.Font = Enum.Font.GothamBold
    menuBtn.Parent = screenGui
    
    local menuCorner = Instance.new("UICorner")
    menuCorner.CornerRadius = UDim.new(1, 0)
    menuCorner.Parent = menuBtn
    
    local isDragging = false
    local dragStart = nil
    local startPos = nil
    
    menuBtn.MouseButton1Click:Connect(function()
        if not isDragging then
            menuOpen = not menuOpen
            mainFrame.Visible = menuOpen
        end
    end)
    
    menuBtn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            isDragging = false
            dragStart = input.Position
            startPos = menuBtn.Position
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if menuBtn.Active and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            if dragStart then
                local delta = input.Position - dragStart
                if delta.Magnitude > 10 then
                    isDragging = true
                end
                
                if isDragging then
                    menuBtn.Position = UDim2.new(
                        startPos.X.Scale,
                        startPos.X.Offset + delta.X,
                        startPos.Y.Scale,
                        startPos.Y.Offset + delta.Y
                    )
                end
            end
        end
    end)
    
    menuBtn.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragStart = nil
        end
    end)
    
    closeBtn.MouseButton1Click:Connect(function()
        menuOpen = false
        mainFrame.Visible = false
    end)
    
    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.KeyCode == Enum.KeyCode.RightShift then
            menuOpen = not menuOpen
            mainFrame.Visible = menuOpen
        end
    end)
end

CreateMenu()
print("🔫 MM2 Aim Assist loaded! Нажмите 🔫 для меню.")
