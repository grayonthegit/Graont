-- np2.lua  read-only dungeon probe (sync, no task/await, mobile-safe)
local RS=game:GetService("ReplicatedStorage")
local WS=game:GetService("Workspace")
local LP=game:GetService("Players").LocalPlayer

local sg=Instance.new("ScreenGui")
sg.Name="NPProbe"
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

local function brief(v)
  if type(v)=="Instance" then return "I("..v.Name..")" end
  if type(v)=="table" then
    local p,n={},0
    for k,x in pairs(v) do
      n=n+1
      if n>6 then p[#p+1]="..." break end
      if type(x)=="Instance" and x:IsA("ValueBase") then p[#p+1]=tostring(k).."="..tostring(x.Value)
      elseif type(x)=="Instance" then p[#p+1]=tostring(k).."=I("..x.Name..")"
      else p[#p+1]=tostring(k).."="..tostring(x) end
    end
    return "{"..table.concat(p,",").."}"
  end
  local s=tostring(v)
  if #s>36 then s=s:sub(1,34)..".." end
  return s
end

local function attrs(o)
  local ok,a=pcall(function() return o:GetAttributes() end)
  if not ok or type(a)~="table" then return nil end
  local p={}
  for k,v in pairs(a) do p[#p+1]=tostring(k).."="..tostring(v) end
  if #p==0 then return nil end
  return table.concat(p," ")
end

local K={"reindeer","sleigh","present","gift","klaus","santa","north","pole","winter","ride","mount","throw","aim","align","circle","ring","target","marker","portal","trigger","gate","shield","boss","snow","ice"}
local function hit(s)
  s=tostring(s):lower()
  for i=1,#K do if s:find(K[i],1,true) then return true end end
  return false
end

local function rel(o)
  local p,c,n={},o,0
  while c and c~=WS and n<3 do p[#p+1]=c.Name c=c.Parent n=n+1 end
  local q={}
  for i=#p,1,-1 do q[#q+1]=p[i] end
  return table.concat(q,"/")
end

local function walk(root,budget,fn)
  local q,h,v={root},1,0
  while h<=#q and v<budget do
    local o=q[h] h=h+1
    local ok,ks=pcall(function() return o:GetChildren() end)
    if ok and ks then
      for i=1,#ks do
        local c=ks[i]
        v=v+1
        fn(c)
        q[#q+1]=c
      end
    end
  end
  return v
end

local function names(o,cap)
  if not o then return "none" end
  local n={}
  for _,c in ipairs(o:GetChildren()) do n[#n+1]=c.Name end
  if cap and #n>cap then
    local m={}
    for i=1,cap do m[i]=n[i] end
    m[#m+1]="..."
    return table.concat(m,",")
  end
  return table.concat(n,",")
end

-- scan
add("PID="..game.PlaceId.." MID="..tostring(WS:GetAttribute("MissionId")).." CLR="..tostring(WS:GetAttribute("MissionCleared")))
add("WSattr: "..tostring(attrs(WS) or "none"))
local okP,party=pcall(function()
  local r=RS:FindFirstChild("Remotes")
  local rf=r and r:FindFirstChild("Party_GetPartyData")
  if rf then return rf:InvokeServer() end
end)
add("Party: "..(okP and brief(party) or "fail"))
add("PlrAttr: "..tostring(attrs(LP) or "none"))
local ch=LP.Character
if ch then add("CharAttr: "..tostring(attrs(ch) or "none")) end
add("WS: "..names(WS,40))
local mo=WS:FindFirstChild("MissionObjects")
add("MO: "..names(mo,50))
local mobs=WS:FindFirstChild("Mobs")
add("Mobs: "..names(mobs,50))

local rem=RS:FindFirstChild("Remotes")
if rem then
  local hs,tot={},0
  for _,c in ipairs(rem:GetChildren()) do
    tot=tot+1
    local low=c.Name:lower()
    if hit(low) or low:find("eventboss",1,true) or low:find("mob_event",1,true) then
      hs[#hs+1]=c.Name..":"..c.ClassName:sub(1,1)
    end
  end
  add("Remotes tot="..tot.." hit="..#hs)
  for i=1,math.min(#hs,30) do add("  "..hs[i]) end
end
local cl=RS:FindFirstChild("Client")
if cl then add("Client: "..names(cl,40)) end
local ms=RS:FindFirstChild("MissionScripts")
if ms then add("MScripts: "..names(ms,20)) end

local found,seen,texts={},{},{}
local th={"reindeer","present","klaus","ride","throw","click","tap","aim","align","circle","sleigh"}
local function visit(d)
  local nm=d.Name
  if hit(nm) then
    local p=rel(d)
    if not seen[p] then
      seen[p]=true
      local ex=""
      if d:IsA("BasePart") then
        local v=d.Position
        ex=string.format(" @%.0f,%.0f,%.0f",v.X,v.Y,v.Z)
      end
      local a=attrs(d)
      if a then ex=ex.." ["..a:sub(1,28).."]" end
      found[#found+1]=p.." ("..d.ClassName..")"..ex
    end
  end
  if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("BillboardGui") then
    local tx=""
    if d:IsA("TextLabel") or d:IsA("TextButton") then tx=tostring(d.Text) end
    local low=(nm.." "..tx):lower()
    for i=1,#th do
      if low:find(th[i],1,true) then
        texts[#texts+1]=rel(d).." "..d.ClassName.." \""..tx:sub(1,26).."\""
        break
      end
    end
  end
end
local sc=walk(WS,1000,visit)
if mo then sc=sc+walk(mo,500,visit) end
if mobs then sc=sc+walk(mobs,250,visit) end
add("Scene scanned="..sc.." hit="..#found)
for i=1,math.min(#found,40) do add("  "..found[i]) end
add("SceneText hit="..#texts)
for i=1,math.min(#texts,12) do add("  "..texts[i]) end

local pg=LP:FindFirstChild("PlayerGui")
if pg then
  add("PlayerGui: "..names(pg,30))
  local uk={"reindeer","present","gift","klaus","santa","ride","throw","aim","align","circle","ring","target","timer","meter","qte","skill","sleigh"}
  local uh,rot={},{}
  walk(pg,700,function(d)
    if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("ImageButton") or d:IsA("ImageLabel") or d:IsA("Frame") then
      local tx=""
      if d:IsA("TextLabel") or d:IsA("TextButton") then pcall(function() tx=d.Text end) end
      local low=(d.Name.." "..tx):lower()
      for i=1,#uk do
        if low:find(uk[i],1,true) then
          local h=""
          if d:IsA("GuiObject") and not d.Visible then h="(H)" end
          uh[#uh+1]=rel(d).." "..d.ClassName..h.." \""..tx:sub(1,20).."\""
          break
        end
      end
      if d:IsA("GuiObject") and d.Visible then
        local r=0
        pcall(function() r=d.Rotation end)
        if math.abs(r)>0.1 then rot[#rot+1]=rel(d).." rot="..string.format("%.1f",r) end
      end
    end
  end)
  add("UI hit="..#uh.." rot="..#rot)
  for i=1,math.min(#uh,20) do add("  "..uh[i]) end
  for i=1,math.min(#rot,10) do add("  R "..rot[i]) end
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
