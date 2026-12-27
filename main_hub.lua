-- language: Lua, file: main_hub.lua, target: Roblox executores (Xeno, Velocity, Solara, Potassium, Wave, Delta, Arceus)
-- CHINON HUB — Main Loader v6
-- Corrige cache-busting, minimiza hub ao carregar módulo, abre menu TWW, labels JOGOS/STATUS.

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local HttpSvc    = game:GetService("HttpService")
local MktSvc     = game:GetService("MarketplaceService")
local LP         = Players.LocalPlayer

-- ============================================================
-- EXECUTOR / CAPS
-- ============================================================
local function IdentifyExec()
    if type(identifyexecutor) == "function" then
        local ok, n = pcall(identifyexecutor)
        if ok and type(n) == "string" then return n end
    end
    return "Unknown"
end
local EXEC_NAME = IdentifyExec()

local Cap = {
    writefile   = type(writefile) == "function",
    readfile    = type(readfile) == "function",
    isfile      = type(isfile) == "function",
    delfile     = type(delfile) == "function",
    loadstring  = type(loadstring) == "function",
    load        = type(load) == "function",
}

-- ============================================================
-- GAME INFO (sanitizado)
-- ============================================================
local GameInfo = { placeId = game.PlaceId, name = "Unknown", creator = "Unknown" }
pcall(function()
    local ok, info = pcall(function() return MktSvc:GetProductInfo(game.PlaceId) end)
    if ok and type(info) == "table" then
        if type(info.Name) == "string" and #info.Name > 0 then
            GameInfo.name = info.Name
        end
        if type(info.Creator) == "table" and type(info.Creator.Name) == "string" then
            GameInfo.creator = info.Creator.Name
        end
    end
end)

-- ============================================================
-- REGISTRY (com cache-busting para forçar versão nova)
-- ============================================================
local CACHE_TAG = tostring(os.time())

local Registry = {
    {
        placeId = 2317712696,
        name    = "The Wild West",
        tag     = "TWW HUB · ESP + AIMBOT + RADAR",
        url     = "https://raw.githubusercontent.com/arthurcqr/chinonhub/refs/heads/main/scripts/the_wild_west.lua?v=" .. CACHE_TAG,
        fallbackUrl = "https://cdn.jsdelivr.net/gh/arthurcqr/chinonhub@main/scripts/the_wild_west.lua?v=" .. CACHE_TAG,
    },
}

local function FindEntryByPlaceId(pid)
    for _, e in ipairs(Registry) do
        if e.placeId == pid then return e end
    end
    return nil
end
local CurrentEntry = FindEntryByPlaceId(GameInfo.placeId)

-- ============================================================
-- LOADER
-- ============================================================
local loadedScripts = {}
local loadingInProgress = {}

local function FetchSource(url)
    local ok, body = pcall(function() return game:HttpGet(url, true) end)
    if not ok then return nil, "HTTP: " .. tostring(body) end
    if type(body) ~= "string" or #body < 50 then return nil, "resposta inválida ou curta" end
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
    return nil, "loadstring/load indisponível"
end

local function KillEntry(pid)
    if _G._ChinonKill and type(_G._ChinonKill[pid]) == "function" then
        pcall(_G._ChinonKill[pid])
    end
    loadedScripts[pid] = nil
end

local function RunScriptFor(entry, silent)
    if not entry then
        if not silent then print("[CHINON HUB] entry inválida") end
        return false, "entry inválida"
    end
    local pid = entry.placeId
    if loadedScripts[pid] then
        if not silent then print("[CHINON HUB] já carregado: " .. entry.name) end
        return false, "já carregado"
    end
    if loadingInProgress[pid] then
        return false, "carregando"
    end
    loadingInProgress[pid] = true

    local body, err = FetchSource(entry.url)
    if not body and entry.fallbackUrl then
        body, err = FetchSource(entry.fallbackUrl)
    end
    if not body then
        loadingInProgress[pid] = nil
        print("[CHINON HUB] download falhou (" .. entry.name .. "): " .. tostring(err))
        return false, err
    end

    local fn, cerr = Compile(body, entry.name .. "_script")
    if not fn then
        loadingInProgress[pid] = nil
        print("[CHINON HUB] compilação falhou (" .. entry.name .. "): " .. tostring(cerr))
        return false, cerr
    end

    local ok, rerr = pcall(fn)
    loadingInProgress[pid] = nil
    if not ok then
        print("[CHINON HUB] runtime falhou (" .. entry.name .. "): " .. tostring(rerr))
        return false, rerr
    end

    loadedScripts[pid] = { fn = fn, body = body }
    print("[CHINON HUB] script carregado: " .. entry.name .. " (" .. tostring(pid) .. ")")
    return true
end

-- ============================================================
-- TEMA / UI HELPERS
-- ============================================================
local Theme = {
    bg         = Color3.fromRGB(12, 12, 15),
    panel      = Color3.fromRGB(20, 20, 24),
    panel2     = Color3.fromRGB(26, 26, 32),
    card       = Color3.fromRGB(24, 24, 29),
    border     = Color3.fromRGB(44, 44, 54),
    text       = Color3.fromRGB(238, 238, 242),
    textDim    = Color3.fromRGB(160, 160, 175),
    textMute   = Color3.fromRGB(105, 105, 120),
    accent     = Color3.fromRGB(255, 90, 31),
    accentDim  = Color3.fromRGB(180, 60, 20),
    green      = Color3.fromRGB(50, 200, 110),
    red        = Color3.fromRGB(220, 60, 60),
    chip       = Color3.fromRGB(36, 36, 44),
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

local Main = New("Frame", {
    Name = "Main",
    Size = UDim2.new(0, 720, 0, 480),
    Position = UDim2.new(0.5, -360, 0.5, -240),
    BackgroundColor3 = Theme.bg,
    BorderSizePixel = 0,
    Active = true,
    Draggable = true,
}, Gui)
Corner(Main, 12); Stroke(Main, Color3.fromRGB(50, 50, 60), 1)

local TopBar = New("Frame", { Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1, Parent = Main })
New("Frame", {
    Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1),
    BackgroundColor3 = Color3.fromRGB(36, 36, 44), BorderSizePixel = 0, Parent = TopBar,
})

local LogoBox = New("Frame", {
    Size = UDim2.new(0, 46, 0, 46), Position = UDim2.new(0, 14, 0, 9),
    BackgroundColor3 = Color3.fromRGB(38, 18, 12), BorderSizePixel = 0, Parent = TopBar,
})
Corner(LogoBox, 10); Stroke(LogoBox, Theme.accent, 1.5)
New("TextLabel", {
    Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
    Text = "C", TextColor3 = Theme.accent,
    Font = Enum.Font.GothamBlack, TextSize = 26, Parent = LogoBox,
})

New("TextLabel", {
    Size = UDim2.new(0, 300, 0, 26), Position = UDim2.new(0.5, -150, 0, 12),
    BackgroundTransparency = 1, Text = "CHINON HUB",
    TextColor3 = Theme.text, Font = Enum.Font.GothamBlack, TextSize = 22, Parent = TopBar,
})
New("TextLabel", {
    Size = UDim2.new(0, 360, 0, 16), Position = UDim2.new(0.5, -180, 0, 38),
    BackgroundTransparency = 1,
    Text = "MULTI-GAME LOADER  ·  " .. string.upper(EXEC_NAME),
    TextColor3 = Theme.accentDim, Font = Enum.Font.GothamBold, TextSize = 11, Parent = TopBar,
})

local KillHubBtn = New("TextButton", {
    Size = UDim2.new(0, 78, 0, 34), Position = UDim2.new(1, -168, 0, 15),
    BackgroundColor3 = Theme.red, Text = "KILL",
    TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 12,
    AutoButtonColor = false, Parent = TopBar,
})
Corner(KillHubBtn, 8); Stroke(KillHubBtn, Color3.fromRGB(255, 100, 100), 1)

local MinBtn = New("TextButton", {
    Size = UDim2.new(0, 34, 0, 34), Position = UDim2.new(1, -84, 0, 15),
    BackgroundColor3 = Theme.chip, Text = "—",
    TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 16,
    AutoButtonColor = false, Parent = TopBar,
})
Corner(MinBtn, 8); Stroke(MinBtn, Theme.border, 1)

local CloseBtn = New("TextButton", {
    Size = UDim2.new(0, 34, 0, 34), Position = UDim2.new(1, -44, 0, 15),
    BackgroundColor3 = Theme.accentDim, Text = "×",
    TextColor3 = Theme.text, Font = Enum.Font.GothamBlack, TextSize = 18,
    AutoButtonColor = false, Parent = TopBar,
})
Corner(CloseBtn, 8); Stroke(CloseBtn, Theme.accent, 1)

local Sidebar = New("Frame", {
    Size = UDim2.new(0, 180, 1, -64), Position = UDim2.new(0, 0, 0, 64),
    BackgroundColor3 = Theme.panel, BorderSizePixel = 0, Parent = Main,
})
New("Frame", {
    Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0),
    BackgroundColor3 = Color3.fromRGB(36, 36, 44), BorderSizePixel = 0, Parent = Sidebar,
})

local SideList = New("Frame", {
    Size = UDim2.new(1, -20, 1, -20), Position = UDim2.new(0, 10, 0, 10),
    BackgroundTransparency = 1, Parent = Sidebar,
})
New("UIListLayout", {
    Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = SideList,
})

local Content = New("Frame", {
    Size = UDim2.new(1, -180, 1, -64), Position = UDim2.new(0, 180, 0, 64),
    BackgroundColor3 = Theme.bg, BorderSizePixel = 0, Parent = Main,
})

local Pages, TabButtons = {}, {}

local function SelectTab(key)
    for k, t in pairs(Pages) do
        t.page.Visible = (k == key)
        if t.bar then t.bar.Visible = (k == key) end
    end
    for k, btn in pairs(TabButtons) do
        if k == key then
            btn.BackgroundColor3 = Color3.fromRGB(44, 24, 16)
            btn.TextColor3 = Theme.accent
        else
            btn.BackgroundColor3 = Theme.panel2
            btn.TextColor3 = Theme.text
        end
    end
end

local function MakeTab(name, key, order, builder)
    local btn = New("TextButton", {
        Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Theme.panel2,
        Text = "   " .. name, TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 13,
        AutoButtonColor = false, LayoutOrder = order, Parent = SideList,
    })
    Corner(btn, 8)
    local bar = New("Frame", {
        Size = UDim2.new(0, 3, 0, 22), Position = UDim2.new(0, 4, 0.5, -11),
        BackgroundColor3 = Theme.accent, BorderSizePixel = 0, Visible = false, Parent = btn,
    })
    Corner(bar, 2)
    local page = New("Frame", {
        Size = UDim2.new(1, -28, 1, -20), Position = UDim2.new(0, 14, 0, 10),
        BackgroundTransparency = 1, Visible = false, Parent = Content,
    })
    builder(page)
    Pages[key] = { page = page, bar = bar }
    TabButtons[key] = btn
    btn.MouseButton1Click:Connect(function() SelectTab(key) end)
    return btn
end

local function Card(parent, title, y, h)
    local c = New("Frame", {
        Size = UDim2.new(1, 0, 0, h), Position = UDim2.new(0, 0, 0, y),
        BackgroundColor3 = Theme.card, BorderSizePixel = 0, Parent = parent,
    })
    Corner(c, 10); Stroke(c, Theme.border, 1)
    local dot = New("Frame", {
        Size = UDim2.new(0, 6, 0, 6), Position = UDim2.new(0, 14, 0, 16),
        BackgroundColor3 = Theme.accent, BorderSizePixel = 0, Parent = c,
    })
    Corner(dot, 3)
    New("TextLabel", {
        Size = UDim2.new(1, -30, 0, 16), Position = UDim2.new(0, 26, 0, 10),
        BackgroundTransparency = 1, Text = title,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme.textDim, Font = Enum.Font.GothamBold, TextSize = 11, Parent = c,
    })
    return c
end

local function Btn(parent, text, x, y, w, color, onClick)
    local b = New("TextButton", {
        Size = UDim2.new(0, w, 0, 32), Position = UDim2.new(0, x, 0, y),
        BackgroundColor3 = color or Theme.chip, Text = text,
        TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 12,
        AutoButtonColor = false, Parent = parent,
    })
    Corner(b, 7); Stroke(b, Color3.fromRGB(60, 60, 70), 1)
    b.MouseButton1Click:Connect(onClick)
    return b
end

-- ============================================================
-- PÁGINAS
-- ============================================================
local gamesPageRef, statusPageRef

local function BuildGameList()
    local page = gamesPageRef
    if not page then return end
    for _, child in ipairs(page:GetChildren()) do child:Destroy() end

    local totalH = 68 + #Registry * 92
    local listCard = Card(page, "JOGOS REGISTRADOS", 0, totalH)
    local y = 36

    for _, entry in ipairs(Registry) do
        local isCurrent = (entry.placeId == GameInfo.placeId)
        local isLoaded  = (loadedScripts[entry.placeId] ~= nil)
        local isLoading = (loadingInProgress[entry.placeId] == true)

        local row = New("Frame", {
            Size = UDim2.new(1, -28, 0, 84), Position = UDim2.new(0, 14, 0, y),
            BackgroundColor3 = isCurrent and Color3.fromRGB(36, 24, 18) or Theme.panel2,
            BorderSizePixel = 0, Parent = listCard,
        })
        Corner(row, 8)
        Stroke(row, isCurrent and Theme.accent or Theme.border, 1)

        New("TextLabel", {
            Size = UDim2.new(1, -220, 0, 20), Position = UDim2.new(0, 12, 0, 8),
            BackgroundTransparency = 1, Text = entry.name,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = isCurrent and Theme.accent or Theme.text,
            Font = Enum.Font.GothamBold, TextSize = 14, Parent = row,
        })
        New("TextLabel", {
            Size = UDim2.new(1, -220, 0, 16), Position = UDim2.new(0, 12, 0, 28),
            BackgroundTransparency = 1, Text = "PlaceId: " .. tostring(entry.placeId),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Theme.textMute, Font = Enum.Font.Code, TextSize = 11, Parent = row,
        })
        New("TextLabel", {
            Size = UDim2.new(1, -220, 0, 16), Position = UDim2.new(0, 12, 0, 44),
            BackgroundTransparency = 1, Text = entry.tag or "",
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = Theme.textDim, Font = Enum.Font.Gotham, TextSize = 11, Parent = row,
        })

        if isCurrent then
            local tagBg = New("Frame", {
                Size = UDim2.new(0, 64, 0, 20), Position = UDim2.new(0, 12, 0, 60),
                BackgroundColor3 = Theme.accent, BorderSizePixel = 0, Parent = row,
            })
            Corner(tagBg, 6)
            New("TextLabel", {
                Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
                Text = "ATUAL", TextColor3 = Theme.bg,
                Font = Enum.Font.GothamBold, TextSize = 10, Parent = tagBg,
            })
        end

        if isLoaded then
            local tagBg = New("Frame", {
                Size = UDim2.new(0, 80, 0, 20), Position = UDim2.new(0, 82, 0, 60),
                BackgroundColor3 = Theme.green, BorderSizePixel = 0, Parent = row,
            })
            Corner(tagBg, 6)
            New("TextLabel", {
                Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
                Text = "CARREGADO", TextColor3 = Theme.bg,
                Font = Enum.Font.GothamBold, TextSize = 10, Parent = tagBg,
            })
        end

        local btnLabel, btnColor = "Carregar", Theme.accent
        if isLoaded then
            btnLabel, btnColor = "Descarregar", Theme.red
        elseif isLoading then
            btnLabel, btnColor = "Carregando...", Theme.chip
        end

        local btn = New("TextButton", {
            Size = UDim2.new(0, 96, 0, 32),
            Position = UDim2.new(1, -108, 0, 26),
            BackgroundColor3 = btnColor, Text = btnLabel,
            TextColor3 = Theme.text, Font = Enum.Font.GothamBold, TextSize = 12,
            AutoButtonColor = false, Parent = row,
        })
        Corner(btn, 7); Stroke(btn, Color3.fromRGB(60, 60, 70), 1)

        btn.MouseButton1Click:Connect(function()
            if isLoading then return end
            if isLoaded then
                KillEntry(entry.placeId)
                BuildGameList()
                return
            end
            local ok = RunScriptFor(entry, false)
            if ok then
                if isCurrent then
                    SetHidden(true)
                    if _G._ChinonTWW_OpenMenu then pcall(_G._ChinonTWW_OpenMenu) end
                end
            end
            BuildGameList()
        end)

        y = y + 92
    end
end

MakeTab("JOGOS", "games", 1, function(page)
    gamesPageRef = page
end)

MakeTab("STATUS", "status", 2, function(page)
    statusPageRef = page
    local c = Card(page, "INFORMACOES DO JOGO ATUAL", 0, 140)
    New("TextLabel", {
        Size = UDim2.new(1, -28, 0, 20), Position = UDim2.new(0, 14, 0, 36),
        BackgroundTransparency = 1, Text = "PlaceId: " .. tostring(GameInfo.placeId),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme.text, Font = Enum.Font.Code, TextSize = 13, Parent = c,
    })
    New("TextLabel", {
        Size = UDim2.new(1, -28, 0, 20), Position = UDim2.new(0, 14, 0, 60),
        BackgroundTransparency = 1, Text = "PlaceName: " .. tostring(GameInfo.name),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme.text, Font = Enum.Font.Code, TextSize = 13, Parent = c,
    })
    New("TextLabel", {
        Size = UDim2.new(1, -28, 0, 20), Position = UDim2.new(0, 14, 0, 84),
        BackgroundTransparency = 1, Text = "Creator: " .. tostring(GameInfo.creator),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme.textDim, Font = Enum.Font.Code, TextSize = 12, Parent = c,
    })
    New("TextLabel", {
        Size = UDim2.new(1, -28, 0, 20), Position = UDim2.new(0, 14, 0, 108),
        BackgroundTransparency = 1,
        Text = "Modulo: " .. (CurrentEntry and CurrentEntry.name or "Nenhum registrado"),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = Theme.accent, Font = Enum.Font.GothamBold, TextSize = 12, Parent = c,
    })

    local c2 = Card(page, "ACOES", 152, 132)
    Btn(c2, "Carregar modulo atual", 14, 40, 180, Theme.accent, function()
        if CurrentEntry then
            local ok = RunScriptFor(CurrentEntry, false)
            if ok then
                SetHidden(true)
                if _G._ChinonTWW_OpenMenu then pcall(_G._ChinonTWW_OpenMenu) end
            end
            BuildGameList()
        else
            print("[CHINON HUB] nenhum modulo registrado para " .. tostring(GameInfo.placeId))
        end
    end)
    Btn(c2, "Abrir menu do jogo", 204, 40, 160, Theme.green, function()
        if _G._ChinonTWW_OpenMenu then
            pcall(_G._ChinonTWW_OpenMenu)
            SetHidden(true)
        else
            print("[CHINON HUB] modulo do jogo nao esta carregado.")
        end
    end)
    Btn(c2, "Kill tudo", 14, 84, 120, Theme.red, function()
        KillHub()
    end)
    Btn(c2, "Recarregar lista", 144, 84, 140, Theme.chip, function()
        BuildGameList()
    end)
end)

SelectTab("games")
BuildGameList()

-- ============================================================
-- FLOATING + HIDE/SHOW
-- ============================================================
local Floating = New("TextButton", {
    Name = "ChinonFloating",
    Size = UDim2.new(0, 128, 0, 40),
    Position = UDim2.new(0, 420, 0, 40),
    BackgroundColor3 = Theme.bg,
    Text = "CHINON HUB",
    TextColor3 = Theme.accent,
    Font = Enum.Font.GothamBlack,
    TextSize = 12,
    Visible = false,
    Active = true,
    Draggable = true,
    Parent = Gui,
})
Corner(Floating, 10); Stroke(Floating, Theme.accent, 1.5)

local hidden = false
local SetHidden
SetHidden = function(v)
    hidden = v
    Main.Visible = not v
    Floating.Visible = v
end

MinBtn.MouseButton1Click:Connect(function()
    SetHidden(true)
end)
Floating.MouseButton1Click:Connect(function()
    SetHidden(false)
end)

UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.RightControl then
        SetHidden(not hidden)
    end
end)

-- ============================================================
-- KILL HUB
-- ============================================================
local function KillHub()
    for pid, _ in pairs(loadedScripts) do
        if _G._ChinonKill and type(_G._ChinonKill[pid]) == "function" then
            pcall(_G._ChinonKill[pid])
        end
    end
    loadedScripts = {}
    loadingInProgress = {}
    _G._ChinonMainHub = nil
    _G._ChinonKill = {}
    pcall(function() Gui:Destroy() end)
    print("[CHINON HUB] kill hub executado.")
end

CloseBtn.MouseButton1Click:Connect(KillHub)
KillHubBtn.MouseButton1Click:Connect(KillHub)

_G._ChinonMainHub = {
    Registry = Registry,
    RunScriptFor = RunScriptFor,
    BuildGameList = BuildGameList,
    KillHub = KillHub,
    SetHidden = SetHidden,
    GameInfo = GameInfo,
    loadedScripts = loadedScripts,
}

-- ============================================================
-- BANNER + AUTOLOAD
-- ============================================================
local function PrintBanner()
    local line = string.rep("=", 45)
    print(table.concat({
        "",
        line,
        "                           CHINON HUB",
        "              PlaceID:    " .. tostring(GameInfo.placeId),
        "              PlaceName:  " .. tostring(GameInfo.name),
        "              Creator:    " .. tostring(GameInfo.creator),
        "              Executor:   " .. EXEC_NAME,
        "              Loaded:     Successfull",
        line,
        "",
    }, "\n"))
end

PrintBanner()

if CurrentEntry then
    print("[CHINON HUB] game detectado: " .. CurrentEntry.name .. " — carregando automatico")
    local ok = RunScriptFor(CurrentEntry, true)
    BuildGameList()
    if ok then
        SetHidden(true)
        if _G._ChinonTWW_OpenMenu then pcall(_G._ChinonTWW_OpenMenu) end
    end
else
    print("[CHINON HUB] nenhum script registrado para PlaceId " .. tostring(GameInfo.placeId))
end
