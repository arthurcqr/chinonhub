-- language: Lua, file: scripts/the_wild_west.lua, target: The Wild West (PlaceId 2317712696)
-- CHINON HUB v11.1 — Remove box/fill de animais (mantém chams), adiciona health bars dinâmicas
-- com posição configurável (top/right/left/bottom), otimizado para não redesenhar sem necessidade.

local PLACE_ID = 2317712696
if game.PlaceId ~= PLACE_ID then
    warn("[CHINON HUB] PlaceId mismatch: " .. tostring(game.PlaceId))
    return
end

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local Lighting   = game:GetService("Lighting")
local CS         = game:GetService("CollectionService")
local HttpSvc    = game:GetService("HttpService")
local PathSvc    = game:GetService("PathfindingService")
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

local Config = {
    Language = "pt",

    ESP_Players      = true,
    ESP_NPC          = true,
    ESP_NPCAI        = true,
    ESP_Animals      = true,
    ESP_Legendary    = true,
    ESP_Thunder      = true,
    ESP_Horse        = true,
    ESP_NormalAnimal = false,
    ESP_Ores         = true,
    ESP_Loot         = true,
    ESP_Money        = true,
    ESP_Bounty       = true,
    ESP_Props        = true,
    ESP_Chams        = true,
    ESP_Box          = true,
    ESP_BoxFill      = true,
    ESP_HeadCircle   = true,
    ESP_HeadPoint    = true,
    ESP_Bones        = true,
    ESP_Tracers      = true,
    TracerFrom       = "Bottom",
    ESP_Health       = true,
    ESP_Distance     = true,
    ESP_HealthBar    = true,
    ESP_HealthBarPos = "top", -- "top" | "bottom" | "left" | "right"
    NoRagdoll        = true,

    InfiniteStamina  = false,
    NoFallDamage     = false,
    InfiniteAmmo     = false,
    InstantReload    = false,
    NoRecoil         = false,
    NoSpread         = false,
    NoFireRateDelay  = false,
    SilentAim        = false,
    AimAssist        = false,

    AutoMine              = false,
    AutoMineMode          = "pathfind",
    AutoMineRadius        = 800,
    AutoMineOreTypes      = { Copper = true, Zinc = true, Iron = true, Silver = true, Gold = true, Quartz = true, Coal = true, Limestone = true },
    AutoMineIgnorePickaxe = false,
    AutoMineHideEmpty     = true,
    AutoMineMoveTimeout   = 6.0,
    AutoMineTeleportCooldown = 0.5,

    Colors = {
        TeamColorEnabled = true,
        Outlaw       = { R = 255, G = 46,  B = 59  },
        Officer      = { R = 59,  G = 130, B = 246 },
        Citizen      = { R = 243, G = 244, B = 246 },
        Doctor       = { R = 34,  G = 197, B = 94  },
        Hitman       = { R = 75,  G = 85,  B = 99  },
        PlayerDefault= { R = 255, G = 255, B = 255 },
        Legendary    = { R = 255, G = 140, B = 0   },
        Thunder      = { R = 0,   G = 255, B = 208 },
        NormalAnimal = { R = 156, G = 163, B = 175 },
        Horse        = { R = 232, G = 121, B = 249 },
        NPC          = { R = 250, G = 204, B = 21  },
        NPCAI        = { R = 255, G = 82,  B = 82  },
        Vendor       = { R = 120, G = 180, B = 255 },
        Ore          = { R = 255, G = 215, B = 0   },
        Loot         = { R = 56,  G = 189, B = 248 },
        Money        = { R = 34,  G = 197, B = 94  },
        Bounty       = { R = 255, G = 165, B = 0   },
        GoldBar      = { R = 255, G = 200, B = 0   },
        Prop         = { R = 255, G = 90,  B = 20  },
        ChamsFill    = { R = 230, G = 45,  B = 55  },
        Box          = { R = 255, G = 255, B = 255 },
        BoxFill      = { R = 230, G = 45,  B = 55  },
        Head         = { R = 255, G = 80,  B = 80  },
        FOV          = { R = 230, G = 45,  B = 55  },
        Radar        = { R = 230, G = 45,  B = 55  },
        RadarUser    = { R = 50,  G = 220, B = 255 },
        HealthHigh   = { R = 34,  G = 197, B = 94  },
        HealthMid    = { R = 250, G = 204, B = 21  },
        HealthLow    = { R = 255, G = 60,  B = 60  },
    },

    MaxPlayerDist      = 700,
    MaxAnimalDist      = 1600,
    MaxNPCDist         = 900,
    MaxOreDist         = 900,
    MaxLootDist        = 600,
    MaxMoneyDist       = 700,
    MaxBountyDist      = 700,
    MaxPropDist        = 700,
    LegendaryHPThresh  = 600,
    ThunderParticle    = "Strike2",

    Fullbright         = true,
    NoFog              = true,
    StreamMode         = false,

    AimbotEnabled      = false,
    AimbotKey          = "MouseButton2",
    AimbotHitPart      = "Head",
    AimbotSmooth       = 5.0,
    AimbotFOV          = 300,
    ShowFOV            = true,
    AimbotMaxDist      = 450,
    AimbotVisibleOnly  = false,
    AimbotIgnoreDead   = true,
    AimbotExcludeFriends = true,
    AimbotRecoilControl = false,
    AimbotPlayers      = true,
    AimbotAnimals      = false,
    AimbotNPC          = true,
    AimbotHostileNPCOnly = true,

    RadarEnabled       = true,
    RadarSize          = 160,
    RadarRange         = 320,

    RenderHz           = 60,
    OreRefreshRate     = 1.6,
    Friends            = {},
}

-- ============================================================
-- HELPERS
-- ============================================================
local function rgb(c)
    if type(c) ~= "table" then return Color3.fromRGB(255, 255, 255) end
    return Color3.fromRGB(math.clamp(c.R or 255, 0, 255), math.clamp(c.G or 255, 0, 255), math.clamp(c.B or 255, 0, 255))
end

local function safeBasePart(inst)
    if not inst or not inst.Parent then return nil end
    if inst:IsA("BasePart") then return inst end
    if inst:IsA("Model") then
        if inst.PrimaryPart and inst.PrimaryPart:IsA("BasePart") then return inst.PrimaryPart end
        local common = {
            "HumanoidRootPart", "UpperTorso", "Torso", "LowerTorso",
            "Head", "HRP", "Root", "Body", "RockOre", "Rock", "Main",
        }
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
    if bp then return bp.Position end
    if inst and inst:IsA("Model") then
        local ok, cf = pcall(function() return inst:GetBoundingBox().Position end)
        if ok and cf then return cf end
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

local origLighting = {
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    Brightness = Lighting.Brightness,
    FogEnd = Lighting.FogEnd,
    FogStart = Lighting.FogStart,
}

local function ApplyLighting(force)
    if Config.Fullbright then
        Lighting.Ambient = Color3.fromRGB(255, 255, 255)
        Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
        Lighting.Brightness = 2
    elseif force then
        Lighting.Ambient = origLighting.Ambient
        Lighting.OutdoorAmbient = origLighting.OutdoorAmbient
        Lighting.Brightness = origLighting.Brightness
    end
    if Config.NoFog then
        Lighting.FogEnd = 100000
        Lighting.FogStart = 100000
    elseif force then
        Lighting.FogEnd = origLighting.FogEnd
        Lighting.FogStart = origLighting.FogStart
    end
end
ApplyLighting(false)

task.spawn(function()
    while LP.Parent do
        task.wait(0.4)
        if Config.Fullbright or Config.NoFog then ApplyLighting(false) end
    end
end)

-- ============================================================
-- MÓDULOS EXTRAS
-- ============================================================
task.spawn(function()
    while LP.Parent do
        task.wait(0.25)
        if Config.InfiniteStamina then
            local char = LP.Character
            if char then
                pcall(function() char:SetAttribute("Stamina", 100) end)
                for _, d in ipairs(char:GetDescendants()) do
                    if d:IsA("NumberValue") or d:IsA("IntValue") then
                        local n = string.lower(d.Name)
                        if n:find("stamina") or n:find("energy") then
                            pcall(function() d.Value = 100 end)
                        end
                    end
                end
            end
        end
    end
end)

task.spawn(function()
    while LP.Parent do
        task.wait(0.1)
        if Config.NoFallDamage then
            local char = LP.Character
            if char then
                local root = char:FindFirstChild("HumanoidRootPart")
                if root then
                    local vel = root.AssemblyLinearVelocity
                    if vel.Y < -60 then
                        pcall(function() root.AssemblyLinearVelocity = Vector3.new(vel.X, -10, vel.Z) end)
                    end
                end
            end
        end
    end
end)

local WEAPON_NAME_HINTS = {
    "gun", "rifle", "shotgun", "pistol", "revolver", "carbine", "lemat", "lynx",
    "mule", "winchester", "sawedoff", "peacekeeper", "cattleman", "spencer",
    "yellowboy", "army", "hammerless", "banjo", "holster", "loadoutitem",
}

local function looksLikeWeapon(item)
    local ln = string.lower(item.Name)
    for _, kw in ipairs(WEAPON_NAME_HINTS) do
        if ln:find(kw, 1, true) then return true end
    end
    return item:IsA("Tool")
end

task.spawn(function()
    while LP.Parent do
        task.wait(0.12)
        if Config.InfiniteAmmo or Config.InstantReload or Config.NoRecoil or Config.NoSpread or Config.NoFireRateDelay then
            local containers = {}
            if LP.Character then table.insert(containers, LP.Character) end
            local bp = LP:FindFirstChild("Backpack")
            if bp then table.insert(containers, bp) end
            for _, cont in ipairs(containers) do
                for _, item in ipairs(cont:GetChildren()) do
                    if item:IsA("Tool") or item:IsA("Model") then
                        if looksLikeWeapon(item) then
                            if Config.InfiniteAmmo then
                                pcall(function()
                                    item:SetAttribute("Ammo", 9999)
                                    item:SetAttribute("CurrentAmmo", 9999)
                                    item:SetAttribute("ReserveAmmo", 9999)
                                end)
                            end
                            if Config.InstantReload then
                                pcall(function()
                                    item:SetAttribute("Reloading", false)
                                    item:SetAttribute("IsReloading", false)
                                end)
                            end
                            if Config.NoRecoil then
                                pcall(function()
                                    item:SetAttribute("Recoil", 0)
                                    item:SetAttribute("RecoilX", 0)
                                    item:SetAttribute("RecoilY", 0)
                                    item:SetAttribute("Kick", 0)
                                end)
                            end
                            if Config.NoSpread then
                                pcall(function()
                                    item:SetAttribute("Spread", 0)
                                    item:SetAttribute("Accuracy", 100)
                                end)
                            end
                            if Config.NoFireRateDelay then
                                pcall(function()
                                    item:SetAttribute("FireRate", 0)
                                    item:SetAttribute("FireDelay", 0)
                                    item:SetAttribute("Cooldown", 0)
                                end)
                            end
                            for _, d in ipairs(item:GetDescendants()) do
                                if d:IsA("IntValue") or d:IsA("NumberValue") then
                                    local n = string.lower(d.Name)
                                    if Config.InfiniteAmmo and (n:find("ammo") or n:find("bullet") or n:find("clip") or n:find("mag") or n:find("reserve")) then
                                        pcall(function() d.Value = 9999 end)
                                    end
                                    if Config.NoRecoil and (n:find("recoil") or n:find("kick")) then
                                        pcall(function() d.Value = 0 end)
                                    end
                                    if Config.NoSpread and (n:find("spread") or n:find("accuracy")) then
                                        pcall(function() d.Value = 0 end)
                                    end
                                    if Config.NoFireRateDelay and (n:find("firerate") or n:find("fire_rate") or n:find("cooldown") or n:find("delay")) then
                                        pcall(function() d.Value = 0 end)
                                    end
                                elseif d:IsA("BoolValue") then
                                    local n = string.lower(d.Name)
                                    if Config.InstantReload and (n:find("reload") or n:find("loading")) then
                                        pcall(function() d.Value = false end)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end)

local function IsVisible(targetPos, rig)
    local cam = Workspace.CurrentCamera
    if not cam then return false end
    local origin = cam.CFrame.Position
    local dir = targetPos - origin
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local exclude = {}
    if LP.Character then table.insert(exclude, LP.Character) end
    if rig then table.insert(exclude, rig) end
    params.FilterDescendantsInstances = exclude
    local hit = Workspace:Raycast(origin, dir, params)
    if not hit then return true end
    if rig and hit.Instance:IsDescendantOf(rig) then return true end
    return false
end

local function ScreenPos(worldPos)
    local cam = Workspace.CurrentCamera
    if not cam then return Vector2.new(0, 0), false, 0 end
    local v, onScreen = cam:WorldToViewportPoint(worldPos)
    local vp = cam.ViewportSize
    local inBounds = v.Z > 0 and v.X >= 0 and v.X <= vp.X and v.Y >= 0 and v.Y <= vp.Y
    return Vector2.new(v.X, v.Y), onScreen and inBounds, v.Z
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
                    if part and part:IsA("BasePart") then
                        local dist3 = (part.Position - my).Magnitude
                        if dist3 <= maxDist then
                            local sp, on = ScreenPos(part.Position)
                            if on then
                                local d2 = (sp - center).Magnitude
                                if d2 < bestD then
                                    best, bestPart, bestD = rig, part, d2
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

task.spawn(function()
    while LP.Parent do
        task.wait(0.1)
        if Config.SilentAim then
            local _, part = FindNearestTarget(Config.AimbotMaxDist)
            if part and part:IsA("BasePart") then
                local cam = Workspace.CurrentCamera
                if cam then
                    local cur = cam.CFrame
                    local newCF = CFrame.new(cur.Position, part.Position)
                    cam.CFrame = cur:Lerp(newCF, 0.35)
                end
            end
        end
    end
end)

task.spawn(function()
    while LP.Parent do
        task.wait(0.05)
        if Config.AimAssist then
            local _, part = FindNearestTarget(Config.AimbotMaxDist)
            if part and part:IsA("BasePart") then
                local cam = Workspace.CurrentCamera
                if cam then
                    local cur = cam.CFrame
                    local newCF = CFrame.new(cur.Position, part.Position)
                    cam.CFrame = cur:Lerp(newCF, 0.15)
                end
            end
        end
    end
end)

-- ============================================================
-- ROLE DETECTOR (players)
-- ============================================================
local function getRoleColorForPlayer(plr, rig)
    local C = Config.Colors
    if not C.TeamColorEnabled then return rgb(C.PlayerDefault), "Player" end
    if IsFriend(plr) then return rgb(C.Doctor), "Amigo" end

    local clues = {}
    pcall(function()
        if plr.Team then table.insert(clues, tostring(plr.Team.Name)) end
    end)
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
        pcall(function()
            for _, tag in ipairs(CS:GetTags(rig)) do table.insert(clues, tag) end
        end)
    end

    local combined = string.lower(table.concat(clues, " "))
    if combined:find("outlaw") or combined:find("bandit") or combined:find("criminal") or combined:find("robber") or combined:find("bandido") then
        return rgb(C.Outlaw), "Bandido"
    end
    if combined:find("lawman") or combined:find("officer") or combined:find("sheriff") or combined:find("deputy") or combined:find("police") or combined:find("oficial") or combined:find("xerife") then
        return rgb(C.Officer), "Oficial"
    end
    if combined:find("doctor") or combined:find("medic") or combined:find("healer") or combined:find("doutor") then
        return rgb(C.Doctor), "Doutor"
    end
    if combined:find("hitman") or combined:find("assassin") or combined:find("bounty") or combined:find("mercenary") or combined:find("pistoleiro") then
        return rgb(C.Hitman), "Hitman"
    end
    if combined:find("citizen") or combined:find("civilian") or combined:find("cidadao") then
        return rgb(C.Citizen), "Cidadao"
    end
    return rgb(C.PlayerDefault), "Cidadao"
end

-- ============================================================
-- DRAWING POOL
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

local drawings = {}
local highlights = {}

local function EnsureHighlight(model, color)
    if not Config.ESP_Chams or not model or not model.Parent then return end
    local hl = highlights[model]
    if not hl then
        local ok, newHl = pcall(function()
            local h = Instance.new("Highlight")
            h.Name = "ChinonHubESP"
            h.FillColor = color
            h.OutlineColor = color
            h.FillTransparency = 0.72
            h.OutlineTransparency = 0.05
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.Adornee = model
            h.Parent = model
            return h
        end)
        if ok and newHl then highlights[model] = newHl end
    else
        hl.FillColor = color
        hl.OutlineColor = color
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
-- SCANNERS
-- ============================================================
local PlayerModelCache = {}
local AnimalCache      = {}
local NPCCache         = {}
local OreCache         = {}
local LootCache        = {}
local MoneyCache       = {}
local BountyCache      = {}
local GoldBarCache     = {}
local PropCache        = {}
local ThunderCache     = {}

local ANIMAL_KEYWORDS = {
    "bison", "bear", "wolf", "deer", "boar", "cougar", "coyote",
    "alligator", "crocodile", "snake", "elk", "moose", "fox",
    "buffalo", "vulture", "eagle", "rabbit", "beaver", "cow",
    "pig", "sheep", "goat", "chicken", "bull", "ram", "lizard",
    "scorpion", "armadillo", "panther", "jaguar", "tiger", "lion",
}

local VENDOR_NAME_HINTS = {
    "shopkeeper", "vendor", "merchant", "store", "generalstore", "gunsmith",
    "blacksmith", "bartender", "banker", "teller", "stable", "horse",
    "postmaster", "mayor", "doctor", "saloon", "innkeeper", "trapper",
    "butcher", "tailor", "carpenter", "farmer", "miner",
}

local COMBAT_NPC_HINTS = {
    "bandit", "outlaw", "enemy", "hostile", "soldier", "gunman",
    "shooter", "combat", "merc", "boss", "mob", "robber", "criminal",
    "sharpshooter", "general", "lawman", "sheriff", "deputy", "guard",
    "prison", "military", "bodyguard", "hitman",
}

local function isAnimalName(name)
    local ln = string.lower(name)
    for _, kw in ipairs(ANIMAL_KEYWORDS) do
        if ln:find(kw, 1, true) then return true end
    end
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
                if at:find("buy") or at:find("shop") or at:find("talk") or at:find("comprar")
                    or at:find("loja") or at:find("falar") or at:find("open") or at:find("trade")
                    or ot:find("shop") or ot:find("store") or ot:find("loja") or ot:find("vendor")
                    or ot:find("merchant") or ot:find("blacksmith") or ot:find("gunsmith") then
                    return true
                end
            end
            if c:IsA("Folder") or c:IsA("Model") or c:IsA("BasePart") then
                if rec(c, depth + 1) then return true end
            end
        end
        return false
    end
    return rec(model, 0)
end

local function hasWeaponChild(model)
    local function checkChildren(inst)
        for _, c in ipairs(inst:GetChildren()) do
            local n = string.lower(c.Name)
            if n:find("loadoutitem") or n:find("rifle") or n:find("shotgun") or n:find("revolver")
                or n:find("pistol") or n:find("carbine") or n:find("lemat") or n:find("lynx")
                or n:find("mule") or n:find("banjo") or n:find("peacekeeper") or n:find("cattleman")
                or n:find("holster") or n:find("army") or n:find("model3") or n:find("hammerless")
                or n:find("yellowboy") or n:find("spencer") or n:find("winchester") or n:find("sawedoff") then
                return true
            end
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

    local isVendorPrompt = hasVendorPrompt(model)
    local isVendorName = false
    for _, kw in ipairs(VENDOR_NAME_HINTS) do
        if nameLower:find(kw, 1, true) or displayLower:find(kw, 1, true) then
            isVendorName = true
            break
        end
    end
    local isVendor = isVendorPrompt or isVendorName

    local hasWeapon = hasWeaponChild(model)

    local isCombatKeyword = false
    for _, kw in ipairs(COMBAT_NPC_HINTS) do
        if nameLower:find(kw, 1, true) or displayLower:find(kw, 1, true) then
            isCombatKeyword = true
            break
        end
    end

    local isCombatTag = false
    for _, tag in ipairs(CS:GetTags(model)) do
        local lt = string.lower(tag)
        for _, kw in ipairs(COMBAT_NPC_HINTS) do
            if lt:find(kw, 1, true) then isCombatTag = true; break end
        end
        if isCombatTag then break end
    end

    local isHostileAttr = model:GetAttribute("Hostile") == true
        or model:GetAttribute("IsEnemy") == true
        or model:GetAttribute("IsAI") == true

    local root = model:FindFirstChild("HumanoidRootPart") or safeBasePart(model)
    local moving = false
    local movingTowardMe = false
    if root then
        local pos = root.Position
        local last = lastNPCPos[model]
        lastNPCPos[model] = pos
        if last and (pos - last).Magnitude > 0.5 then
            moving = true
            local myPos = MyPos()
            local toMe = (myPos - pos)
            local vel = (pos - last)
            if toMe.Magnitude > 1 and vel.Magnitude > 0.1 then
                local dot = toMe.Unit:Dot(vel.Unit)
                if dot > 0.3 then movingTowardMe = true end
            end
        end
    end

    local hostile = false
    if isVendor and hasWeapon then
        hostile = true
    elseif isCombatKeyword and hasWeapon then
        hostile = true
    elseif isCombatTag then
        hostile = true
    elseif isHostileAttr then
        hostile = true
    elseif movingTowardMe and hasWeapon then
        hostile = true
    end

    local class
    if hostile then
        class = "combat"
    elseif isVendor then
        class = "vendor"
    else
        class = "civilian"
    end

    return class, hostile, isVendor, hasWeapon, movingTowardMe
end

-- LOOT WHITELIST
local LOOT_WHITELIST = {
    ["MoneyBag"] = "money", ["Money_Bag"] = "money", ["CashBag"] = "money", ["Cash_Bag"] = "money",
    ["CoinPurse"] = "money", ["GoldPile"] = "goldbar", ["GoldBar"] = "goldbar", ["Gold_Bar"] = "goldbar",
    ["GoldNugget"] = "goldbar", ["BountyBag"] = "bounty", ["Bounty_Bag"] = "bounty", ["Bounty"] = "bounty",
    ["LootBag"] = "bag", ["Loot_Bag"] = "bag", ["Pouch"] = "bag", ["Sack"] = "bag",
    ["Arch_SackSimple"] = "bag", ["RolledUpSleepingBag"] = "bag", ["CashRegister"] = "register",
    ["GearChest"] = "chest", ["Chest"] = "chest", ["Safe"] = "safe", ["Lockbox"] = "safe",
    ["Hide"] = "hide", ["Pelt"] = "hide", ["Fur"] = "hide", ["Tooth"] = "tooth", ["Fang"] = "tooth",
    ["Claw"] = "tooth", ["Horn"] = "tooth", ["Antler"] = "tooth", ["Meat"] = "meat", ["Venison"] = "meat",
    ["CopperOre"] = "ore", ["ZincOre"] = "ore", ["IronOre"] = "ore", ["SilverOre"] = "ore",
    ["GoldOre"] = "ore", ["QuartzOre"] = "ore", ["CoalOre"] = "ore", ["LimestoneOre"] = "ore",
    ["Ore"] = "ore", ["Nugget"] = "ore", ["Ruby"] = "gem", ["Emerald"] = "gem", ["Sapphire"] = "gem",
    ["Diamond"] = "gem", ["UncutRuby"] = "gem", ["Watermelon"] = "food", ["Apple"] = "food",
    ["Banana"] = "food", ["Berry"] = "food", ["Ammo"] = "supply", ["Bullet"] = "supply",
    ["Dynamite"] = "supply", ["Powder"] = "supply", ["Herb"] = "supply", ["Whiskey"] = "supply",
    ["Tonic"] = "supply",
}

local LOOT_KEYWORD_FALLBACK = {
    money = { "moneybag", "cashbag", "coinpurse", "goldpile", "goldbar" },
    bounty = { "bountybag" },
    bag = { "lootbag", "rolledsleepingbag", "arch_sacksimple", "pouch", "sack" },
    register = { "cashregister" },
    chest = { "gearchest", "chest" },
    safe = { "safe", "lockbox" },
    hide = { "hide", "pelt", "fur" },
    tooth = { "tooth", "fang", "claw", "horn", "antler" },
    meat = { "meat", "venison" },
    ore = { "copperore", "zincore", "ironore", "silverore", "goldore", "quartzore", "coalore", "limestoneore" },
    gem = { "ruby", "emerald", "sapphire", "diamond" },
    food = { "watermelon", "apple", "banana", "berry" },
    supply = { "ammo", "bullet", "dynamite", "powder", "herb", "whiskey", "tonic" },
}

local function classifyLootName(name)
    local raw = tostring(name or "")
    if LOOT_WHITELIST[raw] then return LOOT_WHITELIST[raw] end
    local ln = string.lower(raw)
    for cat, kws in pairs(LOOT_KEYWORD_FALLBACK) do
        for _, kw in ipairs(kws) do
            if ln:find(kw, 1, true) then return cat end
        end
    end
    return nil
end

local BAD_KEYWORDS = {
    "body", "scope", "barrel", "stock", "trigger", "grip", "cylinder",
    "revolver", "rifle", "shotgun", "pistol", "gun", "weapon", "tool",
    "hat", "shirt", "pants", "arm", "leg", "torso", "head",
    "character", "humanoid", "chair", "cabinet", "table", "crate", "box",
    "door", "window", "fence", "wall", "floor", "roof", "stair",
}

local PROP_KEYWORDS = {
    "barrel", "explosive", "tnt", "dynamite", "powder", "keg", "bomb",
    "explosivo", "barril",
}

local function isBadName(name)
    local ln = string.lower(name)
    for _, kw in ipairs(BAD_KEYWORDS) do
        if ln == string.lower(kw) or ln:find(kw, 1, true) then return true end
    end
    return false
end

local function isDescendantOfCharacterOrTool(obj)
    if not obj then return true end
    if LP.Character and (obj == LP.Character or obj:IsDescendantOf(LP.Character)) then return true end
    if LP:FindFirstChild("Backpack") and obj:IsDescendantOf(LP.Backpack) then return true end
    for plr, rig in pairs(PlayerModelCache) do
        if rig and (obj == rig or obj:IsDescendantOf(rig)) then return true end
    end
    for animal, _ in pairs(AnimalCache) do
        if animal and (obj == animal or obj:IsDescendantOf(animal)) then return true end
    end
    for npc, _ in pairs(NPCCache) do
        if npc and (obj == npc or obj:IsDescendantOf(npc)) then return true end
    end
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
        if plr ~= LP and not PlayerModelCache[plr] and plr.Character then
            PlayerModelCache[plr] = plr.Character
        end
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
            local isLeg = maxHp >= Config.LegendaryHPThresh
                or model:GetAttribute("Legendary") == true
                or model:GetAttribute("IsLegendary") == true
                or string.lower(model.Name):find("legend", 1, true) ~= nil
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
        NPCCache[model] = {
            hp = hum.Health, maxHp = hum.MaxHealth or 0,
            name = model.Name,
            displayName = hum.DisplayName or model.Name,
            class = cls,
            isAI = hostile,
            isVendor = isVendor,
            hostile = hostile,
            vendor = isVendor,
            hasWeapon = hasWeapon,
            movingToward = movingToward,
        }
    end
    if NPCRoot then
        for _, m in ipairs(NPCRoot:GetChildren()) do consider(m) end
    end
    if Entities then
        for _, m in ipairs(Entities:GetChildren()) do consider(m) end
    end
    for _, child in ipairs(Workspace:GetChildren()) do
        if child:IsA("Model") and child:FindFirstChildOfClass("Humanoid") then consider(child) end
    end
    for _, tag in ipairs({"NPC", "AI", "Enemy", "Bandit", "Guard", "Mob", "Vendor", "Shop", "Merchant"}) do
        for _, obj in ipairs(CS:GetTagged(tag)) do consider(obj) end
    end
end

local ORE_KEYWORDS = {
    "copper", "zinc", "iron", "silver", "gold", "quartz", "coal",
    "limestone", "ruby", "emerald", "sapphire", "diamond", "gem",
    "ore", "nugget",
}

local function scanOres()
    OreCache = {}
    if not MiningRoot or not MiningRoot.Parent then return end
    for _, oreFolder in ipairs(MiningRoot:GetChildren()) do
        local oreType = oreFolder.Name
        for _, model in ipairs(oreFolder:GetChildren()) do
            if model:IsA("Model") or model:IsA("BasePart") then
                local bp = safeBasePart(model)
                if bp and bp.Transparency < 0.9 then
                    local remaining = 1
                    local depleted = false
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
                                for _, kw in ipairs(ORE_KEYWORDS) do
                                    if dn:find(kw, 1, true) then
                                        remaining = 2
                                        break
                                    end
                                end
                            end
                        end
                    end
                    if not depleted and remaining > 0 then
                        OreCache[model] = { bp = bp, oreType = oreType, remaining = remaining }
                    end
                end
            end
        end
    end
end

local function scanDropped()
    LootCache = {}
    MoneyCache = {}
    BountyCache = {}
    GoldBarCache = {}
    local seen = {}

    local function considerItem(obj)
        if not obj or not obj.Parent or seen[obj] then return end
        seen[obj] = true
        if isDescendantOfCharacterOrTool(obj) then return end
        if obj:FindFirstChildOfClass("Humanoid") or obj:FindFirstChildOfClass("VehicleSeat") then return end
        local hasPrompt = obj:FindFirstChildOfClass("ProximityPrompt") ~= nil
            or obj:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
        local hasClick = obj:FindFirstChildOfClass("ClickDetector") ~= nil
            or obj:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
        local cat = classifyLootName(obj.Name)
        if not (hasPrompt or hasClick or cat ~= nil) then return end
        if isBadName(obj.Name) then return end
        local pos = getPos(obj)
        if not pos then return end

        if cat == "money" then
            MoneyCache[obj] = { pos = pos, name = obj.Name, category = "money" }
            return
        end
        if cat == "bounty" then
            BountyCache[obj] = { pos = pos, name = obj.Name, category = "bounty" }
            return
        end
        if cat == "goldbar" then
            GoldBarCache[obj] = { pos = pos, name = obj.Name, category = "goldbar" }
            return
        end
        if cat then
            LootCache[obj] = { pos = pos, name = obj.Name, category = cat }
            return
        end
    end

    for _, containerName in ipairs({"DroppedItems", "Items", "Loot", "Pickups", "Drops", "WORKSPACE_Interactables"}) do
        local cont = Workspace:FindFirstChild(containerName)
        if cont then scanTree(cont, 2, considerItem) end
    end

    for _, child in ipairs(Workspace:GetChildren()) do
        if child:IsA("Model") or child:IsA("BasePart") then
            considerItem(child)
        end
    end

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
        for _, kw in ipairs(PROP_KEYWORDS) do
            if ln:find(kw, 1, true) then isProp = true; break end
        end
        if not isProp then
            for _, tag in ipairs(CS:GetTags(obj)) do
                local lt = string.lower(tag)
                for _, kw in ipairs(PROP_KEYWORDS) do
                    if lt:find(kw, 1, true) then isProp = true; break end
                end
            end
        end
        if isProp then
            local pos = getPos(obj)
            if pos then PropCache[obj] = { pos = pos, name = obj.Name } end
        end
    end
    scanTree(Workspace, 2, function(c)
        if c:IsA("Model") or c:IsA("BasePart") then consider(c) end
    end)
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
                    if desc.Name == Config.ThunderParticle or n:find("strike", 1, true) or n:find("thunder", 1, true) or n:find("lightning", 1, true) then
                        found = true
                    end
                end
            end)
            if found then ThunderCache[d] = true end
        end
    end
end

task.spawn(function() while LP.Parent do pcall(scanPlayers); task.wait(0.6) end end)
task.spawn(function() while LP.Parent do pcall(scanAnimals); task.wait(1.5) end end)
task.spawn(function() while LP.Parent do pcall(scanNPCs); task.wait(1.0) end end)
task.spawn(function() while LP.Parent do pcall(scanOres); task.wait(Config.OreRefreshRate) end end)
task.spawn(function() while LP.Parent do pcall(scanDropped); task.wait(1.5) end end)
task.spawn(function() while LP.Parent do pcall(scanProps); task.wait(2.5) end end)
task.spawn(function() while LP.Parent do pcall(scanThunder); task.wait(3.0) end end)

-- ============================================================
-- AUTO MINE
-- ============================================================
local autoMineState = {
    active = false,
    target = nil,
    path = nil,
    waypoints = nil,
    wpIdx = 1,
    lastPos = nil,
    stuckTimer = 0,
    lastTeleport = 0,
}

local function pickAutoMineTarget()
    local my = MyPos()
    local best, bestDist = nil, Config.AutoMineRadius
    for model, info in pairs(OreCache) do
        if model.Parent and info.bp and info.bp.Parent then
            if not (Config.AutoMineHideEmpty and info.remaining <= 0) then
                local oreLower = string.lower(info.oreType)
                local allowed = false
                for oreKey, enabled in pairs(Config.AutoMineOreTypes) do
                    if enabled and oreLower:find(string.lower(oreKey), 1, true) then
                        allowed = true
                        break
                    end
                end
                if allowed then
                    local dist = (info.bp.Position - my).Magnitude
                    if dist < bestDist and dist > 4 then
                        best, bestDist = model, dist
                    end
                end
            end
        end
    end
    return best, bestDist
end

local function buildPath(targetPos)
    local char = LP.Character
    if not char then return nil end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local path = PathSvc:CreatePath({
        AgentRadius = 2.0,
        AgentHeight = 5.0,
        AgentCanJump = true,
        WaypointSpacing = 4,
    })
    local ok, err = pcall(function()
        path:ComputeAsync(root.Position, targetPos)
    end)
    if not ok or path.Status ~= Enum.PathStatus.Success then
        return nil
    end
    return path
end

local function autoMineStep()
    if not Config.AutoMine then
        autoMineState.active = false
        autoMineState.target = nil
        autoMineState.path = nil
        autoMineState.waypoints = nil
        return
    end

    local char = LP.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root then return end

    local now = os.clock()

    if not autoMineState.target or not autoMineState.target.Parent or not OreCache[autoMineState.target] then
        local target, dist = pickAutoMineTarget()
        if target then
            autoMineState.target = target
            autoMineState.path = nil
            autoMineState.waypoints = nil
            autoMineState.wpIdx = 1
            autoMineState.stuckTimer = 0
            autoMineState.lastPos = root.Position
            if Config.AutoMineMode == "teleport" then
                local info = OreCache[target]
                if info and info.bp and now - autoMineState.lastTeleport >= Config.AutoMineTeleportCooldown then
                    root.CFrame = CFrame.new(info.bp.Position + Vector3.new(0, 3, 0))
                    autoMineState.lastTeleport = now
                end
            end
        else
            autoMineState.target = nil
            hum:Move(Vector3.new(0, 0, 0), false)
            return
        end
    end

    local target = autoMineState.target
    local info = OreCache[target]
    if not info or not info.bp then
        autoMineState.target = nil
        return
    end

    local targetPos = info.bp.Position
    local myPos = root.Position
    local dist = (targetPos - myPos).Magnitude

    if dist <= 6 then
        hum:Move(Vector3.new(0, 0, 0), false)
        local prompt = target:FindFirstChildWhichIsA("ProximityPrompt", true)
        if prompt then
            pcall(function() prompt:InputHoldBegin() end)
        end
        if not OreCache[target] or OreCache[target].remaining <= 0 then
            autoMineState.target = nil
            autoMineState.path = nil
            autoMineState.waypoints = nil
        end
        return
    end

    if Config.AutoMineMode == "teleport" then
        if now - autoMineState.lastTeleport >= Config.AutoMineTeleportCooldown then
            root.CFrame = CFrame.new(targetPos + Vector3.new(0, 3, 0))
            autoMineState.lastTeleport = now
        end
        return
    end

    if Config.AutoMineMode == "pathfind" then
        if not autoMineState.path or autoMineState.path.Status ~= Enum.PathStatus.Success then
            autoMineState.path = buildPath(targetPos)
            if autoMineState.path then
                autoMineState.waypoints = autoMineState.path:GetWaypoints()
                autoMineState.wpIdx = 1
            else
                hum:MoveTo(targetPos)
                return
            end
        end

        local wps = autoMineState.waypoints
        if wps and autoMineState.wpIdx <= #wps then
            local wp = wps[autoMineState.wpIdx]
            if wp.Action == Enum.PathWaypointAction.Jump then
                hum.Jump = true
            end
            hum:MoveTo(wp.Position)
            if (wp.Position - myPos).Magnitude < 3 then
                autoMineState.wpIdx = autoMineState.wpIdx + 1
            end
        else
            hum:MoveTo(targetPos)
        end

        if autoMineState.lastPos and (myPos - autoMineState.lastPos).Magnitude < 1 then
            autoMineState.stuckTimer = autoMineState.stuckTimer + 0.25
            if autoMineState.stuckTimer > 3.0 then
                autoMineState.path = nil
                autoMineState.waypoints = nil
                autoMineState.target = nil
                autoMineState.stuckTimer = 0
            end
        else
            autoMineState.stuckTimer = 0
        end
        autoMineState.lastPos = myPos
        return
    end

    hum:MoveTo(targetPos)
    if autoMineState.lastPos and (myPos - autoMineState.lastPos).Magnitude < 1 then
        autoMineState.stuckTimer = autoMineState.stuckTimer + 0.25
        if autoMineState.stuckTimer > 2.0 then
            autoMineState.target = nil
            autoMineState.stuckTimer = 0
        end
    else
        autoMineState.stuckTimer = 0
    end
    autoMineState.lastPos = myPos
end

task.spawn(function()
    while LP.Parent do
        task.wait(0.2)
        if Config.AutoMine then
            pcall(autoMineStep)
        end
    end
end)

-- ============================================================
-- DIAGNÓSTICO
-- ============================================================
local function DiagnoseNPCs()
    local lines = {}
    table.insert(lines, "=== CHINON NPC DIAG v11.1 ===")
    table.insert(lines, "PlaceId: " .. tostring(game.PlaceId))
    table.insert(lines, "Tempo: " .. os.date("%H:%M:%S"))

    local roots = {}
    local function addRoot(name, inst)
        if inst then table.insert(roots, { name = name, inst = inst }) end
    end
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
        for k, v in pairs(model:GetAttributes()) do
            if type(v) ~= "table" and type(v) ~= "Instance" then
                table.insert(attrs, tostring(k) .. "=" .. tostring(v))
            end
        end
        local tags = CS:GetTags(model)
        local dn = hum and hum.DisplayName or "nil"
        table.insert(lines, string.format(
            "[%s] %s | display=%s | class=%s hostile=%s vendor=%s weapon=%s prompt=%s toward=%s | attrs={%s} | tags={%s} | parent=%s",
            parentName, model.Name, dn, cls,
            tostring(hostile), tostring(isVendor),
            tostring(weapon), tostring(prompt), tostring(movingToward),
            table.concat(attrs, ","), table.concat(tags, ","),
            model.Parent and model.Parent:GetFullName() or "nil"
        ))
    end

    for _, r in ipairs(roots) do
        if r.inst then
            scanTree(r.inst, 2, function(c)
                if c:IsA("Model") then inspect(c, r.name) end
            end)
        end
    end
    for _, c in ipairs(Workspace:GetChildren()) do
        if c:IsA("Model") and c:FindFirstChildOfClass("Humanoid") then
            inspect(c, "Workspace")
        end
    end

    return table.concat(lines, "\n")
end

local function DiagnoseDropped()
    local lines = {}
    table.insert(lines, "=== CHINON LOOT DIAG v11.1 ===")
    table.insert(lines, "PlaceId: " .. tostring(game.PlaceId))
    table.insert(lines, "Tempo: " .. os.date("%H:%M:%S"))

    local seen = {}
    local count = 0

    local function inspect(obj, parentName)
        if not obj or not obj.Parent or seen[obj] then return end
        seen[obj] = true
        if obj:FindFirstChildOfClass("Humanoid") then return end
        if isDescendantOfCharacterOrTool(obj) then return end

        local hasPrompt = obj:FindFirstChildOfClass("ProximityPrompt") ~= nil
            or obj:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
        local hasClick = obj:FindFirstChildOfClass("ClickDetector") ~= nil
            or obj:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
        local cat = classifyLootName(obj.Name)
        if not (hasPrompt or hasClick or cat ~= nil) then return end
        if isBadName(obj.Name) then return end

        local pos = getPos(obj)
        if not pos then return end

        local attrs = {}
        for k, v in pairs(obj:GetAttributes()) do
            if type(v) ~= "table" and type(v) ~= "Instance" then
                table.insert(attrs, tostring(k) .. "=" .. tostring(v))
            end
        end
        local tags = CS:GetTags(obj)
        count = count + 1
        table.insert(lines, string.format(
            "[%s] %s | class=%s | cat=%s | prompt=%s click=%s | pos=%.0f,%.0f,%.0f | attrs={%s} | tags={%s} | parent=%s",
            parentName, obj.Name, obj.ClassName, tostring(cat or "none"),
            tostring(hasPrompt), tostring(hasClick),
            pos.X, pos.Y, pos.Z,
            table.concat(attrs, ","), table.concat(tags, ","),
            obj.Parent and obj.Parent:GetFullName() or "nil"
        ))
    end

    scanTree(Workspace, 2, function(c)
        if c:IsA("Model") or c:IsA("BasePart") then inspect(c, "Workspace") end
    end)

    table.insert(lines, string.format("Total encontrado: %d", count))
    return table.concat(lines, "\n")
end

-- ============================================================
-- AIMBOT
-- ============================================================
local function isAimbotKeyDown()
    if Config.AimbotKey == "MouseButton2" then
        return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    elseif Config.AimbotKey == "MouseButton1" then
        return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
    else
        local ok, kc = pcall(function() return Enum.KeyCode[Config.AimbotKey] end)
        return ok and kc and UIS:IsKeyDown(kc) or false
    end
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
        if not hitPart or not hitPart:IsA("BasePart") then return end
        local dist3 = (hitPart.Position - my).Magnitude
        if dist3 > Config.AimbotMaxDist then return end
        local sp, onScreen = ScreenPos(hitPart.Position)
        if not onScreen then return end
        local d2 = (sp - center).Magnitude
        if d2 < bestDist and (not Config.AimbotVisibleOnly or IsVisible(hitPart.Position, rig)) then
            best, bestPart, bestDist = rig, hitPart, d2
        end
    end

    if Config.AimbotPlayers then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and not (Config.AimbotExcludeFriends and IsFriend(plr)) then
                consider(PlayerModelCache[plr] or plr.Character)
            end
        end
    end
    if Config.AimbotAnimals then
        for animal, info in pairs(AnimalCache) do
            if animal.Parent and info.hp > 0 then consider(animal) end
        end
    end
    if Config.AimbotNPC then
        for npc, info in pairs(NPCCache) do
            if npc.Parent and info.hp > 0 then
                if (not Config.AimbotHostileNPCOnly) or info.hostile then
                    consider(npc)
                end
            end
        end
    end
    return best, bestPart
end

local function ApplyAimbot(dt)
    if not Config.AimbotEnabled or Config.StreamMode then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    if not isAimbotKeyDown() then return end

    local _, part = FindAimTarget()
    if part and part:IsA("BasePart") then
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
    if not Config.AimbotEnabled or not Config.ShowFOV or Config.StreamMode then
        if fovCircle then fovCircle.Visible = false end
        return
    end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    if not fovCircle then
        fovCircle = NewDrawing("Circle", {
            Thickness = 1.5, Filled = false,
            Color = rgb(Config.Colors.FOV),
            Visible = true,
        })
    end
    if fovCircle then
        fovCircle.Radius = Config.AimbotFOV
        fovCircle.Color = rgb(Config.Colors.FOV)
        fovCircle.Position = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
        fovCircle.Visible = true
    end
end

-- ============================================================
-- NORAGDOLL
-- ============================================================
task.spawn(function()
    while LP.Parent do
        task.wait(0.08)
        if Config.NoRagdoll then
            local char = LP.Character
            if char then
                local hum = char:FindFirstChildOfClass("Humanoid")
                if hum then
                    if hum.PlatformStand then
                        hum.PlatformStand = false
                        pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
                    end
                end
                for _, c in ipairs(char:GetChildren()) do
                    if c:IsA("BallSocketConstraint") then c.Enabled = false end
                end
            end
        end
    end
end)

-- ============================================================
-- RADAR
-- ============================================================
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
        radarBg = NewDrawing("Square", {
            Size = Vector2.new(Config.RadarSize, Config.RadarSize),
            Color = Color3.fromRGB(14, 14, 18), Thickness = 0, Filled = true,
            Transparency = 0.35, Visible = true,
        })
        radarBorder = NewDrawing("Square", {
            Size = Vector2.new(Config.RadarSize, Config.RadarSize),
            Color = rgb(Config.Colors.Radar), Thickness = 1, Filled = false, Visible = true,
        })
        radarCenter = NewDrawing("Circle", {
            Radius = 4, Color = rgb(Config.Colors.RadarUser), Filled = true, Visible = true,
        })
    end
    local letters = CompassLetters()
    for _, pos in ipairs({"N", "S", "W", "E"}) do
        if not radarLabels[pos] then
            radarLabels[pos] = NewDrawing("Text", {
                Size = 12, Center = true, Outline = true,
                Color = rgb(Config.Colors.Radar), Visible = true,
                Text = letters[pos] or pos,
            })
        end
    end
end

local function UpdateRadar()
    if not hasDrawing then return end
    if not Config.RadarEnabled or Config.StreamMode then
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
    radarBg.Size = Vector2.new(Config.RadarSize, Config.RadarSize)
    radarBg.Position = Vector2.new(baseX, baseY)
    radarBorder.Size = Vector2.new(Config.RadarSize, Config.RadarSize)
    radarBorder.Position = Vector2.new(baseX, baseY)
    radarBorder.Color = rgb(Config.Colors.Radar)
    radarBg.Visible = true
    radarBorder.Visible = true

    local cx0 = baseX + Config.RadarSize / 2
    local cy0 = baseY + Config.RadarSize / 2
    if radarCenter then
        radarCenter.Position = Vector2.new(cx0, cy0)
        radarCenter.Color = rgb(Config.Colors.RadarUser)
        radarCenter.Visible = true
    end

    local letters = CompassLetters()
    local lblPos = {
        N = Vector2.new(cx0, baseY + 8),
        S = Vector2.new(cx0, baseY + Config.RadarSize - 8),
        W = Vector2.new(baseX + 10, cy0),
        E = Vector2.new(baseX + Config.RadarSize - 10, cy0),
    }
    for k, v in pairs(lblPos) do
        local l = radarLabels[k]
        if l then
            l.Text = letters[k] or k
            l.Position = v
            l.Color = rgb(Config.Colors.Radar)
            l.Visible = true
        end
    end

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
                    local r = (dist / Config.RadarRange) * (Config.RadarSize / 2 - 5)
                    local cx = cx0 + math.sin(ang) * r
                    local cy = cy0 + math.cos(ang) * r
                    local dot = radarDots[plr]
                    if not dot then
                        dot = NewDrawing("Circle", { Radius = 3, Color = Color3.fromRGB(255, 255, 255), Filled = true, Visible = true })
                        radarDots[plr] = dot
                    end
                    if dot then
                        dot.Position = Vector2.new(cx, cy)
                        dot.Color = getRoleColorForPlayer(plr, rig)
                        dot.Visible = true
                        seen[plr] = true
                    end
                end
            end
        end
    end
    for plr, dot in pairs(radarDots) do
        if not seen[plr] and dot then pcall(function() dot.Visible = false end) end
    end
end

-- ============================================================
-- ESP RENDER
-- ============================================================
local seenFrame = {}
local lastRender = 0
local errorCooldown = 0

local function EnsureDrawings(obj)
    local d = drawings[obj]
    if not d then
        d = {}
        drawings[obj] = d
    end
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
    if d.bones then
        for _, ln in ipairs(d.bones) do pcall(function() ln.Visible = false end) end
    end
end

-- Health bar com cor dinâmica
local function HealthColor(ratio)
    local C = Config.Colors
    if ratio >= 0.6 then return rgb(C.HealthHigh)
    elseif ratio >= 0.3 then return rgb(C.HealthMid)
    else return rgb(C.HealthLow) end
end

local function DrawHealthBar(d, sp, h, w, hp, maxHp)
    if not Config.ESP_HealthBar or not hasDrawing then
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

    if pos == "top" then
        bgPos = Vector2.new(sp.X - barW / 2, sp.Y - h / 2 - 24)
        fgSize = Vector2.new(barW * ratio, barH)
        fgPos = bgPos
    elseif pos == "bottom" then
        bgPos = Vector2.new(sp.X - barW / 2, sp.Y + h / 2 + 10)
        fgSize = Vector2.new(barW * ratio, barH)
        fgPos = bgPos
    elseif pos == "left" then
        bgPos = Vector2.new(sp.X - w / 2 - 12, sp.Y - barH / 2)
        fgSize = Vector2.new(barW * ratio, barH)
        fgPos = bgPos
    else -- right
        bgPos = Vector2.new(sp.X + w / 2 + 4, sp.Y - barH / 2)
        fgSize = Vector2.new(barW * ratio, barH)
        fgPos = bgPos
    end

    if not d.healthBg then
        d.healthBg = NewDrawing("Square", { Filled = true, Thickness = 0, Color = Color3.fromRGB(20, 20, 20), Transparency = 0.25, Size = Vector2.new(barW, barH) })
    end
    if not d.healthFg then
        d.healthFg = NewDrawing("Square", { Filled = true, Thickness = 0 })
    end
    if d.healthBg then
        d.healthBg.Size = Vector2.new(barW, barH)
        d.healthBg.Position = bgPos
        d.healthBg.Visible = true
    end
    if d.healthFg then
        d.healthFg.Size = fgSize
        d.healthFg.Position = fgPos
        d.healthFg.Color = HealthColor(ratio)
        d.healthFg.Visible = true
    end
end

local function DrawBoxAndHead(d, sp, h, w, entityColor)
    if not hasDrawing then return end
    if Config.ESP_BoxFill then
        if not d.fill then
            d.fill = NewDrawing("Square", { Filled = true, Thickness = 0, Transparency = 0.76 })
        end
        if d.fill then
            d.fill.Size = Vector2.new(w, h)
            d.fill.Position = Vector2.new(sp.X - w / 2, sp.Y - h / 2)
            d.fill.Color = entityColor
            d.fill.Visible = true
        end
    elseif d.fill then d.fill.Visible = false end

    if Config.ESP_Box then
        if not d.box then d.box = NewDrawing("Square", { Filled = false, Thickness = 1.5 }) end
        if d.box then
            d.box.Size = Vector2.new(w, h)
            d.box.Position = Vector2.new(sp.X - w / 2, sp.Y - h / 2)
            d.box.Color = rgb(Config.Colors.Box)
            d.box.Visible = true
        end
    elseif d.box then d.box.Visible = false end

    local headY = sp.Y - h / 2 + math.max(w * 0.18, 5)
    if Config.ESP_HeadCircle then
        if not d.headCircle then d.headCircle = NewDrawing("Circle", { Filled = false, Thickness = 1.5 }) end
        if d.headCircle then
            d.headCircle.Position = Vector2.new(sp.X, headY)
            d.headCircle.Radius = math.clamp(w * 0.18, 3, 14)
            d.headCircle.Color = entityColor
            d.headCircle.Visible = true
        end
    elseif d.headCircle then d.headCircle.Visible = false end

    if Config.ESP_HeadPoint then
        if not d.headPoint then d.headPoint = NewDrawing("Circle", { Filled = true, Radius = 2 }) end
        if d.headPoint then
            d.headPoint.Position = Vector2.new(sp.X, headY)
            d.headPoint.Color = entityColor
            d.headPoint.Visible = true
        end
    elseif d.headPoint then d.headPoint.Visible = false end
end

local BONE_PAIRS = {
    {"Head", "UpperTorso"}, {"Head", "Torso"},
    {"UpperTorso", "LowerTorso"}, {"UpperTorso", "Torso"},
    {"UpperTorso", "LeftUpperArm"}, {"Torso", "Left Arm"},
    {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
    {"UpperTorso", "RightUpperArm"}, {"Torso", "Right Arm"},
    {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
    {"LowerTorso", "LeftUpperLeg"}, {"Torso", "Left Leg"},
    {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
    {"LowerTorso", "RightUpperLeg"}, {"Torso", "Right Leg"},
    {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
}

local function DrawBones(d, rig, entityColor)
    if not Config.ESP_Bones or not hasDrawing or not rig then
        if d.bones then for _, ln in ipairs(d.bones) do pcall(function() ln.Visible = false end) end end
        return
    end
    d.bones = d.bones or {}
    local idx = 0
    local cache = {}
    local function partPos(name)
        if cache[name] ~= nil then return cache[name] end
        local p = rig:FindFirstChild(name, true)
        if p and p:IsA("BasePart") then
            local sp, on = ScreenPos(p.Position)
            cache[name] = on and sp or false
        else
            cache[name] = false
        end
        return cache[name]
    end
    for _, pair in ipairs(BONE_PAIRS) do
        local a = partPos(pair[1])
        local b = partPos(pair[2])
        if a and b and (a - b).Magnitude > 2 then
            idx = idx + 1
            local ln = d.bones[idx]
            if not ln then
                ln = NewDrawing("Line", { Thickness = 1, Transparency = 0.25, Color = entityColor })
                d.bones[idx] = ln
            end
            if ln then
                ln.From = a
                ln.To = b
                ln.Color = entityColor
                ln.Visible = true
            end
        end
    end
    for i = idx + 1, #d.bones do
        pcall(function() d.bones[i].Visible = false end)
    end
end

local function DrawTracer(d, sp, entityColor)
    if not Config.ESP_Tracers or not hasDrawing then
        if d.tracer then d.tracer.Visible = false end
        return
    end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local from = (Config.TracerFrom == "Top") and Vector2.new(vp.X / 2, 0) or Vector2.new(vp.X / 2, vp.Y)
    if not d.tracer then
        d.tracer = NewDrawing("Line", { Thickness = 1, Transparency = 0.35 })
    end
    if d.tracer then
        d.tracer.From = from
        d.tracer.To = sp
        d.tracer.Color = entityColor
        d.tracer.Visible = true
    end
end

local function RenderESP()
    local now = os.clock()
    if now - lastRender < 1 / Config.RenderHz then return end
    lastRender = now
    if now < errorCooldown then return end

    if Config.StreamMode then
        for _, d in pairs(drawings) do HideEntityDrawings(d) end
        for obj, _ in pairs(highlights) do RemoveHighlight(obj) end
        return
    end

    seenFrame = {}
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local my = MyPos()
    local C = Config.Colors

    local ok, err = pcall(function()
        if Config.ESP_Players then
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= LP then
                    local rig = PlayerModelCache[plr] or plr.Character
                    if rig and rig.Parent then
                        local hum = rig:FindFirstChildOfClass("Humanoid")
                        local pos3 = getPos(rig)
                        if pos3 and (not hum or hum.Health > 0) then
                            local dist = (pos3 - my).Magnitude
                            local d = drawings[rig]
                            if dist <= Config.MaxPlayerDist then
                                local col = getRoleColorForPlayer(plr, rig)
                                EnsureHighlight(rig, col)
                                local sp, onScreen = ScreenPos(pos3 + Vector3.new(0, 2, 0))
                                if onScreen then
                                    seenFrame[rig] = true
                                    local h = math.clamp(1400 / math.max(dist, 1), 22, 260)
                                    local w = h * 0.52
                                    d = EnsureDrawings(rig)
                                    DrawBoxAndHead(d, sp, h, w, col)
                                    DrawBones(d, rig, col)
                                    DrawTracer(d, sp, col)
                                    if not d.name then d.name = NewDrawing("Text", { Size = 13, Center = true, Outline = true }) end
                                    if d.name then
                                        local hpTxt = Config.ESP_Health and hum and string.format(" [%d]", math.floor(hum.Health)) or ""
                                        local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                        d.name.Text = plr.Name .. hpTxt .. distTxt
                                        d.name.Color = col
                                        d.name.Position = Vector2.new(sp.X, sp.Y - h / 2 - 12)
                                        d.name.Visible = true
                                    end
                                    if hum then
                                        DrawHealthBar(d, sp, h, w, hum.Health, hum.MaxHealth)
                                    end
                                else
                                    HideEntityDrawings(d)
                                end
                            else
                                HideEntityDrawings(d)
                            end
                        end
                    end
                end
            end
        end

        if Config.ESP_NPC then
            for npc, info in pairs(NPCCache) do
                if npc.Parent then
                    local show = false
                    local col = rgb(C.NPC)
                    local prefix = "[NPC] "
                    if info.hostile then
                        show = Config.ESP_NPCAI
                        col = rgb(C.NPCAI)
                        prefix = "[HOSTIL] "
                    elseif info.isVendor then
                        show = Config.ESP_NPC
                        col = rgb(C.Vendor)
                        prefix = "[VENDOR] "
                    else
                        show = Config.ESP_NPC
                        col = rgb(C.NPC)
                        prefix = "[CIV] "
                    end
                    local d = drawings[npc]
                    if show then
                        local pos3 = getPos(npc)
                        if pos3 then
                            local dist = (pos3 - my).Magnitude
                            if dist <= Config.MaxNPCDist then
                                EnsureHighlight(npc, col)
                                local sp, onScreen = ScreenPos(pos3 + Vector3.new(0, 2, 0))
                                if onScreen then
                                    seenFrame[npc] = true
                                    local h = math.clamp(1300 / math.max(dist, 1), 22, 240)
                                    local w = h * 0.52
                                    d = EnsureDrawings(npc)
                                    DrawBoxAndHead(d, sp, h, w, col)
                                    DrawBones(d, npc, col)
                                    DrawTracer(d, sp, col)
                                    if not d.name then d.name = NewDrawing("Text", { Size = 12, Center = true, Outline = true }) end
                                    if d.name then
                                        local hpTxt = Config.ESP_Health and string.format(" [%d]", math.floor(info.hp)) or ""
                                        local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                        d.name.Text = prefix .. tostring(info.displayName or npc.Name) .. hpTxt .. distTxt
                                        d.name.Color = col
                                        d.name.Position = Vector2.new(sp.X, sp.Y - h / 2 - 12)
                                        d.name.Visible = true
                                    end
                                    DrawHealthBar(d, sp, h, w, info.hp, info.maxHp)
                                else
                                    HideEntityDrawings(d)
                                end
                            else
                                HideEntityDrawings(d)
                            end
                        end
                    else
                        HideEntityDrawings(d)
                    end
                end
            end
        end

        if Config.ESP_Animals then
            for animal, info in pairs(AnimalCache) do
                if animal.Parent then
                    local isThunder = ThunderCache[animal] == true
                    local show = false
                    local color = rgb(C.NormalAnimal)
                    local prefix = ""
                    if isThunder and Config.ESP_Thunder then
                        show = true; color = rgb(C.Thunder); prefix = "⚡ "
                    elseif info.isLeg and Config.ESP_Legendary then
                        show = true; color = rgb(C.Legendary); prefix = "★ "
                    elseif info.isHorse and Config.ESP_Horse then
                        show = true; color = rgb(C.Horse); prefix = "🐎 "
                    elseif Config.ESP_NormalAnimal then
                        show = true; color = rgb(C.NormalAnimal)
                    end
                    local d = drawings[animal]
                    if show then
                        local pos3 = getPos(animal)
                        if pos3 then
                            local dist = (pos3 - my).Magnitude
                            if dist <= Config.MaxAnimalDist then
                                EnsureHighlight(animal, color)
                                local sp, onScreen = ScreenPos(pos3 + Vector3.new(0, 2, 0))
                                if onScreen then
                                    seenFrame[animal] = true
                                    -- ANIMAIS: sem box/fill, só chams + nome + health bar
                                    d = EnsureDrawings(animal)
                                    -- Garantir que box/fill/headCircle/headPoint fiquem escondidos
                                    if d.box then d.box.Visible = false end
                                    if d.fill then d.fill.Visible = false end
                                    if d.headCircle then d.headCircle.Visible = false end
                                    if d.headPoint then d.headPoint.Visible = false end
                                    DrawBones(d, animal, color)
                                    DrawTracer(d, sp, color)
                                    local h = math.clamp(1400 / math.max(dist, 1), 20, 220)
                                    local w = h * 0.62
                                    if not d.name then d.name = NewDrawing("Text", { Size = 12, Center = true, Outline = true }) end
                                    if d.name then
                                        local hpTxt = Config.ESP_Health and string.format(" [%d]", math.floor(info.hp)) or ""
                                        local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                        d.name.Text = prefix .. animal.Name .. hpTxt .. distTxt
                                        d.name.Color = color
                                        d.name.Position = Vector2.new(sp.X, sp.Y - h / 2 - 12)
                                        d.name.Visible = true
                                    end
                                    DrawHealthBar(d, sp, h, w, info.hp, info.maxHp)
                                else
                                    HideEntityDrawings(d)
                                end
                            else
                                HideEntityDrawings(d)
                            end
                        end
                    else
                        HideEntityDrawings(d)
                    end
                end
            end
        end

        if Config.ESP_Ores then
            for model, info in pairs(OreCache) do
                if model.Parent and info.bp and info.bp.Parent then
                    local pos3 = info.bp.Position
                    local dist = (pos3 - my).Magnitude
                    local d = drawings[model]
                    if dist <= Config.MaxOreDist then
                        local color = rgb(C.Ore)
                        EnsureHighlight(model, color)
                        local sp, onScreen = ScreenPos(pos3 + Vector3.new(0, 1.5, 0))
                        if onScreen then
                            seenFrame[model] = true
                            d = EnsureDrawings(model)
                            if not d.name then d.name = NewDrawing("Text", { Size = 12, Center = true, Outline = true }) end
                            if d.name then
                                local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                d.name.Text = string.format("%s [%d]%s", info.oreType, info.remaining, distTxt)
                                d.name.Color = color
                                d.name.Position = sp
                                d.name.Visible = true
                            end
                        else
                            HideEntityDrawings(d)
                        end
                    else
                        HideEntityDrawings(d)
                    end
                end
            end
        end

        if Config.ESP_Money then
            for obj, info in pairs(MoneyCache) do
                if obj.Parent and info.pos then
                    local dist = (info.pos - my).Magnitude
                    local d = drawings[obj]
                    if dist <= Config.MaxMoneyDist then
                        local color = rgb(C.Money)
                        EnsureHighlight(obj, color)
                        local sp, onScreen = ScreenPos(info.pos + Vector3.new(0, 1, 0))
                        if onScreen then
                            seenFrame[obj] = true
                            d = EnsureDrawings(obj)
                            if not d.name then d.name = NewDrawing("Text", { Size = 12, Center = true, Outline = true }) end
                            if d.name then
                                local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                d.name.Text = "[$] " .. tostring(info.name or obj.Name) .. distTxt
                                d.name.Color = color
                                d.name.Position = sp
                                d.name.Visible = true
                            end
                        else
                            HideEntityDrawings(d)
                        end
                    else
                        HideEntityDrawings(d)
                    end
                end
            end
        end

        if Config.ESP_Bounty then
            for obj, info in pairs(BountyCache) do
                if obj.Parent and info.pos then
                    local dist = (info.pos - my).Magnitude
                    local d = drawings[obj]
                    if dist <= Config.MaxBountyDist then
                        local color = rgb(C.Bounty)
                        EnsureHighlight(obj, color)
                        local sp, onScreen = ScreenPos(info.pos + Vector3.new(0, 1, 0))
                        if onScreen then
                            seenFrame[obj] = true
                            d = EnsureDrawings(obj)
                            if not d.name then d.name = NewDrawing("Text", { Size = 12, Center = true, Outline = true }) end
                            if d.name then
                                local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                d.name.Text = "[BOUNTY] " .. tostring(info.name or obj.Name) .. distTxt
                                d.name.Color = color
                                d.name.Position = sp
                                d.name.Visible = true
                            end
                        else
                            HideEntityDrawings(d)
                        end
                    else
                        HideEntityDrawings(d)
                    end
                end
            end
        end

        if Config.ESP_Loot then
            for obj, info in pairs(GoldBarCache) do
                if obj.Parent and info.pos then
                    local dist = (info.pos - my).Magnitude
                    local d = drawings[obj]
                    if dist <= Config.MaxLootDist then
                        local color = rgb(C.GoldBar)
                        EnsureHighlight(obj, color)
                        local sp, onScreen = ScreenPos(info.pos + Vector3.new(0, 1, 0))
                        if onScreen then
                            seenFrame[obj] = true
                            d = EnsureDrawings(obj)
                            if not d.name then d.name = NewDrawing("Text", { Size = 12, Center = true, Outline = true }) end
                            if d.name then
                                local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                d.name.Text = "[GOLD] " .. tostring(info.name or obj.Name) .. distTxt
                                d.name.Color = color
                                d.name.Position = sp
                                d.name.Visible = true
                            end
                        else
                            HideEntityDrawings(d)
                        end
                    else
                        HideEntityDrawings(d)
                    end
                end
            end

            for obj, info in pairs(LootCache) do
                if obj.Parent and info.pos then
                    local dist = (info.pos - my).Magnitude
                    local d = drawings[obj]
                    if dist <= Config.MaxLootDist then
                        local color = rgb(C.Loot)
                        EnsureHighlight(obj, color)
                        local sp, onScreen = ScreenPos(info.pos + Vector3.new(0, 1, 0))
                        if onScreen then
                            seenFrame[obj] = true
                            d = EnsureDrawings(obj)
                            if not d.name then d.name = NewDrawing("Text", { Size = 12, Center = true, Outline = true }) end
                            if d.name then
                                local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                d.name.Text = "[" .. string.upper(info.category or "LOOT") .. "] " .. tostring(info.name or obj.Name) .. distTxt
                                d.name.Color = color
                                d.name.Position = sp
                                d.name.Visible = true
                            end
                        else
                            HideEntityDrawings(d)
                        end
                    else
                        HideEntityDrawings(d)
                    end
                end
            end
        end

        if Config.ESP_Props then
            for obj, info in pairs(PropCache) do
                if obj.Parent and info.pos then
                    local dist = (info.pos - my).Magnitude
                    local d = drawings[obj]
                    if dist <= Config.MaxPropDist then
                        local color = rgb(C.Prop)
                        EnsureHighlight(obj, color)
                        local sp, onScreen = ScreenPos(info.pos + Vector3.new(0, 1, 0))
                        if onScreen then
                            seenFrame[obj] = true
                            d = EnsureDrawings(obj)
                            if not d.name then d.name = NewDrawing("Text", { Size = 12, Center = true, Outline = true }) end
                            if d.name then
                                local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                d.name.Text = "[PROP] " .. tostring(info.name or obj.Name) .. distTxt
                                d.name.Color = color
                                d.name.Position = sp
                                d.name.Visible = true
                            end
                        else
                            HideEntityDrawings(d)
                        end
                    else
                        HideEntityDrawings(d)
                    end
                end
            end
        end

        for obj, d in pairs(drawings) do
            if not seenFrame[obj] then
                HideEntityDrawings(d)
            end
        end
    end)

    if not ok then
        errorCooldown = now + 1
        warn("[CHINON HUB] RenderESP erro: " .. tostring(err))
    end

    UpdateRadar()
    UpdateFOVCircle()
end

RunService:BindToRenderStep("ChinonESP", Enum.RenderPriority.Camera.Value + 1, RenderESP)

-- ============================================================
-- EXPORTS + TOGGLE CTRL DIREITO
-- ============================================================
_G._ChinonTWW_OpenMenu = function()
end

_G._ChinonTWW_SetVisible = function(v)
end

UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.RightControl then
        if _G._ChinonHub_Toggle then
            pcall(_G._ChinonHub_Toggle)
        end
    end
end)

_G._ChinonKill = _G._ChinonKill or {}
_G._ChinonKill[PLACE_ID] = function()
    Config.ESP_Players = false
    Config.ESP_NPC = false
    Config.ESP_NPCAI = false
    Config.ESP_Animals = false
    Config.ESP_Ores = false
    Config.ESP_Loot = false
    Config.ESP_Money = false
    Config.ESP_Bounty = false
    Config.ESP_Props = false
    Config.ESP_Chams = false
    Config.AimbotEnabled = false
    Config.AutoMine = false
    Config.RadarEnabled = false
    Config.Fullbright = false
    Config.NoFog = false
    ApplyLighting(true)
    for obj, d in pairs(drawings) do
        HideEntityDrawings(d)
    end
    for obj, _ in pairs(highlights) do
        RemoveHighlight(obj)
    end
    pcall(function() RunService:UnbindFromRenderStep("ChinonESP") end)
    pcall(function() RunService:UnbindFromRenderStep("ChinonAimbot") end)
    print("[CHINON HUB] TWW kill executado.")
end

print("[CHINON HUB] TWW v11.1 carregado. Box/fill removido de animais, health bars dinâmicas ativas.")
