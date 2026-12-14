-- furniture_probe10.lua — 通过按钮事件连接读取购买回调里的 Remote
-- 只读：getconnections 只读取已注册连接，不 hook、不购买
-- 实时写剪贴板

local REPORT = {}
local function flush()
    local fn = setclipboard or (type(_G) == "table" and _G.setclipboard)
        or (getfenv and getfenv().setclipboard)
    if fn then pcall(fn, table.concat(REPORT, "\n")) end
end
local function log(s)
    local line = tostring(s)
    table.insert(REPORT, line)
    print("[f10] " .. line)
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

local function brief(v)
    local t = type(v)
    if t == "Instance" then return "Inst(" .. v:GetFullName() .. ":" .. v.ClassName .. ")"
    elseif t == "table" then
        local n = 0 for _ in pairs(v) do n += 1 end
        return "table[" .. n .. "]"
    elseif t == "function" then return "function"
    end
    return t .. "(" .. tostring(v):sub(1, 30) .. ")"
end

log("=== 购买按钮事件回调探测 ===")

if type(getconnections) ~= "function" then
    log("!! getconnections 不可用，此路不通")
    log("=== END ===")
    flush()
    return
end

local client = RS:FindFirstChild("Client")
local guiMod = client and client:FindFirstChild("Gui")
if not guiMod then log("!! no Gui"); return end
local ok, gui = pcall(require, cloneRef(guiMod))
if not ok then log("!! gui failed"); return end
local okMenu, menu = pcall(function() return gui:Get("FurnitureShop") end)
local init = okMenu and type(menu) == "table" and menu.Init
if type(init) ~= "function" then log("!! no Init"); return end
local uvs = getUvs(init)
local template = uvs and uvs[16]  -- ItemTemplate
log("ItemTemplate: " .. (template and template:GetFullName() or "nil"))

if not template or not template.GetDescendants then
    log("!! template invalid")
    return
end

local buttons = {}
for _, d in ipairs(template:GetDescendants()) do
    if d:IsA("TextButton") or d:IsA("ImageButton") or d:IsA("TextBox") then
        table.insert(buttons, d)
    end
end
log("按钮数: " .. #buttons)

local found = 0
for _, btn in ipairs(buttons) do
    local okConn, conns = pcall(getconnections, btn.MouseButton1Click)
    if okConn and type(conns) == "table" and #conns > 0 then
        for _, conn in ipairs(conns) do
            local fn = conn.Function
            if type(fn) == "function" then
                local fu = getUvs(fn)
                if fu then
                    local remotes = {}
                    for i, v in ipairs(fu) do
                        if type(v) == "Instance" and (v:IsA("RemoteEvent") or v:IsA("RemoteFunction")) then
                            table.insert(remotes, "uv" .. i .. "=" .. v:GetFullName() .. "[" .. v.ClassName .. "]")
                        elseif type(v) == "table" then
                            for k, val in pairs(v) do
                                if type(val) == "Instance" and (val:IsA("RemoteEvent") or val:IsA("RemoteFunction")) then
                                    table.insert(remotes, "uv" .. i .. "." .. tostring(k) .. "=" .. val:GetFullName())
                                end
                            end
                        end
                    end
                    if #remotes > 0 then
                        found += 1
                        log(">>> 按钮 [" .. btn:GetFullName() .. "] 回调 Remote:")
                        for _, r in ipairs(remotes) do log("    " .. r) end
                    end
                end
            end
        end
    end
end
log("找到含 Remote 的按钮回调: " .. found)

log("=== END ===")
flush()
