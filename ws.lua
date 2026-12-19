-- np4.lua  KlausFinaleSkillCheck window monitor (small, ASCII)
local LP=game:GetService("Players").LocalPlayer
local PG=LP:FindFirstChild("PlayerGui")

local sg=Instance.new("ScreenGui")
sg.Name="NP4Probe"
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
  s=tostring(s)
  for i=1,#s,44 do L[#L+1]=s:sub(i,i+43) end
  rebuild()
end
local function rnd(n) return math.floor((tonumber(n) or 0)+0.5) end
local function guiPos(d)
  local ok,ax=pcall(function() return d.AbsolutePosition.X end)
  local _,ay=pcall(function() return d.AbsolutePosition.Y end)
  local _,w=pcall(function() return d.AbsoluteSize.X end)
  local _,h=pcall(function() return d.AbsoluteSize.Y end)
  local _,r=pcall(function() return d.Rotation end)
  return string.format(" %d,%d %dx%d r=%d", rnd(ax), rnd(ay), rnd(w), rnd(h), rnd(r))
end

add("cap mmAbs="..type(mousemoveabs).." mmRel="..type(mousemoverel).." m1c="..type(mouse1click).." m1p="..type(mouse1press).." m1r="..type(mouse1release).." fs="..type(firesignal).." VU="..type(VirtualUser))

local function dumpNode(d,dep,idx,out)
  if dep>5 then return end
  local cls=d.ClassName
  if cls=="Frame" or cls=="ImageLabel" or cls=="TextButton" or cls=="ImageButton" or cls=="TextLabel" then
    local vis="V"
    if d:IsA("GuiObject") and not d.Visible then vis="H" end
    local ex=""
    if d:IsA("GuiObject") then ex=guiPos(d) end
    if d:IsA("TextLabel") or d:IsA("TextButton") then
      local ok,t=pcall(function() return d.Text end)
      local tx=tostring(ok and t or "")
      if tx~="" then ex=ex.." \""..tx:sub(1,16).."\"" end
    end
    out[#out+1]=idx.." "..d.Name:sub(1,14).."("..cls..") "..vis..ex
  end
  local ci=0
  for _,c in ipairs(d:GetChildren()) do
    ci=ci+1
    dumpNode(c,dep+1,idx.."."..ci,out)
  end
end

task.spawn(function()
  local open=false
  local snaps=0
  local t0=os.clock()
  local lastBrief=0
  while os.clock()-t0<150 do
    local sk=PG and PG:FindFirstChild("KlausFinaleSkillCheck")
    local vis=false
    local en=true
    if sk then
      local ok,val=pcall(function() return sk.Enabled end)
      if ok then en=val end
      if en~=false then
        for _,c in ipairs(sk:GetChildren()) do
          if c:IsA("GuiObject") and c.Visible then vis=true break end
        end
      end
    end
    if vis and not open then
      open=true snaps=snaps+1
      add("== OPEN #"..snaps.." t="..string.format("%.2f",os.clock()-t0).." en="..tostring(en))
      local out={}
      dumpNode(sk,0,"0",out)
      for i=1,#out do add(out[i]) end
      lastBrief=0
    elseif vis and open then
      if os.clock()-lastBrief>=0.12 then
        lastBrief=os.clock()
        local rots={}
        for _,d in ipairs(sk:GetDescendants()) do
          if d:IsA("ImageLabel") and d.Visible then
            local ok,r=pcall(function() return d.Rotation end)
            if ok then rots[#rots+1]=string.format("%.0f",r) end
          end
        end
        local bp=""
        for _,d in ipairs(sk:GetDescendants()) do
          if d:IsA("TextButton") then
            local ok,pos=pcall(function() return d.AbsolutePosition end)
            local _,sz=pcall(function() return d.AbsoluteSize end)
            if ok and pos and sz then bp=string.format(" btn=%d,%d %dx%d",rnd(pos.X),rnd(pos.Y),rnd(sz.X),rnd(sz.Y)) end
            break
          end
        end
        add(string.format("t=%.2f rot=%s%s",os.clock()-t0,table.concat(rots,","),bp))
      end
    elseif (not vis) and open then
      open=false
      add("== CLOSE t="..string.format("%.2f",os.clock()-t0))
    end
    task.wait(0.05)
  end
  add("== DONE snaps="..snaps)
end)

bPrev.MouseButton1Click:Connect(function() pi=pi-1 rebuild() end)
bNext.MouseButton1Click:Connect(function() pi=pi+1 rebuild() end)
bClose.MouseButton1Click:Connect(function() sg:Destroy() end)
rebuild()
