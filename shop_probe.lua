-- MoreLife · Furniture Shop 接口探针（只读，不会购买任何东西，也不会阻断游戏）
--
-- 用法：
--   1) 在执行器里运行本文件
--   2) 走进房子 → 打开 Furniture Shop → 切换几个分类（Houses / Walls / Floors / Ceilings / Trims）
--   3) 想更准可以点一次购买但**不要确认**（有确认框就取消）
--   4) 结果每 2 秒刷新到剪贴板，随时 Ctrl+V 贴给我
--
-- 输出分区：
--   [A] 名字像商店的 Remote
--   [B] SharedAssets.Shop 的数据结构（本地商店用的同一份）
--   [C] 名字含 Furniture/House/Deco 的实例
--   [D] 关键词命中的实时调用（带参数）
--   [E] 本次调用过的所有 Remote（去重 + 次数）—— 名字不含关键词也能在这里看到

local OUT = {}
local SEEN = {}
local seenCount = 0

local function log(line)
    OUT[#OUT + 1] = line
    if #OUT > 500 then table.remove(OUT, 1) end
end

local function stamp()
    local ok, s = pcall(function() return os.date("%H:%M:%S") end)
    return ok and s or "--:--:--"
end

local function cls(v)
    local ok, t = pcall(function() return typeof(v) end)
    return ok and t or type(v)
end

local function preview(v, depth)
    depth = depth or 0
    local t = cls(v)
    if t == "nil" or t == "string" or t == "number" or t == "boolean" then
        local s = tostring(v)
        if #s > 140 then s = s:sub(1, 140) .. "…" end
        return s
    end
    if t == "Instance" then
        local ok, name = pcall(function() return v:GetFullName() end)
        return ok and name or "<Instance>"
    end
    if t == "table" or t == "userdata" then
        if depth >= 2 then return "{…}" end
        local parts, n = {}, 0
        for k, val in pairs(v) do
            n = n + 1
            if n > 10 then parts[#parts + 1] = "…"; break end
            parts[#parts + 1] = tostring(k) .. "=" .. preview(val, depth + 1)
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    return tostring(v)
end

local KEYWORDS = { "furniture", "house", "shop", "buy", "purchase", "deco", "wall", "floor", "ceiling", "trim", "room" }

local function interesting(name)
    local low = string.lower(tostring(name))
    for _, k in ipairs(KEYWORDS) do
        if string.find(low, k, 1, true) then return true, k end
    end
    return false
end

local RS = game:GetService("ReplicatedStorage")

log("=== MoreLife · Furniture Shop 探针 ===")
log("PlaceId: " .. tostring(game.PlaceId) .. " | JobId: " .. tostring(game.JobId))
log("")

-- ================= A. 候选 Remote =================
log("[A] 名字匹配关键词的 Remote")
local hits = 0
for _, obj in ipairs(RS:GetDescendants()) do
    local ok, className = pcall(function() return obj.ClassName end)
    if ok and (className == "RemoteEvent" or className == "RemoteFunction" or className == "UnreliableRemoteEvent") then
        local hit, kw = interesting(obj.Name)
        if hit then
            hits = hits + 1
            local okFull, full = pcall(function() return obj:GetFullName() end)
            log("  " .. (okFull and full or obj.Name) .. "  [" .. className .. "]  <- " .. kw)
        end
    end
end
if hits == 0 then log("  (没有) —— 看 [E]") end
log("")

-- ================= B. Shop 数据 =================
log("[B] SharedAssets.Shop")
local SharedAssets = RS:FindFirstChild("SharedAssets")
if not SharedAssets then
    for _, obj in ipairs(RS:GetDescendants()) do
        if obj.Name == "SharedAssets" then SharedAssets = obj break end
    end
end

if SharedAssets then
    log("  路径: " .. SharedAssets:GetFullName())
    local names = {}
    for _, child in ipairs(SharedAssets:GetChildren()) do
        names[#names + 1] = child.Name .. "(" .. child.ClassName .. ")"
    end
    log("  子项: " .. table.concat(names, ", "))

    local shopModule = SharedAssets:FindFirstChild("Shop")
    if shopModule then
        local ok, shopData = pcall(require, shopModule)
        if ok and type(shopData) == "table" then
            local top = {}
            for k in pairs(shopData) do top[#top + 1] = tostring(k) end
            log("  顶层键: " .. table.concat(top, ", "))

            if type(shopData.LocalShops) == "table" then
                local keys = {}
                for k in pairs(shopData.LocalShops) do keys[#keys + 1] = tostring(k) end
                log("  LocalShops: " .. table.concat(keys, ", "))
                for _, key in ipairs(keys) do
                    local entry = shopData.LocalShops[key]
                    if type(entry) == "table" then
                        local info = entry.ShopInfo or {}
                        log("    - " .. key .. " | Currency=" .. tostring(info.Currency)
                            .. " | Items=" .. tostring(entry.Items and "有" or "无"))
                        if type(entry.Items) == "table" then
                            local shown = 0
                            for itemKey, item in pairs(entry.Items) do
                                shown = shown + 1
                                if shown <= 2 then
                                    log("        [" .. tostring(itemKey) .. "] " .. preview(item))
                                end
                                if shown >= 2 then break end
                            end
                        end
                    end
                end
            end

            for k, v in pairs(shopData) do
                local low = string.lower(tostring(k))
                if string.find(low, "furn", 1, true) or string.find(low, "house", 1, true)
                    or string.find(low, "deco", 1, true) then
                    log("  家具相关键 [" .. tostring(k) .. "] = " .. preview(v))
                end
            end
        else
            log("  require(Shop) 失败: " .. tostring(shopData))
        end
    else
        log("  SharedAssets 下没有 Shop")
    end
else
    log("  没找到 SharedAssets")
end
log("")

-- ================= C. 家具实例 =================
log("[C] 名字含 Furniture/House/Deco 的实例")
local shown = 0
for _, obj in ipairs(RS:GetDescendants()) do
    local low = string.lower(obj.Name)
    if string.find(low, "furn", 1, true) or string.find(low, "deco", 1, true) then
        shown = shown + 1
        if shown <= 40 then
            local okFull, full = pcall(function() return obj:GetFullName() end)
            log("  " .. (okFull and full or obj.Name) .. "  [" .. obj.ClassName .. "]")
        end
    end
    if shown >= 40 then break end
end
if shown == 0 then log("  (无)") end
log("")

-- ================= D/E. 调用记录 =================
log("[D] 命中关键词的调用（带参数）")

local hmm = hookmetamethod
local gnm = getnamecallmethod

if type(hmm) == "function" and type(gnm) == "function" then
    local old
    local busy = false   -- 防重入：hook 内取属性/IsA 会再触发 __namecall
    old = hmm(game, "__namecall", function(self, ...)
        if busy then return old(self, ...) end

        local method = gnm()
        if method ~= "FireServer" and method ~= "InvokeServer" then
            return old(self, ...)
        end

        busy = true
        pcall(function()
            local className = self.ClassName
            if className ~= "RemoteEvent" and className ~= "RemoteFunction"
                and className ~= "UnreliableRemoteEvent" then
                return
            end

            local name = self.Name
            if SEEN[name] == nil and seenCount < 150 then
                SEEN[name] = 0
                seenCount = seenCount + 1
            end
            if SEEN[name] ~= nil then SEEN[name] = SEEN[name] + 1 end

            local hit, kw = interesting(name)
            if not hit then return end

            local args = { ... }
            local parts = {}
            for i = 1, math.min(#args, 6) do
                parts[#parts + 1] = "arg" .. i .. "=" .. preview(args[i])
            end
            log("[" .. stamp() .. "] " .. method .. " " .. name .. " (" .. kw .. ")  " .. table.concat(parts, " "))
        end)
        busy = false

        return old(self, ...)
    end)
    log("  hook 已装好（原样放行）")
else
    log("  执行器不支持 hookmetamethod，只能靠 [A][B][C]")
end

-- ================= 定时刷新剪贴板 =================
task.spawn(function()
    local last = -1
    local canClipboard = type(setclipboard) == "function"
    if not canClipboard then print("[探针] 当前执行器没有 setclipboard，请看控制台输出") end

    while true do
        task.wait(2)
        if #OUT ~= last then
            last = #OUT

            local extra = { "", "[E] 本次调用过的 Remote（去重，按次数排序）" }
            local arr = {}
            for name, count in pairs(SEEN) do arr[#arr + 1] = { name, count } end
            table.sort(arr, function(a, b) return a[2] > b[2] end)
            if #arr == 0 then
                extra[#extra + 1] = "  (还没记录到调用)"
            else
                for i = 1, math.min(#arr, 80) do
                    extra[#extra + 1] = "  " .. arr[i][2] .. "x  " .. arr[i][1]
                end
            end

            local text = table.concat(OUT, "\n") .. "\n" .. table.concat(extra, "\n")
            if canClipboard then pcall(function() setclipboard(text) end) end
            print("[探针] 已刷新（" .. #OUT .. " 行 + " .. #arr .. " 个 Remote）")
        end
    end
end)
