-- CHINON HUB — loader / spy / UI
-- File: main_hub.lua
-- Roblox multi-game hub. Scripts carregados via HttpGet + loadstring.
--
-- Contratos:
--   _G._ChinonKillHub[placeId]           <- hub registra unload próprio
--   _G._ChinonKill[placeId][key]         <- cada script registra seu unload
--   _G._ChinonHub_SetVisible(b)          -> mostra/esconde painel do hub (só UI)
--   _G._ChinonHub_Exclusive()            -> devolve bool (exclusividade de painéis)
--   _G._ChinonTWW_SetVisible(b)          -> TWW expõe; hub chama para painel do TWW
--   _G._ChinonTWW_SetEnabled(b)          -> TWW expõe; controla ESP/aimbot
--   _G._ChinonTWW_GetState()             -> TWW expõe; estado p/ Spy Reader
--   _G._ChinonTWW_GetEspObjects()        -> TWW expõe; contagem de ESP objetos

local Players            = game:GetService("Players")
local CoreGui            = game:GetService("CoreGui")
local MarketplaceService = game:GetService("MarketplaceService")
local Workspace          = game:GetService("Workspace")

local PLACE_ID = game.PlaceId
local HUB_NAME = "CHINON HUB"
local HUB_SUB  = "LOADER · SPY · VELOCITY"

local CONFIG = {
    repo = getgenv().CHINON_REPO or "https://raw.githubusercontent.com/arthurcqr/chinonhub/refs/heads/main",
}

local REPO_FALLBACKS = {
    "https://cdn.jsdelivr.net/gh/arthurcqr/chinonhub@main",
}

local Registry = {
    the_wild_west = {
        path     = "scripts/the_wild_west.lua",
        title    = "THE WILD WEST",
        desc     = "ESP · AIMBOT · NPC IA · ITENS · RADAR · BONES · TRACERS · NORACDOLL · WEAPONRY · DIAG",
        placeIds = { 2317712696 },
    },
    the_wild_west_test = {
        path     = "scripts/the_wild_west.lua",
        title    = "THE WILD WEST (TEST V7)",
        desc     = "VERSÃO ANTERIOR DE TESTE",
        placeIds = { 2317712696 },
    },
}

local State = {
    loaded       = {},
    hubVisible   = true,
    tab          = "scripts",
    hubFrame     = nil,
    hubGui       = nil,
    floatBtn     = nil,
    spyRefreshFn = nil,
    config = {
        exclusivePanels = true,
        spyRefresh      = 2,
        openMode        = "Painel",
    },
}

-- Kill tables — separados por dono, por placeId
_G._ChinonKillHub = _G._ChinonKillHub or {}
_G._ChinonKill    = _G._ChinonKill    or {}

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

local function padding(inst, t, b, l, r)
    local p = Instance.new("UIPadding")
    p.PaddingTop    = UDim.new(0, t or 0)
    p.PaddingBottom = UDim.new(0, b or 0)
    p.PaddingLeft   = UDim.new(0, l or 0)
    p.PaddingRight  = UDim.new(0, r or 0)
    p.Parent = inst
    return p
end

local function listLayout(inst, gap, dir)
    local l = Instance.new("UIListLayout")
    l.FillDirection = dir or Enum.FillDirection.Vertical
    l.Padding       = UDim.new(0, gap or 6)
    l.SortOrder     = Enum.SortOrder.LayoutOrder
    l.Parent = inst
    return l
end

local function getGuiParent()
    local gui = Instance.new("ScreenGui")
    gui.Name           = "ChinonHubGui"
    gui.ResetOnSpawn   = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.IgnoreGuiInset = true
    local ok = pcall(function() gui.Parent = CoreGui end)
    if not ok then gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui") end
    return gui
end

-- ============================================================
-- UI Components
-- ============================================================
local UI = {}

function UI.MakeCard(parent, title, desc, accent)
    local card = Instance.new("Frame")
    card.Name = "Card_" .. title
    card.Size = UDim2.new(1, 0, 0, 0)
    card.AutomaticSize = Enum.AutomaticSize.Y
    card.BackgroundColor3 = COL.card
    card.BorderSizePixel = 0
    card.Parent = parent
    round(card, 10)
    stroke(card, COL.line, 1)
    padding(card, 12, 12, 14, 14)
    listLayout(card, 8)

    local hdr = Instance.new("Frame")
    hdr.Size = UDim2.new(1, 0, 0, 20)
    hdr.BackgroundTransparency = 1
    hdr.LayoutOrder = 1
    hdr.Parent = card

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 8, 0, 8)
    dot.Position = UDim2.new(0, 0, 0.5, -4)
    dot.BackgroundColor3 = accent or COL.accent
    dot.BorderSizePixel = 0
    dot.Parent = hdr
    round(dot, 4)

    local titleLbl = Instance.new("TextLabel")
    titleLbl.Size = UDim2.new(1, -90, 1, 0)
    titleLbl.Position = UDim2.new(0, 16, 0, 0)
    titleLbl.BackgroundTransparency = 1
    titleLbl.Text = title
    titleLbl.TextColor3 = COL.text
    titleLbl.TextXAlignment = Enum.TextXAlignment.Left
    titleLbl.Font = Enum.Font.GothamBold
    titleLbl.TextSize = 12
    titleLbl.Parent = hdr

    local statusLbl = Instance.new("TextLabel")
    statusLbl.Size = UDim2.new(0, 90, 1, 0)
    statusLbl.Position = UDim2.new(1, -90, 0, 0)
    statusLbl.BackgroundTransparency = 1
    statusLbl.Text = "○ OFF"
    statusLbl.TextColor3 = COL.textDim
    statusLbl.TextXAlignment = Enum.TextXAlignment.Right
    statusLbl.Font = Enum.Font.Gotham
    statusLbl.TextSize = 11
    statusLbl.Parent = hdr

    if desc and desc ~= "" then
        local d = Instance.new("TextLabel")
        d.Size = UDim2.new(1, 0, 0, 14)
        d.BackgroundTransparency = 1
        d.Text = desc
        d.TextColor3 = COL.textDim
        d.TextXAlignment = Enum.TextXAlignment.Left
        d.Font = Enum.Font.Gotham
        d.TextSize = 10
        d.LayoutOrder = 2
        d.Parent = card
    end

    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 30)
    row.BackgroundTransparency = 1
    row.LayoutOrder = 3
    row.Parent = card
    local rl = Instance.new("UIListLayout")
    rl.FillDirection = Enum.FillDirection.Horizontal
    rl.Padding       = UDim.new(0, 8)
    rl.SortOrder     = Enum.SortOrder.LayoutOrder
    rl.Parent = row

    return card, { dot = dot, status = statusLbl, title = titleLbl, row = row }
end

function UI.AddRowSwitch(parent, label, getter, setter)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 28)
    row.BackgroundTransparency = 1
    row.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -60, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = COL.text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 12
    lbl.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 44, 0, 22)
    btn.Position = UDim2.new(1, -44, 0.5, -11)
    btn.BorderSizePixel = 0
    btn.BackgroundColor3 = getter() and COL.green or COL.card2
    btn.Text = getter() and "ON" or "OFF"
    btn.TextColor3 = COL.text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10
    btn.Parent = row
    round(btn, 6)

    btn.MouseButton1Click:Connect(function()
        local nv = not getter()
        setter(nv)
        btn.BackgroundColor3 = nv and COL.green or COL.card2
        btn.Text = nv and "ON" or "OFF"
    end)

    return row, btn
end

function UI.AddRowSlider(parent, label, minV, maxV, getter, setter)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 32)
    row.BackgroundTransparency = 1
    row.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 0, 14)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = COL.text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 12
    lbl.Parent = row

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, 0, 0, 8)
    track.Position = UDim2.new(0, 0, 0, 20)
    track.BackgroundColor3 = COL.card2
    track.BorderSizePixel = 0
    track.Parent = row
    round(track, 4)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = COL.accent
    fill.BorderSizePixel = 0
    fill.Parent = track
    round(fill, 4)

    local click = Instance.new("TextButton")
    click.Size = UDim2.new(1, 0, 0, 8)
    click.Position = UDim2.new(0, 0, 0, 20)
    click.BackgroundTransparency = 1
    click.Text = ""
    click.Parent = row
    click.ZIndex = 2

    local function refresh()
        local v = getter()
        local frac = (v - minV) / (maxV - minV)
        fill.Size = UDim2.new(math.clamp(frac, 0, 1), 0, 1, 0)
        lbl.Text = label .. ": " .. string.format("%.1f", v)
    end

    click.MouseButton1Click:Connect(function()
        local step = (maxV - minV) / 10
        local v = getter() + step
        if v > maxV then v = minV end
        setter(v)
        refresh()
    end)

    refresh()
    return row, click
end

function UI.AddCycleButton(parent, label, options, getter, setter)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 28)
    row.BackgroundTransparency = 1
    row.Parent = parent

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -110, 1, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = COL.text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 12
    lbl.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 100, 0, 22)
    btn.Position = UDim2.new(1, -100, 0.5, -11)
    btn.BackgroundColor3 = COL.card2
    btn.BorderSizePixel = 0
    btn.Text = tostring(getter())
    btn.TextColor3 = COL.text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10
    btn.Parent = row
    round(btn, 6)

    btn.MouseButton1Click:Connect(function()
        local cur = getter()
        local idx = 1
        for i, o in ipairs(options) do
            if o == cur then idx = i; break end
        end
        local nv = options[(idx % #options) + 1]
        setter(nv)
        btn.Text = tostring(nv)
    end)

    return row, btn
end

-- ============================================================
-- Hub visibility / exclusivity
-- ============================================================
local function hubSetVisible(v)
    v = v and true or false
    State.hubVisible = v
    if State.hubFrame then State.hubFrame.Visible = v end
    if State.floatBtn then State.floatBtn.Visible = not v end
    if v and State.config.exclusivePanels then
        for _, entry in pairs(State.loaded) do
            if entry.panel then pcall(entry.panel, false) end
        end
    end
end
_G._ChinonHub_SetVisible = hubSetVisible
_G._ChinonHub_Exclusive = function()
    return State.config.exclusivePanels
end

local function openScriptPanel(key)
    local entry = State.loaded[key]
    if not entry or not entry.panel then return end
    if State.config.openMode == "Nada" then return end
    if State.hubFrame then State.hubFrame.Visible = false end
    State.hubVisible = false
    if State.floatBtn then State.floatBtn.Visible = true end
    pcall(entry.panel, true)
end

-- ============================================================
-- Loader
-- ============================================================
local function httpGet(url)
    local ok, body = pcall(function() return game:HttpGet(url) end)
    if not ok then return nil, tostring(body) end
    if type(body) ~= "string" or #body == 0 then return nil, "empty body" end
    return body
end

local function fetchScript(path)
    local bases = { CONFIG.repo }
    for _, b in ipairs(REPO_FALLBACKS) do bases[#bases + 1] = b end

    local lastErr = "sem base URL configurada"
    for _, base in ipairs(bases) do
        if type(base) == "string" and base:find("https://") and not base:find("SEU_REPO") then
            local url = base .. "/" .. path
            local body, err = httpGet(url)
            if body then return body, url end
            lastErr = tostring(err) .. " @ " .. url
        end
    end
    return nil, lastErr
end

-- Kill por script: _G._ChinonKill[placeId][key]
local function killSlot(placeId)
    placeId = placeId or PLACE_ID
    _G._ChinonKill[placeId] = _G._ChinonKill[placeId] or {}
    return _G._ChinonKill[placeId]
end

local function registerHubKill(fn)
    _G._ChinonKillHub[PLACE_ID] = fn
end

local function loadScript(key)
    local cfg = Registry[key]
    if not cfg then return false, "unknown key" end
    if State.loaded[key] then return true end

    local body, err = fetchScript(cfg.path)
    if not body then return false, "http: " .. tostring(err) end

    local fn, perr = loadstring(body, "@" .. key)
    if not fn then return false, "parse: " .. tostring(perr) end

    -- o script vai registrar _G._ChinonKill[placeId][key] = unload
    local ok, res = pcall(fn)
    if not ok then return false, "run: " .. tostring(res) end

    local api = (type(res) == "table") and res or {}
    local panel  = api.SetVisible or _G._ChinonTWW_SetVisible
    local unload = api.Unload or (killSlot()[key])

    if type(panel) ~= "function" then
        return false, "script sem SetVisible"
    end
    if type(unload) ~= "function" then
        unload = function() end
    end

    State.loaded[key] = {
        api    = api,
        panel  = panel,
        unload = unload,
        title  = cfg.title,
    }
    return true
end

local function unloadScript(key)
    local entry = State.loaded[key]
    if not entry then return end

    -- 1) kill específico do script nesse placeId
    local slot = killSlot()
    local sk = slot[key]
    if type(sk) == "function" then
        pcall(sk)
    end

    -- 2) unload da api retornada
    if entry.api and type(entry.api.Unload) == "function" then
        pcall(entry.api.Unload)
    elseif entry.unload then
        pcall(entry.unload)
    end

    slot[key] = nil
    State.loaded[key] = nil
end

-- ============================================================
-- Cards
-- ============================================================
local function makeScriptCard(parent, key)
    local cfg = Registry[key]
    local card, parts = UI.MakeCard(parent, cfg.title, cfg.desc, COL.accent)

    local function mkBtn(text, color, order)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 110, 1, 0)
        b.BackgroundColor3 = color
        b.BorderSizePixel = 0
        b.Text = text
        b.TextColor3 = COL.text
        b.Font = Enum.Font.GothamBold
        b.TextSize = 11
        b.LayoutOrder = order
        b.Parent = parts.row
        round(b, 6)
        return b
    end

    local btnLoad   = mkBtn("Carregar",    COL.green, 1)
    local btnUnload = mkBtn("Descarregar", COL.red,   2)
    local btnOpen   = mkBtn("Abrir",       COL.blue,  3)
    btnOpen.BackgroundTransparency = 0.55
    btnOpen.Active = false

    local function refresh()
        local entry = State.loaded[key]
        if entry then
            parts.dot.BackgroundColor3 = COL.green
            parts.status.Text = "● CARREGADO"
            parts.status.TextColor3 = COL.green
            btnOpen.BackgroundTransparency = 0
            btnOpen.Active = true
        else
            parts.dot.BackgroundColor3 = COL.accent
            parts.status.Text = "○ OFF"
            parts.status.TextColor3 = COL.textDim
            btnOpen.BackgroundTransparency = 0.55
            btnOpen.Active = false
        end
    end

    btnLoad.MouseButton1Click:Connect(function()
        local ok, err = loadScript(key)
        if not ok then
            parts.status.Text = "✕ ERR"
            parts.status.TextColor3 = COL.red
            warn("[CHINON] load fail (" .. key .. "):", err)
            return
        end
        refresh()
    end)

    btnUnload.MouseButton1Click:Connect(function()
        unloadScript(key)
        refresh()
    end)

    btnOpen.MouseButton1Click:Connect(function()
        if not State.loaded[key] then return end
        openScriptPanel(key)
    end)

    refresh()
    return card
end

-- ============================================================
-- Tabs
-- ============================================================
local tabs = {}
local tabButtons = {}

local function showTab(name)
    State.tab = name
    for k, frame in pairs(tabs) do
        if frame then frame.Visible = (k == name) end
    end
    for k, btn in pairs(tabButtons) do
        btn.BackgroundColor3 = (k == name) and COL.card2 or COL.bg
        btn.TextColor3 = (k == name) and COL.text or COL.textDim
    end
    if name == "spy" and State.spyRefreshFn then
        pcall(State.spyRefreshFn)
    end
end

local function buildScriptsTab(parent)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -24, 1, -70)
    frame.Position = UDim2.new(0, 12, 0, 60)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    local header = Instance.new("TextLabel")
    header.Size = UDim2.new(1, 0, 0, 22)
    header.BackgroundTransparency = 1
    header.Text = "JOGOS / SCRIPTS"
    header.TextColor3 = COL.accent
    header.TextXAlignment = Enum.TextXAlignment.Left
    header.Font = Enum.Font.GothamBold
    header.TextSize = 16
    header.Parent = frame

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1, 0, 0, 14)
    sub.Position = UDim2.new(0, 0, 0, 24)
    sub.BackgroundTransparency = 1
    sub.Text = "Jogo atual: (" .. PLACE_ID .. ") · " .. tostring(game.CreatorId or "?")
    sub.TextColor3 = COL.textDim
    sub.TextXAlignment = Enum.TextXAlignment.Left
    sub.Font = Enum.Font.Gotham
    sub.TextSize = 10
    sub.Parent = frame

    task.spawn(function()
        local ok, info = pcall(function() return MarketplaceService:GetProductInfo(PLACE_ID) end)
        if ok and info and info.Name then
            sub.Text = "Jogo atual: " .. info.Name .. " (" .. PLACE_ID .. ")"
        end
    end)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, 0, 1, -50)
    scroll.Position = UDim2.new(0, 0, 0, 44)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 3
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = frame
    listLayout(scroll, 10)

    for key in pairs(Registry) do
        makeScriptCard(scroll, key)
    end

    tabs.scripts = frame
    return frame
end

-- ============================================================
-- SPY READER — lê o estado real do TWW + loader
-- ============================================================
local function buildSpyTab(parent)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -24, 1, -70)
    frame.Position = UDim2.new(0, 12, 0, 60)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    local header = Instance.new("TextLabel")
    header.Size = UDim2.new(1, 0, 0, 22)
    header.BackgroundTransparency = 1
    header.Text = "SPY READER"
    header.TextColor3 = COL.accent
    header.TextXAlignment = Enum.TextXAlignment.Left
    header.Font = Enum.Font.GothamBold
    header.TextSize = 16
    header.Parent = frame

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, 0, 1, -30)
    scroll.Position = UDim2.new(0, 0, 0, 28)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 3
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = frame

    local txt = Instance.new("TextLabel")
    txt.Size = UDim2.new(1, 0, 0, 0)
    txt.AutomaticSize = Enum.AutomaticSize.Y
    txt.BackgroundTransparency = 1
    txt.Text = ""
    txt.TextColor3 = COL.text
    txt.TextXAlignment = Enum.TextXAlignment.Left
    txt.TextYAlignment = Enum.TextYAlignment.Top
    txt.Font = Enum.Font.Code
    txt.TextSize = 11
    txt.TextWrapped = true
    txt.Parent = scroll

    tabs.spy = frame

    local function refreshSpy()
        local lines = {}
        local function add(s) lines[#lines + 1] = s end

        add("== Session ==")
        add("PlaceId          : " .. PLACE_ID)
        add("PlaceVersion     : " .. tostring(game.PlaceVersion or "?"))
        add("JobId            : " .. tostring(game.JobId or "?"))
        add("CreatorId        : " .. tostring(game.CreatorId or "?"))
        add("Players          : " .. #Players:GetPlayers())
        add("Camera           : " .. tostring(Workspace.CurrentCamera ~= nil))
        add("")

        add("== Kill registry ==")
        local hubKill = _G._ChinonKillHub and _G._ChinonKillHub[PLACE_ID]
        add("  Hub kill         : " .. (type(hubKill) == "function" and "ok" or "nil"))
        local slot = _G._ChinonKill and _G._ChinonKill[PLACE_ID]
        if type(slot) == "table" then
            local ks = {}
            for k, v in pairs(slot) do
                ks[#ks + 1] = k .. "=" .. (type(v) == "function" and "ok" or type(v))
            end
            table.sort(ks)
            add("  Script kills     : " .. (#ks > 0 and table.concat(ks, ", ") or "(nenhum)"))
        else
            add("  Script kills     : (nenhum)")
        end
        add("")

        add("== Loaded scripts ==")
        local loadedCount = 0
        for key, entry in pairs(State.loaded) do
            loadedCount = loadedCount + 1
            local api = entry.api or {}
            add(string.format("  %s  title=%s  SetVisible=%s  SetEnabled=%s  Unload=%s",
                key,
                tostring(entry.title),
                type(entry.panel) == "function" and "ok" or "nil",
                type(api.SetEnabled) == "function" and "ok" or "nil",
                type(entry.unload) == "function" and "ok" or "nil"))
        end
        if loadedCount == 0 then add("  (nenhum)") end
        add("")

        add("== TWW state ==")
        if type(_G._ChinonTWW_GetState) == "function" then
            local ok, st = pcall(_G._ChinonTWW_GetState)
            if ok and type(st) == "table" then
                add("  enabled          : " .. tostring(st.enabled))
                add("  panelVisible     : " .. tostring(st.panelVisible))
                local cfg = st.config or {}
                add("  esp/boxes/tracers: " .. tostring(cfg.esp) .. " / " .. tostring(cfg.boxes) .. " / " .. tostring(cfg.tracers))
                add("  names/health     : " .. tostring(cfg.names) .. " / " .. tostring(cfg.health))
                add("  npc/animals/ores : " .. tostring(cfg.npc) .. " / " .. tostring(cfg.animals) .. " / " .. tostring(cfg.ores))
                add("  aimbot           : " .. tostring(cfg.aimbot) .. "  smooth=" .. tostring(cfg.aimbotSmooth) .. "  part=" .. tostring(cfg.aimbotPart))
            else
                add("  GetState failed: " .. tostring(st))
            end
        else
            add("  _G._ChinonTWW_GetState: nil (TWW não carregado)")
        end
        if type(_G._ChinonTWW_GetEspObjects) == "function" then
            local ok, n = pcall(_G._ChinonTWW_GetEspObjects)
            add("  esp objects      : " .. (ok and tostring(n) or "err"))
        end
        add("")

        add("== Workspace scanner ==")
        local ent = Workspace:FindFirstChild("WORKSPACE_Entities")
        if ent then
            for _, fname in ipairs({"Players", "Animals", "NPC"}) do
                local f = ent:FindFirstChild(fname)
                local n = 0
                if f then n = #f:GetChildren() end
                add("  Entities." .. fname .. " : " .. n)
            end
        else
            add("  WORKSPACE_Entities: MISSING")
        end

        local inter = Workspace:FindFirstChild("WORKSPACE_Interactables")
        if inter then
            local mining = inter:FindFirstChild("Mining")
            local deps = mining and mining:FindFirstChild("OreDeposits")
            local n = 0
            if deps then n = #deps:GetChildren() end
            add("  Interactables.Mining.OreDeposits : " .. n)
        else
            add("  WORKSPACE_Interactables: MISSING")
        end

        txt.Text = table.concat(lines, "\n")
    end

    State.spyRefreshFn = refreshSpy

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 120, 0, 26)
    btn.Position = UDim2.new(1, -120, 0, 0)
    btn.BackgroundColor3 = COL.blue
    btn.BorderSizePixel = 0
    btn.Text = "Refresh"
    btn.TextColor3 = COL.text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.Parent = frame
    round(btn, 6)
    btn.MouseButton1Click:Connect(refreshSpy)

    refreshSpy()
    return frame
end

local function buildConfigTab(parent)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -24, 1, -70)
    frame.Position = UDim2.new(0, 12, 0, 60)
    frame.BackgroundTransparency = 1
    frame.Parent = parent

    local header = Instance.new("TextLabel")
    header.Size = UDim2.new(1, 0, 0, 22)
    header.BackgroundTransparency = 1
    header.Text = "CONFIG"
    header.TextColor3 = COL.accent
    header.TextXAlignment = Enum.TextXAlignment.Left
    header.Font = Enum.Font.GothamBold
    header.TextSize = 16
    header.Parent = frame

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, 0, 1, -30)
    scroll.Position = UDim2.new(0, 0, 0, 28)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 3
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = frame
    listLayout(scroll, 10)

    local card = UI.MakeCard(scroll, "Hub", "comportamento do loader", COL.accent)
    local inner = Instance.new("Frame")
    inner.Size = UDim2.new(1, 0, 0, 0)
    inner.AutomaticSize = Enum.AutomaticSize.Y
    inner.BackgroundTransparency = 1
    inner.LayoutOrder = 4
    inner.Parent = card
    listLayout(inner, 4)

    UI.AddRowSwitch(inner, "Exclusividade de painéis (Hub ↔ Script)",
        function() return State.config.exclusivePanels end,
        function(v) State.config.exclusivePanels = v end)

    UI.AddRowSlider(inner, "Spy refresh (s)", 0.5, 10,
        function() return State.config.spyRefresh end,
        function(v) State.config.spyRefresh = v end)

    UI.AddCycleButton(inner, "Modo de abertura", {"Painel", "Nada"},
        function() return State.config.openMode end,
        function(v) State.config.openMode = v end)

    tabs.config = frame
    return frame
end

-- ============================================================
-- Build hub shell
-- ============================================================
local function buildHub()
    local gui = getGuiParent()
    State.hubGui = gui

    local root = Instance.new("Frame")
    root.Name = "Root"
    root.Size = UDim2.new(0, 780, 0, 520)
    root.Position = UDim2.new(0.5, -390, 0.5, -260)
    root.BackgroundColor3 = COL.bg
    root.BorderSizePixel = 0
    root.Active = true
    root.Draggable = true
    root.Parent = gui
    round(root, 14)
    stroke(root, COL.line, 1)
    State.hubFrame = root

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, 0, 0, 56)
    bar.BackgroundTransparency = 1
    bar.Parent = root

    local cIcon = Instance.new("TextLabel")
    cIcon.Size = UDim2.new(0, 40, 0, 40)
    cIcon.Position = UDim2.new(0, 12, 0.5, -20)
    cIcon.BackgroundColor3 = COL.card
    cIcon.BorderSizePixel = 0
    cIcon.Text = "C"
    cIcon.TextColor3 = COL.accent
    cIcon.Font = Enum.Font.GothamBlack
    cIcon.TextSize = 20
    cIcon.Parent = bar
    round(cIcon, 8)
    stroke(cIcon, COL.accent, 1)

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -120, 0, 22)
    title.Position = UDim2.new(0, 62, 0, 8)
    title.BackgroundTransparency = 1
    title.Text = HUB_NAME
    title.TextColor3 = COL.text
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 16
    title.Parent = bar

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1, -120, 0, 14)
    sub.Position = UDim2.new(0, 62, 0, 30)
    sub.BackgroundTransparency = 1
    sub.Text = HUB_SUB
    sub.TextColor3 = COL.accent
    sub.Font = Enum.Font.Gotham
    sub.TextSize = 9
    sub.Parent = bar

    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.new(0, 34, 0, 30)
    minBtn.Position = UDim2.new(1, -80, 0.5, -15)
    minBtn.BackgroundColor3 = COL.card
    minBtn.BorderSizePixel = 0
    minBtn.Text = "—"
    minBtn.TextColor3 = COL.text
    minBtn.Font = Enum.Font.GothamBold
    minBtn.TextSize = 14
    minBtn.Parent = bar
    round(minBtn, 6)
    minBtn.MouseButton1Click:Connect(function() hubSetVisible(false) end)

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 34, 0, 30)
    closeBtn.Position = UDim2.new(1, -42, 0.5, -15)
    closeBtn.BackgroundColor3 = COL.accent
    closeBtn.BorderSizePixel = 0
    closeBtn.Text = "×"
    closeBtn.TextColor3 = COL.text
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 16
    closeBtn.Parent = bar
    round(closeBtn, 6)
    closeBtn.MouseButton1Click:Connect(function() hubSetVisible(false) end)

    local side = Instance.new("Frame")
    side.Size = UDim2.new(0, 170, 1, -56)
    side.Position = UDim2.new(0, 0, 0, 56)
    side.BackgroundTransparency = 1
    side.Parent = root
    listLayout(side, 4)
    padding(side, 8, 8, 8, 8)

    local function mkSide(name, label)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 34)
        b.BackgroundColor3 = COL.bg
        b.BorderSizePixel = 0
        b.Text = label
        b.TextColor3 = COL.textDim
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.Font = Enum.Font.Gotham
        b.TextSize = 12
        b.Parent = side
        padding(b, 0, 0, 10, 0)
        round(b, 6)
        b.MouseButton1Click:Connect(function() showTab(name) end)
        tabButtons[name] = b
        return b
    end

    mkSide("scripts", "Jogos / Scripts")
    mkSide("spy",     "Spy Reader")
    mkSide("config",  "Config")

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -170, 1, -56)
    content.Position = UDim2.new(0, 170, 0, 56)
    content.BackgroundTransparency = 1
    content.Parent = root

    buildScriptsTab(content)
    buildSpyTab(content)
    buildConfigTab(content)
    showTab("scripts")

    local floatBtn = Instance.new("TextButton")
    floatBtn.Size = UDim2.new(0, 40, 0, 40)
    floatBtn.Position = UDim2.new(0, 12, 0, 12)
    floatBtn.BackgroundColor3 = COL.card
    floatBtn.BorderSizePixel = 0
    floatBtn.Text = "C"
    floatBtn.TextColor3 = COL.accent
    floatBtn.Font = Enum.Font.GothamBlack
    floatBtn.TextSize = 20
    floatBtn.Visible = false
    floatBtn.Parent = gui
    round(floatBtn, 8)
    stroke(floatBtn, COL.accent, 1)
    floatBtn.MouseButton1Click:Connect(function() hubSetVisible(true) end)
    State.floatBtn = floatBtn

    return gui, root
end

-- ============================================================
-- Hub unload
-- ============================================================
local function unloadHub()
    for key, _ in pairs(State.loaded) do
        pcall(unloadScript, key)
    end

    if State.hubGui then
        pcall(function() State.hubGui:Destroy() end)
        State.hubGui = nil
    end
    State.hubFrame = nil
    State.floatBtn = nil

    if _G._ChinonKillHub[PLACE_ID] == unloadHub then
        _G._ChinonKillHub[PLACE_ID] = nil
    end
    if _G._ChinonHub_SetVisible == hubSetVisible then
        _G._ChinonHub_SetVisible = nil
    end
    if _G._ChinonHub_Exclusive then
        _G._ChinonHub_Exclusive = nil
    end
end

-- ============================================================
-- Boot
-- ============================================================
local function boot()
    buildHub()
    hubSetVisible(true)
    registerHubKill(unloadHub)

    task.spawn(function()
        while State.hubGui and State.hubGui.Parent do
            task.wait(math.max(0.5, State.config.spyRefresh or 2))
            if tabs.spy and tabs.spy.Visible and State.spyRefreshFn then
                pcall(State.spyRefreshFn)
            end
        end
    end)
end

boot()
