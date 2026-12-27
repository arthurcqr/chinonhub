-- language: Lua, file: main_hub.lua, target: Roblox executores
-- CHINON HUB v10.4 — Loader + Spy Reader + Kill + Open + status carregado + regra de ouro.
-- ===== REGRA DE OURO =====
-- 1) Loader visível => TWW pausado/limpo (active=false, sem ESP/aimbot na tela).
-- 2) Carregar/Open esconde o loader e ativa o TWW (se houver script carregado).
-- 3) Voltar ao loader: F1 / CTRL / Descarregar / Config -> HUB (Kill Script).
-- 4) Botão Open só funciona se o script estiver carregado.
-- ========================================

local Players    = game:GetService("Players")
local UIS        = game:GetService("UserInputService")
local HttpSvc    = game:GetService("HttpService")
local MktSvc     = game:GetService("MarketplaceService")
local LP         = Players.LocalPlayer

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
        if type(info.Creator) == "table" and type(info.Creator.Name) == "string" then
            GameInfo.creator = info.Creator.Name
        end
    end
end)

local CACHE_TAG = tostring(os.time())

local Registry = {
    {
        placeId = 2317712696,
        name    = "The Wild West",
        tag     = "ESP · AIMBOT · NPC IA · ITENS · RADAR · BONES · TRACERS · NORAGDOLL · WEAPONRY · DIAG",
        url     = "https://raw.githubusercontent.com/arthurcqr/chinonhub/refs/heads/main/scripts/the_wild_west.lua?v=" .. CACHE_TAG,
        fallbackUrl = "https://cdn.jsdelivr.net/gh/arthurcqr/chinonhub@main/scripts/the_wild_west.lua?v=" .. CACHE_TAG,
    },
    {
        placeId = 2317712696,
        name    = "The Wild West (TEST v7)",
        tag     = "VERSAO ANTERIOR DE TESTE",
        url     = "https://raw.githubusercontent.com/arthurcqr/chinonhub/refs/heads/main/scripts/the_wild_west_test.lua?v=" .. CACHE_TAG,
        fallbackUrl = "https://cdn.jsdelivr.net/gh/arthurcqr/chinonhub@main/scripts/the_wild_west_test.lua?v=" .. CACHE_TAG,
    },
}

_G._ChinonLoaderState = _G._ChinonLoaderState or {
    activeEntry = nil,
    loaderVisible = true,
    keyPassed = false,
}

local loadedScripts = {}
local loadingInProgress = {}
local CardUI = {}

local refreshSpyUI
local SetHubVisible

local function FindEntryByName(name)
    for _, e in ipairs(Registry) do
        if e.name == name then return e end
    end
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
    if _G._ChinonKill and type(_G._ChinonKill[entry.placeId]) == "function" then
        local ok, err = pcall(_G._ChinonKill[entry.placeId])
        okKill = ok
        if not ok and not silent then print("[CHINON HUB] Kill erro (" .. entry.name .. "): " .. tostring(err)) end
    end
    if _G._ChinonTWW_SetVisible then pcall(_G._ChinonTWW_SetVisible, false) end
    loadedScripts[entry.name] = nil
    loadingInProgress[entry.name] = nil
    if _G._ChinonLoaderState.activeEntry == entry.name then
        _G._ChinonLoaderState.activeEntry = nil
    end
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

-- SPY READER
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
        if rn then info.remoteName = rn:match("([%w_]+)$") or rn; info.path = "ReplicatedStorage.Remotes." .. rn end
    end
    if text:find("FireServer") then info.direction = "FireServer"
    elseif text:find("InvokeServer") then info.direction = "InvokeServer"
    elseif text:find("OnClientEvent") or text:find("firesignal") then info.direction = "OnClientEvent"
    elseif text:find("OnServerEvent") then info.direction = "OnServerEvent" end
    local firstBrace = text:find("{", 1, true)
    if firstBrace then
        local lastBrace = text:match(".*()}")
        if lastBrace and lastBrace > firstBrace then info.argsStr = text:sub(firstBrace, lastBrace) end
    else
        local callArgs = text:match("%(([^%(%)]+)%)%s*$")
        if callArgs then info.argsStr = callArgs end
    end
    if info.argsStr then
        if Cap.loadstring then
            local fn = loadstring("return " .. info.argsStr)
            if fn then
                local ok, res = pcall(fn)
                if ok then info.parsedArgs = type(res) == "table" and res or { res } end
            end
        end
        if not info.parsedArgs then
            local okj, dec = pcall(HttpSvc.JSONDecode, HttpSvc, info.argsStr)
            if okj and type(dec) == "table" then info.parsedArgs = dec end
        end
    end
    local function walk(tbl, prefix)
        if type(tbl) ~= "table" then return end
        for k, v in pairs(tbl) do
            local fullKey = prefix and (prefix .. "." .. tostring(k)) or tostring(k)
            if type(v) == "table" then walk(v, fullKey)
            else
                local lk = string.lower(tostring(k))
                if lk:find("amount") or lk:find("damage") or lk:find("dmg") or lk:find("target")
                    or lk:find("source") or lk:find("skill") or lk:find("element") or lk:find("uid")
                    or lk:find("hp") or lk:find("bits") or lk:find("stat") then
                    table.insert(info.summary, fullKey .. " = " .. tostring(v))
                end
            end
        end
    end
    if type(info.parsedArgs) == "table" then walk(info.parsedArgs, nil) end
    return info
end

local function AddSpyLog(raw, source)
    local info = ExtractRemoteInfo(raw)
    info.source = source or "manual"
    info.time = os.time()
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
            local name = "?"
            pcall(function() name = self:GetFullName() end)
            AddSpyLog(name .. ":" .. method .. "(" .. StringifyValue(args) .. ")", "interno")
        end
        return oldNamecall(self, ...)
    end)
    internalSpyHook = oldNamecall
    return true
end

-- THEME
local Theme = {
    bg        = Color3.fromRGB(10, 10, 13),
    panel     = Color3.fromRGB(16, 16, 20),
    panel2    = Color3.fromRGB(23, 23, 28),
    card      = Color3.fromRGB(19, 19, 24),
    border    = Color3.fromRGB(40, 40, 48),
    text      = Color3.fromRGB(240, 240, 245),
    textDim   = Color3.fromRGB(160, 160, 174),
    textMute  = Color3.fromRGB(105, 105, 118),
    accent    = Color3.fromRGB(230, 45, 55),
    accentDim = Color3.fromRGB(140, 28, 36),
    green     = Color3.fromRGB(45, 180, 100),
    greenDark = Color3.fromRGB(25, 110, 65),
    blue      = Color3.fromRGB(50, 115, 185),
    grayBtn   = Color3.fromRGB(38, 38, 46),
}

local playerGui = LP:WaitForChild("PlayerGui")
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
TopBar.Size = UDim2.new(1, 0, 0, 56)
TopBar.BackgroundColor3 = Theme.panel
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

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 28, 0, 28); MinBtn.Position = UDim2.new(1, -72, 0, 14)
MinBtn.BackgroundColor3 = Theme.panel2; MinBtn.Text = "—"
MinBtn.TextColor3 = Theme.text; MinBtn.Font = Enum.Font.GothamBold; MinBtn.TextSize = 13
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
    { key = "JOGOS", label = "Jogo segundos" },
    { key = "SPY",   label = "Spy Reader" },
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
    local card = MakeCard(jogosPage, entry.name, 0, cardY, 560, 110)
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
    loadBtn.TextColor3 = Color3.fromRGB(255, 255, 255); loadBtn.Font = Enum.Font.GothamBold; loadBtn.TextSize = 11
    loadBtn.AutoButtonColor = false; loadBtn.Parent = card
    Instance.new("UICorner", loadBtn).CornerRadius = UDim.new(0, 6)

    local unloadBtn = Instance.new("TextButton")
    unloadBtn.Size = UDim2.new(0, 120, 0, 28); unloadBtn.Position = UDim2.new(0, 140, 0, 56)
    unloadBtn.BackgroundColor3 = Theme.accentDim; unloadBtn.Text = "Descarregar"
    unloadBtn.TextColor3 = Color3.fromRGB(255, 255, 255); unloadBtn.Font = Enum.Font.GothamBold; unloadBtn.TextSize = 11
    unloadBtn.AutoButtonColor = false; unloadBtn.Parent = card
    Instance.new("UICorner", unloadBtn).CornerRadius = UDim.new(0, 6)

    local openBtn = Instance.new("TextButton")
    openBtn.Size = UDim2.new(0, 100, 0, 28); openBtn.Position = UDim2.new(0, 268, 0, 56)
    openBtn.BackgroundColor3 = Theme.grayBtn; openBtn.Text = "Open"
    openBtn.TextColor3 = Theme.textMute; openBtn.Font = Enum.Font.GothamBold; openBtn.TextSize = 11
    openBtn.AutoButtonColor = false; openBtn.Parent = card
    Instance.new("UICorner", openBtn).CornerRadius = UDim.new(0, 6)

    CardUI[entry.name] = { loadBtn = loadBtn, unloadBtn = unloadBtn, openBtn = openBtn, statusLbl = statusLbl }

    loadBtn.MouseButton1Click:Connect(function()
        if loadedScripts[entry.name] then
            if _G._ChinonLoaderState.activeEntry == nil then _G._ChinonLoaderState.activeEntry = entry.name end
            SetHubVisible(false, true)
            if _G._ChinonTWW_SetVisible then pcall(_G._ChinonTWW_SetVisible, true) end
            if entry.placeId == game.PlaceId and _G._ChinonTWW_OpenMenu then pcall(_G._ChinonTWW_OpenMenu) end
            return
        end
        local ok, err = RunScriptFor(entry, false)
        if ok then
            _G._ChinonLoaderState.activeEntry = entry.name
            SetHubVisible(false, true)
            if _G._ChinonTWW_SetVisible then pcall(_G._ChinonTWW_SetVisible, true) end
            if entry.placeId == game.PlaceId and _G._ChinonTWW_OpenMenu then pcall(_G._ChinonTWW_OpenMenu) end
        else
            print("[CHINON HUB] Falha ao carregar " .. entry.name .. ": " .. tostring(err))
        end
    end)

    unloadBtn.MouseButton1Click:Connect(function()
        KillEntry(entry, false)
        if _G._ChinonLoaderState.activeEntry == nil then SetHubVisible(true, false) end
    end)

    openBtn.MouseButton1Click:Connect(function()
        if not loadedScripts[entry.name] then print("[CHINON HUB] Open: script nao carregado (" .. entry.name .. ")"); return end
        _G._ChinonLoaderState.activeEntry = entry.name
        SetHubVisible(false, true)
        if _G._ChinonTWW_SetVisible then pcall(_G._ChinonTWW_SetVisible, true) end
        if entry.placeId == game.PlaceId and _G._ChinonTWW_OpenMenu then pcall(_G._ChinonTWW_OpenMenu) end
    end)

    cardY = cardY + 122
end

local function updateAllCards()
    for name, ui in pairs(CardUI) do
        local isLoaded = loadedScripts[name] ~= nil
        if isLoaded then
            ui.loadBtn.Text = "Carregado"
            ui.loadBtn.BackgroundColor3 = Theme.greenDark
            ui.openBtn.BackgroundColor3 = Theme.blue
            ui.openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            ui.statusLbl.Text = "● CARREGADO"
            ui.statusLbl.TextColor3 = Theme.green
        else
            ui.loadBtn.Text = "Carregar"
            ui.loadBtn.BackgroundColor3 = Theme.green
            ui.openBtn.BackgroundColor3 = Theme.grayBtn
            ui.openBtn.TextColor3 = Theme.textMute
            ui.statusLbl.Text = "○ OFF"
            ui.statusLbl.TextColor3 = Theme.textMute
        end
    end
end
updateAllCards()

-- SPY PAGE
local spyPage = Pages["SPY"]
local spyTitle = Instance.new("TextLabel")
spyTitle.Size = UDim2.new(1, -24, 0, 28); spyTitle.Position = UDim2.new(0, 12, 0, 4)
spyTitle.BackgroundTransparency = 1; spyTitle.Text = "SPY READER"
spyTitle.TextColor3 = Color3.fromRGB(245, 85, 95); spyTitle.Font = Enum.Font.GothamBlack; spyTitle.TextSize = 20
spyTitle.TextXAlignment = Enum.TextXAlignment.Left; spyTitle.Parent = spyPage

local spyToggle = Instance.new("TextButton")
spyToggle.Size = UDim2.new(0, 160, 0, 30); spyToggle.Position = UDim2.new(0, 12, 0, 40)
spyToggle.BackgroundColor3 = Theme.panel2; spyToggle.Text = "Spy interno: OFF"
spyToggle.TextColor3 = Theme.text; spyToggle.Font = Enum.Font.GothamBold; spyToggle.TextSize = 11
spyToggle.AutoButtonColor = false; spyToggle.Parent = spyPage
Instance.new("UICorner", spyToggle).CornerRadius = UDim.new(0, 6)
spyToggle.MouseButton1Click:Connect(function()
    if not internalSpyHook then StartInternalSpy() end
    internalSpyOn = not internalSpyOn
    spyToggle.Text = "Spy interno: " .. (internalSpyOn and "ON" or "OFF")
end)

local spyExport = Instance.new("TextButton")
spyExport.Size = UDim2.new(0, 120, 0, 30); spyExport.Position = UDim2.new(0, 180, 0, 40)
spyExport.BackgroundColor3 = Theme.blue; spyExport.Text = "Exportar"
spyExport.TextColor3 = Color3.fromRGB(255, 255, 255); spyExport.Font = Enum.Font.GothamBold; spyExport.TextSize = 11
spyExport.AutoButtonColor = false; spyExport.Parent = spyPage
Instance.new("UICorner", spyExport).CornerRadius = UDim.new(0, 6)

local spyClear = Instance.new("TextButton")
spyClear.Size = UDim2.new(0, 100, 0, 30); spyClear.Position = UDim2.new(0, 310, 0, 40)
spyClear.BackgroundColor3 = Color3.fromRGB(190, 45, 50); spyClear.Text = "Limpar"
spyClear.TextColor3 = Color3.fromRGB(255, 255, 255); spyClear.Font = Enum.Font.GothamBold; spyClear.TextSize = 11
spyClear.AutoButtonColor = false; spyClear.Parent = spyPage
Instance.new("UICorner", spyClear).CornerRadius = UDim.new(0, 6)

local function ExportSpyLogs()
    local out = {}
    table.insert(out, "=== CHINON SPY EXPORT ===")
    table.insert(out, "PlaceId: " .. tostring(game.PlaceId))
    table.insert(out, "Jogo: " .. GameInfo.name)
    table.insert(out, "Data: " .. os.date("%Y-%m-%d %H:%M:%S"))
    table.insert(out, "Total: " .. tostring(#SpyLogs))
    table.insert(out, "")
    for i, info in ipairs(SpyLogs) do
        table.insert(out, string.format("[%d] %s | %s | %s", i, tostring(info.remoteName or "?"), tostring(info.direction), tostring(info.path or "?")))
        if info.argsStr then table.insert(out, "    args: " .. tostring(info.argsStr)) end
        if info.summary and #info.summary > 0 then table.insert(out, "    summary: " .. table.concat(info.summary, " ; ")) end
    end
    return table.concat(out, "\n")
end

spyExport.MouseButton1Click:Connect(function()
    local txt = ExportSpyLogs()
    if type(setclipboard) == "function" then pcall(setclipboard, txt) end
    if type(writefile) == "function" then pcall(writefile, "ChinonSpy_" .. tostring(game.PlaceId) .. ".txt", txt) end
    print("[CHINON HUB] Spy exportado (" .. tostring(#SpyLogs) .. " logs).")
end)

spyClear.MouseButton1Click:Connect(function()
    SpyLogs = {}
    if refreshSpyUI then refreshSpyUI() end
end)

local spyList = Instance.new("ScrollingFrame")
spyList.Size = UDim2.new(1, -24, 0, 360); spyList.Position = UDim2.new(0, 12, 0, 80)
spyList.BackgroundTransparency = 1; spyList.BorderSizePixel = 0; spyList.ScrollBarThickness = 3
spyList.CanvasSize = UDim2.new(0, 0, 0, 0); spyList.AutomaticCanvasSize = Enum.AutomaticSize.Y
spyList.Parent = spyPage
local spyLayout = Instance.new("UIListLayout")
spyLayout.Padding = UDim.new(0, 4)
spyLayout.SortOrder = Enum.SortOrder.LayoutOrder
spyLayout.Parent = spyList

function refreshSpyUI()
    for _, c in ipairs(spyList:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
    for i, info in ipairs(SpyLogs) do
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, -4, 0, 44); row.BackgroundColor3 = Theme.panel2
        row.BorderSizePixel = 0; row.LayoutOrder = i; row.Parent = spyList
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)
        local l1 = Instance.new("TextLabel")
        l1.Size = UDim2.new(1, -12, 0, 16); l1.Position = UDim2.new(0, 6, 0, 4)
        l1.BackgroundTransparency = 1; l1.Text = tostring(info.remoteName or "?") .. " · " .. tostring(info.direction)
        l1.TextColor3 = Theme.text; l1.Font = Enum.Font.GothamBold; l1.TextSize = 11
        l1.TextXAlignment = Enum.TextXAlignment.Left; l1.Parent = row
        local l2 = Instance.new("TextLabel")
        l2.Size = UDim2.new(1, -12, 0, 16); l2.Position = UDim2.new(0, 6, 0, 22)
        l2.BackgroundTransparency = 1; l2.Text = info.argsStr and info.argsStr:sub(1, 90) or "(sem args)"
        l2.TextColor3 = Theme.textMute; l2.Font = Enum.Font.Gotham; l2.TextSize = 9
        l2.TextXAlignment = Enum.TextXAlignment.Left; l2.Parent = row
    end
end

-- CONFIG PAGE
local cfgPage = Pages["CONFIG"]
local cfgTitle = Instance.new("TextLabel")
cfgTitle.Size = UDim2.new(1, -24, 0, 28); cfgTitle.Position = UDim2.new(0, 12, 0, 4)
cfgTitle.BackgroundTransparency = 1; cfgTitle.Text = "CONFIG"
cfgTitle.TextColor3 = Color3.fromRGB(245, 85, 95); cfgTitle.Font = Enum.Font.GothamBlack; cfgTitle.TextSize = 20
cfgTitle.TextXAlignment = Enum.TextXAlignment.Left; cfgTitle.Parent = cfgPage

local cInfo = MakeCard(cfgPage, "INFORMACOES", 0, 40, 560, 160)
local infoLbl = Instance.new("TextLabel")
infoLbl.Size = UDim2.new(1, -24, 1, -44); infoLbl.Position = UDim2.new(0, 12, 0, 34)
infoLbl.BackgroundTransparency = 1
infoLbl.Text = "Executor: " .. EXEC_NAME
    .. "\nJogo: " .. GameInfo.name .. " (" .. tostring(GameInfo.placeId) .. ")"
    .. "\nKeybind Hub: F1  ·  TWW <-> Hub: RightControl"
    .. "\nToggle flutuante: botao 'C' no canto"
    .. "\nCapacidades: loadstring=" .. tostring(Cap.loadstring) .. " writefile=" .. tostring(Cap.writefile)
infoLbl.TextColor3 = Theme.textDim; infoLbl.Font = Enum.Font.Gotham; infoLbl.TextSize = 11
infoLbl.TextXAlignment = Enum.TextXAlignment.Left; infoLbl.TextYAlignment = Enum.TextYAlignment.Top; infoLbl.Parent = cInfo

local cKill = MakeCard(cfgPage, "ACOES", 0, 210, 560, 100)
local killBtn = Instance.new("TextButton")
killBtn.Size = UDim2.new(0, 160, 0, 32); killBtn.Position = UDim2.new(0, 12, 0, 36)
killBtn.BackgroundColor3 = Color3.fromRGB(190, 45, 50); killBtn.Text = "KILL HUB"
killBtn.TextColor3 = Color3.fromRGB(255, 255, 255); killBtn.Font = Enum.Font.GothamBold; killBtn.TextSize = 11
killBtn.AutoButtonColor = false; killBtn.Parent = cKill
Instance.new("UICorner", killBtn).CornerRadius = UDim.new(0, 7)
killBtn.MouseButton1Click:Connect(function()
    for name, _ in pairs(loadedScripts) do
        local e = FindEntryByName(name)
        if e then KillEntry(e, true) end
    end
    if _G._ChinonKill and _G._ChinonKill[game.PlaceId] then pcall(_G._ChinonKill[game.PlaceId]) end
    if internalSpyHook then
        internalSpyOn = false
        pcall(function() hookmetamethod(game, "__namecall", internalSpyHook) end)
        internalSpyHook = nil
    end
    pcall(function() Gui:Destroy() end)
    _G._ChinonHub_SetVisible = nil
    _G._ChinonHub_SwitchToHub = nil
    _G._ChinonHub_OpenMenu = nil
    _G._ChinonHub_Toggle = nil
    print("[CHINON HUB] Hub encerrado por completo.")
end)

local cBack = MakeCard(cfgPage, "VOLTAR AO LOADER (KILL SCRIPT)", 0, 320, 560, 100)
local backBtn = Instance.new("TextButton")
backBtn.Size = UDim2.new(0, 220, 0, 32); backBtn.Position = UDim2.new(0, 12, 0, 36)
backBtn.BackgroundColor3 = Theme.blue; backBtn.Text = "HUB (Kill Script)"
backBtn.TextColor3 = Color3.fromRGB(255, 255, 255); backBtn.Font = Enum.Font.GothamBold; backBtn.TextSize = 11
backBtn.AutoButtonColor = false; backBtn.Parent = cBack
Instance.new("UICorner", backBtn).CornerRadius = UDim.new(0, 7)
backBtn.MouseButton1Click:Connect(function()
    for name, _ in pairs(loadedScripts) do
        local e = FindEntryByName(name)
        if e then KillEntry(e, true) end
    end
    if _G._ChinonKill and _G._ChinonKill[game.PlaceId] then pcall(_G._ChinonKill[game.PlaceId]) end
    _G._ChinonLoaderState.activeEntry = nil
    SetHubVisible(true, false)
    updateAllCards()
    print("[CHINON HUB] Voltou ao loader (script morto, loader aberto).")
end)

-- FLOATING TOGGLE
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Name = "ChinonToggle"
ToggleBtn.Size = UDim2.new(0, 40, 0, 40)
ToggleBtn.Position = UDim2.new(0, 20, 0, 160)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
ToggleBtn.Text = "C"
ToggleBtn.TextColor3 = Theme.accent
ToggleBtn.Font = Enum.Font.GothamBlack
ToggleBtn.TextSize = 20
ToggleBtn.AutoButtonColor = false
ToggleBtn.Draggable = true
ToggleBtn.Visible = false
ToggleBtn.Parent = Gui
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0, 10)
local strokeToggle = Instance.new("UIStroke"); strokeToggle.Color = Theme.accent; strokeToggle.Thickness = 1.5; strokeToggle.Parent = ToggleBtn

local hubVisible = true

SetHubVisible = function(v, fromScriptLoad)
    hubVisible = v
    Main.Visible = v
    _G._ChinonLoaderState.loaderVisible = v
    if v then
        ToggleBtn.Visible = false
        if _G._ChinonTWW_SetVisible then pcall(_G._ChinonTWW_SetVisible, false) end
        updateAllCards()
    else
        local hasActive = _G._ChinonLoaderState.activeEntry ~= nil
        if hasActive then
            if _G._ChinonTWW_SetVisible then pcall(_G._ChinonTWW_SetVisible, true) end
        end
        ToggleBtn.Visible = (not fromScriptLoad) and (not hasActive)
    end
end

-- === Contratos _G que faltavam — antes o hub não expunha esses nomes ===
_G._ChinonHub_SetVisible   = SetHubVisible
_G._ChinonHub_SwitchToHub  = function() SetHubVisible(true, false) end
_G._ChinonHub_OpenMenu     = function() SetHubVisible(true, false) end
_G._ChinonHub_Toggle       = function()
    local newV = not hubVisible
    local fromScript = (not newV) and (_G._ChinonLoaderState.activeEntry ~= nil)
    SetHubVisible(newV, fromScript)
end

ToggleBtn.MouseButton1Click:Connect(function() SetHubVisible(true, false) end)

local function HideHubManual()
    local hasActive = _G._ChinonLoaderState.activeEntry ~= nil
    SetHubVisible(false, hasActive)
end

MinBtn.MouseButton1Click:Connect(HideHubManual)
CloseBtn.MouseButton1Click:Connect(HideHubManual)

UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.F1 then
        _G._ChinonHub_Toggle()
    end
end)

task.spawn(function()
    while Gui.Parent do
        task.wait(1.0)
        if refreshSpyUI then pcall(refreshSpyUI) end
    end
end)

SelectTab("JOGOS")
SetHubVisible(true, false)
print("[CHINON HUB] v10.4 carregado. Regra de ouro ativa: loader pausa o TWW.")
