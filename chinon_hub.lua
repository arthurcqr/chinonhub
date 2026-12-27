-- language: Lua, file: loader.lua
local URL = "https://raw.githubusercontent.com/arthurcqr/chinonhub/refs/heads/main/chinon_hub.lua"
-- fallback alternativo se o repo for público e você preferir jsDelivr:
-- local URL = "https://cdn.jsdelivr.net/gh/arthurcqr/chinonhub@main/chinon_hub.lua"

local function log(msg) print("[LOADER] " .. tostring(msg)) end

local ok, body = pcall(function() return game:HttpGet(URL, true) end)
if not ok then
    log("HTTP falhou: " .. tostring(body))
    return
end
if type(body) ~= "string" or #body < 100 then
    log("Resposta inválida/curta (tamanho=" .. tostring(type(body)=="string" and #body or -1) .. ")")
    return
end
log("Baixado OK, " .. #body .. " bytes")

local fn, err = loadstring(body)
if not fn then
    log("Compilação falhou: " .. tostring(err))
    -- mostra a linha problemática para depuração
    local n = tonumber(tostring(err):match("line (%d+)"))
    if n then
        local lines = {}
        for l in body:gmatch("[^\n]*") do lines[#lines+1] = l end
        for i = math.max(1, n-2), math.min(#lines, n+2) do
            log(string.format("%d | %s", i, lines[i]))
        end
    end
    return
end
fn()
