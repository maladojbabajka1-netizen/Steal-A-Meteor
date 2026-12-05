local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local player=Players.LocalPlayer
local remotes=RS:WaitForChild("MeteorRemotes")
local action=remotes:WaitForChild("Action")
local notify=remotes:WaitForChild("Notify")
local stateEvent=remotes:WaitForChild("State")
local gui=Instance.new("ScreenGui"); gui.Name="MeteorHUD"; gui.ResetOnSpawn=false; gui.Parent=player:WaitForChild("PlayerGui")
local function panel(name,size,pos,text)
 local l=Instance.new("TextLabel"); l.Name=name; l.Size=size; l.Position=pos; l.BackgroundColor3=Color3.fromRGB(22,28,42); l.BackgroundTransparency=.12
 l.TextColor3=Color3.new(1,1,1); l.TextScaled=true; l.Font=Enum.Font.GothamBold; l.Text=text; l.Parent=gui
 local c=Instance.new("UICorner"); c.CornerRadius=UDim.new(0,10); c.Parent=l; return l
end
local cash=panel("Cash",UDim2.fromOffset(220,48),UDim2.fromOffset(14,14),"$0")
local carry=panel("Carry",UDim2.fromOffset(260,40),UDim2.fromOffset(14,68),"No meteor carried")
local notice=panel("Notice",UDim2.fromOffset(350,48),UDim2.new(.5,-175,0,14),""); notice.Visible=false
local speed=Instance.new("TextButton"); speed.Size=UDim2.fromOffset(150,46); speed.Position=UDim2.new(1,-164,0,14); speed.BackgroundColor3=Color3.fromRGB(45,105,175)
speed.TextColor3=Color3.new(1,1,1); speed.TextScaled=true; speed.Font=Enum.Font.GothamBold; speed.Text="Buy Speed"; speed.Parent=gui
Instance.new("UICorner",speed).CornerRadius=UDim.new(0,10)
local function fmt(n)
 n=tonumber(n) or 0
 if n>=1e12 then return string.format("$%.2fT",n/1e12) elseif n>=1e9 then return string.format("$%.2fB",n/1e9) elseif n>=1e6 then return string.format("$%.2fM",n/1e6) elseif n>=1e3 then return string.format("$%.1fK",n/1e3) end
 return "$"..math.floor(n)
end
local function update(s) if not s then return end; cash.Text=fmt(s.Cash); carry.Text=s.Carrying and "METEOR CARRIED - RUN BACK!" or "No meteor carried" end
speed.Activated:Connect(function()
 local ok,success,msg=pcall(function() return action:InvokeServer("BuySpeed") end)
 if ok then notice.Text=tostring(msg); notice.Visible=true; task.delay(3,function() notice.Visible=false end) end
end)
notify.OnClientEvent:Connect(function(msg) notice.Text=tostring(msg); notice.Visible=true; task.delay(4,function() notice.Visible=false end) end)
stateEvent.OnClientEvent:Connect(update)
task.spawn(function() while true do local ok,success,s=pcall(function() return action:InvokeServer("GetState") end); if ok and success then update(s) end; task.wait(4) end end)
