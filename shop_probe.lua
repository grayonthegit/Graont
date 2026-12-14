-- purchase_probe.lua — 抓取家具购买请求的 FireServer 参数
-- 用法：执行后，在家具商店里买一件家具（随便哪件）
-- 特性：捕获到请求后立即自恢复 hook（不依赖 restorefunc），25 秒超时兜底
-- 若仍卡住：重进服务器即可 100% 清除

local REPORT = {}
local function flush()
    local fn = setclipboard or (type(_G) == "table" and _G.setclipboard)
        or (getfenv and getfenv().setclipboard)
    if fn then pcall(fn, table.concat(REPORT, "\n")) end
end
local function log(s)
    local line = tostring(s)
    table.insert(REPORT, line)
    print("[buy] " .. line)
    flush()
end

local function dump(v, depth)
    depth = depth or 0
    if depth > 2 then return "..." end
    local t = type(v)
    if t == "string" or t == "number" or t == "boolean" then
        return t .. "(" .. tostring(v):sub(1, 60) .. ")"
    elseif t == "table" then
        local parts, n = {}, 0
        for k, val in pairs(v) do
            n += 1
            if n > 15 then table.insert(parts, "..."); break end
            table.insert(parts, tostring(k) .. "=" .. dump(val, depth + 1))
        end
        return "{" .. table.concat(parts, ",") .. "}"
    elseif t == "Instance" then
        return "Inst(" .. v:GetFullName() .. ")"
    end
    return t
end

local hookfn = hookfunc or hookfunction
local newc = newcclosure or function(f) return f end
if not hookfn then log("!! hookfunction unavailable"); return end

log("=== 家具购买参数探测 ===")
log("执行后请在家具商店购买一件家具（25秒内）")
log("捕获到请求后 hook 会自动恢复")

local RS = game:GetService("ReplicatedStorage")
local Remotes = RS:FindFirstChild("Remotes")
local targetNames = {}
if Remotes then
    for _, r in ipairs(Remotes:GetDescendants()) do
        local n = string.lower(r.Name)
        if string.find(n, "housing") or string.find(n, "purchase")
            or string.find(n, "buye") or string.find(n, "coinshop")
            or string.find(n, "crystals") or string.find(n, "shop") then
            targetNames[r.Name] = true
        end
    end
end

local captured = 0
local MAX = 8
local active = true
local original

local function restore()
    if not active then return end
    active = false
    pcall(function() hookfn(RemoteEvent.FireServer, original) end)
    log(">> hook 已恢复 (captured " .. captured .. ")")
    log("=== END ===")
    flush()
end

original = hookfn(RemoteEvent.FireServer, newc(function(self, ...)
    if active then
        local name = ""
        pcall(function() name = self.Name end)
        if targetNames[name] then
            captured += 1
            local args = table.pack(...)
            local parts = {}
            for i = 1, math.min(args.n, 10) do
                table.insert(parts, dump(args[i]))
            end
            log("[CALL " .. captured .. "] " .. name .. " (" .. args.n .. "args): " .. table.concat(parts, " | "))
            if captured >= MAX then task.defer(restore) end
        end
    end
    return original(self, ...)
end))

task.delay(25, restore)
log("=== 监控中，请购买一件家具 ===")
flush()
