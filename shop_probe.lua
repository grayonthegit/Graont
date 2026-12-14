-- furniture_probe4.lua — 探查 FurnitureShop GUI 函数的 upvalue，找商品数据源
-- 只读，不购买，不 hook，实时写剪贴板

local REPORT = {}
local function flush()
    local fn = setclipboard or (type(_G) == "table" and _G.setclipboard)
        or (getfenv and getfenv().setclipboard)
    if fn then pcall(fn, table.concat(REPORT, "\n")) end
end
local function log(s)
    local line = tostring(s)
    table.insert(REPORT, line)
    print("[f4] " .. line)
    flush()
end

local cloneRef = cloneref or clonereference or function(v) return v end
local RS = game:GetService("ReplicatedStorage")

local function summarize(v)
    local t = type(v)
    if t == "table" then
        local n, keys = 0, {}
        for k, val in pairs(v) do
            n += 1
            if n <= 8 then table.insert(keys, tostring(k) .. ":" .. type(val)) end
        end
        return "table[" .. n .. "]{" .. table.concat(keys, ",") .. "}"
    elseif t == "function" then
        return "function"
    elseif t == "Instance" then
        return "Inst(" .. v.Name .. ":" .. v.ClassName .. ")"
    end
    return t .. "(" .. tostring(v):sub(1, 40) .. ")"
end

log("=== FurnitureShop upvalue 探测 ===")

local client = RS:FindFirstChild("Client")
local guiMod = client and client:FindFirstChild("Gui")
if not guiMod then log("!! no Client.Gui"); return end
local ok, gui = pcall(require, cloneRef(guiMod))
if not ok or type(gui) ~= "table" or type(gui.Get) ~= "function" then
    log("!! require gui failed"); return
end
local okMenu, menu = pcall(function() return gui:Get("FurnitureShop") end)
if not okMenu or type(menu) ~= "table" then log("!! Get FurnitureShop failed"); return end

for _, fnName in ipairs({"Init", "Start", "Open", "SetControlType"}) do
    local fn = menu[fnName]
    if type(fn) == "function" then
        log("=== " .. fnName .. " upvalues ===")
        local list
        if type(getupvalues) == "function" then
            local okGet, res = pcall(getupvalues, fn)
            if okGet then list = res end
        elseif type(debug) == "table" and type(debug.getupvalue) == "function" then
            list = {}
            local i = 1
            while true do
                local name, val = debug.getupvalue(fn, i)
                if not name then break end
                list[i] = { name = name, value = val }
                i += 1
            end
        end
        if not list then log("  !! no getupvalues"); continue end
        local count = 0
        for i, uv in pairs(list) do
            local name, val
            if type(uv) == "table" and uv.name then name, val = uv.name, uv.value
            else name, val = i, uv end
            count += 1
            if count <= 30 then
                log("  " .. tostring(name) .. " = " .. summarize(val))
            end
        end
        log("  total upvalues: " .. count)
    end
end

log("=== END ===")
flush()
