-- Aimbot Mobile Compatible
-- UI simples que funciona no mobile

-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")

-- Variáveis
local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
local Drawing = Drawing or draw

-- Configurações
local Settings = {
    Enabled = true,
    FOV = 150,
    TeamCheck = true,
    VisibleCheck = true,
    FOVVisible = true,
    ESPEnabled = true,
    SmoothAim = false,
    Smoothness = 0.3,
    TargetTeam = "Enemy",
    
    -- Cores
    FOVColor = Color3.fromRGB(255, 50, 50),
    EnemyColor = Color3.fromRGB(255, 50, 50),
    AllyColor = Color3.fromRGB(50, 150, 255),
    TextColor = Color3.fromRGB(255, 255, 255),
    
    -- Mobile
    TouchRadius = 60,
    TouchOpacity = 0.5,
    
    -- Teclas
    ToggleKey = Enum.KeyCode.P,
    AimKey = Enum.KeyCode.ButtonR2
}

-- Estado
local closestTarget = nil
local ESPItems = {}
local Toggled = false
local circle = nil
local uiOpen = false

-- Detectar plataforma
local isMobile = UserInputService.TouchEnabled
local isDesktop = UserInputService.MouseEnabled

-- Criar FOV Circle
circle = Drawing.new("Circle")
circle.Visible = Settings.FOVVisible
circle.Radius = Settings.FOV
circle.Color = Settings.FOVColor
circle.Thickness = 2
circle.NumSides = 32
circle.Filled = false
circle.Transparency = 1

-- Funções do Aimbot
local function updateCircle()
    local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    circle.Position = screenCenter
    circle.Visible = Settings.FOVVisible
    circle.Radius = Settings.FOV
    circle.Color = Settings.FOVColor
end

local function isTeamMate(player)
    if not Settings.TeamCheck then return false end
    if not LocalPlayer.Team or not player.Team then
        return LocalPlayer.Neutral and player.Neutral
    end
    return LocalPlayer.Team == player.Team
end

local function getClosestTarget()
    if not Settings.Enabled then return nil end
    
    local closest = nil
    local shortestDistance = Settings.FOV
    local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    
    for _, player in pairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if not player.Character then continue end
        
        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then continue end
        
        -- Verificar time
        if Settings.TeamCheck then
            local isAlly = isTeamMate(player)
            if Settings.TargetTeam == "Enemy" and isAlly then continue end
            if Settings.TargetTeam == "Ally" and not isAlly then continue end
        end
        
        local head = player.Character:FindFirstChild("Head")
        if not head then continue end
        
        local screenPos, onScreen = Camera:WorldToViewportPoint(head.Position)
        if not onScreen then continue end
        
        local distance = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude
        
        if distance < shortestDistance then
            -- Verificar visibilidade
            if Settings.VisibleCheck then
                local params = RaycastParams.new()
                params.FilterType = Enum.RaycastFilterType.Blacklist
                params.FilterDescendantsInstances = {LocalPlayer.Character, Camera}
                
                local origin = Camera.CFrame.Position
                local direction = (head.Position - origin).Unit * 1000
                local result = Workspace:Raycast(origin, direction, params)
                
                if result and result.Instance:IsDescendantOf(player.Character) then
                    shortestDistance = distance
                    closest = head
                elseif not result then
                    shortestDistance = distance
                    closest = head
                end
            else
                shortestDistance = distance
                closest = head
            end
        end
    end
    
    return closest
end

-- Sistema ESP Simples
local function createESP(player)
    if ESPItems[player] then return end
    
    local esp = {
        Box = Drawing.new("Square"),
        Name = Drawing.new("Text"),
        Player = player
    }
    
    esp.Box.Visible = false
    esp.Box.Thickness = 2
    esp.Box.Filled = false
    
    esp.Name.Visible = false
    esp.Name.Size = 14
    esp.Name.Center = true
    esp.Name.Outline = true
    
    ESPItems[player] = esp
end

local function updateESP()
    if not Settings.ESPEnabled then return end
    
    for _, player in pairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        
        if not ESPItems[player] then
            createESP(player)
        end
        
        local esp = ESPItems[player]
        
        if not player.Character then
            esp.Box.Visible = false
            esp.Name.Visible = false
            continue
        end
        
        local head = player.Character:FindFirstChild("Head")
        local humanoid = player.Character:FindFirstChildOfClass("Humanoid")
        
        if not head or not humanoid or humanoid.Health <= 0 then
            esp.Box.Visible = false
            esp.Name.Visible = false
            continue
        end
        
        local screenPos, onScreen = Camera:WorldToViewportPoint(head.Position)
        if not onScreen then
            esp.Box.Visible = false
            esp.Name.Visible = false
            continue
        end
        
        -- Determinar cor
        local color = Settings.EnemyColor
        if isTeamMate(player) then
            color = Settings.AllyColor
        end
        
        -- Desenhar Box
        local distance = (head.Position - Camera.CFrame.Position).Magnitude
        local scale = 100 / distance
        local size = Vector2.new(scale * 4, scale * 5)
        
        esp.Box.Size = size
        esp.Box.Position = Vector2.new(screenPos.X - size.X/2, screenPos.Y - size.Y/2)
        esp.Box.Color = color
        esp.Box.Visible = true
        
        -- Desenhar Nome
        esp.Name.Position = Vector2.new(screenPos.X, screenPos.Y - 15)
        esp.Name.Text = player.Name
        esp.Name.Color = color
        esp.Name.Visible = true
    end
end

local function removeESP(player)
    local esp = ESPItems[player]
    if esp then
        esp.Box:Remove()
        esp.Name:Remove()
        ESPItems[player] = nil
    end
end

-- UI Móvel Simples
local screenGui = nil
local function createSimpleUI()
    if screenGui then screenGui:Destroy() end
    
    screenGui = Instance.new("ScreenGui")
    screenGui.Name = "SimpleAimbotUI"
    screenGui.DisplayOrder = 999
    screenGui.ResetOnSpawn = false
    screenGui.Enabled = false
    
    -- Botão para abrir/fechar menu
    local toggleButton = Instance.new("TextButton")
    toggleButton.Name = "ToggleButton"
    toggleButton.Size = UDim2.new(0, 50, 0, 50)
    toggleButton.Position = UDim2.new(1, -60, 0, 10)
    toggleButton.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
    toggleButton.BorderSizePixel = 0
    toggleButton.Text = "⚙️"
    toggleButton.TextSize = 24
    toggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    toggleButton.Font = Enum.Font.GothamBold
    
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = toggleButton
    
    -- Menu Principal
    local menuFrame = Instance.new("Frame")
    menuFrame.Name = "MenuFrame"
    menuFrame.Size = UDim2.new(0, 250, 0, 350)
    menuFrame.Position = UDim2.new(1, -260, 0, 70)
    menuFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    menuFrame.BorderSizePixel = 0
    menuFrame.Visible = false
    
    local menuCorner = Instance.new("UICorner")
    menuCorner.CornerRadius = UDim.new(0, 8)
    menuCorner.Parent = menuFrame
    
    -- Título
    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.Size = UDim2.new(1, 0, 0, 40)
    title.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
    title.BorderSizePixel = 0
    title.Text = "🎯 AIMBOT"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextSize = 20
    title.Font = Enum.Font.GothamBold
    
    local titleCorner = Instance.new("UICorner")
    titleCorner.CornerRadius = UDim.new(0, 8)
    titleCorner.Parent = title
    
    -- Área de conteúdo
    local contentFrame = Instance.new("ScrollingFrame")
    contentFrame.Name = "Content"
    contentFrame.Size = UDim2.new(1, -10, 1, -60)
    contentFrame.Position = UDim2.new(0, 5, 0, 45)
    contentFrame.BackgroundTransparency = 1
    contentFrame.BorderSizePixel = 0
    contentFrame.ScrollBarThickness = 3
    contentFrame.ScrollBarImageColor3 = Color3.fromRGB(60, 60, 70)
    
    local contentLayout = Instance.new("UIListLayout")
    contentLayout.Padding = UDim.new(0, 10)
    contentLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    contentLayout.Parent = contentFrame
    
    -- Botão de toggle geral
    local mainToggle = Instance.new("TextButton")
    mainToggle.Name = "MainToggle"
    mainToggle.Size = UDim2.new(1, -20, 0, 40)
    mainToggle.BackgroundColor3 = Settings.Enabled and Color3.fromRGB(60, 180, 80) or Color3.fromRGB(180, 60, 60)
    mainToggle.BorderSizePixel = 0
    mainToggle.Text = Settings.Enabled and "🟢 ENABLED" or "🔴 DISABLED"
    mainToggle.TextColor3 = Color3.fromRGB(255, 255, 255)
    mainToggle.TextSize = 16
    mainToggle.Font = Enum.Font.GothamBold
    
    local mainToggleCorner = Instance.new("UICorner")
    mainToggleCorner.CornerRadius = UDim.new(0, 6)
    mainToggleCorner.Parent = mainToggle
    
    -- Função para criar toggle
    local function createSettingToggle(text, setting, callback)
        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(1, -20, 0, 35)
        frame.BackgroundTransparency = 1
        
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(0.7, 0, 1, 0)
        label.BackgroundTransparency = 1
        label.Text = text
        label.TextColor3 = Color3.fromRGB(220, 220, 220)
        label.TextSize = 14
        label.Font = Enum.Font.Gotham
        label.TextXAlignment = Enum.TextXAlignment.Left
        
        local toggle = Instance.new("TextButton")
        toggle.Size = UDim2.new(0, 50, 0, 25)
        toggle.Position = UDim2.new(1, -55, 0.5, -12.5)
        toggle.BackgroundColor3 = Settings[setting] and Color3.fromRGB(60, 180, 80) or Color3.fromRGB(80, 80, 90)
        toggle.BorderSizePixel = 0
        toggle.Text = ""
        
        local toggleCorner = Instance.new("UICorner")
        toggleCorner.CornerRadius = UDim.new(0, 12)
        toggleCorner.Parent = toggle
        
        local indicator = Instance.new("Frame")
        indicator.Size = UDim2.new(0, 19, 0, 19)
        indicator.Position = Settings[setting] and UDim2.new(1, -22, 0.5, -9.5) or UDim2.new(0, 3, 0.5, -9.5)
        indicator.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        indicator.BorderSizePixel = 0
        
        local indicatorCorner = Instance.new("UICorner")
        indicatorCorner.CornerRadius = UDim.new(1, 0)
        indicatorCorner.Parent = indicator
        
        toggle.MouseButton1Click:Connect(function()
            Settings[setting] = not Settings[setting]
            toggle.BackgroundColor3 = Settings[setting] and Color3.fromRGB(60, 180, 80) or Color3.fromRGB(80, 80, 90)
            
            local tween = TweenService:Create(
                indicator,
                TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
                {Position = Settings[setting] and UDim2.new(1, -22, 0.5, -9.5) or UDim2.new(0, 3, 0.5, -9.5)}
            )
            tween:Play()
            
            if callback then callback(Settings[setting]) end
        end)
        
        indicator.Parent = toggle
        label.Parent = frame
        toggle.Parent = frame
        
        return frame
    end
    
    -- Função para criar slider
    local function createSettingSlider(text, setting, min, max, callback)
        local frame = Instance.new("Frame")
        frame.Size = UDim2.new(1, -20, 0, 50)
        frame.BackgroundTransparency = 1
        
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, 0, 0, 20)
        label.BackgroundTransparency = 1
        label.Text = text .. ": " .. Settings[setting]
        label.TextColor3 = Color3.fromRGB(220, 220, 220)
        label.TextSize = 14
        label.Font = Enum.Font.Gotham
        
        local slider = Instance.new("Frame")
        slider.Size = UDim2.new(1, 0, 0, 6)
        slider.Position = UDim2.new(0, 0, 1, -10)
        slider.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
        slider.BorderSizePixel = 0
        
        local sliderCorner = Instance.new("UICorner")
        sliderCorner.CornerRadius = UDim.new(1, 0)
        sliderCorner.Parent = slider
        
        local fill = Instance.new("Frame")
        fill.Size = UDim2.new((Settings[setting] - min) / (max - min), 0, 1, 0)
        fill.BackgroundColor3 = Color3.fromRGB(60, 150, 220)
        fill.BorderSizePixel = 0
        
        local fillCorner = Instance.new("UICorner")
        fillCorner.CornerRadius = UDim.new(1, 0)
        fillCorner.Parent = fill
        
        local dragging = false
        
        local function updateSlider(x)
            local relativeX = math.clamp((x - slider.AbsolutePosition.X) / slider.AbsoluteSize.X, 0, 1)
            local value = math.floor(min + (max - min) * relativeX)
            
            Settings[setting] = value
            label.Text = text .. ": " .. value
            fill.Size = UDim2.new(relativeX, 0, 1, 0)
            
            if callback then callback(value) end
        end
        
        slider.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                if isMobile then
                    updateSlider(input.Position.X)
                else
                    local mouse = UserInputService:GetMouseLocation()
                    updateSlider(mouse.X)
                end
            end
        end)
        
        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
                if isMobile then
                    updateSlider(input.Position.X)
                else
                    local mouse = UserInputService:GetMouseLocation()
                    updateSlider(mouse.X)
                end
            end
        end)
        
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)
        
        fill.Parent = slider
        label.Parent = frame
        slider.Parent = frame
        
        return frame
    end
    
    -- Adicionar configurações
    mainToggle.Parent = contentFrame
    
    mainToggle.MouseButton1Click:Connect(function()
        Settings.Enabled = not Settings.Enabled
        mainToggle.BackgroundColor3 = Settings.Enabled and Color3.fromRGB(60, 180, 80) or Color3.fromRGB(180, 60, 60)
        mainToggle.Text = Settings.Enabled and "🟢 ENABLED" or "🔴 DISABLED"
    end)
    
    -- Adicionar opções
    createSettingToggle("Team Check", "TeamCheck").Parent = contentFrame
    createSettingToggle("Visible Check", "VisibleCheck").Parent = contentFrame
    createSettingToggle("Show FOV", "FOVVisible", function(value)
        circle.Visible = value
    end).Parent = contentFrame
    createSettingToggle("ESP", "ESPEnabled").Parent = contentFrame
    createSettingToggle("Smooth Aim", "SmoothAim").Parent = contentFrame
    
    createSettingSlider("FOV Size", "FOV", 50, 300, function(value)
        circle.Radius = value
    end).Parent = contentFrame
    
    createSettingSlider("Smoothness", "Smoothness", 0, 100, function(value)
        Settings.Smoothness = value / 100
    end).Parent = contentFrame
    
    -- Dropdown para time
    local teamFrame = Instance.new("Frame")
    teamFrame.Size = UDim2.new(1, -20, 0, 40)
    teamFrame.BackgroundTransparency = 1
    
    local teamLabel = Instance.new("TextLabel")
    teamLabel.Size = UDim2.new(0.6, 0, 1, 0)
    teamLabel.BackgroundTransparency = 1
    teamLabel.Text = "Target Team:"
    teamLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
    teamLabel.TextSize = 14
    teamLabel.Font = Enum.Font.Gotham
    
    local teamDropdown = Instance.new("TextButton")
    teamDropdown.Size = UDim2.new(0.35, 0, 0, 30)
    teamDropdown.Position = UDim2.new(1, -40, 0.5, -15)
    teamDropdown.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
    teamDropdown.BorderSizePixel = 0
    teamDropdown.Text = Settings.TargetTeam
    teamDropdown.TextColor3 = Color3.fromRGB(255, 255, 255)
    teamDropdown.TextSize = 13
    teamDropdown.Font = Enum.Font.Gotham
    
    local dropdownCorner = Instance.new("UICorner")
    dropdownCorner.CornerRadius = UDim.new(0, 6)
    dropdownCorner.Parent = teamDropdown
    
    local teamOptions = {"Enemy", "Ally", "Both"}
    
    teamDropdown.MouseButton1Click:Connect(function()
        local currentIndex = 1
        for i, option in ipairs(teamOptions) do
            if option == Settings.TargetTeam then
                currentIndex = i
                break
            end
        end
        
        local nextIndex = (currentIndex % #teamOptions) + 1
        Settings.TargetTeam = teamOptions[nextIndex]
        teamDropdown.Text = Settings.TargetTeam
    end)
    
    teamLabel.Parent = teamFrame
    teamDropdown.Parent = teamFrame
    teamFrame.Parent = contentFrame
    
    -- Botão de fechar
    local closeButton = Instance.new("TextButton")
    closeButton.Size = UDim2.new(1, -20, 0, 35)
    closeButton.Position = UDim2.new(0, 10, 1, -45)
    closeButton.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
    closeButton.BorderSizePixel = 0
    closeButton.Text = "CLOSE"
    closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeButton.TextSize = 14
    closeButton.Font = Enum.Font.GothamBold
    
    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 6)
    closeCorner.Parent = closeButton
    
    -- Posicionar elementos
    title.Parent = menuFrame
    contentFrame.Parent = menuFrame
    closeButton.Parent = menuFrame
    menuFrame.Parent = screenGui
    toggleButton.Parent = screenGui
    
    -- Eventos
    toggleButton.MouseButton1Click:Connect(function()
        menuFrame.Visible = not menuFrame.Visible
    end)
    
    closeButton.MouseButton1Click:Connect(function()
        menuFrame.Visible = false
    end)
    
    return screenGui
end

-- Inicializar UI
local function initUI()
    if isMobile then
        screenGui = createSimpleUI()
        screenGui.Parent = CoreGui
        screenGui.Enabled = true
        
        -- Criar botão de aim para mobile
        local aimButton = Instance.new("TextButton")
        aimButton.Name = "MobileAimButton"
        aimButton.Size = UDim2.new(0, 100, 0, 100)
        aimButton.Position = UDim2.new(0, 20, 1, -120)
        aimButton.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
        aimButton.BackgroundTransparency = 0.7
        aimButton.BorderSizePixel = 0
        aimButton.Text = "🎯"
        aimButton.TextSize = 40
        aimButton.TextColor3 = Color3.fromRGB(255, 255, 255)
        aimButton.Font = Enum.Font.GothamBold
        
        local aimCorner = Instance.new("UICorner")
        aimCorner.CornerRadius = UDim.new(1, 0)
        aimCorner.Parent = aimButton
        
        aimButton.Parent = screenGui
        
        -- Controles de toque
        aimButton.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch then
                Toggled = true
                aimButton.BackgroundColor3 = Color3.fromRGB(50, 255, 50)
            end
        end)
        
        aimButton.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.Touch then
                Toggled = false
                aimButton.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
            end
        end)
    end
end

-- Input para desktop
if isDesktop then
    UserInputService.InputBegan:Connect(function(input)
        if input.KeyCode == Settings.ToggleKey then
            if not screenGui then
                initUI()
            else
                screenGui.Enabled = not screenGui.Enabled
            end
        end
        
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            Toggled = true
        end
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            Toggled = false
        end
    end)
end

-- Loop principal
RunService.RenderStepped:Connect(function()
    -- Atualizar FOV
    updateCircle()
    
    -- Encontrar alvo
    if Settings.Enabled and Toggled then
        closestTarget = getClosestTarget()
    else
        closestTarget = nil
    end
    
    -- Atualizar ESP
    updateESP()
    
    -- Limpar ESP de jogadores desconectados
    for player, esp in pairs(ESPItems) do
        if not Players:FindFirstChild(player.Name) then
            removeESP(player)
        end
    end
end)

-- Aimbot Hook (simplificado)
local originalNamecall
originalNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local method = getnamecallmethod()
    local args = {...}
    
    if not checkcaller() and self == Workspace and method == "Raycast" then
        if closestTarget and Settings.Enabled and Toggled then
            local origin = args[1]
            local direction = (closestTarget.Position - origin).Unit * 1000
            
            if Settings.SmoothAim and Settings.Smoothness > 0 then
                local currentDir = args[2]
                direction = currentDir:Lerp(direction, Settings.Smoothness)
            end
            
            args[2] = direction
            return originalNamecall(self, unpack(args))
        end
    end
    
    return originalNamecall(self, ...)
end)

-- Inicializar
task.wait(1)

-- Criar ESP para jogadores existentes
for _, player in pairs(Players:GetPlayers()) do
    if player ~= LocalPlayer then
        createESP(player)
    end
end

-- Conectar eventos
Players.PlayerAdded:Connect(function(player)
    createESP(player)
end)

Players.PlayerRemoving:Connect(function(player)
    removeESP(player)
end)

-- Inicializar UI
task.wait(1)
initUI()

print("✅ Aimbot Mobile carregado!")
print("📱 Modo: " .. (isMobile and "Mobile" or "Desktop"))
print("🎯 Pressione 'P' para abrir o menu")
if isMobile then
    print("📱 Use o botão 🎯 para mirar")
else
    print("🖱️ Segure Botão Direito para mirar")
end