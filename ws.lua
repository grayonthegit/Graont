-- np8.lua  North Pole QTE UI logger: watches every KlausFinaleSkillCheck GUI and
-- records frame open/close, which ImageLabel turns yellow (and its color), button
-- centre moves, and text changes (INCOMING / PERFECT / Too slow). Read-only.
local LP=game:GetService("Players").LocalPlayer
local PG=LP:FindFirstChild("PlayerGui")

local sg=Instance.new("ScreenGui")
sg.Name="NP8Probe"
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
  if #L>600 then return end
  s=tostring(s)
  for i=1,#s,45 do L[#L+1]=s:sub(i,i+44) end
  rebuild()
end

local function hex(c)
  return string.format("%02x%02x%02x", math.floor((c.R or 0)*255+0.5), math.floor((c.G or 0)*255+0.5), math.floor((c.B or 0)*255+0.5))
end
local function isYellow(c)
  return c and c.R>0.72 and c.G>0.5 and c.B<0.85 and (c.R-c.B)>0.15
end
local function pathOf(d,root)
  local p,c={},d
  while c and c~=root do p[#p+1]=c.Name c=c.Parent end
  local q={}
  for i=#p,1,-1 do q[#q+1]=p[i] end
  return table.concat(q,"/")
end
local function brief(s)
  s=tostring(s)
  s=s:gsub("\n"," ")
  return s:sub(1,18)
end

add("np8 QTE log: GUIs/Frames/yellow/text")
add("legend F=frame open X=close Y=yellow")

local t0=os.clock()
local prevFrameVis={}
local prevYellow={}
local prevText={}
local prevGuiSet={}
local prevBtnPos={}
local frameIdx=0

local function scan()
  if not PG then return end
  local guis={}
  local guiList={}
  for _,g in ipairs(PG:GetChildren()) do
    if g.Name=="KlausFinaleSkillCheck" then
      guis[g]=g.Enabled and 1 or 0
      guiList[#guiList+1]=g
    end
  end
  local newGuis={}
  for _,g in ipairs(guiList) do newGuis[g]=true end
  local ng=0
  for g in pairs(guis) do ng=ng+1 end
  -- GUI count / enabled changes
  local sig=ng
  for _,g in ipairs(guiList) do sig=sig..":"..(g.Enabled and 1 or 0) end
  if sig~=prevGuiSet.sig then
    prevGuiSet.sig=sig
    add(string.format("t=%.2f GUIs=%d en=%s",os.clock()-t0,ng,table.concat((function() local e={} for _,g in ipairs(guiList) do e[#e+1]=g.Enabled and "1" or "0" end return e end)(),",")))
  end

  local nowFrame,nowYellow,nowText,nowBtn={},{},{},{}
  for gi,g in ipairs(guiList) do
    local cn=0
    for _,ch in ipairs(g:GetChildren()) do
      if ch:IsA("Frame") then
        cn=cn+1
        local key=g
        if ch.Visible then
          if not prevFrameVis[key] then
            local b=nil
            for _,d in ipairs(ch:GetDescendants()) do
              if d:IsA("GuiButton") then b=d break end
            end
            local pos="?"
            if b then
              local ok,p=pcall(function() return b.AbsolutePosition end)
              local ok2,s=pcall(function() return b.AbsoluteSize end)
              if ok and ok2 and p and s then
                pos=string.format("%d,%d",math.floor(p.X+s.X/2),math.floor(p.Y+s.Y/2))
              end
            end
            frameIdx=frameIdx+1
            add(string.format("t=%.2f F#%d g%d f%d sz%d btn %s",os.clock()-t0,frameIdx,gi,cn,math.floor(ch.AbsoluteSize.X+0.5),pos))
          end
          prevFrameVis[key]=true
          nowFrame[key]=true
          -- yellow + visible per image
          for _,d in ipairs(ch:GetDescendants()) do
            if d:IsA("ImageLabel") or d:IsA("ImageButton") then
              local okc,c=pcall(function() return d.ImageColor3 end)
              local y=(okc and isYellow(c)) and 1 or 0
              local key2=d
              local old=prevYellow[key2]
              nowYellow[key2]=y
              if old==nil then old=0 end
              if y~=old then
                add(string.format("t=%.2f Y%d %s v%d c=%s",os.clock()-t0,y,pathOf(d,g),d.Visible and 1 or 0,(okc and c) and hex(c) or "?"))
              end
            end
            if d:IsA("TextLabel") or d:IsA("TextButton") then
              local okT,tx=pcall(function() return d.Text end)
              if okT then
                local key3=d
                local ts=(d.Visible and "v" or "h")..":"..brief(tx)
                nowText[key3]=ts
                if prevText[key3]~=ts then
                  local old=prevText[key3] or ""
                  if old~=ts and (#ts>2 or old:sub(1,1)~="h") then
                    if (ts:sub(2)~="") or (old:sub(2)~="") then
                      add(string.format("t=%.2f T %s %s",os.clock()-t0,pathOf(d,g),ts))
                    end
                  end
                end
              end
            end
          end
        end
      end
    end
    if not prevFrameVis[g] then
      prevFrameVis[g]=false
    end
    if prevFrameVis[g] and not nowFrame[g] then
      add(string.format("t=%.2f X close g%d",os.clock()-t0,gi))
    end
    prevFrameVis[g]=nowFrame[g] and true or false
  end
  prevYellow=nowYellow
  prevText=nowText
end

task.spawn(function()
  while sg.Parent and os.clock()-t0<420 do
    pcall(scan)
    task.wait(0.03)
  end
  add("DONE")
end)
add("np8 started")

bPrev.MouseButton1Click:Connect(function() pi=pi-1 rebuild() end)
bNext.MouseButton1Click:Connect(function() pi=pi+1 rebuild() end)
bClose.MouseButton1Click:Connect(function() sg:Destroy() end)
rebuild()
