-- MoreLife · Furniture Shop 接口探针 v2（只读；每步独立兜底，出错也会进报告）
--
-- 用法：
--   1) 运行本文件（控制台会立刻打印 "[探针] 启动"）
--   2) 进房子 → 打开 Furniture Shop → 切换几个分类 → 可选点一次购买但不确认
--   3) 每 2 秒自动刷新剪贴板，Ctrl+V 贴给我
--
-- 如果剪贴板仍为空：把控制台里 [探针] 开头的行截图给我，报告会自动打印到控制台。

local OUT = {}
local SEEN = {}
local seenCount = 0
local ERRORS = {}

-- ===== 剪贴板兜底 =====
-- 按用户验证过的写法：全局 -> _G -> getfenv()，三处都找
local function clipboardFn()
    local fn = setclipboard
    if type(fn) ~= "function" and type(_G) == "table" then fn = _G.setclipboard end
    if type(fn) ~= "function" and type(getfenv) == "function" then
        local ok, env = pcall(getfenv)
        if ok and type(env) == "table" then fn = env.setclipboard end
    end
    if type(fn) ~= "function" then fn = toclipboard end
    if type(fn) ~= "function" and type(_G) == "table" then fn = _G.toclipboard end
    return type(fn) == "function" and fn or nil
end

local function toClipboard(text)
    local fn = clipboardFn()
    if not fn then return false end
    return pcall(fn, text)
end


local function log(line)
    OUT[#OUT + 1] = line
    if #OUT > 500 then table.remove(OUT, 1) end
    if toClipboard then pcall(toClipboard, table.concat(OUT, "\n")) end
end

local function nowStr()
    local ok, s = pcall(function() return os.date("%H:%M:%S") end)
    return ok and s or "--:--:--"
end

-- ===== 调度器兜底（个别执行器没有 task）=====
local function later(fn)
    if type(task) == "table" and type(task.spawn) == "function" then
        task.spawn(fn)
    elseif type(spawn) == "function" then
        spawn(fn)
    else
        coroutine.wrap(fn)()
    end
end

local function pause(sec)
    if type(task) == "table" and type(task.wait) == "function" then
        task.wait(sec)
    elseif type(wait) == "function" then
        wait(sec)
    else
        local t0 = os.clock() + sec
        while os.clock() < t0 do end
    end
end

-- ===== 单步兜底 =====
local function step(name, fn)
    local ok, err = pcall(fn)
    if not ok then
        ERRORS[#ERRORS + 1] = name .. ": " .. tostring(err)
        log("  !! " .. name .. " 出错: " .. tostring(err))
    end
    return ok
end

print("[探针] 启动")

log("=== MoreLife · Furniture Shop 探针 v2 ===")
step("基本信息", function()
    log("PlaceId: " .. tostring(game.PlaceId) .. " | JobId: " .. tostring(game.JobId))
    log("剪贴板函数: " .. tostring(type(setclipboard)) .. " / " .. tostring(type(toclipboard)))
end)
log("")

local RS = game:GetService("ReplicatedStorage")
local KEYWORDS = { "furniture", "house", "shop", "buy", "purchase", "deco", "wall", "floor", "ceiling", "trim", "room" }

local function matches(name)
    local low = string.lower(tostring(name))
    for _, k in ipairs(KEYWORDS) do
        if string.find(low, k, 1, true) then return true, k end
    end
    return false
end

local function brief(v, depth)
    depth = depth or 0
    local t = type(v)
    if t == "string" or t == "number" or t == "boolean" or t == "nil" then
        local s = tostring(v)
        if #s > 120 then s = s:sub(1, 120) .. "…" end
        return s
    end
    if typeof and typeof(v) == "Instance" then
        local ok, n = pcall(function() return v:GetFullName() end)
        return ok and n or "<Instance>"
    end
    if t == "table" then
        if depth >= 2 then return "{…}" end
        local parts, i = {}, 0
        for k, val in pairs(v) do
            i = i + 1
            if i > 8 then parts[#parts + 1] = "…"; break end
            parts[#parts + 1] = tostring(k) .. "=" .. brief(val, depth + 1)
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    return tostring(v)
end

-- ===== A. 候选 Remote =====
step("A 候选 Remote", function()
    log("[A] 名字匹配关键词的 Remote")
    local hits = 0
    for _, obj in ipairs(RS:GetDescendants()) do
        local ok, cn = pcall(function() return obj.ClassName end)
        if ok and (cn == "RemoteEvent" or cn == "RemoteFunction" or cn == "UnreliableRemoteEvent") then
            local hit, kw = matches(obj.Name)
            if hit then
                hits = hits + 1
                local okFull, full = pcall(function() return obj:GetFullName() end)
                log("  " .. (okFull and full or obj.Name) .. " [" .. cn .. "] <- " .. kw)
            end
        end
    end
    if hits == 0 then log("  (没有) —— 看 [E]") end
    log("")
end)

-- ===== B. Shop 数据 =====
step("B Shop 数据", function()
    log("[B] SharedAssets.Shop")
    local shared = RS:FindFirstChild("SharedAssets")
    if not shared then
        for _, obj in ipairs(RS:GetDescendants()) do
            if obj.Name == "SharedAssets" then shared = obj break end
        end
    end
    if not shared then log("  没找到 SharedAssets"); log(""); return end

    log("  路径: " .. shared:GetFullName())
    local names = {}
    for _, c in ipairs(shared:GetChildren()) do names[#names + 1] = c.Name .. "(" .. c.ClassName .. ")" end
    log("  子项: " .. table.concat(names, ", "))

    local shopMod = shared:FindFirstChild("Shop")
    if not shopMod then log("  没有 Shop"); log(""); return end
    if shopMod.ClassName ~= "ModuleScript" then
        log("  Shop 不是 ModuleScript (" .. shopMod.ClassName .. ")，跳过")
        log("")
        return
    end

    local ok, data = pcall(require, shopMod)
    if not ok or type(data) ~= "table" then
        log("  require 失败: " .. tostring(data))
        log("")
        return
    end

    local top = {}
    for k in pairs(data) do top[#top + 1] = tostring(k) end
    log("  顶层键: " .. table.concat(top, ", "))

    if type(data.LocalShops) == "table" then
        local keys = {}
        for k in pairs(data.LocalShops) do keys[#keys + 1] = tostring(k) end
        log("  LocalShops: " .. table.concat(keys, ", "))
        for _, key in ipairs(keys) do
            local entry = data.LocalShops[key]
            if type(entry) == "table" then
                local info = entry.ShopInfo or {}
                log("    - " .. key .. " | Currency=" .. tostring(info.Currency)
                    .. " | Items=" .. tostring(entry.Items and "有" or "无"))
            end
        end
    end

    for k, v in pairs(data) do
        local low = string.lower(tostring(k))
        if string.find(low, "furn", 1, true) or string.find(low, "house", 1, true)
            or string.find(low, "deco", 1, true) then
            log("  家具键 [" .. tostring(k) .. "] = " .. brief(v))
        end
    end
    log("")
end)

-- ===== C. 家具实例 =====
step("C 家具实例", function()
    log("[C] 名字含 furn/deco 的实例")
    local n = 0
    for _, obj in ipairs(RS:GetDescendants()) do
        local low = string.lower(obj.Name)
        if string.find(low, "furn", 1, true) or string.find(low, "deco", 1, true) then
            n = n + 1
            if n <= 30 then
                local okFull, full = pcall(function() return obj:GetFullName() end)
                log("  " .. (okFull and full or obj.Name) .. " [" .. obj.ClassName .. "]")
            end
        end
        if n >= 30 then break end
    end
    if n == 0 then log("  (无)") end
    log("")
end)

-- ===== D/E. 调用记录 =====
step("D 安装 hook", function()
    log("[D] 命中关键词的调用")
    local hmm = hookmetamethod
    local gnm = getnamecallmethod
    if type(hmm) ~= "function" or type(gnm) ~= "function" then
        log("  执行器不支持 hookmetamethod")
        log("")
        return
    end

    local old
    local busy = false
    old = hmm(game, "__namecall", function(self, ...)
        if busy then return old(self, ...) end
        local method = gnm()
        if method ~= "FireServer" and method ~= "InvokeServer" then
            return old(self, ...)
        end

        busy = true
        pcall(function()
            local cn = self.ClassName
            if cn ~= "RemoteEvent" and cn ~= "RemoteFunction" and cn ~= "UnreliableRemoteEvent" then return end

            local nm = self.Name
            if SEEN[nm] == nil and seenCount < 150 then
                SEEN[nm] = 0
                seenCount = seenCount + 1
            end
            if SEEN[nm] ~= nil then SEEN[nm] = SEEN[nm] + 1 end

            local hit, kw = matches(nm)
            if not hit then return end

            local args = { ... }
            local parts = {}
            for i = 1, math.min(#args, 6) do parts[#parts + 1] = "a" .. i .. "=" .. brief(args[i]) end
            log("[" .. nowStr() .. "] " .. method .. " " .. nm .. " (" .. kw .. ")  " .. table.concat(parts, " "))
        end)
        busy = false
        return old(self, ...)
    end)
    log("  hook 已装好（原样放行）")
    log("")
end)

-- ===== 报告与复制 =====
local function buildReport()
    local lines = { table.concat(OUT, "\n"), "", "[E] 本次调用过的 Remote（去重，按次数）" }
    local arr = {}
    for name, count in pairs(SEEN) do arr[#arr + 1] = { name, count } end
    table.sort(arr, function(a, b) return a[2] > b[2] end)
    if #arr == 0 then
        lines[#lines + 1] = "  (还没记录到调用 —— 打开商店后再复制)"
    else
        for i = 1, math.min(#arr, 80) do
            lines[#lines + 1] = "  " .. arr[i][2] .. "x  " .. arr[i][1]
        end
    end
    if #ERRORS > 0 then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "[!] 探针内部错误"
        for _, e in ipairs(ERRORS) do lines[#lines + 1] = "  " .. e end
    end
    return table.concat(lines, "\n")
end

local copied, clipCount = toClipboard(buildReport())
print("[探针] 首次复制: " .. tostring(copied) .. "（可用剪贴板函数 " .. tostring(clipCount) .. " 个）")
if not copied then
    print("[探针] 剪贴板不可用，直接打印报告：")
    print("-----")
    print(buildReport())
    print("-----")
end

later(function()
    local last = #OUT
    while true do
        pause(2)
        if #OUT ~= last then
            last = #OUT
            local ok = toClipboard(buildReport())
            print("[探针] 刷新（" .. #OUT .. " 行 / " .. seenCount .. " 个 Remote）复制=" .. tostring(ok))
        end
    end
end)
