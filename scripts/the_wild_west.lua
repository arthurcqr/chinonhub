-- language: Lua, file: scripts/the_wild_west.lua, target: The Wild West (PlaceId 2317712696)
-- CHINON TWW v7 — ESP (Players/Animals/Ores/Loot/Thunder), Chams, Aimbot + FOV Circle + Keybind,
-- Radar, Friends, Config JSON, Stream Mode, zero crash em Model, menu completo.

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

local Entities    = Workspace:FindFirstChild("WORKSPACE_Entities")
local PlayersRoot = Entities and Entities:FindFirstChild("Players")
local AnimalsRoot = Entities and Entities:FindFirstChild("Animals")
local MiningRoot  = Workspace:FindFirstChild("WORKSPACE_Interactables")
    and Workspace.WORKSPACE_Interactables:FindFirstChild("Mining")
    and Workspace.WORKSPACE_Interactables.Mining:FindFirstChild("OreDeposits")
local GeometryRoot = Workspace:FindFirstChild("WORKSPACE_Geometry")

-- ============================================================
-- CONFIG
-- ============================================================
local Config = {
    -- ESP
    ESP_Players        = true,
    ESP_Animals        = true,
    ESP_RegularAnimals = false,
    ESP_Thunder        = true,
    ESP_Ores           = true,
    ESP_Loot           = true,
    ESP_Chams          = true,
    ESP_Box            = true,
    ESP_Health         = true,
    MaxPlayerDist      = 500,
    MaxAnimalDist      = 1500,
    MaxOreDist         = 900,
    MaxLootDist        = 400,
    LegendaryHPThresh  = 600,
    ThunderParticle    = "Strike2",
    OreRefreshRate     = 1.2,

    -- Visual
    Fullbright         = true,
    NoFog              = true,
    StreamMode         = false,

    -- Aimbot
    AimbotEnabled      = false,
    AimbotKey          = Enum.KeyCode.E,
    AimbotFOV          = 120,
    ShowFOV            = true,
    AimbotSmooth       = 0.25,
    AimbotVisibleOnly  = true,
    AimbotIgnoreDead   = true,
    AimbotExcludeFriends = true,
    AimbotMaxDist      = 800,
    AimbotHitPart      = "Head",
    AimbotPlayers      = true,
    AimbotAnimals      = false,
    AimbotLegendaryOnly= true,

    -- Radar
    RadarEnabled       = true,
    RadarSize          = 150,
    RadarRange         = 300,

    -- Misc
    RenderHz           = 30,
    Friends            = {}, -- [UserId] = true
}

-- ============================================================
-- SAFE BASE PART / POSITION RESOLVER
-- ============================================================
local function safeBasePart(inst)
    if not inst or not inst.Parent then return nil end
    if inst:IsA("BasePart") then return inst end

    if inst:IsA("Model") then
        if inst.PrimaryPart and inst.PrimaryPart:IsA("BasePart") then
            return inst.PrimaryPart
        end
        local common = {
            "HumanoidRootPart", "UpperTorso", "Torso", "LowerTorso",
            "Head", "HRP", "Root", "Body", "RockOre", "Rock", "Main",
        }
        for _, name in ipairs(common) do
            local p = inst:FindFirstChild(name, true)
            if p and p:IsA("BasePart") then return p end
        end
        local hum = inst:FindFirstChildOfClass("Humanoid")
        if hum and hum.RootPart and hum.RootPart:IsA("BasePart") then
            return hum.RootPart
        end
        local any = inst:FindFirstChildWhichIsA("BasePart", true)
        if any then return any end
    end
    return nil
end

local function getPos(inst)
    local bp = safeBasePart(inst)
    if bp then return bp.Position end
    if inst and inst:IsA("Model") then
        local ok, cf = pcall(function()
            local c = inst:GetBoundingBox()
            return c.Position
        end)
        if ok and cf then return cf end
    end
    return nil
end

local function getLocalRig()
    if PlayersRoot then
        local rig = PlayersRoot:FindFirstChild(LP.Name)
            or PlayersRoot:FindFirstChild(LP.DisplayName)
            or PlayersRoot:FindFirstChild(tostring(LP.UserId))
        if rig then return rig end
    end
    return LP.Character
end

local function MyPos()
    local rig = getLocalRig()
    return getPos(rig) or Vector3.new(0, 0, 0)
end

local function IsFriend(plr)
    return Config.Friends[plr.UserId] == true
end

-- ============================================================
-- DRAWING CHECK / HELPERS
-- ============================================================
local hasDrawing = false
do
    local ok, test = pcall(function() return Drawing.new("Text") end)
    if ok and test then
        hasDrawing = true
        pcall(function() test:Remove() end)
    end
end

local function NewDrawing(class, props)
    if not hasDrawing then return nil end
    local ok, d = pcall(Drawing.new, class)
    if not ok or not d then return nil end
    for k, v in pairs(props or {}) do d[k] = v end
    return d
end

local function ScreenPos(worldPos)
    local cam = Workspace.CurrentCamera
    if not cam then return Vector2.new(0, 0), false, 0 end
    local v, onScreen = cam:WorldToViewportPoint(worldPos)
    return Vector2.new(v.X, v.Y), onScreen, v.Z
end

local drawings = {}
local highlights = {}

local function EnsureHighlight(model, color)
    if not Config.ESP_Chams or not model or not model.Parent then return end
    local hl = highlights[model]
    if not hl then
        local ok, newHl = pcall(function()
            local h = Instance.new("Highlight")
            h.Name = "ChinonTWW"
            h.FillColor = color
            h.OutlineColor = color
            h.FillTransparency = 0.55
            h.OutlineTransparency = 0
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.Adornee = model
            h.Parent = model
            return h
        end)
        if ok and newHl then highlights[model] = newHl end
    else
        highlights[model].FillColor = color
        highlights[model].OutlineColor = color
    end
end

local function RemoveHighlight(model)
    local hl = highlights[model]
    if hl then
        pcall(function() hl:Destroy() end)
        highlights[model] = nil
    end
end

-- ============================================================
-- LIGHTING
-- ============================================================
local function ApplyLighting()
    if Config.Fullbright then
        Lighting.Ambient = Color3.fromRGB(255, 255, 255)
        Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
        Lighting.Brightness = 2
    else
        Lighting.Ambient = Color3.fromRGB(70, 70, 70)
        Lighting.OutdoorAmbient = Color3.fromRGB(70, 70, 70)
        Lighting.Brightness = 1
    end
    if Config.NoFog then
        Lighting.FogEnd = 100000
        Lighting.FogStart = 100000
    else
        Lighting.FogEnd = 1000
        Lighting.FogStart = 0
    end
end
ApplyLighting()

-- ============================================================
-- VISIBLE CHECK / AIMBOT
-- ============================================================
local function IsVisible(targetPos, checkPart)
    local cam = Workspace.CurrentCamera
    if not cam then return false end
    local origin = cam.CFrame.Position
    local dir = targetPos - origin
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local exclude = {}
    if LP.Character then table.insert(exclude, LP.Character) end
    if checkPart then table.insert(exclude, checkPart) end
    params.FilterDescendantsInstances = exclude
    local hit = Workspace:Raycast(origin, dir, params)
    return hit == nil or (checkPart and hit.Instance:IsDescendantOf(checkPart))
end

local function FindAimTarget()
    local cam = Workspace.CurrentCamera
    if not cam then return nil, nil end
    local my = MyPos()
    local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
    local best, bestPart, bestDist = nil, nil, Config.AimbotFOV

    -- Players
    if Config.AimbotPlayers then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP then
                local rig = nil
                if PlayersRoot then
                    rig = PlayersRoot:FindFirstChild(plr.Name) or PlayersRoot:FindFirstChild(tostring(plr.UserId))
                end
                if not rig then rig = plr.Character end

                if rig then
                    local hum = rig:FindFirstChildOfClass("Humanoid")
                    if hum and (hum.Health > 0 or not Config.AimbotIgnoreDead) then
                        if not (Config.AimbotExcludeFriends and IsFriend(plr)) then
                            local hitPart = rig:FindFirstChild(Config.AimbotHitPart, true) or safeBasePart(rig)
                            if hitPart and hitPart:IsA("BasePart") then
                                local dist3 = (hitPart.Position - my).Magnitude
                                if dist3 <= Config.AimbotMaxDist then
                                    local sp, onScreen = ScreenPos(hitPart.Position)
                                    if onScreen then
                                        local d2 = (sp - center).Magnitude
                                        if d2 < bestDist then
                                            if not Config.AimbotVisibleOnly or IsVisible(hitPart.Position, rig) then
                                                best, bestPart, bestDist = plr, hitPart, d2
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- Animals
    if Config.AimbotAnimals and AnimalsRoot then
        for _, animal in ipairs(AnimalsRoot:GetChildren()) do
            if animal:IsA("Model") then
                local hum = animal:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    local isLeg = (hum.MaxHealth or 0) >= Config.LegendaryHPThresh
                    if (not Config.AimbotLegendaryOnly) or isLeg then
                        local hitPart = safeBasePart(animal)
                        if hitPart then
                            local dist3 = (hitPart.Position - my).Magnitude
                            if dist3 <= Config.AimbotMaxDist then
                                local sp, onScreen = ScreenPos(hitPart.Position)
                                if onScreen then
                                    local d2 = (sp - center).Magnitude
                                    if d2 < bestDist then
                                        if not Config.AimbotVisibleOnly or IsVisible(hitPart.Position, animal) then
                                            best, bestPart, bestDist = animal, hitPart, d2
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    return best, bestPart
end

local function ApplyAimbot()
    if not Config.AimbotEnabled or Config.StreamMode then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end

    local keyDown = UIS:IsKeyDown(Config.AimbotKey)
    if not keyDown then return end

    local _, part = FindAimTarget()
    if part and part:IsA("BasePart") then
        local cur = cam.CFrame
        local newCF = CFrame.new(cur.Position, part.Position)
        cam.CFrame = cur:Lerp(newCF, math.clamp(Config.AimbotSmooth, 0.01, 1))
    end
end

-- ============================================================
-- SCANNERS (ORES / ANIMALS / THUNDER / PLAYERS)
-- ============================================================
local OreCache, AnimalCache, ThunderCache, PlayerModelCache = {}, {}, {}, {}

local function scanOres()
    OreCache = {}
    if not Config.ESP_Ores or not MiningRoot or not MiningRoot.Parent then return end
    for _, oreFolder in ipairs(MiningRoot:GetChildren()) do
        local oreType = oreFolder.Name
        local childs = oreFolder:GetChildren()
        for _, model in ipairs(childs) do
            if model:IsA("Model") or model:IsA("BasePart") then
                local bp = safeBasePart(model)
                if bp and bp.Transparency < 0.9 then
                    local remaining = 1
                    local depleted = false
                    local info = model:FindFirstChild("DepositInfo", true)
                    if info then
                        local remObj = info:FindFirstChild("OreRemaining")
                        if remObj and (remObj:IsA("NumberValue") or remObj:IsA("IntValue")) then
                            remaining = remObj.Value
                        end
                        local dep = info:FindFirstChild("Depleted")
                        if dep and dep:IsA("BoolValue") and dep.Value then
                            depleted = true
                        end
                    else
                        local attr = model:GetAttribute("OreRemaining") or model:GetAttribute("Remaining")
                        if type(attr) == "number" then remaining = attr end
                    end
                    if model:GetAttribute("Depleted") == true then depleted = true end
                    if not depleted and remaining > 0 then
                        OreCache[model] = { bp = bp, oreType = oreType, remaining = remaining }
                    end
                end
            end
        end
    end
end

local function scanAnimals()
    AnimalCache = {}
    if not Config.ESP_Animals or not AnimalsRoot or not AnimalsRoot.Parent then return end
    for _, animal in ipairs(AnimalsRoot:GetChildren()) do
        if animal:IsA("Model") then
            local hum = animal:FindFirstChildOfClass("Humanoid")
            local hp, maxHp = 0, 0
            if hum then hp, maxHp = hum.Health, hum.MaxHealth or 0 end
            local isLeg = maxHp >= Config.LegendaryHPThresh
                or animal:GetAttribute("Legendary") == true
                or animal:GetAttribute("IsLegendary") == true
            AnimalCache[animal] = { hp = hp, isLeg = isLeg }
        end
    end
end

local function scanThunder()
    ThunderCache = {}
    if not Config.ESP_Thunder or not GeometryRoot or not GeometryRoot.Parent then return end
    for _, d in ipairs(GeometryRoot:GetDescendants()) do
        if d:IsA("ParticleEmitter") then
            local n = string.lower(d.Name)
            if d.Name == Config.ThunderParticle
                or string.find(n, "strike", 1, true)
                or string.find(n, "thunder", 1, true)
                or string.find(n, "lightning", 1, true) then
                local cur = d.Parent
                for _ = 1, 5 do
                    if cur and cur:IsA("Model") then
                        ThunderCache[cur] = true
                        break
                    end
                    cur = cur and cur.Parent
                end
            end
        end
    end
end

local function scanPlayers()
    PlayerModelCache = {}
    if not PlayersRoot or not PlayersRoot.Parent then return end
    for _, model in ipairs(PlayersRoot:GetChildren()) do
        if model:IsA("Model") then
            local plr = Players:FindFirstChild(model.Name)
            if plr and plr ~= LP then
                PlayerModelCache[plr] = model
            end
        end
    end
end

task.spawn(function()
    while LP.Parent do
        pcall(scanOres)
        task.wait(Config.OreRefreshRate)
    end
end)
task.spawn(function()
    while LP.Parent do
        pcall(scanAnimals)
        task.wait(1.5)
    end
end)
task.spawn(function()
    while LP.Parent do
        pcall(scanThunder)
        task.wait(3)
    end
end)
task.spawn(function()
    while LP.Parent do
        pcall(scanPlayers)
        task.wait(1)
    end
end)

-- ============================================================
-- RADAR
-- ============================================================
local radarBg, radarBorder, radarDots = nil, nil, {}

local function EnsureRadar()
    if not Config.RadarEnabled or not hasDrawing then return end
    if not radarBg then
        radarBg = NewDrawing("Square", {
            Size = Vector2.new(Config.RadarSize, Config.RadarSize),
            Color = Color3.fromRGB(20, 20, 24), Thickness = 0, Filled = true,
            Transparency = 0.35, Visible = true,
        })
        radarBorder = NewDrawing("Square", {
            Size = Vector2.new(Config.RadarSize, Config.RadarSize),
            Color = Color3.fromRGB(255, 90, 31), Thickness = 1, Filled = false, Visible = true,
        })
    end
end

local function UpdateRadar()
    if not hasDrawing then return end
    if not Config.RadarEnabled or Config.StreamMode then
        if radarBg then radarBg.Visible = false end
        if radarBorder then radarBorder.Visible = false end
        for _, dot in pairs(radarDots) do pcall(function() dot.Visible = false end) end
        return
    end
    EnsureRadar()
    local cam = Workspace.CurrentCamera
    if not cam or not radarBg then return end

    local vp = cam.ViewportSize
    local baseX = vp.X - Config.RadarSize - 20
    local baseY = 20
    radarBg.Size = Vector2.new(Config.RadarSize, Config.RadarSize)
    radarBg.Position = Vector2.new(baseX, baseY)
    radarBorder.Size = Vector2.new(Config.RadarSize, Config.RadarSize)
    radarBorder.Position = Vector2.new(baseX, baseY)
    radarBg.Visible = true
    radarBorder.Visible = true

    local my = MyPos()
    local seen = {}

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local rig = PlayerModelCache[plr] or plr.Character
            local pos = getPos(rig)
            if pos then
                local rel = pos - my
                local dist = rel.Magnitude
                if dist <= Config.RadarRange then
                    local ang = math.atan2(rel.X, rel.Z)
                    local r = (dist / Config.RadarRange) * (Config.RadarSize / 2 - 4)
                    local cx = baseX + Config.RadarSize / 2 + math.sin(ang) * r
                    local cy = baseY + Config.RadarSize / 2 + math.cos(ang) * r
                    local dot = radarDots[plr]
                    if not dot then
                        dot = NewDrawing("Circle", {
                            Radius = 3, Color = Color3.fromRGB(255, 255, 255),
                            Filled = true, Visible = true,
                        })
                        radarDots[plr] = dot
                    end
                    if dot then
                        dot.Position = Vector2.new(cx, cy)
                        dot.Color = IsFriend(plr) and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 255, 255)
                        dot.Visible = true
                        seen[plr] = true
                    end
                end
            end
        end
    end

    for plr, dot in pairs(radarDots) do
        if not seen[plr] and dot then
            pcall(function() dot.Visible = false end)
        end
    end
end

-- ============================================================
-- ESP RENDER
-- ============================================================
local seenFrame = {}
local lastRender = 0
local errorCooldown = 0

local function RenderESP()
    local now = os.clock()
    if now - lastRender < 1 / Config.RenderHz then return end
    lastRender = now
    if now < errorCooldown then return end

    if Config.StreamMode then
        for _, d in pairs(drawings) do pcall(function() d.Visible = false end) end
        for obj, _ in pairs(highlights) do RemoveHighlight(obj) end
        return
    end

    seenFrame = {}
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local my = MyPos()

    local ok, err = pcall(function()
        -- ORES
        if Config.ESP_Ores then
            for model, info in pairs(OreCache) do
                if model.Parent and info.bp and info.bp.Parent then
                    local pos3 = info.bp.Position
                    local dist = (pos3 - my).Magnitude
                    if dist <= Config.MaxOreDist then
                        EnsureHighlight(model, Color3.fromRGB(255, 215, 0))
                        seenFrame[model] = true
                        local sp, onScreen = ScreenPos(pos3 + Vector3.new(0, 2, 0))
                        if onScreen and hasDrawing then
                            local d = drawings[model]
                            if not d then
                                d = NewDrawing("Text", {
                                    Size = 13, Center = true, Outline = true,
                                    Color = Color3.fromRGB(255, 215, 0), Visible = true,
                                })
                                drawings[model] = d
                            end
                            if d then
                                d.Text = string.format("%s [%d] [%dm]", info.oreType, info.remaining, math.floor(dist))
                                d.Position = sp
                                d.Visible = true
                            end
                        end
                    end
                end
            end
        end

        -- LOOT
        if Config.ESP_Loot then
            for _, tag in ipairs({ "LootChest", "GoldBar", "DroppedOre" }) do
                for _, obj in ipairs(CS:GetTagged(tag)) do
                    local pos3 = getPos(obj)
                    if pos3 then
                        local dist = (pos3 - my).Magnitude
                        if dist <= Config.MaxLootDist then
                            EnsureHighlight(obj, Color3.fromRGB(0, 255, 208))
                            seenFrame[obj] = true
                            local sp, onScreen = ScreenPos(pos3 + Vector3.new(0, 1, 0))
                            if onScreen and hasDrawing then
                                local d = drawings[obj]
                                if not d then
                                    d = NewDrawing("Text", {
                                        Size = 12, Center = true, Outline = true,
                                        Color = Color3.fromRGB(0, 255, 208), Visible = true,
                                    })
                                    drawings[obj] = d
                                end
                                if d then
                                    d.Text = string.format("%s [%dm]", tag, math.floor(dist))
                                    d.Position = sp
                                    d.Visible = true
                                end
                            end
                        end
                    end
                end
            end
        end

        -- ANIMALS
        if Config.ESP_Animals then
            for animal, info in pairs(AnimalCache) do
                if animal.Parent then
                    local allowed = (info.isLeg and Config.ESP_Animals) or (not info.isLeg and Config.ESP_RegularAnimals)
                    if allowed then
                        local pos3 = getPos(animal)
                        if pos3 then
                            local dist = (pos3 - my).Magnitude
                            if dist <= Config.MaxAnimalDist then
                                local color = info.isLeg and Color3.fromRGB(255, 90, 31) or Color3.fromRGB(200, 200, 200)
                                local label = (info.isLeg and "★ LEG " or "") .. animal.Name
                                EnsureHighlight(animal, color)
                                seenFrame[animal] = true
                                local sp, onScreen = ScreenPos(pos3 + Vector3.new(0, 3, 0))
                                if onScreen and hasDrawing then
                                    local d = drawings[animal]
                                    if not d then
                                        d = NewDrawing("Text", {
                                            Size = 14, Center = true, Outline = true,
                                            Color = color, Visible = true,
                                        })
                                        drawings[animal] = d
                                    end
                                    if d then
                                        d.Text = string.format("%s [%d HP] [%dm]", label, math.floor(info.hp), math.floor(dist))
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
        end

        -- THUNDERSTRUCK
        if Config.ESP_Thunder then
            for model, _ in pairs(ThunderCache) do
                if model.Parent then
                    local pos3 = getPos(model)
                    if pos3 then
                        local dist = (pos3 - my).Magnitude
                        if dist <= Config.MaxAnimalDist then
                            EnsureHighlight(model, Color3.fromRGB(0, 255, 208))
                            seenFrame[model] = true
                            local sp, onScreen = ScreenPos(pos3 + Vector3.new(0, 3, 0))
                            if onScreen and hasDrawing then
                                local d = drawings[model]
                                if not d then
                                    d = NewDrawing("Text", {
                                        Size = 14, Center = true, Outline = true,
                                        Color = Color3.fromRGB(0, 255, 208), Visible = true,
                                    })
                                    drawings[model] = d
                                end
                                if d then
                                    d.Text = string.format("⚡ THUNDER %s [%dm]", model.Name, math.floor(dist))
                                    d.Position = sp
                                    d.Visible = true
                                end
                            end
                        end
                    end
                end
            end
        end

        -- PLAYERS
        if Config.ESP_Players then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP then
                    local rig = PlayerModelCache[plr] or plr.Character
                    if rig and rig.Parent then
                        local hum = rig:FindFirstChildOfClass("Humanoid")
                        local pos3 = getPos(rig)
                        if pos3 and (not hum or hum.Health > 0) then
                            local dist = (pos3 - my).Magnitude
                            if dist <= Config.MaxPlayerDist then
                                local color = IsFriend(plr) and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 255, 255)
                                EnsureHighlight(rig, color)
                                seenFrame[rig] = true
                                local sp, onScreen = ScreenPos(pos3 + Vector3.new(0, 3, 0))
                                if onScreen and hasDrawing then
                                    local d = drawings[rig]
                                    if not d then
                                        d = NewDrawing("Text", {
                                            Size = 14, Center = true, Outline = true,
                                            Color = color, Visible = true,
                                        })
                                        drawings[rig] = d
                                    end
                                    if d then
                                        local hpTxt = ""
                                        if Config.ESP_Health and hum then
                                            hpTxt = string.format(" [%d HP]", math.floor(hum.Health))
                                        end
                                        d.Text = string.format("%s%s [%dm]", plr.Name, hpTxt, math.floor(dist))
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
        end
    end)

    if not ok then
        errorCooldown = now + 1.0
        warn("[CHINON TWW] RenderESP erro (cooldown 1s): " .. tostring(err))
    end

    for obj, d in pairs(drawings) do
        if not seenFrame[obj] and d then
            pcall(function() d.Visible = false end)
        end
    end
    for obj, _ in pairs(highlights) do
        if not seenFrame[obj] then RemoveHighlight(obj) end
    end
end

-- ============================================================
-- FOV CIRCLE
-- ============================================================
local fovCircle = nil
local function UpdateFOVCircle()
    if not hasDrawing then return end
    if not Config.AimbotEnabled or not Config.ShowFOV or Config.StreamMode then
        if fovCircle then fovCircle.Visible = false end
        return
    end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    if not fovCircle then
        fovCircle = NewDrawing("Circle", {
            Thickness = 1.5,
            Filled = false,
            Color = Color3.fromRGB(255, 90, 31),
            Visible = true,
        })
    end
    if fovCircle then
        fovCircle.Radius = Config.AimbotFOV / 2
        fovCircle.Position = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
        fovCircle.Visible = true
    end
end

-- ============================================================
-- MENU PROPRIO (CHINON TWW)
-- ============================================================
local playerGui = LP:WaitForChild("PlayerGui")
local Gui = Instance.new("ScreenGui")
Gui.Name = "ChinonTWWMenu"
Gui.ResetOnSpawn = false
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.DisplayOrder = 50
Gui.Parent = playerGui

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 640, 0, 440)
Main.Position = UDim2.new(0.5, -320, 0.5, -220)
Main.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = true
Main.Parent = Gui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)
local strokeM = Instance.new("UIStroke"); strokeM.Color = Color3.fromRGB(80, 40, 20); strokeM.Thickness = 1; strokeM.Parent = Main

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 52)
TopBar.BackgroundColor3 = Color3.fromRGB(22, 16, 14)
TopBar.BorderSizePixel = 0
TopBar.Parent = Main
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 12)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -200, 1, 0)
Title.Position = UDim2.new(0, 16, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "CHINON TWW"
Title.TextColor3 = Color3.fromRGB(255, 120, 40)
Title.Font = Enum.Font.GothamBlack
Title.TextSize = 20
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TopBar

local HubBtn = Instance.new("TextButton")
HubBtn.Size = UDim2.new(0, 74, 0, 28)
HubBtn.Position = UDim2.new(1, -164, 0, 12)
HubBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
HubBtn.Text = "HUB"
HubBtn.TextColor3 = Color3.fromRGB(230, 230, 235)
HubBtn.Font = Enum.Font.GothamBold
HubBtn.TextSize = 12
HubBtn.AutoButtonColor = false
HubBtn.Parent = TopBar
Instance.new("UICorner", HubBtn).CornerRadius = UDim.new(0, 6)

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 28, 0, 28)
MinBtn.Position = UDim2.new(1, -86, 0, 12)
MinBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
MinBtn.Text = "—"
MinBtn.TextColor3 = Color3.fromRGB(230, 230, 235)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 14
MinBtn.AutoButtonColor = false
MinBtn.Parent = TopBar
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 6)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 28, 0, 28)
CloseBtn.Position = UDim2.new(1, -52, 0, 12)
CloseBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 45)
CloseBtn.Text = "×"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBlack
CloseBtn.TextSize = 18
CloseBtn.AutoButtonColor = false
CloseBtn.Parent = TopBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 150, 1, -52)
Sidebar.Position = UDim2.new(0, 0, 0, 52)
Sidebar.BackgroundColor3 = Color3.fromRGB(18, 14, 14)
Sidebar.BorderSizePixel = 0
Sidebar.Parent = Main

local Tabs = {
    { key = "ESP",     label = "ESP" },
    { key = "AIMBOT",  label = "Aimbot" },
    { key = "RADAR",   label = "Radar" },
    { key = "FRIENDS", label = "Friends" },
    { key = "CONFIG",  label = "Config" },
}
local TabButtons, Pages = {}, {}

local function SelectTab(key)
    for k, page in pairs(Pages) do page.Visible = (k == key) end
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
    btn.Position = UDim2.new(0, 8, 0, 8 + (i - 1) * 40)
    btn.BackgroundColor3 = Color3.fromRGB(24, 18, 16)
    btn.Text = tab.label
    btn.TextColor3 = Color3.fromRGB(230, 225, 220)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 13
    btn.AutoButtonColor = false
    btn.Parent = Sidebar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    btn.MouseButton1Click:Connect(function() SelectTab(tab.key) end)
    TabButtons[tab.key] = btn

    local page = Instance.new("Frame")
    page.Size = UDim2.new(1, -150, 1, -52)
    page.Position = UDim2.new(0, 150, 0, 52)
    page.BackgroundTransparency = 1
    page.Visible = false
    page.Parent = Main
    Pages[tab.key] = page
end

local UIPadding = Instance.new("UIPadding")
UIPadding.PaddingTop = UDim.new(0, 8)
UIPadding.PaddingBottom = UDim.new(0, 8)
UIPadding.PaddingLeft = UDim.new(0, 10)
UIPadding.PaddingRight = UDim.new(0, 10)
UIPadding.Parent = Pages["ESP"]

local function AddLabel(parent, text, x, y, w)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(0, w or 300, 0, 20)
    l.Position = UDim2.new(0, x, 0, y)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = Color3.fromRGB(230, 225, 220)
    l.Font = Enum.Font.Gotham
    l.TextSize = 13
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = parent
    return l
end

local function AddToggle(parent, text, y, value, onChange)
    AddLabel(parent, text, 6, y, 320)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 42, 0, 20)
    btn.Position = UDim2.new(1, -50, 0, y)
    btn.BackgroundColor3 = value and Color3.fromRGB(255, 120, 40) or Color3.fromRGB(60, 50, 45)
    btn.Text = value and "ON" or "OFF"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10
    btn.AutoButtonColor = false
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)
    local on = value
    btn.MouseButton1Click:Connect(function()
        on = not on
        btn.Text = on and "ON" or "OFF"
        btn.BackgroundColor3 = on and Color3.fromRGB(255, 120, 40) or Color3.fromRGB(60, 50, 45)
        if onChange then onChange(on) end
    end)
end

local function AddSlider(parent, text, y, min, max, value, onChange)
    local lbl = AddLabel(parent, text .. ": " .. tostring(value), 6, y, 320)
    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -60, 0, 6)
    bar.Position = UDim2.new(0, 6, 0, y + 20)
    bar.BackgroundColor3 = Color3.fromRGB(50, 40, 36)
    bar.BorderSizePixel = 0
    bar.Parent = parent
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    local ratio = math.clamp((value - min) / (max - min), 0, 1)
    fill.Size = UDim2.new(ratio, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(255, 120, 40)
    fill.BorderSizePixel = 0
    fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local dragging = false
    bar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local rel = math.clamp((i.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            local val = min + (max - min) * rel
            fill.Size = UDim2.new(rel, 0, 1, 0)
            lbl.Text = text .. ": " .. string.format("%.1f", val)
            if onChange then onChange(val) end
        end
    end)
end

-- ESP PAGE
local espPage = Pages["ESP"]
AddToggle(espPage, "ESP Players", 8, Config.ESP_Players, function(v) Config.ESP_Players = v end)
AddToggle(espPage, "ESP Animals (Lendarios + Regulares)", 38, Config.ESP_Animals, function(v) Config.ESP_Animals = v end)
AddToggle(espPage, "ESP Animais Regulares", 68, Config.ESP_RegularAnimals, function(v) Config.ESP_RegularAnimals = v end)
AddToggle(espPage, "ESP Thunderstruck", 98, Config.ESP_Thunder, function(v) Config.ESP_Thunder = v end)
AddToggle(espPage, "ESP Ores / Minerios", 128, Config.ESP_Ores, function(v) Config.ESP_Ores = v end)
AddToggle(espPage, "ESP Loot (bau/ouro)", 158, Config.ESP_Loot, function(v) Config.ESP_Loot = v end)
AddToggle(espPage, "Chams (Highlight)", 188, Config.ESP_Chams, function(v)
    Config.ESP_Chams = v
    if not v then
        for obj, _ in pairs(highlights) do RemoveHighlight(obj) end
    end
end)
AddToggle(espPage, "Mostrar Vida", 218, Config.ESP_Health, function(v) Config.ESP_Health = v end)
AddToggle(espPage, "Fullbright", 248, Config.Fullbright, function(v) Config.Fullbright = v; ApplyLighting() end)
AddToggle(espPage, "No Fog", 278, Config.NoFog, function(v) Config.NoFog = v; ApplyLighting() end)
AddSlider(espPage, "Max Player Dist", 316, 100, 1500, Config.MaxPlayerDist, function(v) Config.MaxPlayerDist = v end)
AddSlider(espPage, "Max Animal Dist", 358, 200, 3000, Config.MaxAnimalDist, function(v) Config.MaxAnimalDist = v end)
AddSlider(espPage, "Max Ore Dist", 400, 100, 2000, Config.MaxOreDist, function(v) Config.MaxOreDist = v end)

-- AIMBOT PAGE
local aimPage = Pages["AIMBOT"]
AddToggle(aimPage, "Aimbot / Aimlock Enabled", 8, Config.AimbotEnabled, function(v) Config.AimbotEnabled = v end)
AddToggle(aimPage, "Show FOV Circle", 38, Config.ShowFOV, function(v) Config.ShowFOV = v end)
AddToggle(aimPage, "Visible Only (Raycast)", 68, Config.AimbotVisibleOnly, function(v) Config.AimbotVisibleOnly = v end)
AddToggle(aimPage, "Ignore Dead", 98, Config.AimbotIgnoreDead, function(v) Config.AimbotIgnoreDead = v end)
AddToggle(aimPage, "Exclude Friends", 128, Config.AimbotExcludeFriends, function(v) Config.AimbotExcludeFriends = v end)
AddToggle(aimPage, "Target Players", 158, Config.AimbotPlayers, function(v) Config.AimbotPlayers = v end)
AddToggle(aimPage, "Target Animals", 188, Config.AimbotAnimals, function(v) Config.AimbotAnimals = v end)
AddToggle(aimPage, "Legendary Animals Only", 218, Config.AimbotLegendaryOnly, function(v) Config.AimbotLegendaryOnly = v end)

-- Keybind Picker
AddLabel(aimPage, "Aimbot Keybind:", 6, 252, 150)
local keyBtn = Instance.new("TextButton")
keyBtn.Size = UDim2.new(0, 110, 0, 26)
keyBtn.Position = UDim2.new(0, 150, 0, 248)
keyBtn.BackgroundColor3 = Color3.fromRGB(36, 36, 44)
keyBtn.Text = string.gsub(Config.AimbotKey.Name, "Enum.KeyCode.", "")
keyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
keyBtn.Font = Enum.Font.GothamBold
keyBtn.TextSize = 12
keyBtn.AutoButtonColor = false
keyBtn.Parent = aimPage
Instance.new("UICorner", keyBtn).CornerRadius = UDim.new(0, 6)

local listeningKey = false
keyBtn.MouseButton1Click:Connect(function()
    listeningKey = true
    keyBtn.Text = "..."
end)

AddSlider(aimPage, "FOV Radius", 292, 20, 400, Config.AimbotFOV, function(v) Config.AimbotFOV = v end)
AddSlider(aimPage, "Smoothness", 334, 0.05, 1.0, Config.AimbotSmooth, function(v) Config.AimbotSmooth = v end)
AddSlider(aimPage, "Aimbot Max Dist", 376, 50, 1500, Config.AimbotMaxDist, function(v) Config.AimbotMaxDist = v end)

-- Hit Part buttons
AddLabel(aimPage, "Hit Part: " .. Config.AimbotHitPart, 6, 418, 150)
local partBtn = Instance.new("TextButton")
partBtn.Size = UDim2.new(0, 100, 0, 26)
partBtn.Position = UDim2.new(0, 150, 0, 414)
partBtn.BackgroundColor3 = Color3.fromRGB(36, 36, 44)
partBtn.Text = Config.AimbotHitPart
partBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
partBtn.Font = Enum.Font.GothamBold
partBtn.TextSize = 12
partBtn.AutoButtonColor = false
partBtn.Parent = aimPage
Instance.new("UICorner", partBtn).CornerRadius = UDim.new(0, 6)
partBtn.MouseButton1Click:Connect(function()
    if Config.AimbotHitPart == "Head" then
        Config.AimbotHitPart = "HumanoidRootPart"
    elseif Config.AimbotHitPart == "HumanoidRootPart" then
        Config.AimbotHitPart = "UpperTorso"
    else
        Config.AimbotHitPart = "Head"
    end
    partBtn.Text = Config.AimbotHitPart
end)

-- RADAR PAGE
local radarPage = Pages["RADAR"]
AddToggle(radarPage, "Radar Enabled", 8, Config.RadarEnabled, function(v) Config.RadarEnabled = v end)
AddSlider(radarPage, "Radar Size", 48, 80, 260, Config.RadarSize, function(v) Config.RadarSize = v end)
AddSlider(radarPage, "Radar Range", 90, 100, 800, Config.RadarRange, function(v) Config.RadarRange = v end)
AddToggle(radarPage, "Stream Mode (oculta overlays)", 132, Config.StreamMode, function(v) Config.StreamMode = v end)

-- FRIENDS PAGE
local friendsPage = Pages["FRIENDS"]
local friendInput = Instance.new("TextBox")
friendInput.Size = UDim2.new(0, 200, 0, 30)
friendInput.Position = UDim2.new(0, 6, 0, 12)
friendInput.BackgroundColor3 = Color3.fromRGB(30, 24, 22)
friendInput.PlaceholderText = "Nome ou UserId"
friendInput.Text = ""
friendInput.TextColor3 = Color3.fromRGB(230, 225, 220)
friendInput.Font = Enum.Font.Gotham
friendInput.TextSize = 13
friendInput.Parent = friendsPage

local friendAdd = Instance.new("TextButton")
friendAdd.Size = UDim2.new(0, 90, 0, 30)
friendAdd.Position = UDim2.new(0, 214, 0, 12)
friendAdd.BackgroundColor3 = Color3.fromRGB(255, 120, 40)
friendAdd.Text = "Adicionar"
friendAdd.TextColor3 = Color3.fromRGB(255, 255, 255)
friendAdd.Font = Enum.Font.GothamBold
friendAdd.TextSize = 12
friendAdd.AutoButtonColor = false
friendAdd.Parent = friendsPage
Instance.new("UICorner", friendAdd).CornerRadius = UDim.new(0, 6)

local friendList = Instance.new("Frame")
friendList.Size = UDim2.new(1, -12, 1, -70)
friendList.Position = UDim2.new(0, 6, 0, 56)
friendList.BackgroundTransparency = 1
friendList.Parent = friendsPage

local function RefreshFriendList()
    for _, c in ipairs(friendList:GetChildren()) do c:Destroy() end
    local y = 0
    for uid, _ in pairs(Config.Friends) do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -10, 0, 28)
        row.Position = UDim2.new(0, 0, 0, y)
        row.BackgroundColor3 = Color3.fromRGB(26, 22, 20)
        row.BorderSizePixel = 0
        row.Parent = friendList
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)

        local plrName = tostring(uid)
        local plrObj = Players:GetPlayerByUserId(uid)
        if plrObj then plrName = plrObj.Name .. " (" .. tostring(uid) .. ")" end

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -80, 1, 0)
        lbl.Position = UDim2.new(0, 8, 0, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = plrName
        lbl.TextColor3 = Color3.fromRGB(0, 255, 100)
        lbl.Font = Enum.Font.Gotham
        lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = row

        local rem = Instance.new("TextButton")
        rem.Size = UDim2.new(0, 60, 0, 22)
        rem.Position = UDim2.new(1, -66, 0, 3)
        rem.BackgroundColor3 = Color3.fromRGB(160, 40, 40)
        rem.Text = "Remover"
        rem.TextColor3 = Color3.fromRGB(255, 255, 255)
        rem.Font = Enum.Font.GothamBold
        rem.TextSize = 10
        rem.AutoButtonColor = false
        rem.Parent = row
        Instance.new("UICorner", rem).CornerRadius = UDim.new(0, 5)
        rem.MouseButton1Click:Connect(function()
            Config.Friends[uid] = nil
            RefreshFriendList()
        end)

        y = y + 32
    end
end

friendAdd.MouseButton1Click:Connect(function()
    local txt = friendInput.Text
    if not txt or #txt == 0 then return end
    local num = tonumber(txt)
    if num then
        Config.Friends[num] = true
    else
        local found = Players:FindFirstChild(txt)
        if found then
            Config.Friends[found.UserId] = true
        else
            for _, p in ipairs(Players:GetPlayers()) do
                if string.lower(p.Name):find(string.lower(txt), 1, true) then
                    Config.Friends[p.UserId] = true
                    break
                end
            end
        end
    end
    friendInput.Text = ""
    RefreshFriendList()
end)
RefreshFriendList()

-- CONFIG PAGE
local configPage = Pages["CONFIG"]
local saveBtn = Instance.new("TextButton")
saveBtn.Size = UDim2.new(0, 160, 0, 32)
saveBtn.Position = UDim2.new(0, 6, 0, 12)
saveBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 110)
saveBtn.Text = "Salvar Config (JSON)"
saveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
saveBtn.Font = Enum.Font.GothamBold
saveBtn.TextSize = 12
saveBtn.AutoButtonColor = false
saveBtn.Parent = configPage
Instance.new("UICorner", saveBtn).CornerRadius = UDim.new(0, 6)
saveBtn.MouseButton1Click:Connect(function()
    local data = {
        ESP_Players = Config.ESP_Players,
        ESP_Animals = Config.ESP_Animals,
        ESP_RegularAnimals = Config.ESP_RegularAnimals,
        ESP_Thunder = Config.ESP_Thunder,
        ESP_Ores = Config.ESP_Ores,
        ESP_Loot = Config.ESP_Loot,
        ESP_Chams = Config.ESP_Chams,
        ESP_Health = Config.ESP_Health,
        MaxPlayerDist = Config.MaxPlayerDist,
        MaxAnimalDist = Config.MaxAnimalDist,
        MaxOreDist = Config.MaxOreDist,
        Fullbright = Config.Fullbright,
        NoFog = Config.NoFog,
        StreamMode = Config.StreamMode,
        AimbotEnabled = Config.AimbotEnabled,
        AimbotFOV = Config.AimbotFOV,
        ShowFOV = Config.ShowFOV,
        AimbotSmooth = Config.AimbotSmooth,
        AimbotVisibleOnly = Config.AimbotVisibleOnly,
        AimbotIgnoreDead = Config.AimbotIgnoreDead,
        AimbotExcludeFriends = Config.AimbotExcludeFriends,
        AimbotMaxDist = Config.AimbotMaxDist,
        AimbotHitPart = Config.AimbotHitPart,
        AimbotPlayers = Config.AimbotPlayers,
        AimbotAnimals = Config.AimbotAnimals,
        AimbotLegendaryOnly = Config.AimbotLegendaryOnly,
        RadarEnabled = Config.RadarEnabled,
        RadarSize = Config.RadarSize,
        RadarRange = Config.RadarRange,
        Friends = Config.Friends,
    }
    local ok, enc = pcall(HttpSvc.JSONEncode, HttpSvc, data)
    if ok and type(writefile) == "function" then
        pcall(writefile, "ChinonTWW_config.json", enc)
        print("[CHINON TWW] Config salvo.")
    else
        print("[CHINON TWW] FS indisponivel para salvar.")
    end
end)

local loadBtn = Instance.new("TextButton")
loadBtn.Size = UDim2.new(0, 160, 0, 32)
loadBtn.Position = UDim2.new(0, 6, 0, 52)
loadBtn.BackgroundColor3 = Color3.fromRGB(60, 120, 180)
loadBtn.Text = "Carregar Config"
loadBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
loadBtn.Font = Enum.Font.GothamBold
loadBtn.TextSize = 12
loadBtn.AutoButtonColor = false
loadBtn.Parent = configPage
Instance.new("UICorner", loadBtn).CornerRadius = UDim.new(0, 6)
loadBtn.MouseButton1Click:Connect(function()
    if type(readfile) == "function" and type(isfile) == "function" and isfile("ChinonTWW_config.json") then
        local ok, raw = pcall(readfile, "ChinonTWW_config.json")
        if ok and type(raw) == "string" then
            local ok2, dec = pcall(HttpSvc.JSONDecode, HttpSvc, raw)
            if ok2 and type(dec) == "table" then
                for k, v in pairs(dec) do
                    if k ~= "Friends" then Config[k] = v end
                end
                if type(dec.Friends) == "table" then
                    Config.Friends = dec.Friends
                end
                ApplyLighting()
                RefreshFriendList()
                print("[CHINON TWW] Config carregado.")
            end
        end
    else
        print("[CHINON TWW] Nenhum config salvo ou FS indisponivel.")
    end
end)

local killBtn = Instance.new("TextButton")
killBtn.Size = UDim2.new(0, 160, 0, 32)
killBtn.Position = UDim2.new(0, 6, 0, 92)
killBtn.BackgroundColor3 = Color3.fromRGB(190, 50, 45)
killBtn.Text = "KILL SCRIPT TWW"
killBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
killBtn.Font = Enum.Font.GothamBold
killBtn.TextSize = 12
killBtn.AutoButtonColor = false
killBtn.Parent = configPage
Instance.new("UICorner", killBtn).CornerRadius = UDim.new(0, 6)
killBtn.MouseButton1Click:Connect(function()
    if _G._ChinonKill and _G._ChinonKill[PLACE_ID] then
        _G._ChinonKill[PLACE_ID]()
    end
end)

SelectTab("ESP")

-- Abrir Hub de volta
HubBtn.MouseButton1Click:Connect(function()
    if _G._ChinonMainHub and _G._ChinonMainHub.SetHidden then
        _G._ChinonMainHub.SetHidden(false)
    end
end)

-- Minimizar menu TWW
MinBtn.MouseButton1Click:Connect(function()
    Main.Visible = false
end)

-- Fechar/Kill TWW
CloseBtn.MouseButton1Click:Connect(function()
    if _G._ChinonKill and _G._ChinonKill[PLACE_ID] then
        _G._ChinonKill[PLACE_ID]()
    end
end)

_G._ChinonTWW_OpenMenu = function()
    Main.Visible = true
end

-- ============================================================
-- TECLAS (KEYBIND PICKER + TOGGLE MENU)
-- ============================================================
UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if listeningKey then
        if input.UserInputType == Enum.UserInputType.Keyboard then
            Config.AimbotKey = input.KeyCode
            keyBtn.Text = string.gsub(input.KeyCode.Name, "Enum.KeyCode.", "")
            listeningKey = false
        end
        return
    end
    if input.UserInputType == Enum.UserInputType.Keyboard then
        if input.KeyCode == Enum.KeyCode.RightControl then
            Main.Visible = not Main.Visible
        end
    end
end)

-- ============================================================
-- LOOP PRINCIPAL (PROTEGIDO)
-- ============================================================
local hbConn = RunService.Heartbeat:Connect(function()
    local ok, err = pcall(function()
        RenderESP()
        UpdateRadar()
        UpdateFOVCircle()
        ApplyAimbot()
    end)
    if not ok then
        warn("[CHINON TWW] loop erro: " .. tostring(err))
    end
end)

-- ============================================================
-- KILL HOOK
-- ============================================================
_G._ChinonKill = _G._ChinonKill or {}
_G._ChinonKill[PLACE_ID] = function()
    if hbConn then hbConn:Disconnect(); hbConn = nil end
    for _, hl in pairs(highlights) do pcall(function() hl:Destroy() end) end
    highlights = {}
    for _, d in pairs(drawings) do pcall(function() d:Remove() end) end
    drawings = {}
    for _, dot in pairs(radarDots) do pcall(function() dot:Remove() end) end
    radarDots = {}
    if radarBg then pcall(function() radarBg:Remove() end); radarBg = nil end
    if radarBorder then pcall(function() radarBorder:Remove() end); radarBorder = nil end
    if fovCircle then pcall(function() fovCircle:Remove() end); fovCircle = nil end
    pcall(function() Gui:Destroy() end)
    if _G._ChinonTWW_OpenMenu then _G._ChinonTWW_OpenMenu = nil end
    print("[CHINON TWW] killed.")
end

-- Garante menu aberto ao carregar pelo Hub
Main.Visible = true
if not hasDrawing then
    warn("[CHINON TWW] Drawing nao disponivel neste executor; ESP/Radar/FOV desativados, menu continua ativo.")
end
print("[CHINON TWW] v7 carregado. Menu aberto (RightControl alterna, HUB reabre o loader).")
