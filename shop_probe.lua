-- furniture_probe9.lua — 定位金币家具购买的 Remote 入口
-- 只读扫描 FurnitureShop 闭包内所有函数引用的 Remote 对象
-- 不购买、不 hook，实时写剪贴板

local REPORT = {}
local function flush()
    local fn = setclipboard or (type(_G) == "table" and _G.setclipboard)
        or (getfenv and getfenv().setclipboard)
    if fn then pcall(fn, table.concat(REPORT, "\n")) end
end
local function log(s)
    local line = tostring(s)
    table.insert(REPORT, line)
    print("[f9] " .. line)
    flush()
end

local cloneRef = cloneref or clonereference or function(v) return v end
local RS = game:GetService("ReplicatedStorage")

local function getUvs(fn)
    if type(getupvalues) == "function" then
        local ok, list = pcall(getupvalues, fn)
        if ok then
            local out = {}
            for i, v in ipairs(list) do out[i] = v end
            return out
        end
    elseif type(debug) == "table" and debug.getupvalue then
        local out, i = {}, 1
        while true do
            local _, v = debug.getupvalue(fn, i)
            if not _ then break end
            out[i] = v i += 1
        end
        return out
    end
end

local foundRemotes = {}
local function scanRemotes(label, v, depth)
    if depth > 3 or type(v) ~= "table" then return end
    for k, val in pairs(v) do
        if type(val) == "Instance" and (val:IsA("RemoteEvent") or val:IsA("RemoteFunction")) then
            local key = val:GetFullName()
            if not foundRemotes[key] then
                foundRemotes[key] = true
                log("  >> Remote [" .. label .. "." .. tostring(k) .. "] = " .. key .. " [" .. val.ClassName .. "]")
            end
        elseif type(val) == "table" then
            scanRemotes(label .. "." .. tostring(k), val, depth + 1)
        end
    end
end

log("=== 金币家具购买 Remote 定位 ===")

local client = RS:FindFirstChild("Client")
local guiMod = client and client:FindFirstChild("Gui")
if not guiMod then log("!! no Gui"); return end
local ok, gui = pcall(require, cloneRef(guiMod))
if not ok then log("!! gui failed"); return end
local okMenu, menu = pcall(function() return gui:Get("FurnitureShop") end)
if not okMenu or type(menu) ~= "table" then log("!! no menu"); return end

for _, fnName in ipairs({"Init", "Start"}) do
    local fn = menu[fnName]
    if type(fn) == "function" then
        log("=== " .. fnName .. " 闭包内 Remote ===")
        local uvs = getUvs(fn)
        if uvs then
            for i, uv in ipairs(uvs) do
                if type(uv) == "Instance" and (uv:IsA("RemoteEvent") or uv:IsA("RemoteFunction")) then
                    log("  >> uv[" .. i .. "] = " .. uv:GetFullName() .. " [" .. uv.ClassName .. "]")
                elseif type(uv) == "table" then
                    scanRemotes(fnName .. ".uv" .. i, uv, 0)
                elseif type(uv) == "function" then
                    local sub = getUvs(uv)
                    if sub then
                        for j, s in ipairs(sub) do
                            if type(s) == "Instance" and (s:IsA("RemoteEvent") or s:IsA("RemoteFunction")) then
                                log("  >> " .. fnName .. ".uv" .. i .. ".fn.uv" .. j .. " = " .. s:GetFullName())
                            elseif type(s) == "table" then
                                scanRemotes(fnName .. ".fn" .. i .. ".uv" .. j, s, 1)
                            end
                        end
                    end
                end
            end
        end
    end
end

-- 也扫描 Purchases 模块的所有函数
log("=== Purchases 模块函数内 Remote ===")
local uvs = getUvs(menu.Init)
local purchases = uvs and uvs[11]
if type(purchases) == "table" then
    for name, fn in pairs(purchases) do
        if type(fn) == "function" then
            local fu = getUvs(fn)
            if fu then
                for i, v in ipairs(fu) do
                    if type(v) == "Instance" and (v:IsA("RemoteEvent") or v:IsA("RemoteFunction")) then
                        log("  >> " .. name .. ".uv" .. i .. " = " .. v:GetFullName() .. " [" .. v.ClassName .. "]")
                    elseif type(v) == "table" then
                        scanRemotes(name .. ".uv" .. i, v, 1)
                    end
                end
            end
        end
    end
end

log("=== END ===")
flush()
