-- THE WILD WEST — overlay
-- File: scripts/the_wild_west.lua
-- ESP / aimbot / scanners. Carregado pelo CHINON HUB via loadstring.
--
-- Contrato:
--   _G._ChinonKill[placeId]         = unload (este script registra)
--   _G._ChinonTWW_SetVisible(bool)  = mostra/esconde PAINEL (ESP intacto)
--   _G._ChinonTWW_SetEnabled(bool)  = liga/desliga ESP/aimbot/overlay
--   _G._ChinonHub_SetVisible(bool)  = mostra/esconde painel do hub
--
-- Retorno: tabela { Name, SetVisible, SetEnabled, Unload }

local Players         = game:GetService("Players")
local RunService      = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local CoreGui         = game:GetService("CoreGui")
local Workspace       = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera      = Workspace.CurrentCamera
local PLACE_ID    = game.PlaceId

-- ============================================================
-- State
-- ============================================================
local State = {
    enabled      = false,
    panelVisible = false,
    config = {
        esp         = true,
        boxes       = true,
        tracers     = true,
        names       = true,
        health      = true,
        npc         = true,
        animals     = true,
        ores        = true,
        aimbot      = false,
        aimbotSmooth = 5.0,
        aimbotFOV   = 120,
        aimbotPart  = "Head",
    },
    espObjects = {},  -- [rig] = { box, stroke, name, hpBg, hpFill, tracer }
    oreObjects = {},  -- [ore] = { box, stroke, name }
}

local COL = {
    bg      = Color3.fromRGB(14, 14, 17),
    card    = Color3.fromRGB(22, 22, 26),
    card2   = Color3.fromRGB(30, 30, 36),
    line    = Color3.fromRGB(40, 40, 48),
    text    = Color3.fromRGB(232, 232, 238),
    textDim = Color3.fromRGB(140, 140, 152),
    accent  = Color3.fromRGB(230, 60, 60),
    green   = Color3.fromRGB(46, 200, 120),
    red     = Color3.fromRGB(220, 70, 80),
    blue    = Color3.fromRGB(70, 140, 240),
    yellow  = Color3.fromRGB(240, 210, 90),
    cyan    = Color3.fromRGB(80, 220, 220),
}

local ROLE_COLORS = {
    Player = COL.red,
    NPC    = COL.yellow,
    Animal = COL.green,
    Ore    = COL.cyan,
    Unknown = COL.yellow,
}

-- ============================================================
-- Helpers UI (self-contained, mesmo padrão visual do hub)
-- ============================================================
local function round(inst, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r)
    c.Parent = inst
    return c
end

local function stroke(inst, col, thick)
    local s = Instance.new("UIStroke")
    s.Color = col
    s.Thickness = thick
    s.Parent = inst
    return s
end

local function getGui()
    local gui = Instance.new("ScreenGui")
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.IgnoreGuiInset = true
    local ok = pcall(function() gui.Parent = CoreGui end)
    if not ok then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end
    return gui
end

-- ============================================================
-- Scanner
-- ============================================================
local function scanRigs()
    local out = {}
    local root = Workspace:FindFirstChild("WORKSPACE_Entities")
    if not root then return out end
    for _, folderName in ipairs({"Players", "Animals", "NPC"}) do
        local folder = root:FindFirstChild(folderName)
        if folder then
            for _, rig in ipairs(folder:GetChildren()) do
                if rig:IsA("Model") and rig:FindFirstChildOfClass("Humanoid") then
                    if rig ~= LocalPlayer.Character then
                        out[#out + 1] = rig
                    end
                end
            end
        end
    end
    return out
end

local function scanOres()
    local out = {}
    local inter = Workspace:FindFirstChild("WORKSPACE_Interactables")
    if not inter then return out end
    local mining = inter:FindFirstChild("Mining")
    if not mining then return out end
    local deps = mining:FindFirstChild("OreDeposits")
    if not deps then return out end
    for _, ore in ipairs(deps:GetChildren()) do
        if ore:IsA("BasePart") or ore:IsA("Model") then
            out[#out + 1] = ore
        end
    end
    return out
end

-- ============================================================
-- Role detection: CollectionService tags -> atributos -> Team -> Humanoid
-- ============================================================
local function getRole(rig)
    for _, t in ipairs(CollectionService:GetTags(rig)) do
        if t == "Player" or t == "NPC" or t == "Animal" then
            return t
        end
    end
    local a = rig:GetAttribute("Role") or rig:GetAttribute("Type") or rig:GetAttribute("Category")
    if type(a) == "string" then
        local l = a:lower()
        if l:find("animal") then return "Animal" end
        if l:find("npc")    then return "NPC" end
        if l:find("player") then return "Player" end
    end
    local team = rig:FindFirstChild("Team")
    if team and team:IsA("StringValue") then
        local v = team.Value:lower()
        if v:find("animal") then return "Animal" end
        if v:find("npc") or v:find("bandit") or v:find("sheriff") or v:find("outlaw") then
            return "NPC"
        end
        return "Player"
    end
    local plr = Players:GetPlayerFromCharacter(rig)
    if plr then return "Player" end
    return "NPC"
end

local function roleEnabled(role)
    if role == "NPC"    then return State.config.npc     end
    if role == "Animal" then return State.config.animals end
    if role == "Player" then return true                 end
    return true
end

-- ============================================================
-- ESP Overlay
-- ============================================================
local overlayGui = getGui()
overlayGui.Name = "ChinonTWWOverlay"
overlayGui.Enabled = false

local function getOrCreateEsp(rig)
    local o = State.espObjects[rig]
    if o then return o end
    o = {}

    o.box = Instance.new("Frame")
    o.box.BackgroundTransparency = 1
    o.box.BorderSizePixel = 0
    o.box.Parent = overlayGui
    o.stroke = Instance.new("UIStroke")
    o.stroke.Color = COL.accent
    o.stroke.Thickness = 1.5
    o.stroke.Parent = o.box

    o.name = Instance.new("TextLabel")
    o.name.BackgroundTransparency = 1
    o.name.TextColor3 = COL.text
    o.name.Font = Enum.Font.GothamBold
    o.name.TextSize = 11
    o.name.TextStrokeTransparency = 0
    o.name.Parent = overlayGui

    o.hpBg = Instance.new("Frame")
    o.hpBg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    o.hpBg.BorderSizePixel = 0
    o.hpBg.Parent = overlayGui

    o.hpFill = Instance.new("Frame")
    o.hpFill.BackgroundColor3 = COL.green
    o.hpFill.BorderSizePixel = 0
    o.hpFill.Parent = o.hpBg

    o.tracer = Instance.new("Frame")
    o.tracer.BackgroundColor3 = COL.accent
    o.tracer.BorderSizePixel = 0
    o.tracer.AnchorPoint = Vector2.new(0, 0.5)
    o.tracer.Parent = overlayGui

    State.espObjects[rig] = o
    return o
end

local function destroyEsp(rig)
    local o = State.espObjects[rig]
    if not o then return end
    if o.box    then o.box:Destroy()    end
    if o.name   then o.name:Destroy()   end
    if o.hpBg   then o.hpBg:Destroy()   end
    if o.tracer then o.tracer:Destroy() end
    State.espObjects[rig] = nil
end

local function computeBox(rig)
    local hrp = rig:FindFirstChild("HumanoidRootPart")
    if not hrp then return nil end
    local pos = hrp.Position
    local head = rig:FindFirstChild("Head")
    local top = pos + Vector3.new(0, 3, 0)
    if head then top = head.Position + Vector3.new(0, head.Size.Y * 0.5, 0) end
    local bottom = pos - Vector3.new(0, 3, 0)

    local topS, topOn, topZ = Camera:WorldToViewportPoint(top)
    local botS, botOn, botZ = Camera:WorldToViewportPoint(bottom)
    if not (topOn and botOn) or topZ <= 0 or botZ <= 0 then return nil end

    local height = math.abs(botS.Y - topS.Y)
    if height < 6 then return nil end
    local width  = height * 0.65
    local cx     = (topS.X + botS.X) * 0.5
    return Vector2.new(cx - width * 0.5, topS.Y), Vector2.new(cx + width * 0.5, botS.Y)
end

local function updateEsp()
    local vp = Camera.ViewportSize
    local bottomCenter = Vector2.new(vp.X * 0.5, vp.Y)
    local rigs = scanRigs()
    local seen = {}

    for _, rig in ipairs(rigs) do
        seen[rig] = true
        local role = getRole(rig)
        local col  = ROLE_COLORS[role] or COL.yellow
        local show = State.config.esp and roleEnabled(role)
        local o    = getOrCreateEsp(rig)
        o.stroke.Color = col
        o.tracer.BackgroundColor3 = col

        local tl, br = nil, nil
        if show then tl, br = computeBox(rig) end

        if tl and br then
            o.box.Position = UDim2.new(0, tl.X, 0, tl.Y)
            o.box.Size     = UDim2.new(0, br.X - tl.X, 0, br.Y - tl.Y)
            o.box.Visible  = State.config.boxes

            local hum = rig:FindFirstChildOfClass("Humanoid")
            local txt = rig.Name
            if hum then
                txt = string.format("%s [%d/%d]",
                    rig.Name, math.floor(hum.Health), math.floor(hum.MaxHealth))
            end
            o.name.Text = txt
            o.name.Position = UDim2.new(0, tl.X, 0, tl.Y - 16)
            o.name.Size     = UDim2.new(0, br.X - tl.X, 0, 14)
            o.name.TextColor3 = col
            o.name.Visible  = State.config.names

            if hum and State.config.health then
                local frac = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                local bh = br.Y - tl.Y
                o.hpBg.Position = UDim2.new(0, tl.X - 6, 0, tl.Y)
                o.hpBg.Size     = UDim2.new(0, 4, 0, bh)
                o.hpBg.Visible  = true
                o.hpFill.Position = UDim2.new(0, 0, 1 - frac, 0)
                o.hpFill.Size     = UDim2.new(1, 0, frac, 0)
                o.hpFill.BackgroundColor3 = (frac > 0.5 and COL.green)
                    or (frac > 0.25 and COL.yellow) or COL.red
            else
                o.hpBg.Visible = false
            end

            if State.config.tracers then
                local from = bottomCenter
                local to   = Vector2.new((tl.X + br.X) * 0.5, br.Y)
                local dx, dy = to.X - from.X, to.Y - from.Y
                local len = math.sqrt(dx * dx + dy * dy)
                local ang = math.deg(math.atan2(dy, dx))
                o.tracer.Position = UDim2.new(0, from.X, 0, from.Y)
                o.tracer.Size     = UDim2.new(0, len, 0, 1)
                o.tracer.Rotation = ang
                o.tracer.Visible  = true
            else
                o.tracer.Visible = false
            end
        else
            o.box.Visible    = false
            o.name.Visible   = false
            o.tracer.Visible = false
            o.hpBg.Visible   = false
        end
    end

    for rig, _ in pairs(State.espObjects) do
        if not seen[rig] then destroyEsp(rig) end
    end
end

-- ============================================================
-- Ore ESP
-- ============================================================
local function getOrCreateOre(ore)
    local o = State.oreObjects[ore]
    if o then return o end
    o = {}
    o.box = Instance.new("Frame")
    o.box.BackgroundTransparency = 1
    o.box.BorderSizePixel = 0
    o.box.Parent = overlayGui
    o.stroke = Instance.new("UIStroke")
    o.stroke.Color = COL.cyan
    o.stroke.Thickness = 1
    o.stroke.Parent = o.box
    o.name = Instance.new("TextLabel")
    o.name.BackgroundTransparency = 1
    o.name.TextColor3 = COL.cyan
    o.name.Font = Enum.Font.GothamBold
    o.name.TextSize = 10
    o.name.TextStrokeTransparency = 0
    o.name.Parent = overlayGui
    State.oreObjects[ore] = o
    return o
end

local function destroyOre(ore)
    local o = State.oreObjects[ore]
    if not o then return end
    o.box:Destroy()
    o.name:Destroy()
    State.oreObjects[ore] = nil
end

local function updateOres()
    if not State.config.ores then
        for _, o in pairs(State.oreObjects) do
            o.box.Visible = false
            o.name.Visible = false
        end
        return
    end
    local seen = {}
    for _, ore in ipairs(scanOres()) do
        seen[ore] = true
        local pos, sz
        if ore:IsA("BasePart") then
            pos, sz = ore.Position, ore.Size
        else
            local ok, cf, s2 = pcall(function() return ore:GetBoundingBox() end)
            if ok then pos, sz = cf.Position, s2 end
        end
        if pos then
            local sp, on, z = Camera:WorldToViewportPoint(pos)
            local o = getOrCreateOre(ore)
            if on and z > 0 then
                local w = math.clamp(((sz and (sz.X + sz.Y) or 4)) * 6, 14, 46)
                o.box.Position = UDim2.new(0, sp.X - w * 0.5, 0, sp.Y - w * 0.5)
                o.box.Size     = UDim2.new(0, w, 0, w)
                o.box.Visible  = true
                o.name.Text    = ore.Name
                o.name.Position = UDim2.new(0, sp.X - 50, 0, sp.Y - w * 0.5 - 14)
                o.name.Size     = UDim2.new(0, 100, 0, 14)
                o.name.Visible  = true
            else
                o.box.Visible = false
                o.name.Visible = false
            end
        end
    end
    for ore, _ in pairs(State.oreObjects) do
        if not seen[ore] then destroyOre(ore) end
    end
end

-- ============================================================
-- Aimbot — cam.CFrame:Lerp(targetCF, alpha)
-- alpha = 1 - (smooth/10) * 0.95
-- ============================================================
local function aimbotStep()
    if not State.config.aimbot then return end
    local vp = Camera.ViewportSize
    local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    local fov = State.config.aimbotFOV
    local best, bestDist = nil, fov

    for _, rig in ipairs(scanRigs()) do
        local role = getRole(rig)
        if role == "Player" or role == "NPC" then
            local aimPart = rig:FindFirstChild(State.config.aimbotPart)
                or rig:FindFirstChild("HumanoidRootPart")
            if aimPart then
                local sp, on = Camera:WorldToViewportPoint(aimPart.Position)
                if on and sp.Z > 0 then
                    local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                    if d < bestDist then
                        bestDist = d
                        best = aimPart
                    end
                end
            end
        end
    end

    if best then
        local camPos = Camera.CFrame.Position
        local dir    = (best.Position - camPos).Unit
        local targetCF = CFrame.new(camPos, camPos + dir)
        local alpha = 1 - (State.config.aimbotSmooth / 10) * 0.95
        Camera.CFrame = Camera.CFrame:Lerp(targetCF, alpha)
    end
end

-- ============================================================
-- Enable / Disable / Panel
-- ============================================================
local function setEnabled(v)
    State.enabled = v and true or false
    overlayGui.Enabled = State.enabled
    if not State.enabled then
        for rig, _ in pairs(State.espObjects) do destroyEsp(rig) end
        for ore, _ in pairs(State.oreObjects) do destroyOre(ore) end
    end
end

-- ============================================================
-- Panel (controle dos toggles)
-- ============================================================
local panelGui = getGui()
panelGui.Name = "ChinonTWWPanel"
panelGui.Enabled = false

local function buildPanel()
    local root = Instance.new("Frame")
    root.Size = UDim2.new(0, 320, 0, 440)
    root.Position = UDim2.new(0.5, -160, 0.5, -220)
    root.BackgroundColor3 = COL.bg
    root.BorderSizePixel = 0
    root.Active = true
    root.Draggable = true
    root.Parent = panelGui
    round(root, 12)
    stroke(root, COL.line, 1)

    local hdr = Instance.new("Frame")
    hdr.Size = UDim2.new(1, 0, 0, 46)
    hdr.BackgroundTransparency = 1
    hdr.Parent = root

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -50, 1, 0)
    title.Position = UDim2.new(0, 14, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "THE WILD WEST — Overlay"
    title.TextColor3 = COL.text
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.Parent = hdr

    local backBtn = Instance.new("TextButton")
    backBtn.Size = UDim2.new(0, 30, 0, 30)
    backBtn.Position = UDim2.new(1, -40, 0.5, -15)
    backBtn.BackgroundColor3 = COL.accent
    backBtn.BorderSizePixel = 0
    backBtn.Text = "←"
    backBtn.TextColor3 = COL.text
    backBtn.Font = Enum.Font.GothamBold
    backBtn.TextSize = 14
    backBtn.Parent = hdr
    round(backBtn, 6)
    backBtn.MouseButton1Click:Connect(function()
        if _G._ChinonHub_SetVisible then
            _G._ChinonHub_SetVisible(true)
        else
            setPanelVisible(false)
        end
    end)

    local body = Instance.new("ScrollingFrame")
    body.Size = UDim2.new(1, -24, 1, -60)
    body.Position = UDim2.new(0, 12, 0, 50)
    body.BackgroundTransparency = 1
    body.BorderSizePixel = 0
    body.ScrollBarThickness = 3
    body.CanvasSize = UDim2.new(0, 0, 0, 0)
    body.AutomaticCanvasSize = Enum.AutomaticSize.Y
    body.Parent = root
    local ll = Instance.new("UIListLayout")
    ll.FillDirection = Enum.FillDirection.Vertical
    ll.Padding = UDim.new(0, 6)
    ll.SortOrder = Enum.SortOrder.LayoutOrder
    ll.Parent = body

    local function addSwitch(label, get, set)
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 28)
        row.BackgroundTransparency = 1
        row.Parent = body

        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, -60, 1, 0)
        l.BackgroundTransparency = 1
        l.Text = label
        l.TextColor3 = COL.text
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.Font = Enum.Font.Gotham
        l.TextSize = 12
        l.Parent = row

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0, 44, 0, 22)
        btn.Position = UDim2.new(1, -44, 0.5, -11)
        btn.BackgroundColor3 = get() and COL.green or COL.card2
        btn.BorderSizePixel = 0
        btn.Text = get() and "ON" or "OFF"
        btn.TextColor3 = COL.text
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 10
        btn.Parent = row
        round(btn, 6)

        btn.MouseButton1Click:Connect(function()
            local nv = not get()
            set(nv)
            btn.BackgroundColor3 = nv and COL.green or COL.card2
            btn.Text = nv and "ON" or "OFF"
        end)
    end

    addSwitch("ESP ativo",   function() return State.enabled       end, function(v) setEnabled(v) end)
    addSwitch("Caixas",      function() return State.config.boxes   end, function(v) State.config.boxes   = v end)
    addSwitch("Tracers",     function() return State.config.tracers end, function(v) State.config.tracers = v end)
    addSwitch("Nomes",       function() return State.config.names   end, function(v) State.config.names   = v end)
    addSwitch("Vida",        function() return State.config.health  end, function(v) State.config.health  = v end)
    addSwitch("NPCs",        function() return State.config.npc     end, function(v) State.config.npc     = v end)
    addSwitch("Animais",     function() return State.config.animals end, function(v) State.config.animals = v end)
    addSwitch("Minérios",    function() return State.config.ores    end, function(v) State.config.ores    = v end)
    addSwitch("Aimbot",      function() return State.config.aimbot  end, function(v) State.config.aimbot  = v end)

    -- smooth slider (cycle de 0..10 passo 2.5)
    local srow = Instance.new("Frame")
    srow.Size = UDim2.new(1, 0, 0, 28)
    srow.BackgroundTransparency = 1
    srow.Parent = body

    local slbl = Instance.new("TextLabel")
    slbl.Size = UDim2.new(1, -130, 1, 0)
    slbl.BackgroundTransparency = 1
    slbl.Text = string.format("Aimbot smooth: %.1f", State.config.aimbotSmooth)
    slbl.TextColor3 = COL.text
    slbl.TextXAlignment = Enum.TextXAlignment.Left
    slbl.Font = Enum.Font.Gotham
    slbl.TextSize = 12
    slbl.Parent = srow

    local sbtn = Instance.new("TextButton")
    sbtn.Size = UDim2.new(0, 120, 0, 20)
    sbtn.Position = UDim2.new(1, -120, 0.5, -10)
    sbtn.BackgroundColor3 = COL.card2
    sbtn.BorderSizePixel = 0
    sbtn.Text = ""
    sbtn.Parent = srow
    round(sbtn, 6)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(State.config.aimbotSmooth / 10, 0, 1, 0)
    fill.BackgroundColor3 = COL.accent
    fill.BorderSizePixel = 0
    fill.Parent = sbtn
    round(fill, 6)

    sbtn.MouseButton1Click:Connect(function()
        local nv = State.config.aimbotSmooth + 2.5
        if nv > 10 then nv = 0 end
        State.config.aimbotSmooth = nv
        slbl.Text = string.format("Aimbot smooth: %.1f", nv)
        fill.Size = UDim2.new(nv / 10, 0, 1, 0)
    end)
end

buildPanel()

local function setPanelVisible(v)
    State.panelVisible = v and true or false
    panelGui.Enabled = State.panelVisible
    if State.panelVisible and _G._ChinonHub_SetVisible then
        _G._ChinonHub_SetVisible(false)
    end
end

_G._ChinonTWW_SetVisible = setPanelVisible
_G._ChinonTWW_SetEnabled = setEnabled

-- ============================================================
-- Loop
-- ============================================================
local renderConn
renderConn = RunService.RenderStepped:Connect(function()
    if not State.enabled then return end
    updateEsp()
    updateOres()
    aimbotStep()
end)

-- ============================================================
-- Unload
-- ============================================================
local function unload()
    setEnabled(false)
    setPanelVisible(false)
    if renderConn then renderConn:Disconnect() end
    for rig, _ in pairs(State.espObjects) do destroyEsp(rig) end
    for ore, _ in pairs(State.oreObjects) do destroyOre(ore) end
    pcall(function() overlayGui:Destroy() end)
    pcall(function() panelGui:Destroy() end)
    if _G._ChinonTWW_SetVisible == setPanelVisible then _G._ChinonTWW_SetVisible = nil end
    if _G._ChinonTWW_SetEnabled == setEnabled     then _G._ChinonTWW_SetEnabled = nil end
    if _G._ChinonKill[PLACE_ID] == unload          then _G._ChinonKill[PLACE_ID] = nil end
end

_G._ChinonKill = _G._ChinonKill or {}
_G._ChinonKill[PLACE_ID] = unload

-- ============================================================
-- Auto-enable ao carregar (screenshot mostra CARREGADO com ESP ativo)
-- ============================================================
setEnabled(true)

return {
    Name       = "THE WILD WEST",
    SetVisible = setPanelVisible,
    SetEnabled = setEnabled,
    Unload     = unload,
}
