-- language: Lua, file: scripts/the_wild_west.lua, target: The Wild West (PlaceId 2317712696)
-- CHINON HUB v8 — UI estilo painel CLT (2 colunas, vermelho/preto), drag so na topbar,
-- ESP separado por secao, Team Color (Bandido/Oficial/Cidadao/Doutor/Hitman),
-- NPC, Cavalo, Animal, Lendario, Thunder, Ore, Dinheiro/Item caido, Cores customizaveis.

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
local NPCRoot      = Entities and Entities:FindFirstChild("NPC") or Entities and Entities:FindFirstChild("NPCs")
local MiningRoot   = Workspace:FindFirstChild("WORKSPACE_Interactables")
    and Workspace.WORKSPACE_Interactables:FindFirstChild("Mining")
    and Workspace.WORKSPACE_Interactables.Mining:FindFirstChild("OreDeposits")
local GeometryRoot = Workspace:FindFirstChild("WORKSPACE_Geometry")

-- ============================================================
-- CONFIG
-- ============================================================
local Config = {
    -- ESP Geral
    ESP_Players        = true,
    ESP_Animals        = true,
    ESP_NPC            = true,
    ESP_Ores           = true,
    ESP_Loot           = true,
    ESP_Money          = true,
    ESP_Horse          = true,
    ESP_Legendary      = true,
    ESP_NormalAnimal   = false,
    ESP_Thunder        = true,
    ESP_Chams          = true,
    ESP_Health         = true,
    ESP_Distance       = true,

    -- Cores (Hex) - customizaveis pelo usuario
    Colors = {
        TeamColorEnabled = true,
        Outlaw   = "#FF2E3B", -- Bandido / Fora da Lei (Vermelho)
        Officer  = "#3B82F6", -- Oficial / Xerife (Azul)
        Citizen  = "#F3F4F6", -- Cidadao (Branco)
        Doctor   = "#22C55E", -- Doutor (Verde)
        Hitman   = "#4B5563", -- Hitman / Assassino (Preto/Cinza escuro)
        PlayerDefault = "#FFFFFF",
        Legendary = "#FF8C00",
        Thunder   = "#00FFD0",
        NormalAnimal = "#9CA3AF",
        Horse     = "#E879F9",
        NPC       = "#FACC15",
        Ore       = "#FFD700",
        Loot      = "#38BDF8",
        Money     = "#22C55E",
        ChamsFill = "#FF2E3B",
        FOV       = "#FF2E3B",
    },

    -- Distancias
    MaxPlayerDist      = 600,
    MaxAnimalDist      = 1500,
    MaxNPCDist         = 800,
    MaxOreDist         = 900,
    MaxLootDist        = 500,
    MaxMoneyDist       = 600,
    LegendaryHPThresh  = 600,
    ThunderParticle    = "Strike2",

    -- Visual
    Fullbright         = true,
    NoFog              = true,
    StreamMode         = false,

    -- Aimbot (estilo 3a imagem)
    AimbotEnabled      = false,
    AimbotKey          = "MouseButton2", -- Botao direito por padrao (RBUTTON)
    AimbotHitPart      = "Head",         -- Head / UpperTorso / Torso / HumanoidRootPart
    AimbotSmooth       = 0.25,
    AimbotFOV          = 120,
    ShowFOV            = true,
    AimbotMaxDist      = 300,
    AimbotVisibleOnly  = true,
    AimbotIgnoreDead   = true,
    AimbotExcludeFriends = true,
    AimbotRecoilControl = false,
    AimbotPlayers      = true,
    AimbotAnimals      = false,
    AimbotNPC          = false,

    -- Radar
    RadarEnabled       = true,
    RadarSize          = 150,
    RadarRange         = 300,

    -- Misc
    RenderHz           = 30,
    Friends            = {},
    OreRefreshRate     = 1.2,
}

-- ============================================================
-- HELPERS: COR / HEX / SAFE PART
-- ============================================================
local function HexToColor(hex, fallback)
    if type(hex) ~= "string" then return fallback or Color3.fromRGB(255, 255, 255) end
    local h = hex:gsub("#", "")
    if #h == 6 then
        local r = tonumber(h:sub(1, 2), 16)
        local g = tonumber(h:sub(3, 4), 16)
        local b = tonumber(h:sub(5, 6), 16)
        if r and g and b then return Color3.fromRGB(r, g, b) end
    end
    return fallback or Color3.fromRGB(255, 255, 255)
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
-- TEAM / ROLE DETECTOR (Bandido, Oficial, Cidadao, Doutor, Hitman)
-- ============================================================
local function getRoleColorForPlayer(plr, rig)
    local C = Config.Colors
    if not C.TeamColorEnabled then
        return HexToColor(C.PlayerDefault, Color3.fromRGB(255, 255, 255)), "Player"
    end
    if IsFriend(plr) then
        return HexToColor(C.Doctor, Color3.fromRGB(34, 197, 94)), "Amigo"
    end

    local clues = {}

    -- 1. Team / Role nativo do Roblox
    pcall(function()
        if plr.Team then table.insert(clues, tostring(plr.Team.Name)) end
        local role = plr:GetRole()
        if type(role) == "string" then table.insert(clues, role) end
    end)

    -- 2. Atributos no rig
    if rig then
        pcall(function()
            for _, attr in ipairs({"Team", "Role", "Class", "Job", "Profession", "Faction", "Side", "Type"}) do
                local v = rig:GetAttribute(attr)
                if type(v) == "string" or typeof(v) == "EnumItem" then
                    table.insert(clues, tostring(v))
                end
            end
            for _, boolAttr in ipairs({"IsOutlaw", "Outlaw", "IsLawman", "Lawman", "IsDoctor", "IsHitman", "Hitman", "Bandit"}) do
                if rig:GetAttribute(boolAttr) == true then
                    table.insert(clues, boolAttr)
                end
            end
        end)
    end

    -- 3. Filhos StringValue / ObjectValue no rig
    if rig then
        for _, d in ipairs(rig:GetDescendants()) do
            if d:IsA("StringValue") or d:IsA("ObjectValue") then
                local n = string.lower(d.Name)
                if n:find("team") or n:find("role") or n:find("class") or n:find("job") or n:find("prof") or n:find("faction") or n:find("outlaw") or n:find("doctor") or n:find("hitman") then
                    if d:IsA("StringValue") then
                        table.insert(clues, tostring(d.Value))
                    elseif d.Value then
                        table.insert(clues, tostring(d.Value.Name))
                    end
                end
            end
        end
    end

    -- 4. Tags do CollectionService
    pcall(function()
        for _, tag in ipairs(CS:GetTags(rig)) do table.insert(clues, tag) end
    end)

    local combined = string.lower(table.concat(clues, " "))

    if combined:find("outlaw") or combined:find("bandit") or combined:find("criminal") or combined:find("robber")
        or combined:find("bandido") or combined:find("fora da lei") or combined:find("forajido") then
        return HexToColor(C.Outlaw, Color3.fromRGB(255, 46, 59)), "Bandido"
    end
    if combined:find("lawman") or combined:find("officer") or combined:find("sheriff") or combined:find("deputy")
        or combined:find("marshal") or combined:find("police") or combined:find("oficial")
        or combined:find("policial") or combined:find("xerife") then
        return HexToColor(C.Officer, Color3.fromRGB(59, 130, 246)), "Oficial"
    end
    if combined:find("doctor") or combined:find("medic") or combined:find("healer") or combined:find("doutor") then
        return HexToColor(C.Doctor, Color3.fromRGB(34, 197, 94)), "Doutor"
    end
    if combined:find("hitman") or combined:find("assassin") or combined:find("bounty") or combined:find("mercenary")
        or combined:find("pistoleiro") or combined:find("matador") or combined:find("assassino") then
        return HexToColor(C.Hitman, Color3.fromRGB(75, 85, 99)), "Hitman"
    end
    if combined:find("citizen") or combined:find("civilian") or combined:find("civ") or combined:find("cidadao") then
        return HexToColor(C.Citizen, Color3.fromRGB(243, 244, 246)), "Cidadao"
    end

    return HexToColor(C.PlayerDefault, Color3.fromRGB(255, 255, 255)), "Cidadao"
end

-- ============================================================
-- DRAWING / HIGHLIGHT SETUP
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
    local C = Config.Colors
    local fill = color or HexToColor(C.ChamsFill, Color3.fromRGB(255, 46, 59))
    local hl = highlights[model]
    if not hl then
        local ok, newHl = pcall(function()
            local h = Instance.new("Highlight")
            h.Name = "ChinonHubESP"
            h.FillColor = fill
            h.OutlineColor = fill
            h.FillTransparency = 0.58
            h.OutlineTransparency = 0.05
            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            h.Adornee = model
            h.Parent = model
            return h
        end)
        if ok and newHl then highlights[model] = newHl end
    else
        hl.FillColor = fill
        hl.OutlineColor = fill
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
-- SCANNERS (PLAYERS, ANIMALS/HORSES, NPC, ORES, LOOT/MONEY)
-- ============================================================
local PlayerModelCache = {}
local AnimalCache      = {}
local NPCCache         = {}
local OreCache         = {}
local LootCache        = {}
local MoneyCache       = {}
local ThunderCache     = {}

local ANIMAL_KEYWORDS = {
    "bison", "bear", "wolf", "deer", "boar", "cougar", "coyote",
    "alligator", "crocodile", "snake", "elk", "moose", "fox",
    "buffalo", "vulture", "eagle", "rabbit", "beaver", "cow",
    "pig", "sheep", "goat", "chicken", "bull", "ram", "lizard",
    "scorpion", "armadillo", "panther", "jaguar", "tiger", "lion",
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
    if ln:find("horse", 1, true) or ln:find("cavalo", 1, true) or ln:find("mustang", 1, true) or ln:find("stallion", 1, true) then
        return true
    end
    if model:GetAttribute("IsHorse") == true then return true end
    return false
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
            local isHorse = isHorseModel(model)
            AnimalCache[model] = { hp = hp, maxHp = maxHp, isLeg = isLeg, isHorse = isHorse }
        end
    end
end

local function scanNPCs()
    NPCCache = {}
    local function inspectContainer(container)
        if not container then return end
        for _, model in ipairs(container:GetChildren()) do
            if model:IsA("Model") then
                local hum = model:FindFirstChildOfClass("Humanoid")
                if hum then
                    local ln = string.lower(model.Name)
                    local isPlayerRig = PlayersRoot and model.Parent == PlayersRoot
                    if not isPlayerRig then
                        if NPCRoot and model.Parent == NPCRoot then
                            NPCCache[model] = { hp = hum.Health, maxHp = hum.MaxHealth or 0, name = model.Name }
                        elseif ln:find("npc") or ln:find("merchant") or ln:find("vendor") or ln:find("sheriff")
                            or ln:find("banker") or ln:find("doctor") or ln:find("train") or ln:find("guard")
                            or ln:find("citizen") or ln:find("quest") or ln:find("boss") or ln:find("bandit") then
                            NPCCache[model] = { hp = hum.Health, maxHp = hum.MaxHealth or 0, name = model.Name }
                        end
                    end
                end
            end
        end
    end
    inspectContainer(NPCRoot)
    inspectContainer(Entities)
    for _, tag in ipairs({ "NPC", "Merchant", "Vendor", "QuestGiver", "Sheriff" }) do
        for _, obj in ipairs(CS:GetTagged(tag)) do
            if obj:IsA("Model") and obj:FindFirstChildOfClass("Humanoid") then
                local hum = obj:FindFirstChildOfClass("Humanoid")
                NPCCache[obj] = { hp = hum.Health, maxHp = hum.MaxHealth or 0, name = obj.Name }
            end
        end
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
                        if remObj and (remObj:IsA("NumberValue") or remObj:IsA("IntValue")) then
                            remaining = remObj.Value
                        end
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

local MONEY_KEYWORDS = { "moneybag", "money_bag", "cashbag", "cash", "money", "coin", "goldbag", "bag" }
local LOOT_KEYWORDS  = { "dropped", "drop", "loot", "item", "weapon", "gun", "ammo", "pouch", "corpse", "body", "crate", "chest", "supply" }

local function scanDropped()
    LootCache = {}
    MoneyCache = {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("Model") or obj:IsA("BasePart") then
            local ln = string.lower(obj.Name)
            local isMoney = false
            for _, kw in ipairs(MONEY_KEYWORDS) do
                if ln:find(kw, 1, true) then isMoney = true; break end
            end
            local isLoot = false
            for _, kw in ipairs(LOOT_KEYWORDS) do
                if ln:find(kw, 1, true) then isLoot = true; break end
            end
            if isMoney then
                local pos = getPos(obj)
                if pos then MoneyCache[obj] = { pos = pos } end
            elseif isLoot and not obj:FindFirstChildOfClass("Humanoid") then
                local pos = getPos(obj)
                if pos then LootCache[obj] = { pos = pos } end
            end
        end
    end
    for _, tag in ipairs({ "Money", "Cash", "MoneyBag", "DroppedItem", "Loot", "LootChest", "GoldBar", "DroppedOre" }) do
        for _, obj in ipairs(CS:GetTagged(tag)) do
            local pos = getPos(obj)
            if pos then
                if tag == "Money" or tag == "Cash" or tag == "MoneyBag" or tag == "GoldBar" then
                    MoneyCache[obj] = { pos = pos }
                else
                    LootCache[obj] = { pos = pos }
                end
            end
        end
    end
end

local function scanThunder()
    ThunderCache = {}
    if not GeometryRoot or not GeometryRoot.Parent then return end
    for _, d in ipairs(GeometryRoot:GetDescendants()) do
        if d:IsA("ParticleEmitter") then
            local n = string.lower(d.Name)
            if d.Name == Config.ThunderParticle or n:find("strike", 1, true) or n:find("thunder", 1, true) or n:find("lightning", 1, true) then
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

task.spawn(function() while LP.Parent do pcall(scanOres); task.wait(Config.OreRefreshRate) end end)
task.spawn(function() while LP.Parent do pcall(scanAnimals); task.wait(1.5) end end)
task.spawn(function() while LP.Parent do pcall(scanNPCs); task.wait(2.0) end end)
task.spawn(function() while LP.Parent do pcall(scanThunder); task.wait(3.0) end end)
task.spawn(function() while LP.Parent do pcall(scanDropped); task.wait(1.0) end end)
task.spawn(function() while LP.Parent do pcall(scanPlayers); task.wait(0.8) end end)

-- ============================================================
-- AIMBOT + FOV + RECOIL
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

    -- Players
    if Config.AimbotPlayers then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and not (Config.AimbotExcludeFriends and IsFriend(plr)) then
                local rig = PlayerModelCache[plr] or plr.Character
                if rig then
                    local hum = rig:FindFirstChildOfClass("Humanoid")
                    if hum and (hum.Health > 0 or not Config.AimbotIgnoreDead) then
                        local hitPart = rig:FindFirstChild(Config.AimbotHitPart, true) or safeBasePart(rig)
                        if hitPart and hitPart:IsA("BasePart") then
                            local dist3 = (hitPart.Position - my).Magnitude
                            if dist3 <= Config.AimbotMaxDist then
                                local sp, onScreen = ScreenPos(hitPart.Position)
                                if onScreen then
                                    local d2 = (sp - center).Magnitude
                                    if d2 < bestDist and (not Config.AimbotVisibleOnly or IsVisible(hitPart.Position, rig)) then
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

    -- Animals
    if Config.AimbotAnimals then
        for animal, info in pairs(AnimalCache) do
            if animal.Parent and info.hp > 0 then
                local hitPart = safeBasePart(animal)
                if hitPart then
                    local dist3 = (hitPart.Position - my).Magnitude
                    if dist3 <= Config.AimbotMaxDist then
                        local sp, onScreen = ScreenPos(hitPart.Position)
                        if onScreen then
                            local d2 = (sp - center).Magnitude
                            if d2 < bestDist and (not Config.AimbotVisibleOnly or IsVisible(hitPart.Position, animal)) then
                                best, bestPart, bestDist = animal, hitPart, d2
                            end
                        end
                    end
                end
            end
        end
    end

    -- NPC
    if Config.AimbotNPC then
        for npc, info in pairs(NPCCache) do
            if npc.Parent and info.hp > 0 then
                local hitPart = safeBasePart(npc)
                if hitPart then
                    local dist3 = (hitPart.Position - my).Magnitude
                    if dist3 <= Config.AimbotMaxDist then
                        local sp, onScreen = ScreenPos(hitPart.Position)
                        if onScreen then
                            local d2 = (sp - center).Magnitude
                            if d2 < bestDist and (not Config.AimbotVisibleOnly or IsVisible(hitPart.Position, npc)) then
                                best, bestPart, bestDist = npc, hitPart, d2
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

    local _, part = FindAimTarget()
    if part and part:IsA("BasePart") then
        local cur = cam.CFrame
        local newCF = CFrame.new(cur.Position, part.Position)
        cam.CFrame = cur:Lerp(newCF, math.clamp(Config.AimbotSmooth, 0.01, 1))
    end

    -- Controle de recuo basico (suaviza pitch para cima ao atirar)
    if Config.AimbotRecoilControl and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
        local cur = cam.CFrame
        local look = cur.LookVector
        local adjusted = Vector3.new(look.X, look.Y * 0.94, look.Z).Unit
        cam.CFrame = CFrame.new(cur.Position, cur.Position + adjusted)
    end
end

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
            Color = HexToColor(Config.Colors.FOV, Color3.fromRGB(255, 46, 59)),
            Visible = true,
        })
    end
    if fovCircle then
        fovCircle.Radius = Config.AimbotFOV / 2
        fovCircle.Color = HexToColor(Config.Colors.FOV, Color3.fromRGB(255, 46, 59))
        fovCircle.Position = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
        fovCircle.Visible = true
    end
end

-- ============================================================
-- RADAR
-- ============================================================
local radarBg, radarBorder, radarDots = nil, nil, {}

local function EnsureRadar()
    if not Config.RadarEnabled or not hasDrawing then return end
    if not radarBg then
        radarBg = NewDrawing("Square", {
            Size = Vector2.new(Config.RadarSize, Config.RadarSize),
            Color = Color3.fromRGB(16, 16, 20), Thickness = 0, Filled = true,
            Transparency = 0.35, Visible = true,
        })
        radarBorder = NewDrawing("Square", {
            Size = Vector2.new(Config.RadarSize, Config.RadarSize),
            Color = Color3.fromRGB(230, 45, 55), Thickness = 1, Filled = false, Visible = true,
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
    local baseX = vp.X - Config.RadarSize - 18
    local baseY = 18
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
                        dot = NewDrawing("Circle", { Radius = 3, Color = Color3.fromRGB(255, 255, 255), Filled = true, Visible = true })
                        radarDots[plr] = dot
                    end
                    if dot then
                        local col = getRoleColorForPlayer(plr, rig)
                        dot.Position = Vector2.new(cx, cy)
                        dot.Color = col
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
    local C = Config.Colors

    local ok, err = pcall(function()
        -- 1) PLAYERS (Team Color)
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
                                local col = getRoleColorForPlayer(plr, rig)
                                EnsureHighlight(rig, col)
                                seenFrame[rig] = true
                                local sp, onScreen = ScreenPos(pos3 + Vector3.new(0, 3, 0))
                                if onScreen and hasDrawing then
                                    local d = drawings[rig]
                                    if not d then
                                        d = NewDrawing("Text", { Size = 13, Center = true, Outline = true, Color = col, Visible = true })
                                        drawings[rig] = d
                                    end
                                    if d then
                                        local hpTxt = ""
                                        if Config.ESP_Health and hum then
                                            hpTxt = string.format(" [%d HP]", math.floor(hum.Health))
                                        end
                                        local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                        d.Text = plr.Name .. hpTxt .. distTxt
                                        d.Color = col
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

        -- 2) ANIMAIS / CAVALO / LENDARIO
        if Config.ESP_Animals then
            for animal, info in pairs(AnimalCache) do
                if animal.Parent then
                    local isThunder = ThunderCache[animal] == true
                    local show = false
                    local color = HexToColor(C.NormalAnimal, Color3.fromRGB(156, 163, 175))
                    local prefix = ""

                    if isThunder and Config.ESP_Thunder then
                        show = true
                        color = HexToColor(C.Thunder, Color3.fromRGB(0, 255, 208))
                        prefix = "⚡ "
                    elseif info.isLeg and Config.ESP_Legendary then
                        show = true
                        color = HexToColor(C.Legendary, Color3.fromRGB(255, 140, 0))
                        prefix = "★ "
                    elseif info.isHorse and Config.ESP_Horse then
                        show = true
                        color = HexToColor(C.Horse, Color3.fromRGB(232, 121, 249))
                        prefix = "🐎 "
                    elseif Config.ESP_NormalAnimal then
                        show = true
                        color = HexToColor(C.NormalAnimal, Color3.fromRGB(156, 163, 175))
                    end

                    if show then
                        local pos3 = getPos(animal)
                        if pos3 then
                            local dist = (pos3 - my).Magnitude
                            if dist <= Config.MaxAnimalDist then
                                EnsureHighlight(animal, color)
                                seenFrame[animal] = true
                                local sp, onScreen = ScreenPos(pos3 + Vector3.new(0, 3, 0))
                                if onScreen and hasDrawing then
                                    local d = drawings[animal]
                                    if not d then
                                        d = NewDrawing("Text", { Size = 13, Center = true, Outline = true, Color = color, Visible = true })
                                        drawings[animal] = d
                                    end
                                    if d then
                                        local hpTxt = Config.ESP_Health and string.format(" [%d HP]", math.floor(info.hp)) or ""
                                        local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                        d.Text = prefix .. animal.Name .. hpTxt .. distTxt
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

        -- 3) NPC
        if Config.ESP_NPC then
            for npc, info in pairs(NPCCache) do
                if npc.Parent then
                    local pos3 = getPos(npc)
                    if pos3 then
                        local dist = (pos3 - my).Magnitude
                        if dist <= Config.MaxNPCDist then
                            local color = HexToColor(C.NPC, Color3.fromRGB(250, 204, 21))
                            EnsureHighlight(npc, color)
                            seenFrame[npc] = true
                            local sp, onScreen = ScreenPos(pos3 + Vector3.new(0, 3, 0))
                            if onScreen and hasDrawing then
                                local d = drawings[npc]
                                if not d then
                                    d = NewDrawing("Text", { Size = 13, Center = true, Outline = true, Color = color, Visible = true })
                                    drawings[npc] = d
                                end
                                if d then
                                    local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                    d.Text = "[NPC] " .. npc.Name .. distTxt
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

        -- 4) ORES
        if Config.ESP_Ores then
            for model, info in pairs(OreCache) do
                if model.Parent and info.bp and info.bp.Parent then
                    local pos3 = info.bp.Position
                    local dist = (pos3 - my).Magnitude
                    if dist <= Config.MaxOreDist then
                        local color = HexToColor(C.Ore, Color3.fromRGB(255, 215, 0))
                        EnsureHighlight(model, color)
                        seenFrame[model] = true
                        local sp, onScreen = ScreenPos(pos3 + Vector3.new(0, 2, 0))
                        if onScreen and hasDrawing then
                            local d = drawings[model]
                            if not d then
                                d = NewDrawing("Text", { Size = 12, Center = true, Outline = true, Color = color, Visible = true })
                                drawings[model] = d
                            end
                            if d then
                                local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                d.Text = string.format("%s [%d]%s", info.oreType, info.remaining, distTxt)
                                d.Color = color
                                d.Position = sp
                                d.Visible = true
                            end
                        end
                    end
                end
            end
        end

        -- 5) DINHEIRO / BOLSA CAIDA
        if Config.ESP_Money then
            for obj, info in pairs(MoneyCache) do
                if obj.Parent and info.pos then
                    local dist = (info.pos - my).Magnitude
                    if dist <= Config.MaxMoneyDist then
                        local color = HexToColor(C.Money, Color3.fromRGB(34, 197, 94))
                        EnsureHighlight(obj, color)
                        seenFrame[obj] = true
                        local sp, onScreen = ScreenPos(info.pos + Vector3.new(0, 1.5, 0))
                        if onScreen and hasDrawing then
                            local d = drawings[obj]
                            if not d then
                                d = NewDrawing("Text", { Size = 13, Center = true, Outline = true, Color = color, Visible = true })
                                drawings[obj] = d
                            end
                            if d then
                                local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                d.Text = "[$] " .. obj.Name .. distTxt
                                d.Color = color
                                d.Position = sp
                                d.Visible = true
                            end
                        end
                    end
                end
            end
        end

        -- 6) LOOT / ITEM NO CHAO
        if Config.ESP_Loot then
            for obj, info in pairs(LootCache) do
                if obj.Parent and info.pos then
                    local dist = (info.pos - my).Magnitude
                    if dist <= Config.MaxLootDist then
                        local color = HexToColor(C.Loot, Color3.fromRGB(56, 189, 248))
                        EnsureHighlight(obj, color)
                        seenFrame[obj] = true
                        local sp, onScreen = ScreenPos(info.pos + Vector3.new(0, 1.5, 0))
                        if onScreen and hasDrawing then
                            local d = drawings[obj]
                            if not d then
                                d = NewDrawing("Text", { Size = 12, Center = true, Outline = true, Color = color, Visible = true })
                                drawings[obj] = d
                            end
                            if d then
                                local distTxt = Config.ESP_Distance and string.format(" [%dm]", math.floor(dist)) or ""
                                d.Text = "[ITEM] " .. obj.Name .. distTxt
                                d.Color = color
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
        warn("[CHINON HUB] RenderESP erro: " .. tostring(err))
    end

    for obj, d in pairs(drawings) do
        if not seenFrame[obj] and d then pcall(function() d.Visible = false end) end
    end
    for obj, _ in pairs(highlights) do
        if not seenFrame[obj] then RemoveHighlight(obj) end
    end
end

-- ============================================================
-- UI ESTILO PAINEL EXTERNO (VERMELHO / PRETO / 2 COLUNAS)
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
Main.Size = UDim2.new(0, 760, 0, 470)
Main.Position = UDim2.new(0.5, -380, 0.5, -235)
Main.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
Main.BorderSizePixel = 0
Main.Active = true
Main.Draggable = false -- CORRIGIDO: sem drag nativo que buga sliders
Main.ClipsDescendants = true
Main.Parent = Gui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)
local strokeMain = Instance.new("UIStroke"); strokeMain.Color = Color3.fromRGB(46, 46, 56); strokeMain.Thickness = 1; strokeMain.Parent = Main

-- Drag customizado apenas na TopBar
local dragT, startT, posT = false, nil, nil

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 54)
TopBar.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
TopBar.BorderSizePixel = 0
TopBar.Active = true
TopBar.Parent = Main
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 12)

TopBar.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragT = true; startT = i.Position; posT = Main.Position
        i.Changed:Connect(function()
            if i.UserInputState == Enum.UserInputState.End then dragT = false end
        end)
    end
end)
UIS.InputChanged:Connect(function(i)
    if dragT and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - startT
        Main.Position = UDim2.new(posT.X.Scale, posT.X.Offset + d.X, posT.Y.Scale, posT.Y.Offset + d.Y)
    end
end)

local Logo = Instance.new("Frame")
Logo.Size = UDim2.new(0, 36, 0, 36); Logo.Position = UDim2.new(0, 12, 0, 9)
Logo.BackgroundColor3 = Color3.fromRGB(38, 14, 16); Logo.BorderSizePixel = 0; Logo.Parent = TopBar
Instance.new("UICorner", Logo).CornerRadius = UDim.new(0, 8)
local strokeLogo = Instance.new("UIStroke"); strokeLogo.Color = Color3.fromRGB(230, 45, 55); strokeLogo.Thickness = 1.5; strokeLogo.Parent = Logo
local LogoTxt = Instance.new("TextLabel")
LogoTxt.Size = UDim2.new(1, 0, 1, 0); LogoTxt.BackgroundTransparency = 1
LogoTxt.Text = "C"; LogoTxt.TextColor3 = Color3.fromRGB(230, 45, 55); LogoTxt.Font = Enum.Font.GothamBlack; LogoTxt.TextSize = 20; LogoTxt.Parent = Logo

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0, 300, 0, 24); Title.Position = UDim2.new(0.5, -150, 0, 8)
Title.BackgroundTransparency = 1; Title.Text = "CHINON HUB"
Title.TextColor3 = Color3.fromRGB(240, 240, 245); Title.Font = Enum.Font.GothamBlack; Title.TextSize = 18; Title.Parent = TopBar

local SubTitle = Instance.new("TextLabel")
SubTitle.Size = UDim2.new(0, 300, 0, 14); SubTitle.Position = UDim2.new(0.5, -150, 0, 31)
SubTitle.BackgroundTransparency = 1; SubTitle.Text = "THE WILD WEST  ·  EXTERNAL"
SubTitle.TextColor3 = Color3.fromRGB(180, 50, 58); SubTitle.Font = Enum.Font.GothamBold; SubTitle.TextSize = 9; SubTitle.Parent = TopBar

local HubBtn = Instance.new("TextButton")
HubBtn.Size = UDim2.new(0, 58, 0, 28); HubBtn.Position = UDim2.new(1, -136, 0, 13)
HubBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 34); HubBtn.Text = "HUB"
HubBtn.TextColor3 = Color3.fromRGB(235, 235, 240); HubBtn.Font = Enum.Font.GothamBold; HubBtn.TextSize = 11
HubBtn.AutoButtonColor = false; HubBtn.Parent = TopBar
Instance.new("UICorner", HubBtn).CornerRadius = UDim.new(0, 6)

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 28, 0, 28); MinBtn.Position = UDim2.new(1, -72, 0, 13)
MinBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 34); MinBtn.Text = "—"
MinBtn.TextColor3 = Color3.fromRGB(235, 235, 240); MinBtn.Font = Enum.Font.GothamBold; MinBtn.TextSize = 13
MinBtn.AutoButtonColor = false; MinBtn.Parent = TopBar
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 6)

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 28, 0, 28); CloseBtn.Position = UDim2.new(1, -40, 0, 13)
CloseBtn.BackgroundColor3 = Color3.fromRGB(190, 40, 45); CloseBtn.Text = "×"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255); CloseBtn.Font = Enum.Font.GothamBlack; CloseBtn.TextSize = 16
CloseBtn.AutoButtonColor = false; CloseBtn.Parent = TopBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

local Sidebar = Instance.new("Frame")
Sidebar.Size = UDim2.new(0, 152, 1, -54); Sidebar.Position = UDim2.new(0, 0, 0, 54)
Sidebar.BackgroundColor3 = Color3.fromRGB(14, 14, 17); Sidebar.BorderSizePixel = 0; Sidebar.Parent = Main

local Tabs = {
    { key = "AIMBOT", label = "Aimbot" },
    { key = "VISUAL", label = "Visual / ESP" },
    { key = "MUNDO",  label = "Mundo" },
    { key = "COR",    label = "Cor / Tema" },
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
    page.Size = UDim2.new(1, -164, 1, -64); page.Position = UDim2.new(0, 156, 0, 58)
    page.BackgroundTransparency = 1; page.BorderSizePixel = 0; page.Visible = false
    page.ScrollBarThickness = 3; page.ScrollBarImageColor3 = Color3.fromRGB(235, 55, 65)
    page.CanvasSize = UDim2.new(0, 0, 0, 0); page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Parent = Main
    Pages[tab.key] = page
end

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

local function AddRowSlider(parent, text, y, min, max, value, onChange)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -90, 0, 16); lbl.Position = UDim2.new(0, 12, 0, y)
    lbl.BackgroundTransparency = 1; lbl.Text = text
    lbl.TextColor3 = Color3.fromRGB(232, 232, 238); lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 12
    lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = parent

    local pill = Instance.new("TextLabel")
    pill.Size = UDim2.new(0, 52, 0, 20); pill.Position = UDim2.new(1, -62, 0, y - 1)
    pill.BackgroundColor3 = Color3.fromRGB(34, 20, 22); pill.BorderSizePixel = 0
    pill.Text = tostring(value); pill.TextColor3 = Color3.fromRGB(245, 95, 105)
    pill.Font = Enum.Font.GothamBold; pill.TextSize = 10; pill.Parent = parent
    Instance.new("UICorner", pill).CornerRadius = UDim.new(0, 5)

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -24, 0, 5); bar.Position = UDim2.new(0, 12, 0, y + 22)
    bar.BackgroundColor3 = Color3.fromRGB(38, 38, 46); bar.BorderSizePixel = 0; bar.Active = true; bar.Parent = parent
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local ratio = math.clamp((value - min) / math.max(max - min, 0.001), 0, 1)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(ratio, 0, 1, 0); fill.BackgroundColor3 = Color3.fromRGB(235, 55, 65)
    fill.BorderSizePixel = 0; fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 10, 0, 10); knob.Position = UDim2.new(ratio, -5, 0.5, -5)
    knob.BackgroundColor3 = Color3.fromRGB(250, 250, 255); knob.BorderSizePixel = 0; knob.Parent = bar
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local drag = false
    bar.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = true
        end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            drag = false
        end
    end)
    UIS.InputChanged:Connect(function(i)
        if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local rel = math.clamp((i.Position.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
            local val = min + (max - min) * rel
            fill.Size = UDim2.new(rel, 0, 1, 0)
            knob.Position = UDim2.new(rel, -5, 0.5, -5)
            pill.Text = string.format("%.0f", val)
            if onChange then onChange(val) end
        end
    end)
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
        idx = idx + 1
        if idx > #options then idx = 1 end
        btn.Text = options[idx]
        if onChange then onChange(options[idx]) end
    end)
end

-- ============================================================
-- PAGINA: AIMBOT (2 colunas estilo imagem 3)
-- ============================================================
local aimPage = Pages["AIMBOT"]
local cA1 = MakeCard(aimPage, "Aimbot", 0, 0, 282, 310)
AddRowSwitch(cA1, "Ativar Aimbot", "Liga ou desliga o aimbot", 32, Config.AimbotEnabled, function(v) Config.AimbotEnabled = v end)
AddCycleButton(cA1, "Osso do Aimbot", 68, { "Head", "UpperTorso", "Torso", "HumanoidRootPart" }, Config.AimbotHitPart, function(v) Config.AimbotHitPart = v end)
AddRowSlider(cA1, "Suavizacao Aimbot", 104, 0.05, 1.0, Config.AimbotSmooth, function(v) Config.AimbotSmooth = v end)
AddRowSwitch(cA1, "Controle de Recoio", "Compensa subida da mira", 146, Config.AimbotRecoilControl, function(v) Config.AimbotRecoilControl = v end)
AddRowSwitch(cA1, "Visivel Apenas", "Raycast bloqueia parede", 186, Config.AimbotVisibleOnly, function(v) Config.AimbotVisibleOnly = v end)
AddRowSwitch(cA1, "Ignorar Morto", "", 222, Config.AimbotIgnoreDead, function(v) Config.AimbotIgnoreDead = v end)
AddRowSwitch(cA1, "Excluir Amigo", "", 256, Config.AimbotExcludeFriends, function(v) Config.AimbotExcludeFriends = v end)

local cA2 = MakeCard(aimPage, "Mira Aimbot", 294, 0, 282, 310)
-- Keybind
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

AddRowSwitch(cA2, "Mostrar FOV Aimbot", "Exibir circulo de alcance", 68, Config.ShowFOV, function(v) Config.ShowFOV = v end)
AddRowSlider(cA2, "Raio FOV Aimbot", 106, 20, 400, Config.AimbotFOV, function(v) Config.AimbotFOV = v end)
AddRowSlider(cA2, "Distancia Max Aimbot", 148, 50, 1000, Config.AimbotMaxDist, function(v) Config.AimbotMaxDist = v end)
AddRowSwitch(cA2, "Alvo Player", "", 190, Config.AimbotPlayers, function(v) Config.AimbotPlayers = v end)
AddRowSwitch(cA2, "Alvo Animal", "", 224, Config.AimbotAnimals, function(v) Config.AimbotAnimals = v end)
AddRowSwitch(cA2, "Alvo NPC", "", 258, Config.AimbotNPC, function(v) Config.AimbotNPC = v end)

-- ============================================================
-- PAGINA: VISUAL / ESP (secoes organizadas)
-- ============================================================
local visPage = Pages["VISUAL"]
local cV1 = MakeCard(visPage, "ESP Jogador e NPC", 0, 0, 282, 340)
AddRowSwitch(cV1, "ESP Player", "Com cor por time", 32, Config.ESP_Players, function(v) Config.ESP_Players = v end)
AddRowSwitch(cV1, "ESP NPC", "NPCs, mercadores, guarda", 72, Config.ESP_NPC, function(v) Config.ESP_NPC = v end)
AddRowSwitch(cV1, "Mostrar Vida", "Barra numérica de HP", 112, Config.ESP_Health, function(v) Config.ESP_Health = v end)
AddRowSwitch(cV1, "Mostrar Distancia", "Distancia em metros", 148, Config.ESP_Distance, function(v) Config.ESP_Distance = v end)
AddRowSwitch(cV1, "Chams (Highlight)", "Contorno sempre visivel", 184, Config.ESP_Chams, function(v)
    Config.ESP_Chams = v
    if not v then for obj, _ in pairs(highlights) do RemoveHighlight(obj) end end
end)
AddRowSwitch(cV1, "Fullbright", "", 224, Config.Fullbright, function(v) Config.Fullbright = v; ApplyLighting() end)
AddRowSwitch(cV1, "No Fog", "", 260, Config.NoFog, function(v) Config.NoFog = v; ApplyLighting() end)
AddRowSlider(cV1, "Dist. Max Player", 298, 100, 2000, Config.MaxPlayerDist, function(v) Config.MaxPlayerDist = v end)

local cV2 = MakeCard(visPage, "ESP Animal e Cavalo", 294, 0, 282, 340)
AddRowSwitch(cV2, "ESP Animal (Geral)", "", 32, Config.ESP_Animals, function(v) Config.ESP_Animals = v end)
AddRowSwitch(cV2, "Animal Lendario", "★ Cor destacada", 70, Config.ESP_Legendary, function(v) Config.ESP_Legendary = v end)
AddRowSwitch(cV2, "Thunderstruck", "⚡ Evento raro", 108, Config.ESP_Thunder, function(v) Config.ESP_Thunder = v end)
AddRowSwitch(cV2, "Cavalo", "🐎 Cor dedicada", 146, Config.ESP_Horse, function(v) Config.ESP_Horse = v end)
AddRowSwitch(cV2, "Animal Normal", "Mostrar todos", 184, Config.ESP_NormalAnimal, function(v) Config.ESP_NormalAnimal = v end)
AddRowSlider(cV2, "Dist. Max Animal", 224, 200, 3000, Config.MaxAnimalDist, function(v) Config.MaxAnimalDist = v end)
AddRowSlider(cV2, "Dist. Max NPC", 268, 100, 1500, Config.MaxNPCDist, function(v) Config.MaxNPCDist = v end)

-- ============================================================
-- PAGINA: MUNDO (Minério, Dinheiro, Item, Radar)
-- ============================================================
local worldPage = Pages["MUNDO"]
local cW1 = MakeCard(worldPage, "Recurso e Minerio", 0, 0, 282, 260)
AddRowSwitch(cW1, "ESP Minerio", "Veio / pedra / tier", 32, Config.ESP_Ores, function(v) Config.ESP_Ores = v end)
AddRowSlider(cW1, "Dist. Max Minerio", 72, 100, 2000, Config.MaxOreDist, function(v) Config.MaxOreDist = v end)
AddRowSwitch(cW1, "ESP Dinheiro / Bolsa", "Drop de player", 116, Config.ESP_Money, function(v) Config.ESP_Money = v end)
AddRowSwitch(cW1, "ESP Item no Chao", "Armas, loot, caixa", 156, Config.ESP_Loot, function(v) Config.ESP_Loot = v end)
AddRowSlider(cW1, "Dist. Max Loot", 196, 100, 1500, Config.MaxLootDist, function(v) Config.MaxLootDist = v end)

local cW2 = MakeCard(worldPage, "Radar e Stream", 294, 0, 282, 260)
AddRowSwitch(cW2, "Radar Ativo", "", 32, Config.RadarEnabled, function(v) Config.RadarEnabled = v end)
AddRowSlider(cW2, "Tamanho Radar", 72, 80, 260, Config.RadarSize, function(v) Config.RadarSize = v end)
AddRowSlider(cW2, "Alcance Radar", 114, 100, 800, Config.RadarRange, function(v) Config.RadarRange = v end)
AddRowSwitch(cW2, "Stream Mode", "Esconde overlay / ESP", 158, Config.StreamMode, function(v) Config.StreamMode = v end)

-- ============================================================
-- PAGINA: COR / TEMA (cores por time e por categoria)
-- ============================================================
local colorPage = Pages["COR"]
local cC1 = MakeCard(colorPage, "Cor do Time (Player ESP)", 0, 0, 282, 360)
AddRowSwitch(cC1, "Usar Cor por Time", "Senao usa cor padrao", 32, Config.Colors.TeamColorEnabled, function(v) Config.Colors.TeamColorEnabled = v end)

local function AddColorInput(parent, label, y, key)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.55, 0, 0, 16); lbl.Position = UDim2.new(0, 12, 0, y)
    lbl.BackgroundTransparency = 1; lbl.Text = label
    lbl.TextColor3 = Color3.fromRGB(232, 232, 238); lbl.Font = Enum.Font.GothamBold; lbl.TextSize = 11
    lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Parent = parent

    local box = Instance.new("TextBox")
    box.Size = UDim2.new(0, 86, 0, 22); box.Position = UDim2.new(1, -96, 0, y - 2)
    box.BackgroundColor3 = Color3.fromRGB(28, 28, 34); box.Text = Config.Colors[key] or "#FFFFFF"
    box.TextColor3 = HexToColor(Config.Colors[key], Color3.fromRGB(255, 255, 255))
    box.Font = Enum.Font.Code; box.TextSize = 10; box.ClearTextOnFocus = false; box.Parent = parent
    Instance.new("UICorner", box).CornerRadius = UDim.new(0, 5)
    box.FocusLost:Connect(function()
        local hex = box.Text
        if hex:sub(1, 1) ~= "#" then hex = "#" .. hex end
        if #hex == 7 then
            Config.Colors[key] = hex
            box.TextColor3 = HexToColor(hex, Color3.fromRGB(255, 255, 255))
        else
            box.Text = Config.Colors[key]
        end
    end)
end

AddColorInput(cC1, "Bandido (Outlaw)", 68, "Outlaw")
AddColorInput(cC1, "Oficial (Lawman)", 98, "Officer")
AddColorInput(cC1, "Cidadao (Citizen)", 128, "Citizen")
AddColorInput(cC1, "Doutor (Doctor)", 158, "Doctor")
AddColorInput(cC1, "Hitman (Assassin)", 188, "Hitman")
AddColorInput(cC1, "Player Padrao", 218, "PlayerDefault")

local cC2 = MakeCard(colorPage, "Cor por Categoria", 294, 0, 282, 360)
AddColorInput(cC2, "Animal Lendario", 32, "Legendary")
AddColorInput(cC2, "Thunderstruck", 62, "Thunder")
AddColorInput(cC2, "Animal Normal", 92, "NormalAnimal")
AddColorInput(cC2, "Cavalo", 122, "Horse")
AddColorInput(cC2, "NPC", 152, "NPC")
AddColorInput(cC2, "Minerio", 182, "Ore")
AddColorInput(cC2, "Dinheiro / Bolsa", 212, "Money")
AddColorInput(cC2, "Loot / Item", 242, "Loot")
AddColorInput(cC2, "Chams Fill", 272, "ChamsFill")
AddColorInput(cC2, "FOV Circle", 302, "FOV")

-- ============================================================
-- PAGINA: CONFIG / SAVE / KILL
-- ============================================================
local cfgPage = Pages["CONFIG"]
local cCfg = MakeCard(cfgPage, "Configuracao e Limpeza", 0, 0, 282, 220)

local function MakeActionBtn(parent, text, y, color, fn)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -24, 0, 34); b.Position = UDim2.new(0, 12, 0, y)
    b.BackgroundColor3 = color; b.Text = text
    b.TextColor3 = Color3.fromRGB(255, 255, 255); b.Font = Enum.Font.GothamBold; b.TextSize = 11
    b.AutoButtonColor = false; b.Parent = parent
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
    b.MouseButton1Click:Connect(fn)
    return b
end

MakeActionBtn(cCfg, "Salvar Config (JSON)", 34, Color3.fromRGB(45, 180, 100), function()
    local ok, enc = pcall(HttpSvc.JSONEncode, HttpSvc, Config)
    if ok and type(writefile) == "function" then
        pcall(writefile, "ChinonHub_TWW_config.json", enc)
        print("[CHINON HUB] Config salvo.")
    end
end)

MakeActionBtn(cCfg, "Carregar Config (JSON)", 76, Color3.fromRGB(50, 115, 185), function()
    if type(readfile) == "function" and type(isfile) == "function" and isfile("ChinonHub_TWW_config.json") then
        local ok, raw = pcall(readfile, "ChinonHub_TWW_config.json")
        if ok and type(raw) == "string" then
            local ok2, dec = pcall(HttpSvc.JSONDecode, HttpSvc, raw)
            if ok2 and type(dec) == "table" then
                for k, v in pairs(dec) do
                    if k ~= "Friends" and k ~= "Colors" then Config[k] = v end
                end
                if type(dec.Colors) == "table" then
                    for ck, cv in pairs(dec.Colors) do Config.Colors[ck] = cv end
                end
                if type(dec.Friends) == "table" then Config.Friends = dec.Friends end
                ApplyLighting()
                print("[CHINON HUB] Config carregado.")
            end
        end
    end
end)

MakeActionBtn(cCfg, "KILL SCRIPT", 118, Color3.fromRGB(190, 45, 50), function()
    if _G._ChinonKill and _G._ChinonKill[PLACE_ID] then
        _G._ChinonKill[PLACE_ID]()
    end
end)

-- FRIEND BOX
local cF = MakeCard(cfgPage, "Lista de Amigo / Ally", 294, 0, 282, 220)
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

SelectTab("AIMBOT")

-- ============================================================
-- BOTOES TOPO / KEYBINDS
-- ============================================================
HubBtn.MouseButton1Click:Connect(function()
    if _G._ChinonMainHub and _G._ChinonMainHub.SetHidden then
        _G._ChinonMainHub.SetHidden(false)
    end
end)
MinBtn.MouseButton1Click:Connect(function()
    Main.Visible = false
end)
CloseBtn.MouseButton1Click:Connect(function()
    if _G._ChinonKill and _G._ChinonKill[PLACE_ID] then
        _G._ChinonKill[PLACE_ID]()
    end
end)

_G._ChinonTWW_OpenMenu = function()
    Main.Visible = true
end

local listeningKB = false
kbBtn.MouseButton1Click:Connect(function()
    listeningKB = true
    kbBtn.Text = "..."
end)

UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if listeningKB then
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            Config.AimbotKey = "MouseButton2"
            kbBtn.Text = "RBUTTON"
            listeningKB = false
        elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
            Config.AimbotKey = "MouseButton1"
            kbBtn.Text = "LBUTTON"
            listeningKB = false
        elseif input.UserInputType == Enum.UserInputType.Keyboard then
            Config.AimbotKey = input.KeyCode.Name
            kbBtn.Text = string.upper(input.KeyCode.Name)
            listeningKB = false
        end
        return
    end
    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.RightControl then
        Main.Visible = not Main.Visible
    end
end)

-- ============================================================
-- LOOP PRINCIPAL
-- ============================================================
local hbConn = RunService.Heartbeat:Connect(function()
    local ok, err = pcall(function()
        RenderESP()
        UpdateRadar()
        UpdateFOVCircle()
        if isAimbotKeyDown() then
            ApplyAimbot()
        end
    end)
    if not ok then
        warn("[CHINON HUB] loop erro: " .. tostring(err))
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
    _G._ChinonTWW_OpenMenu = nil
    print("[CHINON HUB] TWW script killed.")
end

Main.Visible = true
print("[CHINON HUB] TWW v8 carregado. Menu aberto (RightControl alterna, HUB reabre loader).")
