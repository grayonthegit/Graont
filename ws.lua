-- np5.lua  QTE timing recorder: logs ring rotations / labels while the circle shows.
-- Press < or > to flip pages. Tap MARK at the moment you tap the circle (right-aligned
-- timing); the last line records every rotation value at that exact moment.
local LP=game:GetService("Players").LocalPlayer
local PG=LP:FindFirstChild("PlayerGui")

local sg=Instance.new("ScreenGui")
sg.Name="NP5Probe"
sg.ResetOnSpawn=false
pcall(function() sg.Parent=game:GetService("CoreGui") end)
if not sg.Parent then sg.Parent=PG end
local fr=Instance.new("Frame")
fr.Size=UDim2.new(0,358,0,418)
fr.Position=UDim2.new(0,8,0,40)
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
lb.Text="listening..."
lb.Parent=fr
local function btn(tx,x,w)
  local b=Instance.new("TextButton")
  b.Size=UDim2.new(0,w or 52,0,26)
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
local bMark=btn("MARK",124,64)
local bClose=btn("X",196)

local L={}
local pages={}
local pi=1
local function rebuild()
  pages={}
  local cur={}
  for i=1,#L do
    cur[#cur+1]=L[i]
    if #cur>=22 then pages[#pages+1]=table.concat(cur,"\n") cur={} end
  end
  if #cur>0 then pages[#pages+1]=table.concat(cur,"\n") end
  if #pages==0 then pages[1]="listening..." end
  if pi>#pages then pi=#pages end
  if pi<1 then pi=1 end
  lb.Text="["..pi.."/"..#pages.."]\n"..pages[pi]
end
local function add(s)
  if #L>300 then return end
  s=tostring(s)
  for i=1,#s,44 do L[#L+1]=s:sub(i,i+43) end
  rebuild()
end

local function findRefs(sk)
  local fr0,r131,r61,r130,r91,inc,slow
  for _,d in ipairs(sk:GetDescendants()) do
    if d:IsA("Frame") and d.Parent==sk and not fr0 then
      fr0=d
    elseif d:IsA("ImageLabel") then
      local w=0
      pcall(function() w=d.AbsoluteSize.X end)
      w=math.floor(w+0.5)
      if w==131 and not r131 then r131=d
      elseif w==61 and not r61 then r61=d
      elseif w==130 and not r130 then r130=d
      elseif w==91 and not r91 then r91=d
      end
    elseif d:IsA("TextLabel") then
      local ok,t=pcall(function() return d.Text end)
      if ok and t=="INCOMING!" then inc=d
      elseif ok and t=="Too slow!" then slow=d end
    end
  end
  return fr0,r131,r61,r130,r91,inc,slow
end

local function rotOf(d)
  if not d then return -1 end
  local ok,r=pcall(function() return d.Rotation end)
  if ok and r then return math.floor(r+0.5) end
  return -1
end

local t0=os.clock()
local function snap()
  local sk=PG and PG:FindFirstChild("KlausFinaleSkillCheck")
  if not sk then return nil,false end
  local fr0,r131,r61,r130,r91,inc,slow=findRefs(sk)
  local F=fr0 and fr0.Visible and true or false
  local I=inc and inc.Visible and true or false
  local S=slow and slow.Visible and true or false
  local bx,by=0,0
  for _,d in ipairs(sk:GetDescendants()) do
    if d:IsA("TextButton") then
      local ok,p=pcall(function() return d.AbsolutePosition end)
      if ok and p then bx=math.floor(p.X+0.5) by=math.floor(p.Y+0.5) end
      break
    end
  end
  local line=string.format("t=%.2f F%d I%d S%d %d/%d/%d/%d %d,%d", os.clock()-t0, F and 1 or 0, I and 1 or 0, S and 1 or 0, rotOf(r131), rotOf(r61), rotOf(r130), rotOf(r91), bx, by)
  return line,F
end

add("cap fs="..type(firesignal).." m1="..type(mouse1click).." mm="..type(mousemoveabs))
add("legend: F=circle visible I=INCOMING S=TooSlow")
add("rots=131% / 61% / 130% / 91% (ring,inner,target,extra)")

task.spawn(function()
  local lastF=false
  local lastLog=0
  while os.clock()-t0<240 do
    local line,F=snap()
    if line then
      if F~=lastF then
        add(line)
        lastLog=os.clock()
        lastF=F
      elseif F and os.clock()-lastLog>=0.3 then
        add(line)
        lastLog=os.clock()
      end
    end
    task.wait(0.06)
  end
  add("DONE")
end)

bPrev.MouseButton1Click:Connect(function() pi=pi-1 rebuild() end)
bNext.MouseButton1Click:Connect(function() pi=pi+1 rebuild() end)
bMark.MouseButton1Click:Connect(function()
  local line=snap()
  add("MARK "..(line or "noSK"))
end)
bClose.MouseButton1Click:Connect(function() sg:Destroy() end)
rebuild()
