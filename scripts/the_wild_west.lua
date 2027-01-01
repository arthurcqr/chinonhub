-- language: Lua, file: main_hub.lua, target: Roblox executores
-- CHINON HUB v13.2 — Fix: loop de auto-load, F1/CTRL piscando, Kill real via _G._ChinonKill

local Players = game:GetService("Players")
local UIS     = game:GetService("UserInputService")
local HttpSvc = game:GetService("HttpService")
local MktSvc  = game:GetService("MarketplaceService")
local LP      = Players.LocalPlayer or Players:WaitForChild("LocalPlayer")

local function IdentifyExec()
    if type(identifyexecutor) == "function" then
        local ok, n = pcall(identifyexecutor)
        if ok and type(n) == "string" then return n end
    end
    return "Unknown"
end
local EXEC_NAME = IdentifyExec()

local Cap = {
    writefile      = type(writefile) == "function",
    readfile       = type(readfile) == "function",
    isfile         = type(isfile) == "function",
    delfile        = type(delfile) == "function",
    setclipboard   = type(setclipboard) == "function",
    getclipboard   = type(getclipboard) == "function",
    loadstring     = type(loadstring) == "function",
    load           = type(load) == "function",
    hookmetamethod = type(hookmetamethod) == "function",
    getnamecall    = type(getnamecallmethod) == "function",
}

local GameInfo = { placeId = game.PlaceId, name = "Desconhecido", creator = "Desconhecido" }
pcall(function()
    local ok, info = pcall(function() return MktSvc:GetProductInfo(game.PlaceId) end)
    if ok and type(info) == "table" then
        if type(info.Name) == "string" and #info.Name > 0 then GameInfo.name = info.Name end
        if type(info.Creator) == "table" and type(info.Creator.Name) == "string" then GameInfo.creator = info.Creator.Name end
    end
end)

local CACHE_TAG = "13.2"

local Registry = {
    {
        placeId = 2317712696,
        name    = "The Wild West",
        tag     = "ESP · AIMBOT · NPC IA · ITENS · RADAR · BONES · TRACERS · NORAGDOLL · WEAPONRY",
        url     = "https://raw.githubusercontent.com/arthurcqr/chinonhub/refs/heads/main/scripts/the_wild_west.lua?v=" .. CACHE_TAG,
        fallbackUrl = "https://cdn.jsdelivr.net/gh/arthurcqr/chinonhub@main/scripts/the_wild_west.lua?v=" .. CACHE_TAG,
    },
}

-- Estado global PERSISTENTE — não resetar a cada execução
_G._ChinonLoaderState = _G._ChinonLoaderState or {
    activeEntry = nil,
    loaderVisible = true,
    keyPassed = false,
    twwVisible = false,
    autoLoaded = false,
    hubInited = false,
    uiBuilt = false,
}

local loadedScripts = _G._ChinonLoadedScripts or {}
_G._ChinonLoadedScripts = loadedScripts
local loadingInProgress = {}
local CardUI = {}

-- Evita que segundo loadstring duplique UI e listeners
if _G._ChinonLoaderState.hubInited then
    if _G._ChinonHub_Open then pcall(_G._ChinonHub_Open) end
    return
end
_G._ChinonLoaderState.hubInited = true

local SetHubVisible
local AutoLoadCurrentGame

local function FindEntryByName(name)
    for _, e in ipairs(Registry) do if e.name == name then return e end end
    return nil
end

local function FindMatchingEntry()
    for _, e in ipairs(Registry) do if e.placeId == game.PlaceId then return e end end
    return nil
end

local function FetchSource(url)
    local ok, body = pcall(function() return game:HttpGet(url, true) end)
    if not ok then return nil, "HTTP: " .. tostring(body) end
    if type(body) ~= "string" or #body < 50 then return nil, "Resposta invalida" end
    return body, nil
end

local function Compile(body, name)
    if Cap.loadstring then
        local fn, err = loadstring(body, name)
        if fn then return fn, nil end
        return nil, err
    end
    if Cap.load then
        local fn, err = load(body, name)
        if fn then return fn, nil end
        return nil, err
    end
    return nil, "loadstring indisponivel"
end

local function KillEntry(entry, silent)
    if not entry then return false end
    local okKill = false

    -- 1) hook do TWW
    if _G._ChinonKill and type(_G._ChinonKill[entry.placeId]) == "function" then
        local ok, err = pcall(_G._ChinonKill[entry.placeId])
        okKill = ok
        if not ok and not silent then print("[CHINON HUB] Kill erro (" .. entry.name .. "): " .. tostring(err)) end
    end

    -- 2) fallbacks de limpeza
    if _G._ChinonTWW_SetVisible then pcall(_G._ChinonTWW_SetVisible, false) end
    if _G._ChinonTWW_HideUI then pcall(_G._ChinonTWW_HideUI) end

    -- 3) estado
    loadedScripts[entry.name] = nil
    loadingInProgress[entry.name] = nil
    if _G._ChinonLoaderState.activeEntry == entry.name then
        _G._ChinonLoaderState.activeEntry = nil
    end
    _G._ChinonLoaderState.autoLoaded = false

    if not silent then print("[CHINON HUB] Descarregado: " .. entry.name .. (okKill and "" or " (sem hook de kill)")) end
    return true
end

local function RunScriptFor(entry, silent)
    if not entry then return false, "entry invalida" end
    if loadedScripts[entry.name] then
        if not silent then print("[CHINON HUB] ja carregado: " .. entry.name) end
        return false, "ja carregado"
    end
    if loadingInProgress[entry.name] then return false, "carregando" end
    loadingInProgress[entry.name] = true

    local body, err = FetchSource(entry.url)
    if not body and entry.fallbackUrl then body, err = FetchSource(entry.fallbackUrl) end
    if not body then
        loadingInProgress[entry.name] = nil
        print("[CHINON HUB] Download falhou (" .. entry.name .. "): " .. tostring(err))
        return false, err
    end

    local fn, cerr = Compile(body, entry.name .. "_script")
    if not fn then
        loadingInProgress[entry.name] = nil
        print("[CHINON HUB] Compilacao falhou (" .. entry.name .. "): " .. tostring(cerr))
        return false, cerr
    end

    local ok, rerr = pcall(fn)
    loadingInProgress[entry.name] = nil
    if not ok then
        print("[CHINON HUB] Runtime falhou (" .. entry.name .. "): " .. tostring(rerr))
        return false, rerr
    end

    loadedScripts[entry.name] = { fn = fn, body = body, entry = entry }
    _G._ChinonLoaderState.activeEntry = entry.name
    print("[CHINON HUB] Carregado: " .. entry.name)
    return true
end

local function ShowGameUI()
    if _G._ChinonTWW_ShowUI then
        local ok = pcall(_G._ChinonTWW_ShowUI, true)
        if ok then
            if _G._ChinonTWW_SetVisible then pcall(_G._ChinonTWW_SetVisible, true) end
            return true
        end
    end
    return false
end

local function HideGameUI()
    if _G._ChinonTWW_HideUI then pcall(_G._ChinonTWW_HideUI) end
    if _G._ChinonTWW_SetVisible then pcall(_G._ChinonTWW_SetVisible, false) end
end

-- Lê visibilidade de forma segura (TWW expõe função OU instância)
local function GameUIVisible()
    if type(_G._ChinonTWW_UI) == "function" then
        local ok, g = pcall(_G._ChinonTWW_UI)
        if ok and g then
            local ok2, en = pcall(function() return g.Enabled end)
            return ok2 and en == true
        end
    elseif typeof(_G._ChinonTWW_UI) == "Instance" then
        local ok2, en = pcall(function() return _G._ChinonTWW_UI.Enabled end)
        return ok2 and en == true
    end
    return false
end

-- SPY READER (mesma lógica, sem alterações)
local SpyLogs = {}
local internalSpyOn = false
local internalSpyHook = nil

local function StringifyValue(v, depth)
    depth = depth or 0
    if depth > 4 then return "..." end
    local t = type(v)
    if t == "string" then return string.format("%q", v) end
    if t == "number" or t == "boolean" or t == "nil" then return tostring(v) end
    if t == "table" then
        local parts = {}
        for k, val in pairs(v) do table.insert(parts, tostring(k) .. " = " .. StringifyValue(val, depth + 1)) end
        return "{ " .. table.concat(parts, ", ") .. " }"
    end
    if t == "Instance" then
        local ok, full = pcall(function() return v:GetFullName() end)
        return ok and full or "<Instance>"
    end
    return "<" .. t .. ">"
end

local function ExtractRemoteInfo(raw)
    local info = { raw = raw, path = nil, remoteName = nil, direction = "Desconhecida", argsStr = nil, parsedArgs = nil, summary = {} }
    if type(raw) ~= "string" then return info end
    local text = raw

    local svc, sub = text:match('GetService%s*%(%s*["\']([^"\']+)["\']%s*%)%.([%w_%.]+)')
    if not svc then
        svc, sub = text:match('game%.([%w_%.]+)')
        if svc then
            local first, rest = svc:match('^([%w_]+)%.(.+)$')
            if first then svc, sub = first, rest end
        end
    end
    if svc and sub then
        local clean = sub:gsub(":[%w_]+$", ""):gsub("%.FireServer$", ""):gsub("%.InvokeServer$", "")
        info.path = svc .. "." .. clean
        info.remoteName = clean:match("([%w_]+)$") or clean
    end
    if not info.remoteName then
        local rn = text:match('["\']([%w_]+)["\']%s*:?%s*(?:FireServer|InvokeServer|OnClientEvent)') or text:match('Remotes%.([%w_%.]+)')
        if rn then
            info.remoteName = rn:match("([%w_]+)$") or rn
            info.path = "ReplicatedStorage.Remotes." .. rn
        end
    end
    if text:find("FireServer") then info.direction = "FireServer"
    elseif text:find("InvokeServer") then info.direction = "InvokeServer"
    elseif text:find("OnClientEvent") or text:find("firesignal") then info.direction = "OnClientEvent"
    elseif text:find("OnServerEvent") then info.direction = "OnServerEvent" end
    local firstBrace = text:find("{", 1, true)
    if firstBrace then
        local lastBrace = text:match(".*()}") or text:match(".*%)")
        if lastBrace and lastBrace > firstBrace then info.argsStr = text:sub(firstBrace, lastBrace) end
    else
        local callArgs = text:match("%(([^%(%)]+)%)%s*$")
        if callArgs then info.argsStr = callArgs end
    end
    if info.argsStr then
        if Cap.loadstring then
            local fn = loadstring("return " .. info.argsStr)
            if fn then local ok, res = pcall(fn); if ok then info.parsedArgs = type(res) == "table" and res or { res } end end
        end
        if not info.parsedArgs then
            local okj, dec = pcall(HttpSvc.JSONDecode, HttpSvc, info.argsStr)
            if okj and type(dec) == "table" then info.parsedArgs = dec end
        end
    end
    return info
end

local function AddSpyLog(raw, source)
    local info = ExtractRemoteInfo(raw)
    info.source = source or "manual"; info.time = os.time()
    table.insert(SpyLogs, 1, info)
    if #SpyLogs > 50 then table.remove(SpyLogs) end
    return info
end

local function StartInternalSpy()
    if internalSpyHook or not (Cap.hookmetamethod and Cap.getnamecall) then return false end
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        if internalSpyOn and (method == "FireServer" or method == "InvokeServer") then
            local args = {...}
            local name = "?"; pcall(function() name = self:GetFullName() end)
            AddSpyLog(name .. ":" .. method .. "(" .. StringifyValue(args) .. ")", "interno")
        end
        return oldNamecall(self, ...)
    end)
    internalSpyHook = oldNamecall
    return true
end

-- THEME
local Theme = {
    bg = Color3.fromRGB(10, 10, 13), panel = Color3.fromRGB(16, 16, 20), panel2 = Color3.fromRGB(23, 23, 28),
    card = Color3.fromRGB(19, 19, 24), border = Color3.fromRGB(40, 40, 48),
    text = Color3.fromRGB(240, 240, 245), textDim = Color3.fromRGB(160, 160, 174), textMute = Color3.fromRGB(105, 105, 118),
    accent = Color3.fromRGB(230, 45, 55), accentDim = Color3.fromRGB(140, 28, 36),
    green = Color3.fromRGB(45, 180, 100), greenDark = Color3.fromRGB(25, 110, 65),
    blue = Color3.fromRGB(50, 115, 185), grayBtn = Color3.fromRGB(38, 38, 46),
}

local playerGui = LP:WaitForChild("PlayerGui", 30)
if not playerGui then warn("[CHINON HUB] PlayerGui nao encontrada"); return end

-- Destroi GUI antiga se existir (evita duplicata em reload)
local oldGui = playerGui:FindFirstChild("ChinonHubMain")
if oldGui then oldGui:Destroy() end

local Gui = Instance.new("ScreenGui")
Gui.Name = "ChinonHubMain"
Gui.ResetOnSpawn = false
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.DisplayOrder = 70
Gui.Parent = playerGui

local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 760, 0, 500)
Main.Position = UDim2.new(0.5, -380, 0.5, -250)
Main.BackgroundColor3 = Theme.bg
Main.BorderSizePixel = 0
Main.Active = true
Main.ClipsDescendants = true
Main.Parent = Gui
Instance.new("UICorner", Main).CornerRadius = UDim.new(0, 12)
local strokeMain = Instance.new("UIStroke"); strokeMain.Color = Theme.border; strokeMain.Thickness = 1; strokeMain.Parent = Main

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

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 56); TopBar.BackgroundColor3 = Theme.panel; TopBar.BorderSizePixel = 0; TopBar.Active = true; TopBar.Parent = Main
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
local strokeLogo = Instance.new("UIStroke"); strokeLogo.Color = Theme.accent; strokeLogo.Thickness = 1.5; strokeLogo.Parent = Logo
local LogoTxt = Instance.new("TextLabel")
LogoTxt.Size = UDim2.new(1, 0, 1, 0); LogoTxt.BackgroundTransparency = 1
LogoTxt.Text = "C"; LogoTxt.TextColor3 = Theme.accent; LogoTxt.Font = Enum.Font.GothamBlack; LogoTxt.TextSize = 20; LogoTxt.Parent = Logo

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(0, 300, 0, 24); Title.Position = UDim2.new(0.5, -150, 0, 9)
Title.BackgroundTransparency = 1; Title.Text = "CHINON HUB"
Title.TextColor3 = Theme.text; Title.Font = Enum.Font.GothamBlack; Title.TextSize = 19; Title.Parent = TopBar

local SubTitle = Instance.new("TextLabel")
SubTitle.Size = UDim2.new(0, 340, 0, 14); SubTitle.Position = UDim2.new(0.5, -170, 0, 33)
SubTitle.BackgroundTransparency = 1; SubTitle.Text = "LOADER · SPY · " .. string.upper(EXEC_NAME)
SubTitle.TextColor3 = Theme.accent; SubTitle.Font = Enum.Font.GothamBold; SubTitle.TextSize = 9; SubTitle.Parent = TopBar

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
    { key = "JOGOS", label = "Jogos / Scripts" },
    { key = "SPY",   label = "Spy Reader" },
    { key = "CONFIG", label = "Config" },
}
local TabButtons, Pages = {}, {}

local function SelectTab(key)
    for k, page in pairs(Pages) do page.Visible = (k == key) end
    for k, btn in pairs(TabButtons) do
        local act = (k == key)
        btn.BackgroundColor3 = act and Color3.fromRGB(42, 16, 20) or Color3.fromRGB(20, 20, 24)
        btn.TextColor3 = act and Color3.fromRGB(235, 55, 65) or Color3.fromRGB(210, 210, 220)
        local bar = btn:FindFirstChild("ActiveBar")
        if bar then bar.Visible = act end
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
    bar.BackgroundColor3 = Theme.accent; bar.BorderSizePixel = 0; bar.Visible = false; bar.Parent = btn
    btn.MouseButton1Click:Connect(function() SelectTab(tab.key) end)
    TabButtons[tab.key] = btn

    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, -170, 1, -68); page.Position = UDim2.new(0, 160, 0, 60)
    page.BackgroundTransparency = 1; page.BorderSizePixel = 0; page.Visible = false
    page.ScrollBarThickness = 3; page.ScrollBarImageColor3 = Theme.accent
    page.CanvasSize = UDim2.new(0, 0, 0, 0); page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Parent = Main
    Pages[tab.key] = page
end

local function MakeCard(parent, title, x, y, w, h)
    local c = Instance.new("Frame")
    c.Size = UDim2.new(0, w, 0, h); c.Position = UDim2.new(0, x, 0, y)
    c.BackgroundColor3 = Theme.card; c.BorderSizePixel = 0; c.Parent = parent
    Instance.new("UICorner", c).CornerRadius = UDim.new(0, 10)
    local s = Instance.new("UIStroke"); s.Color = Theme.border; s.Thickness = 1; s.Parent = c
    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 6, 0, 6); dot.Position = UDim2.new(0, 12, 0, 13)
    dot.BackgroundColor3 = Theme.accent; dot.BorderSizePixel = 0; dot.Parent = c
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(1, -26, 0, 16); t.Position = UDim2.new(0, 24, 0, 8)
    t.BackgroundTransparency = 1; t.Text = string.upper(title)
    t.TextColor3 = Theme.textDim; t.Font = Enum.Font.GothamBold; t.TextSize = 10
    t.TextXAlignment = Enum.TextXAlignment.Left; t.Parent = c
    return c
end

-- JOGOS PAGE
local jogosPage = Pages["JOGOS"]
local gameTitle = Instance.new("TextLabel")
gameTitle.Size = UDim2.new(1, -24, 0, 28); gameTitle.Position = UDim2.new(0, 12, 0, 4)
gameTitle.BackgroundTransparency = 1; gameTitle.Text = "JOGOS / SCRIPTS"
gameTitle.TextColor3 = Color3.fromRGB(245, 85, 95); gameTitle.Font = Enum.Font.GothamBlack; gameTitle.TextSize = 20
gameTitle.TextXAlignment = Enum.TextXAlignment.Left; gameTitle.Parent = jogosPage

local gameInfoLbl = Instance.new("TextLabel")
gameInfoLbl.Size = UDim2.new(1, -24, 0, 18); gameInfoLbl.Position = UDim2.new(0, 12, 0, 36)
gameInfoLbl.BackgroundTransparency = 1
gameInfoLbl.Text = "Jogo atual: " .. GameInfo.name .. " (" .. tostring(GameInfo.placeId) .. ") · " .. GameInfo.creator
gameInfoLbl.TextColor3 = Theme.textDim; gameInfoLbl.Font = Enum.Font.Gotham; gameInfoLbl.TextSize = 11
gameInfoLbl.TextXAlignment = Enum.TextXAlignment.Left; gameInfoLbl.Parent = jogosPage

local cardY = 64
for i, entry in ipairs(Registry) do
    local card = MakeCard(jogosPage, entry.name, 0, cardY, 560, 130)
    local tagLbl = Instance.new("TextLabel")
    tagLbl.Size = UDim2.new(1, -160, 0, 14); tagLbl.Position = UDim2.new(0, 12, 0, 30)
    tagLbl.BackgroundTransparency = 1; tagLbl.Text = entry.tag
    tagLbl.TextColor3 = Theme.textMute; tagLbl.Font = Enum.Font.Gotham; tagLbl.TextSize = 10
    tagLbl.TextXAlignment = Enum.TextXAlignment.Left; tagLbl.Parent = card

    local statusLbl = Instance.new("TextLabel")
    statusLbl.Size = UDim2.new(0, 130, 0, 16); statusLbl.Position = UDim2.new(1, -142, 0, 8)
    statusLbl.BackgroundTransparency = 1; statusLbl.Text = "○ OFF"
    statusLbl.TextColor3 = Theme.textMute; statusLbl.Font = Enum.Font.GothamBold; statusLbl.TextSize = 10
    statusLbl.TextXAlignment = Enum.TextXAlignment.Right; statusLbl.Parent = card

    local loadBtn = Instance.new("TextButton")
    loadBtn.Size = UDim2.new(0, 120, 0, 28); loadBtn.Position = UDim2.new(0, 12, 0, 56)
    loadBtn.BackgroundColor3 = Theme.green; loadBtn.Text = "Carregar"
    loadBtn.TextColor3 = Color3.fromRGB(255, 255, 255); loadBtn.Font = Enum.Font.GothamBold; loadBtn.TextSize = 12
    loadBtn.AutoButtonColor = false; loadBtn.Parent = card
    Instance.new("UICorner", loadBtn).CornerRadius = UDim.new(0, 6)

    local openBtn = Instance.new("TextButton")
    openBtn.Size = UDim2.new(0, 110, 0, 28); openBtn.Position = UDim2.new(0, 142, 0, 56)
    openBtn.BackgroundColor3 = Theme.blue; openBtn.Text = "Abrir config"
    openBtn.TextColor3 = Color3.fromRGB(255, 255, 255); openBtn.Font = Enum.Font.GothamBold; openBtn.TextSize = 11
    openBtn.AutoButtonColor = false; openBtn.Parent = card
    Instance.new("UICorner", openBtn).CornerRadius = UDim.new(0, 6)

    local unloadBtn = Instance.new("TextButton")
    unloadBtn.Size = UDim2.new(0, 110, 0, 28); unloadBtn.Position = UDim2.new(0, 262, 0, 56)
    unloadBtn.BackgroundColor3 = Theme.grayBtn; unloadBtn.Text = "Descarregar"
    unloadBtn.TextColor3 = Theme.text; unloadBtn.Font = Enum.Font.GothamBold; unloadBtn.TextSize = 11
    unloadBtn.AutoButtonColor = false; unloadBtn.Parent = card
    Instance.new("UICorner", unloadBtn).CornerRadius = UDim.new(0, 6)

    local function refresh()
        local loaded = loadedScripts[entry.name] ~= nil
        if loaded then
            statusLbl.Text = "● ON"; statusLbl.TextColor3 = Theme.green
            loadBtn.BackgroundColor3 = Theme.greenDark; loadBtn.Text = "Recarregar"
            openBtn.BackgroundColor3 = Theme.blue
        else
            statusLbl.Text = "○ OFF"; statusLbl.TextColor3 = Theme.textMute
            loadBtn.BackgroundColor3 = Theme.green; loadBtn.Text = "Carregar"
            openBtn.BackgroundColor3 = Theme.grayBtn
        end
    end
    CardUI[entry.name] = { refresh = refresh }

    loadBtn.MouseButton1Click:Connect(function()
        if loadingInProgress[entry.name] then return end
        if loadedScripts[entry.name] then KillEntry(entry, true) end
        local ok = RunScriptFor(entry, false)
        refresh()
        if ok then
            if ShowGameUI() then SetHubVisible(false) end
        end
    end)

    openBtn.MouseButton1Click:Connect(function()
        if not loadedScripts[entry.name] then
            print("[CHINON HUB] Open ignorado: script nao carregado (" .. entry.name .. ")")
            return
        end
        if ShowGameUI() then SetHubVisible(false) else SetHubVisible(true) end
    end)

    unloadBtn.MouseButton1Click:Connect(function()
        KillEntry(entry, false)
        refresh()
    end)

    refresh()
    cardY = cardY + 140
end
jogosPage.CanvasSize = UDim2.new(0, 0, 0, cardY + 20)

-- SPY PAGE
local spyPage = Pages["SPY"]
local spyTitle = Instance.new("TextLabel")
spyTitle.Size = UDim2.new(1, -24, 0, 28); spyTitle.Position = UDim2.new(0, 12, 0, 4)
spyTitle.BackgroundTransparency = 1; spyTitle.Text = "SPY READER"
spyTitle.TextColor3 = Color3.fromRGB(245, 85, 95); spyTitle.Font = Enum.Font.GothamBlack; spyTitle.TextSize = 20
spyTitle.TextXAlignment = Enum.TextXAlignment.Left; spyTitle.Parent = spyPage

local spyToggle = Instance.new("TextButton")
spyToggle.Size = UDim2.new(0, 160, 0, 30); spyToggle.Position = UDim2.new(0, 12, 0, 40)
spyToggle.BackgroundColor3 = Theme.grayBtn; spyToggle.Text = "Spy interno: OFF"
spyToggle.TextColor3 = Theme.text; spyToggle.Font = Enum.Font.GothamBold; spyToggle.TextSize = 12
spyToggle.AutoButtonColor = false; spyToggle.Parent = spyPage
Instance.new("UICorner", spyToggle).CornerRadius = UDim.new(0, 6)

local spyClear = Instance.new("TextButton")
spyClear.Size = UDim2.new(0, 120, 0, 30); spyClear.Position = UDim2.new(0, 182, 0, 40)
spyClear.BackgroundColor3 = Theme.grayBtn; spyClear.Text = "Limpar"
spyClear.TextColor3 = Theme.text; spyClear.Font = Enum.Font.GothamBold; spyClear.TextSize = 12
spyClear.AutoButtonColor = false; spyClear.Parent = spyPage
Instance.new("UICorner", spyClear).CornerRadius = UDim.new(0, 6)

local spyInput = Instance.new("TextBox")
spyInput.Size = UDim2.new(1, -24, 0, 30); spyInput.Position = UDim2.new(0, 12, 0, 80)
spyInput.BackgroundColor3 = Theme.card; spyInput.Text = ""
spyInput.PlaceholderText = "Cole FireServer/InvokeServer aqui e pressione Enter"
spyInput.TextColor3 = Theme.text; spyInput.PlaceholderColor3 = Theme.textMute
spyInput.Font = Enum.Font.Code; spyInput.TextSize = 12; spyInput.ClearTextOnFocus = true
spyInput.Parent = spyPage
Instance.new("UICorner", spyInput).CornerRadius = UDim.new(0, 6)

local spyList = Instance.new("ScrollingFrame")
spyList.Size = UDim2.new(1, -24, 1, -130); spyList.Position = UDim2.new(0, 12, 0, 120)
spyList.BackgroundColor3 = Theme.card; spyList.BorderSizePixel = 0
spyList.ScrollBarThickness = 3; spyList.ScrollBarImageColor3 = Theme.accent
spyList.CanvasSize = UDim2.new(0, 0, 0, 0); spyList.AutomaticCanvasSize = Enum.AutomaticSize.Y
spyList.Parent = spyPage
Instance.new("UICorner", spyList).CornerRadius = UDim.new(0, 8)

local function renderSpy()
    for _, c in ipairs(spyList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
    local y = 8
    for _, log in ipairs(SpyLogs) do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -16, 0, 54); row.Position = UDim2.new(0, 8, 0, y)
        row.BackgroundColor3 = Theme.panel2; row.BorderSizePixel = 0; row.Parent = spyList
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
        local head = Instance.new("TextLabel")
        head.Size = UDim2.new(1, -12, 0, 16); head.Position = UDim2.new(0, 6, 0, 4)
        head.BackgroundTransparency = 1
        head.Text = string.format("[%s] %s · %s", log.source or "?", log.direction or "?", log.remoteName or "?")
        head.TextColor3 = Theme.accent; head.Font = Enum.Font.GothamBold; head.TextSize = 11
        head.TextXAlignment = Enum.TextXAlignment.Left; head.Parent = row
        local body = Instance.new("TextLabel")
        body.Size = UDim2.new(1, -12, 0, 30); body.Position = UDim2.new(0, 6, 0, 20)
        body.BackgroundTransparency = 1
        body.Text = (log.argsStr or log.raw or ""):sub(1, 180)
        body.TextColor3 = Theme.textDim; body.Font = Enum.Font.Code; body.TextSize = 10
        body.TextXAlignment = Enum.TextXAlignment.Left; body.TextYAlignment = Enum.TextYAlignment.Top
        body.TextWrapped = true; body.Parent = row
        y = y + 60
    end
    spyList.CanvasSize = UDim2.new(0, 0, 0, y + 10)
end

spyToggle.MouseButton1Click:Connect(function()
    internalSpyOn = not internalSpyOn
    if internalSpyOn then StartInternalSpy() end
    spyToggle.Text = "Spy interno: " .. (internalSpyOn and "ON" or "OFF")
    spyToggle.BackgroundColor3 = internalSpyOn and Theme.green or Theme.grayBtn
end)

spyClear.MouseButton1Click:Connect(function()
    SpyLogs = {}; renderSpy()
end)

spyInput.FocusLost:Connect(function(enter)
    if enter and spyInput.Text ~= "" then
        AddSpyLog(spyInput.Text, "manual")
        spyInput.Text = ""
        renderSpy()
    end
end)

-- CONFIG PAGE
local cfgPage = Pages["CONFIG"]
local cfgTitle = Instance.new("TextLabel")
cfgTitle.Size = UDim2.new(1, -24, 0, 28); cfgTitle.Position = UDim2.new(0, 12, 0, 4)
cfgTitle.BackgroundTransparency = 1; cfgTitle.Text = "CONFIG"
cfgTitle.TextColor3 = Color3.fromRGB(245, 85, 95); cfgTitle.Font = Enum.Font.GothamBlack; cfgTitle.TextSize = 20
cfgTitle.TextXAlignment = Enum.TextXAlignment.Left; cfgTitle.Parent = cfgPage

local cfgCard = MakeCard(cfgPage, "Informacoes", 0, 44, 560, 120)
local cfgInfo = Instance.new("TextLabel")
cfgInfo.Size = UDim2.new(1, -24, 0, 90); cfgInfo.Position = UDim2.new(0, 12, 0, 24)
cfgInfo.BackgroundTransparency = 1
cfgInfo.Text = string.format(
    "Executor: %s\nPlaceId: %d\nJogo: %s\nCriador: %s\nCapabilities: loadstring=%s hook=%s writefile=%s",
    EXEC_NAME, GameInfo.placeId, GameInfo.name, GameInfo.creator,
    tostring(Cap.loadstring), tostring(Cap.hookmetamethod), tostring(Cap.writefile)
)
cfgInfo.TextColor3 = Theme.textDim; cfgInfo.Font = Enum.Font.Code; cfgInfo.TextSize = 11
cfgInfo.TextXAlignment = Enum.TextXAlignment.Left; cfgInfo.TextYAlignment = Enum.TextYAlignment.Top
cfgInfo.TextWrapped = true; cfgInfo.Parent = cfgCard

local cfgKillAll = Instance.new("TextButton")
cfgKillAll.Size = UDim2.new(0, 200, 0, 32); cfgKillAll.Position = UDim2.new(0, 12, 0, 190)
cfgKillAll.BackgroundColor3 = Color3.fromRGB(190, 40, 45); cfgKillAll.Text = "Kill Script (todos)"
cfgKillAll.TextColor3 = Color3.fromRGB(255, 255, 255); cfgKillAll.Font = Enum.Font.GothamBold; cfgKillAll.TextSize = 12
cfgKillAll.AutoButtonColor = false; cfgKillAll.Parent = cfgPage
Instance.new("UICorner", cfgKillAll).CornerRadius = UDim.new(0, 6)
cfgKillAll.MouseButton1Click:Connect(function()
    for _, entry in ipairs(Registry) do
        if loadedScripts[entry.name] then KillEntry(entry, false) end
        if CardUI[entry.name] then CardUI[entry.name].refresh() end
    end
end)

-- SHOW/HIDE (sem trocar aba ao esconder; só troca ao abrir)
SetHubVisible = function(v)
    _G._ChinonLoaderState.loaderVisible = v and true or false
    Gui.Enabled = v and true or false
    if v then
        HideGameUI()
        -- não mexe em SelectTab aqui — preserva aba atual
    end
end

-- AUTO-LOAD POR PLACEID (só uma vez)
AutoLoadCurrentGame = function(silent)
    if _G._ChinonLoaderState.autoLoaded then return false, "already_auto" end
    local entry = FindMatchingEntry()
    if not entry then return false, "no_match" end
    _G._ChinonLoaderState.autoLoaded = true
    if not loadedScripts[entry.name] then
        local ok = RunScriptFor(entry, silent)
        if not ok then return false, "load_failed" end
    end
    if ShowGameUI() then
        SetHubVisible(false)
        return true
    end
    return false, "ui_missing"
end

SelectTab("JOGOS")

-- F1 / CTRL toggle — lógica linear, sem piscar
UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if input.KeyCode ~= Enum.KeyCode.F1 and input.KeyCode ~= Enum.KeyCode.RightControl then return end

    local gameUIOn = GameUIVisible()
    local loaderOn = _G._ChinonLoaderState.loaderVisible

    if gameUIOn then
        -- TWW aberto -> esconde TWW
        HideGameUI()
    elseif loaderOn then
        -- Loader aberto -> tenta mostrar TWW se carregado; senão fecha loader
        local entry = FindMatchingEntry()
        if entry and loadedScripts[entry.name] and ShowGameUI() then
            SetHubVisible(false)
        else
            SetHubVisible(false)
        end
    else
        -- Nada aberto -> mostra TWW se carregado; senão loader
        local entry = FindMatchingEntry()
        if entry and loadedScripts[entry.name] and ShowGameUI() then
            SetHubVisible(false)
        else
            SetHubVisible(true)
        end
    end
end)

CloseBtn.MouseButton1Click:Connect(function()
    SetHubVisible(false)
end)

_G._ChinonHub_Toggle = function()
    local gameUIOn = GameUIVisible()
    local loaderOn = _G._ChinonLoaderState.loaderVisible
    if gameUIOn then HideGameUI()
    elseif loaderOn then
        local entry = FindMatchingEntry()
        if entry and loadedScripts[entry.name] and ShowGameUI() then SetHubVisible(false) else SetHubVisible(false) end
    else
        local entry = FindMatchingEntry()
        if entry and loadedScripts[entry.name] and ShowGameUI() then SetHubVisible(false) else SetHubVisible(true) end
    end
end

_G._ChinonHub_Open = function() SetHubVisible(true) end
_G._ChinonHub_Close = function() SetHubVisible(false) end
_G._ChinonHub_OpenGame = function()
    local entry = FindMatchingEntry()
    if entry and loadedScripts[entry.name] and ShowGameUI() then SetHubVisible(false); return true end
    return false
end
_G._ChinonHub_KillAll = function()
    for _, entry in ipairs(Registry) do
        if loadedScripts[entry.name] then KillEntry(entry, false) end
        if CardUI[entry.name] then CardUI[entry.name].refresh() end
    end
end

-- INIT
SetHubVisible(true)

-- Auto-load uma única vez
task.spawn(function()
    task.wait(0.3)
    AutoLoadCurrentGame(false)
end)

print("[CHINON HUB] v13.2 carregado. Loop de reload eliminado.")
