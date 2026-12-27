-- language: Lua, file: scripts/the_wild_west.lua, target: The Wild West (PlaceId 2317712696)
-- CHINON TWW v3 — resolve Position para Model/Part, protege loop contra erro repetido.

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
local LP         = Players.LocalPlayer
local Workspace  = game:GetService("Workspace")

local Entities     = Workspace:FindFirstChild("WORKSPACE_Entities")
local PlayersRoot  = Entities and Entities:FindFirstChild("Players")
local AnimalsRoot  = Entities and Entities:FindFirstChild("Animals")
local MiningRoot   = Workspace:FindFirstChild("WORKSPACE_Interactables")
    and Workspace.WORKSPACE_Interactables:FindFirstChild("Mining")
    and Workspace.WORKSPACE_Interactables.Mining:FindFirstChild("OreDeposits")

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
    RenderHz          = 30,
}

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
        hl.Name = "ChinonESP"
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

-- CORREÇÃO: pega Position de qualquer BasePart ou PrimaryPart, nunca de Model nu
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
    local char = LP.Character
    return GetPosition(char) or Vector3.new(0,0,0)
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
    if not Config.RadarEnabled then return end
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
-- ESP
-- ============================================================
local seenThisFrame = {}
local lastRender = 0
local errorCooldown = 0

local function RenderESP()
    local now = os.clock()
    if now - lastRender < 1 / Config.RenderHz then return end
    lastRender = now
    if now < errorCooldown then return end

    seenThisFrame = {}
    local my = MyPos()
    local cam = Workspace.CurrentCamera
    if not cam then return end

    local ok, err = pcall(function()
        -- Ores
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

        -- Loot
        if Config.ESP_Loot then
            for _, tag in ipairs({"LootChest", "GoldBar", "DroppedOre"}) do
                for _, obj in ipairs(CS:GetTagged(tag)) do
                    local pos = GetPosition(obj)
                    if pos then
                        local dist = (pos - my).Magnitude
                        if dist <= Config.MaxLootDist then
                            EnsureHighlight(obj, Color3.fromRGB(0,255,208))
                            seenThisFrame[obj] = true
                            local sp, onScreen = ScreenPos(pos + Vector3.new(0,1,0))
                            if onScreen then
                                local d = drawings[obj]
                                if not d then
                                    d = NewDrawing("Text", { Size = 12, Center = true, Outline = true, Color = Color3.fromRGB(0,255,208), Visible = true })
                                    drawings[obj] = d
                                end
                                d.Text = tag .. " [" .. math.floor(dist) .. "m]"
                                d.Position = sp
                                d.Visible = true
                            end
                        end
                    end
                end
            end
        end

        -- Animals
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

        -- Players
        if Config.ESP_Players then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP and plr.Character then
                    local hum = plr.Character:FindFirstChildOfClass("Humanoid")
                    local pos = GetPosition(plr.Character)
                    if hum and hum.Health > 0 and pos then
                        local dist = (pos - my).Magnitude
                        if dist <= Config.MaxPlayerDist then
                            EnsureHighlight(plr.Character, Color3.fromRGB(255,255,255))
                            seenThisFrame[plr.Character] = true
                            local sp, onScreen = ScreenPos(pos + Vector3.new(0,3,0))
                            if onScreen then
                                local d = drawings[plr.Character]
                                if not d then
                                    d = NewDrawing("Text", { Size = 14, Center = true, Outline = true, Color = Color3.fromRGB(255,255,255), Visible = true })
                                    drawings[plr.Character] = d
                                end
                                d.Text = plr.Name .. " [" .. math.floor(dist) .. "m]"
                                d.Position = sp
                                d.Visible = true
                            end
                        end
                    end
                end
            end
        end
    end)

    if not ok then
        errorCooldown = now + 1.0
        warn("[CHINON TWW] erro no ESP (cooldown 1s): " .. tostring(err))
    end

    for obj, d in pairs(drawings) do
        if not seenThisFrame[obj] then pcall(function() d.Visible = false end) end
    end
    for obj, _ in pairs(highlights) do
        if not seenThisFrame[obj] then RemoveHighlight(obj) end
    end
end

local hbConn = RunService.Heartbeat:Connect(function()
    local ok, err = pcall(function()
        RenderESP()
        UpdateRadar()
    end)
    if not ok then
        warn("[CHINON TWW] heartbeat error: " .. tostring(err))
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
    print("[CHINON TWW] killed.")
end

print("[CHINON TWW] v3 carregado. PlayersRoot:", PlayersRoot ~= nil,
    "AnimalsRoot:", AnimalsRoot ~= nil, "MiningRoot:", MiningRoot ~= nil)
