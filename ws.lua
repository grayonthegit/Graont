-- np10.lua  Winterfall floor-height probe (read-only, live refresh 0.5s)
-- During "Hide behind the ice shields!" it raycasts down at each IceWall Ring's XZ
-- (excluding the IceWall model itself and the player) to find the real floor Y.
local RS=game:GetService("ReplicatedStorage")
local WS=game:GetService("Workspace")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:FindFirstChild("PlayerGui")

local sg=Instance.new("ScreenGui")
sg.Name="NP10Probe"
sg.ResetOnSpawn=false
pcall(function() sg.Parent=game:GetService("CoreGui") end)
if not sg.Parent then sg.Parent=PG end
local fr=Instance.new("Frame")
fr.Size=UDim2.new(0,358,0,430)
fr.Position=UDim2.new(0,8,0,30)
fr.BackgroundColor3=Color3.fromRGB(16,12,30)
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
  b.Size=UDim2.new(0,52,0,26)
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
local bNext=btn(">",66)
local bClose=btn("X",124)

local pages={}
local pi=1
local lines={}
local function add(s)
  s=tostring(s)
  for i=1,#s,45 do lines[#lines+1]=s:sub(i,i+44) end
end
local function rebuild()
  pages={}
  local cur={}
  for i=1,#lines do
    cur[#cur+1]=lines[i]
    if #cur>=23 then pages[#pages+1]=table.concat(cur,"\n") cur={} end
  end
  if #cur>0 then pages[#pages+1]=table.concat(cur,"\n") end
  if #pages==0 then pages[1]="empty" end
  if pi>#pages then pi=#pages end
  if pi<1 then pi=1 end
  lb.Text="["..pi.."/"..#pages.."]\n"..pages[pi]
end
local function c3(p)
  if not p then return "?" end
  return string.format("%.0f,%.0f,%.0f",p.X,p.Y,p.Z)
end
local function posOf(o)
  if o:IsA("BasePart") then return o.Position end
  local ok,p=pcall(function() return o:GetPivot().Position end)
  return ok and p or nil
end
local function pathOf(o)
  local p,c={},o
  while c and c~=WS and #p<3 do p[#p+1]=c.Name c=c.Parent end
  local q={}
  for i=#p,1,-1 do q[#q+1]=p[i] end
  return table.concat(q,"/")
end
local function floorHit(x,fromY,z,excludeList)
  local rp=RaycastParams.new()
  rp.FilterType=Enum.RaycastFilterType.Exclude
  rp.FilterDescendantsInstances=excludeList
  local ok,hit=pcall(function()
    return WS:Raycast(Vector3.new(x,fromY,z),Vector3.new(0,-260,0),rp)
  end)
  if not ok then return "err" end
  if not hit then return "nil" end
  local inst=hit.Instance
  local sz=inst:IsA("BasePart") and inst.Size or nil
  return string.format("%.1f %s %s",hit.Position.Y,pathOf(inst),sz and ("sz"..string.format("%.0fx%.0fx%.0f",sz.X,sz.Y,sz.Z)) or "")
end

local function scan()
  lines={}
  local attrS=tostring(WS:GetAttribute("WinterfallSnowstorm"))
  local attrA=tostring(WS:GetAttribute("WinterfallAurora"))
  add("t="..string.format("%.1f",tick()%10000).." Snowstorm="..attrS.." Aurora="..attrA)
  local bn=""
  local mo=PG and PG:FindFirstChild("MissionObjective")
  if mo then
    for _,d in ipairs(mo:GetDescendants()) do
      if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible then
        local ok,t=pcall(function() return d.Text end)
        if ok and t and #t>0 then
          bn=bn.."["..tostring(t):gsub("\n"," "):sub(1,28).."]"
        end
        if #bn>80 then break end
      end
    end
  end
  add("Banner: "..bn)
  local ch=LP.Character
  local col=ch and ch:FindFirstChild("Collider")
  if col then add("Player col: "..c3(col.Position)) end
  local mobs=WS:FindFirstChild("Mobs")
  local boss=nil
  if mobs then
    for _,c in ipairs(mobs:GetChildren()) do
      if c.Name:find("IceDragon",1,true) or c.Name:find("Winter",1,true) then boss=c break end
    end
    if not boss then
      for _,c in ipairs(mobs:GetChildren()) do
        if c:FindFirstChild("Collider",true) then boss=c break end
      end
    end
  end
  local bossCol=boss and boss:FindFirstChild("Collider",true)
  if bossCol then
    add("Boss "..boss.Name:sub(1,22).." col: "..c3(bossCol.Position).." sz"..string.format("%.0fx%.0fx%.0f",bossCol.Size.X,bossCol.Size.Y,bossCol.Size.Z))
  else
    add("Boss: none")
  end
  local names={"IceWall","IgnisShield","ZeroShield","ShieldEgg","EggShield"}
  local walls={}
  for _,c in ipairs(WS:GetChildren()) do
    for _,n in ipairs(names) do
      if c.Name==n then walls[#walls+1]=c break end
    end
  end
  if #walls==0 then add("no IceWall-like objects") end
  local baseExclude={}
  if ch then baseExclude[#baseExclude+1]=ch end
  for i,w in ipairs(walls) do
    baseExclude[#baseExclude+1]=w
    local Ring=nil
    for _,d in ipairs(w:GetDescendants()) do
      if d.Name=="Ring" then Ring=d break end
    end
    if Ring and Ring:IsA("BasePart") then
      local p=Ring.Position
      local s=Ring.Size
      add("#"..i.." "..w.Name.."("..w.ClassName:sub(1,6)..") @"..c3(posOf(w)))
      add("  Ring @"..c3(p).." sz"..string.format("%.0fx%.0fx%.0f",s.X,s.Y,s.Z).." top="..string.format("%.0f",p.Y+s.Y/2).." bot="..string.format("%.0f",p.Y-s.Y/2))
      add("  ray1 +60: "..floorHit(p.X,p.Y+60,p.Z,baseExclude))
      add("  ray2 +32: "..floorHit(p.X,p.Y+32,p.Z,baseExclude))
      add("  ray3 ringY: "..floorHit(p.X,p.Y,p.Z,baseExclude))
    else
      add("#"..i.." "..w.Name.." no Ring")
    end
  end
  if col then
    local p=col.Position
    local ex={}
    if ch then ex[#ex+1]=ch end
    for _,w in ipairs(walls) do ex[#ex+1]=w end
    add("player ray +40: "..floorHit(p.X,p.Y+40,p.Z,ex))
    add("player ray -10: "..floorHit(p.X,p.Y-10,p.Z,ex))
  end
  rebuild()
end

task.spawn(function()
  while sg.Parent do
    pcall(scan)
    task.wait(0.5)
  end
end)
bPrev.MouseButton1Click:Connect(function() pi=pi-1 rebuild() end)
bNext.MouseButton1Click:Connect(function() pi=pi+1 rebuild() end)
bClose.MouseButton1Click:Connect(function() sg:Destroy() end)
pcall(scan)
