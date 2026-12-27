-- language: Lua, file: scripts/the_wild_west.lua, target: The Wild West (PlaceId 2317712696)
-- CHINON TWW v2 — ESP completo (Players/Animals/Ores/Loot), Chams, Radar, Fullbright, HUD.
-- Só leitura/visual. Sem interação com remotes de movimento/mineração.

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

-- ============================================================
-- PATHS
-- ============================================================
local Entities   = Workspace:FindFirstChild("WORKSPACE_Entities")
local PlayersRoot = Entities and Entities:FindFirstChild("Players")
local AnimalsRoot = Entities and Entities:FindFirstChild("Animals")
local MiningRoot  = Workspace:FindFirstChild("WORKSPACE_Interactables")
    and Workspace.WORKSPACE_Interactables:FindFirstChild("Mining")
    and Workspace.WORKSPACE_Interactables.Mining:FindFirstChild("OreDeposits")

-- ============================================================
-- CONFIG
-- ============================================================
local Config = {
    -- ESP
    ESP_Players       = true,
    ESP_Animals       = true,
    ESP_Ores          = true,
    ESP_Loot          = true,
    ESP_RegularAnimals = false, -- false = só lendários/Thunderstruck
    MaxPlayerDist     = 500,
    MaxAnimalDist     = 1500,
    MaxOreDist        = 900,
    MaxLootDist       = 400,
    LegendaryHPThresh = 600,
    ThunderParticle   = "Strike2",

    -- Visual
    Fullbright        = true,
    NoFog             = true,
    RainbowESP        = false,

    -- Radar
    RadarEnabled      = true,
    RadarSize         = 150,
    RadarRange        = 300,

    -- Render
    RenderHz          = 30,
}

-- ============================================================
-- DRAWING / HIGHLIGHT POOLS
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

local function RootOf(model)
    if not model then return nil end
    return model:FindFirstChild("HumanoidRootPart")
        or model:FindFirstChild("Torso")
        or model:FindFirstChild("UpperTorso")
        or model:FindFirstChild("Head")
end

local function MyPos()
    local char = LP.Character
    local root = char and RootOf(char)
    return root and root.Position or Vector3.new(0,0,0)
end

-- ============================================================
-- FULLBRIGHT / NO FOG
-- ============================================================
local function ApplyLighting()
    if Config.Fullbright then
        Lighting.Ambient = Color3.fromRGB(255,255,255)
        Lighting.OutdoorAmbient = Color3.fromRGB(255,255,255)
        Lighting.Brightness = 2
    end
    if Config.NoFog then
        Lighting.FogEnd = 100000
        Lighting.FogStart = 100000
    end
end
ApplyLighting()

-- ============================================================
-- RADAR (Drawing)
-- ============================================================
local radarBg, radarBorder
local radarDots = {}

local function EnsureRadar()
    if not Config.RadarEnabled then return end
    if not radarBg then
        radarBg = NewDrawing("Square", {
            Size = Vector2.new(Config.RadarSize, Config.RadarSize),
            Color = Color3.fromRGB(20,20,24),
            Thickness = 0,
            Filled = true,
            Transparency = 0.35,
            Visible = true,
        })
        radarBorder = NewDrawing("Square", {
            Size = Vector2.new(Config.RadarSize, Config.RadarSize),
            Color = Color3.fromRGB(255,90,31),
            Thickness = 1,
            Filled = false,
            Visible = true,
        })
    end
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
            local root = RootOf(plr.Character)
            if root then
                local rel = root.Position - my
                local dist = rel.Magnitude
                if dist <= Config.RadarRange then
                    local ang = math.atan2(rel.X, rel.Z)
                    local r = (dist / Config.RadarRange) * (Config.RadarSize / 2 - 4)
                    local cx = baseX + Config.RadarSize/2 + math.sin(ang) * r
                    local cy = baseY + Config.RadarSize/2 + math.cos(ang) * r
                    local dot = radarDots[plr] or NewDrawing("Circle", {
                        Radius = 3, Color = Color3.fromRGB(255,255,255),
                        Filled = true, Visible = true,
                    })
                    dot.Position = Vector2.new(cx, cy)
                    dot.Visible = true
                    radarDots[plr] = dot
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
-- ESP RENDER
-- ============================================================
local seenThisFrame = {}
local lastRender = 0

local function RenderESP()
    local now = os.clock()
    if now - lastRender < 1 / Config.RenderHz then return end
    lastRender = now
    seenThisFrame = {}
    local my = MyPos()
    local cam = Workspace.CurrentCamera
    if not cam then return end

    -- Ores
    if Config.ESP_Ores and MiningRoot then
        for _, ore in ipairs(MiningRoot:GetDescendants()) do
            if ore:IsA("Model") or ore:IsA("Part") then
                local root = RootOf(ore) or ore
                local pos = root.Position
                local dist = (pos - my).Magnitude
                if dist <= Config.MaxOreDist then
                    -- filtra exaurido se houver atributo
                    local remaining = ore:GetAttribute("OreRemaining")
                    if remaining == nil or remaining > 0 then
                        EnsureHighlight(ore, Color3.fromRGB(255,215,0))
                        seenThisFrame[ore] = true
                        local sp, onScreen = ScreenPos(pos + Vector3.new(0,2,0))
                        if onScreen then
                            local d = drawings[ore] or NewDrawing("Text", {
                                Size = 13, Center = true, Outline = true,
                                Color = Color3.fromRGB(255,215,0), Visible = true,
                            })
                            d.Text = ore.Name .. " [" .. math.floor(dist) .. "m]"
                            d.Position = sp
                            d.Visible = true
                            drawings[ore] = d
                        end
                    end
                end
            end
        end
    end

    -- Loot (CollectionService tags)
    if Config.ESP_Loot then
        for _, tag in ipairs({"LootChest", "GoldBar", "DroppedOre"}) do
            for _, obj in ipairs(CS:GetTagged(tag)) do
                local root = RootOf(obj) or obj
                if root and root.Position then
                    local dist = (root.Position - my).Magnitude
                    if dist <= Config.MaxLootDist then
                        EnsureHighlight(obj, Color3.fromRGB(0,255,208))
                        seenThisFrame[obj] = true
                        local sp, onScreen = ScreenPos(root.Position + Vector3.new(0,1,0))
                        if onScreen then
                            local d = drawings[obj] or NewDrawing("Text", {
                                Size = 12, Center = true, Outline = true,
                                Color = Color3.fromRGB(0,255,208), Visible = true,
                            })
                            d.Text = tag .. " [" .. math.floor(dist) .. "m]"
                            d.Position = sp
                            d.Visible = true
                            drawings[obj] = d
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
                local show = isLegendary or isThunder or Config.ESP_RegularAnimals
                if show then
                    local root = RootOf(animal)
                    if root then
                        local dist = (root.Position - my).Magnitude
                        if dist <= Config.MaxAnimalDist then
                            local color = isThunder and Color3.fromRGB(0,255,208)
                                or (isLegendary and Color3.fromRGB(255,90,31)
                                or Color3.fromRGB(200,200,200))
                            local label = (isThunder and "⚡ " or (isLegendary and "★ " or "")) .. animal.Name
                            EnsureHighlight(animal, color)
                            seenThisFrame[animal] = true
                            local sp, onScreen = ScreenPos(root.Position + Vector3.new(0,3,0))
                            if onScreen then
                                local d = drawings[animal] or NewDrawing("Text", {
                                    Size = 14, Center = true, Outline = true,
                                    Color = color, Visible = true,
                                })
                                d.Text = label .. " [" .. math.floor(dist) .. "m]"
                                d.Color = color
                                d.Position = sp
                                d.Visible = true
                                drawings[animal] = d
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
                local root = RootOf(plr.Character)
                if hum and hum.Health > 0 and root then
                    local dist = (root.Position - my).Magnitude
                    if dist <= Config.MaxPlayerDist then
                        EnsureHighlight(plr.Character, Color3.fromRGB(255,255,255))
                        seenThisFrame[plr.Character] = true
                        local sp, onScreen = ScreenPos(root.Position + Vector3.new(0,3,0))
                        if onScreen then
                            local d = drawings[plr.Character] or NewDrawing("Text", {
                                Size = 14, Center = true, Outline = true,
                                Color = Color3.fromRGB(255,255,255), Visible = true,
                            })
                            d.Text = plr.Name .. " [" .. math.floor(dist) .. "m]"
                            d.Position = sp
                            d.Visible = true
                            drawings[plr.Character] = d
                        end
                    end
                end
            end
        end
    end

    -- limpa
    for obj, d in pairs(drawings) do
        if not seenThisFrame[obj] then
            pcall(function() d.Visible = false end)
        end
    end
    for obj, hl in pairs(highlights) do
        if not seenThisFrame[obj] then
            RemoveHighlight(obj)
        end
    end
end

local hbConn = RunService.Heartbeat:Connect(function()
    RenderESP()
    UpdateRadar()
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

print("[CHINON TWW] v2 carregado. PlayersRoot:", PlayersRoot ~= nil,
    "AnimalsRoot:", AnimalsRoot ~= nil, "MiningRoot:", MiningRoot ~= nil)