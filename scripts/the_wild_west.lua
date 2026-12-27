-- language: Lua, file: scripts/the_wild_west.lua, target: The Wild West (2317712696)
-- CHINON TWW STANDALONE v12.0
-- Executa direto no The Wild West — sem loader, sem HttpGet, sem loadstring.
-- SetVisible não é mais dependência do hub: o painel é interno e independente.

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
local PathSvc    = game:GetService("PathfindingService")
local CoreGui    = game:GetService("CoreGui")
local LP         = Players.LocalPlayer
local Workspace  = game:GetService("Workspace")

local Entities     = Workspace:FindFirstChild("WORKSPACE_Entities")
local PlayersRoot  = Entities and Entities:FindFirstChild("Players")
local AnimalsRoot  = Entities and Entities:FindFirstChild("Animals")
local NPCRoot      = Entities and (Entities:FindFirstChild("NPC") or Entities:FindFirstChild("NPCs") or Entities:FindFirstChild("Mobs"))
local MiningRoot   = Workspace:FindFirstChild("WORKSPACE_Interactables")
    and Workspace.WORKSPACE_Interactables:FindFirstChild("Mining")
    and Workspace.WORKSPACE_Interactables.Mining:FindFirstChild("OreDeposits")
local GeometryRoot = Workspace:FindFirstChild("WORKSPACE_Geometry")

local active = true

local Config = {
    Language = "pt",
    ESP_Players = true, ESP_NPC = true, ESP_NPCAI = true, ESP_Animals = true,
    ESP_Legendary = true, ESP_Thunder = true, ESP_Horse = true, ESP_NormalAnimal = false,
    ESP_Ores = true, ESP_Loot = true, ESP_Money = true, ESP_Bounty = true,
    ESP_Props = true, ESP_Chams = true, ESP_Box = true, ESP_BoxFill = true,
    ESP_HeadCircle = true, ESP_HeadPoint = true, ESP_Bones = true, ESP_Tracers = true,
    TracerFrom = "Bottom", ESP_Health = true, ESP_Distance = true,
    ESP_HealthBar = true, ESP_HealthBarPos = "top", NoRagdoll = true,

    InfiniteStamina = false, NoFallDamage = false, InfiniteAmmo = false,
    InstantReload = false, NoRecoil = false, NoSpread = false, NoFireRateDelay = false,
    SilentAim = false, AimAssist = false,

    AutoMine = false, AutoMineMode = "pathfind", AutoMineRadius = 800,
    AutoMineOreTypes = { Copper = true, Zinc = true, Iron = true, Silver = true, Gold = true, Quartz = true, Coal = true, Limestone = true },
    AutoMineIgnorePickaxe = false, AutoMineHideEmpty = true,
    AutoMineMoveTimeout = 6.0, AutoMineTeleportCooldown = 0.5,

    Colors = {
        TeamColorEnabled = true,
        Outlaw = { R = 255, G = 46, B = 59 }, Officer = { R = 59, G = 130, B = 246 },
        Citizen = { R = 243, G = 244, B = 246 }, Doctor = { R = 34, G = 197, B = 94 },
        Hitman = { R = 75, G = 85, B = 99 }, PlayerDefault = { R = 255, G = 255, B = 255 },
        Legendary = { R = 255, G = 140, B = 0 }, Thunder = { R = 0, G = 255, B = 208 },
        NormalAnimal = { R = 156, G = 163, B = 175 }, Horse = { R = 232, G = 121, B = 249 },
        NPC = { R = 250, G = 204, B = 21 }, NPCAI = { R = 255, G = 82, B = 82 },
        Vendor = { R = 120, G = 180, B = 255 }, Ore = { R = 255, G = 215, B = 0 },
        Loot = { R = 56, G = 189, B = 248 }, Money = { R = 34, G = 197, B = 94 },
        Bounty = { R = 255, G = 165, B = 0 }, GoldBar = { R = 255, G = 200, B = 0 },
        Prop = { R = 255, G = 90, B = 20 }, ChamsFill = { R = 230, G = 45, B = 55 },
        Box = { R = 255, G = 255, B = 255 }, BoxFill = { R = 230, G = 45, B = 55 },
        Head = { R = 255, G = 80, B = 80 }, FOV = { R = 230, G = 45, B = 55 },
        Radar = { R = 230, G = 45, B = 55 }, RadarUser = { R = 50, G = 220, B = 255 },
        HealthHigh = { R = 34, G = 197, B = 94 }, HealthMid = { R = 250, G = 204, B = 21 },
        HealthLow = { R = 255, G = 60, B = 60 },
    },

    MaxPlayerDist = 700, MaxAnimalDist = 1600, MaxNPCDist = 900, MaxOreDist = 900,
    MaxLootDist = 600, MaxMoneyDist = 700, MaxBountyDist = 700, MaxPropDist = 700,
    LegendaryHPThresh = 600, ThunderParticle = "Strike2",
    Fullbright = true, NoFog = true, StreamMode = false,

    AimbotEnabled = false, AimbotKey = "MouseButton2", AimbotHitPart = "Head",
    AimbotSmooth = 5.0, AimbotFOV = 300, ShowFOV = true, AimbotMaxDist = 450,
    AimbotVisibleOnly = false, AimbotIgnoreDead = true, AimbotExcludeFriends = true,
    AimbotRecoilControl = false, AimbotPlayers = true, AimbotAnimals = false,
    AimbotNPC = true, AimbotHostileNPCOnly = true,

    RadarEnabled = true, RadarSize = 160, RadarRange = 320,
    RenderHz = 60, OreRefreshRate = 1.6, Friends = {},
}

local function rgb(c)
    if type(c) ~= "table" then return Color3.fromRGB(255, 255, 255) end
    return Color3.fromRGB(math.clamp(c.R or 255, 0, 255), math.clamp(c.G or 255, 0, 255), math.clamp(c.B or 255, 0, 255))
end

local function validNumber(v) return type(v) == "number" and v == v end
local function validVec3(v) return typeof(v) == "Vector3" and validNumber(v.X) and validNumber(v.Y) and validNumber(v.Z) end
local function validVec2(v) return typeof(v) == "Vector2" and validNumber(v.X) and validNumber(v.Y) end

local function safeBasePart(inst)
    if not inst or not inst.Parent then return nil end
    if inst:IsA("BasePart") then return inst end
    if inst:IsA("Model") then
        if inst.PrimaryPart and inst.PrimaryPart:IsA("BasePart") then return inst.PrimaryPart end
        local common = { "HumanoidRootPart", "UpperTorso", "Torso", "LowerTorso", "Head", "HRP", "Root", "Body", "RockOre", "Rock", "Main" }
        for _, name in ipairs(common) do
            local p = inst:FindFirstChild(name, true)
            if p and p:IsA("BasePart") then return p end
        end
        local hum = inst:FindFirstChildOfClass("Humanoid")
        if hum and hum.RootPart and hum.RootPart:IsA("BasePart") then return hum.RootPart end
        return inst:FindFirstChildWhichIsA("BasePart", true)
    end
    return nil
end

local function getPos(inst)
    local bp = safeBasePart(inst)
    if bp and validVec3(bp.Position) then return bp.Position end
    if inst and inst:IsA("Model") then
        local ok, cf = pcall(function() return inst:GetBoundingBox().Position end)
        if ok and validVec3(cf) then return cf end
    end
    return nil
end

local function scanTree(root, maxDepth, fn)
    if not root then return end
    local function rec(inst, depth)
        if depth > maxDepth then return end
        for _, c in ipairs(inst:GetChildren()) do
            fn(c)
            if c:IsA("Folder") or c:IsA("Model") then rec(c, depth + 1) end
        end
    end
    rec(root, 0)
end

local function getLocalRig()
    if PlayersRoot then
        local rig = PlayersRoot:FindFirstChild(LP.Name) or PlayersRoot:FindFirstChild(LP.DisplayName) or PlayersRoot:FindFirstChild(tostring(LP.UserId))
        if rig then return rig end
    end
    return LP.Character
end

local function MyPos()
    local rig = getLocalRig()
    local p = getPos(rig)
    return p or Vector3.new(0, 0, 0)
end

local function IsFriend(plr) return Config.Friends[plr.UserId] == true end

local origLighting = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness, FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart }
local function ApplyLighting(force)
    if Config.Fullbright then
        Lighting.Ambient = Color3.fromRGB(255, 255, 255); Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255); Lighting.Brightness = 2
    elseif force then
        Lighting.Ambient = origLighting.Ambient; Lighting.OutdoorAmbient = origLighting.OutdoorAmbient; Lighting.Brightness = origLighting.Brightness
    end
    if Config.NoFog then Lighting.FogEnd = 100000; Lighting.FogStart = 100000
    elseif force then Lighting.FogEnd = origLighting.FogEnd; Lighting.FogStart = origLighting.FogStart end
end
ApplyLighting(false)

task.spawn(function()
    while LP.Parent do
        task.wait(0.4)
        if active and (Config.Fullbright or Config.NoFog) then ApplyLighting(false) end
    end
end)

task.spawn(function()
    while LP.Parent do
        task.wait(0.25)
        if active and Config.InfiniteStamina then
            local char = LP.Character
            if char then
                pcall(function() char:SetAttribute("Stamina", 100) end)
                for _, d in ipairs(char:GetDescendants()) do
                    if d:IsA("NumberValue") or d:IsA("IntValue") then
                        local n = string.lower(d.Name)
                        if n:find("stamina") or n:find("energy") then pcall(function() d.Value = 100 end) end
                    end
                end
            end
        end
    end
end)

task.spawn(function()
    while LP.Parent do
        task.wait(0.1)
        if active and Config.NoFallDamage then
            local char = LP.Character
            if char then
                local root = char:FindFirstChild("HumanoidRootPart")
                if root then
                    local vel = root.AssemblyLinearVelocity
                    if validVec3(vel) and vel.Y < -60 then
                        pcall(function() root.AssemblyLinearVelocity = Vector3.new(vel.X, -10, vel.Z) end)
                    end
                end
            end
        end
    end
end)

local WEAPON_NAME_HINTS = { "gun", "rifle", "shotgun", "pistol", "revolver", "carbine", "lemat", "lynx", "mule", "winchester", "sawedoff", "peacekeeper", "cattleman", "spencer", "yellowboy", "army", "hammerless", "banjo", "holster", "loadoutitem" }
local function looksLikeWeapon(item)
    local ln = string.lower(item.Name)
    for _, kw in ipairs(WEAPON_NAME_HINTS) do if ln:find(kw, 1, true) then return true end end
    return item:IsA("Tool")
end

task.spawn(function()
    while LP.Parent do
        task.wait(0.12)
        if active and (Config.InfiniteAmmo or Config.InstantReload or Config.NoRecoil or Config.NoSpread or Config.NoFireRateDelay) then
            local containers = {}
            if LP.Character then table.insert(containers, LP.Character) end
            local bp = LP:FindFirstChild("Backpack")
            if bp then table.insert(containers, bp) end
            for _, cont in ipairs(containers) do
                for _, item in ipairs(cont:GetChildren()) do
                    if item:IsA("Tool") or item:IsA("Model") then
                        if looksLikeWeapon(item) then
                            if Config.InfiniteAmmo then pcall(function() item:SetAttribute("Ammo", 9999); item:SetAttribute("CurrentAmmo", 9999); item:SetAttribute("ReserveAmmo", 9999) end) end
                            if Config.InstantReload then pcall(function() item:SetAttribute("Reloading", false); item:SetAttribute("IsReloading", false) end) end
                            if Config.NoRecoil then pcall(function() item:SetAttribute("Recoil", 0); item:SetAttribute("RecoilX", 0); item:SetAttribute("RecoilY", 0); item:SetAttribute("Kick", 0) end) end
                            if Config.NoSpread then pcall(function() item:SetAttribute("Spread", 0); item:SetAttribute("Accuracy", 100) end) end
                            if Config.NoFireRateDelay then pcall(function() item:SetAttribute("FireRate", 0); item:SetAttribute("FireDelay", 0); item:SetAttribute("Cooldown", 0) end) end
                            for _, d in ipairs(item:GetDescendants()) do
                                if d:IsA("IntValue") or d:IsA("NumberValue") then
                                    local n = string.lower(d.Name)
                                    if Config.InfiniteAmmo and (n:find("ammo") or n:find("bullet") or n:find("clip") or n:find("mag") or n:find("reserve")) then pcall(function() d.Value = 9999 end) end
                                    if Config.NoRecoil and (n:find("recoil") or n:find("kick")) then pcall(function() d.Value = 0 end) end
                                    if Config.NoSpread and (n:find("spread") or n:find("accuracy")) then pcall(function() d.Value = 0 end) end
                                    if Config.NoFireRateDelay and (n:find("firerate") or n:find("fire_rate") or n:find("cooldown") or n:find("delay")) then pcall(function() d.Value = 0 end) end
                                elseif d:IsA("BoolValue") then
                                    local n = string.lower(d.Name)
                                    if Config.InstantReload and (n:find("reload") or n:find("loading")) then pcall(function() d.Value = false end) end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end)

local function ScreenPos(worldPos)
    local cam = Workspace.CurrentCamera
    if not cam or not validVec3(worldPos) then return Vector2.new(0, 0), false, 0 end
    local v, onScreen = cam:WorldToViewportPoint(worldPos)
    if not validVec3(v) then return Vector2.new(0, 0), false, 0 end
    local vp = cam.ViewportSize
    if not vp then return Vector2.new(0, 0), false, 0 end
    local z = validNumber(v.Z) and v.Z or 0
    local inBounds = z > 0 and v.X >= 0 and v.X <= vp.X and v.Y >= 0 and v.Y <= vp.Y
    return Vector2.new(v.X, v.Y), onScreen and inBounds, z
end

local function IsVisible(targetPos, rig)
    local cam = Workspace.CurrentCamera
    if not cam or not validVec3(targetPos) then return false end
    local origin = cam.CFrame.Position
    if not validVec3(origin) then return false end
    local dir = targetPos - origin
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local exclude = {}
    if LP.Character then table.insert(exclude, LP.Character) end
    if rig then table.insert(exclude, rig) end
    params.FilterDescendantsInstances = exclude
    local hit = Workspace:Raycast(origin, dir, params)
    if not hit then return true end
    if rig and hit.Instance and hit.Instance:IsDescendantOf(rig) then return true end
    return false
end

local function FindNearestTarget(maxDist)
    local cam = Workspace.CurrentCamera
    if not cam then return nil, nil end
    local my = MyPos()
    local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
    local best, bestPart, bestD = nil, nil, 1e9
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and not IsFriend(plr) then
            local rig = plr.Character
            if rig then
                local hum = rig:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    local part = rig:FindFirstChild("Head", true) or safeBasePart(rig)
                    if part and part:IsA("BasePart") and validVec3(part.Position) then
                        local dist3 = (part.Position - my).Magnitude
                        if dist3 <= maxDist then
                            local sp, on = ScreenPos(part.Position)
                            if on then
                                local d2 = (sp - center).Magnitude
                                if d2 < bestD then best, bestPart, bestD = rig, part, d2 end
                            end
                        end
                    end
                end
            end
        end
    end
    return best, bestPart
end

task.spawn(function()
    while LP.Parent do
        task.wait(0.1)
        if active and Config.SilentAim then
            local _, part = FindNearestTarget(Config.AimbotMaxDist)
            if part and part:IsA("BasePart") and validVec3(part.Position) then
                local cam = Workspace.CurrentCamera
                if cam then
                    local cur = cam.CFrame
                    cam.CFrame = cur:Lerp(CFrame.new(cur.Position, part.Position), 0.35)
                end
            end
        end
    end
end)

task.spawn(function()
    while LP.Parent do
        task.wait(0.05)
        if active and Config.AimAssist then
            local _, part = FindNearestTarget(Config.AimbotMaxDist)
            if part and part:IsA("BasePart") and validVec3(part.Position) then
                local cam = Workspace.CurrentCamera
                if cam then
                    local cur = cam.CFrame
                    cam.CFrame = cur:Lerp(CFrame.new(cur.Position, part.Position), 0.15)
                end
            end
        end
    end
end)

local function getRoleColorForPlayer(plr, rig)
    local C = Config.Colors
    if not C.TeamColorEnabled then return rgb(C.PlayerDefault), "Player" end
    if IsFriend(plr) then return rgb(C.Doctor), "Amigo" end
    local clues = {}
    pcall(function() if plr.Team then table.insert(clues, tostring(plr.Team.Name)) end end)
    if rig then
        pcall(function()
            for _, attr in ipairs({"Team", "Role", "Class", "Job", "Profession", "Faction", "Side", "Type"}) do
                local v = rig:GetAttribute(attr)
                if v ~= nil then table.insert(clues, tostring(v)) end
            end
            for _, boolAttr in ipairs({"IsOutlaw", "Outlaw", "IsLawman", "Lawman", "IsDoctor", "IsHitman", "Hitman", "Bandit"}) do
                if rig:GetAttribute(boolAttr) == true then table.insert(clues, boolAttr) end
            end
            for _, d in ipairs(rig:GetChildren()) do
                if d:IsA("StringValue") or d:IsA("ObjectValue") then
                    local n = string.lower(d.Name)
                    if n:find("team") or n:find("role") or n:find("class") or n:find("job") or n:find("prof") or n:find("faction") then
                        if d:IsA("StringValue") then table.insert(clues, tostring(d.Value))
                        elseif d.Value then table.insert(clues, tostring(d.Value.Name)) end
                    end
                end
            end
        end)
        pcall(function() for _, tag in ipairs(CS:GetTags(rig)) do table.insert(clues, tag) end end)
    end
    local combined = string.lower(table.concat(clues, " "))
    if combined:find("outlaw") or combined:find("bandit") or combined:find("criminal") or combined:find("robber") or combined:find("bandido") then return rgb(C.Outlaw), "Bandido" end
    if combined:find("lawman") or combined:find("officer") or combined:find("sheriff") or combined:find("deputy") or combined:find("police") or combined:find("oficial") or combined:find("xerife") then return rgb(C.Officer), "Oficial" end
    if combined:find("doctor") or combined:find("medic") or combined:find("healer") or combined:find("doutor") then return rgb(C.Doctor), "Doutor" end
    if combined:find("hitman") or combined:find("assassin") or combined:find("bounty") or combined:find("mercenary") or combined:find("pistoleiro") then return rgb(C.Hitman), "Hitman" end
    if combined:find("citizen") or combined:find("civilian") or combined:find("cidadao") then return rgb(C.Citizen), "Cidadao" end
    return rgb(C.PlayerDefault), "Cidadao"
end

local hasDrawing = false
do
    local ok, test = pcall(function() return Drawing.new("Text") end)
    if ok and test then hasDrawing = true; pcall(function() test:Remove() end) end
end

local function NewDrawing(class, props)
    if not hasDrawing then return nil end
    local ok, d = pcall(Drawing.new, class)
    if not ok or not d then return nil end
    for k, v in pairs(props or {}) do d[k] = v end
    return d
end

local drawings = {}
local highlights = {}

local function EnsureHighlight(model, color)
    if not active or not Config.ESP_Chams or not model or not model.Parent then return end
    local hl = highlights[model]
    if not hl then
        local ok, newHl = pcall(function()
            local h = Instance.new("Highlight")
            h.Name = "ChinonTWWESP"
            h.FillColor = color; h.OutlineColor = color
            h.FillTransparency = 0.72; h.OutlineTransparency = 0.05
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.Adornee = model; h.Parent = model
            return h
        end)
        if ok and newHl then highlights[model] = newHl end
    else
        hl.FillColor = color; hl.OutlineColor = color
    end
end

local function RemoveHighlight(model)
    local hl = highlights[model]
    if hl then pcall(function() hl:Destroy() end); highlights[model] = nil end
end

local PlayerModelCache, AnimalCache, NPCCache, OreCache, LootCache, MoneyCache, BountyCache, GoldBarCache, PropCache, ThunderCache = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}

local ANIMAL_KEYWORDS = { "bison", "bear", "wolf", "deer", "boar", "cougar", "coyote", "alligator", "crocodile", "snake", "elk", "moose", "fox", "buffalo", "vulture", "eagle", "rabbit", "beaver", "cow", "pig", "sheep", "goat", "chicken", "bull", "ram", "lizard", "scorpion", "armadillo", "panther", "jaguar", "tiger", "lion" }
local VENDOR_NAME_HINTS = { "shopkeeper", "vendor", "merchant", "store", "generalstore", "gunsmith", "blacksmith", "bartender", "banker", "teller", "stable", "horse", "postmaster", "mayor", "doctor", "saloon", "innkeeper", "trapper", "butcher", "tailor", "carpenter", "farmer", "miner" }
local COMBAT_NPC_HINTS = { "bandit", "outlaw", "enemy", "hostile", "soldier", "gunman", "shooter", "combat", "merc", "boss", "mob", "robber", "criminal", "sharpshooter", "general", "lawman", "sheriff", "deputy", "guard", "prison", "military", "bodyguard", "hitman" }

local function isAnimalName(name)
    local ln = string.lower(name)
    for _, kw in ipairs(ANIMAL_KEYWORDS) do if ln:find(kw, 1, true) then return true end end
    return false
end

local function isHorseModel(model)
    local ln = string.lower(model.Name)
    return ln:find("horse", 1, true) or ln:find("cavalo", 1, true) or ln:find("mustang", 1, true) or ln:find("stallion", 1, true) or model:GetAttribute("IsHorse") == true
end

local function hasVendorPrompt(model)
    local function rec(inst, depth)
        if depth > 4 then return false end
        for _, c in ipairs(inst:GetChildren()) do
            if c:IsA("ProximityPrompt") then
                local at = string.lower(tostring(c.ActionText or ""))
                local ot = string.lower(tostring(c.ObjectText or ""))
                if at:find("buy") or at:find("shop") or at:find("talk") or at:find("comprar") or at:find("loja") or at:find("falar") or at:find("open") or at:find("trade")
                    or ot:find("shop") or ot:find("store") or ot:find("loja") or ot:find("vendor") or ot:find("merchant") or ot:find("blacksmith") or ot:find("gunsmith") then
                    return true
                end
            end
            if c:IsA("Folder") or c:IsA("Model") or c:IsA("BasePart") then if rec(c, depth + 1) then return true end end
        end
        return false
    end
    return rec(model, 0)
end

local function hasWeaponChild(model)
    local function checkChildren(inst)
        for _, c in ipairs(inst:GetChildren()) do
            local n = string.lower(c.Name)
            if n:find("loadoutitem") or n:find("rifle") or n:find("shotgun") or n:find("revolver") or n:find("pistol") or n:find("carbine") or n:find("lemat") or n:find("lynx") or n:find("mule") or n:find("banjo") or n:find("peacekeeper") or n:find("cattleman") or n:find("holster") or n:find("army") or n:find("model3") or n:find("hammerless") or n:find("yellowboy") or n:find("spencer") or n:find("winchester") or n:find("sawedoff") then return true end
        end
        return false
    end
    if checkChildren(model) then return true end
    local tmpl = model:FindFirstChild("NPCTemplateHumanV4")
    if tmpl and checkChildren(tmpl) then return true end
    return false
end

local lastNPCPos = {}
local function classifyNPC(model, hum)
    local nameLower = string.lower(model.Name)
    local displayLower = string.lower(tostring(hum.DisplayName or ""))
    local isVendor = hasVendorPrompt(model)
    if not isVendor then
        for _, kw in ipairs(VENDOR_NAME_HINTS) do
            if nameLower:find(kw, 1, true) or displayLower:find(kw, 1, true) then isVendor = true; break end
        end
    end
    local hasWeapon = hasWeaponChild(model)
    local isCombatKeyword = false
    for _, kw in ipairs(COMBAT_NPC_HINTS) do
        if nameLower:find(kw, 1, true) or displayLower:find(kw, 1, true) then isCombatKeyword = true; break end
    end
    local isCombatTag = false
    for _, tag in ipairs(CS:GetTags(model)) do
        local lt = string.lower(tag)
        for _, kw in ipairs(COMBAT_NPC_HINTS) do if lt:find(kw, 1, true) then isCombatTag = true; break end end
        if isCombatTag then break end
    end
    local isHostileAttr = model:GetAttribute("Hostile") == true or model:GetAttribute("IsEnemy") == true or model:GetAttribute("IsAI") == true
    local root = model:FindFirstChild("HumanoidRootPart") or safeBasePart(model)
    local movingTowardMe = false
    if root and root:IsA("BasePart") and validVec3(root.Position) then
        local pos = root.Position
        local last = lastNPCPos[model]
        lastNPCPos[model] = pos
        if last and validVec3(last) and (pos - last).Magnitude > 0.5 then
            local myPos = MyPos()
            local toMe = myPos - pos
            local vel = pos - last
            if toMe.Magnitude > 1 and vel.Magnitude > 0.1 and toMe.Unit:Dot(vel.Unit) > 0.3 then movingTowardMe = true end
        end
    end
    local hostile = (isVendor and hasWeapon) or (isCombatKeyword and hasWeapon) or isCombatTag or isHostileAttr or (movingTowardMe and hasWeapon)
    local class = hostile and "combat" or (isVendor and "vendor" or "civilian")
    return class, hostile, isVendor, hasWeapon, movingTowardMe
end

local LOOT_WHITELIST = {
    MoneyBag = "money", Money_Bag = "money", CashBag = "money", Cash_Bag = "money", CoinPurse = "money",
    GoldPile = "goldbar", GoldBar = "goldbar", Gold_Bar = "goldbar", GoldNugget = "goldbar",
    BountyBag = "bounty", Bounty_Bag = "bounty", Bounty = "bounty",
    LootBag = "bag", Loot_Bag = "bag", Pouch = "bag", Sack = "bag", Arch_SackSimple = "bag", RolledUpSleepingBag = "bag",
    CashRegister = "register", GearChest = "chest", Chest = "chest", Safe = "safe", Lockbox = "safe",
    Hide = "hide", Pelt = "hide", Fur = "hide", Tooth = "tooth", Fang = "tooth", Claw = "tooth", Horn = "tooth", Antler = "tooth", Meat = "meat", Venison = "meat",
    CopperOre = "ore", ZincOre = "ore", IronOre = "ore", SilverOre = "ore", GoldOre = "ore", QuartzOre = "ore", CoalOre = "ore", LimestoneOre = "ore", Ore = "ore", Nugget = "ore",
    Ruby = "gem", Emerald = "gem", Sapphire = "gem", Diamond = "gem", UncutRuby = "gem",
    Watermelon = "food", Apple = "food", Banana = "food", Berry = "food",
    Ammo = "supply", Bullet = "supply", Dynamite = "supply", Powder = "supply", Herb = "supply", Whiskey = "supply", Tonic = "supply",
}
local LOOT_KEYWORD_FALLBACK = {
    money = { "moneybag", "cashbag", "coinpurse", "goldpile", "goldbar" }, bounty = { "bountybag" },
    bag = { "lootbag", "rolledsleepingbag", "arch_sacksimple", "pouch", "sack" }, register = { "cashregister" },
    chest = { "gearchest", "chest" }, safe = { "safe", "lockbox" }, hide = { "hide", "pelt", "fur" },
    tooth = { "tooth", "fang", "claw", "horn", "antler" }, meat = { "meat", "venison" },
    ore = { "copperore", "zincore", "ironore", "silverore", "goldore", "quartzore", "coalore", "limestoneore" },
    gem = { "ruby", "emerald", "sapphire", "diamond" }, food = { "watermelon", "apple", "banana", "berry" },
    supply = { "ammo", "bullet", "dynamite", "powder", "herb", "whiskey", "tonic" },
}

local function classifyLootName(name)
    local raw = tostring(name or "")
    if LOOT_WHITELIST[raw] then return LOOT_WHITELIST[raw] end
    local ln = string.lower(raw)
    for cat, kws in pairs(LOOT_KEYWORD_FALLBACK) do
        for _, kw in ipairs(kws) do if ln:find(kw, 1, true) then return cat end end
    end
    return nil
end

local BAD_KEYWORDS = { "body", "scope", "barrel", "stock", "trigger", "grip", "cylinder", "revolver", "rifle", "shotgun", "pistol", "gun", "weapon", "tool", "hat", "shirt", "pants", "arm", "leg", "torso", "head", "character", "humanoid", "chair", "cabinet", "table", "crate", "box", "door", "window", "fence", "wall", "floor", "roof", "stair" }
local PROP_KEYWORDS = { "barrel", "explosive", "tnt", "dynamite", "powder", "keg", "bomb", "explosivo", "barril" }

local function isBadName(name)
    local ln = string.lower(name)
    for _, kw in ipairs(BAD_KEYWORDS) do if ln == string.lower(kw) or ln:find(kw, 1, true) then return true end end
    return false
end

local function isDescendantOfCharacterOrTool(obj)
    if not obj then return true end
    if LP.Character and (obj == LP.Character or obj:IsDescendantOf(LP.Character)) then return true end
    if LP:FindFirstChild("Backpack") and obj:IsDescendantOf(LP.Backpack) then return true end
    for plr, rig in pairs(PlayerModelCache) do if rig and (obj == rig or obj:IsDescendantOf(rig)) then return true end end
    for animal, _ in pairs(AnimalCache) do if animal and (obj == animal or obj:IsDescendantOf(animal)) then return true end end
    for npc, _ in pairs(NPCCache) do if npc and (obj == npc or obj:IsDescendantOf(npc)) then return true end end
    local cur = obj
    for _ = 1, 4 do
        if not cur then break end
        if cur:IsA("Tool") then return true end
        cur = cur.Parent
    end
    return false
end

local function scanPlayers()
    PlayerModelCache = {}
    if PlayersRoot and PlayersRoot.Parent then
        for _, model in ipairs(PlayersRoot:GetChildren()) do
            if model:IsA("Model") then
                local plr = Players:FindFirstChild(model.Name)
                if plr and plr ~= LP then PlayerModelCache[plr] = model end
            end
        end
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and not PlayerModelCache[plr] and plr.Character then PlayerModelCache[plr] = plr.Character end
    end
end

local function scanAnimals()
    AnimalCache = {}
    if not AnimalsRoot or not AnimalsRoot.Parent then return end
    for _, model in ipairs(AnimalsRoot:GetChildren()) do
        if model:IsA("Model") then
            local hum = model:FindFirstChildOfClass("Humanoid")
            local hp, maxHp = 0, 0
            if hum then hp, maxHp = hum.Health, hum.MaxHealth or 0 end
            local isLeg = maxHp >= Config.LegendaryHPThresh or model:GetAttribute("Legendary") == true or model:GetAttribute("IsLegendary") == true or string.lower(model.Name):find("legend", 1, true) ~= nil
            AnimalCache[model] = { hp = hp, maxHp = maxHp, isLeg = isLeg, isHorse = isHorseModel(model) }
        end
    end
end

local function scanNPCs()
    NPCCache = {}
    local function consider(model)
        if not model or not model:IsA("Model") then return end
        if model == LP.Character then return end
        if PlayersRoot and model.Parent == PlayersRoot then return end
        if AnimalsRoot and model.Parent == AnimalsRoot then return end
        if isAnimalName(model.Name) then return end
        local hum = model:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        if Players:FindFirstChild(model.Name) then return end
        local cls, hostile, isVendor, hasWeapon, movingToward = classifyNPC(model, hum)
        NPCCache[model] = { hp = hum.Health, maxHp = hum.MaxHealth or 0, name = model.Name, displayName = hum.DisplayName or model.Name, class = cls, isAI = hostile, isVendor = isVendor, hostile = hostile, vendor = isVendor, hasWeapon = hasWeapon, movingToward = movingToward }
    end
    if NPCRoot then for _, m in ipairs(NPCRoot:GetChildren()) do consider(m) end end
    if Entities then for _, m in ipairs(Entities:GetChildren()) do consider(m) end end
    for _, child in ipairs(Workspace:GetChildren()) do if child:IsA("Model") and child:FindFirstChildOfClass("Humanoid") then consider(child) end end
    for _, tag in ipairs({"NPC", "AI", "Enemy", "Bandit", "Guard", "Mob", "Vendor", "Shop", "Merchant"}) do
        for _, obj in ipairs(CS:GetTagged(tag)) do consider(obj) end
    end
end

local ORE_KEYWORDS = { "copper", "zinc", "iron", "silver", "gold", "quartz", "coal", "limestone", "ruby", "emerald", "sapphire", "diamond", "gem", "ore", "nugget" }

local function scanOres()
    OreCache = {}
    if not MiningRoot or not MiningRoot.Parent then return end
    for _, oreFolder in ipairs(MiningRoot:GetChildren()) do
        local oreType = oreFolder.Name
        for _, model in ipairs(oreFolder:GetChildren()) do
            if model:IsA("Model") or model:IsA("BasePart") then
                local bp = safeBasePart(model)
                if bp and bp.Transparency < 0.9 then
                    local remaining, depleted = 1, false
                    local info = model:FindFirstChild("DepositInfo", true)
                    if info then
                        local remObj = info:FindFirstChild("OreRemaining")
                        if remObj and (remObj:IsA("NumberValue") or remObj:IsA("IntValue")) then remaining = remObj.Value end
                        local dep = info:FindFirstChild("Depleted")
                        if dep and dep:IsA("BoolValue") and dep.Value then depleted = true end
                    else
                        local attr = model:GetAttribute("OreRemaining") or model:GetAttribute("Remaining")
                        if type(attr) == "number" then remaining = attr end
                    end
                    if remaining == 1 and not depleted then
                        for _, d in ipairs(model:GetDescendants()) do
                            if d:IsA("MeshPart") or d:IsA("BasePart") then
                                local dn = string.lower(d.Name)
                                for _, kw in ipairs(ORE_KEYWORDS) do if dn:find(kw, 1, true) then remaining = 2; break end end
                            end
                        end
                    end
                    if not depleted and remaining > 0 then OreCache[model] = { bp = bp, oreType = oreType, remaining = remaining } end
                end
            end
        end
    end
end

local function scanDropped()
    LootCache, MoneyCache, BountyCache, GoldBarCache = {}, {}, {}, {}
    local seen = {}
    local function considerItem(obj)
        if not obj or not obj.Parent or seen[obj] then return end
        seen[obj] = true
        if isDescendantOfCharacterOrTool(obj) then return end
        if obj:FindFirstChildOfClass("Humanoid") or obj:FindFirstChildOfClass("VehicleSeat") then return end
        local hasPrompt = obj:FindFirstChildOfClass("ProximityPrompt") ~= nil or obj:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
        local hasClick = obj:FindFirstChildOfClass("ClickDetector") ~= nil or obj:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
        local cat = classifyLootName(obj.Name)
        if not (hasPrompt or hasClick or cat ~= nil) then return end
        if isBadName(obj.Name) then return end
        local pos = getPos(obj)
        if not pos then return end
        if cat == "money" then MoneyCache[obj] = { pos = pos, name = obj.Name, category = "money" }; return end
        if cat == "bounty" then BountyCache[obj] = { pos = pos, name = obj.Name, category = "bounty" }; return end
        if cat == "goldbar" then GoldBarCache[obj] = { pos = pos, name = obj.Name, category = "goldbar" }; return end
        if cat then LootCache[obj] = { pos = pos, name = obj.Name, category = cat }; return end
    end
    for _, containerName in ipairs({"DroppedItems", "Items", "Loot", "Pickups", "Drops", "WORKSPACE_Interactables"}) do
        local cont = Workspace:FindFirstChild(containerName)
        if cont then scanTree(cont, 2, considerItem) end
    end
    for _, child in ipairs(Workspace:GetChildren()) do if child:IsA("Model") or child:IsA("BasePart") then considerItem(child) end end
    for _, tag in ipairs({"Money", "Cash", "MoneyBag", "GoldBar", "GoldPile", "CoinPurse", "DroppedItem", "DroppedItems", "Loot", "LootChest", "Pickup", "Watermelon", "Food", "Item", "BountyBag", "LootBag", "Hide", "Pelt", "Tooth", "Meat", "CashRegister", "GearChest", "RolledUpSleepingBag", "Arch_SackSimple"}) do
        for _, obj in ipairs(CS:GetTagged(tag)) do considerItem(obj) end
    end
end

local function scanProps()
    PropCache = {}
    local seen = {}
    local function consider(obj)
        if not obj or not obj.Parent or seen[obj] then return end
        seen[obj] = true
        if obj:FindFirstChildOfClass("Humanoid") then return end
        local ln = string.lower(obj.Name)
        local isProp = false
        for _, kw in ipairs(PROP_KEYWORDS) do if ln:find(kw, 1, true) then isProp = true; break end end
        if not isProp then
            for _, tag in ipairs(CS:GetTags(obj)) do
                local lt = string.lower(tag)
                for _, kw in ipairs(PROP_KEYWORDS) do if lt:find(kw, 1, true) then isProp = true; break end end
            end
        end
        if isProp then local pos = getPos(obj); if pos then PropCache[obj] = { pos = pos, name = obj.Name } end end
    end
    scanTree(Workspace, 2, function(c) if c:IsA("Model") or c:IsA("BasePart") then consider(c) end end)
    for _, tag in ipairs({"Explosive", "ExplosiveBarrel", "Barrel", "TNT", "Dynamite", "Bomb"}) do
        for _, obj in ipairs(CS:GetTagged(tag)) do consider(obj) end
    end
end

local function scanThunder()
    ThunderCache = {}
    if not GeometryRoot or not GeometryRoot.Parent then return end
    for _, d in ipairs(GeometryRoot:GetChildren()) do
        if d:IsA("Model") then
            local found = false
            scanTree(d, 3, function(desc)
                if found then return end
                if desc:IsA("ParticleEmitter") then
                    local n = string.lower(desc.Name)
                    if desc.Name == Config.ThunderParticle or n:find("strike", 1, true) or n:find("thunder", 1, true) or n:find("lightning", 1, true) then found = true end
                end
            end)
            if found then ThunderCache[d] = true end
        end
    end
end

local function ForceScans()
    pcall(scanPlayers); pcall(scanAnimals); pcall(scanNPCs); pcall(scanOres)
    pcall(scanDropped); pcall(scanProps); pcall(scanThunder)
end

task.spawn(function() while LP.Parent do task.wait(0.6); if active then pcall(scanPlayers) end end end)
task.spawn(function() while LP.Parent do task.wait(1.5); if active then pcall(scanAnimals) end end end)
task.spawn(function() while LP.Parent do task.wait(1.0); if active then pcall(scanNPCs) end end end)
task.spawn(function() while LP.Parent do task.wait(Config.OreRefreshRate); if active then pcall(scanOres) end end end)
task.spawn(function() while LP.Parent do task.wait(1.5); if active then pcall(scanDropped) end end end)
task.spawn(function() while LP.Parent do task.wait(2.5); if active then pcall(scanProps) end end end)
task.spawn(function() while LP.Parent do task.wait(3.0); if active then pcall(scanThunder) end end end)

local autoMineState = { active = false, target = nil, path = nil, waypoints = nil, wpIdx = 1, lastPos = nil, stuckTimer = 0, lastTeleport = 0 }

local function pickAutoMineTarget()
    local my = MyPos()
    local best, bestDist = nil, Config.AutoMineRadius
    for model, info in pairs(OreCache) do
        if model.Parent and info.bp and info.bp.Parent and validVec3(info.bp.Position) then
            if not (Config.AutoMineHideEmpty and info.remaining <= 0) then
                local oreLower = string.lower(info.oreType)
                local allowed = false
                for oreKey, enabled in pairs(Config.AutoMineOreTypes) do if enabled and oreLower:find(string.lower(oreKey), 1, true) then allowed = true; break end end
                if allowed then
                    local dist = (info.bp.Position - my).Magnitude
                    if dist < bestDist and dist > 4 then best, bestDist = model, dist end
                end
            end
        end
    end
    return best, bestDist
end

local function buildPath(targetPos)
    if not validVec3(targetPos) then return nil end
    local char = LP.Character
    if not char then return nil end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root or not validVec3(root.Position) then return nil end
    local path = PathSvc:CreatePath({ AgentRadius = 2.0, AgentHeight = 5.0, AgentCanJump = true, WaypointSpacing = 4 })
    local ok = pcall(function() path:ComputeAsync(root.Position, targetPos) end)
    if not ok or path.Status ~= Enum.PathStatus.Success then return nil end
    return path
end

local function autoMineStep()
    if not Config.AutoMine then
        autoMineState.active = false; autoMineState.target = nil; autoMineState.path = nil; autoMineState.waypoints = nil
        return
    end
    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or not validVec3(root.Position) then return end
    local now = os.clock()
    if not autoMineState.target or not autoMineState.target.Parent or not OreCache[autoMineState.target] then
        local target = pickAutoMineTarget()
        if target then
            autoMineState.target = target; autoMineState.path = nil; autoMineState.waypoints = nil; autoMineState.wpIdx = 1; autoMineState.stuckTimer = 0; autoMineState.lastPos = root.Position
            if Config.AutoMineMode == "teleport" then
                local info = OreCache[target]
                if info and info.bp and validVec3(info.bp.Position) and now - autoMineState.lastTeleport >= Config.AutoMineTeleportCooldown then
                    root.CFrame = CFrame.new(info.bp.Position + Vector3.new(0, 3, 0)); autoMineState.lastTeleport = now
                end
            end
        else
            autoMineState.target = nil; hum:Move(Vector3.new(0, 0, 0), false); return
        end
    end
    local target = autoMineState.target
    local info = OreCache[target]
    if not info or not info.bp or not validVec3(info.bp.Position) then autoMineState.target = nil; return end
    local targetPos = info.bp.Position
    local myPos = root.Position
    local dist = (targetPos - myPos).Magnitude
    if dist <= 6 then
        hum:Move(Vector3.new(0, 0, 0), false)
        local prompt = target:FindFirstChildWhichIsA("ProximityPrompt", true)
        if prompt then pcall(function() prompt:InputHoldBegin() end) end
        if not OreCache[target] or OreCache[target].remaining <= 0 then autoMineState.target = nil; autoMineState.path = nil; autoMineState.waypoints = nil end
        return
    end
    if Config.AutoMineMode == "teleport" then
        if now - autoMineState.lastTeleport >= Config.AutoMineTeleportCooldown then
            root.CFrame = CFrame.new(targetPos + Vector3.new(0, 3, 0)); autoMineState.lastTeleport = now
        end
        return
    end
    if Config.AutoMineMode == "pathfind" then
        if not autoMineState.path or autoMineState.path.Status ~= Enum.PathStatus.Success then
            autoMineState.path = buildPath(targetPos)
            if autoMineState.path then autoMineState.waypoints = autoMineState.path:GetWaypoints(); autoMineState.wpIdx = 1
            else hum:MoveTo(targetPos); return end
        end
        local wps = autoMineState.waypoints
        if wps and autoMineState.wpIdx <= #wps then
            local wp = wps[autoMineState.wpIdx]
            if wp.Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
            hum:MoveTo(wp.Position)
            if (wp.Position - myPos).Magnitude < 3 then autoMineState.wpIdx = autoMineState.wpIdx + 1 end
        else hum:MoveTo(targetPos) end
        if autoMineState.lastPos and (myPos - autoMineState.lastPos).Magnitude < 1 then
            autoMineState.stuckTimer = autoMineState.stuckTimer + 0.25
            if autoMineState.stuckTimer > 3.0 then autoMineState.path = nil; autoMineState.waypoints = nil; autoMineState.target = nil; autoMineState.stuckTimer = 0 end
        else autoMineState.stuckTimer = 0 end
        autoMineState.lastPos = myPos
        return
    end
    hum:MoveTo(targetPos)
    if autoMineState.lastPos and (myPos - autoMineState.lastPos).Magnitude < 1 then
        autoMineState.stuckTimer = autoMineState.stuckTimer + 0.25
        if autoMineState.stuckTimer > 2.0 then autoMineState.target = nil; autoMineState.stuckTimer = 0 end
    else autoMineState.stuckTimer = 0 end
    autoMineState.lastPos = myPos
end

task.spawn(function()
    while LP.Parent do
        task.wait(0.2)
        if active and Config.AutoMine then pcall(autoMineStep) end
    end
end)

local function DiagnoseNPCs()
    local lines = { "=== CHINON NPC DIAG v12.0 ===", "PlaceId: " .. tostring(game.PlaceId), "Tempo: " .. os.date("%H:%M:%S") }
    local roots = {}
    local function addRoot(name, inst) if inst then table.insert(roots, { name = name, inst = inst }) end end
    addRoot("WORKSPACE_Entities.NPCs", Entities and Entities:FindFirstChild("NPCs"))
    addRoot("WORKSPACE_Entities.InactiveNPCs", Entities and Entities:FindFirstChild("InactiveNPCs"))
    addRoot("WORKSPACE_Entities.Actors", Entities and Entities:FindFirstChild("Actors"))
    addRoot("Workspace.NPCs", Workspace:FindFirstChild("NPCs"))
    addRoot("Workspace.Actors", Workspace:FindFirstChild("Actors"))
    local seen = {}
    local function inspect(model, parentName)
        if not model or not model:IsA("Model") or seen[model] then return end
        seen[model] = true
        local hum = model:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        local weapon = hasWeaponChild(model)
        local prompt = hasVendorPrompt(model)
        local cls, hostile, isVendor, hasW, movingToward = classifyNPC(model, hum)
        local attrs = {}
        for k, v in pairs(model:GetAttributes()) do if type(v) ~= "table" and type(v) ~= "Instance" then table.insert(attrs, tostring(k) .. "=" .. tostring(v)) end end
        local tags = CS:GetTags(model)
        local dn = hum and hum.DisplayName or "nil"
        table.insert(lines, string.format("[%s] %s | display=%s | class=%s hostile=%s vendor=%s weapon=%s prompt=%s toward=%s | attrs={%s} | tags={%s} | parent=%s", parentName, model.Name, dn, cls, tostring(hostile), tostring(isVendor), tostring(weapon), tostring(prompt), tostring(movingToward), table.concat(attrs, ","), table.concat(tags, ","), model.Parent and model.Parent:GetFullName() or "nil"))
    end
    for _, r in ipairs(roots) do if r.inst then scanTree(r.inst, 2, function(c) if c:IsA("Model") then inspect(c, r.name) end end) end end
    for _, c in ipairs(Workspace:GetChildren()) do if c:IsA("Model") and c:FindFirstChildOfClass("Humanoid") then inspect(c, "Workspace") end end
    return table.concat(lines, "\n")
end

local function DiagnoseDropped()
    local lines = { "=== CHINON LOOT DIAG v12.0 ===", "PlaceId: " .. tostring(game.PlaceId), "Tempo: " .. os.date("%H:%M:%S") }
    local seen, count = {}, 0
    local function inspect(obj, parentName)
        if not obj or not obj.Parent or seen[obj] then return end
        seen[obj] = true
        if obj:FindFirstChildOfClass("Humanoid") then return end
        if isDescendantOfCharacterOrTool(obj) then return end
        local hasPrompt = obj:FindFirstChildOfClass("ProximityPrompt") ~= nil or obj:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
        local hasClick = obj:FindFirstChildOfClass("ClickDetector") ~= nil or obj:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
        local cat = classifyLootName(obj.Name)
        if not (hasPrompt or hasClick or cat ~= nil) then return end
        if isBadName(obj.Name) then return end
        local pos = getPos(obj)
        if not pos then return end
        local attrs = {}
        for k, v in pairs(obj:GetAttributes()) do if type(v) ~= "table" and type(v) ~= "Instance" then table.insert(attrs, tostring(k) .. "=" .. tostring(v)) end end
        local tags = CS:GetTags(obj)
        count = count + 1
        table.insert(lines, string.format("[%s] %s | class=%s | cat=%s | prompt=%s click=%s | pos=%.0f,%.0f,%.0f | attrs={%s} | tags={%s} | parent=%s", parentName, obj.Name, obj.ClassName, tostring(cat or "none"), tostring(hasPrompt), tostring(hasClick), pos.X, pos.Y, pos.Z, table.concat(attrs, ","), table.concat(tags, ","), obj.Parent and obj.Parent:GetFullName() or "nil"))
    end
    scanTree(Workspace, 2, function(c) if c:IsA("Model") or c:IsA("BasePart") then inspect(c, "Workspace") end end)
    table.insert(lines, string.format("Total encontrado: %d", count))
    return table.concat(lines, "\n")
end

local function isAimbotKeyDown()
    if Config.AimbotKey == "MouseButton2" then return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    elseif Config.AimbotKey == "MouseButton1" then return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
    else local ok, kc = pcall(function() return Enum.KeyCode[Config.AimbotKey] end); return ok and kc and UIS:IsKeyDown(kc) or false end
end

local function FindAimTarget()
    local cam = Workspace.CurrentCamera
    if not cam then return nil, nil end
    local my = MyPos()
    local center = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
    local best, bestPart, bestDist = nil, nil, Config.AimbotFOV
    local function consider(rig)
        if not rig or not rig.Parent then return end
        local hum = rig:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        if hum.Health <= 0 and Config.AimbotIgnoreDead then return end
        local hitPart = rig:FindFirstChild(Config.AimbotHitPart, true) or safeBasePart(rig)
        if not hitPart or not hitPart:IsA("BasePart") or not validVec3(hitPart.Position) then return end
        local dist3 = (hitPart.Position - my).Magnitude
        if dist3 > Config.AimbotMaxDist then return end
        local sp, onScreen = ScreenPos(hitPart.Position)
        if not onScreen then return end
        local d2 = (sp - center).Magnitude
        if d2 < bestDist and (not Config.AimbotVisibleOnly or IsVisible(hitPart.Position, rig)) then best, bestPart, bestDist = rig, hitPart, d2 end
    end
    if Config.AimbotPlayers then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and not (Config.AimbotExcludeFriends and IsFriend(plr)) then consider(PlayerModelCache[plr] or plr.Character) end
        end
    end
    if Config.AimbotAnimals then for animal, info in pairs(AnimalCache) do if animal.Parent and info.hp > 0 then consider(animal) end end end
    if Config.AimbotNPC then
        for npc, info in pairs(NPCCache) do
            if npc.Parent and info.hp > 0 then
                if (not Config.AimbotHostileNPCOnly) or info.hostile then consider(npc) end
            end
        end
    end
    return best, bestPart
end

local function ApplyAimbot(dt)
    if not active or not Config.AimbotEnabled or Config.StreamMode then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    if not isAimbotKeyDown() then return end
    local _, part = FindAimTarget()
    if part and part:IsA("BasePart") and validVec3(part.Position) then
        local cur = cam.CFrame
        local newCF = CFrame.new(cur.Position, part.Position)
        local s = math.clamp(Config.AimbotSmooth or 0, 0, 10)
        local alpha = 1 - (s / 10) * 0.95
        alpha = math.clamp(alpha, 0.08, 1)
        cam.CFrame = cur:Lerp(newCF, alpha)
    end
    if Config.AimbotRecoilControl and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
        local cur = cam.CFrame
        local look = cur.LookVector
        local adjusted = Vector3.new(look.X, look.Y * 0.94, look.Z).Unit
        cam.CFrame = CFrame.new(cur.Position, cur.Position + adjusted)
    end
end

RunService:BindToRenderStep("ChinonAimbot", Enum.RenderPriority.Last.Value, ApplyAimbot)

local fovCircle = nil
local function UpdateFOVCircle()
    if not hasDrawing then return end
    if not active or not Config.AimbotEnabled or not Config.ShowFOV or Config.StreamMode then
        if fovCircle then fovCircle.Visible = false end
        return
    end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    if not fovCircle then fovCircle = NewDrawing("Circle", { Thickness = 1.5, Filled = false, Color = rgb(Config.Colors.FOV), Visible = true }) end
    if fovCircle then
        fovCircle.Radius = Config.AimbotFOV; fovCircle.Color = rgb(Config.Colors.FOV)
        fovCircle.Position = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2); fovCircle.Visible = true
    end
end

task.spawn(function()
    while LP.Parent do
        task.wait(0.08)
        if active and Config.NoRagdoll then
            local char = LP.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum and hum.PlatformStand then
                    hum.PlatformStand = false
                    pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
                end
                for _, c in ipairs(char:GetChildren()) do if c:IsA("BallSocketConstraint") then c.Enabled = false end end
            end
        end
    end
end)

local radarBg, radarBorder, radarCenter = nil, nil, nil
local radarDots, radarLabels = {}, {}

local function CompassLetters()
    if Config.Language == "en" then return { N = "N", S = "S", W = "W", E = "E" }
    elseif Config.Language == "es" then return { N = "N", S = "S", W = "O", E = "E" }
    else return { N = "N", S = "S", W = "L", E = "O" } end
end

local function EnsureRadar()
    if not Config.RadarEnabled or not hasDrawing then return end
    if not radarBg then
        radarBg = NewDrawing("Square", { Size = Vector2.new(Config.RadarSize, Config.RadarSize), Color = Color3.fromRGB(14, 14, 18), Thickness = 0, Filled = true, Transparency = 0.35, Visible = true })
        radarBorder = NewDrawing("Square", { Size = Vector2.new(Config.RadarSize, Config.RadarSize), Color = rgb(Config.Colors.Radar), Thickness = 1, Filled = false, Visible = true })
        radarCenter = NewDrawing("Circle", { Radius = 4, Color = rgb(Config.Colors.RadarUser), Filled = true, Visible = true })
    end
    local letters = CompassLetters()
    for _, pos in ipairs({"N", "S", "W", "E"}) do
        if not radarLabels[pos] then radarLabels[pos] = NewDrawing("Text", { Size = 12, Center = true, Outline = true, Color = rgb(Config.Colors.Radar), Visible = true, Text = letters[pos] or pos }) end
    end
end

local function UpdateRadar()
    if not hasDrawing then return end
    if not active or not Config.RadarEnabled or Config.StreamMode then
        if radarBg then radarBg.Visible = false end
        if radarBorder then radarBorder.Visible = false end
        if radarCenter then radarCenter.Visible = false end
        for _, l in pairs(radarLabels) do pcall(function() l.Visible = false end) end
        for _, dot in pairs(radarDots) do pcall(function() dot.Visible = false end) end
        return
    end
    EnsureRadar()
    local cam = Workspace.CurrentCamera
    if not cam or not radarBg then return end
    local vp = cam.ViewportSize
    local baseX = vp.X - Config.RadarSize - 16
    local baseY = 16
    radarBg.Size = Vector2.new(Config.RadarSize, Config.RadarSize); radarBg.Position = Vector2.new(baseX, baseY)
    radarBorder.Size = Vector2.new(Config.RadarSize, Config.RadarSize); radarBorder.Position = Vector2.new(baseX, baseY); radarBorder.Color = rgb(Config.Colors.Radar)
    radarBg.Visible = true; radarBorder.Visible = true
    local cx0 = baseX + Config.RadarSize / 2
    local cy0 = baseY + Config.RadarSize / 2
    if radarCenter then radarCenter.Position = Vector2.new(cx0, cy0); radarCenter.Color = rgb(Config.Colors.RadarUser); radarCenter.Visible = true end
    local letters = CompassLetters()
    local lblPos = { N = Vector2.new(cx0, baseY + 8), S = Vector2.new(cx0, baseY + Config.RadarSize - 8), W = Vector2.new(baseX + 10, cy0), E = Vector2.new(baseX + Config.RadarSize - 10, cy0) }
    for k, v in pairs(lblPos) do
        local l = radarLabels[k]
        if l then l.Text = letters[k] or k; l.Position = v; l.Color = rgb(Config.Colors.Radar); l.Visible = true end
    end
    local my = MyPos()
    local seen = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local rig = PlayerModelCache[plr] or plr.Character
            local pos = getPos(rig)
            if pos and validVec3(pos) then
                local rel = pos - my
                local dist = rel.Magnitude
                if dist <= Config.RadarRange then
                    local ang = math.atan2(rel.X, rel.Z)
                    local r = (dist / Config.RadarRange) * (Config.RadarSize / 2 - 5)
                    local cx, cy = cx0 + math.sin(ang) * r, cy0 + math.cos(ang) * r
                    local dot = radarDots[plr]
                    if not dot then dot = NewDrawing("Circle", { Radius = 3, Color = Color3.fromRGB(255, 255, 255), Filled = true, Visible = true }); radarDots[plr] = dot end
                    if dot then dot.Position = Vector2.new(cx, cy); dot.Color = getRoleColorForPlayer(plr, rig); dot.Visible = true; seen[plr] = true end
                end
            end
        end
    end
    for plr, dot in pairs(radarDots) do if not seen[plr] and dot then pcall(function() dot.Visible = false end) end end
end

local function EnsureDrawings(obj)
    local d = drawings[obj]
    if not d then d = {}; drawings[obj] = d end
    return d
end

local function HideEntityDrawings(d)
    if not d then return end
    if d.box then d.box.Visible = false end
    if d.fill then d.fill.Visible = false end
    if d.headCircle then d.headCircle.Visible = false end
    if d.headPoint then d.headPoint.Visible = false end
    if d.name then d.name.Visible = false end
    if d.tracer then d.tracer.Visible = false end
    if d.healthBg then d.healthBg.Visible = false end
    if d.healthFg then d.healthFg.Visible = false end
    if d.bones then for _, ln in ipairs(d.bones) do pcall(function() ln.Visible = false end) end end
end

local function HideAllVisuals()
    for _, d in pairs(drawings) do HideEntityDrawings(d) end
    for obj, _ in pairs(highlights) do RemoveHighlight(obj) end
    if fovCircle then fovCircle.Visible = false end
    if radarBg then radarBg.Visible = false end
    if radarBorder then radarBorder.Visible = false end
    if radarCenter then radarCenter.Visible = false end
    for _, l in pairs(radarLabels) do pcall(function() l.Visible = false end) end
    for _, dot in pairs(radarDots) do pcall(function() dot.Visible = false end) end
end

local function HealthColor(ratio)
    local C = Config.Colors
    if ratio >= 0.6 then return rgb(C.HealthHigh)
    elseif ratio >= 0.3 then return rgb(C.HealthMid)
    else return rgb(C.HealthLow) end
end

local function DrawHealthBar(d, sp, h, w, hp, maxHp)
    if not active or not Config.ESP_HealthBar or not hasDrawing then
        if d.healthBg then d.healthBg.Visible = false end
        if d.healthFg then d.healthFg.Visible = false end
        return
    end
    if not maxHp or maxHp <= 0 then
        if d.healthBg then d.healthBg.Visible = false end
        if d.healthFg then d.healthFg.Visible = false end
        return
    end
    local ratio = math.clamp(hp / maxHp, 0, 1)
    local barW, barH = 50, 5
    local pos = Config.ESP_HealthBarPos or "top"
    local bgPos, fgSize, fgPos
    if pos == "top" then bgPos = Vector2.new(sp.X - barW / 2, sp.Y - h / 2 - 24); fgSize = Vector2.new(barW * ratio, barH); fgPos = bgPos
    elseif pos == "bottom" then bgPos = Vector2.new(sp.X - barW / 2, sp.Y + h / 2 + 10); fgSize = Vector2.new(barW * ratio, barH); fgPos = bgPos
    elseif pos == "left" then bgPos = Vector2.new(sp.X - w / 2 - 12, sp.Y - barH / 2); fgSize = Vector2.new(barW * ratio, barH); fgPos = bgPos
    else bgPos = Vector2.new(sp.X + w / 2 + 4, sp.Y - barH / 2); fgSize = Vector2.new(barW * ratio, barH); fgPos = bgPos end
    if not d.healthBg then d.healthBg = NewDrawing("Square", { Filled = true, Thickness = 0, Color = Color3.fromRGB(20, 20, 20), Transparency = 0.25, Size = Vector2.new(barW, barH) }) end
    if not d.healthFg then d.healthFg = NewDrawing("Square", { Filled = true, Thickness = 0 }) end
    if d.healthBg then d.healthBg.Size = Vector2.new(barW, barH); d.healthBg.Position = bgPos; d.healthBg.Visible = true end
    if d.healthFg then d.healthFg.Size = fgSize; d.healthFg.Position = fgPos; d.healthFg.Color = HealthColor(ratio); d.healthFg.Visible = true end
end

local function DrawBoxAndHead(d, sp, h, w, entityColor)
    if not active or not hasDrawing then return end
    if Config.ESP_BoxFill then
        if not d.fill then d.fill = NewDrawing("Square", { Filled = true, Thickness = 0, Transparency = 0.76 }) end
        if d.fill then d.fill.Size = Vector2.new(w, h); d.fill.Position = Vector2.new(sp.X - w / 2, sp.Y - h / 2); d.fill.Color = entityColor; d.fill.Visible = true end
    elseif d.fill then d.fill.Visible = false end
    if Config.ESP_Box then
        if not d.box then d.box = NewDrawing("Square", { Filled = false, Thickness = 1.5 }) end
        if d.box then d.box.Size = Vector2.new(w, h); d.box.Position = Vector2.new(sp.X - w / 2, sp.Y - h / 2); d.box.Color = rgb(Config.Colors.Box); d.box.Visible = true end
    elseif d.box then d.box.Visible = false end
    local headY = sp.Y - h / 2 + math.max(w * 0.18, 5)
    if Config.ESP_HeadCircle then
        if not d.headCircle then d.headCircle = NewDrawing("Circle", { Filled = false, Thickness = 1.5 }) end
        if d.headCircle then d.headCircle.Position = Vector2.new(sp.X, headY); d.headCircle.Radius = math.clamp(w * 0.18, 3, 14); d.headCircle.Color = entityColor; d.headCircle.Visible = true end
    elseif d.headCircle then d.headCircle.Visible = false end
    if Config.ESP_HeadPoint then
        if not d.headPoint then d.headPoint = NewDrawing("Circle", { Filled = true, Radius = 2 }) end
        if d.headPoint then d.headPoint.Position = Vector2.new(sp.X, headY); d.headPoint.Color = entityColor; d.headPoint.Visible = true end
    elseif d.headPoint then d.headPoint.Visible = false end
end

local BONE_PAIRS = {
    {"Head", "UpperTorso"}, {"Head", "Torso"}, {"UpperTorso", "LowerTorso"}, {"UpperTorso", "Torso"},
    {"UpperTorso", "LeftUpperArm"}, {"Torso", "Left Arm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
    {"UpperTorso", "RightUpperArm"}, {"Torso", "Right Arm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
    {"LowerTorso", "LeftUpperLeg"}, {"Torso", "Left Leg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
    {"LowerTorso", "RightUpperLeg"}, {"Torso", "Right Leg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
}

local function DrawBones(d, rig, entityColor)
    if not active or not Config.ESP_Bones or not hasDrawing or not rig then
        if d.bones then for _, ln in ipairs(d.bones) do pcall(function() ln.Visible = false end) end end
        return
    end
    if not d.bones then d.bones = {} end
    while #d.bones < #BONE_PAIRS do
        local ln = NewDrawing("Line", { Thickness = 1, Color = entityColor, Visible = false })
        if not ln then return end
        table.insert(d.bones, ln)
    end
    for i, pair in ipairs(BONE_PAIRS) do
        local a = rig:FindFirstChild(pair[1], true)
        local b = rig:FindFirstChild(pair[2], true)
        local ln = d.bones[i]
        if a and b and a:IsA("BasePart") and b:IsA("BasePart") and ln then
            local p1, on1 = ScreenPos(a.Position)
            local p2, on2 = ScreenPos(b.Position)
            if on1 and on2 then
                ln.From = p1; ln.To = p2; ln.Color = entityColor; ln.Visible = true
            else
                ln.Visible = false
            end
        elseif ln then
            ln.Visible = false
        end
    end
end

-- ============================================================
-- UI STANDALONE — painel próprio (sem hub)
-- ============================================================
local Theme = {
    bg = Color3.fromRGB(10, 10, 13),
    panel = Color3.fromRGB(16, 16, 20),
    panel2 = Color3.fromRGB(23, 23, 28),
    card = Color3.fromRGB(19, 19, 24),
    border = Color3.fromRGB(40, 40, 48),
    text = Color3.fromRGB(240, 240, 245),
    textDim = Color3.fromRGB(160, 160, 174),
    textMute = Color3.fromRGB(105, 105, 118),
    accent = Color3.fromRGB(230, 45, 55),
    green = Color3.fromRGB(45, 180, 100),
    blue = Color3.fromRGB(50, 115, 185),
    grayBtn = Color3.fromRGB(38, 38, 46),
}

local function makeGui()
    local gui = Instance.new("ScreenGui")
    gui.Name = "ChinonTWWStandalone"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 80
    local ok = pcall(function() gui.Parent = CoreGui end)
    if not ok then gui.Parent = LP:WaitForChild("PlayerGui") end
    return gui
end

local Gui = makeGui()
local PanelVisible = false

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 520, 0, 560)
Main.Position = UDim2.new(0.5, -260, 0.5, -280)
Main.BackgroundColor3 = Theme.bg
Main.BorderSizePixel = 0
Main.Active = true
Main.ClipsDescendants = true
Main.Visible = false
Main.Parent = Gui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)
local strokeMain = Instance.new("UIStroke"); strokeMain.Color = Theme.border; strokeMain.Thickness = 1; strokeMain.Parent = Main

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 52)
TopBar.BackgroundColor3 = Theme.panel
TopBar.BorderSizePixel = 0
TopBar.Parent = Main
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 12)

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -100, 0, 22); Title.Position = UDim2.new(0, 14, 0, 8)
Title.BackgroundTransparency = 1; Title.Text = "CHINON TWW"
Title.TextColor3 = Theme.text; Title.Font = Enum.Font.GothamBlack; Title.TextSize = 16
Title.TextXAlignment = Enum.TextXAlignment.Left; Title.Parent = TopBar

local SubTitle = Instance.new("TextLabel")
SubTitle.Size = UDim2.new(1, -100, 0, 14); SubTitle.Position = UDim2.new(0, 14, 0, 30)
SubTitle.BackgroundTransparency = 1; SubTitle.Text = "STANDALONE · ESP · AIMBOT · MINING"
SubTitle.TextColor3 = Theme.accent; SubTitle.Font = Enum.Font.GothamBold; SubTitle.TextSize = 9
SubTitle.TextXAlignment = Enum.TextXAlignment.Left; SubTitle.Parent = TopBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 28, 0, 28); CloseBtn.Position = UDim2.new(1, -38, 0, 12)
CloseBtn.BackgroundColor3 = Color3.fromRGB(190, 40, 45); CloseBtn.Text = "×"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255); CloseBtn.Font = Enum.Font.GothamBlack; CloseBtn.TextSize = 16
CloseBtn.AutoButtonColor = false; CloseBtn.Parent = TopBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(0, 40, 0, 40); ToggleBtn.Position = UDim2.new(0, 20, 0, 160)
ToggleBtn.BackgroundColor3 = Theme.panel; ToggleBtn.Text = "T"
ToggleBtn.TextColor3 = Theme.accent; ToggleBtn.Font = Enum.Font.GothamBlack; ToggleBtn.TextSize = 18
ToggleBtn.AutoButtonColor = false; ToggleBtn.Draggable = true; ToggleBtn.Parent = Gui
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0, 10)
local strokeToggle = Instance.new("UIStroke"); strokeToggle.Color = Theme.accent; strokeToggle.Thickness = 1.5; strokeToggle.Parent = ToggleBtn

-- drag
local dragTarget, dragStart, dragOrigin = nil, nil, nil
UIS.InputChanged:Connect(function(i)
    if dragTarget and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - dragStart
        dragTarget.Position = UDim2.new(dragOrigin.X.Scale, dragOrigin.X.Offset + d.X, dragOrigin.Y.Scale, dragOrigin.Y.Offset + d.Y)
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragTarget = nil end
end)
TopBar.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragTarget = Main; dragStart = i.Position; dragOrigin = Main.Position
    end
end)

local Page = Instance.new("ScrollingFrame")
Page.Size = UDim2.new(1, -20, 1, -64); Page.Position = UDim2.new(0, 10, 0, 58)
Page.BackgroundTransparency = 1; Page.BorderSizePixel = 0; Page.ScrollBarThickness = 3
Page.ScrollBarImageColor3 = Theme.accent; Page.CanvasSize = UDim2.new(0, 0, 0, 0)
Page.AutomaticCanvasSize = Enum.AutomaticSize.Y; Page.Parent = Main
local listL = Instance.new("UIListLayout")
listL.Padding = UDim.new(0, 6); listL.SortOrder = Enum.SortOrder.LayoutOrder; listL.Parent = Page

local function addCard(title)
    local c = Instance.new("Frame")
    c.Size = UDim2.new(1, -4, 0, 28); c.BackgroundColor3 = Theme.card; c.BorderSizePixel = 0; c.Parent = Page
    Instance.new("UICorner", c).CornerRadius = UDim.new(0, 8)
    local s = Instance.new("UIStroke"); s.Color = Theme.border; s.Thickness = 1; s.Parent = c
    local dot = Instance.new("Frame"); dot.Size = UDim2.new(0, 6, 0, 6)
    dot.Position = UDim2.new(0, 10, 0.5, -3); dot.BackgroundColor3 = Theme.accent; dot.BorderSizePixel = 0; dot.Parent = c
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
    local t = Instance.new("TextLabel"); t.Size = UDim2.new(1, -26, 1, 0); t.Position = UDim2.new(0, 22, 0, 0)
    t.BackgroundTransparency = 1; t.Text = string.upper(title)
    t.TextColor3 = Theme.textDim; t.Font = Enum.Font.GothamBold; t.TextSize = 10
    t.TextXAlignment = Enum.TextXAlignment.Left; t.Parent = c
    return c
end

local function addSwitch(parent, label, getter, setter)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 26); row.BackgroundTransparency = 1; row.Parent = parent
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -56, 1, 0); l.BackgroundTransparency = 1
    l.Text = label; l.TextColor3 = Theme.text; l.TextXAlignment = Enum.TextXAlignment.Left
    l.Font = Enum.Font.Gotham; l.TextSize = 12; l.Parent = row
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 44, 0, 20); btn.Position = UDim2.new(1, -44, 0.5, -10)
    btn.BackgroundColor3 = getter() and Theme.green or Theme.grayBtn
    btn.BorderSizePixel = 0; btn.Text = getter() and "ON" or "OFF"
    btn.TextColor3 = Theme.text; btn.Font = Enum.Font.GothamBold; btn.TextSize = 10
    btn.AutoButtonColor = false; btn.Parent = row
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    btn.MouseButton1Click:Connect(function()
        local nv = not getter()
        setter(nv)
        btn.BackgroundColor3 = nv and Theme.green or Theme.grayBtn
        btn.Text = nv and "ON" or "OFF"
    end)
end

local function addCycle(parent, label, options, getter, setter)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 26); row.BackgroundTransparency = 1; row.Parent = parent
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -110, 1, 0); l.BackgroundTransparency = 1
    l.Text = label; l.TextColor3 = Theme.text; l.TextXAlignment = Enum.TextXAlignment.Left
    l.Font = Enum.Font.Gotham; l.TextSize = 12; l.Parent = row
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 100, 0, 20); btn.Position = UDim2.new(1, -100, 0.5, -10)
    btn.BackgroundColor3 = Theme.panel2; btn.BorderSizePixel = 0
    btn.Text = tostring(getter()); btn.TextColor3 = Theme.text
    btn.Font = Enum.Font.GothamBold; btn.TextSize = 10; btn.AutoButtonColor = false; btn.Parent = row
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    btn.MouseButton1Click:Connect(function()
        local cur = getter(); local idx = 1
        for i, o in ipairs(options) do if o == cur then idx = i; break end end
        local nv = options[(idx % #options) + 1]
        setter(nv); btn.Text = tostring(nv)
    end)
end

local function addSlider(parent, label, minV, maxV, getter, setter)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 30); row.BackgroundTransparency = 1; row.Parent = parent
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, 0, 0, 12); l.BackgroundTransparency = 1
    l.Text = label .. ": " .. string.format("%.1f", getter())
    l.TextColor3 = Theme.text; l.TextXAlignment = Enum.TextXAlignment.Left
    l.Font = Enum.Font.Gotham; l.TextSize = 11; l.Parent = row
    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, 0, 0, 6); track.Position = UDim2.new(0, 0, 0, 18)
    track.BackgroundColor3 = Theme.panel2; track.BorderSizePixel = 0; track.Parent = row
    Instance.new("UICorner", track).CornerRadius = UDim.new(0, 3)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((getter() - minV) / (maxV - minV), 0, 1, 0)
    fill.BackgroundColor3 = Theme.accent; fill.BorderSizePixel = 0; fill.Parent = track
    Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 3)
    local click = Instance.new("TextButton")
    click.Size = UDim2.new(1, 0, 0, 6); click.Position = UDim2.new(0, 0, 0, 18)
    click.BackgroundTransparency = 1; click.Text = ""; click.Parent = row; click.ZIndex = 2
    click.MouseButton1Click:Connect(function()
        local step = (maxV - minV) / 10
        local v = getter() + step
        if v > maxV then v = minV end
        setter(v)
        fill.Size = UDim2.new((v - minV) / (maxV - minV), 0, 1, 0)
        l.Text = label .. ": " .. string.format("%.1f", v)
    end)
end

-- Seção ESP
do
    local card = addCard("ESP")
    card.LayoutOrder = 1
    local inner = Instance.new("Frame")
    inner.Size = UDim2.new(1, 0, 0, 0); inner.AutomaticSize = Enum.AutomaticSize.Y
    inner.BackgroundTransparency = 1; inner.LayoutOrder = 1; inner.Parent = Page
    inner.Visible = false
    listL.Parent = inner
end

local innerESP = Instance.new("Frame")
innerESP.Size = UDim2.new(1, 0, 0, 0); innerESP.AutomaticSize = Enum.AutomaticSize.Y
innerESP.BackgroundTransparency = 1; innerESP.LayoutOrder = 2; innerESP.Parent = Page
local layESP = Instance.new("UIListLayout"); layESP.Padding = UDim.new(0, 4); layESP.SortOrder = Enum.SortOrder.LayoutOrder; layESP.Parent = innerESP

addSwitch(innerESP, "Jogadores", function() return Config.ESP_Players end, function(v) Config.ESP_Players = v end)
addSwitch(innerESP, "NPCs", function() return Config.ESP_NPC end, function(v) Config.ESP_NPC = v end)
addSwitch(innerESP, "Animais", function() return Config.ESP_Animals end, function(v) Config.ESP_Animals = v end)
addSwitch(innerESP, "Minérios", function() return Config.ESP_Ores end, function(v) Config.ESP_Ores = v end)
addSwitch(innerESP, "Loot", function() return Config.ESP_Loot end, function(v) Config.ESP_Loot = v end)
addSwitch(innerESP, "Caixas", function() return Config.ESP_Box end, function(v) Config.ESP_Box = v end)
addSwitch(innerESP, "Preenchimento", function() return Config.ESP_BoxFill end, function(v) Config.ESP_BoxFill = v end)
addSwitch(innerESP, "Bones", function() return Config.ESP_Bones end, function(v) Config.ESP_Bones = v end)
addSwitch(innerESP, "Tracers", function() return Config.ESP_Tracers end, function(v) Config.ESP_Tracers = v end)
addSwitch(innerESP, "Vida", function() return Config.ESP_HealthBar end, function(v) Config.ESP_HealthBar = v end)
addSwitch(innerESP, "Chams", function() return Config.ESP_Chams end, function(v) Config.ESP_Chams = v end)
addSwitch(innerESP, "NoRagdoll", function() return Config.NoRagdoll end, function(v) Config.NoRagdoll = v end)

-- Seção Aimbot
do
    local card = addCard("AIMBOT")
    card.LayoutOrder = 3
    local inner = Instance.new("Frame")
    inner.Size = UDim2.new(1, 0, 0, 0); inner.AutomaticSize = Enum.AutomaticSize.Y
    inner.BackgroundTransparency = 1; inner.LayoutOrder = 4; inner.Parent = Page
    listL.Parent = inner
end

local innerAim = Instance.new("Frame")
innerAim.Size = UDim2.new(1, 0, 0, 0); innerAim.AutomaticSize = Enum.AutomaticSize.Y
innerAim.BackgroundTransparency = 1; innerAim.LayoutOrder = 5; innerAim.Parent = Page
local layAim = Instance.new("UIListLayout"); layAim.Padding = UDim.new(0, 4); layAim.SortOrder = Enum.SortOrder.LayoutOrder; layAim.Parent = innerAim

addSwitch(innerAim, "Aimbot", function() return Config.AimbotEnabled end, function(v) Config.AimbotEnabled = v end)
addSwitch(innerAim, "Silent Aim", function() return Config.SilentAim end, function(v) Config.SilentAim = v end)
addSwitch(innerAim, "Aim Assist", function() return Config.AimAssist end, function(v) Config.AimAssist = v end)
addSlider(innerAim, "Smooth", 0, 10, function() return Config.AimbotSmooth end, function(v) Config.AimbotSmooth = v end)
addSlider(innerAim, "FOV", 20, 600, function() return Config.AimbotFOV end, function(v) Config.AimbotFOV = v end)
addCycle(innerAim, "Hit Part", {"Head", "HumanoidRootPart"}, function() return Config.AimbotHitPart end, function(v) Config.AimbotHitPart = v end)
addCycle(innerAim, "Botão", {"MouseButton2", "MouseButton1", "E"}, function() return Config.AimbotKey end, function(v) Config.AimbotKey = v end)

-- Seção Auto Mine
do
    local card = addCard("AUTO MINE")
    card.LayoutOrder = 6
    local inner = Instance.new("Frame")
    inner.Size = UDim2.new(1, 0, 0, 0); inner.AutomaticSize = Enum.AutomaticSize.Y
    inner.BackgroundTransparency = 1; inner.LayoutOrder = 7; inner.Parent = Page
    listL.Parent = inner
end

local innerMine = Instance.new("Frame")
innerMine.Size = UDim2.new(1, 0, 0, 0); innerMine.AutomaticSize = Enum.AutomaticSize.Y
innerMine.BackgroundTransparency = 1; innerMine.LayoutOrder = 8; innerMine.Parent = Page
local layMine = Instance.new("UIListLayout"); layMine.Padding = UDim.new(0, 4); layMine.SortOrder = Enum.SortOrder.LayoutOrder; layMine.Parent = innerMine

addSwitch(innerMine, "Auto Mine", function() return Config.AutoMine end, function(v) Config.AutoMine = v end)
addCycle(innerMine, "Modo", {"pathfind", "walk", "teleport"}, function() return Config.AutoMineMode end, function(v) Config.AutoMineMode = v end)
addSlider(innerMine, "Raio", 100, 2000, function() return Config.AutoMineRadius end, function(v) Config.AutoMineRadius = v end)
addSwitch(innerMine, "Ocultar vazios", function() return Config.AutoMineHideEmpty end, function(v) Config.AutoMineHideEmpty = v end)

-- Seção Misc / DIAG
do
    local card = addCard("MISC / DIAG")
    card.LayoutOrder = 9
    local inner = Instance.new("Frame")
    inner.Size = UDim2.new(1, 0, 0, 0); inner.AutomaticSize = Enum.AutomaticSize.Y
    inner.BackgroundTransparency = 1; inner.LayoutOrder = 10; inner.Parent = Page
    listL.Parent = inner
end

local innerMisc = Instance.new("Frame")
innerMisc.Size = UDim2.new(1, 0, 0, 0); innerMisc.AutomaticSize = Enum.AutomaticSize.Y
innerMisc.BackgroundTransparency = 1; innerMisc.LayoutOrder = 11; innerMisc.Parent = Page
local layMisc = Instance.new("UIListLayout"); layMisc.Padding = UDim.new(0, 4); layMisc.SortOrder = Enum.SortOrder.LayoutOrder; layMisc.Parent = innerMisc

addSwitch(innerMisc, "Fullbright", function() return Config.Fullbright end, function(v) Config.Fullbright = v; ApplyLighting(false) end)
addSwitch(innerMisc, "No Fog", function() return Config.NoFog end, function(v) Config.NoFog = v; ApplyLighting(false) end)
addSwitch(innerMisc, "Infinite Stamina", function() return Config.InfiniteStamina end, function(v) Config.InfiniteStamina = v end)
addSwitch(innerMisc, "No Fall Damage", function() return Config.NoFallDamage end, function(v) Config.NoFallDamage = v end)
addSwitch(innerMisc, "Infinite Ammo", function() return Config.InfiniteAmmo end, function(v) Config.InfiniteAmmo = v end)
addSwitch(innerMisc, "No Recoil", function() return Config.NoRecoil end, function(v) Config.NoRecoil = v end)
addSwitch(innerMisc, "No Spread", function() return Config.NoSpread end, function(v) Config.NoSpread = v end)
addSwitch(innerMisc, "Instant Reload", function() return Config.InstantReload end, function(v) Config.InstantReload = v end)
addSwitch(innerMisc, "Radar", function() return Config.RadarEnabled end, function(v) Config.RadarEnabled = v end)

-- botões DIAG
local diagNPCBtn = Instance.new("TextButton")
diagNPCBtn.Size = UDim2.new(0, 200, 0, 26); diagNPCBtn.Position = UDim2.new(0, 0, 0, 0)
diagNPCBtn.BackgroundColor3 = Theme.blue; diagNPCBtn.Text = "DIAG NPCs"
diagNPCBtn.TextColor3 = Theme.text; diagNPCBtn.Font = Enum.Font.GothamBold; diagNPCBtn.TextSize = 11
diagNPCBtn.AutoButtonColor = false; diagNPCBtn.Parent = innerMisc
Instance.new("UICorner", diagNPCBtn).CornerRadius = UDim.new(0, 6)
diagNPCBtn.MouseButton1Click:Connect(function()
    print(DiagnoseNPCs())
end)

local diagLootBtn = Instance.new("TextButton")
diagLootBtn.Size = UDim2.new(0, 200, 0, 26); diagLootBtn.BackgroundColor3 = Theme.blue
diagLootBtn.Text = "DIAG Loot"; diagLootBtn.TextColor3 = Theme.text
diagLootBtn.Font = Enum.Font.GothamBold; diagLootBtn.TextSize = 11
diagLootBtn.AutoButtonColor = false; diagLootBtn.Parent = innerMisc
Instance.new("UICorner", diagLootBtn).CornerRadius = UDim.new(0, 6)
diagLootBtn.MouseButton1Click:Connect(function() print(DiagnoseDropped()) end)

local function TogglePanel(v)
    PanelVisible = v
    Main.Visible = v
    ToggleBtn.Visible = not v
end

ToggleBtn.MouseButton1Click:Connect(function() TogglePanel(true) end)
CloseBtn.MouseButton1Click:Connect(function() TogglePanel(false) end)

UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightControl then
        TogglePanel(not PanelVisible)
    end
end)

-- ============================================================
-- LOOP DE RENDER — nil-safe
-- ============================================================
local renderAccum = 0
local lastRadarUpdate = 0

RunService.RenderStepped:Connect(function(dt)
    if not active then return end
    renderAccum = renderAccum + dt
    local minInterval = 1 / math.max(1, Config.RenderHz or 60)
    if renderAccum < minInterval then return end
    renderAccum = 0
    local now = os.clock()
    if Config.AimbotEnabled then UpdateFOVCircle() end
    if now - lastRadarUpdate >= 0.2 then
        UpdateRadar()
        lastRadarUpdate = now
    end

    local cam = Workspace.CurrentCamera
    if not cam then return end
    local my = MyPos()

    local function processRig(rig, entityColor, dist, showBones)
        local hrp = rig:FindFirstChild("HumanoidRootPart") or safeBasePart(rig)
        local head = rig:FindFirstChild("Head", true)
        if not hrp or not hrp:IsA("BasePart") or not validVec3(hrp.Position) then return end
        local topPos
        if head and head:IsA("BasePart") and validVec3(head.Position) then
            topPos = head.Position + Vector3.new(0, 0.6, 0)
        else
            topPos = hrp.Position + Vector3.new(0, 3, 0)
        end
        local botPos = hrp.Position - Vector3.new(0, 3, 0)

        local topS, topOn, topZ = ScreenPos(topPos)
        local botS, botOn, botZ = ScreenPos(botPos)
        local d = EnsureDrawings(rig)

        if topOn and botOn and validNumber(topZ) and validNumber(botZ) and topZ > 0 and botZ > 0 then
            local h = math.abs(botS.Y - topS.Y)
            local w = h * 0.65
            local sp = Vector2.new((topS.X + botS.X) * 0.5, (topS.Y + botS.Y) * 0.5)
            if h > 4 then
                DrawBoxAndHead(d, sp, h, w, entityColor)
                local hum = rig:FindFirstChildOfClass("Humanoid")
                if hum then DrawHealthBar(d, sp, h, w, hum.Health, hum.MaxHealth) end
                if Config.ESP_Distance then
                    if not d.name then d.name = NewDrawing("Text", { Size = 12, Center = true, Outline = true }) end
                    if d.name then d.name.Text = string.format("%s [%dm]", rig.Name, math.floor(dist)); d.name.Position = Vector2.new(sp.X, sp.Y + h / 2 + 6); d.name.Color = entityColor; d.name.Visible = true end
                elseif d.name then d.name.Visible = false end
                if Config.ESP_Tracers then
                    if not d.tracer then d.tracer = NewDrawing("Line", { Thickness = 1, Color = entityColor }) end
                    if d.tracer then d.tracer.From = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y); d.tracer.To = Vector2.new(sp.X, sp.Y + h / 2); d.tracer.Color = entityColor; d.tracer.Visible = true end
                elseif d.tracer then d.tracer.Visible = false end
                if showBones then DrawBones(d, rig, entityColor) elseif d.bones then for _, ln in ipairs(d.bones) do ln.Visible = false end end
                if Config.ESP_Chams then EnsureHighlight(rig, entityColor) end
            end
        else
            HideEntityDrawings(d)
            if highlights[rig] then RemoveHighlight(rig) end
        end
    end

    if Config.ESP_Players then
        for plr, rig in pairs(PlayerModelCache) do
            if rig and rig.Parent and plr ~= LP then
                local pos = getPos(rig)
                if pos and validVec3(pos) and (pos - my).Magnitude <= Config.MaxPlayerDist then
                    local col, _ = getRoleColorForPlayer(plr, rig)
                    processRig(rig, col, (pos - my).Magnitude, true)
                end
            end
        end
    end
    if Config.ESP_NPC then
        for npc, info in pairs(NPCCache) do
            if npc.Parent and info.hp > 0 then
                local pos = getPos(npc)
                if pos and validVec3(pos) and (pos - my).Magnitude <= Config.MaxNPCDist then
                    local col = info.hostile and rgb(Config.Colors.NPCAI) or rgb(Config.Colors.NPC)
                    if info.vendor then col = rgb(Config.Colors.Vendor) end
                    processRig(npc, col, (pos - my).Magnitude, true)
                end
            end
        end
    end
    if Config.ESP_Animals then
        for animal, info in pairs(AnimalCache) do
            if animal.Parent and info.hp > 0 then
                local pos = getPos(animal)
                if pos and validVec3(pos) and (pos - my).Magnitude <= Config.MaxAnimalDist then
                    local col = info.isLeg and rgb(Config.Colors.Legendary) or (info.isHorse and rgb(Config.Colors.Horse) or rgb(Config.Colors.NormalAnimal))
                    processRig(animal, col, (pos - my).Magnitude, false)
                end
            end
        end
    end
    if Config.ESP_Ores and hasDrawing then
        for model, info in pairs(OreCache) do
            if model.Parent and info.bp and info.bp.Parent and validVec3(info.bp.Position) then
                local pos = info.bp.Position
                local dist = (pos - my).Magnitude
                if dist <= Config.MaxOreDist then
                    local sp, on = ScreenPos(pos)
                    local d = EnsureDrawings(model)
                    if on and validVec2(sp) then
                        if not d.name then d.name = NewDrawing("Text", { Size = 12, Center = true, Outline = true }) end
                        if d.name then d.name.Text = info.oreType; d.name.Position = sp; d.name.Color = rgb(Config.Colors.Ore); d.name.Visible = true end
                        if not d.box then d.box = NewDrawing("Square", { Filled = false, Thickness = 1 }) end
                        if d.box then d.box.Size = Vector2.new(20, 20); d.box.Position = Vector2.new(sp.X - 10, sp.Y - 10); d.box.Color = rgb(Config.Colors.Ore); d.box.Visible = true end
                    else
                        HideEntityDrawings(d)
                    end
                end
            end
        end
    end
end)

-- ============================================================
-- CONTRATOS LEGADOS (caso volte a rodar via hub)
-- ============================================================
local function SetVisible(v) active = v and true or false end
local function SetEnabled(v) SetVisible(v) end

_G._ChinonTWW_SetVisible = SetVisible
_G._ChinonTWW_SetEnabled = SetEnabled

_G._ChinonKill = _G._ChinonKill or {}
_G._ChinonKill[PLACE_ID] = function()
    active = false
    TogglePanel(false)
    pcall(function() RunService:UnbindFromRenderStep("ChinonAimbot") end)
    HideAllVisuals()
    if hasDrawing then
        for _, d in pairs(drawings) do
            for _, key in ipairs({"box","fill","headCircle","headPoint","name","tracer","healthBg","healthFg"}) do
                if d[key] then pcall(function() d[key]:Remove() end) end
            end
            if d.bones then for _, ln in ipairs(d.bones) do pcall(function() ln:Remove() end) end end
        end
    end
    for obj, hl in pairs(highlights) do pcall(function() hl:Destroy() end) end
    pcall(function() Gui:Destroy() end)
    ApplyLighting(true)
end

TogglePanel(false)
print("[CHINON TWW] standalone v12.0 carregado. Toggle: RightControl ou botão 'T'.")
