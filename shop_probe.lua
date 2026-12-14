-- purchase_probe_v3.lua — 用 __namecall 元方法抓购买请求（RemoteSpy 标准方式）
-- 执行后买一件家具，捕获 FireServer/InvokeServer 参数
-- 每一步都写剪贴板，带步骤标记；捕获后立即恢复元方法；15 秒超时兜底
-- 若卡死：重进服务器 100% 清除

local R = {}
local function flush()
    local f = setclipboard or (type(_G)=="table" and _G.setclipboard) or (getfenv and getfenv().setclipboard)
    if f then pcall(f, table.concat(R, "\n")) end
end
local function log(s)
    table.insert(R, tostring(s))
    print("[buy3] " .. tostring(s))
    flush()
end

log("S1|脚本已加载")

local function brief(v, d)
    d = d or 0
    if d > 2 then return "..." end
    local t = type(v)
    if t == "string" or t == "number" or t == "boolean" then
        return t .. "(" .. tostring(v):sub(1, 45) .. ")"
    elseif t == "table" then
        local p, n = {}, 0
        for k, val in pairs(v) do
            n += 1
            if n > 12 then table.insert(p, "..."); break end
            table.insert(p, tostring(k) .. "=" .. brief(val, d+1))
        end
        return "{" .. table.concat(p, ",") .. "}"
    elseif t == "Instance" then
        return "Inst(" .. v:GetFullName() .. ")"
    end
    return t
end

local mt = getrawmetatable and getrawmetatable(game)
if not mt then log("S2|FAIL:getrawmetatable不可用"); return end
log("S2|元表已获取")

local old = mt.__namecall
local okRO, _ = pcall(setreadonly, mt, false)
if not okRO then log("S3|FAIL:setreadonly不可用"); return end
log("S3|元表已解锁")

local getMethod = getnamecallmethod or getnamecallmethod
if type(getMethod) ~= "function" then log("S4|FAIL:getnamecallmethod不可用"); return end
log("S4|方法获取函数可用")

local captured, MAX, active = 0, 12, true

local function restore()
    if not active then return end
    active = false
    pcall(function()
        mt.__namecall = old
        setreadonly(mt, true)
    end)
    log("S9|元方法已恢复 captured=" .. captured)
    log("=== END ===")
end

local newHook = function(self, ...)
    if active then
        local method = ""
        pcall(function() method = getMethod() end)
        if method == "FireServer" or method == "InvokeServer" then
            local name = ""
            pcall(function() name = self.Name end)
            captured += 1
            local args = table.pack(...)
            local parts = {}
            for i = 1, math.min(args.n, 10) do table.insert(parts, brief(args[i])) end
            log("S8|[" .. method .. " " .. captured .. "] " .. name .. "(" .. args.n .. "): " .. table.concat(parts, " | "))
            if captured >= MAX then task.defer(restore) end
        end
    end
    return old(self, ...)
end

local wrapped = (newcclosure or function(f) return f end)(newHook)
local okSet, err = pcall(function() mt.__namecall = wrapped end)
if not okSet then
    pcall(function() setreadonly(mt, true) end)
    log("S5|FAIL:设置__namecall失败:" .. tostring(err):sub(1,60))
    return
end
log("S5|__namecall已安装")
log("S6|请在15秒内购买一件家具")

task.delay(15, restore)
flush()
