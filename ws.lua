-- np9.lua  Winterfall's Lair geometry probe (read-only, live refresh 0.5s)
-- Shows: banner text, snowstorm/aurora attrs, player/boss position, every
-- IceWall-like top-level object with its Ring/Marker/CircleIndicator parts and
-- a downward raycast under each Ring to find the floor height.
local WS=game:GetService("Workspace")
local LP=game:GetService("Players").LocalPlayer
local PG=LP:FindFirstChild("PlayerGui")

local sg=Instance.new("ScreenGui")
sg.Name="NP9Probe"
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
local function sz3(s)
  if not s then return "?" end
  return string.format("%.0fx%.0fx%.0f",s.X,s.Y,s.Z)
end
local function posOf(o)
  if o:IsA("BasePart") then return o.Position end
  local ok,p=pcall(function() return o:GetPivot().Position end)
  if ok and p then return p end
  return nil
end

local ray=RaycastParams.new()
ray.FilterType=Enum.RaycastFilterType.Exclude
local function floorAt(x,y,z)
  local ok,hit=pcall(function()
    return WS:Raycast(Vector3.new(x,y+250,z),Vector3.new(0,-600,0),ray)
  end)
  if not ok then return "err" end
  if not hit then return "nil" end
  return string.format("%.0f %s",hit.Position.Y,hit.Instance and hit.Instance.Name or "?")
end

local function scan()
  lines={}
  local attrS=tostring(WS:GetAttribute("WinterfallSnowstorm"))
  local attrA=tostring(WS:GetAttribute("WinterfallAurora"))
  add("t="..string.format("%.1f",tick()%10000))
  add("Snowstorm="..attrS.." Aurora="..attrA)
  -- banner
  local bn=""
  local mo=PG and PG:FindFirstChild("MissionObjective")
  if mo then
    for _,d in ipairs(mo:GetDescendants()) do
      if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible then
        local ok,t=pcall(function() return d.Text end)
        if ok and t and #t>0 then
          bn=bn.."["..tostring(t):gsub("\n"," "):sub(1,30).."]"
        end
        if #bn>90 then break end
      end
    end
  end
  add("Banner: "..bn)
  -- player & boss
  local ch=LP.Character
  local col=ch and ch:FindFirstChild("Collider")
  if col then
    local hpTxt=""
    local hp=ch:FindFirstChild("HealthProperties")
    if hp then
      local okV,v=pcall(function()
        local val=hp:FindFirstChild("Value") or hp:FindFirstChildOfClass("NumberValue")
        return val and val.Value
      end)
      if okV and v then hpTxt=" HP="..tostring(math.floor(v)) end
    end
    add("Player col: "..c3(col.Position)..hpTxt)
  end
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
  if boss then
    local bc=boss:FindFirstChild("Collider",true)
    add("Boss "..boss.Name:sub(1,22).." col: "..c3(bc and bc.Position))
  else
    add("Boss: none")
  end
  -- all icewall-like top-level objects
  local names={"IceWall","IgnisShield","ZeroShield","ShieldEgg","EggShield"}
  local found=0
  for _,c in ipairs(WS:GetChildren()) do
    for _,n in ipairs(names) do
      if c.Name==n then
        found=found+1
        local okA,a=pcall(function() return c:GetAttributes() end)
        local at=""
        if okA and type(a)=="table" then
          for k,v in pairs(a) do at=at.." "..tostring(k).."="..tostring(v) end
        end
        add("#"..found.." "..c.Name.."("..c.ClassName:sub(1,6)..") @"..c3(posOf(c)).." kids="..tostring(#c:GetChildren())..at:sub(1,26))
        local cnt=0
        for _,d in ipairs(c:GetDescendants()) do
          if d.Name=="Ring" or d.Name=="Marker" or d.Name=="CircleIndicator" then
            cnt=cnt+1
            if cnt<=8 then
              add("  "..d.Name.."("..d.ClassName:sub(1,6)..") @"..c3(posOf(d)).." sz"..sz3(d:IsA("BasePart") and d.Size))
            end
          end
        end
        for _,d in ipairs(c:GetDescendants()) do
          if d.Name=="Ring" and d:IsA("BasePart") then
            local p=d.Position
            add("  ray#"..found.." Ring-> "..floorAt(p.X,p.Y,p.Z))
          end
        end
        break
      end
    end
  end
  if found==0 then add("no IceWall-like objects") end
  if col then
    local p=col.Position
    add("ray under player -> "..floorAt(p.X,p.Y,p.Z))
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
