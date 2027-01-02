-- language: Lua, file: the_wild_west.lua, target: Roblox executores
-- CHINON HUB TWW v15.1 — UI reorganizada + Evento Natal + Silent Aim + Character + Menu garantido

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")

-- ===== CORRECAO #5: WaitForChild sem timeout para garantir PlayerGui =====
local LP = Players.LocalPlayer or Players:WaitForChild("LocalPlayer")
local playerGui = LP:WaitForChild("PlayerGui")
if not playerGui then
    warn("[TWW] PlayerGui nao encontrada — abortando")
    return
end

local PLACE_ID = game.PlaceId
local ENV = (type(getgenv) == "function" and getgenv()) or _G

if ENV._ChinonTWW_Loaded then
    if ENV._ChinonTWW_ShowUI then pcall(ENV._ChinonTWW_ShowUI, true) end
    return
end
ENV._ChinonTWW_Loaded = true

local clonefunction = clonefunction or function(f) return f end
local newcclosure = newcclosure or clonefunction
local hookfunction = hookfunction or (hookmetamethod and function(f, h) return f end)
local restorefunction = restorefunction

-- ============================================================
-- CONFIG
-- ============================================================
local Config = {
    -- ESP · Entidades
    ESP_Players = false, ESP_NPC = false, ESP_NPCAI = false, ESP_Animals = false,
    ESP_Legendary = false, ESP_Thunder = false, ESP_Horse = false, ESP_NormalAnimal = false,
    -- ESP · Evento Natal
    ESP_Event = false, ESP_EventElf = true, ESP_EventKrampus = true, ESP_EventPolarBear = true,
    -- ESP · Itens
    ESP_Ores = false, ESP_Loot = false, ESP_Money = false, ESP_Bounty = false, ESP_Props = false,
    -- ESP · Visual
    ESP_Chams = false, ESP_Box = false, ESP_BoxFill = false, ESP_HeadCircle = false,
    ESP_HeadPoint = false, ESP_Bones = false, ESP_Tracers = false, ESP_HealthBar = false,
    ESP_Health = false, ESP_Distance = false, ESP_Nametag = false,
    -- ESP · Limites
    MaxPlayerDist = 1000, MaxNPCDist = 1000, MaxAnimalDist = 1500, MaxOreDist = 800, MaxLootDist = 800,
    -- Aimbot
    AimbotEnabled = false, AimbotKey = "MouseButton2", AimbotHitPart = "Head",
    AimbotSmooth = 1, AimbotFOV = 200, AimbotMaxDist = 500, ShowFOV = false,
    AimbotVisibleOnly = false, AimbotIgnoreDead = true, AimbotExcludeFriends = true,
    AimbotRecoilControl = false, AimbotPlayers = true, AimbotNPC = false,
    AimbotHostileNPCOnly = false, AimbotAnimals = false, AimbotEvent = true,
    -- Silent Aim
    SilentAim = false, SilentAimFOV = 300, SilentAimWallcheck = false,
    SilentAimPlayers = true, SilentAimNPC = true, SilentAimAnimals = true, SilentAimEvent = true,
    -- Character
    InfiniteStamina = false, NoRagdoll = false, NoFallDamage = false,
    AntiFling = false, FastRun = false, SemiGod = false,
    -- Misc
    Fullbright = false, NoFog = false,
    InfiniteAmmo = false, InstantReload = false, NoRecoil = false,
    NoSpread = false, NoFireRateDelay = false, AimAssist = false,
    -- Auto Mine
    AutoMine = false, AutoMineMode = "pathfind", AutoMineRadius = 500,
    -- Radar
    RadarEnabled = false, RadarSize = 150, RadarRange = 300,
}

local TwwUI = {}
local Connections = {}
local Drawings = {}
local Highlights = {}
local SilentAimOldInit = nil
local SilentAimHookActive = false
local StaminaConn = nil
local FlingConn = nil

local function Track(conn)
    table.insert(Connections, conn)
    return conn
end

-- ============================================================
-- REFERENCIAS DO JOGO
-- ============================================================
local we = Workspace:FindFirstChild("WORKSPACE_Entities")
local AnimalsFolder = we and we:FindFirstChild("Animals")
local NPCsFolder = we and we:FindFirstChild("NPCs")
local PlayersFolder = we and we:FindFirstChild("Players")

local Utils = nil
local ProjectileHandler = nil

local okUtils, resUtils = pcall(function() return require(RS.Modules.Utils.Utils) end)
if okUtils then Utils = resUtils end

local okPH, resPH = pcall(function() return require(RS.SharedModules.World.ProjectileHandler) end)
if okPH then ProjectileHandler = resPH end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

-- ============================================================
-- EVENTO NATAL
-- ============================================================
local EVENT_KEYWORDS = {
    Elf = { "elf", "elfo", "elfos", "santa_elf" },
    Krampus = { "krampus", "kram" },
    PolarBear = { "polar", "bear", "urso", "ursinho", "ice_bear", "snow_bear" },
}

local function MatchesKeywords(name, list)
    local lower = name:lower()
    for _, kw in ipairs(list) do
        if lower:find(kw, 1, true) then return true end
    end
    return false
end

local function GetEventType(char)
    if not char then return nil end
    local n = char.Name
    if MatchesKeywords(n, EVENT_KEYWORDS.Krampus) then return "Krampus" end
    if MatchesKeywords(n, EVENT_KEYWORDS.PolarBear) then return "PolarBear" end
    if MatchesKeywords(n, EVENT_KEYWORDS.Elf) then return "Elf" end
    for _, d in ipairs(char:GetDescendants()) do
        if d:IsA("Humanoid") or d:IsA("StringValue") then
            if MatchesKeywords(d.Name, EVENT_KEYWORDS.Krampus) then return "Krampus" end
            if MatchesKeywords(d.Name, EVENT_KEYWORDS.PolarBear) then return "PolarBear" end
            if MatchesKeywords(d.Name, EVENT_KEYWORDS.Elf) then return "Elf" end
        end
    end
    return nil
end

-- ============================================================
-- UTIL: VISIBILIDADE + TARGET
-- ============================================================
local function GetLocalChar()
    if not we then return nil end
    return we:FindFirstChild(LP.Name, true)
end

local function IsPartVisible(part, origin)
    if not part or not Utils then return false end
    local char = GetLocalChar()
    if not char then return false end
    local ignoreList
    local ok = pcall(function() ignoreList = rawget(Utils, "GetIgnoreList")({}) end)
    if not ok or not ignoreList then return false end
    rayParams.FilterDescendantsInstances = ignoreList
    local dir = part.Position - origin
    local result = Workspace:Raycast(origin, dir, rayParams)
    if not result then return true end
    return result.Instance:IsDescendantOf(part.Parent)
end

local function IsValidTarget(char)
    if not char or not char:IsA("Model") then return false end
    if char.Name == LP.Name then return false end
    if char:FindFirstChild("Owner") and char.Owner.Value == LP then return false end
    if char:FindFirstChildOfClass("ForceField") then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    return true
end

local function CollectTargets(includeEvent)
    local list = {}
    if not we then return list end
    if Config.SilentAimPlayers and PlayersFolder then
        for _, char in ipairs(PlayersFolder:GetChildren()) do
            if IsValidTarget(char) then table.insert(list, char) end
        end
    end
    if Config.SilentAimAnimals and AnimalsFolder then
        for _, char in ipairs(AnimalsFolder:GetChildren()) do
            if IsValidTarget(char) then table.insert(list, char) end
        end
    end
    if Config.SilentAimNPC and NPCsFolder then
        for _, group in ipairs(NPCsFolder:GetChildren()) do
            if group.ClassName == "Model" and group:FindFirstChildOfClass("Humanoid") then
                if IsValidTarget(group) then table.insert(list, group) end
            else
                for _, char in ipairs(group:GetChildren()) do
                    if char.ClassName == "Model" and char:FindFirstChildOfClass("Humanoid") then
                        if IsValidTarget(char) then table.insert(list, char) end
                    end
                end
            end
        end
    end
    if includeEvent and Config.ESP_Event then
        for _, inst in ipairs(Workspace:GetDescendants()) do
            if inst:IsA("Model") and inst:FindFirstChildOfClass("Humanoid") and inst ~= LP.Character then
                if GetEventType(inst) then
                    if IsValidTarget(inst) then table.insert(list, inst) end
                end
            end
        end
    end
    return list
end

local function GetTargetPart(char)
    return char:FindFirstChild("Head") or char.PrimaryPart or char:FindFirstChild("HumanoidRootPart")
end

local function FindSilentAimTarget(origin)
    if not Config.SilentAim then return nil end
    local cam = Workspace.CurrentCamera
    if not cam then return nil end
    local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled and not UIS.MouseEnabled
    local center = isMobile and Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2) or UIS:GetMouseLocation()
    local bestPart, bestDist = nil, Config.SilentAimFOV

    for _, char in ipairs(CollectTargets(Config.SilentAimEvent)) do
        local part = GetTargetPart(char)
        if part then
            local pos, onScreen = cam:WorldToViewportPoint(part.Position)
            if onScreen then
                if Config.SilentAimWallcheck then
                    local vis = IsPartVisible(part, origin)
                    if not vis then
                        local alt = char.PrimaryPart or char:FindFirstChild("HumanoidRootPart")
                        if alt then vis = IsPartVisible(alt, origin) end
                        if not vis then continue end
                    end
                end
                local d = (Vector2.new(pos.X, pos.Y) - center).Magnitude
                if d < bestDist then bestDist = d; bestPart = part end
            end
        end
    end
    return bestPart
end

-- ============================================================
-- SILENT AIM HOOK
-- ============================================================
local function InstallSilentAimHook()
    if SilentAimHookActive or not ProjectileHandler then return false end
    local rawInit = rawget(ProjectileHandler, "InitProjectiles")
    if type(rawInit) ~= "function" then return false end

    local old
    old = clonefunction(hookfunction(rawInit, newcclosure(function(self, projectileType, projData, args, ...)
        if projectileType == "GunProjectile" and Config.SilentAim then
            local origin = args and rawget(args, "origin")
            if origin then
                local targetPart = FindSilentAimTarget(origin)
                if targetPart then
                    rawset(args, "accuracy", 1)
                    local projPower = rawget(projData, "ProjectilePower") or 100
                    local time = (origin - targetPart.Position).Magnitude / projPower
                    local predicted = targetPart.Position
                        + targetPart.AssemblyLinearVelocity * time
                        + Vector3.new(0, 32, 0) * 0.5 * (time ^ 2)
                    rawset(args, "direction", (predicted - origin).Unit)
                    return old(self, projectileType, projData, args, ...)
                end
            end
        end
        return old(self, projectileType, projData, args, ...)
    end)))
    SilentAimOldInit = old
    SilentAimHookActive = true
    return true
end

local function RemoveSilentAimHook()
    if not SilentAimHookActive then return end
    if restorefunction and SilentAimOldInit and ProjectileHandler then
        pcall(function() restorefunction(rawget(ProjectileHandler, "InitProjectiles"), SilentAimOldInit) end)
    end
    SilentAimHookActive = false
    SilentAimOldInit = nil
end

-- ============================================================
-- CHARACTER MODULE
-- ============================================================
local originalWalkSpeed = nil
local originalHipHeight = nil

local function ApplyCharacterState()
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end

    if Config.FastRun then
        if hum.WalkSpeed < 32 then hum.WalkSpeed = 32 end
    elseif Config.InfiniteStamina then
        if hum.WalkSpeed < 22 then hum.WalkSpeed = 22 end
    else
        if originalWalkSpeed and hum.WalkSpeed > originalWalkSpeed + 2 then
            hum.WalkSpeed = originalWalkSpeed
        end
    end

    if Config.NoRagdoll then
        if hum.PlatformStand then hum.PlatformStand = false end
        hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
    else
        hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
    end

    if Config.NoFallDamage then
        if char:FindFirstChild("FallDamage") then char.FallDamage:Destroy() end
    end
end

local function RefreshOriginalStats()
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        originalWalkSpeed = hum.WalkSpeed
        originalHipHeight = hum.HipHeight
    end
end

local function InstallCharacterHooks()
    if StaminaConn then return end
    StaminaConn = RunService.Heartbeat:Connect(function()
        if not (Config.InfiniteStamina or Config.FastRun or Config.NoRagdoll or Config.NoFallDamage or Config.SemiGod or Config.AntiFling) then return end
        pcall(ApplyCharacterState)
        if Config.SemiGod then
            local char = LP.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 and hum.Health < hum.MaxHealth then
                    hum.Health = hum.MaxHealth
                end
            end
        end
        if Config.AntiFling then
            local char = LP.Character
            if char then
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local v = hrp.AssemblyLinearVelocity
                    if v.Magnitude > 200 then
                        hrp.AssemblyLinearVelocity = Vector3.new(0, v.Y, 0)
                    end
                end
            end
        end
    end)
    table.insert(Connections, StaminaConn)

    Track(LP.CharacterAdded:Connect(function()
        task.wait(0.2)
        RefreshOriginalStats()
        ApplyCharacterState()
    end))
end

-- ============================================================
-- LIGHTING
-- ============================================================
local originalLighting = {
    Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
    Brightness = Lighting.Brightness, FogEnd = Lighting.FogEnd,
    FogStart = Lighting.FogStart, FogColor = Lighting.FogColor,
}

local function ApplyLighting(restore)
    if restore then
        Lighting.Ambient = originalLighting.Ambient
        Lighting.OutdoorAmbient = originalLighting.OutdoorAmbient
        Lighting.Brightness = originalLighting.Brightness
        Lighting.FogEnd = originalLighting.FogEnd
        Lighting.FogStart = originalLighting.FogStart
        Lighting.FogColor = originalLighting.FogColor
        return
    end
    if Config.Fullbright then
        Lighting.Ambient = Color3.fromRGB(178, 178, 178)
        Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        Lighting.Brightness = 2
    else
        Lighting.Ambient = originalLighting.Ambient
        Lighting.OutdoorAmbient = originalLighting.OutdoorAmbient
        Lighting.Brightness = originalLighting.Brightness
    end
    if Config.NoFog then
        Lighting.FogEnd = 1e6; Lighting.FogStart = 1e6
    else
        Lighting.FogEnd = originalLighting.FogEnd; Lighting.FogStart = originalLighting.FogStart
    end
end

-- ============================================================
-- ESP / DRAWINGS
-- ============================================================
local function GetCharacterRoot(plrOrModel)
    local char = (plrOrModel.Character or plrOrModel)
    if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    return hrp, hum, char
end

local function CreateDrawing(class, props, parentTable)
    if not Drawing then return nil end
    local ok, obj = pcall(function()
        local d = Drawing.new(class)
        for k, v in pairs(props) do d[k] = v end
        return d
    end)
    if ok and obj then
        if parentTable then table.insert(parentTable, obj) end
        return obj
    end
    return nil
end

local function CleanupDrawings()
    for _, d in pairs(Drawings) do pcall(function() d:Remove() end) end
    Drawings = {}
end

local function CleanupHighlights()
    for _, h in pairs(Highlights) do pcall(function() h:Destroy() end) end
    Highlights = {}
end

local function CreateHighlight(model, color)
    if not model then return end
    local hl = Instance.new("Highlight")
    hl.Adornee = model; hl.FillColor = color; hl.FillTransparency = 0.5
    hl.OutlineColor = Color3.fromRGB(255, 255, 255); hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop; hl.Parent = model
    table.insert(Highlights, hl)
end

local function EventColor(eventType)
    if eventType == "Krampus" then return Color3.fromRGB(180, 20, 20) end
    if eventType == "PolarBear" then return Color3.fromRGB(180, 230, 255) end
    if eventType == "Elf" then return Color3.fromRGB(60, 220, 100) end
    return Color3.fromRGB(255, 255, 255)
end

local function ProcessESP()
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local myHRP = GetCharacterRoot(LP)
    if not myHRP then return end
    local myPos = myHRP.Position

    CleanupDrawings()
    CleanupHighlights()

    local entities = {}

    if Config.ESP_Players then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP then
                local hrp, hum, char = GetCharacterRoot(plr)
                if hrp and hum and hum.Health > 0 then
                    local dist = (myPos - hrp.Position).Magnitude
                    if dist <= Config.MaxPlayerDist then
                        table.insert(entities, { model = char, hrp = hrp, hum = hum, name = plr.Name, dist = dist, kind = "Player", color = Color3.fromRGB(255, 80, 80) })
                    end
                end
            end
        end
    end

    if Config.ESP_NPC or Config.ESP_NPCAI or Config.ESP_Animals then
        if NPCsFolder then
            for _, group in ipairs(NPCsFolder:GetChildren()) do
                local candidates = {}
                if group.ClassName == "Model" and group:FindFirstChildOfClass("Humanoid") then
                    candidates = { group }
                else
                    for _, c in ipairs(group:GetChildren()) do
                        if c.ClassName == "Model" and c:FindFirstChildOfClass("Humanoid") then table.insert(candidates, c) end
                    end
                end
                for _, char in ipairs(candidates) do
                    local hrp = char:FindFirstChild("HumanoidRootPart")
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hrp and hum and hum.Health > 0 then
                        local dist = (myPos - hrp.Position).Magnitude
                        if (Config.ESP_NPC or Config.ESP_NPCAI) and dist <= Config.MaxNPCDist then
                            table.insert(entities, { model = char, hrp = hrp, hum = hum, name = char.Name, dist = dist, kind = "NPC", color = Color3.fromRGB(255, 170, 50) })
                        end
                    end
                end
            end
        end
        if Config.ESP_Animals and AnimalsFolder then
            for _, char in ipairs(AnimalsFolder:GetChildren()) do
                if char:IsA("Model") then
                    local hrp = char:FindFirstChild("HumanoidRootPart")
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hrp and hum and hum.Health > 0 then
                        local dist = (myPos - hrp.Position).Magnitude
                        if dist <= Config.MaxAnimalDist then
                            table.insert(entities, { model = char, hrp = hrp, hum = hum, name = char.Name, dist = dist, kind = "Animal", color = Color3.fromRGB(80, 255, 120) })
                        end
                    end
                end
            end
        end
    end

    if Config.ESP_Event then
        for _, inst in ipairs(Workspace:GetDescendants()) do
            if inst:IsA("Model") and inst ~= LP.Character then
                local hum = inst:FindFirstChildOfClass("Humanoid")
                local hrp = inst:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 then
                    local evType = GetEventType(inst)
                    if evType then
                        local allowed = false
                        if evType == "Elf" and Config.ESP_EventElf then allowed = true end
                        if evType == "Krampus" and Config.ESP_EventKrampus then allowed = true end
                        if evType == "PolarBear" and Config.ESP_EventPolarBear then allowed = true end
                        if allowed then
                            local dist = (myPos - hrp.Position).Magnitude
                            table.insert(entities, {
                                model = inst, hrp = hrp, hum = hum,
                                name = evType, dist = dist, kind = "Event:" .. evType,
                                color = EventColor(evType),
                            })
                        end
                    end
                end
            end
        end
    end

    for _, e in ipairs(entities) do
        if Config.ESP_Chams and e.model then CreateHighlight(e.model, e.color) end
        local head = e.model and e.model:FindFirstChild("Head") or e.hrp
        local headVec, onScreen = cam:WorldToViewportPoint(head.Position)
        if onScreen then
            local dist = math.floor(e.dist)
            local boxHeight = math.clamp(1800 / math.max(dist, 1), 20, 300)
            local boxWidth = boxHeight * 0.45

            if Config.ESP_Box then
                CreateDrawing("Square", {
                    Size = Vector2.new(boxWidth, boxHeight),
                    Position = Vector2.new(headVec.X - boxWidth / 2, headVec.Y),
                    Color = e.color, Thickness = 1.5, Visible = true
                }, Drawings)
            end
            if Config.ESP_BoxFill then
                CreateDrawing("Square", {
                    Size = Vector2.new(boxWidth, boxHeight),
                    Position = Vector2.new(headVec.X - boxWidth / 2, headVec.Y),
                    Color = e.color, Thickness = 1, Filled = true, Visible = true
                }, Drawings)
            end
            if Config.ESP_HeadCircle then
                CreateDrawing("Circle", {
                    Position = Vector2.new(headVec.X, headVec.Y), Radius = 6,
                    Color = e.color, Thickness = 1.5, Visible = true
                }, Drawings)
            end
            if Config.ESP_HeadPoint then
                CreateDrawing("Circle", {
                    Position = Vector2.new(headVec.X, headVec.Y), Radius = 2,
                    Color = Color3.fromRGB(255, 255, 255), Filled = true, Visible = true
                }, Drawings)
            end
            if Config.ESP_Tracers then
                CreateDrawing("Line", {
                    From = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y),
                    To = Vector2.new(headVec.X, headVec.Y),
                    Color = e.color, Thickness = 1.5, Visible = true
                }, Drawings)
            end
            if Config.ESP_HealthBar then
                local hpPct = math.clamp(e.hum.Health / math.max(e.hum.MaxHealth, 1), 0, 1)
                CreateDrawing("Line", {
                    From = Vector2.new(headVec.X - boxWidth / 2 - 6, headVec.Y),
                    To = Vector2.new(headVec.X - boxWidth / 2 - 6, headVec.Y + boxHeight),
                    Color = Color3.fromRGB(0, 0, 0), Thickness = 4, Visible = true
                }, Drawings)
                CreateDrawing("Line", {
                    From = Vector2.new(headVec.X - boxWidth / 2 - 6, headVec.Y + boxHeight * (1 - hpPct)),
                    To = Vector2.new(headVec.X - boxWidth / 2 - 6, headVec.Y + boxHeight),
                    Color = Color3.fromRGB(0, 255, 0), Thickness = 3, Visible = true
                }, Drawings)
            end
            if Config.ESP_Health then
                CreateDrawing("Text", {
                    Position = Vector2.new(headVec.X, headVec.Y - 15),
                    Text = string.format("%d HP", math.floor(e.hum.Health)),
                    Size = 13, Color = Color3.fromRGB(255, 255, 255), Center = true, Visible = true
                }, Drawings)
            end
            if Config.ESP_Distance then
                CreateDrawing("Text", {
                    Position = Vector2.new(headVec.X, headVec.Y + boxHeight + 4),
                    Text = string.format("[%s] %dm", e.kind, dist),
                    Size = 13, Color = Color3.fromRGB(255, 255, 255), Center = true, Visible = true
                }, Drawings)
            end
            if Config.ESP_Nametag then
                CreateDrawing("Text", {
                    Position = Vector2.new(headVec.X, headVec.Y + boxHeight + 20),
                    Text = e.name,
                    Size = 12, Color = e.color, Center = true, Visible = true
                }, Drawings)
            end
        end
    end

    if Config.RadarEnabled then
        local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
        CreateDrawing("Circle", {
            Position = center, Radius = Config.RadarSize / 2,
            Color = Color3.fromRGB(230, 45, 55), Thickness = 1, Filled = false, Visible = true
        }, Drawings)
        local scale = (Config.RadarSize / 2) / math.max(Config.RadarRange, 1)
        for _, e in ipairs(entities) do
            local rel = e.hrp.Position - myPos
            local vp = Vector2.new(center.X + rel.X * scale, center.Y + rel.Z * scale)
            if (vp - center).Magnitude <= Config.RadarSize / 2 then
                CreateDrawing("Circle", { Position = vp, Radius = 3, Color = e.color, Filled = true, Visible = true }, Drawings)
            end
        end
    end

    if Config.SilentAim or (Config.AimbotEnabled and Config.ShowFOV) then
        local fov = Config.SilentAim and Config.SilentAimFOV or Config.AimbotFOV
        local isMobile = UIS.TouchEnabled and not UIS.KeyboardEnabled and not UIS.MouseEnabled
        local center = isMobile and Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2) or UIS:GetMouseLocation()
        CreateDrawing("Circle", {
            Position = center, Radius = fov, Color = Color3.fromRGB(255, 255, 255),
            Thickness = 1, Filled = false, Visible = true
        }, Drawings)
    end
end

-- ============================================================
-- AIMBOT
-- ============================================================
local function ProcessAimbot(dt)
    if not Config.AimbotEnabled then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local key = Config.AimbotKey
    local keyDown = false
    if key == "MouseButton2" then keyDown = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    elseif key == "MouseButton1" then keyDown = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
    elseif key == "E" then keyDown = UIS:IsKeyDown(Enum.KeyCode.E)
    elseif key == "Q" then keyDown = UIS:IsKeyDown(Enum.KeyCode.Q)
    elseif key == "Shift" then keyDown = UIS:IsKeyDown(Enum.KeyCode.LeftShift) end
    if not keyDown then return end

    local myHRP = GetCharacterRoot(LP)
    if not myHRP then return end
    local myPos = myHRP.Position
    local screenCenter = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
    local bestPart, bestDist = nil, Config.AimbotFOV / 2

    local function checkChar(char)
        local hum = char:FindFirstChildOfClass("Humanoid")
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if not hum or hum.Health <= 0 or not hrp then return end
        local part = char:FindFirstChild(Config.AimbotHitPart) or hrp
        local pos = part.Position
        if (myPos - pos).Magnitude > Config.AimbotMaxDist then return end
        local onScreen, vp = cam:WorldToViewportPoint(pos)
        if not onScreen then return end
        local d = (Vector2.new(vp.X, vp.Y) - screenCenter).Magnitude
        if d < bestDist then bestDist = d; bestPart = part end
    end

    if Config.AimbotPlayers then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and plr.Character then checkChar(plr.Character) end
        end
    end
    if Config.AimbotNPC and NPCsFolder then
        for _, g in ipairs(NPCsFolder:GetChildren()) do
            if g.ClassName == "Model" then checkChar(g) end
            for _, c in ipairs(g:GetChildren()) do if c.ClassName == "Model" then checkChar(c) end end
        end
    end
    if Config.AimbotAnimals and AnimalsFolder then
        for _, c in ipairs(AnimalsFolder:GetChildren()) do if c:IsA("Model") then checkChar(c) end end
    end
    if Config.AimbotEvent then
        for _, inst in ipairs(Workspace:GetDescendants()) do
            if inst:IsA("Model") and GetEventType(inst) then checkChar(inst) end
        end
    end

    if bestPart then
        local camPos = cam.CFrame.Position
        local dir = (bestPart.Position - camPos).Unit
        local cf = CFrame.new(camPos, camPos + dir)
        local smooth = math.max(Config.AimbotSmooth, 0.01)
        cam.CFrame = cam.CFrame:Lerp(cf, math.clamp(1 / (smooth * 10), 0, 1))
    end
end

-- ============================================================
-- LOOP PRINCIPAL
-- ============================================================
local renderConn
local function StartLoops()
    if renderConn then renderConn:Disconnect() end
    renderConn = RunService.RenderStepped:Connect(function(dt)
        pcall(function()
            local anyESP = Config.ESP_Players or Config.ESP_NPC or Config.ESP_NPCAI
                or Config.ESP_Animals or Config.ESP_Event or Config.ESP_Chams
                or Config.ESP_Box or Config.ESP_Tracers or Config.ESP_HealthBar
                or Config.ESP_Bones or Config.RadarEnabled or Config.ShowFOV
                or Config.ESP_HeadCircle or Config.ESP_HeadPoint or Config.ESP_Distance
                or Config.ESP_Nametag or Config.SilentAim
            if anyESP then ProcessESP() end
            ProcessAimbot(dt)
        end)
    end)
    table.insert(Connections, renderConn)
end

-- ============================================================
-- UI
-- ============================================================
local function BuildTwwUI()
    if TwwUI.gui and TwwUI.gui.Parent then TwwUI.gui:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name = "ChinonTWW_UI"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 71
    gui.Parent = playerGui
    gui.Enabled = false
    TwwUI.gui = gui

    local Main = Instance.new("Frame")
    Main.Size = UDim2.new(0, 760, 0, 560)
    Main.Position = UDim2.new(0.5, -380, 0.5, -280)
    Main.BackgroundColor3 = Color3.fromRGB(10, 10, 13)
    Main.BorderSizePixel = 0
    Main.Active = true
    Main.ClipsDescendants = true
    Main.Parent = gui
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
    TopBar.Size = UDim2.new(1, 0, 0, 56)
    TopBar.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
    TopBar.BorderSizePixel = 0
    TopBar.Active = true
    TopBar.Parent = Main
    Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 12)
    TopBar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragTarget = Main; dragStart = i.Position; dragOrigin = Main.Position
        end
    end)

    local Title = Instance.new("TextLabel")
    Title.Size = UDim2.new(0, 400, 0, 24); Title.Position = UDim2.new(0, 18, 0, 10)
    Title.BackgroundTransparency = 1; Title.Text = "THE WILD WEST · CONTROL"
    Title.TextColor3 = Color3.fromRGB(240, 240, 245); Title.Font = Enum.Font.GothamBlack; Title.TextSize = 17
    Title.TextXAlignment = Enum.TextXAlignment.Left; Title.Parent = TopBar

    local Sub = Instance.new("TextLabel")
    Sub.Size = UDim2.new(0, 400, 0, 14); Sub.Position = UDim2.new(0, 18, 0, 34)
    Sub.BackgroundTransparency = 1; Sub.Text = "CHINON HUB · v15.1"
    Sub.TextColor3 = Color3.fromRGB(230, 45, 55); Sub.Font = Enum.Font.GothamBold; Sub.TextSize = 9
    Sub.TextXAlignment = Enum.TextXAlignment.Left; Sub.Parent = TopBar

    local CloseBtn = Instance.new("TextButton")
    CloseBtn.Size = UDim2.new(0, 30, 0, 30); CloseBtn.Position = UDim2.new(1, -42, 0, 13)
    CloseBtn.BackgroundColor3 = Color3.fromRGB(190, 40, 45); CloseBtn.Text = "×"
    CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255); CloseBtn.Font = Enum.Font.GothamBlack; CloseBtn.TextSize = 17
    CloseBtn.AutoButtonColor = false; CloseBtn.Parent = TopBar
    Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 7)

    local KillBtn = Instance.new("TextButton")
    KillBtn.Size = UDim2.new(0, 30, 0, 30); KillBtn.Position = UDim2.new(1, -76, 0, 13)
    KillBtn.BackgroundColor3 = Color3.fromRGB(60, 30, 32); KillBtn.Text = "K"
    KillBtn.TextColor3 = Color3.fromRGB(240, 240, 245); KillBtn.Font = Enum.Font.GothamBlack; KillBtn.TextSize = 15
    KillBtn.AutoButtonColor = false; KillBtn.Parent = TopBar
    Instance.new("UICorner", KillBtn).CornerRadius = UDim.new(0, 7)

    local Sidebar = Instance.new("Frame")
    Sidebar.Size = UDim2.new(0, 136, 1, -56); Sidebar.Position = UDim2.new(0, 0, 0, 56)
    Sidebar.BackgroundColor3 = Color3.fromRGB(14, 14, 17); Sidebar.BorderSizePixel = 0; Sidebar.Parent = Main

    local tabs = {
        { key = "VISUAL", label = "ESP Visual" },
        { key = "TARGETS", label = "Entidades" },
        { key = "AIM", label = "Aimbot" },
        { key = "SILENT", label = "Silent Aim" },
        { key = "CHAR", label = "Character" },
        { key = "MISC", label = "Misc" },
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
        btn.Size = UDim2.new(1, -14, 0, 34); btn.Position = UDim2.new(0, 7, 0, 10 + (i - 1) * 40)
        btn.BackgroundColor3 = Color3.fromRGB(20, 20, 24); btn.Text = "  " .. tab.label
        btn.TextColor3 = Color3.fromRGB(200, 200, 210); btn.Font = Enum.Font.GothamBold; btn.TextSize = 11
        btn.TextXAlignment = Enum.TextXAlignment.Left; btn.AutoButtonColor = false; btn.Parent = Sidebar
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
        btn.MouseButton1Click:Connect(function() SelectTab(tab.key) end)
        tabButtons[tab.key] = btn

        local page = Instance.new("ScrollingFrame")
        page.Size = UDim2.new(1, -152, 1, -68); page.Position = UDim2.new(0, 142, 0, 60)
        page.BackgroundTransparency = 1; page.BorderSizePixel = 0; page.Visible = false
        page.ScrollBarThickness = 3; page.ScrollBarImageColor3 = Color3.fromRGB(230, 45, 55)
        page.CanvasSize = UDim2.new(0, 0, 0, 0); page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        page.Parent = Main
        pages[tab.key] = page
    end

    local function MakeSection(parent, title, order)
        local c = Instance.new("Frame")
        c.Size = UDim2.new(1, -16, 0, 40); c.Position = UDim2.new(0, 8, 0, 0)
        c.BackgroundColor3 = Color3.fromRGB(19, 19, 24); c.BorderSizePixel = 0
        c.AutomaticSize = Enum.AutomaticSize.Y; c.LayoutOrder = order or 0; c.Parent = parent
        Instance.new("UICorner", c).CornerRadius = UDim.new(0, 8)
        local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(40, 40, 48); s.Thickness = 1; s.Parent = c
        local head = Instance.new("Frame")
        head.Size = UDim2.new(1, 0, 0, 28); head.Position = UDim2.new(0, 0, 0, 0)
        head.BackgroundColor3 = Color3.fromRGB(23, 23, 29); head.BorderSizePixel = 0; head.Parent = c
        Instance.new("UICorner", head).CornerRadius = UDim.new(0, 8)
        local dot = Instance.new("Frame")
        dot.Size = UDim2.new(0, 6, 0, 6); dot.Position = UDim2.new(0, 12, 0, 11)
        dot.BackgroundColor3 = Color3.fromRGB(230, 45, 55); dot.BorderSizePixel = 0; dot.Parent = head
        Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
        local t = Instance.new("TextLabel")
        t.Size = UDim2.new(1, -28, 1, 0); t.Position = UDim2.new(0, 24, 0, 0)
        t.BackgroundTransparency = 1; t.Text = string.upper(title)
        t.TextColor3 = Color3.fromRGB(160, 160, 174); t.Font = Enum.Font.GothamBold; t.TextSize = 10
        t.TextXAlignment = Enum.TextXAlignment.Left; t.Parent = head
        local list = Instance.new("Frame")
        list.Size = UDim2.new(1, 0, 0, 0); list.Position = UDim2.new(0, 0, 0, 28)
        list.BackgroundTransparency = 1; list.AutomaticSize = Enum.AutomaticSize.Y; list.Parent = c
        local layout = Instance.new("UIListLayout")
        layout.SortOrder = Enum.SortOrder.LayoutOrder; layout.Padding = UDim.new(0, 4); layout.Parent = list
        return c, list
    end

    local function AddSwitch(list, label, getter, setter, order)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -16, 0, 30); row.Position = UDim2.new(0, 8, 0, 0)
        row.BackgroundTransparency = 1; row.LayoutOrder = order or 0; row.Parent = list
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -70, 1, 0); lbl.Position = UDim2.new(0, 4, 0, 0)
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

    local function AddSlider(list, label, min, max, getter, setter, order)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -16, 0, 44); row.BackgroundTransparency = 1
        row.LayoutOrder = order or 0; row.Parent = list
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -80, 0, 18); lbl.Position = UDim2.new(0, 4, 0, 2)
        lbl.BackgroundTransparency = 1; lbl.Text = label
        lbl.TextColor3 = Color3.fromRGB(230, 230, 236); lbl.Font = Enum.Font.Gotham; lbl.TextSize = 12
        lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = row
        local valLbl = Instance.new("TextLabel")
        valLbl.Size = UDim2.new(0, 70, 0, 18); valLbl.Position = UDim2.new(1, -76, 0, 2)
        valLbl.BackgroundTransparency = 1; valLbl.Text = tostring(math.floor(getter()))
        valLbl.TextColor3 = Color3.fromRGB(230, 45, 55); valLbl.Font = Enum.Font.GothamBold; valLbl.TextSize = 12
        valLbl.TextXAlignment = Enum.TextXAlignment.Right; valLbl.Parent = row
        local bar = Instance.new("Frame")
        bar.Size = UDim2.new(1, -12, 0, 6); bar.Position = UDim2.new(0, 4, 0, 26)
        bar.BackgroundColor3 = Color3.fromRGB(38, 38, 46); bar.BorderSizePixel = 0; bar.Parent = row
        Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
        local fill = Instance.new("Frame")
        fill.Size = UDim2.new(0, 0, 1, 0); fill.BackgroundColor3 = Color3.fromRGB(230, 45, 55)
        fill.BorderSizePixel = 0; fill.Parent = bar
        Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
        local function refresh()
            local v = math.clamp(getter(), min, max)
            fill.Size = UDim2.new((v - min) / (max - min), 0, 1, 0)
            valLbl.Text = tostring(math.floor(v))
        end
        refresh()
        local click = Instance.new("TextButton")
        click.Size = UDim2.new(1, 0, 0, 20); click.Position = UDim2.new(0, 0, 0, 20)
        click.BackgroundTransparency = 1; click.Text = ""; click.Parent = row
        local dragging = false
        local function updateFromInput(pos)
            local ratio = math.clamp((pos.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
            setter(min + ratio * (max - min)); refresh()
        end
        click.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                dragging = true; updateFromInput(i.Position)
            end
        end)
        Track(UIS.InputChanged:Connect(function(i)
            if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then updateFromInput(i.Position) end
        end))
        Track(UIS.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
        end))
    end

    local C = Config

    local visual = pages["VISUAL"]
    local vs, vl = MakeSection(visual, "Elementos de ESP", 1)
    AddSwitch(vl, "Chams (Highlight)", function() return C.ESP_Chams end, function(v) C.ESP_Chams = v end, 1)
    AddSwitch(vl, "Box", function() return C.ESP_Box end, function(v) C.ESP_Box = v end, 2)
    AddSwitch(vl, "Box Fill", function() return C.ESP_BoxFill end, function(v) C.ESP_BoxFill = v end, 3)
    AddSwitch(vl, "Head Circle", function() return C.ESP_HeadCircle end, function(v) C.ESP_HeadCircle = v end, 4)
    AddSwitch(vl, "Head Point", function() return C.ESP_HeadPoint end, function(v) C.ESP_HeadPoint = v end, 5)
    AddSwitch(vl, "Bones", function() return C.ESP_Bones end, function(v) C.ESP_Bones = v end, 6)
    AddSwitch(vl, "Tracers", function() return C.ESP_Tracers end, function(v) C.ESP_Tracers = v end, 7)
    AddSwitch(vl, "Health Bar", function() return C.ESP_HealthBar end, function(v) C.ESP_HealthBar = v end, 8)
    AddSwitch(vl, "Health Text", function() return C.ESP_Health end, function(v) C.ESP_Health = v end, 9)
    AddSwitch(vl, "Distance", function() return C.ESP_Distance end, function(v) C.ESP_Distance = v end, 10)
    AddSwitch(vl, "Nametag", function() return C.ESP_Nametag end, function(v) C.ESP_Nametag = v end, 11)

    local vs2, vl2 = MakeSection(visual, "Radar", 2)
    AddSwitch(vl2, "Radar Enabled", function() return C.RadarEnabled end, function(v) C.RadarEnabled = v end, 1)
    AddSlider(vl2, "Radar Size", 100, 300, function() return C.RadarSize end, function(v) C.RadarSize = v end, 2)
    AddSlider(vl2, "Radar Range", 100, 800, function() return C.RadarRange end, function(v) C.RadarRange = v end, 3)

    local targets = pages["TARGETS"]
    local ts, tl = MakeSection(targets, "Entidades", 1)
    AddSwitch(tl, "ESP Players", function() return C.ESP_Players end, function(v) C.ESP_Players = v end, 1)
    AddSwitch(tl, "ESP NPC", function() return C.ESP_NPC end, function(v) C.ESP_NPC = v end, 2)
    AddSwitch(tl, "ESP NPC IA (hostil)", function() return C.ESP_NPCAI end, function(v) C.ESP_NPCAI = v end, 3)
    AddSwitch(tl, "ESP Animals", function() return C.ESP_Animals end, function(v) C.ESP_Animals = v end, 4)

    local ts2, tl2 = MakeSection(targets, "Evento · Natal", 2)
    AddSwitch(tl2, "ESP Evento", function() return C.ESP_Event end, function(v) C.ESP_Event = v end, 1)
    AddSwitch(tl2, "  Elfos", function() return C.ESP_EventElf end, function(v) C.ESP_EventElf = v end, 2)
    AddSwitch(tl2, "  Krampus", function() return C.ESP_EventKrampus end, function(v) C.ESP_EventKrampus = v end, 3)
    AddSwitch(tl2, "  Urso Polar", function() return C.ESP_EventPolarBear end, function(v) C.ESP_EventPolarBear = v end, 4)

    local ts3, tl3 = MakeSection(targets, "Itens", 3)
    AddSwitch(tl3, "ESP Ores", function() return C.ESP_Ores end, function(v) C.ESP_Ores = v end, 1)
    AddSwitch(tl3, "ESP Loot", function() return C.ESP_Loot end, function(v) C.ESP_Loot = v end, 2)
    AddSwitch(tl3, "ESP Money", function() return C.ESP_Money end, function(v) C.ESP_Money = v end, 3)
    AddSwitch(tl3, "ESP Bounty", function() return C.ESP_Bounty end, function(v) C.ESP_Bounty = v end, 4)
    AddSwitch(tl3, "ESP Props", function() return C.ESP_Props end, function(v) C.ESP_Props = v end, 5)

    local ts4, tl4 = MakeSection(targets, "Limites de Distancia", 4)
    AddSlider(tl4, "Max Player Dist", 100, 2000, function() return C.MaxPlayerDist end, function(v) C.MaxPlayerDist = v end, 1)
    AddSlider(tl4, "Max NPC Dist", 100, 2000, function() return C.MaxNPCDist end, function(v) C.MaxNPCDist = v end, 2)
    AddSlider(tl4, "Max Animal Dist", 100, 3000, function() return C.MaxAnimalDist end, function(v) C.MaxAnimalDist = v end, 3)
    AddSlider(tl4, "Max Ore Dist", 100, 2000, function() return C.MaxOreDist end, function(v) C.MaxOreDist = v end, 4)
    AddSlider(tl4, "Max Loot Dist", 100, 2000, function() return C.MaxLootDist end, function(v) C.MaxLootDist = v end, 5)

    local aim = pages["AIM"]
    local as, al = MakeSection(aim, "Aimbot Geral", 1)
    AddSwitch(al, "Aimbot Enabled", function() return C.AimbotEnabled end, function(v) C.AimbotEnabled = v end, 1)
    AddSlider(al, "Smooth", 0, 10, function() return C.AimbotSmooth end, function(v) C.AimbotSmooth = v end, 2)
    AddSlider(al, "FOV", 50, 800, function() return C.AimbotFOV end, function(v) C.AimbotFOV = v end, 3)
    AddSlider(al, "Max Dist", 50, 1500, function() return C.AimbotMaxDist end, function(v) C.AimbotMaxDist = v end, 4)
    AddSwitch(al, "Show FOV Circle", function() return C.ShowFOV end, function(v) C.ShowFOV = v end, 5)
    AddSwitch(al, "Ignore Dead", function() return C.AimbotIgnoreDead end, function(v) C.AimbotIgnoreDead = v end, 6)

    local as2, al2 = MakeSection(aim, "Alvos", 2)
    AddSwitch(al2, "Target Players", function() return C.AimbotPlayers end, function(v) C.AimbotPlayers = v end, 1)
    AddSwitch(al2, "Target NPC", function() return C.AimbotNPC end, function(v) C.AimbotNPC = v end, 2)
    AddSwitch(al2, "Target Animals", function() return C.AimbotAnimals end, function(v) C.AimbotAnimals = v end, 3)
    AddSwitch(al2, "Target Evento Natal", function() return C.AimbotEvent end, function(v) C.AimbotEvent = v end, 4)

    local silent = pages["SILENT"]
    local ss, sl = MakeSection(silent, "Silent Aim", 1)
    AddSwitch(sl, "Silent Aim Enabled", function() return C.SilentAim end, function(v)
        C.SilentAim = v
        if v then InstallSilentAimHook() else RemoveSilentAimHook() end
    end, 1)
    AddSlider(sl, "FOV Size", 50, 800, function() return C.SilentAimFOV end, function(v) C.SilentAimFOV = v end, 2)
    AddSwitch(sl, "Wallcheck", function() return C.SilentAimWallcheck end, function(v) C.SilentAimWallcheck = v end, 3)

    local ss2, sl2 = MakeSection(silent, "Alvos", 2)
    AddSwitch(sl2, "Target Players", function() return C.SilentAimPlayers end, function(v) C.SilentAimPlayers = v end, 1)
    AddSwitch(sl2, "Target NPC", function() return C.SilentAimNPC end, function(v) C.SilentAimNPC = v end, 2)
    AddSwitch(sl2, "Target Animals", function() return C.SilentAimAnimals end, function(v) C.SilentAimAnimals = v end, 3)
    AddSwitch(sl2, "Target Evento Natal", function() return C.SilentAimEvent end, function(v) C.SilentAimEvent = v end, 4)

    local charPage = pages["CHAR"]
    local ch1, cl1 = MakeSection(charPage, "Movimento & Stamina", 1)
    AddSwitch(cl1, "Infinite Stamina", function() return C.InfiniteStamina end, function(v) C.InfiniteStamina = v; ApplyCharacterState() end, 1)
    AddSwitch(cl1, "Fast Run (32)", function() return C.FastRun end, function(v) C.FastRun = v; ApplyCharacterState() end, 2)
    AddSwitch(cl1, "No Ragdoll", function() return C.NoRagdoll end, function(v) C.NoRagdoll = v; ApplyCharacterState() end, 3)

    local ch2, cl2 = MakeSection(charPage, "Sobrevivencia", 2)
    AddSwitch(cl2, "No Fall Damage", function() return C.NoFallDamage end, function(v) C.NoFallDamage = v; ApplyCharacterState() end, 1)
    AddSwitch(cl2, "Anti-Fling", function() return C.AntiFling end, function(v) C.AntiFling = v end, 2)
    AddSwitch(cl2, "Semi-God (regen)", function() return C.SemiGod end, function(v) C.SemiGod = v end, 3)

    local misc = pages["MISC"]
    local ms, ml = MakeSection(misc, "Ambiente", 1)
    AddSwitch(ml, "Fullbright", function() return C.Fullbright end, function(v) C.Fullbright = v; ApplyLighting(false) end, 1)
    AddSwitch(ml, "No Fog", function() return C.NoFog end, function(v) C.NoFog = v; ApplyLighting(false) end, 2)

    local ms2, ml2 = MakeSection(misc, "Armas", 2)
    AddSwitch(ml2, "Infinite Ammo", function() return C.InfiniteAmmo end, function(v) C.InfiniteAmmo = v end, 1)
    AddSwitch(ml2, "Instant Reload", function() return C.InstantReload end, function(v) C.InstantReload = v end, 2)
    AddSwitch(ml2, "No Recoil", function() return C.NoRecoil end, function(v) C.NoRecoil = v end, 3)
    AddSwitch(ml2, "No Spread", function() return C.NoSpread end, function(v) C.NoSpread = v end, 4)
    AddSwitch(ml2, "No Fire Rate Delay", function() return C.NoFireRateDelay end, function(v) C.NoFireRateDelay = v end, 5)

    local ms3, ml3 = MakeSection(misc, "Auto Mine", 3)
    AddSwitch(ml3, "Auto Mine", function() return C.AutoMine end, function(v) C.AutoMine = v end, 1)
    AddSlider(ml3, "Radius", 100, 2000, function() return C.AutoMineRadius end, function(v) C.AutoMineRadius = v end, 2)

    SelectTab("VISUAL")

    CloseBtn.MouseButton1Click:Connect(function()
        gui.Enabled = false
        if ENV._ChinonHub_SwitchToHub then pcall(ENV._ChinonHub_SwitchToHub) end
    end)
    KillBtn.MouseButton1Click:Connect(function()
        if ENV._ChinonKill and ENV._ChinonKill[PLACE_ID] then pcall(ENV._ChinonKill[PLACE_ID]) end
    end)

    TwwUI.gui = gui; TwwUI.main = Main; TwwUI.tabs = tabButtons; TwwUI.pages = pages; TwwUI.selectTab = SelectTab
end

-- ============================================================
-- HOOKS PARA O HUB — CORRECAO #1, #2 e #3
-- ============================================================
ENV._ChinonTWW_ShowUI = function(v)
    if not TwwUI.gui or not TwwUI.gui.Parent then
        pcall(BuildTwwUI)
    end
    if TwwUI.gui then
        TwwUI.gui.Enabled = v and true or false
        if v then TwwUI.gui.DisplayOrder = 71 end
    end
end

ENV._ChinonTWW_HideUI = function()
    if TwwUI.gui then TwwUI.gui.Enabled = false end
end

ENV._ChinonTWW_SetVisible = function(v)
    if v then
        if not TwwUI.gui or not TwwUI.gui.Parent then
            pcall(BuildTwwUI)
        end
        if TwwUI.gui then TwwUI.gui.Enabled = true end
    else
        if TwwUI.gui then TwwUI.gui.Enabled = false end
    end
end

ENV._ChinonTWW_UI = function()
    return TwwUI.gui
end

-- Hotkey F1 / RightControl — abre/fecha o TWW independente do hub
Track(UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if input.KeyCode == Enum.KeyCode.F1 or input.KeyCode == Enum.KeyCode.RightControl then
        if TwwUI.gui then
            TwwUI.gui.Enabled = not TwwUI.gui.Enabled
        else
            pcall(BuildTwwUI)
            if TwwUI.gui then TwwUI.gui.Enabled = true end
        end
    end
end))

ENV._ChinonKill = ENV._ChinonKill or {}
ENV._ChinonKill[PLACE_ID] = function()
    for k, v in pairs(Config) do if type(v) == "boolean" then Config[k] = false end end
    RemoveSilentAimHook()
    for _, conn in pairs(Connections) do pcall(function() conn:Disconnect() end) end
    Connections = {}
    CleanupDrawings()
    CleanupHighlights()
    ApplyLighting(true)
    if TwwUI.gui then pcall(function() TwwUI.gui:Destroy() end); TwwUI.gui = nil end
    ENV._ChinonTWW_Loaded = nil
    ENV._ChinonTWW_ShowUI = nil
    ENV._ChinonTWW_HideUI = nil
    ENV._ChinonTWW_UI = nil
    ENV._ChinonTWW_SetVisible = nil
    ENV._ChinonKill[PLACE_ID] = nil
    print("[TWW] Kill executado.")
end

-- ============================================================
-- INIT — CORRECAO #4: BuildTwwUI garantido
-- ============================================================
pcall(BuildTwwUI)
StartLoops()
InstallCharacterHooks()
RefreshOriginalStats()
print("[TWW] Modulo v15.1 carregado — menu garantido + F1 hotkey.")
