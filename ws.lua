-- np3.lua  North Pole phase 2 read-only probe (sync, no yield)
local RS=game:GetService("ReplicatedStorage")
local WS=game:GetService("Workspace")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:FindFirstChild("PlayerGui")

local sg=Instance.new("ScreenGui")
sg.Name="NP3Probe"
sg.ResetOnSpawn=false
pcall(function() sg.Parent=game:GetService("CoreGui") end)
if not sg.Parent then sg.Parent=PG end
local fr=Instance.new("Frame")
fr.Size=UDim2.new(0,358,0,418)
fr.Position=UDim2.new(0,8,0,40)
fr.BackgroundColor3=Color3.fromRGB(18,12,32)
fr.BorderSizePixel=0
fr.Parent=sg
local lb=Instance.new("TextLabel")
lb.Size=UDim2.new(1,-12,1,-44)
lb.Position=UDim2.fromOffset(6,6)
lb.BackgroundTransparency=1
lb.TextColor3=Color3.fromRGB(235,230,248)
lb.TextSize=10
lb.Font=Enum.Font.Code
lb.TextWrapped=true
lb.TextXAlignment=Enum.TextXAlignment.Left
lb.TextYAlignment=Enum.TextYAlignment.Top
lb.Text="scanning..."
lb.Parent=fr
local function btn(tx,x)
  local b=Instance.new("TextButton")
  b.Size=UDim2.new(0,56,0,26)
  b.Position=UDim2.new(0,x,1,-32)
  b.BackgroundColor3=Color3.fromRGB(68,44,110)
  b.BorderSizePixel=0
  b.TextColor3=Color3.fromRGB(255,255,255)
  b.TextSize=12
  b.Font=Enum.Font.Code
  b.Text=tx
  b.Parent=fr
  return b
end
local bPrev=btn("<",8)
local bNext=btn(">",68)
local bClose=btn("X",128)

local L={}
local function add(s)
  s=tostring(s)
  for i=1,#s,44 do L[#L+1]=s:sub(i,i+43) end
end

local function attrs(o)
  local ok,a=pcall(function() return o:GetAttributes() end)
  if not ok or type(a)~="table" then return nil end
  local p={}
  for k,v in pairs(a) do p[#p+1]=tostring(k).."="..tostring(v) end
  if #p==0 then return nil end
  return table.concat(p," ")
end

local function pos(d)
  if d:IsA("BasePart") then
    local p=d.Position
    return string.format(" @%.0f,%.0f,%.0f",p.X,p.Y,p.Z)
  end
  return ""
end

local function has(s)
  s=tostring(s):lower()
  local k={"event","skill","throw","present","attack","action","use","aim","click","fire","reindeer","sleigh","klaus","qte","tap"}
  for i=1,#k do if s:find(k[i],1,true) then return true end end
  return false
end

add("PID="..game.PlaceId.." MID="..tostring(WS:GetAttribute("MissionId")))
add("PLR: "..tostring(attrs(LP) or "none"))
add("WSa: "..tostring(attrs(WS) or "none"))
add("cap: fs="..type(firesignal).." VU="..type(VirtualUser).." m1="..type(mouse1click))

local mount=WS:FindFirstChild("SleighReindeerMount")
add("Mount: "..(mount and (mount.ClassName..pos(mount)) or "nil").." attr="..tostring(mount and attrs(mount) or "none"))
if mount then
  local n=0
  for _,d in ipairs(mount:GetDescendants()) do
    n=n+1
    if n<=24 then
      local ex=pos(d)
      if d:IsA("VehicleSeat") or d:IsA("Seat") then
        local ok,o=pcall(function() return d.Occupant and d.Occupant.Name or "none" end)
        ex=ex.." occ="..tostring(ok and o or "?")
      end
      local a=attrs(d)
      if a then ex=ex.." ["..a:sub(1,26).."]" end
      add("  "..d.Name.."("..d.ClassName..")"..ex)
    end
  end
  if n>24 then add("  ... total="..n) end
end

local mobs=WS:FindFirstChild("Mobs")
if mobs then
  local p={}
  for _,m in ipairs(mobs:GetChildren()) do
    local a=attrs(m)
    p[#p+1]=m.Name.."("..m.ClassName..")"..(a and ("["..a:sub(1,28).."]") or "")
  end
  add("Mobs: "..table.concat(p,", "))
end

local sk=PG and PG:FindFirstChild("KlausFinaleSkillCheck")
add("SkillCheck: "..(sk and (sk.ClassName.." attr="..tostring(attrs(sk) or "none")) or "nil"))
if sk then
  local n=0
  local function dump(d,dep)
    if n>=40 then return end
    n=n+1
    local ex=""
    if d:IsA("TextLabel") or d:IsA("TextButton") then
      local ok,t=pcall(function() return d.Text end)
      ex=" \""..tostring(ok and t or ""):sub(1,20).."\""
    end
    if d:IsA("GuiObject") then
      local ok,r=pcall(function() return d.Rotation end)
      local ok2,az=pcall(function() return d.AbsoluteRotation end)
      ex=ex.." r="..string.format("%.1f",ok and r or 0)
      if ok2 then ex=ex.."/az="..string.format("%.0f",az or 0) end
      if not d.Visible then ex=ex.." H" end
    end
    local a=attrs(d)
    if a then ex=ex.." ["..a:sub(1,22).."]" end
    add(string.rep(" ",math.min(dep,3))..d.Name.."("..d.ClassName..")"..ex)
    for _,c in ipairs(d:GetChildren()) do dump(c,dep+1) end
  end
  for _,c in ipairs(sk:GetChildren()) do dump(c,1) end
  if n>=40 then add("  ... cap 40") end
end

local mg=PG and PG:FindFirstChild("MainGui")
if mg then
  local out,n={},0
  local q,h={mg},1
  while h<=#q and n<500 do
    local o=q[h] h=h+1 n=n+1
    local ok,ks=pcall(function() return o:GetChildren() end)
    if ok then for _,c in ipairs(ks) do q[#q+1]=c end end
    if o:IsA("GuiButton") then
      local ok,t=pcall(function() return o.Text end)
      local tx=tostring(ok and t or "")
      if has(o.Name.." "..tx) and #out<14 then
        out[#out+1]=o.Name.."("..o.ClassName..") \""..tx:sub(1,16).."\""
      end
    end
  end
  add("MainGui btn hit="..#out..": "..table.concat(out," | "))
end

local mo=PG and PG:FindFirstChild("MissionObjective")
if mo then
  local out,n={},0
  local q,h={mo},1
  while h<=#q and n<120 do
    local o=q[h] h=h+1 n=n+1
    local ok,ks=pcall(function() return o:GetChildren() end)
    if ok then for _,c in ipairs(ks) do q[#q+1]=c end end
    if o:IsA("TextLabel") or o:IsA("TextButton") then
      local ok,t=pcall(function() return o.Text end)
      local tx=tostring(ok and t or "")
      if tx~="" and #out<10 then out[#out+1]=o.Name.."=\""..tx:sub(1,32).."\"" end
    end
  end
  add("MOtxt: "..table.concat(out," ; "))
end

local ter=WS:FindFirstChild("Terrain")
if ter then
  local out={}
  for _,c in ipairs(ter:GetChildren()) do
    local low=c.Name:lower()
    if low:find("klaus",1,true) or low:find("aim",1,true) then
      local a=attrs(c)
      out[#out+1]=c.Name.."("..c.ClassName..")"..pos(c)..(a and ("["..a:sub(1,20).."]") or "")
    end
  end
  add("TerrainKA: "..table.concat(out,", "))
end

local rem=RS:FindFirstChild("Remotes")
if rem then
  local keys={"klaus","santa","present","gift","throw","reindeer","sleigh","north","ride","finale","claus","xmas","eventboss"}
  local out={}
  for _,c in ipairs(rem:GetChildren()) do
    local low=c.Name:lower()
    for i=1,#keys do
      if low:find(keys[i],1,true) then
        out[#out+1]=c.Name..":"..c.ClassName:sub(1,1)
        break
      end
    end
  end
  add("Remotes hit="..#out)
  for i=1,math.min(#out,40) do add("  "..out[i]) end
end

local ms=RS:FindFirstChild("MissionScripts")
local m17=ms and ms:FindFirstChild("17")
if m17 then
  local out={}
  for _,c in ipairs(m17:GetDescendants()) do
    if #out<24 then out[#out+1]=c.Name..":"..c.ClassName:sub(1,1) end
  end
  add("MS17: "..table.concat(out,", "))
end

-- pages
local pages,cur={},{}
for i=1,#L do
  cur[#cur+1]=L[i]
  if #cur>=22 then pages[#pages+1]=table.concat(cur,"\n") cur={} end
end
if #cur>0 then pages[#pages+1]=table.concat(cur,"\n") end
if #pages==0 then pages[1]="empty" end
local pi=1
local function show()
  if pi>#pages then pi=#pages end
  if pi<1 then pi=1 end
  lb.Text="["..pi.."/"..#pages.."]\n"..pages[pi]
end
bPrev.MouseButton1Click:Connect(function() pi=pi-1 show() end)
bNext.MouseButton1Click:Connect(function() pi=pi+1 show() end)
bClose.MouseButton1Click:Connect(function() sg:Destroy() end)
show()
