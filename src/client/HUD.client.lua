local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("MeteorRemotes")
local actionRemote = remotes:WaitForChild("Action")
local notifyRemote = remotes:WaitForChild("Notify")

local gui = Instance.new("ScreenGui")
gui.Name = "MeteorHUD"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local cashLabel = Instance.new("TextLabel")
cashLabel.Name = "Cash"
cashLabel.Size = UDim2.fromOffset(240, 48)
cashLabel.Position = UDim2.fromOffset(16, 16)
cashLabel.BackgroundColor3 = Color3.fromRGB(20, 24, 35)
cashLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
cashLabel.TextScaled = true
cashLabel.Font = Enum.Font.GothamBold
cashLabel.Text = "$0"
cashLabel.Parent = gui

local notice = Instance.new("TextLabel")
notice.Size = UDim2.fromOffset(360, 42)
notice.Position = UDim2.new(0.5, -180, 0, 18)
notice.BackgroundColor3 = Color3.fromRGB(35, 40, 55)
notice.TextColor3 = Color3.fromRGB(255, 255, 255)
notice.TextScaled = true
notice.Font = Enum.Font.Gotham
notice.Visible = false
notice.Parent = gui

local function formatCash(value)
	value = math.floor(tonumber(value) or 0)
	if value >= 1e12 then return string.format("$%.2fT", value / 1e12) end
	if value >= 1e9 then return string.format("$%.2fB", value / 1e9) end
	if value >= 1e6 then return string.format("$%.2fM", value / 1e6) end
	if value >= 1e3 then return string.format("$%.1fK", value / 1e3) end
	return "$" .. tostring(value)
end

local function refresh()
	local ok, success, state = pcall(function()
		return actionRemote:InvokeServer("GetState")
	end)
	if ok and success and state then
		cashLabel.Text = formatCash(state.Cash)
	end
end

notifyRemote.OnClientEvent:Connect(function(message)
	notice.Text = tostring(message)
	notice.Visible = true
	task.delay(3, function()
		notice.Visible = false
	end)
end)

local stats = player:WaitForChild("leaderstats")
local cash = stats:WaitForChild("Cash")
cash.Changed:Connect(function(value)
	cashLabel.Text = formatCash(value)
end)

refresh()
