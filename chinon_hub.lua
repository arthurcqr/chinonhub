-- language: Lua, file: chinon_hub.lua, target: Roblox executores (Xeno, Velocity, Solara, Potassium, Wave, Delta, Arceus)
-- CHINON HUB v6 — sintaxe Luau limpa, loop O(1), cache de alvo, UI throttled, i18n live.

local Players    = game:GetService("Players")
local RS         = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS        = game:GetService("UserInputService")
local TweenSvc   = game:GetService("TweenService")
local HttpSvc    = game:GetService("HttpService")
local MktSvc     = game:GetService("MarketplaceService")

local LP = Players.LocalPlayer

-- ============================================================
-- EXECUTOR DETECTION
-- ============================================================
local function IdentifyExec()
    if type(identifyexecutor) == "function" then
        local ok, n = pcall(identifyexecutor)
        if ok and type(n) == "string" then return n end
    end
    return "Unknown"
end
local EXEC_NAME = IdentifyExec()
local EXEC_LOW  = string.lower(EXEC_NAME)

local Cap = {
    hooksignal      = type(hooksignal) == "function",
    hookfunction    = type(hookfunction) == "function",
    restorefunction = type(restorefunction) == "function",
    getconnections  = type(getconnections) == "function",
    writefile       = type(writefile) == "function",
    readfile        = type(readfile) == "function",
    isfile          = type(isfile) == "function",
    delfile         = type(delfile) == "function",
    setclipboard    = type(setclipboard) == "function",
    getclipboard    = type(getclipboard) == "function",
}

local FS_OK = false
if Cap.writefile and Cap.readfile and Cap.isfile then
    local tp = "chinon_fs.tmp"
    local ok = pcall(writefile, tp, "1")
    if ok and isfile(tp) then
        local ok2, d = pcall(readfile, tp)
        if ok2 and d == "1" then FS_OK = true end
        if Cap.delfile then pcall(delfile, tp) end
    end
end

-- ============================================================
-- GAME DETECTION
-- ============================================================
local GameInfo = { placeId = game.PlaceId, name = "Unknown", creator = "Unknown" }
pcall(function()
    local ok, info = pcall(function() return MktSvc:GetProductInfo(game.PlaceId) end)
    if ok and info then
        GameInfo.name = info.Name or "Unknown"
        if info.Creator then GameInfo.creator = info.Creator.Name or "Unknown" end
    end
end)

-- ============================================================
-- BANNER
-- ============================================================
local function PrintBanner(loaded, errMsg)
    local line = string.rep("=", 45)
    local status
    if loaded then
        status = "Successfull"
    else
        status = "Error: " .. tostring(errMsg or "unknown")
    end
    local out = {
        "",
        line,
        "                           CHINON HUB",
        "",
        "              PlaceID:    " .. tostring(GameInfo.placeId),
        "              PlaceName:  " .. tostring(GameInfo.name),
        "              Creator:    " .. tostring(GameInfo.creator),
        "              Executor:   " .. EXEC_NAME .. "  (hook: " .. tostring(_G._ChinonHookMode or "pending") .. ")",
        "              FS:         " .. (FS_OK and "OK" or "unavailable"),
        "              Loaded:     " .. status,
        line,
        "",
    }
    print(table.concat(out, "\n"))
end

-- ============================================================
-- i18n
-- ============================================================
local Lang = "pt"
local I18N = {
    pt = {
        title="CHINON HUB", subtitle="DANO · PRIVADO",
        tabs={ combat="Combate", interface="Interface", save="Salvar", history="Histórico" },
        target="ALVO ATUAL", id="ID", name="Nome", hp="Vida",
        dmg_ctrl="CONTROLE DE DANO", enable_ov="Ativar override",
        enable_ov_desc="Liga ou desliga o controle de dano",
        mult="Multiplicador", fixed_ov="OVERRIDE FIXO (amount exato)",
        fixed_ov_ph="vazio = usa multiplicador (ex: 9999)",
        toggle_sec="TOGGLE / MINIMIZAR", float_btn="Botão flutuante ao minimizar",
        float_btn_desc="Mostra um botão na tela para reabrir o hub",
        keybind="Keybind mostrar/esconder", keybind_desc="Clique e pressione a tecla desejada",
        exec_sec="EXECUTOR / CAPACIDADES",
        persist_sec="PERSISTÊNCIA", autoload="Autoload no boot",
        autoload_desc="Carrega o save automaticamente ao iniciar",
        save_now="Salvar agora", load_now="Carregar agora",
        del_save="Del Save", del_auto="Del Autoload",
        history_sec="ÚLTIMOS EVENTOS",
        game_sec="JOGO ATUAL", lang_sec="IDIOMA",
        lang_pt="Português", lang_en="English", lang_es="Español",
        killed="killed.",
    },
    en = {
        title="CHINON HUB", subtitle="DAMAGE · PRIVATE",
        tabs={ combat="Combat", interface="Interface", save="Save", history="History" },
        target="CURRENT TARGET", id="ID", name="Name", hp="Health",
        dmg_ctrl="DAMAGE CONTROL", enable_ov="Enable override",
        enable_ov_desc="Turns damage control on or off",
        mult="Multiplier", fixed_ov="FIXED OVERRIDE (exact amount)",
        fixed_ov_ph="empty = use multiplier (e.g. 9999)",
        toggle_sec="TOGGLE / MINIMIZE", float_btn="Floating button on minimize",
        float_btn_desc="Shows an on-screen button to reopen the hub",
        keybind="Show/hide keybind", keybind_desc="Click and press desired key",
        exec_sec="EXECUTOR / CAPABILITIES",
        persist_sec="PERSISTENCE", autoload="Autoload on boot",
        autoload_desc="Automatically loads save on startup",
        save_now="Save now", load_now="Load now",
        del_save="Del Save", del_auto="Del Autoload",
        history_sec="LAST EVENTS",
        game_sec="CURRENT GAME", lang_sec="LANGUAGE",
        lang_pt="Português", lang_en="English", lang_es="Español",
        killed="killed.",
    },
    es = {
        title="CHINON HUB", subtitle="DAÑO · PRIVADO",
        tabs={ combat="Combate", interface="Interfaz", save="Guardar", history="Historial" },
        target="OBJETIVO ACTUAL", id="ID", name="Nombre", hp="Vida",
        dmg_ctrl="CONTROL DE DAÑO", enable_ov="Activar override",
        enable_ov_desc="Activa o desactiva el control de daño",
        mult="Multiplicador", fixed_ov="OVERRIDE FIJO (cantidad exacta)",
        fixed_ov_ph="vacío = usa multiplicador (ej: 9999)",
        toggle_sec="TOGGLE / MINIMIZAR", float_btn="Botón flotante al minimizar",
        float_btn_desc="Muestra un botón en pantalla para reabrir el hub",
        keybind="Keybind mostrar/ocultar", keybind_desc="Haz clic y presiona la tecla",
        exec_sec="EXECUTOR / CAPACIDADES",
        persist_sec="PERSISTENCIA", autoload="Autoload al iniciar",
        autoload_desc="Carga el guardado automáticamente al iniciar",
        save_now="Guardar ahora", load_now="Cargar ahora",
        del_save="Del Save", del_auto="Del Autoload",
        history_sec="ÚLTIMOS EVENTOS",
        game_sec="JUEGO ACTUAL", lang_sec="IDIOMA",
        lang_pt="Português", lang_en="English", lang_es="Español",
        killed="killed.",
    },
}
local function T(k)
    local t = I18N[Lang] or I18N.pt
    return t[k] or k
end

-- ============================================================
-- STATE + FS
-- ============================================================
local CONFIG_FILE   = "chinonhub_config.json"
local AUTOLOAD_FILE = "chinonhub_autoload.json"
local VERSION       = 6

local State = {
    damageMult=1.0, overrideAmt=nil, enabled=true,
    sliderMin=0.1, sliderMax=50.0,
    toggleMinEnabled=true,
    toggleKey=Enum.KeyCode.RightControl.Name,
    toggleBtnPos={ x=420, y=40 },
    lang="pt",
    lastTarget=nil, history={},
}

local function Serialize()
    local d = {
        version=VERSION, damageMult=State.damageMult, overrideAmt=State.overrideAmt,
        enabled=State.enabled, sliderMin=State.sliderMin, sliderMax=State.sliderMax,
        toggleMinEnabled=State.toggleMinEnabled, toggleKey=State.toggleKey,
        toggleBtnPos=State.toggleBtnPos, lang=State.lang,
    }
    local ok, enc = pcall(HttpSvc.JSONEncode, HttpSvc, d)
    if ok then return enc end
    return nil
end

local function ApplyLoaded(data)
    if type(data) ~= "table" then return false end
    State.damageMult = tonumber(data.damageMult) or State.damageMult
    State.overrideAmt = tonumber(data.overrideAmt)
    State.enabled = (data.enabled ~= false)
    State.sliderMin = tonumber(data.sliderMin) or State.sliderMin
    State.sliderMax = tonumber(data.sliderMax) or State.sliderMax
    State.toggleMinEnabled = (data.toggleMinEnabled ~= false)
    if type(data.toggleKey) == "string" then State.toggleKey = data.toggleKey end
    if type(data.toggleBtnPos) == "table" then
        State.toggleBtnPos = { x=tonumber(data.toggleBtnPos.x) or 420, y=tonumber(data.toggleBtnPos.y) or 40 }
    end
    if type(data.lang) == "string" and I18N[data.lang] then
        State.lang = data.lang
        Lang = data.lang
    end
    if _G._ChinonHub_SyncUI then _G._ChinonHub_SyncUI() end
    return true
end

local function SaveCfg()
    local j = Serialize()
    if not j then return false end
    if not FS_OK then
        if Cap.setclipboard then pcall(setclipboard, j) end
        return false
    end
    return pcall(writefile, CONFIG_FILE, j)
end

local function LoadCfg()
    if not FS_OK then
        if Cap.getclipboard then
            local ok, j = pcall(getclipboard)
            if ok and type(j) == "string" then
                local ok2, d = pcall(HttpSvc.JSONDecode, HttpSvc, j)
                if ok2 then return ApplyLoaded(d) end
            end
        end
        return false
    end
    if not isfile(CONFIG_FILE) then return false end
    local ok, j = pcall(readfile, CONFIG_FILE)
    if not ok then return false end
    local ok2, d = pcall(HttpSvc.JSONDecode, HttpSvc, j)
    if ok2 then return ApplyLoaded(d) end
    return false
end

local function SetAuto(on)
    local j = HttpSvc:JSONEncode({ version=VERSION, autoload=(on == true) })
    if FS_OK then pcall(writefile, AUTOLOAD_FILE, j) end
end

local function GetAuto()
    if not FS_OK or not isfile(AUTOLOAD_FILE) then return false end
    local ok, j = pcall(readfile, AUTOLOAD_FILE)
    if not ok then return false end
    local ok2, d = pcall(HttpSvc.JSONDecode, HttpSvc, j)
    if ok2 and type(d) == "table" and d.autoload == true then return true end
    return false
end

local function DelAuto()
    if FS_OK and isfile(AUTOLOAD_FILE) then
        if Cap.delfile then pcall(delfile, AUTOLOAD_FILE) else pcall(writefile, AUTOLOAD_FILE, "") end
    end
end
local function DelSave()
    if FS_OK and isfile(CONFIG_FILE) then
        if Cap.delfile then pcall(delfile, CONFIG_FILE) else pcall(writefile, CONFIG_FILE, "") end
    end
end

-- ============================================================
-- HOOK (fechado corretamente, sem ternário, sem bug de parênteses)
-- ============================================================
local CombatFx = RS:WaitForChild("Remotes"):WaitForChild("CombatFx")
local connections = {}
local hookedFns = {}
local hookMode = "passive"

local function ProcessPayload(payload)
    if type(payload) ~= "table" or not State.enabled then return payload end
    local amount = tonumber(payload.amount) or 0
    local newAmount = State.overrideAmt or (amount * State.damageMult)
    local entry = {
        sourceId = payload.sourceId,
        targetId = payload.targetId,
        original = amount,
        applied  = newAmount,
        skill    = payload.skill,
        element  = payload.element,
        kind     = payload.kind,
        crit     = payload.crit,
        time     = os.time(),
    }
    table.insert(State.history, 1, entry)
    if #State.history > 20 then table.remove(State.history) end
    State.lastTarget = entry
    if _G._ChinonHub_Update then _G._ChinonHub_Update(entry) end
    payload.amount = newAmount
    return payload
end

local function TryHookSignal()
    if not Cap.hooksignal then return false end
    local skip = string.find(EXEC_LOW, "velocity") ~= nil
    if skip then return false end
    local ok = pcall(function()
        hooksignal(CombatFx.OnClientEvent, function(...)
            local a = {...}
            for i = 1, #a do
                local v = a[i]
                if type(v) == "table" and v.amount ~= nil then
                    a[i] = ProcessPayload(v)
                end
            end
            return unpack(a)
        end)
    end)
    if ok then
        hookMode = "hooksignal"
        return true
    end
    return false
end

local function TryHookFunction()
    if not (Cap.getconnections and Cap.hookfunction) then return false end
    local ok = pcall(function()
        local conns = getconnections(CombatFx.OnClientEvent)
        if type(conns) ~= "table" then return end
        for _, c in ipairs(conns) do
            if c.Function then
                local orig = c.Function
                local wrapped = function(...)
                    local a = {...}
                    for i = 1, #a do
                        local v = a[i]
                        if type(v) == "table" and v.amount ~= nil then
                            a[i] = ProcessPayload(v)
                        end
                    end
                    return orig(unpack(a))
                end
                hookfunction(orig, wrapped)
                table.insert(hookedFns, orig)
                hookMode = "hookfunction"
            end
        end
    end)
    if ok and hookMode == "hookfunction" then return true end
    return false
end

local hooked = TryHookSignal()
if not hooked then hooked = TryHookFunction() end

local recConn = CombatFx.OnClientEvent:Connect(function(payload)
    if type(payload) == "table" and payload.amount ~= nil and hookMode == "passive" then
        ProcessPayload(payload)
    end
end)
table.insert(connections, recConn)
_G._ChinonHookMode = hookMode

-- ============================================================
-- THEME + HELPERS
-- ============================================================
local Theme = {
    bg=Color3.fromRGB(14,14,16), panel=Color3.fromRGB(20,20,23), panel2=Color3.fromRGB(26,26,30),
    card=Color3.fromRGB(24,24,28), cardStroke=Color3.fromRGB(44,44,52),
    text=Color3.fromRGB(238,238,242), textDim=Color3.fromRGB(150,150,160),
    textMute=Color3.fromRGB(105,105,115), accent=Color3.fromRGB(220,40,48),
    accentDim=Color3.fromRGB(120,24,28), green=Color3.fromRGB(38,180,100),
    red=Color3.fromRGB(200,50,55), chip=Color3.fromRGB(36,36,42),
}

local function New(i, p, par)
    local o = Instance.new(i)
    for k, v in pairs(p or {}) do o[k] = v end
    if par then o.Parent = par end
    return o
end
local function Corner(o, r) return New("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) end
local function Stroke(o, c, t) return New("UIStroke", { Color = c or Theme.cardStroke, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o) end
local function Pad(o, p) return New("UIPadding", { PaddingTop = UDim.new(0, p), PaddingBottom = UDim.new(0, p), PaddingLeft = UDim.new(0, p), PaddingRight = UDim.new(0, p) }, o) end

-- ============================================================
-- GUI
-- ============================================================
local Gui = New("ScreenGui", { Name="ChinonHub", ResetOnSpawn=false, ZIndexBehavior=Enum.ZIndexBehavior.Sibling, IgnoreGuiInset=true }, LP:WaitForChild("PlayerGui"))

local W, H = 720, 480
local Main = New("Frame", { Name="Main", Size=UDim2.new(0,W,0,H), Position=UDim2.new(0.5,-W/2,0.5,-H/2), BackgroundColor3=Theme.bg, BorderSizePixel=0, Active=true, Draggable=true }, Gui)
Corner(Main,12); Stroke(Main,Color3.fromRGB(40,40,48),1)

local TopBar = New("Frame", { Size=UDim2.new(1,0,0,64), BackgroundTransparency=1, Parent=Main })
New("Frame", { Size=UDim2.new(1,0,0,1), Position=UDim2.new(0,0,1,-1), BackgroundColor3=Color3.fromRGB(34,34,40), BorderSizePixel=0, Parent=TopBar })

local LogoBox = New("Frame", { Size=UDim2.new(0,46,0,46), Position=UDim2.new(0,14,0,9), BackgroundColor3=Color3.fromRGB(34,12,14), BorderSizePixel=0, Parent=TopBar })
Corner(LogoBox,10); Stroke(LogoBox,Theme.accent,1.5)
New("TextLabel", { Size=UDim2.new(1,0,1,0), BackgroundTransparency=1, Text="C", TextColor3=Theme.accent, Font=Enum.Font.GothamBlack, TextSize=26, Parent=LogoBox })

New("TextLabel", { Size=UDim2.new(0,300,0,26), Position=UDim2.new(0.5,-150,0,12), BackgroundTransparency=1, Text=T("title"), TextColor3=Theme.text, Font=Enum.Font.GothamBlack, TextSize=22, Parent=TopBar })
New("TextLabel", { Size=UDim2.new(0,300,0,16), Position=UDim2.new(0.5,-150,0,38), BackgroundTransparency=1, Text=T("subtitle").."  ·  "..string.upper(EXEC_NAME), TextColor3=Theme.accentDim, Font=Enum.Font.GothamBold, TextSize=11, Parent=TopBar })

local MinBtn = New("TextButton", { Size=UDim2.new(0,34,0,34), Position=UDim2.new(1,-84,0,15), BackgroundColor3=Theme.chip, Text="—", TextColor3=Theme.text, Font=Enum.Font.GothamBold, TextSize=16, AutoButtonColor=false, Parent=TopBar })
Corner(MinBtn,8); Stroke(MinBtn,Theme.cardStroke,1)
local CloseBtn = New("TextButton", { Size=UDim2.new(0,34,0,34), Position=UDim2.new(1,-44,0,15), BackgroundColor3=Theme.accentDim, Text="×", TextColor3=Theme.text, Font=Enum.Font.GothamBlack, TextSize=18, AutoButtonColor=false, Parent=TopBar })
Corner(CloseBtn,8); Stroke(CloseBtn,Theme.accent,1)

local Sidebar = New("Frame", { Size=UDim2.new(0,170,1,-64), Position=UDim2.new(0,0,0,64), BackgroundColor3=Theme.panel, BorderSizePixel=0, Parent=Main })
New("Frame", { Size=UDim2.new(0,1,1,0), Position=UDim2.new(1,-1,0,0), BackgroundColor3=Color3.fromRGB(34,34,40), BorderSizePixel=0, Parent=Sidebar })

local TabList = New("Frame", { Size=UDim2.new(1,-20,1,-20), Position=UDim2.new(0,10,0,10), BackgroundTransparency=1, Parent=Sidebar })
New("UIListLayout", { Padding=UDim.new(0,4), SortOrder=Enum.SortOrder.LayoutOrder, Parent=TabList })

local Content = New("Frame", { Size=UDim2.new(1,-170,1,-64), Position=UDim2.new(0,170,0,64), BackgroundColor3=Theme.bg, BorderSizePixel=0, Parent=Main })
local Pages = {}
local currentTab = nil

local function SelectTab(name)
    for k, t in pairs(Pages) do
        local isCur = (k == name)
        t.page.Visible = isCur
        t.bar.Visible = isCur
        if isCur then
            t.btn.BackgroundColor3 = Color3.fromRGB(38,26,28)
            t.btn.TextColor3 = Theme.accent
        else
            t.btn.BackgroundColor3 = Theme.panel2
            t.btn.TextColor3 = Theme.text
        end
    end
    currentTab = name
end

local function MakeTab(name, order, builder)
    local btn = New("TextButton", { Size=UDim2.new(1,0,0,38), BackgroundColor3=Theme.panel2, Text="   "..name, TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.text, Font=Enum.Font.GothamBold, TextSize=13, AutoButtonColor=false, LayoutOrder=order, Parent=TabList })
    Corner(btn,8)
    local bar = New("Frame", { Size=UDim2.new(0,3,0,20), Position=UDim2.new(0,4,0.5,-10), BackgroundColor3=Theme.accent, BorderSizePixel=0, Visible=false, Parent=btn })
    Corner(bar,2)
    local page = New("Frame", { Size=UDim2.new(1,-28,1,-20), Position=UDim2.new(0,14,0,10), BackgroundTransparency=1, Visible=false, Parent=Content })
    builder(page)
    Pages[name] = { btn=btn, page=page, bar=bar }
    btn.MouseButton1Click:Connect(function() SelectTab(name) end)
    return btn
end

local function Card(parent, title, y, h)
    local c = New("Frame", { Size=UDim2.new(1,0,0,h), Position=UDim2.new(0,0,0,y), BackgroundColor3=Theme.card, BorderSizePixel=0, Parent=parent })
    Corner(c,10); Stroke(c,Theme.cardStroke,1)
    local dot = New("Frame", { Size=UDim2.new(0,6,0,6), Position=UDim2.new(0,14,0,16), BackgroundColor3=Theme.accent, BorderSizePixel=0, Parent=c })
    Corner(dot,3)
    New("TextLabel", { Size=UDim2.new(1,-30,0,16), Position=UDim2.new(0,26,0,10), BackgroundTransparency=1, Text=title, TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.textDim, Font=Enum.Font.GothamBold, TextSize=11, Parent=c })
    return c
end

local function Row(parent, y, h)
    return New("Frame", { Size=UDim2.new(1,-28,0,h or 44), Position=UDim2.new(0,14,0,y), BackgroundTransparency=1, Parent=parent })
end

local function Switch(parent, state, onChange)
    local track = New("Frame", { Size=UDim2.new(0,40,0,22), BackgroundColor3=Theme.accent, BorderSizePixel=0, Parent=parent })
    if not state then track.BackgroundColor3 = Color3.fromRGB(60,60,68) end
    Corner(track,11)
    local knobPos = UDim2.new(0,2,0,2)
    if state then knobPos = UDim2.new(0,21,0,2) end
    local knob = New("Frame", { Size=UDim2.new(0,18,0,18), Position=knobPos, BackgroundColor3=Color3.fromRGB(240,240,245), BorderSizePixel=0, Parent=track })
    Corner(knob,9)
    local on = state
    local btn = New("TextButton", { Size=UDim2.new(1,0,1,0), BackgroundTransparency=1, Text="", Parent=track })
    local function apply()
        local col = Color3.fromRGB(60,60,68)
        if on then col = Theme.accent end
        TweenSvc:Create(track, TweenInfo.new(0.15), { BackgroundColor3 = col }):Play()
        local kp = UDim2.new(0,2,0,2)
        if on then kp = UDim2.new(0,21,0,2) end
        TweenSvc:Create(knob, TweenInfo.new(0.15), { Position = kp }):Play()
        if onChange then onChange(on) end
    end
    btn.MouseButton1Click:Connect(function() on = not on; apply() end)
    return {
        track = track,
        set = function(v) on = v; apply() end,
        get = function() return on end,
    }
end

local function Slider(parent, min, max, value, onChange)
    local track = New("Frame", { Size=UDim2.new(1,0,0,6), BackgroundColor3=Color3.fromRGB(42,42,50), BorderSizePixel=0, Parent=parent })
    Corner(track,3)
    local fill = New("Frame", { Size=UDim2.new(0,0,1,0), BackgroundColor3=Theme.accent, BorderSizePixel=0, Parent=track })
    Corner(fill,3)
    local knob = New("Frame", { Size=UDim2.new(0,14,0,14), Position=UDim2.new(0,-7,0.5,-7), BackgroundColor3=Color3.fromRGB(245,245,250), BorderSizePixel=0, Parent=track })
    Corner(knob,7)
    local val = value
    local function paint()
        local a = math.clamp((val - min) / (max - min), 0, 1)
        fill.Size = UDim2.new(a,0,1,0)
        knob.Position = UDim2.new(a,-7,0.5,-7)
    end
    paint()
    local drag = false
    track.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then drag = true end
    end)
    UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then drag = false end
    end)
    UIS.InputChanged:Connect(function(i)
        if drag and i.UserInputType == Enum.UserInputType.MouseMovement then
            local rel = i.Position.X - track.AbsolutePosition.X
            local a = math.clamp(rel / track.AbsoluteSize.X, 0, 1)
            val = min + a * (max - min)
            paint()
            if onChange then onChange(val) end
        end
    end)
    return {
        set = function(v) val = math.clamp(tonumber(v) or val, min, max); paint() end,
        get = function() return val end,
    }
end

local function Btn(parent, text, x, y, w, color, onClick)
    local b = New("TextButton", { Size=UDim2.new(0,w,0,30), Position=UDim2.new(0,x,0,y), BackgroundColor3=color or Theme.chip, Text=text, TextColor3=Theme.text, Font=Enum.Font.GothamBold, TextSize=12, AutoButtonColor=false, Parent=parent })
    Corner(b,7); Stroke(b,Color3.fromRGB(52,52,60),1)
    b.MouseButton1Click:Connect(onClick)
    return b
end

local damageSliderRef, multBoxRef, toggleRef, ovBoxRef
local minToggleSwitchRef, keyBindBtnRef, autoSwitchRef, histFrameRef
local gameIdLbl, gameNameLbl, gameCreatorLbl
local langBtns = {}
local targetIdLbl, targetNameLbl, targetHpLbl

-- ============================================================
-- TAB COMBAT
-- ============================================================
MakeTab(T("tabs.combat"), 1, function(page)
    local c1 = Card(page, T("target"), 0, 96)
    targetIdLbl   = New("TextLabel", { Size=UDim2.new(0,220,0,18), Position=UDim2.new(0,16,0,34), BackgroundTransparency=1, Text=T("id")..": —", TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.text, Font=Enum.Font.Gotham, TextSize=13, Parent=c1 })
    targetNameLbl = New("TextLabel", { Size=UDim2.new(0,220,0,18), Position=UDim2.new(0,16,0,52), BackgroundTransparency=1, Text=T("name")..": —", TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.text, Font=Enum.Font.Gotham, TextSize=13, Parent=c1 })
    targetHpLbl   = New("TextLabel", { Size=UDim2.new(0,220,0,18), Position=UDim2.new(0,16,0,70), BackgroundTransparency=1, Text=T("hp")..": —", TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.text, Font=Enum.Font.Gotham, TextSize=13, Parent=c1 })

    local c2 = Card(page, T("dmg_ctrl"), 108, 190)
    local r1 = Row(c2, 34, 44)
    New("TextLabel", { Size=UDim2.new(0,200,0,16), Position=UDim2.new(0,0,0,2), BackgroundTransparency=1, Text=T("enable_ov"), TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.text, Font=Enum.Font.GothamBold, TextSize=13, Parent=r1 })
    New("TextLabel", { Size=UDim2.new(0,200,0,14), Position=UDim2.new(0,0,0,20), BackgroundTransparency=1, Text=T("enable_ov_desc"), TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.textMute, Font=Enum.Font.Gotham, TextSize=11, Parent=r1 })
    toggleRef = Switch(r1, State.enabled, function(on) State.enabled = on end)
    toggleRef.track.Position = UDim2.new(1,-40,0,10)

    local r2 = Row(c2, 84, 40)
    New("TextLabel", { Size=UDim2.new(0,200,0,16), Position=UDim2.new(0,0,0,2), BackgroundTransparency=1, Text=T("mult"), TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.text, Font=Enum.Font.GothamBold, TextSize=13, Parent=r2 })
    multBoxRef = New("TextBox", { Size=UDim2.new(0,60,0,24), Position=UDim2.new(1,-60,0,4), BackgroundColor3=Theme.chip, Text=string.format("%.2f", State.damageMult), TextColor3=Theme.text, Font=Enum.Font.Code, TextSize=12, ClearTextOnFocus=false, Parent=r2 })
    Corner(multBoxRef,6)
    multBoxRef.FocusLost:Connect(function()
        local v = math.clamp(tonumber(multBoxRef.Text) or State.damageMult, State.sliderMin, State.sliderMax)
        State.damageMult = v
        if damageSliderRef then damageSliderRef.set(v) end
        multBoxRef.Text = string.format("%.2f", v)
    end)

    local sliderRow = Row(c2, 132, 30)
    damageSliderRef = Slider(sliderRow, State.sliderMin, State.sliderMax, State.damageMult, function(v)
        State.damageMult = v
        multBoxRef.Text = string.format("%.2f", v)
    end)

    local c3 = Card(page, T("fixed_ov"), 310, 82)
    ovBoxRef = New("TextBox", { Size=UDim2.new(1,-32,0,30), Position=UDim2.new(0,16,0,38), BackgroundColor3=Theme.chip, PlaceholderText=T("fixed_ov_ph"), Text="", TextColor3=Theme.text, PlaceholderColor3=Theme.textMute, Font=Enum.Font.Code, TextSize=12, ClearTextOnFocus=false, Parent=c3 })
    Corner(ovBoxRef,7)
    ovBoxRef.FocusLost:Connect(function()
        local v = tonumber(ovBoxRef.Text)
        if v then State.overrideAmt = v else State.overrideAmt = nil end
    end)
end)

-- ============================================================
-- TAB INTERFACE
-- ============================================================
local function GetKeyDisplay()
    return string.gsub(State.toggleKey, "Enum.KeyCode.", "")
end

MakeTab(T("tabs.interface"), 2, function(page)
    local c1 = Card(page, T("toggle_sec"), 0, 170)

    local r1 = Row(c1, 34, 44)
    New("TextLabel", { Size=UDim2.new(0,260,0,16), Position=UDim2.new(0,0,0,2), BackgroundTransparency=1, Text=T("float_btn"), TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.text, Font=Enum.Font.GothamBold, TextSize=13, Parent=r1 })
    New("TextLabel", { Size=UDim2.new(0,260,0,14), Position=UDim2.new(0,0,0,20), BackgroundTransparency=1, Text=T("float_btn_desc"), TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.textMute, Font=Enum.Font.Gotham, TextSize=11, Parent=r1 })
    minToggleSwitchRef = Switch(r1, State.toggleMinEnabled, function(on)
        State.toggleMinEnabled = on
        if _G._ChinonHub_UpdateFloating then _G._ChinonHub_UpdateFloating() end
    end)
    minToggleSwitchRef.track.Position = UDim2.new(1,-40,0,10)

    local r2 = Row(c1, 88, 44)
    New("TextLabel", { Size=UDim2.new(0,260,0,16), Position=UDim2.new(0,0,0,2), BackgroundTransparency=1, Text=T("keybind"), TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.text, Font=Enum.Font.GothamBold, TextSize=13, Parent=r2 })
    New("TextLabel", { Size=UDim2.new(0,260,0,14), Position=UDim2.new(0,0,0,20), BackgroundTransparency=1, Text=T("keybind_desc"), TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.textMute, Font=Enum.Font.Gotham, TextSize=11, Parent=r2 })
    keyBindBtnRef = New("TextButton", { Size=UDim2.new(0,90,0,28), Position=UDim2.new(1,-90,0,8), BackgroundColor3=Theme.chip, Text=GetKeyDisplay(), TextColor3=Theme.text, Font=Enum.Font.GothamBold, TextSize=12, AutoButtonColor=false, Parent=r2 })
    Corner(keyBindBtnRef,6); Stroke(keyBindBtnRef,Theme.accent,1)

    local listening = false
    keyBindBtnRef.MouseButton1Click:Connect(function()
        listening = true
        keyBindBtnRef.Text = "..."
    end)
    UIS.InputBegan:Connect(function(input, gp)
        if not listening then return end
        if input.UserInputType == Enum.UserInputType.Keyboard then
            State.toggleKey = input.KeyCode.Name
            keyBindBtnRef.Text = GetKeyDisplay()
            listening = false
        end
    end)

    local c2 = Card(page, T("game_sec"), 182, 96)
    gameIdLbl = New("TextLabel", { Size=UDim2.new(1,-28,0,18), Position=UDim2.new(0,14,0,34), BackgroundTransparency=1, Text="PlaceID: "..tostring(GameInfo.placeId), TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.text, Font=Enum.Font.Code, TextSize=12, Parent=c2 })
    gameNameLbl = New("TextLabel", { Size=UDim2.new(1,-28,0,18), Position=UDim2.new(0,14,0,52), BackgroundTransparency=1, Text="PlaceName: "..tostring(GameInfo.name), TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.text, Font=Enum.Font.Code, TextSize=12, Parent=c2 })
    gameCreatorLbl = New("TextLabel", { Size=UDim2.new(1,-28,0,18), Position=UDim2.new(0,14,0,70), BackgroundTransparency=1, Text="Creator: "..tostring(GameInfo.creator), TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.textDim, Font=Enum.Font.Code, TextSize=12, Parent=c2 })

    local c3 = Card(page, T("lang_sec"), 290, 96)
    local langs = { {code="pt", label=T("lang_pt")}, {code="en", label=T("lang_en")}, {code="es", label=T("lang_es")} }
    for i, L in ipairs(langs) do
        local col = Theme.chip
        if State.lang == L.code then col = Theme.accent end
        local b = Btn(c3, L.label, 14 + (i-1)*110, 42, 100, col, function()
            State.lang = L.code
            Lang = L.code
            print("[CHINON HUB] lang -> " .. L.code .. " (re-execute para aplicar nos labels)")
        end)
        langBtns[L.code] = b
    end
end)

-- ============================================================
-- TAB SAVE
-- ============================================================
MakeTab(T("tabs.save"), 3, function(page)
    local c = Card(page, T("persist_sec"), 0, 170)
    local r1 = Row(c, 34, 44)
    New("TextLabel", { Size=UDim2.new(0,260,0,16), Position=UDim2.new(0,0,0,2), BackgroundTransparency=1, Text=T("autoload"), TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.text, Font=Enum.Font.GothamBold, TextSize=13, Parent=r1 })
    New("TextLabel", { Size=UDim2.new(0,260,0,14), Position=UDim2.new(0,0,0,20), BackgroundTransparency=1, Text=T("autoload_desc"), TextXAlignment=Enum.TextXAlignment.Left, TextColor3=Theme.textMute, Font=Enum.Font.Gotham, TextSize=11, Parent=r1 })
    autoSwitchRef = Switch(r1, GetAuto(), function(on) SetAuto(on) end)
    autoSwitchRef.track.Position = UDim2.new(1,-40,0,10)

    Btn(c, T("save_now"), 16, 100, 110, Theme.green, function() SaveCfg() end)
    Btn(c, T("load_now"), 136, 100, 110, Color3.fromRGB(40,90,120), function() LoadCfg() end)
    Btn(c, T("del_save"), 256, 100, 100, Theme.red, function() DelSave() end)
    Btn(c, T("del_auto"), 366, 100, 120, Theme.red, function()
        DelAuto()
        if autoSwitchRef then autoSwitchRef.set(false) end
    end)
end)

-- ============================================================
-- TAB HISTÓRICO
-- ============================================================
MakeTab(T("tabs.history"), 4, function(page)
    local c = Card(page, T("history_sec"), 0, 380)
    histFrameRef = New("ScrollingFrame", { Size=UDim2.new(1,-28,1,-48), Position=UDim2.new(0,14,0,34), BackgroundColor3=Color3.fromRGB(18,18,21), BorderSizePixel=0, ScrollBarThickness=4, CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y, Parent=c })
    Corner(histFrameRef,7); Pad(histFrameRef,8)
    New("UIListLayout", { Padding=UDim.new(0,4), SortOrder=Enum.SortOrder.LayoutOrder, Parent=histFrameRef })
end)

SelectTab(T("tabs.combat"))

-- ============================================================
-- FLOATING + HIDE/SHOW
-- ============================================================
local Floating = New("TextButton", { Name="ChinonFloating", Size=UDim2.new(0,120,0,40), Position=UDim2.new(0,State.toggleBtnPos.x,0,State.toggleBtnPos.y), BackgroundColor3=Theme.bg, Text="CHINON", TextColor3=Theme.accent, Font=Enum.Font.GothamBlack, TextSize=13, Visible=false, Active=true, Draggable=true, Parent=Gui })
Corner(Floating,10); Stroke(Floating,Theme.accent,1.5)
Floating.DragEnd:Connect(function()
    State.toggleBtnPos.x = math.floor(Floating.AbsolutePosition.X)
    State.toggleBtnPos.y = math.floor(Floating.AbsolutePosition.Y)
end)

local hidden = false
local function SetHidden(v)
    hidden = v
    Main.Visible = not v
    Floating.Visible = v and State.toggleMinEnabled
end

MinBtn.MouseButton1Click:Connect(function() SetHidden(true) end)
Floating.MouseButton1Click:Connect(function() SetHidden(false) end)

_G._ChinonHub_UpdateFloating = function()
    if hidden then Floating.Visible = State.toggleMinEnabled end
end

UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.UserInputType == Enum.UserInputType.Keyboard then
        if input.KeyCode.Name == State.toggleKey then
            SetHidden(not hidden)
        end
    end
end)

-- ============================================================
-- TARGET CACHE (O(1) no loop)
-- ============================================================
local targetEntityCache = nil
local targetIdCached = nil

local function GetEntityRoots()
    local list = { workspace }
    local ents = workspace:FindFirstChild("Entities")
    if ents then table.insert(list, ents) end
    local chars = workspace:FindFirstChild("Characters")
    if chars then table.insert(list, chars) end
    local units = workspace:FindFirstChild("Units")
    if units then table.insert(list, units) end
    return list
end

local function ResolveEntity(id)
    if not id then return nil end
    if targetIdCached == id and targetEntityCache and targetEntityCache.Parent then
        return targetEntityCache
    end
    local roots = GetEntityRoots()
    for _, root in ipairs(roots) do
        local found = root:FindFirstChild(id)
        if found then
            targetIdCached = id
            targetEntityCache = found
            return found
        end
    end
    targetIdCached = id
    targetEntityCache = nil
    return nil
end

-- ============================================================
-- UPDATE UI (throttled por tempo, não por frame)
-- ============================================================
local lastHpRefresh = 0
local HP_REFRESH_INTERVAL = 0.25

local function UpdateTarget(entry)
    local ent = ResolveEntity(entry.targetId)
    local name = "???"
    local hp, maxHp = nil, nil
    if ent then
        local hum = ent:FindFirstChildOfClass("Humanoid")
        name = ent:GetAttribute("DisplayName") or ent:GetAttribute("Name") or ent.Name
        if hum then
            hp = hum.Health
            maxHp = hum.MaxHealth
        else
            hp = ent:GetAttribute("Health")
            maxHp = ent:GetAttribute("MaxHealth")
        end
    end
    if targetIdLbl then targetIdLbl.Text = T("id")..": "..tostring(entry.targetId or "—") end
    if targetNameLbl then targetNameLbl.Text = T("name")..": "..tostring(name) end
    if targetHpLbl then
        if hp then
            targetHpLbl.Text = string.format("%s: %.0f / %.0f", T("hp"), hp, maxHp or 0)
        else
            targetHpLbl.Text = T("hp")..": —"
        end
    end
end

local function PushHistory(entry)
    if not histFrameRef then return end
    local row = New("TextLabel", {
        Size=UDim2.new(1,0,0,18), BackgroundTransparency=1,
        Text=string.format("[%s] %s → %s | %s | %s → %s",
            entry.skill or "?", tostring(entry.sourceId or "?"),
            tostring(entry.targetId or "?"), entry.element or "?",
            tostring(entry.original), tostring(entry.applied)),
        TextColor3=Theme.textDim, Font=Enum.Font.Code, TextSize=12,
        TextXAlignment=Enum.TextXAlignment.Left, Parent=histFrameRef,
    })
    while #histFrameRef:GetChildren() > 21 do
        for _, c in ipairs(histFrameRef:GetChildren()) do
            if c:IsA("TextLabel") then
                c:Destroy()
                break
            end
        end
    end
end

_G._ChinonHub_Update = function(entry)
    UpdateTarget(entry)
    PushHistory(entry)
end

_G._ChinonHub_SyncUI = function()
    if damageSliderRef then damageSliderRef.set(State.damageMult) end
    if multBoxRef then multBoxRef.Text = string.format("%.2f", State.damageMult) end
    if ovBoxRef then
        if State.overrideAmt then ovBoxRef.Text = tostring(State.overrideAmt) else ovBoxRef.Text = "" end
    end
    if toggleRef then toggleRef.set(State.enabled) end
    if minToggleSwitchRef then minToggleSwitchRef.set(State.toggleMinEnabled) end
    if autoSwitchRef then autoSwitchRef.set(GetAuto()) end
    if keyBindBtnRef then keyBindBtnRef.Text = GetKeyDisplay() end
end

-- ============================================================
-- KILL
-- ============================================================
local killed = false
local function Kill()
    if killed then return end
    killed = true
    for _, c in ipairs(connections) do
        pcall(function() c:Disconnect() end)
    end
    connections = {}
    if Cap.restorefunction then
        for _, fn in ipairs(hookedFns) do
            pcall(restorefunction, fn)
        end
    end
    hookedFns = {}
    pcall(function() Gui:Destroy() end)
    _G._ChinonHub_Update = nil
    _G._ChinonHub_SyncUI = nil
    _G._ChinonHub_UpdateFloating = nil
    _G._ChinonHub_Runtime = nil
    State.history = {}
    State.lastTarget = nil
    targetEntityCache = nil
    targetIdCached = nil
    print("[CHINON HUB] " .. T("killed"))
end

CloseBtn.MouseButton1Click:Connect(Kill)

_G._ChinonHub_Runtime = {
    Kill = Kill, Save = SaveCfg, Load = LoadCfg,
    SetAutoload = SetAuto, GetAutoload = GetAuto,
    DelAutoload = DelAuto, DelSave = DelSave,
    State = State, Cap = Cap, Executor = EXEC_NAME,
    HookMode = function() return hookMode end,
}

-- ============================================================
-- LOOP DE VIDA (O(1), só atualiza HP a cada 0.25s)
-- ============================================================
RunService.Heartbeat:Connect(function()
    if killed or not State.lastTarget then return end
    local now = os.clock()
    if now - lastHpRefresh < HP_REFRESH_INTERVAL then return end
    lastHpRefresh = now

    local id = State.lastTarget.targetId
    local ent = ResolveEntity(id)
    if not ent then return end
    local hum = ent:FindFirstChildOfClass("Humanoid")
    local hp, maxHp
    if hum then
        hp = hum.Health
        maxHp = hum.MaxHealth
    else
        hp = ent:GetAttribute("Health")
        maxHp = ent:GetAttribute("MaxHealth")
    end
    if hp and targetHpLbl then
        targetHpLbl.Text = string.format("%s: %.0f / %.0f", T("hp"), hp, maxHp or 0)
    end
end)

-- ============================================================
-- BOOT
-- ============================================================
if GetAuto() then
    local ok = LoadCfg()
    if ok then
        print("[CHINON HUB] autoload: ok")
    else
        print("[CHINON HUB] autoload: no config")
    end
else
    _G._ChinonHub_SyncUI()
end

PrintBanner(true)
