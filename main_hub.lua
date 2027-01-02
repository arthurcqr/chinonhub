-- language: Lua, file: main_hub.lua, target: Roblox executores (Xeno, Velocity, Solara, Potassium, Wave, Delta, Arceus)
-- CHINON HUB v9.1 — Loader multi-game + Spy Reader + exclusividade de janela (Hub <-> Jogo).

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local HttpSvc    = game:GetService("HttpService")
local MktSvc     = game:GetService("MarketplaceService")
local LP         = Players.LocalPlayer or Players:WaitForChild("LocalPlayer")

-- ===== TRAVA DE SESSAO (corta loop de reexecucao do executor) =====
local ENV = (type(getgenv) == "function" and getgenv()) or _G
if ENV._ChinonHubLock then
    if ENV._ChinonHub_SwitchToHub then pcall(ENV._ChinonHub_SwitchToHub) end
    return
end
ENV._ChinonHubLock = true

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

-- ============================================================
-- GAME INFO
-- ============================================================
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

-- ============================================================
-- REGISTRY (Principal + Test anterior)
-- ============================================================
local CACHE_TAG = "15"

local Registry = {
    {
        placeId = 2317712696,
        name    = "The Wild West",
        tag     = "ESP · EVENTO NATAL · AIMBOT · SILENT AIM · CHARACTER · RADAR",
        url     = "https://raw.githubusercontent.com/arthurcqr/chinonhub/refs/heads/main/scripts/the_wild_west.lua?v=" .. CACHE_TAG,
        fallbackUrl = "https://cdn.jsdelivr.net/gh/arthurcqr/chinonhub@main/scripts/the_wild_west.lua?v=" .. CACHE_TAG,
    },
    -- Adicione novos jogos aqui:
    -- { placeId = 0000000000, name = "Outro Jogo", tag = "...", url = "...", fallbackUrl = "..." },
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

-- ============================================================
-- LOADER
-- ============================================================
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
    if not entry then return end
    if ENV._ChinonKill and type(ENV._ChinonKill[entry.placeId]) == "function" then
        pcall(ENV._ChinonKill[entry.placeId])
    end
    if ENV._ChinonTWW_SetVisible then pcall(ENV._ChinonTWW_SetVisible, false) end
    if ENV._ChinonTWW_HideUI then pcall(ENV._ChinonTWW_HideUI) end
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

-- ============================================================
-- SPY READER
-- ============================================================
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

-- ============================================================
-- TEMA / UI HELPERS
-- ============================================================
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

local playerGui = LP:WaitForChild("PlayerGui", 30)
if not playerGui then warn("[CHINON HUB] PlayerGui nao encontrada"); return end

local oldGui = playerGui:FindFirstChild("ChinonHub")
if oldGui then oldGui:Destroy() end

local Gui = New("ScreenGui", {
    Name = "ChinonHub",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset = true,
    DisplayOrder = 100,
}, playerGui)

local Main = New("Frame", {
    Name = "Main",
    Size = UDim2.new(0, 720, 0, 480),
    Position = UDim2.new(0.5, -360, 0.5, -240),
    BackgroundColor3 = Theme.bg,
    BorderSizePixel = 0,
    Active = true,
    Draggable = false,
    ClipsDescendants = true,
}, Gui)
Corner(Main, 12); Stroke(Main, Color3.fromRGB(52, 52, 62), 1)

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

local TopBar = New("Frame", {
    Size = UDim2.new(1, 0, 0, 58),
    BackgroundColor3 = Theme.panel,
    BorderSizePixel = 0,
    Active = true,
    Parent = Main,
})
Corner(TopBar, 12)
New("Frame", {
    Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1),
    BackgroundColor3 = Theme.border, BorderSizePixel = 0, Parent = TopBar,
})

TopBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragTarget = Main
        dragStart = input.Position
        dragOrigin = Main.Position
    end
end)

local LogoBox = New("Frame", {
    Size = UDim2.new(0, 40, 0, 40), Position = UDim2.new(0, 12, 0, 9),
    BackgroundColor3 = Color3.fromRGB(36, 14, 16), BorderSizePixel = 0, Parent = TopBar,
})
Corner(LogoBox, 9); Stroke(LogoBox, Theme.accent, 1.5)
New("TextLabel", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
    Text = "C", TextColor3 = Theme.accent,
    Font = Enum.Font.GothamBlack, TextSize = 22, Parent = LogoBox,
})

New("TextLabel", {
    Size = UDim2.new(0, 300, 0, 24), Position = UDim2.new(0.5, -150, 0, 9),
    BackgroundTransparency = 1, Text = "CHINON HUB",
    TextColor3 = Theme.text, Font = Enum.Font.GothamBlack, TextSize = 20, Parent = TopBar,
})
New("TextLabel", {
    Size = UDim2.new(0, 360, 0, 15), Position = UDim2.new(0.5, -180, 0, 33),
    BackgroundTransparency = 1,
    Text = "MULTI-GAME LOADER  ·  " .. string.upper(EXEC_NAME),
    TextColor3 = Theme.accent, Font = Enum.Font.GothamBold, TextSize = 9, Parent = TopBar,
})

local KillHubBtn = New("TextButton", {
    Size = UDim2.new(0, 68, 0, 30), Position = UDim2.new(1, -154, 0, 14),
    BackgroundColor3 = Theme.red, Text = "KILL",
    TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 10,
    AutoButtonColor = false, Parent = TopBar,
})
Corner(KillHubBtn, 7); Stroke(KillHubBtn, Color3.fromRGB(255, 110, 110), 1)

local MinBtn = New("TextButton", {
    Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, -78, 0, 14),
    BackgroundColor3 = Theme.chip, Text = "—",
    TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 14,
    AutoButtonColor = false, Parent = TopBar,
})
Corner(MinBtn, 7); Stroke(MinBtn, Theme.border, 1)

local CloseBtn = New("TextButton", {
    Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, -42, 0, 14),
    BackgroundColor3 = Theme.accentDim, Text = "×",
    TextColor3 = Theme.text, Font = Enum.Font.GothamBlack, TextSize = 17,
    AutoButtonColor = false, Parent = TopBar,
})
Corner(CloseBtn, 7); Stroke(CloseBtn, Theme.accent, 1)

local Sidebar = New("Frame", {
    Size = UDim2.new(0, 170, 1, -58), Position = UDim2.new(0, 0, 0, 58),
    BackgroundColor3 = Theme.panel, BorderSizePixel = 0, Parent = Main,
})
New("Frame", {
    Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0),
    BackgroundColor3 = Theme.border, BorderSizePixel = 0, Parent = Sidebar,
})

local SideList = New("Frame", {
    Size = UDim2.new(1, -16, 1, -16), Position = UDim2.new(0, 8, 0, 8),
    BackgroundTransparency = 1, Parent = Sidebar,
})
New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = SideList })

local Content = New("Frame", {
    Size = UDim2.new(1, -170, 1, -58), Position = UDim2.new(0, 170, 0, 58),
    BackgroundColor3 = Theme.bg, BorderSizePixel = 0, ClipsDescendants = true, Parent = Main,
})

local Pages, TabButtons = {}, {}

local function SelectTab(key)
    for k, t in pairs(Pages) do
        t.page.Visible = (k == key)
        if t.bar then t.bar.Visible = (k == key) end
    end
    for k, btn in pairs(TabButtons) do
        if k == key then
            btn.BackgroundColor3 = Color3.fromRGB(40, 18, 22)
            btn.TextColor3 = Theme.accent
        else
            btn.BackgroundColor3 = Theme.panel2
            btn.TextColor3 = Theme.text
        end
    end
end

local function MakeTab(name, key, order, builder)
    local btn = New("TextButton", {
        Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = Theme.panel2,
        Text = "   " .. name, TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 12,
        AutoButtonColor = false, LayoutOrder = order, Parent = SideList,
    })
    Corner(btn, 7)
    local bar = New("Frame", {
        Size = UDim2.new(0, 3, 0, 18), Position = UDim2.new(0, 4, 0.5, -9),
        BackgroundColor3 = Theme.accent, BorderSizePixel = 0, Visible = false, Parent = btn,
    })
    Corner(bar, 2)
    local page = New("ScrollingFrame", {
        Size = UDim2.new(1, -20, 1, -16), Position = UDim2.new(0, 10, 0, 8),
        BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
        ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.accent,
        CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Parent = Content,
    })
    builder(page)
    Pages[key] = { page = page, bar = bar }
    TabButtons[key] = btn
    btn.MouseButton1Click:Connect(function() SelectTab(key) end)
    return btn
end

local function Card(parent, title, x, y, w, h)
    local c = New("Frame", {
        Size = UDim2.new(0, w, 0, h), Position = UDim2.new(0, x, 0, y),
        BackgroundColor3 = Theme.card, BorderSizePixel = 0, Parent = parent,
    })
    Corner(c, 10); Stroke(c, Theme.border, 1)
    local dot = New("Frame", {
        Size = UDim2.new(0, 6, 0, 6), Position = UDim2.new(0, 12, 0, 13),
        BackgroundColor3 = Theme.accent, BorderSizePixel = 0, Parent = c,
    })
    Corner(dot, 3)
    New("TextLabel", {
        Size = UDim2.new(1, -28, 0, 16), Position = UDim2.new(0, 24, 0, 8),
        BackgroundTransparency = 1, Text = string.upper(title),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme.textDim, Font = Enum.Font.GothamBold, TextSize = 10, Parent = c,
    })
    return c
end

local function Btn(parent, text, x, y, w, color, onClick)
    local b = New("TextButton", {
        Size = UDim2.new(0, w, 0, 30), Position = UDim2.new(0, x, 0, y),
        BackgroundColor3 = color or Theme.chip, Text = text,
        TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 11,
        AutoButtonColor = false, Parent = parent,
    })
    Corner(b, 6); Stroke(b, Color3.fromRGB(60, 60, 70), 1)
    b.MouseButton1Click:Connect(onClick)
    return b
end

-- ============================================================
-- EXCLUSIVIDADE DE UI (Hub <-> Jogo)
-- ============================================================
local hubVisible = true
local Floating

local function SwitchToHub()
    hubVisible = true
    Main.Visible = true
    if Floating then Floating.Visible = false end
    if ENV._ChinonTWW_SetVisible then pcall(ENV._ChinonTWW_SetVisible, false) end
end

local function SwitchToGame()
    if ENV._ChinonTWW_SetVisible then
        pcall(ENV._ChinonTWW_SetVisible, true)
        hubVisible = false
        Main.Visible = false
        if Floating then Floating.Visible = false end
    else
        print("[CHINON HUB] Modulo do jogo nao esta carregado.")
    end
end

local function SetHubVisible(v)
    if v then SwitchToHub() else
        hubVisible = false
        Main.Visible = false
        if Floating then Floating.Visible = true end
    end
end

ENV._ChinonHub_SwitchToHub = SwitchToHub
ENV._ChinonHub_SwitchToGame = SwitchToGame
ENV._ChinonHub_SetVisible = SetHubVisible

-- ============================================================
-- PAGINA: JOGO LISTA
-- ============================================================
local gamesPageRef

local function BuildGameList()
    local page = gamesPageRef
    if not page then return end
    for _, child in ipairs(page:GetChildren()) do child:Destroy() end

    local cardH = 52 + #Registry * 84
    local listCard = Card(page, "JOGO REGISTRADO", 0, 0, 510, cardH)
    local y = 32

    for _, entry in ipairs(Registry) do
        local isCurrent = (entry.placeId == GameInfo.placeId) and not string.find(entry.name, "TEST", 1, true)
        local isLoaded  = (loadedScripts[entry.name] ~= nil)
        local isLoading = (loadingInProgress[entry.name] == true)

        local row = New("Frame", {
            Size = UDim2.new(1, -24, 0, 76), Position = UDim2.new(0, 12, 0, y),
            BackgroundColor3 = isCurrent and Color3.fromRGB(32, 17, 21) or Theme.panel2,
            BorderSizePixel = 0, Parent = listCard,
        })
        Corner(row, 8)
        Stroke(row, isCurrent and Theme.accent or Theme.border, 1)

        New("TextLabel", {
            Size = UDim2.new(1, -200, 0, 18), Position = UDim2.new(0, 10, 0, 7),
            BackgroundTransparency = 1, Text = entry.name,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = isCurrent and Theme.accent or Theme.text,
            Font = Enum.Font.GothamBold, TextSize = 13, Parent = row,
        })
        New("TextLabel", {
            Size = UDim2.new(1, -200, 0, 13), Position = UDim2.new(0, 10, 0, 26),
            BackgroundTransparency = 1, Text = "PlaceID: " .. tostring(entry.placeId),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Theme.textMute, Font = Enum.Font.Code, TextSize = 10, Parent = row,
        })
        New("TextLabel", {
            Size = UDim2.new(1, -200, 0, 13), Position = UDim2.new(0, 10, 0, 41),
            BackgroundTransparency = 1, Text = entry.tag or "",
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Theme.textDim, Font = Enum.Font.Gotham, TextSize = 10, Parent = row,
        })

        if isCurrent then
            local tagBg = New("Frame", {
                Size = UDim2.new(0, 56, 0, 17), Position = UDim2.new(0, 10, 0, 56),
                BackgroundColor3 = Theme.accent, BorderSizePixel = 0, Parent = row,
            })
            Corner(tagBg, 5)
            New("TextLabel", {
                Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
                Text = "ATUAL", TextColor3 = Theme.text,
                Font = Enum.Font.GothamBold, TextSize = 9, Parent = tagBg,
            })
        end
        if isLoaded then
            local tagBg = New("Frame", {
                Size = UDim2.new(0, 70, 0, 17), Position = UDim2.new(0, 70, 0, 56),
                BackgroundColor3 = Theme.green, BorderSizePixel = 0, Parent = row,
            })
            Corner(tagBg, 5)
            New("TextLabel", {
                Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
                Text = "CARREGADO", TextColor3 = Theme.bg,
                Font = Enum.Font.GothamBold, TextSize = 9, Parent = tagBg,
            })
        end

        local btnLabel, btnColor = "Carregar", Theme.accent
        if isLoaded then btnLabel, btnColor = "Descarregar", Theme.red
        elseif isLoading then btnLabel, btnColor = "Aguarde...", Theme.chip end

        local btn = New("TextButton", {
            Size = UDim2.new(0, 88, 0, 28), Position = UDim2.new(1, -98, 0, 24),
            BackgroundColor3 = btnColor, Text = btnLabel,
            TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 11,
            AutoButtonColor = false, Parent = row,
        })
        Corner(btn, 6); Stroke(btn, Color3.fromRGB(60, 60, 70), 1)

        btn.MouseButton1Click:Connect(function()
            if isLoading then return end
            if isLoaded then
                KillEntry(entry)
                BuildGameList()
                return
            end
            local ok = RunScriptFor(entry, false)
            if ok and isCurrent then
                SwitchToGame()
            end
            BuildGameList()
        end)

        y = y + 84
    end
end

MakeTab("JOGO LISTA", "games", 1, function(page) gamesPageRef = page end)

-- ============================================================
-- PAGINA: INFO ATUAL
-- ============================================================
MakeTab("INFO ATUAL", "status", 2, function(page)
    local c = Card(page, "INFORMACAO DO JOGO", 0, 0, 510, 122)
    New("TextLabel", {
        Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 12, 0, 30),
        BackgroundTransparency = 1, Text = "PlaceID: " .. tostring(GameInfo.placeId),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme.text, Font = Enum.Font.Code, TextSize = 12, Parent = c,
    })
    New("TextLabel", {
        Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 12, 0, 51),
        BackgroundTransparency = 1, Text = "PlaceName: " .. tostring(GameInfo.name),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme.text, Font = Enum.Font.Code, TextSize = 12, Parent = c,
    })
    New("TextLabel", {
        Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 12, 0, 72),
        BackgroundTransparency = 1, Text = "Creator: " .. tostring(GameInfo.creator),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme.textDim, Font = Enum.Font.Code, TextSize = 12, Parent = c,
    })
    New("TextLabel", {
        Size = UDim2.new(1, -24, 0, 18), Position = UDim2.new(0, 12, 0, 93),
        BackgroundTransparency = 1, Text = "Modulo: " .. (CurrentEntry and CurrentEntry.name or "Nenhum"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme.accent, Font = Enum.Font.GothamBold, TextSize = 12, Parent = c,
    })

    local c2 = Card(page, "ACAO RAPIDA", 0, 134, 510, 118)
    Btn(c2, "Ir para menu do jogo", 12, 36, 150, Theme.accent, function() SwitchToGame() end)
    Btn(c2, "Kill tudo", 172, 36, 100, Theme.red, function() KillHub() end)
    Btn(c2, "Recarregar lista", 282, 36, 120, Theme.chip, function() BuildGameList() end)
end)

-- ============================================================
-- PAGINA: SPY READER
-- ============================================================
local spyRawBox, spyResultBox, spyLogBox, spyInternalBtn

local function ShowSpyInfo(info)
    if not spyResultBox or not info then return end
    local lines = {
        "Path: " .. tostring(info.path or "?"),
        "Remote: " .. tostring(info.remoteName or "?"),
        "Direcao: " .. tostring(info.direction),
    }
    if info.argsStr then table.insert(lines, "Args: " .. tostring(info.argsStr):sub(1, 130)) end
    if #info.summary > 0 then
        table.insert(lines, "Campos:")
        for i = 1, math.min(#info.summary, 4) do table.insert(lines, "  " .. info.summary[i]) end
    end
    spyResultBox.Text = table.concat(lines, "\n")
    if spyLogBox then
        for _, c in ipairs(spyLogBox:GetChildren()) do
            if c:IsA("TextLabel") then c:Destroy() end
        end
        for i = 1, math.min(#SpyLogs, 10) do
            local it = SpyLogs[i]
            New("TextLabel", {
                Size = UDim2.new(1, -6, 0, 17), BackgroundTransparency = 1,
                Text = string.format("[%s] %s : %s", it.source or "?", tostring(it.remoteName or "?"), tostring(it.direction or "?")),
                TextColor3 = Theme.textDim, Font = Enum.Font.Code, TextSize = 10,
                TextXAlignment = Enum.TextXAlignment.Left, Parent = spyLogBox,
            })
        end
    end
end

MakeTab("SPY READER", "spy", 3, function(page)
    local c1 = Card(page, "VECTOR SPY ENTRADA", 0, 0, 510, 122)
    spyRawBox = New("TextBox", {
        Size = UDim2.new(1, -24, 0, 62), Position = UDim2.new(0, 12, 0, 28),
        BackgroundColor3 = Theme.panel2, BorderSizePixel = 0,
        Text = "", PlaceholderText = "Cole dump do Vector aqui...",
        TextColor3 = Theme.text, PlaceholderColor3 = Theme.textMute,
        Font = Enum.Font.Code, TextSize = 11, TextWrapped = true,
        ClearTextOnFocus = false, Parent = c1,
    })
    Corner(spyRawBox, 6)

    Btn(c1, "Ler Clipboard", 12, 96, 96, Theme.accent, function()
        if Cap.getclipboard then
            local ok, raw = pcall(getclipboard)
            if ok and type(raw) == "string" then
                spyRawBox.Text = raw
                ShowSpyInfo(AddSpyLog(raw, "clipboard"))
            end
        end
    end)
    Btn(c1, "Ler spy.txt", 116, 96, 86, Theme.chip, function()
        if Cap.readfile and Cap.isfile and isfile("spy.txt") then
            local ok, raw = pcall(readfile, "spy.txt")
            if ok and type(raw) == "string" then
                spyRawBox.Text = raw
                ShowSpyInfo(AddSpyLog(raw, "spy.txt"))
            end
        end
    end)
    Btn(c1, "Analisar", 210, 96, 80, Theme.green, function()
        ShowSpyInfo(AddSpyLog(spyRawBox.Text, "manual"))
    end)
    spyInternalBtn = Btn(c1, "Spy Interno: OFF", 298, 96, 114, Theme.chip, function()
        internalSpyOn = not internalSpyOn
        if internalSpyOn then
            StartInternalSpy()
            spyInternalBtn.Text = "Spy Interno: ON"
            spyInternalBtn.BackgroundColor3 = Theme.green
        else
            spyInternalBtn.Text = "Spy Interno: OFF"
            spyInternalBtn.BackgroundColor3 = Theme.chip
        end
    end)

    local c2 = Card(page, "RESULTADO", 0, 132, 510, 130)
    spyResultBox = New("TextBox", {
        Size = UDim2.new(1, -24, 0, 84), Position = UDim2.new(0, 12, 0, 28),
        BackgroundColor3 = Theme.panel2, BorderSizePixel = 0,
        Text = "", TextEditable = false, TextColor3 = Theme.text,
        Font = Enum.Font.Code, TextSize = 11, TextWrapped = true, Parent = c2,
    })
    Corner(spyResultBox, 6)

    Btn(c2, "Copiar Snippet", 12, 96, 110, Theme.accent, function()
        local last = SpyLogs[1]
        if last and Cap.setclipboard then pcall(setclipboard, BuildHookSnippet(last)) end
    end)
    Btn(c2, "Salvar Snippet", 130, 96, 110, Theme.green, function()
        local last = SpyLogs[1]
        if last and Cap.writefile then pcall(writefile, "spy_hook_snippet.lua", BuildHookSnippet(last)) end
    end)

    local c3 = Card(page, "LOG RECENTE", 0, 270, 510, 142)
    spyLogBox = New("ScrollingFrame", {
        Size = UDim2.new(1, -24, 0, 100), Position = UDim2.new(0, 12, 0, 28),
        BackgroundColor3 = Color3.fromRGB(15, 15, 18), BorderSizePixel = 0,
        ScrollBarThickness = 3, CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = c3,
    })
    Corner(spyLogBox, 6)
    New("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder, Parent = spyLogBox })
end)

SelectTab("games")
BuildGameList()

-- ============================================================
-- BOTÃO FLUTUANTE
-- ============================================================
Floating = New("TextButton", {
    Name = "ChinonFloating", Size = UDim2.new(0, 118, 0, 34),
    Position = UDim2.new(0, 420, 0, 40), BackgroundColor3 = Theme.bg,
    Text = "CHINON HUB", TextColor3 = Theme.accent,
    Font = Enum.Font.GothamBlack, TextSize = 10,
    Visible = false, Active = true, Draggable = false, Parent = Gui,
})
Corner(Floating, 8); Stroke(Floating, Theme.accent, 1.5)

local fDrag, fStart, fPos = false, nil, nil
Floating.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        fDrag = true; fStart = i.Position; fPos = Floating.Position
    end
end)
UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        fDrag = false
    end
end)
UIS.InputChanged:Connect(function(i)
    if fDrag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - fStart
        Floating.Position = UDim2.new(fPos.X.Scale, fPos.X.Offset + d.X, fPos.Y.Scale, fPos.Y.Offset + d.Y)
    end
end)

MinBtn.MouseButton1Click:Connect(function() SetHubVisible(false) end)
Floating.MouseButton1Click:Connect(function() SwitchToHub() end)

UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.RightControl then
        if Main.Visible then
            if ENV._ChinonTWW_SetVisible then
                SwitchToGame()
            else
                SetHubVisible(false)
            end
        else
            SwitchToHub()
        end
    end
end)

-- ============================================================
-- KILL HUB
-- ============================================================
local function KillHub()
    for name, _ in pairs(loadedScripts) do
        for _, e in ipairs(Registry) do
            if e.name == name then KillEntry(e) end
        end
    end
    loadedScripts = {}
    loadingInProgress = {}
    ENV._ChinonMainHub = nil
    ENV._ChinonHub_SwitchToHub = nil
    ENV._ChinonHub_SwitchToGame = nil
    ENV._ChinonHub_SetVisible = nil
    ENV._ChinonHubLock = nil
    ENV._ChinonKill = {}
    pcall(function() Gui:Destroy() end)
    print("[CHINON HUB] Kill Hub executado.")
end
CloseBtn.MouseButton1Click:Connect(KillHub)
KillHubBtn.MouseButton1Click:Connect(KillHub)

ENV._ChinonMainHub = {
    Registry = Registry,
    RunScriptFor = RunScriptFor,
    BuildGameList = BuildGameList,
    KillHub = KillHub,
    SetHidden = SetHubVisible,
    SwitchToHub = SwitchToHub,
    SwitchToGame = SwitchToGame,
    GameInfo = GameInfo,
    loadedScripts = loadedScripts,
    SpyLogs = SpyLogs,
    AddSpyLog = AddSpyLog,
    ExtractRemoteInfo = ExtractRemoteInfo,
}

-- ============================================================
-- BOOT
-- ============================================================
local line = string.rep("=", 45)
print(table.concat({
    "", line,
    "                           CHINON HUB",
    "              PlaceID:    " .. tostring(GameInfo.placeId),
    "              PlaceName:  " .. tostring(GameInfo.name),
    "              Creator:    " .. tostring(GameInfo.creator),
    "              Executor:   " .. EXEC_NAME,
    "              Loaded:     Successfull",
    line, "",
}, "\n"))

if CurrentEntry then
    local ok = RunScriptFor(CurrentEntry, true)
    BuildGameList()
    if ok then
        SwitchToGame()
    end
else
    print("[CHINON HUB] Nenhum script registrado para PlaceID " .. tostring(GameInfo.placeId))
end
