-- language: Lua, file: scripts/the_wild_west.lua, target: The Wild West (PlaceId 2317712696)
-- CHINON HUB v9.6 — DIAG de itens dropados, ESP classificado (money/bounty/bag/hide/tooth/meat/ore/food/supply),
-- props explosivos, NPC combativo por arma/DisplayName, aimbot RenderPriority.Last, combat expandido.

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
        Ore          = { R = 255, G = 215, B = 0   },
        Loot         = { R = 56,  G = 189, B = 248 },
        Money        = { R = 34,  G = 197, B = 94  },
        Bounty       = { R = 255, G = 165, B = 0   },
        Prop         = { R = 255, G = 90,  B = 20  },
        ChamsFill    = { R = 230, G = 45,  B = 55  },
        Box          = { R = 255, G = 255, B = 255 },
        BoxFill      = { R = 230, G = 45,  B = 55  },
        Head         = { R = 255, G = 80,  B = 80  },
        FOV          = { R = 230, G = 45,  B = 55  },
        Radar        = { R = 230, G = 45,  B = 55  },
        RadarUser    = { R = 50,  G = 220, B = 255 },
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
-- ROLE DETECTOR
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
-- SCANNERS + COMBAT NPC + LOOT CLASSIFICATION
-- ============================================================
local PlayerModelCache = {}
local AnimalCache      = {}
local NPCCache         = {}
local OreCache         = {}
local LootCache        = {}
local MoneyCache       = {}
local BountyCache      = {}
local PropCache        = {}
local ThunderCache     = {}

local ANIMAL_KEYWORDS = {
    "bison", "bear", "wolf", "deer", "boar", "cougar", "coyote",
    "alligator", "crocodile", "snake", "elk", "moose", "fox",
    "buffalo", "vulture", "eagle", "rabbit", "beaver", "cow",
    "pig", "sheep", "goat", "chicken", "bull", "ram", "lizard",
    "scorpion", "armadillo", "panther", "jaguar", "tiger", "lion",
}

local NPC_AI_KEYWORDS = {
    "bandit", "outlaw", "enemy", "hostile", "soldier",
    "gunman", "shooter", "ai", "combat", "merc", "boss", "mob",
    "robber", "criminal", "sharpshooter", "general", "lawman",
    "sheriff", "deputy",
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
        if depth > 3 then return false end
        for _, c in ipairs(inst:GetChildren()) do
            if c:IsA("ProximityPrompt") then
                local at = string.lower(tostring(c.ActionText or ""))
                local ot = string.lower(tostring(c.ObjectText or ""))
                if at:find("buy") or at:find("shop") or at:find("talk") or at:find("comprar") or at:find("loja") or at:find("falar")
                    or ot:find("shop") or ot:find("store") or ot:find("loja") or ot:find("vendor") then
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

local function isCombatNPC(model, hum)
    if hasVendorPrompt(model) then return false end
    if hasWeaponChild(model) then return true end
    if NPCRoot and model.Parent == NPCRoot then return true end
    local dn = string.lower(tostring(hum.DisplayName or ""))
    for _, kw in ipairs(NPC_AI_KEYWORDS) do
        if dn:find(kw, 1, true) then return true end
    end
    local root = model:FindFirstChild("HumanoidRootPart") or safeBasePart(model)
    if root then
        local pos = root.Position
        local last = lastNPCPos[model]
        lastNPCPos[model] = pos
        if last and (pos - last).Magnitude > 0.5 then return true end
    end
    if model:GetAttribute("IsAI") == true or model:GetAttribute("Hostile") == true or model:GetAttribute("IsEnemy") == true then
        return true
    end
    for _, tag in ipairs(CS:GetTags(model)) do
        local lt = string.lower(tag)
        if lt:find("bandit") or lt:find("outlaw") or lt:find("lawman") or lt:find("military") or lt:find("guard") or lt:find("shooter") then
            return true
        end
    end
    return false
end

-- Categorias de loot (para classificar o que caiu no chão)
local LOOT_CATEGORIES = {
    money  = { "moneybag", "money_bag", "cashbag", "cash_bag", "money", "cash", "coin", "goldbar", "gold_bar" },
    bounty = { "bountybag", "bounty_bag", "bounty", "reward" },
    bag    = { "lootbag", "loot_bag", "bag", "pouch", "sack" },
    hide   = { "hide", "pelt", "fur", "skin", "leather" },
    tooth  = { "tooth", "teeth", "claw", "fang", "horn", "antler", "bone" },
    meat   = { "meat", "venison", "steak", "beef", "pork", "carcass" },
    ore    = { "ore", "nugget", "copper", "iron", "silver", "gold", "coal", "quartz", "crystal", "diamond", "ruby", "emerald", "sapphire", "gem" },
    food   = { "watermelon", "melon", "apple", "banana", "berry", "fruit", "food", "ration" },
    supply = { "ammo", "bullet", "dynamite", "powder", "herb", "plant", "bottle", "whiskey", "tonic", "supply", "crate", "chest", "pickup" },
}

local function classifyLootName(name)
    local ln = string.lower(tostring(name or ""))
    for cat, kws in pairs(LOOT_CATEGORIES) do
        for _, kw in ipairs(kws) do
            if ln:find(kw, 1, true) then return cat end
        end
    end
    return nil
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
        local vendor = hasVendorPrompt(model)
        local combat = (not vendor) and isCombatNPC(model, hum)
        NPCCache[model] = {
            hp = hum.Health, maxHp = hum.MaxHealth or 0,
            name = model.Name,
            displayName = hum.DisplayName or model.Name,
            isAI = combat,
            vendor = vendor,
            hasWeapon = hasWeaponChild(model),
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
    for _, tag in ipairs({"NPC", "AI", "Enemy", "Bandit", "Guard", "Mob", "Vendor", "Shop"}) do
        for _, obj in ipairs(CS:GetTagged(tag)) do consider(obj) end
    end
end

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
                    if not depleted and remaining > 0 then
                        OreCache[model] = { bp = bp, oreType = oreType, remaining = remaining }
                    end
                end
            end
        end
    end
end

local BAD_KEYWORDS = {
    "body", "scope", "scopeBody", "barrel", "stock", "trigger", "grip", "cylinder",
    "revolver", "rifle", "shotgun", "pistol", "gun", "weapon", "tool", "hat", "shirt", "pants",
    "arm", "leg", "torso", "head", "character", "humanoid",
}
local PROP_KEYWORDS = {
    "barrel", "explosive", "tnt", "dynamite", "powder", "keg", "bomb", "explosivo", "barril",
}

local function isBadName(name)
    local ln = string.lower(name)
    for _, kw in ipairs(BAD_KEYWORDS) do
        if ln == string.lower(kw) then return true end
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

local function scanDropped()
    LootCache = {}
    MoneyCache = {}
    BountyCache = {}
    local seen = {}

    local function considerItem(obj)
        if not obj or not obj.Parent or seen[obj] then return end
        seen[obj] = true
        if isDescendantOfCharacterOrTool(obj) then return end
        if obj:FindFirstChildOfClass("Humanoid") or obj:FindFirstChildOfClass("VehicleSeat") then return end
        local ln = string.lower(obj.Name)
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
        if cat then
            LootCache[obj] = { pos = pos, name = obj.Name, category = cat }
            return
        end
        -- fallback: prompt/click sem nome reconhecido
        if hasPrompt or hasClick then
            LootCache[obj] = { pos = pos, name = obj.Name, category = "loot" }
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

    for _, tag in ipairs({"Money", "Cash", "MoneyBag", "GoldBar", "DroppedItem", "DroppedItems", "Loot", "LootChest", "Pickup", "Watermelon", "Food", "Item", "BountyBag", "LootBag", "Hide", "Pelt", "Tooth", "Meat"}) do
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
-- DIAGNÓSTICO DE NPC + ITENS DROPADOS
-- ============================================================
local function DiagnoseNPCs()
    local lines = {}
    table.insert(lines, "=== CHINON NPC DIAG ===")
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
        local root = model:FindFirstChild("HumanoidRootPart") or safeBasePart(model)
        local weapon = hasWeaponChild(model)
        local prompt = hasVendorPrompt(model)
        local moving = false
        if root then
            local pos = root.Position
            local last = lastNPCPos[model]
            lastNPCPos[model] = pos
            if last and (pos - last).Magnitude > 0.5 then moving = true end
        end
        local attrs = {}
        for k, v in pairs(model:GetAttributes()) do
            if type(v) ~= "table" and type(v) ~= "Instance" then
                table.insert(attrs, tostring(k) .. "=" .. tostring(v))
            end
        end
        local tags = CS:GetTags(model)
        local team = "nil"
        local plr = Players:FindFirstChild(model.Name)
        if plr and plr.Team then team = plr.Team.Name end
        local dn = hum and hum.DisplayName or "nil"
        table.insert(lines, string.format(
            "[%s] %s | display=%s | hum=%s weapon=%s prompt=%s moving=%s team=%s | attrs={%s} | tags={%s} | parent=%s",
            parentName, model.Name, dn,
            tostring(hum ~= nil), tostring(weapon), tostring(prompt), tostring(moving),
            team, table.concat(attrs, ","), table.concat(tags, ","),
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
    table.insert(lines, "=== CHINON LOOT DIAG ===")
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

        local pos = getPos(obj)
        if not pos then return end

        local promptInfo = ""
        local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
        if prompt then
            promptInfo = string.format("prompt(action=%s,object=%s)", tostring(prompt.ActionText), tostring(prompt.ObjectText))
        end
        local attrs = {}
        for k, v in pairs(obj:GetAttributes()) do
            if type(v) ~= "table" and type(v) ~= "Instance" then
                table.insert(attrs, tostring(k) .. "=" .. tostring(v))
            end
        end
        local tags = CS:GetTags(obj)
        local bp = safeBasePart(obj)
        local sizeStr = "nil"
        if bp then
            sizeStr = string.format("%.1f,%.1f,%.1f", bp.Size.X, bp.Size.Y, bp.Size.Z)
        end
        count = count + 1
        table.insert(lines, string.format(
            "[%s] %s | class=%s | cat=%s | prompt=%s | click=%s | pos=%.0f,%.0f,%.0f | size=%s | %s | attrs={%s} | tags={%s} | parent=%s",
            parentName, obj.Name, obj.ClassName, tostring(cat or "none"),
            tostring(hasPrompt), tostring(hasClick),
            pos.X, pos.Y, pos.Z, sizeStr, promptInfo,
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
            if npc.Parent and info.hp > 0 and info.isAI then
                consider(npc)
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
    if d.bones then
        for _, ln in ipairs(d.bones) do pcall(function() ln.Visible = false end) end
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
                    local show = (info.isAI and Config.ESP_NPCAI) or ((not info.isAI) and Config.ESP_NPC)
                    local d = drawings[npc]
                    if show then
                        local pos3 = getPos(npc)
                        if pos3 then
                            local dist = (pos3 - my).Magnitude
                            if dist <= Config.MaxNPCDist then
                                local col = info.isAI and rgb(C.NPCAI) or rgb(C.NPC)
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
                                        local tag = info.vendor and "[VENDOR] " or (info.isAI and "[NPC IA] " or "[NPC] ")
                                        local hpTxt = Config.ESP_Health and string.format(" [%d]", math.floor(info.hp)) or ""
                                        local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                        d.name.Text = tag .. tostring(info.displayName or npc.Name) .. hpTxt .. distTxt
                                        d.name.Color = col
                                        d.name.Position = Vector2.new(sp.X, sp.Y - h / 2 - 12)
                                        d.name.Visible = true
                                    end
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
                                    local h = math.clamp(1400 / math.max(dist, 1), 20, 220)
                                    local w = h * 0.62
                                    d = EnsureDrawings(animal)
                                    DrawBoxAndHead(d, sp, h, w, color)
                                    DrawBones(d, animal, color)
                                    DrawTracer(d, sp, color)
                                    if not d.name then d.name = NewDrawing("Text", { Size = 12, Center = true, Outline = true }) end
                                    if d.name then
                                        local hpTxt = Config.ESP_Health and string.format(" [%d]", math.floor(info.hp)) or ""
                                        local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                        d.name.Text = prefix .. animal.Name .. hpTxt .. distTxt
                                        d.name.Color = color
                                        d.name.Position = Vector2.new(sp.X, sp.Y - h / 2 - 12)
                                        d.name.Visible = true
                                    end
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
                                local catTxt = string.upper(tostring(info.category or "LOOT"))
                                d.name.Text = "[" .. catTxt .. "] " .. tostring(info.name or obj.Name) .. distTxt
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
                                d.name.Text = "[EXPLOSIVO] " .. tostring(info.name or obj.Name) .. distTxt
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
    end)

    if not ok then
        errorCooldown = now + 1.0
        warn("[CHINON HUB] RenderESP erro: " .. tostring(err))
    end

    local deadObjs = {}
    for obj, _ in pairs(drawings) do
        if not obj or not obj.Parent then table.insert(deadObjs, obj) end
    end
    for _, obj in ipairs(deadObjs) do
        local d = drawings[obj]
        if d then
            for _, inst in pairs(d) do
                if type(inst) == "table" then
                    for _, ln in ipairs(inst) do pcall(function() ln:Remove() end) end
                else
                    pcall(function() inst:Remove() end)
                end
            end
        end
        drawings[obj] = nil
    end

    for obj, d in pairs(drawings) do
        if not seenFrame[obj] or not obj.Parent then
            HideEntityDrawings(d)
        end
    end
    for obj, _ in pairs(highlights) do
        if not seenFrame[obj] or not obj.Parent then RemoveHighlight(obj) end
    end
end

-- ============================================================
-- UI
-- ============================================================
local playerGui = LP:WaitForChild("PlayerGui")
local Gui = Instance.new("ScreenGui")
Gui.Name = "ChinonHubTWW"
Gui.ResetOnSpawn = false
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.DisplayOrder = 60
Gui.Parent = playerGui

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 780, 0, 580)
Main.Position = UDim2.new(0.5, -390, 0.5, -290)
Main.BackgroundColor3 = Color3.fromRGB(10, 10, 13)
Main.BorderSizePixel = 0
Main.Active = true
Main.ClipsDescendants = true
Main.Parent = Gui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)
local strokeMain = Instance.new("UIStroke")
strokeMain.Color = Color3.fromRGB(44, 44, 54)
strokeMain.Thickness = 1
strokeMain.Parent = Main

local dragTarget, dragStart, dragOrigin = nil, nil, nil
UIS.InputChanged:Connect(function(i)
    if dragTarget and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - dragStart
        dragTarget.Position = UDim2.new(dragOrigin.X.Scale, dragOrigin.X.Offset + d.X, dragOrigin.Y.Scale, dragOrigin.Y.Offset + d.Y)
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragTarget = nil
    end
end)

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 56)
TopBar.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
TopBar.BorderSizePixel = 0
TopBar.Active = true
TopBar.Parent = Main
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 12)
TopBar.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragTarget = Main; dragStart = i.Position; dragOrigin = Main.Position
    end
end)

local Logo = Instance.new("Frame")
Logo.Size = UDim2.new(0, 36, 0, 36); Logo.Position = UDim2.new(0, 12, 0, 10)
Logo.BackgroundColor3 = Color3.fromRGB(38, 14, 16); Logo.BorderSizePixel = 0; Logo.Parent = TopBar
Instance.new("UICorner", Logo).CornerRadius = UDim.new(0, 8)
local strokeLogo = Instance.new("UIStroke"); strokeLogo.Color = Color3.fromRGB(230, 45, 55); strokeLogo.Thickness = 1.5; strokeLogo.Parent = Logo
local LogoTxt = Instance.new("TextLabel")
LogoTxt.Size = UDim2.new(1, 0, 1, 0); LogoTxt.BackgroundTransparency = 1
LogoTxt.Text = "C"; LogoTxt.TextColor3 = Color3.fromRGB(230, 45, 55); LogoTxt.Font = Enum.Font.GothamBlack; LogoTxt.TextSize = 20; LogoTxt.Parent = Logo

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0, 300, 0, 24); Title.Position = UDim2.new(0.5, -150, 0, 9)
Title.BackgroundTransparency = 1; Title.Text = "CHINON HUB"
Title.TextColor3 = Color3.fromRGB(240, 240, 245); Title.Font = Enum.Font.GothamBlack; Title.TextSize = 19; Title.Parent = TopBar

local SubTitle = Instance.new("TextLabel")
SubTitle.Size = UDim2.new(0, 320, 0, 14); SubTitle.Position = UDim2.new(0.5, -160, 0, 33)
SubTitle.BackgroundTransparency = 1; SubTitle.Text = "THE WILD WEST · EXTERNAL v9.6"
SubTitle.TextColor3 = Color3.fromRGB(180, 50, 58); SubTitle.Font = Enum.Font.GothamBold; SubTitle.TextSize = 9; SubTitle.Parent = TopBar

local HubBtn = Instance.new("TextButton")
HubBtn.Size = UDim2.new(0, 60, 0, 28); HubBtn.Position = UDim2.new(1, -138, 0, 14)
HubBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 34); HubBtn.Text = "HUB"
HubBtn.TextColor3 = Color3.fromRGB(235, 235, 240); HubBtn.Font = Enum.Font.GothamBold; HubBtn.TextSize = 11
HubBtn.AutoButtonColor = false; HubBtn.Parent = TopBar
Instance.new("UICorner", HubBtn).CornerRadius = UDim.new(0, 6)

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 28, 0, 28); MinBtn.Position = UDim2.new(1, -72, 0, 14)
MinBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 34); MinBtn.Text = "—"
MinBtn.TextColor3 = Color3.fromRGB(235, 235, 240); MinBtn.Font = Enum.Font.GothamBold; MinBtn.TextSize = 13
MinBtn.AutoButtonColor = false; MinBtn.Parent = TopBar
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 6)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 28, 0, 28); CloseBtn.Position = UDim2.new(1, -40, 0, 14)
CloseBtn.BackgroundColor3 = Color3.fromRGB(190, 40, 45); CloseBtn.Text = "×"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255); CloseBtn.Font = Enum.Font.GothamBlack; CloseBtn.TextSize = 16
CloseBtn.AutoButtonColor = false; CloseBtn.Parent = TopBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 156, 1, -56); Sidebar.Position = UDim2.new(0, 0, 0, 56)
Sidebar.BackgroundColor3 = Color3.fromRGB(14, 14, 17); Sidebar.BorderSizePixel = 0; Sidebar.Parent = Main

local Tabs = {
    { key = "AIMBOT", label = "Aimbot" },
    { key = "ESP",    label = "Visual / ESP" },
    { key = "MUNDO",  label = "Mundo" },
    { key = "MODS",   label = "Player / Combat" },
    { key = "DIAG",   label = "Diag NPC/Loot" },
    { key = "COR",    label = "Cor / RGB" },
    { key = "CONFIG", label = "Config" },
}
local TabButtons, Pages = {}, {}

local function SelectTab(key)
    for k, page in pairs(Pages) do page.Visible = (k == key) end
    for k, btn in pairs(TabButtons) do
        local active = (k == key)
        btn.BackgroundColor3 = active and Color3.fromRGB(42, 16, 20) or Color3.fromRGB(20, 20, 24)
        btn.TextColor3 = active and Color3.fromRGB(235, 55, 65) or Color3.fromRGB(210, 210, 220)
        local bar = btn:FindFirstChild("ActiveBar")
        if bar then bar.Visible = active end
    end
end

for i, tab in ipairs(Tabs) do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 36); btn.Position = UDim2.new(0, 8, 0, 10 + (i - 1) * 42)
    btn.BackgroundColor3 = Color3.fromRGB(20, 20, 24); btn.Text = "   " .. tab.label
    btn.TextColor3 = Color3.fromRGB(210, 210, 220); btn.Font = Enum.Font.GothamBold; btn.TextSize = 12
    btn.TextXAlignment = Enum.TextXAlignment.Left; btn.AutoButtonColor = false; btn.Parent = Sidebar
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
    local bar = Instance.new("Frame")
    bar.Name = "ActiveBar"; bar.Size = UDim2.new(0, 3, 0, 18); bar.Position = UDim2.new(0, 4, 0.5, -9)
    bar.BackgroundColor3 = Color3.fromRGB(235, 55, 65); bar.BorderSizePixel = 0; bar.Visible = false; bar.Parent = btn
    btn.MouseButton1Click:Connect(function() SelectTab(tab.key) end)
    TabButtons[tab.key] = btn

    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, -170, 1, -68); page.Position = UDim2.new(0, 160, 0, 60)
    page.BackgroundTransparency = 1; page.BorderSizePixel = 0; page.Visible = false
    page.ScrollBarThickness = 3; page.ScrollBarImageColor3 = Color3.fromRGB(235, 55, 65)
    page.CanvasSize = UDim2.new(0, 0, 0, 0); page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Parent = Main
    Pages[tab.key] = page
end

local activeSlider = nil
UIS.InputChanged:Connect(function(i)
    if activeSlider and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        activeSlider.update(i)
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        activeSlider = nil
    end
end)

local function MakeCard(parent, title, x, y, w, h)
    local c = Instance.new("Frame")
    c.Size = UDim2.new(0, w, 0, h); c.Position = UDim2.new(0, x, 0, y)
    c.BackgroundColor3 = Color3.fromRGB(18, 18, 22); c.BorderSizePixel = 0; c.Parent = parent
    Instance.new("UICorner", c).CornerRadius = UDim.new(0, 10)
    local s = Instance.new("UIStroke"); s.Color = Color3.fromRGB(38, 38, 46); s.Thickness = 1; s.Parent = c
    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 6, 0, 6); dot.Position = UDim2.new(0, 12, 0, 13)
    dot.BackgroundColor3 = Color3.fromRGB(235, 55, 65); dot.BorderSizePixel = 0; dot.Parent = c
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(1, -26, 0, 16); t.Position = UDim2.new(0, 24, 0, 8)
    t.BackgroundTransparency = 1; t.Text = string.upper(title)
    t.TextColor3 = Color3.fromRGB(155, 155, 170); t.Font = Enum.Font.GothamBold; t.TextSize = 10
    t.TextXAlignment = Enum.TextXAlignment.Left; t.Parent = c
    return c
end

local function AddRowSwitch(parent, text, sub, y, state, onChange)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -58, 0, 16); lbl.Position = UDim2.new(0, 12, 0, y)
    lbl.BackgroundTransparency = 1; lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(232, 232, 238); lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = parent
    if sub and #sub > 0 then
        local sl = Instance.new("TextLabel")
        sl.Size = UDim2.new(1, -58, 0, 12); sl.Position = UDim2.new(0, 12, 0, y + 14)
        sl.BackgroundTransparency = 1; sl.Text = sub
        sl.TextColor3 = Color3.fromRGB(115, 115, 128); sl.Font = Enum.Font.Gotham; sl.TextSize = 9
        sl.TextXAlignment = Enum.TextXAlignment.Left; sl.Parent = parent
    end
    local track = Instance.new("Frame")
    track.Size = UDim2.new(0, 36, 0, 18); track.Position = UDim2.new(1, -46, 0, y + 2)
    track.BackgroundColor3 = state and Color3.fromRGB(235, 55, 65) or Color3.fromRGB(45, 45, 52)
    track.BorderSizePixel = 0; track.Parent = parent
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14); knob.Position = UDim2.new(0, state and 20 or 2, 0, 2)
    knob.BackgroundColor3 = Color3.fromRGB(250, 250, 255); knob.BorderSizePixel = 0; knob.Parent = track
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0); btn.BackgroundTransparency = 1; btn.Text = ""; btn.Parent = track
    local on = state
    btn.MouseButton1Click:Connect(function()
        on = not on
        track.BackgroundColor3 = on and Color3.fromRGB(235, 55, 65) or Color3.fromRGB(45, 45, 52)
        knob.Position = UDim2.new(0, on and 20 or 2, 0, 2)
        if onChange then onChange(on) end
    end)
end

local function AddRowSlider(parent, text, y, min, max, value, decimals, onChange)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -100, 0, 16); lbl.Position = UDim2.new(0, 12, 0, y)
    lbl.BackgroundTransparency = 1; lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(232, 232, 238); lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = parent

    local fmt = "%.0f"
    if (decimals or 0) == 1 then fmt = "%.1f"
    elseif (decimals or 0) == 2 then fmt = "%.2f"
    elseif (decimals or 0) == 3 then fmt = "%.3f" end

    local pill = Instance.new("TextBox")
    pill.Size = UDim2.new(0, 58, 0, 20); pill.Position = UDim2.new(1, -68, 0, y - 1)
    pill.BackgroundColor3 = Color3.fromRGB(34, 20, 22); pill.BorderSizePixel = 0
    pill.Text = string.format(fmt, value); pill.TextColor3 = Color3.fromRGB(245, 95, 105)
    pill.Font = Enum.Font.GothamBold; pill.TextSize = 10; pill.Parent = parent
    Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 5)
    pill.ClearTextOnFocus = false

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -24, 0, 5); bar.Position = UDim2.new(0, 12, 0, y + 22)
    bar.BackgroundColor3 = Color3.fromRGB(38, 38, 46); bar.BorderSizePixel = 0; bar.Active = true; bar.Parent = parent
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local ratio = math.clamp((value - min) / math.max(max - min, 0.0001), 0, 1)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(ratio, 0, 1, 0); fill.BackgroundColor3 = Color3.fromRGB(235, 55, 65)
    fill.BorderSizePixel = 0; fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 10, 0, 10); knob.Position = UDim2.new(ratio, -5, 0.5, -5)
    knob.BackgroundColor3 = Color3.fromRGB(250, 250, 255); knob.BorderSizePixel = 0; knob.Parent = bar
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local function applyValue(val)
        val = math.clamp(tonumber(val) or value, min, max)
        fill.Size = UDim2.new((val - min) / math.max(max - min, 0.0001), 0, 1, 0)
        knob.Position = UDim2.new((val - min) / math.max(max - min, 0.0001), -5, 0.5, -5)
        pill.Text = string.format(fmt, val)
        if onChange then onChange(val) end
    end

    bar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            activeSlider = {
                update = function(m)
                    local rel = math.clamp((m.Position.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
                    applyValue(min + (max - min) * rel)
                end
            }
        end
    end)
    pill.FocusLost:Connect(function() applyValue(pill.Text) end)
end

local function AddCycleButton(parent, text, y, options, current, onChange)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.55, 0, 0, 16); lbl.Position = UDim2.new(0, 12, 0, y)
    lbl.BackgroundTransparency = 1; lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(232, 232, 238); lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = parent
    local idx = 1
    for i, opt in ipairs(options) do if opt == current then idx = i; break end end
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 96, 0, 24); btn.Position = UDim2.new(1, -106, 0, y - 2)
    btn.BackgroundColor3 = Color3.fromRGB(28, 28, 34); btn.Text = options[idx]
    btn.TextColor3 = Color3.fromRGB(235, 235, 240); btn.Font = Enum.Font.GothamBold; btn.TextSize = 10
    btn.AutoButtonColor = false; btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 5)
    btn.MouseButton1Click:Connect(function()
        idx = idx + 1; if idx > #options then idx = 1 end
        btn.Text = options[idx]
        if onChange then onChange(options[idx]) end
    end)
end

-- PAGINA AIMBOT
local aimPage = Pages["AIMBOT"]
local cA1 = MakeCard(aimPage, "AIMBOT", 0, 0, 288, 320)
AddRowSwitch(cA1, "Ativar Aimbot", "Liga ou desliga", 32, Config.AimbotEnabled, function(v) Config.AimbotEnabled = v end)
AddCycleButton(cA1, "Osso do Aimbot", 68, { "Head", "UpperTorso", "Torso", "HumanoidRootPart" }, Config.AimbotHitPart, function(v) Config.AimbotHitPart = v end)
AddRowSlider(cA1, "Suavizacao Aimbot", 102, 0, 10, Config.AimbotSmooth, 3, function(v) Config.AimbotSmooth = v end)
AddRowSwitch(cA1, "Controle de Recoil", "Compensa subida", 144, Config.AimbotRecoilControl, function(v) Config.AimbotRecoilControl = v end)
AddRowSwitch(cA1, "Visivel Apenas", "Raycast", 184, Config.AimbotVisibleOnly, function(v) Config.AimbotVisibleOnly = v end)
AddRowSwitch(cA1, "Ignorar Morto", "", 220, Config.AimbotIgnoreDead, function(v) Config.AimbotIgnoreDead = v end)
AddRowSwitch(cA1, "Excluir Amigo", "", 254, Config.AimbotExcludeFriends, function(v) Config.AimbotExcludeFriends = v end)
AddRowSwitch(cA1, "Alvo Player", "", 288, Config.AimbotPlayers, function(v) Config.AimbotPlayers = v end)

local cA2 = MakeCard(aimPage, "MIRA AIMBOT", 300, 0, 288, 320)
local kbLbl = Instance.new("TextLabel")
kbLbl.Size = UDim2.new(0.55, 0, 0, 16); kbLbl.Position = UDim2.new(0, 12, 0, 32)
kbLbl.BackgroundTransparency = 1; kbLbl.Text = "Tecla Mira Aimbot"
kbLbl.TextColor3 = Color3.fromRGB(232, 232, 238); kbLbl.Font = Enum.Font.GothamBold; kbLbl.TextSize = 12
kbLbl.TextXAlignment = Enum.TextXAlignment.Left; kbLbl.Parent = cA2

local kbBtn = Instance.new("TextButton")
kbBtn.Size = UDim2.new(0, 96, 0, 24); kbBtn.Position = UDim2.new(1, -106, 0, 30)
kbBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 34); kbBtn.Text = Config.AimbotKey
kbBtn.TextColor3 = Color3.fromRGB(235, 235, 240); kbBtn.Font = Enum.Font.GothamBold; kbBtn.TextSize = 10
kbBtn.AutoButtonColor = false; kbBtn.Parent = cA2
Instance.new("UICorner", kbBtn).CornerRadius = UDim.new(0, 5)

AddRowSwitch(cA2, "Mostrar FOV", "Circulo de alcance", 68, Config.ShowFOV, function(v) Config.ShowFOV = v end)
AddRowSlider(cA2, "Raio FOV", 104, 20, 400, Config.AimbotFOV, 0, function(v) Config.AimbotFOV = v end)
AddRowSlider(cA2, "Distancia Max", 144, 50, 1200, Config.AimbotMaxDist, 0, function(v) Config.AimbotMaxDist = v end)
AddRowSwitch(cA2, "Alvo Animal", "", 186, Config.AimbotAnimals, function(v) Config.AimbotAnimals = v end)
AddRowSwitch(cA2, "Alvo NPC / IA", "", 220, Config.AimbotNPC, function(v) Config.AimbotNPC = v end)

-- PAGINA ESP
local espPage = Pages["ESP"]
local espTitle = Instance.new("TextLabel")
espTitle.Size = UDim2.new(1, -24, 0, 28); espTitle.Position = UDim2.new(0, 12, 0, 4)
espTitle.BackgroundTransparency = 1; espTitle.Text = "ESP / VISUAL"
espTitle.TextColor3 = Color3.fromRGB(245, 85, 95); espTitle.Font = Enum.Font.GothamBlack; espTitle.TextSize = 20
espTitle.TextXAlignment = Enum.TextXAlignment.Left; espTitle.Parent = espPage

local subPlayer = Instance.new("TextLabel")
subPlayer.Size = UDim2.new(1, -24, 0, 18); subPlayer.Position = UDim2.new(0, 12, 0, 36)
subPlayer.BackgroundTransparency = 1; subPlayer.Text = "— JOGADOR"
subPlayer.TextColor3 = Color3.fromRGB(200, 200, 210); subPlayer.Font = Enum.Font.GothamBold; subPlayer.TextSize = 13
subPlayer.TextXAlignment = Enum.TextXAlignment.Left; subPlayer.Parent = espPage

local cV1 = MakeCard(espPage, "Player ESP", 0, 58, 288, 330)
AddRowSwitch(cV1, "ESP Player", "Cor por time", 28, Config.ESP_Players, function(v) Config.ESP_Players = v end)
AddRowSwitch(cV1, "Box", "Retangulo", 58, Config.ESP_Box, function(v) Config.ESP_Box = v end)
AddRowSwitch(cV1, "Box Fill", "Preenchimento (cor da entidade)", 88, Config.ESP_BoxFill, function(v) Config.ESP_BoxFill = v end)
AddRowSwitch(cV1, "Head Circle", "Circulo cabeca", 118, Config.ESP_HeadCircle, function(v) Config.ESP_HeadCircle = v end)
AddRowSwitch(cV1, "Head Point", "Ponto cabeca", 148, Config.ESP_HeadPoint, function(v) Config.ESP_HeadPoint = v end)
AddRowSwitch(cV1, "Bones", "Esqueleto", 178, Config.ESP_Bones, function(v) Config.ESP_Bones = v end)
AddRowSwitch(cV1, "Tracers", "Linhas de mira", 208, Config.ESP_Tracers, function(v) Config.ESP_Tracers = v end)
AddCycleButton(cV1, "Tracer Origem", 244, { "Bottom", "Top" }, Config.TracerFrom, function(v) Config.TracerFrom = v end)
AddRowSlider(cV1, "Dist. Max Player", 282, 100, 2000, Config.MaxPlayerDist, 0, function(v) Config.MaxPlayerDist = v end)

local cV2 = MakeCard(espPage, "Player Info", 300, 58, 288, 210)
AddRowSwitch(cV2, "Mostrar Vida", "", 28, Config.ESP_Health, function(v) Config.ESP_Health = v end)
AddRowSwitch(cV2, "Mostrar Distancia", "", 58, Config.ESP_Distance, function(v) Config.ESP_Distance = v end)
AddRowSwitch(cV2, "Chams (Highlight)", "", 88, Config.ESP_Chams, function(v) Config.ESP_Chams = v; if not v then for o, _ in pairs(highlights) do RemoveHighlight(o) end end end)
AddRowSwitch(cV2, "Fullbright", "", 118, Config.Fullbright, function(v) Config.Fullbright = v; ApplyLighting(true) end)
AddRowSwitch(cV2, "No Fog", "", 148, Config.NoFog, function(v) Config.NoFog = v; ApplyLighting(true) end)

local subNPC = Instance.new("TextLabel")
subNPC.Size = UDim2.new(1, -24, 0, 18); subNPC.Position = UDim2.new(0, 12, 0, 404)
subNPC.BackgroundTransparency = 1; subNPC.Text = "— NPC / IA"
subNPC.TextColor3 = Color3.fromRGB(200, 200, 210); subNPC.Font = Enum.Font.GothamBold; subNPC.TextSize = 13
subNPC.TextXAlignment = Enum.TextXAlignment.Left; subNPC.Parent = espPage

local cV3 = MakeCard(espPage, "NPC ESP", 0, 426, 288, 160)
AddRowSwitch(cV3, "ESP NPC", "Lojistas / passivos", 28, Config.ESP_NPC, function(v) Config.ESP_NPC = v end)
AddRowSwitch(cV3, "ESP NPC IA", "Inimigos que atiram", 60, Config.ESP_NPCAI, function(v) Config.ESP_NPCAI = v end)
AddRowSlider(cV3, "Dist. Max NPC", 94, 100, 1500, Config.MaxNPCDist, 0, function(v) Config.MaxNPCDist = v end)

local cV4 = MakeCard(espPage, "Team Color", 300, 426, 288, 100)
AddRowSwitch(cV4, "Cor por Time", "Deteccao automatica de papel", 28, Config.Colors.TeamColorEnabled, function(v) Config.Colors.TeamColorEnabled = v end)

local subAnimal = Instance.new("TextLabel")
subAnimal.Size = UDim2.new(1, -24, 0, 18); subAnimal.Position = UDim2.new(0, 12, 0, 598)
subAnimal.BackgroundTransparency = 1; subAnimal.Text = "— ANIMAL / CAVALO"
subAnimal.TextColor3 = Color3.fromRGB(200, 200, 210); subAnimal.Font = Enum.Font.GothamBold; subAnimal.TextSize = 13
subAnimal.TextXAlignment = Enum.TextXAlignment.Left; subAnimal.Parent = espPage

local cV5 = MakeCard(espPage, "Animal ESP", 0, 620, 288, 220)
AddRowSwitch(cV5, "ESP Animal", "Geral", 28, Config.ESP_Animals, function(v) Config.ESP_Animals = v end)
AddRowSwitch(cV5, "Animal Lendario", "★ Destaque", 58, Config.ESP_Legendary, function(v) Config.ESP_Legendary = v end)
AddRowSwitch(cV5, "Cavalo", "🐎", 88, Config.ESP_Horse, function(v) Config.ESP_Horse = v end)
AddRowSwitch(cV5, "Animal Normal", "", 118, Config.ESP_NormalAnimal, function(v) Config.ESP_NormalAnimal = v end)
AddRowSlider(cV5, "Dist. Max Animal", 152, 200, 3000, Config.MaxAnimalDist, 0, function(v) Config.MaxAnimalDist = v end)

-- PAGINA MUNDO
local worldPage = Pages["MUNDO"]
local worldTitle = Instance.new("TextLabel")
worldTitle.Size = UDim2.new(1, -24, 0, 28); worldTitle.Position = UDim2.new(0, 12, 0, 4)
worldTitle.BackgroundTransparency = 1; worldTitle.Text = "MUNDO / ITENS"
worldTitle.TextColor3 = Color3.fromRGB(245, 85, 95); worldTitle.Font = Enum.Font.GothamBlack; worldTitle.TextSize = 20
worldTitle.TextXAlignment = Enum.TextXAlignment.Left; worldTitle.Parent = worldPage

local cW1 = MakeCard(worldPage, "MINERIO / ITENS", 0, 40, 288, 300)
AddRowSwitch(cW1, "ESP Minerio", "Veios", 28, Config.ESP_Ores, function(v) Config.ESP_Ores = v end)
AddRowSlider(cW1, "Dist. Max Minerio", 60, 100, 2000, Config.MaxOreDist, 0, function(v) Config.MaxOreDist = v end)
AddRowSwitch(cW1, "ESP Dinheiro", "MoneyBag / cash", 100, Config.ESP_Money, function(v) Config.ESP_Money = v end)
AddRowSlider(cW1, "Dist. Max Dinheiro", 132, 100, 1500, Config.MaxMoneyDist, 0, function(v) Config.MaxMoneyDist = v end)
AddRowSwitch(cW1, "ESP Bounty", "BountyBag", 172, Config.ESP_Bounty, function(v) Config.ESP_Bounty = v end)
AddRowSlider(cW1, "Dist. Max Bounty", 204, 100, 1500, Config.MaxBountyDist, 0, function(v) Config.MaxBountyDist = v end)
AddRowSwitch(cW1, "ESP Item Chao", "Pelos / dentes / carnes / loot", 244, Config.ESP_Loot, function(v) Config.ESP_Loot = v end)
AddRowSlider(cW1, "Dist. Max Item", 274, 100, 1500, Config.MaxLootDist, 0, function(v) Config.MaxLootDist = v end)

local cW2 = MakeCard(worldPage, "THUNDERSTRUCK / RADAR", 300, 40, 288, 260)
AddRowSwitch(cW2, "Thunderstruck", "⚡ Evento raro", 28, Config.ESP_Thunder, function(v) Config.ESP_Thunder = v end)
AddRowSwitch(cW2, "Radar Ativo", "", 60, Config.RadarEnabled, function(v) Config.RadarEnabled = v end)
AddRowSlider(cW2, "Tamanho Radar", 92, 80, 260, Config.RadarSize, 0, function(v) Config.RadarSize = v end)
AddRowSlider(cW2, "Alcance Radar", 132, 100, 800, Config.RadarRange, 0, function(v) Config.RadarRange = v end)
AddRowSwitch(cW2, "Stream Mode", "Esconde overlay", 172, Config.StreamMode, function(v) Config.StreamMode = v end)

local cW3 = MakeCard(worldPage, "PROPS / EXPLOSIVOS", 0, 356, 288, 140)
AddRowSwitch(cW3, "ESP Barris Explosivos", "Barrel / TNT / Bombs", 28, Config.ESP_Props, function(v) Config.ESP_Props = v end)
AddRowSlider(cW3, "Dist. Max Prop", 62, 100, 2000, Config.MaxPropDist, 0, function(v) Config.MaxPropDist = v end)

-- PAGINA MODS
local modsPage = Pages["MODS"]
local modsTitle = Instance.new("TextLabel")
modsTitle.Size = UDim2.new(1, -24, 0, 28); modsTitle.Position = UDim2.new(0, 12, 0, 4)
modsTitle.BackgroundTransparency = 1; modsTitle.Text = "PLAYER / COMBAT"
modsTitle.TextColor3 = Color3.fromRGB(245, 85, 95); modsTitle.Font = Enum.Font.GothamBlack; modsTitle.TextSize = 20
modsTitle.TextXAlignment = Enum.TextXAlignment.Left; modsTitle.Parent = modsPage

local cM1 = MakeCard(modsPage, "Player · Character", 0, 40, 288, 180)
AddRowSwitch(cM1, "Infinite Stamina", "", 28, Config.InfiniteStamina, function(v) Config.InfiniteStamina = v end)
AddRowSwitch(cM1, "No Fall Damage", "", 64, Config.NoFallDamage, function(v) Config.NoFallDamage = v end)
AddRowSwitch(cM1, "NoRagdoll", "Impede ragdoll local", 100, Config.NoRagdoll, function(v) Config.NoRagdoll = v end)

local cM2 = MakeCard(modsPage, "Combat · Weaponry", 300, 40, 288, 220)
AddRowSwitch(cM2, "Infinite Ammo", "", 28, Config.InfiniteAmmo, function(v) Config.InfiniteAmmo = v end)
AddRowSwitch(cM2, "Instant Reload", "", 58, Config.InstantReload, function(v) Config.InstantReload = v end)
AddRowSwitch(cM2, "No Recoil", "", 88, Config.NoRecoil, function(v) Config.NoRecoil = v end)
AddRowSwitch(cM2, "No Spread", "", 118, Config.NoSpread, function(v) Config.NoSpread = v end)
AddRowSwitch(cM2, "No Fire Rate Delay", "", 148, Config.NoFireRateDelay, function(v) Config.NoFireRateDelay = v end)

local cM3 = MakeCard(modsPage, "Combat · Aiming", 0, 240, 288, 140)
AddRowSwitch(cM3, "Silent Aim", "Sem mover a camera", 28, Config.SilentAim, function(v) Config.SilentAim = v end)
AddRowSwitch(cM3, "Aim Assist", "Suaviza mira no alvo", 64, Config.AimAssist, function(v) Config.AimAssist = v end)

-- PAGINA DIAG
local diagPage = Pages["DIAG"]
local diagTitle = Instance.new("TextLabel")
diagTitle.Size = UDim2.new(1, -24, 0, 28); diagTitle.Position = UDim2.new(0, 12, 0, 4)
diagTitle.BackgroundTransparency = 1; diagTitle.Text = "DIAGNOSTICO NPC / LOOT"
diagTitle.TextColor3 = Color3.fromRGB(245, 85, 95); diagTitle.Font = Enum.Font.GothamBlack; diagTitle.TextSize = 20
diagTitle.TextXAlignment = Enum.TextXAlignment.Left; diagTitle.Parent = diagPage

local diagBox = Instance.new("TextBox")
diagBox.Size = UDim2.new(1, -24, 0, 360); diagBox.Position = UDim2.new(0, 12, 0, 40)
diagBox.BackgroundColor3 = Color3.fromRGB(18, 18, 22); diagBox.TextColor3 = Color3.fromRGB(235, 235, 240)
diagBox.Font = Enum.Font.Code; diagBox.TextSize = 10; diagBox.TextWrapped = true
diagBox.Text = "Clique em 'NPC' ou 'Itens' para gerar o diagnostico."
diagBox.Parent = diagPage
Instance.new("UICorner", diagBox).CornerRadius = UDim.new(0, 6)

local diagScanNPC = Instance.new("TextButton")
diagScanNPC.Size = UDim2.new(0, 110, 0, 30); diagScanNPC.Position = UDim2.new(0, 12, 0, 412)
diagScanNPC.BackgroundColor3 = Color3.fromRGB(45, 180, 100); diagScanNPC.Text = "Escanear NPC"
diagScanNPC.TextColor3 = Color3.fromRGB(255, 255, 255); diagScanNPC.Font = Enum.Font.GothamBold; diagScanNPC.TextSize = 11
diagScanNPC.AutoButtonColor = false; diagScanNPC.Parent = diagPage
Instance.new("UICorner", diagScanNPC).CornerRadius = UDim.new(0, 6)

local diagScanLoot = Instance.new("TextButton")
diagScanLoot.Size = UDim2.new(0, 110, 0, 30); diagScanLoot.Position = UDim2.new(0, 130, 0, 412)
diagScanLoot.BackgroundColor3 = Color3.fromRGB(200, 130, 30); diagScanLoot.Text = "Escanear Itens"
diagScanLoot.TextColor3 = Color3.fromRGB(255, 255, 255); diagScanLoot.Font = Enum.Font.GothamBold; diagScanLoot.TextSize = 11
diagScanLoot.AutoButtonColor = false; diagScanLoot.Parent = diagPage
Instance.new("UICorner", diagScanLoot).CornerRadius = UDim.new(0, 6)

local diagCopy = Instance.new("TextButton")
diagCopy.Size = UDim2.new(0, 110, 0, 30); diagCopy.Position = UDim2.new(0, 248, 0, 412)
diagCopy.BackgroundColor3 = Color3.fromRGB(50, 115, 185); diagCopy.Text = "Copiar"
diagCopy.TextColor3 = Color3.fromRGB(255, 255, 255); diagCopy.Font = Enum.Font.GothamBold; diagCopy.TextSize = 11
diagCopy.AutoButtonColor = false; diagCopy.Parent = diagPage
Instance.new("UICorner", diagCopy).CornerRadius = UDim.new(0, 6)

local diagLast = ""
diagScanNPC.MouseButton1Click:Connect(function()
    task.spawn(function()
        task.wait(0.3)
        diagLast = DiagnoseNPCs()
        diagBox.Text = diagLast
        print(diagLast)
    end)
end)
diagScanLoot.MouseButton1Click:Connect(function()
    task.spawn(function()
        task.wait(0.3)
        diagLast = DiagnoseDropped()
        diagBox.Text = diagLast
        print(diagLast)
    end)
end)
diagCopy.MouseButton1Click:Connect(function()
    if #diagLast > 0 and type(setclipboard) == "function" then
        pcall(setclipboard, diagLast)
        print("[CHINON HUB] Diagnostico copiado para o clipboard.")
    end
end)

-- PAGINA COR
local colorPage = Pages["COR"]
local colorTitle = Instance.new("TextLabel")
colorTitle.Size = UDim2.new(1, -24, 0, 28); colorTitle.Position = UDim2.new(0, 12, 0, 4)
colorTitle.BackgroundTransparency = 1; colorTitle.Text = "CORES RGB"
colorTitle.TextColor3 = Color3.fromRGB(245, 85, 95); colorTitle.Font = Enum.Font.GothamBlack; colorTitle.TextSize = 20
colorTitle.TextXAlignment = Enum.TextXAlignment.Left; colorTitle.Parent = colorPage

local colorKeys = {
    { key = "Outlaw", label = "Bandido" },
    { key = "Officer", label = "Oficial" },
    { key = "Citizen", label = "Cidadao" },
    { key = "Doctor", label = "Doutor" },
    { key = "Hitman", label = "Hitman" },
    { key = "PlayerDefault", label = "Player Padrao" },
    { key = "Legendary", label = "Lendario" },
    { key = "Thunder", label = "Thunder" },
    { key = "NormalAnimal", label = "Animal Normal" },
    { key = "Horse", label = "Cavalo" },
    { key = "NPC", label = "NPC" },
    { key = "NPCAI", label = "NPC IA" },
    { key = "Ore", label = "Minerio" },
    { key = "Loot", label = "Loot" },
    { key = "Money", label = "Dinheiro" },
    { key = "Bounty", label = "Bounty" },
    { key = "Prop", label = "Prop Explosivo" },
    { key = "ChamsFill", label = "Chams" },
    { key = "Box", label = "Box" },
    { key = "BoxFill", label = "Box Fill" },
    { key = "Head", label = "Head" },
    { key = "FOV", label = "FOV" },
    { key = "Radar", label = "Radar" },
    { key = "RadarUser", label = "Radar User" },
}

local selectedColorIdx = 1
local rgbPreview, rgbSliders = nil, {}

local function refreshRGBControls()
    local entry = colorKeys[selectedColorIdx]
    if not entry then return end
    local col = Config.Colors[entry.key] or { R = 255, G = 255, B = 255 }
    if rgbPreview then rgbPreview.BackgroundColor3 = Color3.fromRGB(col.R, col.G, col.B) end
    for ch, val in pairs({ R = col.R, G = col.G, B = col.B }) do
        local s = rgbSliders[ch]
        if s then
            local ratio = math.clamp(val / 255, 0, 1)
            s.fill.Size = UDim2.new(ratio, 0, 1, 0)
            s.knob.Position = UDim2.new(ratio, -5, 0.5, -5)
            s.pill.Text = tostring(val)
        end
    end
end

local cCol1 = MakeCard(colorPage, "SELECIONAR CATEGORIA", 0, 40, 288, 360)
local catList = Instance.new("ScrollingFrame")
catList.Size = UDim2.new(1, -20, 1, -36); catList.Position = UDim2.new(0, 10, 0, 30)
catList.BackgroundTransparency = 1; catList.BorderSizePixel = 0; catList.ScrollBarThickness = 3
catList.CanvasSize = UDim2.new(0, 0, 0, 0); catList.AutomaticCanvasSize = Enum.AutomaticSize.Y; catList.Parent = cCol1
local catLayout = Instance.new("UIListLayout")
catLayout.Padding = UDim.new(0, 4)
catLayout.SortOrder = Enum.SortOrder.LayoutOrder
catLayout.Parent = catList

for i, entry in ipairs(colorKeys) do
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -4, 0, 26); b.BackgroundColor3 = Color3.fromRGB(25, 25, 31)
    b.Text = entry.label; b.TextColor3 = Color3.fromRGB(225, 225, 235); b.Font = Enum.Font.GothamBold
    b.TextSize = 11; b.AutoButtonColor = false; b.LayoutOrder = i; b.Parent = catList
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    b.MouseButton1Click:Connect(function()
        selectedColorIdx = i
        refreshRGBControls()
    end)
end

local cCol2 = MakeCard(colorPage, "AJUSTAR RGB", 300, 40, 288, 360)
rgbPreview = Instance.new("Frame")
rgbPreview.Size = UDim2.new(1, -24, 0, 36); rgbPreview.Position = UDim2.new(0, 12, 0, 30)
rgbPreview.BackgroundColor3 = Color3.fromRGB(255, 255, 255); rgbPreview.BorderSizePixel = 0; rgbPreview.Parent = cCol2
Instance.new("UICorner", rgbPreview).CornerRadius = UDim.new(0, 6)

local function makeRGBSlider(ch, y)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0, 20, 0, 16); lbl.Position = UDim2.new(0, 12, 0, y + 2)
    lbl.BackgroundTransparency = 1; lbl.Text = ch
    lbl.TextColor3 = Color3.fromRGB(235, 235, 240); lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 12
    lbl.Parent = cCol2

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -96, 0, 8); bar.Position = UDim2.new(0, 36, 0, y + 6)
    bar.BackgroundColor3 = Color3.fromRGB(38, 38, 46); bar.BorderSizePixel = 0; bar.Active = true; bar.Parent = cCol2
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0.5, 0, 1, 0); fill.BackgroundColor3 = Color3.fromRGB(235, 55, 65)
    fill.BorderSizePixel = 0; fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 10, 0, 10); knob.Position = UDim2.new(0.5, -5, 0.5, -5)
    knob.BackgroundColor3 = Color3.fromRGB(250, 250, 255); knob.BorderSizePixel = 0; knob.Parent = bar
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local pill = Instance.new("TextBox")
    pill.Size = UDim2.new(0, 42, 0, 20); pill.Position = UDim2.new(1, -48, 0, y)
    pill.BackgroundColor3 = Color3.fromRGB(34, 20, 22); pill.BorderSizePixel = 0
    pill.Text = "255"; pill.TextColor3 = Color3.fromRGB(245, 95, 105)
    pill.Font = Enum.Font.GothamBold; pill.TextSize = 10; pill.Parent = cCol2
    Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 5)

    local function apply(val)
        val = math.clamp(math.floor(tonumber(val) or 0), 0, 255)
        local entry = colorKeys[selectedColorIdx]
        Config.Colors[entry.key][ch] = val
        fill.Size = UDim2.new(val / 255, 0, 1, 0)
        knob.Position = UDim2.new(val / 255, -5, 0.5, -5)
        pill.Text = tostring(val)
        local col = Config.Colors[entry.key]
        rgbPreview.BackgroundColor3 = Color3.fromRGB(col.R, col.G, col.B)
    end

    bar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            activeSlider = {
                update = function(m)
                    local rel = math.clamp((m.Position.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
                    apply(rel * 255)
                end
            }
        end
    end)
    pill.FocusLost:Connect(function() apply(pill.Text) end)

    rgbSliders[ch] = { fill = fill, knob = knob, pill = pill }
end

makeRGBSlider("R", 80)
makeRGBSlider("G", 118)
makeRGBSlider("B", 156)

-- PAGINA CONFIG
local cfgPage = Pages["CONFIG"]
local cCfg = MakeCard(cfgPage, "CONFIGURACAO", 0, 0, 288, 300)

local function MakeActionBtn(parent, text, y, color, fn)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -24, 0, 32); b.Position = UDim2.new(0, 12, 0, y)
    b.BackgroundColor3 = color; b.Text = text
    b.TextColor3 = Color3.fromRGB(255, 255, 255); b.Font = Enum.Font.GothamBold; b.TextSize = 11
    b.AutoButtonColor = false; b.Parent = parent
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
    b.MouseButton1Click:Connect(fn)
    return b
end

AddRowSwitch(cCfg, "NoRagdoll", "Impede ragdoll local", 30, Config.NoRagdoll, function(v) Config.NoRagdoll = v end)

MakeActionBtn(cCfg, "Salvar Config (JSON)", 66, Color3.fromRGB(45, 180, 100), function()
    local ok, enc = pcall(HttpSvc.JSONEncode, HttpSvc, Config)
    if ok and type(writefile) == "function" then
        pcall(writefile, "ChinonHub_TWW_config.json", enc)
        print("[CHINON HUB] Config salvo.")
    end
end)

MakeActionBtn(cCfg, "Carregar Config (JSON)", 104, Color3.fromRGB(50, 115, 185), function()
    if type(readfile) == "function" and type(isfile) == "function" and isfile("ChinonHub_TWW_config.json") then
        local ok, raw = pcall(readfile, "ChinonHub_TWW_config.json")
        if ok and type(raw) == "string" then
            local ok2, dec = pcall(HttpSvc.JSONDecode, HttpSvc, raw)
            if ok2 and type(dec) == "table" then
                for k, v in pairs(dec) do
                    if k ~= "Friends" and k ~= "Colors" then Config[k] = v end
                end
                if type(dec.Colors) == "table" then
                    for ck, cv in pairs(dec.Colors) do
                        if type(cv) == "table" then Config.Colors[ck] = cv end
                    end
                end
                if type(dec.Friends) == "table" then Config.Friends = dec.Friends end
                ApplyLighting(true)
                refreshRGBControls()
                print("[CHINON HUB] Config carregado.")
            end
        end
    end
end)

MakeActionBtn(cCfg, "KILL SCRIPT", 142, Color3.fromRGB(190, 45, 50), function()
    if _G._ChinonKill and _G._ChinonKill[PLACE_ID] then
        _G._ChinonKill[PLACE_ID]()
    end
end)

local cLang = MakeCard(cfgPage, "IDIOMA / RADAR", 300, 0, 288, 260)
AddCycleButton(cLang, "Idioma", 32, { "pt", "en", "es" }, Config.Language, function(v)
    Config.Language = v
end)

local cF = MakeCard(cfgPage, "AMIGOS / ALLY", 300, 270, 288, 180)
local friendBox = Instance.new("TextBox")
friendBox.Size = UDim2.new(1, -24, 0, 26); friendBox.Position = UDim2.new(0, 12, 0, 34)
friendBox.BackgroundColor3 = Color3.fromRGB(28, 28, 34); friendBox.PlaceholderText = "Nome ou UserId"
friendBox.Text = ""; friendBox.TextColor3 = Color3.fromRGB(235, 235, 240)
friendBox.Font = Enum.Font.Gotham; friendBox.TextSize = 11; friendBox.Parent = cF
Instance.new("UICorner", friendBox).CornerRadius = UDim.new(0, 6)

local friendAdd = Instance.new("TextButton")
friendAdd.Size = UDim2.new(0, 84, 0, 26); friendAdd.Position = UDim2.new(1, -96, 0, 34)
friendAdd.BackgroundColor3 = Color3.fromRGB(230, 50, 60); friendAdd.Text = "Adicionar"
friendAdd.TextColor3 = Color3.fromRGB(255, 255, 255); friendAdd.Font = Enum.Font.GothamBold; friendAdd.TextSize = 10
friendAdd.AutoButtonColor = false; friendAdd.Parent = cF
Instance.new("UICorner", friendAdd).CornerRadius = UDim.new(0, 6)
friendAdd.MouseButton1Click:Connect(function()
    local txt = friendBox.Text
    if not txt or #txt == 0 then return end
    local num = tonumber(txt)
    if num then
        Config.Friends[num] = true
    else
        local found = Players:FindFirstChild(txt)
        if found then Config.Friends[found.UserId] = true end
    end
    friendBox.Text = ""
    print("[CHINON HUB] Amigo adicionado: " .. tostring(txt))
end)

refreshRGBControls()
SelectTab("AIMBOT")

-- VISIBILIDADE
local twwVisible = true
local function SetTWWVisible(v)
    twwVisible = v
    Main.Visible = v
    if v then
        if _G._ChinonHub_SetVisible then pcall(_G._ChinonHub_SetVisible, false) end
    end
end
_G._ChinonTWW_SetVisible = SetTWWVisible

HubBtn.MouseButton1Click:Connect(function()
    SetTWWVisible(false)
    if _G._ChinonHub_SwitchToHub then pcall(_G._ChinonHub_SwitchToHub) end
end)
MinBtn.MouseButton1Click:Connect(function() SetTWWVisible(false) end)
CloseBtn.MouseButton1Click:Connect(function()
    if _G._ChinonKill and _G._ChinonKill[PLACE_ID] then _G._ChinonKill[PLACE_ID]() end
end)

_G._ChinonTWW_OpenMenu = function() SetTWWVisible(true) end

local listeningKB = false
kbBtn.MouseButton1Click:Connect(function()
    listeningKB = true; kbBtn.Text = "..."
end)

UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if listeningKB then
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            Config.AimbotKey = "MouseButton2"; kbBtn.Text = "RBUTTON"; listeningKB = false
        elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
            Config.AimbotKey = "MouseButton1"; kbBtn.Text = "LBUTTON"; listeningKB = false
        elseif input.UserInputType == Enum.UserInputType.Keyboard then
            Config.AimbotKey = input.KeyCode.Name; kbBtn.Text = string.upper(input.KeyCode.Name); listeningKB = false
        end
        return
    end
    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.RightControl then
        if Main.Visible then
            SetTWWVisible(false)
            if _G._ChinonHub_SwitchToHub then pcall(_G._ChinonHub_SwitchToHub) end
        else
            SetTWWVisible(true)
        end
    end
end)

-- LOOP PRINCIPAL
local hbConn = RunService.Heartbeat:Connect(function()
    local ok, err = pcall(function()
        RenderESP()
        UpdateRadar()
        UpdateFOVCircle()
    end)
    if not ok then
        warn("[CHINON HUB] loop erro: " .. tostring(err))
    end
end)

-- KILL HOOK
_G._ChinonKill = _G._ChinonKill or {}
_G._ChinonKill[PLACE_ID] = function()
    if hbConn then hbConn:Disconnect(); hbConn = nil end
    pcall(function() RunService:UnbindFromRenderStep("ChinonAimbot") end)
    for _, hl in pairs(highlights) do pcall(function() hl:Destroy() end) end
    highlights = {}
    for _, d in pairs(drawings) do
        for _, inst in pairs(d) do
            if type(inst) == "table" then
                for _, ln in ipairs(inst) do pcall(function() ln:Remove() end) end
            else
                pcall(function() inst:Remove() end)
            end
        end
    end
    drawings = {}
    for _, dot in pairs(radarDots) do pcall(function() dot:Remove() end) end
    radarDots = {}
    for _, l in pairs(radarLabels) do pcall(function() l:Remove() end) end
    radarLabels = {}
    if radarBg then pcall(function() radarBg:Remove() end); radarBg = nil end
    if radarBorder then pcall(function() radarBorder:Remove() end); radarBorder = nil end
    if radarCenter then pcall(function() radarCenter:Remove() end); radarCenter = nil end
    if fovCircle then pcall(function() fovCircle:Remove() end); fovCircle = nil end
    pcall(function() Gui:Destroy() end)
    _G._ChinonTWW_SetVisible = nil
    _G._ChinonTWW_OpenMenu = nil
    ApplyLighting(true)
    print("[CHINON HUB] TWW script killed.")
end

SetTWWVisible(true)
print("[CHINON HUB] TWW v9.6 carregado. RightControl alterna TWW <-> Hub.")
