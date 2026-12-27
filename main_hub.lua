-- language: Lua, file: main_hub.lua, target: Roblox executores
-- CHINON HUB v9.1 — Loader multi-game + Spy Reader + exclusividade Hub <-> Jogo.
-- Nota: a parte de UI abaixo do Main foi reconstruída a partir do trecho disponível.

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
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

-- GAME INFO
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

-- REGISTRY
local CACHE_TAG = tostring(os.time())

local Registry = {
    {
        placeId = 2317712696,
        name    = "The Wild West",
        tag     = "ESP · AIMBOT · NPC IA · ITENS · RADAR",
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

local function FindPrimaryEntry(pid)
    for _, e in ipairs(Registry) do
        if e.placeId == pid and not string.find(e.name, "TEST", 1, true) then
            return e
        end
    end
    return nil
end
local CurrentEntry = FindPrimaryEntry(GameInfo.placeId)

-- LOADER
local loadedScripts = {}
local loadingInProgress = {}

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

local function KillEntry(entry)
    if _G._ChinonKill and type(_G._ChinonKill[entry.placeId]) == "function" then
        pcall(_G._ChinonKill[entry.placeId])
    end
    loadedScripts[entry.name] = nil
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
    if not body and entry.fallbackUrl then
        body, err = FetchSource(entry.fallbackUrl)
    end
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

    loadedScripts[entry.name] = { fn = fn, body = body }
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
        for k, val in pairs(v) do
            table.insert(parts, tostring(k) .. " = " .. StringifyValue(val, depth + 1))
        end
        return "{ " .. table.concat(parts, ", ") .. " }"
    end
    if t == "Instance" then
        local ok, full = pcall(function() return v:GetFullName() end)
        return ok and full or "<Instance>"
    end
    return "<" .. t .. ">"
end

local function ExtractRemoteInfo(raw)
    local info = {
        raw = raw, path = nil, remoteName = nil,
        direction = "Desconhecida", argsStr = nil, parsedArgs = nil,
        summary = {},
    }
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
        local rn = text:match('["\']([%w_]+)["\']%s*:?%s*(?:FireServer|InvokeServer|OnClientEvent)')
            or text:match('Remotes%.([%w_%.]+)')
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
        local lastBrace = text:match(".*()}")
        if lastBrace and lastBrace > firstBrace then
            info.argsStr = text:sub(firstBrace, lastBrace)
        end
    else
        local callArgs = text:match("%(([^%(%)]+)%)%s*$")
        if callArgs then info.argsStr = callArgs end
    end

    if info.argsStr then
        if Cap.loadstring then
            local fn = loadstring("return " .. info.argsStr)
            if fn then
                local ok, res = pcall(fn)
                if ok then
                    info.parsedArgs = type(res) == "table" and res or { res }
                end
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
            if type(v) == "table" then
                walk(v, fullKey)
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

local function BuildHookSnippet(info)
    local lines = {}
    table.insert(lines, "-- Snippet gerado pelo CHINON HUB SPY")
    table.insert(lines, "-- Remote: " .. tostring(info.path or info.remoteName or "?"))
    table.insert(lines, "-- Direcao: " .. tostring(info.direction))
    if info.argsStr then
        table.insert(lines, "-- Args: " .. info.argsStr:gsub("\n", " "))
    end
    table.insert(lines, "")
    local rn = info.remoteName or "Remote"
    table.insert(lines, 'local RS = game:GetService("ReplicatedStorage")')
    table.insert(lines, 'local remote = RS:WaitForChild("' .. rn .. '")')
    if info.direction == "OnClientEvent" then
        table.insert(lines, "remote.OnClientEvent:Connect(function(...)")
        table.insert(lines, '    print("[SPY]", "' .. rn .. '", ...)')
        table.insert(lines, "end)")
    elseif info.direction == "FireServer" then
        table.insert(lines, "remote:FireServer(" .. (info.argsStr or "...") .. ")")
    elseif info.direction == "InvokeServer" then
        table.insert(lines, "local res = remote:InvokeServer(" .. (info.argsStr or "...") .. ")")
    else
        table.insert(lines, "-- Direcao nao reconhecida.")
    end
    return table.concat(lines, "\n")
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
    green     = Color3.fromRGB(45, 195, 105),
    red       = Color3.fromRGB(215, 55, 55),
    chip      = Color3.fromRGB(32, 32, 40),
}

local function New(i, p, par)
    local o = Instance.new(i)
    for k, v in pairs(p or {}) do o[k] = v end
    if par then o.Parent = par end
    return o
end
local function Corner(o, r) return New("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) end
local function Stroke(o, c, t) return New("UIStroke", { Color = c or Theme.border, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) end

local Gui = New("ScreenGui", {
    Name = "ChinonHub",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset = true,
    DisplayOrder = 100,
}, LP:WaitForChild("PlayerGui"))

-- MAIN FRAME (continuação do arquivo truncado)
local Main = New("Frame", {
    Name = "Main",
    Size = UDim2.new(0, 720, 0, 480),
    Position = UDim2.new(0.5, -360, 0.5, -240),
    BackgroundColor3 = Theme.bg,
    BorderSizePixel = 0,
    Active = true,
}, Gui)
Corner(Main, 12)
Stroke(Main, Theme.border, 1)

-- TOP BAR
local TopBar = New("Frame", {
    Name = "TopBar",
    Size = UDim2.new(1, 0, 0, 56),
    BackgroundColor3 = Theme.panel,
    BorderSizePixel = 0,
    Active = true,
}, Main)
Corner(TopBar, 12)

local Logo = New("Frame", {
    Size = UDim2.new(0, 36, 0, 36),
    Position = UDim2.new(0, 12, 0, 10),
    BackgroundColor3 = Color3.fromRGB(38, 14, 16),
    BorderSizePixel = 0,
}, TopBar)
Corner(Logo, 8)
Stroke(Logo, Theme.accent, 1.5)
New("TextLabel", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
    Text = "C", TextColor3 = Theme.accent, Font = Enum.Font.GothamBlack, TextSize = 20,
}, Logo)

New("TextLabel", {
    Size = UDim2.new(0, 300, 0, 24), Position = UDim2.new(0.5, -150, 0, 9),
    BackgroundTransparency = 1, Text = "CHINON HUB",
    TextColor3 = Theme.text, Font = Enum.Font.GothamBlack, TextSize = 19,
}, TopBar)

New("TextLabel", {
    Size = UDim2.new(0, 320, 0, 14), Position = UDim2.new(0.5, -160, 0, 33),
    BackgroundTransparency = 1, Text = "LOADER · SPY · " .. string.upper(EXEC_NAME),
    TextColor3 = Theme.accentDim, Font = Enum.Font.GothamBold, TextSize = 9,
}, TopBar)

local CloseBtn = New("TextButton", {
    Size = UDim2.new(0, 28, 0, 28), Position = UDim2.new(1, -40, 0, 14),
    BackgroundColor3 = Theme.red, Text = "×",
    TextColor3 = Theme.text, Font = Enum.Font.GothamBlack, TextSize = 16,
    AutoButtonColor = false,
}, TopBar)
Corner(CloseBtn, 6)

local MinBtn = New("TextButton", {
    Size = UDim2.new(0, 28, 0, 28), Position = UDim2.new(1, -72, 0, 14),
    BackgroundColor3 = Theme.panel2, Text = "—",
    TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 13,
    AutoButtonColor = false,
}, TopBar)
Corner(MinBtn, 6)

-- DRAG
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
TopBar.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragTarget = Main; dragStart = i.Position; dragOrigin = Main.Position
    end
end)

-- SIDEBAR
local Sidebar = New("Frame", {
    Size = UDim2.new(0, 156, 1, -56), Position = UDim2.new(0, 0, 0, 56),
    BackgroundColor3 = Theme.panel, BorderSizePixel = 0,
}, Main)

local Tabs = {
    { key = "HOME", label = "Inicio" },
    { key = "SPY", label = "Spy Reader" },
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
    local btn = New("TextButton", {
        Size = UDim2.new(1, -16, 0, 36), Position = UDim2.new(0, 8, 0, 10 + (i - 1) * 42),
        BackgroundColor3 = Color3.fromRGB(20, 20, 24), Text = "   " .. tab.label,
        TextColor3 = Color3.fromRGB(210, 210, 220), Font = Enum.Font.GothamBold, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left, AutoButtonColor = false,
    }, Sidebar)
    Corner(btn, 7)
    New("Frame", {
        Name = "ActiveBar",
        Size = UDim2.new(0, 3, 0, 18), Position = UDim2.new(0, 4, 0.5, -9),
        BackgroundColor3 = Color3.fromRGB(235, 55, 65), BorderSizePixel = 0, Visible = false,
    }, btn)
    btn.MouseButton1Click:Connect(function() SelectTab(tab.key) end)
    TabButtons[tab.key] = btn

    local page = New("ScrollingFrame", {
        Size = UDim2.new(1, -170, 1, -68), Position = UDim2.new(0, 160, 0, 60),
        BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
        ScrollBarThickness = 3, ScrollBarImageColor3 = Color3.fromRGB(235, 55, 65),
        CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, Main)
    Pages[tab.key] = page
end

local function MakeCard(parent, title, x, y, w, h)
    local c = New("Frame", {
        Size = UDim2.new(0, w, 0, h), Position = UDim2.new(0, x, 0, y),
        BackgroundColor3 = Color3.fromRGB(18, 18, 22), BorderSizePixel = 0,
    }, parent)
    Corner(c, 10)
    Stroke(c, Color3.fromRGB(38, 38, 46), 1)
    New("Frame", {
        Size = UDim2.new(0, 6, 0, 6), Position = UDim2.new(0, 12, 0, 13),
        BackgroundColor3 = Color3.fromRGB(235, 55, 65), BorderSizePixel = 0,
    }, c)
    New("TextLabel", {
        Size = UDim2.new(1, -26, 0, 16), Position = UDim2.new(0, 24, 0, 8),
        BackgroundTransparency = 1, Text = string.upper(title),
        TextColor3 = Color3.fromRGB(155, 155, 170), Font = Enum.Font.GothamBold, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, c)
    return c
end

local function MakeBtn(parent, text, y, color, fn)
    local b = New("TextButton", {
        Size = UDim2.new(1, -24, 0, 32), Position = UDim2.new(0, 12, 0, y),
        BackgroundColor3 = color, Text = text,
        TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamBold, TextSize = 11,
        AutoButtonColor = false,
    }, parent)
    Corner(b, 7)
    b.MouseButton1Click:Connect(fn)
    return b
end

-- ============================================================
-- HOME PAGE
-- ============================================================
local homePage = Pages["HOME"]
local cInfo = MakeCard(homePage, "GAME ATUAL", 0, 0, 288, 130)
New("TextLabel", {
    Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 12, 0, 32),
    BackgroundTransparency = 1, Text = "PlaceId: " .. tostring(GameInfo.placeId),
    TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
}, cInfo)
New("TextLabel", {
    Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 12, 0, 54),
    BackgroundTransparency = 1, Text = "Nome: " .. tostring(GameInfo.name),
    TextColor3 = Theme.textDim, Font = Enum.Font.Gotham, TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, cInfo)
New("TextLabel", {
    Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 12, 0, 76),
    BackgroundTransparency = 1, Text = "Criador: " .. tostring(GameInfo.creator),
    TextColor3 = Theme.textDim, Font = Enum.Font.Gotham, TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, cInfo)

local cExec = MakeCard(homePage, "EXECUTOR", 300, 0, 288, 130)
New("TextLabel", {
    Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 12, 0, 32),
    BackgroundTransparency = 1, Text = "Nome: " .. tostring(EXEC_NAME),
    TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
}, cExec)
New("TextLabel", {
    Size = UDim2.new(1, -24, 0, 16), Position = UDim2.new(0, 12, 0, 54),
    BackgroundTransparency = 1,
    Text = "loadstring: " .. (Cap.loadstring and "OK" or "X") .. "  ·  load: " .. (Cap.load and "OK" or "X"),
    TextColor3 = Theme.textDim, Font = Enum.Font.Gotham, TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
}, cExec)
New("TextLabel", {
    Size = UDim2.new(1, -24, 0, 16), Position = UDim2.new(0, 12, 0, 72),
    BackgroundTransparency = 1,
    Text = "writefile: " .. (Cap.writefile and "OK" or "X") .. "  ·  hookmm: " .. (Cap.hookmetamethod and "OK" or "X"),
    TextColor3 = Theme.textDim, Font = Enum.Font.Gotham, TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
}, cExec)

-- REGISTRY CARD
local cReg = MakeCard(homePage, "SCRIPTS REGISTRADOS", 0, 142, 588, 260)
local regScroll = New("ScrollingFrame", {
    Size = UDim2.new(1, -20, 1, -40), Position = UDim2.new(0, 10, 0, 30),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
    CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, cReg)

local regLayout = Instance.new("UIListLayout")
regLayout.Padding = UDim.new(0, 6)
regLayout.SortOrder = Enum.SortOrder.LayoutOrder
regLayout.Parent = regScroll

for i, entry in ipairs(Registry) do
    local row = New("Frame", {
        Size = UDim2.new(1, -8, 0, 56), BackgroundColor3 = Theme.card,
        BorderSizePixel = 0, LayoutOrder = i,
    }, regScroll)
    Corner(row, 8)
    New("TextLabel", {
        Size = UDim2.new(1, -180, 0, 18), Position = UDim2.new(0, 12, 0, 6),
        BackgroundTransparency = 1, Text = entry.name,
        TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    New("TextLabel", {
        Size = UDim2.new(1, -180, 0, 14), Position = UDim2.new(0, 12, 0, 24),
        BackgroundTransparency = 1, Text = "PlaceId " .. tostring(entry.placeId) .. " · " .. entry.tag,
        TextColor3 = Theme.textMute, Font = Enum.Font.Gotham, TextSize = 9,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)

    local loadBtn = New("TextButton", {
        Size = UDim2.new(0, 70, 0, 28), Position = UDim2.new(1, -166, 0, 14),
        BackgroundColor3 = Theme.green, Text = "LOAD",
        TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 10, AutoButtonColor = false,
    }, row)
    Corner(loadBtn, 6)
    loadBtn.MouseButton1Click:Connect(function()
        RunScriptFor(entry)
    end)

    local killBtn = New("TextButton", {
        Size = UDim2.new(0, 70, 0, 28), Position = UDim2.new(1, -90, 0, 14),
        BackgroundColor3 = Theme.red, Text = "KILL",
        TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 10, AutoButtonColor = false,
    }, row)
    Corner(killBtn, 6)
    killBtn.MouseButton1Click:Connect(function()
        KillEntry(entry)
        print("[CHINON HUB] Killed: " .. entry.name)
    end)
end

-- ============================================================
-- SPY PAGE
-- ============================================================
local spyPage = Pages["SPY"]
local cSpy1 = MakeCard(spyPage, "SPY READER", 0, 0, 288, 120)
New("TextLabel", {
    Size = UDim2.new(1, -24, 0, 30), Position = UDim2.new(0, 12, 0, 32),
    BackgroundTransparency = 1, Text = "Captura FireServer/InvokeServer (hook __namecall)",
    TextColor3 = Theme.textDim, Font = Enum.Font.Gotham, TextSize = 10, TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
}, cSpy1)

local spyToggle = New("TextButton", {
    Size = UDim2.new(0, 120, 0, 28), Position = UDim2.new(0, 12, 0, 72),
    BackgroundColor3 = Theme.panel2, Text = internalSpyOn and "SPY: ON" or "SPY: OFF",
    TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 11, AutoButtonColor = false,
}, cSpy1)
Corner(spyToggle, 6)
spyToggle.MouseButton1Click:Connect(function()
    if not internalSpyHook then
        local ok = StartInternalSpy()
        if not ok then
            spyToggle.Text = "SEM HOOK"
            return
        end
    end
    internalSpyOn = not internalSpyOn
    spyToggle.Text = internalSpyOn and "SPY: ON" or "SPY: OFF"
    spyToggle.BackgroundColor3 = internalSpyOn and Theme.accent or Theme.panel2
end)

local cSpy2 = MakeCard(spyPage, "LOGS", 0, 130, 588, 380)
local spyScroll = New("ScrollingFrame", {
    Size = UDim2.new(1, -20, 1, -40), Position = UDim2.new(0, 10, 0, 30),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
    CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, cSpy2)

local spyLayout = Instance.new("UIListLayout")
spyLayout.Padding = UDim.new(0, 4)
spyLayout.SortOrder = Enum.SortOrder.LayoutOrder
spyLayout.Parent = spyScroll

local function RefreshSpyUI()
    for _, child in ipairs(spyScroll:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("Frame") then child:Destroy() end
    end
    for i, log in ipairs(SpyLogs) do
        local row = New("Frame", {
            Size = UDim2.new(1, -8, 0, 42), BackgroundColor3 = Theme.card,
            BorderSizePixel = 0, LayoutOrder = i,
        }, spyScroll)
        Corner(row, 6)
        New("TextLabel", {
            Size = UDim2.new(1, -100, 0, 16), Position = UDim2.new(0, 10, 0, 5),
            BackgroundTransparency = 1, Text = tostring(log.direction) .. " · " .. tostring(log.remoteName or "?"),
            TextColor3 = Theme.accent, Font = Enum.Font.GothamBold, TextSize = 11,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, row)
        New("TextLabel", {
            Size = UDim2.new(1, -100, 0, 14), Position = UDim2.new(0, 10, 0, 22),
            BackgroundTransparency = 1, Text = "[" .. tostring(log.source) .. "] " .. table.concat(log.summary or {}, " | "),
            TextColor3 = Theme.textMute, Font = Enum.Font.Gotham, TextSize = 9,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, row)
        local copyBtn = New("TextButton", {
            Size = UDim2.new(0, 90, 0, 28), Position = UDim2.new(1, -96, 0, 7),
            BackgroundColor3 = Theme.panel2, Text = "COPIAR",
            TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 10, AutoButtonColor = false,
        }, row)
        Corner(copyBtn, 6)
        copyBtn.MouseButton1Click:Connect(function()
            local snip = BuildHookSnippet(log)
            if Cap.setclipboard then pcall(setclipboard, snip) end
            print("[CHINON HUB] Snippet copiado.")
        end)
    end
end

New("TextButton", {
    Size = UDim2.new(0, 90, 0, 24), Position = UDim2.new(1, -100, 0, 5),
    BackgroundColor3 = Theme.accent, Text = "REFRESH",
    TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 10, AutoButtonColor = false,
    Parent = cSpy2,
}).MouseButton1Click:Connect(RefreshSpyUI)

-- ============================================================
-- CONFIG PAGE
-- ============================================================
local cfgPage = Pages["CONFIG"]
local cCfg = MakeCard(cfgPage, "ACOES", 0, 0, 288, 200)
MakeBtn(cCfg, "Kill Todos os Scripts", 34, Theme.red, function()
    for _, entry in ipairs(Registry) do KillEntry(entry) end
end)
MakeBtn(cCfg, "Refresh CDN (novo cache)", 72, Theme.panel2, function()
    CACHE_TAG = tostring(os.time())
    for _, e in ipairs(Registry) do
        e.url = e.url:gsub("v=%d+", "v=" .. CACHE_TAG)
        if e.fallbackUrl then
            e.fallbackUrl = e.fallbackUrl:gsub("v=%d+", "v=" .. CACHE_TAG)
        end
    end
    print("[CHINON HUB] Cache renovado.")
end)

-- ============================================================
-- HUB <-> JOGO (exclusividade de janelas)
-- ============================================================
local hubVisible = true
local function SetHubVisible(v)
    hubVisible = v
    Main.Visible = v
    if v and _G._ChinonTWW_SetVisible then pcall(_G._ChinonTWW_SetVisible, false) end
end
_G._ChinonHub_SetVisible = SetHubVisible
_G._ChinonHub_SwitchToHub = function() SetHubVisible(true) end

MinBtn.MouseButton1Click:Connect(function() SetHubVisible(false) end)
CloseBtn.MouseButton1Click:Connect(function()
    for _, entry in ipairs(Registry) do KillEntry(entry) end
    pcall(function() Gui:Destroy() end)
end)

UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.RightControl then
        if Main.Visible then
            SetHubVisible(false)
            if _G._ChinonTWW_OpenMenu then pcall(_G._ChinonTWW_OpenMenu) end
        else
            SetHubVisible(true)
        end
    end
end)

SelectTab("HOME")
SetHubVisible(true)

-- Auto-load do script principal se a place for conhecida
if CurrentEntry then
    task.spawn(function()
        task.wait(0.5)
        print("[CHINON HUB] Auto-load: " .. CurrentEntry.name)
        RunScriptFor(CurrentEntry, true)
    end)
else
    print("[CHINON HUB] Place atual (" .. tostring(GameInfo.placeId) .. ") sem entry primaria no registry.")
end

print("[CHINON HUB] v9.1 carregado (executor: " .. EXEC_NAME .. "). RightControl alterna Hub <-> Jogo.")
