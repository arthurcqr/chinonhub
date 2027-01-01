-- language: Lua, file: the_wild_west.lua, target: Roblox executores
-- CHINON HUB TWW — UI de config, getter de estado, kill hook funcional

local Players = game:GetService("Players")
local UIS     = game:GetService("UserInputService")
local LP      = Players.LocalPlayer or Players:WaitForChild("LocalPlayer")
local PLACE_ID = game.PlaceId

local TwwUI = {}
local TWW_ALIVE = true
local connections = {}
local function Track(conn)
    table.insert(connections, conn)
    return conn
end

-- Config padrao (mescla com o que existir)
local Config = {
    ESP_Players = false, ESP_NPC = false, ESP_NPCAI = false, ESP_Animals = false,
    ESP_Legendary = false, ESP_Thunder = false, ESP_Horse = false, ESP_NormalAnimal = false,
    ESP_Ores = false, ESP_Loot = false, ESP_Money = false, ESP_Bounty = false, ESP_Props = false,
    ESP_Chams = false, ESP_Box = false, ESP_BoxFill = false, ESP_HeadCircle = false,
    ESP_HeadPoint = false, ESP_Bones = false, ESP_Tracers = false, ESP_HealthBar = false,
    ESP_Health = false, ESP_Distance = false,
    MaxPlayerDist = 1000, MaxNPCDist = 1000, MaxAnimalDist = 1500, MaxOreDist = 800, MaxLootDist = 800,
    AimbotEnabled = false, AimbotKey = "MouseButton2", AimbotHitPart = "Head",
    AimbotSmooth = 1, AimbotFOV = 200, AimbotMaxDist = 500, ShowFOV = false,
    AimbotVisibleOnly = false, AimbotIgnoreDead = true, AimbotExcludeFriends = true,
    AimbotRecoilControl = false, AimbotPlayers = true, AimbotNPC = false,
    AimbotHostileNPCOnly = false, AimbotAnimals = false,
    Fullbright = false, NoFog = false, NoRagdoll = false, InfiniteStamina = false,
    NoFallDamage = false, InfiniteAmmo = false, InstantReload = false, NoRecoil = false,
    NoSpread = false, NoFireRateDelay = false, SilentAim = false, AimAssist = false,
    AutoMine = false, AutoMineMode = "pathfind", AutoMineRadius = 500,
    RadarEnabled = false, RadarSize = 150, RadarRange = 300,
}

local function ApplyLighting(restore)
    local Lighting = game:GetService("Lighting")
    if restore then
        pcall(function()
            Lighting.Ambient = Color3.fromRGB(70, 70, 70)
            Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
            Lighting.FogEnd = 100000
        end)
        return
    end
    if Config.Fullbright then
        pcall(function()
            Lighting.Ambient = Color3.fromRGB(178, 178, 178)
            Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        end)
    end
    if Config.NoFog then
        pcall(function() Lighting.FogEnd = 1e6 end)
    end
end

local function BuildTwwUI()
    if TwwUI.gui and TwwUI.gui.Parent then TwwUI.gui:Destroy() end
    local playerGui = LP:WaitForChild("PlayerGui", 30)
    if not playerGui then return end

    local gui = Instance.new("ScreenGui")
    gui.Name = "ChinonTWW_UI"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 71
    gui.Parent = playerGui
    gui.Enabled = false
    TwwUI.gui = gui

    local Main = Instance.new("Frame")
    Main.Size = UDim2.new(0, 720, 0, 540)
    Main.Position = UDim2.new(0.5, -360, 0.5, -270)
    Main.BackgroundColor3 = Color3.fromRGB(10, 10, 13)
    Main.BorderSizePixel = 0; Main.Active = true; Main.ClipsDescendants = true; Main.Parent = gui
    Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)
    local stroke = Instance.new("UIStroke"); stroke.Color = Color3.fromRGB(40, 40, 48); stroke.Thickness = 1; stroke.Parent = Main

    local dragTarget, dragStart, dragOrigin = nil, nil, nil
    Track(UIS.InputChanged:Connect(function(i)
        if dragTarget and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - dragStart
            dragTarget.Position = UDim2.new(dragOrigin.X.Scale, dragOrigin.X.Offset + d.X, dragOrigin.Y.Scale, dragOrigin.Y.Offset + d.Y)
        end
    end))
    Track(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragTarget = nil end
    end))

    local TopBar = Instance.new("Frame")
    TopBar.Size = UDim2.new(1, 0, 0, 52); TopBar.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
    TopBar.BorderSizePixel = 0; TopBar.Active = true; TopBar.Parent = Main
    Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 12)
    TopBar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragTarget = Main; dragStart = i.Position; dragOrigin = Main.Position
        end
    end)

    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(0, 400, 0, 24); Title.Position = UDim2.new(0, 16, 0, 8)
    Title.BackgroundTransparency = 1; Title.Text = "THE WILD WEST · CONFIG"
    Title.TextColor3 = Color3.fromRGB(240, 240, 245); Title.Font = Enum.Font.GothamBlack; Title.TextSize = 16
    Title.TextXAlignment = Enum.TextXAlignment.Left; Title.Parent = TopBar

    local Sub = Instance.new("TextLabel")
    Sub.Size = UDim2.new(0, 400, 0, 14); Sub.Position = UDim2.new(0, 16, 0, 32)
    Sub.BackgroundTransparency = 1; Sub.Text = "CHINON HUB · v13.3"
    Sub.TextColor3 = Color3.fromRGB(230, 45, 55); Sub.Font = Enum.Font.GothamBold; Sub.TextSize = 9
    Sub.TextXAlignment = Enum.TextXAlignment.Left; Sub.Parent = TopBar

    local CloseBtn = Instance.new("TextButton")
    CloseBtn.Size = UDim2.new(0, 28, 0, 28); CloseBtn.Position = UDim2.new(1, -40, 0, 12)
    CloseBtn.BackgroundColor3 = Color3.fromRGB(190, 40, 45); CloseBtn.Text = "×"
    CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255); CloseBtn.Font = Enum.Font.GothamBlack; CloseBtn.TextSize = 16
    CloseBtn.AutoButtonColor = false; CloseBtn.Parent = TopBar
    Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

    local KillBtn = Instance.new("TextButton")
    KillBtn.Size = UDim2.new(0, 28, 0, 28); KillBtn.Position = UDim2.new(1, -72, 0, 12)
    KillBtn.BackgroundColor3 = Color3.fromRGB(60, 30, 32); KillBtn.Text = "K"
    KillBtn.TextColor3 = Color3.fromRGB(240, 240, 245); KillBtn.Font = Enum.Font.GothamBlack; KillBtn.TextSize = 14
    KillBtn.AutoButtonColor = false; KillBtn.Parent = TopBar
    Instance.new("UICorner", KillBtn).CornerRadius = UDim.new(0, 6)

    local Sidebar = Instance.new("Frame")
    Sidebar.Size = UDim2.new(0, 120, 1, -52); Sidebar.Position = UDim2.new(0, 0, 0, 52)
    Sidebar.BackgroundColor3 = Color3.fromRGB(14, 14, 17); Sidebar.BorderSizePixel = 0; Sidebar.Parent = Main

    local tabs = {
        { key = "ESP", label = "ESP" }, { key = "AIMBOT", label = "Aimbot" },
        { key = "MISC", label = "Misc" }, { key = "RADAR", label = "Radar" },
    }
    local tabButtons, pages = {}, {}

    local function SelectTab(key)
        for k, p in pairs(pages) do p.Visible = (k == key) end
        for k, b in pairs(tabButtons) do
            local act = (k == key)
            b.BackgroundColor3 = act and Color3.fromRGB(42, 16, 20) or Color3.fromRGB(20, 20, 24)
            b.TextColor3 = act and Color3.fromRGB(235, 55, 65) or Color3.fromRGB(200, 200, 210)
        end
    end

    for i, tab in ipairs(tabs) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -12, 0, 32); btn.Position = UDim2.new(0, 6, 0, 8 + (i - 1) * 38)
        btn.BackgroundColor3 = Color3.fromRGB(20, 20, 24); btn.Text = tab.label
        btn.TextColor3 = Color3.fromRGB(200, 200, 210); btn.Font = Enum.Font.GothamBold; btn.TextSize = 11
        btn.AutoButtonColor = false; btn.Parent = Sidebar
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        btn.MouseButton1Click:Connect(function() SelectTab(tab.key) end)
        tabButtons[tab.key] = btn

        local page = Instance.new("ScrollingFrame")
        page.Size = UDim2.new(1, -136, 1, -64); page.Position = UDim2.new(0, 124, 0, 56)
        page.BackgroundTransparency = 1; page.BorderSizePixel = 0; page.Visible = false
        page.ScrollBarThickness = 3; page.ScrollBarImageColor3 = Color3.fromRGB(230, 45, 55)
        page.CanvasSize = UDim2.new(0, 0, 0, 0); page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        page.Parent = Main
        pages[tab.key] = page
    end

    local function MakeCard(parent, title, y)
        local c = Instance.new("Frame")
        c.Size = UDim2.new(1, -16, 0, 40); c.Position = UDim2.new(0, 8, 0, y)
        c.BackgroundColor3 = Color3.fromRGB(19, 19, 24); c.BorderSizePixel = 0; c.Parent = parent
        c.AutomaticSize = Enum.AutomaticSize.Y
        Instance.new("UICorner", c).CornerRadius = UDim.new(0, 8)
        local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(40, 40, 48); s.Thickness = 1; s.Parent = c

        local t = Instance.new("TextLabel")
        t.Size = UDim2.new(1, -20, 0, 22); t.Position = UDim2.new(0, 12, 0, 6)
        t.BackgroundTransparency = 1; t.Text = string.upper(title)
        t.TextColor3 = Color3.fromRGB(160, 160, 174); t.Font = Enum.Font.GothamBold; t.TextSize = 10
        t.TextXAlignment = Enum.TextXAlignment.Left; t.Parent = c

        local list = Instance.new("Frame")
        list.Size = UDim2.new(1, 0, 0, 0); list.Position = UDim2.new(0, 0, 0, 30)
        list.BackgroundTransparency = 1; list.AutomaticSize = Enum.AutomaticSize.Y; list.Parent = c

        local layout = Instance.new("UIListLayout")
        layout.SortOrder = Enum.SortOrder.LayoutOrder; layout.Padding = UDim.new(0, 4); layout.Parent = list
        return c, list
    end

    local function AddRowSwitch(list, label, getter, setter)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -16, 0, 32); row.BackgroundTransparency = 1; row.Parent = list
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -70, 1, 0); lbl.Position = UDim2.new(0, 8, 0, 0)
        lbl.BackgroundTransparency = 1; lbl.Text = label
        lbl.TextColor3 = Color3.fromRGB(230, 230, 236); lbl.Font = Enum.Font.Gotham; lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row
        local track = Instance.new("Frame")
        track.Size = UDim2.new(0, 44, 0, 22); track.Position = UDim2.new(1, -52, 0.5, -11)
        track.BackgroundColor3 = Color3.fromRGB(38, 38, 46); track.BorderSizePixel = 0; track.Parent = row
        Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
        local knob = Instance.new("Frame")
        knob.Size = UDim2.new(0, 18, 0, 18); knob.Position = UDim2.new(0, 2, 0.5, -9)
        knob.BackgroundColor3 = Color3.fromRGB(220, 220, 228); knob.BorderSizePixel = 0; knob.Parent = track
        Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
        local function refresh()
            local v = getter() and true or false
            track.BackgroundColor3 = v and Color3.fromRGB(45, 180, 100) or Color3.fromRGB(38, 38, 46)
            knob.Position = v and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)
        end
        refresh()
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 1, 0); btn.BackgroundTransparency = 1; btn.Text = ""; btn.Parent = row
        btn.MouseButton1Click:Connect(function() setter(not getter()); refresh() end)
    end

    local function AddRowSlider(list, label, min, max, getter, setter, fmt)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -16, 0, 46); row.BackgroundTransparency = 1; row.Parent = list
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -80, 0, 18); lbl.Position = UDim2.new(0, 8, 0, 2)
        lbl.BackgroundTransparency = 1; lbl.Text = label
        lbl.TextColor3 = Color3.fromRGB(230, 230, 236); lbl.Font = Enum.Font.Gotham; lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row
        local valLbl = Instance.new("TextLabel")
        valLbl.Size = UDim2.new(0, 70, 0, 18); valLbl.Position = UDim2.new(1, -78, 0, 2)
        valLbl.BackgroundTransparency = 1
        valLbl.Text = fmt and fmt(getter()) or tostring(math.floor(getter()))
        valLbl.TextColor3 = Color3.fromRGB(230, 45, 55); valLbl.Font = Enum.Font.GothamBold; valLbl.TextSize = 12
        valLbl.TextXAlignment = Enum.TextXAlignment.Right; valLbl.Parent = row
        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(1, -16, 0, 6); bar.Position = UDim2.new(0, 8, 0, 26)
        bar.BackgroundColor3 = Color3.fromRGB(38, 38, 46); bar.BorderSizePixel = 0; bar.Parent = row
        Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(0, 0, 1, 0); fill.BackgroundColor3 = Color3.fromRGB(230, 45, 55)
        fill.BorderSizePixel = 0; fill.Parent = bar
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
        local function refresh()
            local v = math.clamp(getter(), min, max)
            local ratio = (v - min) / (max - min)
            fill.Size = UDim2.new(ratio, 0, 1, 0)
            valLbl.Text = fmt and fmt(v) or tostring(math.floor(v))
        end
        refresh()
        local click = Instance.new("TextButton")
        click.Size = UDim2.new(1, 0, 0, 20); click.Position = UDim2.new(0, 0, 0, 20)
        click.BackgroundTransparency = 1; click.Text = ""; click.Parent = row
        local dragging = false
        local function updateFromInput(pos)
            local absX = bar.AbsolutePosition.X
            local absW = bar.AbsoluteSize.X
            local ratio = math.clamp((pos.X - absX) / absW, 0, 1)
            setter(min + ratio * (max - min)); refresh()
        end
        click.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging = true; updateFromInput(i.Position)
            end
        end)
        Track(UIS.InputChanged:Connect(function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
                updateFromInput(i.Position)
            end
        end))
        Track(UIS.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
        end))
    end

    local function AddRowCycle(list, label, options, getter, setter)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -16, 0, 34); row.BackgroundTransparency = 1; row.Parent = list
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -140, 1, 0); lbl.Position = UDim2.new(0, 8, 0, 0)
        lbl.BackgroundTransparency = 1; lbl.Text = label
        lbl.TextColor3 = Color3.fromRGB(230, 230, 236); lbl.Font = Enum.Font.Gotham; lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 120, 0, 26); btn.Position = UDim2.new(1, -128, 0.5, -13)
        btn.BackgroundColor3 = Color3.fromRGB(30, 30, 38); btn.Text = ""
        btn.TextColor3 = Color3.fromRGB(230, 45, 55); btn.Font = Enum.Font.GothamBold; btn.TextSize = 11
        btn.AutoButtonColor = false; btn.Parent = row
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        local function refresh() btn.Text = tostring(getter()) end
        refresh()
        btn.MouseButton1Click:Connect(function()
            local cur = getter(); local idx = 1
            for i, o in ipairs(options) do if o == cur then idx = i; break end end
            setter(options[(idx % #options) + 1]); refresh()
        end)
    end

    local C = Config
    local espPage = pages["ESP"]
    local c1, l1 = MakeCard(espPage, "Entidades", 8)
    c1.LayoutOrder = 1
    AddRowSwitch(l1, "ESP Players", function() return C.ESP_Players end, function(v) C.ESP_Players = v end)
    AddRowSwitch(l1, "ESP NPC", function() return C.ESP_NPC end, function(v) C.ESP_NPC = v end)
    AddRowSwitch(l1, "ESP NPC IA (hostil)", function() return C.ESP_NPCAI end, function(v) C.ESP_NPCAI = v end)
    AddRowSwitch(l1, "ESP Animals", function() return C.ESP_Animals end, function(v) C.ESP_Animals = v end)
    AddRowSwitch(l1, "  Legendary", function() return C.ESP_Legendary end, function(v) C.ESP_Legendary = v end)
    AddRowSwitch(l1, "  Thunder", function() return C.ESP_Thunder end, function(v) C.ESP_Thunder = v end)
    AddRowSwitch(l1, "  Horse", function() return C.ESP_Horse end, function(v) C.ESP_Horse = v end)
    AddRowSwitch(l1, "  Normal Animal", function() return C.ESP_NormalAnimal end, function(v) C.ESP_NormalAnimal = v end)

    local c2, l2 = MakeCard(espPage, "Itens", 0); c2.LayoutOrder = 2
    AddRowSwitch(l2, "ESP Ores", function() return C.ESP_Ores end, function(v) C.ESP_Ores = v end)
    AddRowSwitch(l2, "ESP Loot", function() return C.ESP_Loot end, function(v) C.ESP_Loot = v end)
    AddRowSwitch(l2, "ESP Money", function() return C.ESP_Money end, function(v) C.ESP_Money = v end)
    AddRowSwitch(l2, "ESP Bounty", function() return C.ESP_Bounty end, function(v) C.ESP_Bounty = v end)
    AddRowSwitch(l2, "ESP Props", function() return C.ESP_Props end, function(v) C.ESP_Props = v end)

    local c3, l3 = MakeCard(espPage, "Visual", 0); c3.LayoutOrder = 3
    AddRowSwitch(l3, "Chams", function() return C.ESP_Chams end, function(v) C.ESP_Chams = v end)
    AddRowSwitch(l3, "Box", function() return C.ESP_Box end, function(v) C.ESP_Box = v end)
    AddRowSwitch(l3, "Box Fill", function() return C.ESP_BoxFill end, function(v) C.ESP_BoxFill = v end)
    AddRowSwitch(l3, "Head Circle", function() return C.ESP_HeadCircle end, function(v) C.ESP_HeadCircle = v end)
    AddRowSwitch(l3, "Head Point", function() return C.ESP_HeadPoint end, function(v) C.ESP_HeadPoint = v end)
    AddRowSwitch(l3, "Bones", function() return C.ESP_Bones end, function(v) C.ESP_Bones = v end)
    AddRowSwitch(l3, "Tracers", function() return C.ESP_Tracers end, function(v) C.ESP_Tracers = v end)
    AddRowSwitch(l3, "Health Bar", function() return C.ESP_HealthBar end, function(v) C.ESP_HealthBar = v end)
    AddRowSwitch(l3, "Health Text", function() return C.ESP_Health end, function(v) C.ESP_Health = v end)
    AddRowSwitch(l3, "Distance", function() return C.ESP_Distance end, function(v) C.ESP_Distance = v end)

    local c4, l4 = MakeCard(espPage, "Limites de Distancia", 0); c4.LayoutOrder = 4
    AddRowSlider(l4, "Max Player Dist", 100, 2000, function() return C.MaxPlayerDist end, function(v) C.MaxPlayerDist = v end)
    AddRowSlider(l4, "Max NPC Dist", 100, 2000, function() return C.MaxNPCDist end, function(v) C.MaxNPCDist = v end)
    AddRowSlider(l4, "Max Animal Dist", 100, 3000, function() return C.MaxAnimalDist end, function(v) C.MaxAnimalDist = v end)
    AddRowSlider(l4, "Max Ore Dist", 100, 2000, function() return C.MaxOreDist end, function(v) C.MaxOreDist = v end)
    AddRowSlider(l4, "Max Loot Dist", 100, 2000, function() return C.MaxLootDist end, function(v) C.MaxLootDist = v end)

    local aimPage = pages["AIMBOT"]
    local a1, al1 = MakeCard(aimPage, "Aimbot Geral", 8); a1.LayoutOrder = 1
    AddRowSwitch(al1, "Aimbot Enabled", function() return C.AimbotEnabled end, function(v) C.AimbotEnabled = v end)
    AddRowCycle(al1, "Aimbot Key", {"MouseButton2", "MouseButton1", "E", "Q", "Shift"}, function() return C.AimbotKey end, function(v) C.AimbotKey = v end)
    AddRowCycle(al1, "Hit Part", {"Head", "HumanoidRootPart", "UpperTorso", "Torso"}, function() return C.AimbotHitPart end, function(v) C.AimbotHitPart = v end)
    AddRowSlider(al1, "Smooth", 0, 10, function() return C.AimbotSmooth end, function(v) C.AimbotSmooth = v end)
    AddRowSlider(al1, "FOV", 50, 800, function() return C.AimbotFOV end, function(v) C.AimbotFOV = v end)
    AddRowSlider(al1, "Max Dist", 50, 1500, function() return C.AimbotMaxDist end, function(v) C.AimbotMaxDist = v end)
    AddRowSwitch(al1, "Show FOV Circle", function() return C.ShowFOV end, function(v) C.ShowFOV = v end)
    AddRowSwitch(al1, "Visible Only", function() return C.AimbotVisibleOnly end, function(v) C.AimbotVisibleOnly = v end)
    AddRowSwitch(al1, "Ignore Dead", function() return C.AimbotIgnoreDead end, function(v) C.AimbotIgnoreDead = v end)
    AddRowSwitch(al1, "Exclude Friends", function() return C.AimbotExcludeFriends end, function(v) C.AimbotExcludeFriends = v end)
    AddRowSwitch(al1, "Recoil Control", function() return C.AimbotRecoilControl end, function(v) C.AimbotRecoilControl = v end)

    local a2, al2 = MakeCard(aimPage, "Alvos", 0); a2.LayoutOrder = 2
    AddRowSwitch(al2, "Target Players", function() return C.AimbotPlayers end, function(v) C.AimbotPlayers = v end)
    AddRowSwitch(al2, "Target NPC", function() return C.AimbotNPC end, function(v) C.AimbotNPC = v end)
    AddRowSwitch(al2, "  Hostile Only", function() return C.AimbotHostileNPCOnly end, function(v) C.AimbotHostileNPCOnly = v end)
    AddRowSwitch(al2, "Target Animals", function() return C.AimbotAnimals end, function(v) C.AimbotAnimals = v end)

    local miscPage = pages["MISC"]
    local m1, ml1 = MakeCard(miscPage, "Ambiente", 8); m1.LayoutOrder = 1
    AddRowSwitch(ml1, "Fullbright", function() return C.Fullbright end, function(v) C.Fullbright = v; ApplyLighting(false) end)
    AddRowSwitch(ml1, "No Fog", function() return C.NoFog end, function(v) C.NoFog = v; ApplyLighting(false) end)
    AddRowSwitch(ml1, "No Ragdoll", function() return C.NoRagdoll end, function(v) C.NoRagdoll = v end)

    local m2, ml2 = MakeCard(miscPage, "Personagem", 0); m2.LayoutOrder = 2
    AddRowSwitch(ml2, "Infinite Stamina", function() return C.InfiniteStamina end, function(v) C.InfiniteStamina = v end)
    AddRowSwitch(ml2, "No Fall Damage", function() return C.NoFallDamage end, function(v) C.NoFallDamage = v end)

    local m3, ml3 = MakeCard(miscPage, "Armas", 0); m3.LayoutOrder = 3
    AddRowSwitch(ml3, "Infinite Ammo", function() return C.InfiniteAmmo end, function(v) C.InfiniteAmmo = v end)
    AddRowSwitch(ml3, "Instant Reload", function() return C.InstantReload end, function(v) C.InstantReload = v end)
    AddRowSwitch(ml3, "No Recoil", function() return C.NoRecoil end, function(v) C.NoRecoil = v end)
    AddRowSwitch(ml3, "No Spread", function() return C.NoSpread end, function(v) C.NoSpread = v end)
    AddRowSwitch(ml3, "No Fire Rate Delay", function() return C.NoFireRateDelay end, function(v) C.NoFireRateDelay = v end)
    AddRowSwitch(ml3, "Silent Aim", function() return C.SilentAim end, function(v) C.SilentAim = v end)
    AddRowSwitch(ml3, "Aim Assist", function() return C.AimAssist end, function(v) C.AimAssist = v end)

    local m4, ml4 = MakeCard(miscPage, "Auto Mine", 0); m4.LayoutOrder = 4
    AddRowSwitch(ml4, "Auto Mine", function() return C.AutoMine end, function(v) C.AutoMine = v end)
    AddRowCycle(ml4, "Modo", {"pathfind", "teleport", "walk"}, function() return C.AutoMineMode end, function(v) C.AutoMineMode = v end)
    AddRowSlider(ml4, "Radius", 100, 2000, function() return C.AutoMineRadius end, function(v) C.AutoMineRadius = v end)

    local radarPage = pages["RADAR"]
    local r1, rl1 = MakeCard(radarPage, "Radar", 8); r1.LayoutOrder = 1
    AddRowSwitch(rl1, "Radar Enabled", function() return C.RadarEnabled end, function(v) C.RadarEnabled = v end)
    AddRowSlider(rl1, "Radar Size", 100, 300, function() return C.RadarSize end, function(v) C.RadarSize = v end)
    AddRowSlider(rl1, "Radar Range", 100, 800, function() return C.RadarRange end, function(v) C.RadarRange = v end)

    SelectTab("ESP")

    CloseBtn.MouseButton1Click:Connect(function()
        gui.Enabled = false
        if ENV._ChinonHub_Open then pcall(ENV._ChinonHub_Open) end
    end)
    KillBtn.MouseButton1Click:Connect(function()
        if ENV._ChinonKill and ENV._ChinonKill[PLACE_ID] then pcall(ENV._ChinonKill[PLACE_ID]) end
    end)

    TwwUI.gui = gui
    TwwUI.main = Main
    TwwUI.tabs = tabButtons
    TwwUI.pages = pages
    TwwUI.selectTab = SelectTab
end

local ENV = (type(getgenv) == "function" and getgenv()) or _G

local function BuildOnce()
    if TwwUI.gui and TwwUI.gui.Parent then return end
    BuildTwwUI()
    if TwwUI.gui then TwwUI.gui.Enabled = true end
    if ENV._ChinonLoaderState then ENV._ChinonLoaderState.twwVisible = true end
end

local function HideUI()
    if TwwUI.gui then TwwUI.gui.Enabled = false end
    if ENV._ChinonLoaderState then ENV._ChinonLoaderState.twwVisible = false end
end

local function KillAll()
    TWW_ALIVE = false
    for _, c in pairs(Config) do
        if type(c) == "boolean" then
            -- nada: nao muta Config inteiro; desliga abaixo
        end
    end
    Config.ESP_Players = false; Config.ESP_NPC = false; Config.ESP_NPCAI = false
    Config.ESP_Animals = false; Config.ESP_Ores = false; Config.ESP_Loot = false
    Config.ESP_Money = false; Config.ESP_Bounty = false; Config.ESP_Props = false
    Config.ESP_Chams = false; Config.ESP_Box = false; Config.ESP_BoxFill = false
    Config.ESP_HeadCircle = false; Config.ESP_HeadPoint = false; Config.ESP_Bones = false
    Config.ESP_Tracers = false; Config.ESP_HealthBar = false; Config.ESP_Health = false
    Config.ESP_Distance = false; Config.AimbotEnabled = false; Config.SilentAim = false
    Config.AimAssist = false; Config.AutoMine = false; Config.RadarEnabled = false
    Config.Fullbright = false; Config.NoFog = false; Config.InfiniteStamina = false
    Config.NoFallDamage = false; Config.InfiniteAmmo = false; Config.InstantReload = false
    Config.NoRecoil = false; Config.NoSpread = false; Config.NoFireRateDelay = false
    Config.NoRagdoll = false
    ApplyLighting(true)
    for _, conn in ipairs(connections) do pcall(function() conn:Disconnect() end) end
    connections = {}
    if TwwUI.gui then pcall(function() TwwUI.gui:Destroy() end); TwwUI.gui = nil end
    ENV._ChinonTWW_ShowUI = nil
    ENV._ChinonTWW_HideUI = nil
    ENV._ChinonTWW_UI = nil
    ENV._ChinonTWW_SetVisible = nil
    ENV._ChinonKill[PLACE_ID] = nil
end

-- Exposicao para o hub
ENV._ChinonTWW_ShowUI = function(v)
    if v then
        BuildOnce()
        if TwwUI.gui then TwwUI.gui.Enabled = true end
    else
        HideUI()
    end
end

ENV._ChinonTWW_HideUI = function()
    HideUI()
end

ENV._ChinonTWW_SetVisible = function(v)
    if v then
        BuildOnce()
        if TwwUI.gui then TwwUI.gui.Enabled = true end
    else
        HideUI()
    end
end

ENV._ChinonTWW_UI = function()
    return TwwUI.gui
end

ENV._ChinonKill = ENV._ChinonKill or {}
ENV._ChinonKill[PLACE_ID] = KillAll

-- Constroi UI uma vez ao carregar, mas nao auto-mostra (hub decide)
BuildOnce()

print("[TWW] UI pronta. Config ativa.")
