-- language: Lua, file: scripts/the_wild_west.lua, target: The Wild West (PlaceId 2317712696)
-- CHINON TWW v4 — menu próprio (ScreenGui) com ESP, Aimbot, Radar, Friends, Config.
-- Baseado no prompt ChinonMenu: paths auditados do TWW, Drawing/Highlight, Thunderstruck Strike2, lendário MaxHealth>=600.

local PLACE_ID = 2317712696
if game.PlaceId ~= PLACE_ID then
    warn("[CHINON TWW] PlaceId mismatch: " .. tostring(game.PlaceId))
    return
end

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local Lighting   = game:GetService("Lighting")
local CS         = game:GetService("CollectionService")
local HttpSvc    = game:GetService("HttpService")
local LP         = Players.LocalPlayer
local Workspace  = game:GetService("Workspace")

local Entities     = Workspace:FindFirstChild("WORKSPACE_Entities")
local PlayersRoot  = Entities and Entities:FindFirstChild("Players")
local AnimalsRoot  = Entities and Entities:FindFirstChild("Animals")
local MiningRoot   = Workspace:FindFirstChild("WORKSPACE_Interactables")
    and Workspace.WORKSPACE_Interactables:FindFirstChild("Mining")
    and Workspace.WORKSPACE_Interactables.Mining:FindFirstChild("OreDeposits")

-- ============================================================
-- CONFIG
-- ============================================================
local Config = {
    ESP_Players       = true,
    ESP_Animals       = true,
    ESP_Ores          = true,
    ESP_Loot          = true,
    ESP_RegularAnimals = false,
    MaxPlayerDist     = 500,
    MaxAnimalDist     = 1500,
    MaxOreDist        = 900,
    MaxLootDist       = 400,
    LegendaryHPThresh = 600,
    ThunderParticle   = "Strike2",

    Fullbright        = true,
    NoFog             = true,

    RadarEnabled      = true,
    RadarSize         = 150,
    RadarRange        = 300,

    AimbotEnabled     = false,
    AimbotKey         = Enum.KeyCode.E,
    AimbotFOV         = 120,
    AimbotSmooth      = 0.25,
    AimbotVisibleOnly = true,
    AimbotIgnoreDead  = true,
    AimbotExcludeFriends = true,
    AimbotMaxDist     = 800,
    AimbotHitPart     = "Head",

    StreamMode        = false,
    RenderHz          = 30,

    Friends           = {}, -- [UserId] = true
}

-- ============================================================
-- DRAWING / HIGHLIGHT
-- ============================================================
local drawings = {}
local highlights = {}

local function NewDrawing(class, props)
    local d = Drawing.new(class)
    for k, v in pairs(props or {}) do d[k] = v end
    return d
end

local function EnsureHighlight(model, color)
    local hl = highlights[model]
    if not hl then
        hl = Instance.new("Highlight")
        hl.Name = "ChinonTWW"
        hl.FillColor = color
        hl.OutlineColor = color
        hl.FillTransparency = 0.55
        hl.OutlineTransparency = 0
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Adornee = model
        hl.Parent = model
        highlights[model] = hl
    else
        hl.FillColor = color
        hl.OutlineColor = color
    end
    return hl
end

local function RemoveHighlight(model)
    local hl = highlights[model]
    if hl then
        pcall(function() hl:Destroy() end)
        highlights[model] = nil
    end
end

local function ScreenPos(worldPos)
    local cam = Workspace.CurrentCamera
    if not cam then return Vector2.new(0,0), false, 0 end
    local v, onScreen = cam:WorldToViewportPoint(worldPos)
    return Vector2.new(v.X, v.Y), onScreen, v.Z
end

local function GetPosition(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then return obj.Position end
    if obj:IsA("Model") then
        if obj.PrimaryPart then return obj.PrimaryPart.Position end
        local hrp = obj:FindFirstChild("HumanoidRootPart")
        if hrp and hrp:IsA("BasePart") then return hrp.Position end
        for _, d in ipairs(obj:GetDescendants()) do
            if d:IsA("BasePart") then return d.Position end
        end
    end
    return nil
end

local function MyPos()
    return GetPosition(LP.Character) or Vector3.new(0,0,0)
end

local function IsFriend(plr)
    return Config.Friends[plr.UserId] == true
end

-- ============================================================
-- FULLBRIGHT / NO FOG
-- ============================================================
if Config.Fullbright then
    Lighting.Ambient = Color3.fromRGB(255,255,255)
    Lighting.OutdoorAmbient = Color3.fromRGB(255,255,255)
    Lighting.Brightness = 2
end
if Config.NoFog then
    Lighting.FogEnd = 100000
    Lighting.FogStart = 100000
end

-- ============================================================
-- VISIBLE CHECK (workspace:Raycast)
-- ============================================================
local function IsVisible(targetPos, checkPart)
    local cam = Workspace.CurrentCamera
    if not cam then return false end
    local origin = cam.CFrame.Position
    local dir = (targetPos - origin)
    local ray = Ray.new(origin, dir)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { LP.Character, checkPart }
    local hit = Workspace:Raycast(origin, dir, params)
    return hit == nil or hit.Instance:IsDescendantOf(checkPart)
end

-- ============================================================
-- AIMBOT
-- ============================================================
local aimTarget = nil
local aimConn

local function FindAimTarget()
    local cam = Workspace.CurrentCamera
    if not cam then return nil end
    local my = MyPos()
    local center = cam.ViewportSize / 2
    local best, bestDist = nil, Config.AimbotFOV

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if hum and (hum.Health > 0 or not Config.AimbotIgnoreDead) then
                if not (Config.AimbotExcludeFriends and IsFriend(plr)) then
                    local root = plr.Character:FindFirstChild("HumanoidRootPart")
                        or plr.Character:FindFirstChild("Head")
                    if root and root:IsA("BasePart") then
                        local dist3 = (root.Position - my).Magnitude
                        if dist3 <= Config.AimbotMaxDist then
                            local sp, onScreen = ScreenPos(root.Position)
                            if onScreen then
                                local d2 = (sp - center).Magnitude
                                if d2 < bestDist then
                                    if not Config.AimbotVisibleOnly or IsVisible(root.Position, plr.Character) then
                                        best = plr
                                        bestDist = d2
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

local function ApplyAimbot(dt)
    if not Config.AimbotEnabled or Config.StreamMode then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end

    if UIS:IsKeyDown(Config.AimbotKey) then
        local target = FindAimTarget()
        if target and target.Character then
            local hitPart = target.Character:FindFirstChild(Config.AimbotHitPart)
                or target.Character:FindFirstChild("HumanoidRootPart")
            if hitPart and hitPart:IsA("BasePart") then
                local targetPos = hitPart.Position
                local smooth = math.clamp(Config.AimbotSmooth, 0.01, 1)
                local current = cam.CFrame
                local newCF = CFrame.new(current.Position, targetPos)
                cam.CFrame = current:Lerp(newCF, smooth)
            end
        end
    end
end

-- ============================================================
-- ESP RENDER
-- ============================================================
local seenThisFrame = {}
local lastRender = 0

local function RenderESP()
    local now = os.clock()
    if now - lastRender < 1 / Config.RenderHz then return end
    lastRender = now

    if Config.StreamMode then
        for obj, d in pairs(drawings) do pcall(function() d.Visible = false end) end
        for obj, _ in pairs(highlights) do RemoveHighlight(obj) end
        return
    end

    seenThisFrame = {}
    local my = MyPos()
    local cam = Workspace.CurrentCamera
    if not cam then return end

    if Config.ESP_Ores and MiningRoot then
        for _, ore in ipairs(MiningRoot:GetChildren()) do
            local pos = GetPosition(ore)
            if pos then
                local dist = (pos - my).Magnitude
                if dist <= Config.MaxOreDist then
                    local remaining = ore:GetAttribute("OreRemaining")
                    if remaining == nil or remaining > 0 then
                        EnsureHighlight(ore, Color3.fromRGB(255,215,0))
                        seenThisFrame[ore] = true
                        local sp, onScreen = ScreenPos(pos + Vector3.new(0,2,0))
                        if onScreen then
                            local d = drawings[ore]
                            if not d then
                                d = NewDrawing("Text", { Size = 13, Center = true, Outline = true, Color = Color3.fromRGB(255,215,0), Visible = true })
                                drawings[ore] = d
                            end
                            d.Text = ore.Name .. " [" .. math.floor(dist) .. "m]"
                            d.Position = sp
                            d.Visible = true
                        end
                    end
                end
            end
        end
    end

    if Config.ESP_Animals and AnimalsRoot then
        for _, animal in ipairs(AnimalsRoot:GetChildren()) do
            local hum = animal:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local isLegendary = (hum.MaxHealth or 0) >= Config.LegendaryHPThresh
                local isThunder = false
                for _, desc in ipairs(animal:GetDescendants()) do
                    if desc.Name == Config.ThunderParticle then isThunder = true; break end
                end
                if isLegendary or isThunder or Config.ESP_RegularAnimals then
                    local pos = GetPosition(animal)
                    if pos then
                        local dist = (pos - my).Magnitude
                        if dist <= Config.MaxAnimalDist then
                            local color = isThunder and Color3.fromRGB(0,255,208)
                                or (isLegendary and Color3.fromRGB(255,90,31) or Color3.fromRGB(200,200,200))
                            local label = (isThunder and "⚡ " or (isLegendary and "★ " or "")) .. animal.Name
                            EnsureHighlight(animal, color)
                            seenThisFrame[animal] = true
                            local sp, onScreen = ScreenPos(pos + Vector3.new(0,3,0))
                            if onScreen then
                                local d = drawings[animal]
                                if not d then
                                    d = NewDrawing("Text", { Size = 14, Center = true, Outline = true, Color = color, Visible = true })
                                    drawings[animal] = d
                                end
                                d.Text = label .. " [" .. math.floor(dist) .. "m]"
                                d.Color = color
                                d.Position = sp
                                d.Visible = true
                            end
                        end
                    end
                end
            end
        end
    end

    if Config.ESP_Players then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and plr.Character then
                local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                local pos = GetPosition(plr.Character)
                if hum and hum.Health > 0 and pos then
                    local dist = (pos - my).Magnitude
                    if dist <= Config.MaxPlayerDist then
                        local color = IsFriend(plr) and Color3.fromRGB(0,255,0) or Color3.fromRGB(255,255,255)
                        EnsureHighlight(plr.Character, color)
                        seenThisFrame[plr.Character] = true
                        local sp, onScreen = ScreenPos(pos + Vector3.new(0,3,0))
                        if onScreen then
                            local d = drawings[plr.Character]
                            if not d then
                                d = NewDrawing("Text", { Size = 14, Center = true, Outline = true, Color = color, Visible = true })
                                drawings[plr.Character] = d
                            end
                            d.Text = plr.Name .. " [" .. math.floor(dist) .. "m]"
                            d.Color = color
                            d.Position = sp
                            d.Visible = true
                        end
                    end
                end
            end
        end
    end

    for obj, d in pairs(drawings) do
        if not seenThisFrame[obj] then pcall(function() d.Visible = false end) end
    end
    for obj, _ in pairs(highlights) do
        if not seenThisFrame[obj] then RemoveHighlight(obj) end
    end
end

-- ============================================================
-- RADAR
-- ============================================================
local radarBg, radarBorder, radarDots = nil, nil, {}

local function EnsureRadar()
    if not Config.RadarEnabled or radarBg then return end
    radarBg = NewDrawing("Square", {
        Size = Vector2.new(Config.RadarSize, Config.RadarSize),
        Color = Color3.fromRGB(20,20,24), Thickness = 0, Filled = true,
        Transparency = 0.35, Visible = true,
    })
    radarBorder = NewDrawing("Square", {
        Size = Vector2.new(Config.RadarSize, Config.RadarSize),
        Color = Color3.fromRGB(255,90,31), Thickness = 1, Filled = false, Visible = true,
    })
end

local function UpdateRadar()
    if not Config.RadarEnabled or Config.StreamMode then return end
    EnsureRadar()
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local baseX = vp.X - Config.RadarSize - 20
    local baseY = 20
    radarBg.Position = Vector2.new(baseX, baseY)
    radarBorder.Position = Vector2.new(baseX, baseY)

    local my = MyPos()
    local seen = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and plr.Character then
            local pos = GetPosition(plr.Character)
            if pos then
                local rel = pos - my
                local dist = rel.Magnitude
                if dist <= Config.RadarRange then
                    local ang = math.atan2(rel.X, rel.Z)
                    local r = (dist / Config.RadarRange) * (Config.RadarSize / 2 - 4)
                    local cx = baseX + Config.RadarSize/2 + math.sin(ang) * r
                    local cy = baseY + Config.RadarSize/2 + math.cos(ang) * r
                    local dot = radarDots[plr]
                    if not dot then
                        dot = NewDrawing("Circle", { Radius = 3, Color = Color3.fromRGB(255,255,255), Filled = true, Visible = true })
                        radarDots[plr] = dot
                    end
                    dot.Position = Vector2.new(cx, cy)
                    dot.Color = IsFriend(plr) and Color3.fromRGB(0,255,0) or Color3.fromRGB(255,255,255)
                    dot.Visible = true
                    seen[plr] = true
                end
            end
        end
    end
    for plr, dot in pairs(radarDots) do
        if not seen[plr] then dot.Visible = false end
    end
end

-- ============================================================
-- MENU PRÓPRIO DO TWW (ScreenGui)
-- ============================================================
local playerGui = LP:WaitForChild("PlayerGui")
local Gui = Instance.new("ScreenGui")
Gui.Name = "ChinonTWWMenu"
Gui.ResetOnSpawn = false
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.Parent = playerGui

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 620, 0, 420)
Main.Position = UDim2.new(0.5, -310, 0.5, -210)
Main.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = Gui

local Corner = Instance.new("UICorner"); Corner.CornerRadius = UDim.new(0, 12); Corner.Parent = Main
local Stroke = Instance.new("UIStroke"); Stroke.Color = Color3.fromRGB(60, 30, 20); Stroke.Thickness = 1; Stroke.Parent = Main

-- topbar
local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 50)
TopBar.BackgroundColor3 = Color3.fromRGB(22, 16, 14)
TopBar.BorderSizePixel = 0
TopBar.Parent = Main
local TopCorner = Instance.new("UICorner"); TopCorner.CornerRadius = UDim.new(0, 12); TopCorner.Parent = TopBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -120, 1, 0)
Title.Position = UDim2.new(0, 16, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "CHINON TWW"
Title.TextColor3 = Color3.fromRGB(255, 120, 40)
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 20
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TopBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 30, 0, 30)
CloseBtn.Position = UDim2.new(1, -44, 0, 10)
CloseBtn.BackgroundColor3 = Color3.fromRGB(200, 60, 40)
CloseBtn.Text = "×"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBlack
CloseBtn.TextSize = 18
CloseBtn.Parent = TopBar

-- sidebar
local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 150, 1, -50)
Sidebar.Position = UDim2.new(0, 0, 0, 50)
Sidebar.BackgroundColor3 = Color3.fromRGB(18, 14, 14)
Sidebar.BorderSizePixel = 0
Sidebar.Parent = Main

local Tabs = {
    { key = "ESP", label = "ESP" },
    { key = "AIMBOT", label = "Aimbot" },
    { key = "RADAR", label = "Radar" },
    { key = "FRIENDS", label = "Friends" },
    { key = "CONFIG", label = "Config" },
}
local TabButtons = {}
local Pages = {}
local currentTab = "ESP"

local function SelectTab(key)
    currentTab = key
    for k, page in pairs(Pages) do
        page.Visible = (k == key)
    end
    for k, btn in pairs(TabButtons) do
        if k == key then
            btn.BackgroundColor3 = Color3.fromRGB(44, 24, 16)
            btn.TextColor3 = Color3.fromRGB(255, 120, 40)
        else
            btn.BackgroundColor3 = Color3.fromRGB(24, 18, 16)
            btn.TextColor3 = Color3.fromRGB(230, 225, 220)
        end
    end
end

for i, tab in ipairs(Tabs) do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 36)
    btn.Position = UDim2.new(0, 8, 0, 8 + (i-1)*40)
    btn.BackgroundColor3 = Color3.fromRGB(24, 18, 16)
    btn.Text = tab.label
    btn.TextColor3 = Color3.fromRGB(230, 225, 220)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.AutoButtonColor = false
    btn.Parent = Sidebar
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 6); c.Parent = btn
    btn.MouseButton1Click:Connect(function() SelectTab(tab.key) end)
    TabButtons[tab.key] = btn

    local page = Instance.new("Frame")
    page.Size = UDim2.new(1, -150, 1, -50)
    page.Position = UDim2.new(0, 150, 0, 50)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.Parent = Main
    Pages[tab.key] = page
end

-- helpers
local function AddToggle(parent, text, y, value, onChange)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -60, 0, 24)
    lbl.Position = UDim2.new(0, 16, 0, y)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(230, 225, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 13
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = parent

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 40, 0, 20)
    btn.Position = UDim2.new(1, -56, 0, y + 2)
    btn.BackgroundColor3 = value and Color3.fromRGB(255, 120, 40) or Color3.fromRGB(60, 50, 45)
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.Parent = parent
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = btn
    local on = value
    btn.MouseButton1Click:Connect(function()
        on = not on
        btn.BackgroundColor3 = on and Color3.fromRGB(255, 120, 40) or Color3.fromRGB(60, 50, 45)
        if onChange then onChange(on) end
    end)
end

local function AddSlider(parent, text, y, min, max, value, onChange)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -16, 0, 18)
    lbl.Position = UDim2.new(0, 16, 0, y)
    lbl.BackgroundTransparency = 1
    lbl.Text = text .. ": " .. tostring(value)
    lbl.TextColor3 = Color3.fromRGB(230, 225, 220)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = parent

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -32, 0, 6)
    bar.Position = UDim2.new(0, 16, 0, y + 22)
    bar.BackgroundColor3 = Color3.fromRGB(50, 40, 36)
    bar.BorderSizePixel = 0
    bar.Parent = parent
    local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(1, 0); bc.Parent = bar

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((value-min)/(max-min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(255, 120, 40)
    fill.BorderSizePixel = 0
    fill.Parent = bar
    local fc = Instance.new("UICorner"); fc.CornerRadius = UDim.new(1, 0); fc.Parent = fill

    local dragging = false
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
    UIS.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local rel = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            local val = min + (max - min) * rel
            fill.Size = UDim2.new(rel, 0, 1, 0)
            lbl.Text = text .. ": " .. string.format("%.1f", val)
            if onChange then onChange(val) end
        end
    end)
end

-- preenche páginas
local espPage = Pages["ESP"]
AddToggle(espPage, "ESP Players", 16, Config.ESP_Players, function(v) Config.ESP_Players = v end)
AddToggle(espPage, "ESP Animals (Lendários)", 48, Config.ESP_Animals, function(v) Config.ESP_Animals = v end)
AddToggle(espPage, "ESP Todos Animais", 80, Config.ESP_RegularAnimals, function(v) Config.ESP_RegularAnimals = v end)
AddToggle(espPage, "ESP Ores", 112, Config.ESP_Ores, function(v) Config.ESP_Ores = v end)
AddToggle(espPage, "ESP Loot", 144, Config.ESP_Loot, function(v) Config.ESP_Loot = v end)
AddToggle(espPage, "Fullbright", 176, Config.Fullbright, function(v)
    Config.Fullbright = v
    Lighting.Ambient = v and Color3.fromRGB(255,255,255) or Color3.fromRGB(70,70,70)
end)
AddToggle(espPage, "No Fog", 208, Config.NoFog, function(v)
    Config.NoFog = v
    Lighting.FogEnd = v and 100000 or 1000
end)
AddSlider(espPage, "Max Player Dist", 248, 100, 1000, Config.MaxPlayerDist, function(v) Config.MaxPlayerDist = v end)
AddSlider(espPage, "Max Animal Dist", 294, 300, 2000, Config.MaxAnimalDist, function(v) Config.MaxAnimalDist = v end)
AddSlider(espPage, "Max Ore Dist", 340, 100, 1500, Config.MaxOreDist, function(v) Config.MaxOreDist = v end)

local aimPage = Pages["AIMBOT"]
AddToggle(aimPage, "Aimbot Enabled", 16, Config.AimbotEnabled, function(v) Config.AimbotEnabled = v end)
AddToggle(aimPage, "Visible Only", 48, Config.AimbotVisibleOnly, function(v) Config.AimbotVisibleOnly = v end)
AddToggle(aimPage, "Ignore Dead", 80, Config.AimbotIgnoreDead, function(v) Config.AimbotIgnoreDead = v end)
AddToggle(aimPage, "Exclude Friends", 112, Config.AimbotExcludeFriends, function(v) Config.AimbotExcludeFriends = v end)
AddSlider(aimPage, "FOV", 152, 20, 400, Config.AimbotFOV, function(v) Config.AimbotFOV = v end)
AddSlider(aimPage, "Smooth", 198, 0.05, 1.0, Config.AimbotSmooth, function(v) Config.AimbotSmooth = v end)
AddSlider(aimPage, "Max Dist", 244, 100, 1500, Config.AimbotMaxDist, function(v) Config.AimbotMaxDist = v end)

local radarPage = Pages["RADAR"]
AddToggle(radarPage, "Radar Enabled", 16, Config.RadarEnabled, function(v) Config.RadarEnabled = v end)
AddSlider(radarPage, "Radar Size", 56, 80, 300, Config.RadarSize, function(v) Config.RadarSize = v end)
AddSlider(radarPage, "Radar Range", 102, 100, 800, Config.RadarRange, function(v) Config.RadarRange = v end)
AddToggle(radarPage, "Stream Mode", 148, Config.StreamMode, function(v) Config.StreamMode = v end)

local friendsPage = Pages["FRIENDS"]
local friendInput = Instance.new("TextBox")
friendInput.Size = UDim2.new(1, -32, 0, 30)
friendInput.Position = UDim2.new(0, 16, 0, 16)
friendInput.BackgroundColor3 = Color3.fromRGB(30, 24, 22)
friendInput.PlaceholderText = "Nome ou UserId do amigo"
friendInput.Text = ""
friendInput.TextColor3 = Color3.fromRGB(230, 225, 220)
friendInput.Font = Enum.Font.Gotham
friendInput.TextSize = 13
friendInput.Parent = friendsPage

local friendAdd = Instance.new("TextButton")
friendAdd.Size = UDim2.new(0, 100, 0, 30)
friendAdd.Position = UDim2.new(0, 16, 0, 54)
friendAdd.BackgroundColor3 = Color3.fromRGB(255, 120, 40)
friendAdd.Text = "Adicionar"
friendAdd.TextColor3 = Color3.fromRGB(255, 255, 255)
friendAdd.Font = Enum.Font.GothamBold
friendAdd.TextSize = 12
friendAdd.Parent = friendsPage
friendAdd.MouseButton1Click:Connect(function()
    local txt = friendInput.Text
    if tonumber(txt) then
        Config.Friends[tonumber(txt)] = true
    else
        local found = Players:FindFirstChild(txt)
        if found then Config.Friends[found.UserId] = true end
    end
    print("[CHINON TWW] Friend adicionado: " .. tostring(txt))
end)

local configPage = Pages["CONFIG"]
local saveBtn = Instance.new("TextButton")
saveBtn.Size = UDim2.new(0, 120, 0, 32)
saveBtn.Position = UDim2.new(0, 16, 0, 16)
saveBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 110)
saveBtn.Text = "Salvar Config"
saveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
saveBtn.Font = Enum.Font.GothamBold
saveBtn.TextSize = 12
saveBtn.Parent = configPage
saveBtn.MouseButton1Click:Connect(function()
    local ok, enc = pcall(HttpSvc.JSONEncode, HttpSvc, Config)
    if ok and type(writefile) == "function" then
        pcall(writefile, "ChinonTWW_config.json", enc)
        print("[CHINON TWW] Config salvo.")
    end
end)

local loadBtn = Instance.new("TextButton")
loadBtn.Size = UDim2.new(0, 120, 0, 32)
loadBtn.Position = UDim2.new(0, 16, 0, 56)
loadBtn.BackgroundColor3 = Color3.fromRGB(60, 120, 180)
loadBtn.Text = "Carregar Config"
loadBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
loadBtn.Font = Enum.Font.GothamBold
loadBtn.TextSize = 12
loadBtn.Parent = configPage
loadBtn.MouseButton1Click:Connect(function()
    if type(readfile) == "function" and type(isfile) == "function" and isfile("ChinonTWW_config.json") then
        local ok, data = pcall(readfile, "ChinonTWW_config.json")
        if ok then
            local ok2, dec = pcall(HttpSvc.JSONDecode, HttpSvc, data)
            if ok2 and type(dec) == "table" then
                for k, v in pairs(dec) do Config[k] = v end
                print("[CHINON TWW] Config carregado.")
            end
        end
    end
end)

SelectTab("ESP")

-- botão kill
CloseBtn.MouseButton1Click:Connect(function()
    if _G._ChinonKill and _G._ChinonKill[PLACE_ID] then
        _G._ChinonKill[PLACE_ID]()
    end
    pcall(function() Gui:Destroy() end)
end)

-- keybind para esconder menu (RightControl)
UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightControl then
        Main.Visible = not Main.Visible
    end
    if input.KeyCode == Config.AimbotKey then
        -- tecla do aimbot tratada em ApplyAimbot
    end
end)

-- ============================================================
-- LOOP
-- ============================================================
local hbConn = RunService.Heartbeat:Connect(function(dt)
    local ok, err = pcall(function()
        RenderESP()
        UpdateRadar()
        ApplyAimbot(dt)
    end)
    if not ok then
        warn("[CHINON TWW] erro loop: " .. tostring(err))
    end
end)

-- ============================================================
-- KILL HOOK
-- ============================================================
_G._ChinonKill = _G._ChinonKill or {}
_G._ChinonKill[PLACE_ID] = function()
    if hbConn then hbConn:Disconnect(); hbConn = nil end
    for obj, hl in pairs(highlights) do pcall(function() hl:Destroy() end) end
    highlights = {}
    for obj, d in pairs(drawings) do pcall(function() d:Remove() end) end
    drawings = {}
    for plr, dot in pairs(radarDots) do pcall(function() dot:Remove() end) end
    radarDots = {}
    if radarBg then pcall(function() radarBg:Remove() end); radarBg = nil end
    if radarBorder then pcall(function() radarBorder:Remove() end); radarBorder = nil end
    pcall(function() Gui:Destroy() end)
    print("[CHINON TWW] killed.")
end

print("[CHINON TWW] v4 carregado. Menu próprio ativo (RightControl alterna).")
