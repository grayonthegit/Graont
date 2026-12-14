-- furniture_probe.lua — 只读探测家具商店数据源
-- 不购买、不 hook、不修改游戏状态
-- 结果实时写入剪贴板，执行完直接 Ctrl+V

local REPORT = {}
local function flush()
    local fn = setclipboard or (type(_G) == "table" and _G.setclipboard)
        or (getfenv and getfenv().setclipboard)
    if fn then pcall(fn, table.concat(REPORT, "\n")) end
end
local function log(s)
    local line = tostring(s)
    table.insert(REPORT, line)
    print("[furn] " .. line)
    flush()
end

local cloneRef = cloneref or clonereference or function(v) return v end
local RS = game:GetService("ReplicatedStorage")

log("=== 家具商店数据源探测（只读）===")

-- 1. Housing 相关 Remote
log("=== 1. Housing / Furniture 相关 Remote ===")
local remotes = RS:FindFirstChild("Remotes")
if remotes then
    for _, r in ipairs(remotes:GetDescendants()) do
        local n = string.lower(r.Name)
        if string.find(n, "housing") or string.find(n, "furniture") then
            log("  " .. r:GetFullName() .. " [" .. r.ClassName .. "]")
        end
    end
end

-- 2. SharedAssets.Housing 内容
log("=== 2. SharedAssets.Housing ===")
local shared = RS:FindFirstChild("SharedAssets")
local housing = shared and shared:FindFirstChild("Housing")
if housing then
    for _, c in ipairs(housing:GetChildren()) do
        log("  " .. c.Name .. " [" .. c.ClassName .. "]")
    end
else
    log("  !! no SharedAssets.Housing")
end

-- 3. Client.Gui 的家具菜单
log("=== 3. Client.Gui 家具相关界面 ===")
local client = RS:FindFirstChild("Client")
if client then
    local guiObj = client:FindFirstChild("Gui")
    if guiObj then
        local ok, gui = pcall(require, cloneRef(guiObj))
        if ok and type(gui) == "table" and type(gui.Get) == "function" then
            for _, name in ipairs({"FurnitureShop", "Furniture", "Housing", "House"}) do
                local okGet, menu = pcall(function() return gui:Get(name) end)
                if okGet and menu then
                    log("  >> Get('" .. name .. "') OK: " .. type(menu))
                    if type(menu) == "table" then
                        local keys = {}
                        for k, v in pairs(menu) do
                            table.insert(keys, tostring(k) .. ":" .. type(v))
                        end
                        log("     keys: " .. table.concat(keys, ", "))
                    end
                else
                    log("  Get('" .. name .. "') failed")
                end
            end
        else
            log("  !! require(Client.Gui) failed: " .. tostring(gui))
        end
    else
        log("  !! no Client.Gui")
    end
else
    log("  !! no Client folder")
end

-- 4. ReplicatedStorage 里可能的家具模块
log("=== 4. 可能的家具数据模块 ===")
local function scanModules(root, label, depth)
    if depth > 3 or not root then return end
    for _, c in ipairs(root:GetChildren()) do
        local n = string.lower(c.Name)
        if string.find(n, "furniture") or string.find(n, "housing") then
            log("  " .. label .. "/" .. c.Name .. " [" .. c.ClassName .. "]")
            if c:IsA("ModuleScript") then
                local ok, data = pcall(require, cloneRef(c))
                if ok and type(data) == "table" then
                    local count = 0
                    for _ in pairs(data) do count += 1 end
                    log("     >> module loaded, top-level keys: " .. count)
                else
                    log("     require failed: " .. tostring(data):sub(1, 60))
                end
            end
        end
        if c:IsA("Folder") then scanModules(c, label .. "/" .. c.Name, depth + 1) end
    end
end
scanModules(RS, "ReplicatedStorage", 0)

-- 5. SharedAssets.Shop.Shops 内容（区别于 LocalShops）
log("=== 5. SharedAssets.Shop.Shops ===")
local shopFolder = shared and shared:FindFirstChild("Shop")
local shops = shopFolder and shopFolder:FindFirstChild("Shops")
if shops then
    for _, c in ipairs(shops:GetChildren()) do
        log("  " .. c.Name .. " [" .. c.ClassName .. "]")
    end
else
    log("  !! no Shops folder")
end

log("=== END — 贴回输出 ===")
flush()
