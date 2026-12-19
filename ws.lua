-- np7.lua  QTE color/visibility recorder: logs property changes of every object inside
-- KlausFinaleSkillCheck (ImageColor3 / ImageTransparency / Visible / UIStroke color)
-- so the "yellow overlap" moment can be identified from the UI state.
local LP=game:GetService("Players").LocalPlayer
local PG=LP:FindFirstChild("PlayerGui")

local sg=Instance.new("ScreenGui")
sg.Name="NP7Probe"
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
  if #L>320 then return end
  s=tostring(s)
  for i=1,#s,44 do L[#L+1]=s:sub(i,i+43) end
  rebuild()
end

local function hex(c)
  return string.format("%02x%02x%02x", math.floor((c.R or 0)*255+0.5), math.floor((c.G or 0)*255+0.5), math.floor((c.B or 0)*255+0.5))
end

local function nameOf(d)
  if d:IsA("GuiObject") then
    local ok,s=pcall(function() return d.AbsoluteSize end)
    if ok and s then
      return d.Name:sub(1,10).."("..math.floor(s.X+0.5).."x"..math.floor(s.Y+0.5)..")"
    end
  end
  return d.Name:sub(1,12).."("..d.ClassName:sub(1,6)..")"
end

local function sigOf(d)
  local pre=""
  if d:IsA("ImageLabel") or d:IsA("ImageButton") then
    local okC,c=pcall(function() return d.ImageColor3 end)
    local okT,t=pcall(function() return d.ImageTransparency end)
    pre="I v"..(d.Visible and 1 or 0)
    if okC and c then pre=pre.." c="..hex(c) end
    if okT and t then pre=pre.." tr="..string.format("%.2f",t) end
    local st=d:FindFirstChildOfClass("UIStroke")
    if st then
      local okS,sc=pcall(function() return st.Color end)
      local okST,stt=pcall(function() return st.Transparency end)
      if okS and sc then pre=pre.." s="..hex(sc) end
      if okST and stt then pre=pre.." str="..string.format("%.2f",stt) end
    end
    return pre
  elseif d:IsA("TextLabel") or d:IsA("TextButton") then
    local ok,t=pcall(function() return d.Text end)
    local tx=tostring(ok and t or "")
    return "T v"..(d.Visible and 1 or 0).." t="..tx:sub(1,14)
  elseif d:IsA("Frame") then
    local ok,bc=pcall(function() return d.BackgroundColor3 end)
    return "F v"..(d.Visible and 1 or 0)..(ok and bc and (" b="..hex(bc)) or "")
  elseif d:IsA("UIStroke") then
    local ok,sc=pcall(function() return d.Color end)
    return "S "..(ok and sc and hex(sc) or "?")
  end
  return nil
end

add("np7 color log: I=Image F=Frame T=Text c=color s=stroke")
add("legend c/s hex e.g. ffd94a = yellow")

local t0=os.clock()
local seen={}
task.spawn(function()
  while os.clock()-t0<240 do
    local sk=PG and PG:FindFirstChild("KlausFinaleSkillCheck")
    if sk then
      local now={}
      local descs=sk:GetDescendants()
      for i=1,#descs do
        local d=descs[i]
        local sig=sigOf(d)
        if sig then
          now[d]=sig
          local old=seen[d]
          if old~=sig then
            if old==nil then
              add(string.format("t=%.2f +%s %s", os.clock()-t0, nameOf(d), sig))
            else
              add(string.format("t=%.2f ~%s %s", os.clock()-t0, nameOf(d), sig))
            end
          end
        end
      end
      seen=now
    end
    task.wait(0.05)
  end
  add("DONE")
end)

bPrev.MouseButton1Click:Connect(function() pi=pi-1 rebuild() end)
bNext.MouseButton1Click:Connect(function() pi=pi+1 rebuild() end)
bClose.MouseButton1Click:Connect(function() sg:Destroy() end)
rebuild()
