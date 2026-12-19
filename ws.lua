-- ws.lua  Winterfall snowstorm mechanic probe (read-only, sync, <8KB)
local RS=game:GetService("ReplicatedStorage")
local WS=game:GetService("Workspace")
local LP=game:GetService("Players").LocalPlayer

local sg=Instance.new("ScreenGui")
sg.Name="WSProbe"
sg.ResetOnSpawn=false
pcall(function() sg.Parent=game:GetService("CoreGui") end)
if not sg.Parent then sg.Parent=LP:WaitForChild("PlayerGui") end
local fr=Instance.new("Frame")
fr.Size=UDim2.new(0,358,0,412)
fr.Position=UDim2.new(0,8,0,50)
fr.BackgroundColor3=Color3.fromRGB(20,14,34)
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
  if not ok or type(a)~="table" then return "" end
  local p={}
  for k,v in pairs(a) do p[#p+1]=tostring(k).."="..tostring(v) end
  if #p==0 then return "" end
  return "["..table.concat(p," ").."]"
end

local function rel(o,root,n)
  local p,c={},o,0
  while c and c~=root and n and c~=WS do p[#p+1]=c.Name c=c.Parent n=n-1 end
  local q={}
  for i=#p,1,-1 do q[#q+1]=p[i] end
  return table.concat(q,"/")
end

local function pv(o)
  local s=o.ClassName
  if o:IsA("BasePart") then
    local p=o.Position
    local z=o.Size
    s=s..string.format(" @%.0f,%.0f,%.0f sz%.0fx%.0fx%.0f",p.X,p.Y,p.Z,z.X,z.Y,z.Z)
    if o.Transparency>0.05 then s=s.." tr"..string.format("%.1f",o.Transparency) end
    if not o.CanCollide then s=s.." nc" end
  end
  local a=attrs(o)
  if a~="" then s=s.." "..a end
  return s
end

local function vals(o,cap)
  local out,n={},0
  local ok,ks=pcall(function() return o:GetChildren() end)
  if not ok then return "" end
  for _,c in ipairs(ks) do
    n=n+1
    if cap and n>cap then out[#out+1]="..." break end
    local extra=""
    local okV,v=pcall(function() return c.Value end)
    if okV and (type(v)=="number" or type(v)=="string" or type(v)=="boolean") then extra="="..tostring(v) end
    out[#out+1]=c.Name..":"..c.ClassName..extra
  end
  return table.concat(out,", ")
end

local function desc(root,cap)
  if not root then return end
  local n=0
  add("-- "..root.Name.." ["..root.ClassName.."] "..pv(root))
  if root:IsA("Model") then
    local ok,p=pcall(function() return root:GetPivot().Position end)
    if ok then add("   pivot="..string.format("%.0f,%.0f,%.0f",p.X,p.Y,p.Z)) end
  end
  local ok,d=pcall(function() return root:GetDescendants() end)
  if not ok or not d then return end
  for _,c in ipairs(d) do
    n=n+1
    if n>cap then add("   ...more"); break end
    local line="   "..rel(c,root,4).." "..pv(c)
    if c:IsA("ProximityPrompt") then
      line=line.." act="..tostring(c.ActionText).." obj="..tostring(c.ObjectText)
    elseif c:IsA("ClickDetector") then
      line=line.." click"
    elseif c:IsA("BillboardGui") then
      line=line.." billboard"
    elseif c:IsA("StringValue") or c:IsA("NumberValue") or c:IsA("BoolValue") or c:IsA("IntValue") then
      line=line.." ="..tostring(c.Value)
    end
    add(line)
  end
end

local function scan()
  add("Snowstorm="..tostring(WS:GetAttribute("WinterfallSnowstorm")).." Aurora="..tostring(WS:GetAttribute("WinterfallAurora")))
  add("WSattr: "..attrs(WS))
  local mobs=WS:FindFirstChild("Mobs")
  if mobs then add("Mobs: "..vals(mobs,12)) end

  add("== STORM PARTS ==")
  for _,nm in ipairs({"WinterfallSnowfall","WinterfallSnowfallArena","WinterfallParticles"}) do
    local o=WS:FindFirstChild(nm,true)
    if o then add(nm.." -> "..rel(o,WS,4).." "..pv(o)) else add(nm..": none") end
  end
  local c=WS:FindFirstChild("WinterfallCrystal")
  add("== CRYSTAL ==")
  if c then desc(c,36) else add("no WinterfallCrystal") end

  add("== ORBS ==")
  local oc=0
  for _,o in ipairs(WS:GetChildren()) do
    local low=o.Name:lower()
    if low:find("shadow",1,true) then
      -- skip shadow orbs; they are always present and not relevant
    elseif low:find("orb",1,true) or low:find("heal",1,true) or low:find("buff",1,true) then
      oc=oc+1
      if oc<=12 then add(o.Name.." "..pv(o).." kids: "..vals(o,6)) end
    end
  end
  add("orbLike="..oc.." HealthBuffOrb="..tostring(WS:FindFirstChild("HealthBuffOrb")~=nil))
  local hb=WS:FindFirstChild("HealthBuffOrb")
  if hb then add("HB kids: "..vals(hb,8)) end

  add("== CHAR ==")
  local ch=LP.Character
  if ch then
    add("CharAttr: "..attrs(ch))
    local hp=ch:FindFirstChild("HealthProperties")
    if hp then add("HP: "..vals(hp,8)) else add("HP: none") end
    local st=ch:FindFirstChild("Status")
    if st then add("Status: "..vals(st,12)) else add("Status: none") end
    local ca=ch:FindFirstChild("Collider")
    if ca then add("Collider "..pv(ca)) end
  end
  add("PlrAttr: "..attrs(LP))

  add("== GUI ==")
  local pg=LP:FindFirstChild("PlayerGui")
  if pg then
    local mo=pg:FindFirstChild("MissionObjective")
    if mo then
      local texts={}
      for _,d in ipairs(mo:GetDescendants()) do
        if d:IsA("TextLabel") or d:IsA("TextButton") then
          local t=string.gsub(tostring(d.Text),"\n"," ")
          if #t>0 then texts[#texts+1]=t:sub(1,40) end
        end
      end
      add("MissionObjective texts: "..table.concat(texts," | "))
    end
    local btns,txts={},{}
    local d2=pg:GetDescendants()
    for _,d in ipairs(d2) do
      if d:IsA("TextButton") and d.Visible then
        local t=string.gsub(tostring(d.Text),"\n"," ")
        btns[#btns+1]=d.Name.." \""..t:sub(1,18).."\""
      elseif (d:IsA("TextLabel")) and d.Visible then
        local t=string.gsub(tostring(d.Text),"\n"," ")
        local low=t:lower()
        if low:find("heal",1,true) or low:find("frost",1,true) or low:find("crystal",1,true) or low:find("pulse",1,true) or low:find("storm",1,true) or low:find("snow",1,true) then
          txts[#txts+1]=t:sub(1,40)
        end
      end
    end
    add("Buttons("..#btns.."): "..table.concat(btns," | "):sub(1,130))
    add("BannerTexts: "..table.concat(txts," | "):sub(1,130))
  end

  add("== REMOTES ==")
  local rem=RS:FindFirstChild("Remotes")
  if rem then
    local hs={}
    for _,o in ipairs(rem:GetChildren()) do
      local low=o.Name:lower()
      if low:find("winterfall",1,true) or low:find("snowstorm",1,true) or low:find("crystal",1,true) or low:find("snowflake",1,true) or low:find("frostpulse",1,true) or low:find("heal",1,true) then
        hs[#hs+1]=o.Name..":"..o.ClassName:sub(1,1)
      end
    end
    add("hit="..#hs.." "..table.concat(hs,","):sub(1,130))
  end
  local ms=RS:FindFirstChild("MissionScripts")
  local m58=ms and ms:FindFirstChild("58")
  if m58 then add("MissionScripts.58: "..vals(m58,15)) end
end

local ok,err=pcall(scan)
if not ok then add("ERR: "..tostring(err)) end

local pages,cur={},{}
for i=1,#L do
  cur[#cur+1]=L[i]
  if #cur>=21 then pages[#pages+1]=table.concat(cur,"\n") cur={} end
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
