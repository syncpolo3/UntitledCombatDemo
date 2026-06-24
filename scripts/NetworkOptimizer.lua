--[[
	╔══════════════════════════════════════════════════════════╗
	║       NETWORK OPTIMIZER & LAG SMOOTHER                  ║
	║       100% CLIENT-SIDED LocalScript                     ║
	║  Place in StarterPlayerScripts or StarterGui            ║
	║                                                          ║
	║  Features:                                               ║
	║  • Live ping monitor with history graph                  ║
	║  • Ping spike alerts                                     ║
	║  • Server hop (teleport to new server)                   ║
	║  • Character movement smoother during lag                ║
	║  • Other-player interpolation smoother                   ║
	║  • Network quality indicator                             ║
	║  • Actionable recommendations                            ║
	║  • RESET button to remove everything                     ║
	╚══════════════════════════════════════════════════════════╝
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ═══════════════════════════════════════════
-- CLEANUP REGISTRY
-- ═══════════════════════════════════════════
local connections = {}
local createdInstances = {}

local function track(conn)
	table.insert(connections, conn)
	return conn
end

local function trackInstance(inst)
	table.insert(createdInstances, inst)
	return inst
end

-- ═══════════════════════════════════════════
-- COLOR PALETTE
-- ═══════════════════════════════════════════
local C = {
	bg        = Color3.fromRGB(14, 16, 22),
	bgLight   = Color3.fromRGB(22, 25, 35),
	panel     = Color3.fromRGB(20, 22, 32),
	border    = Color3.fromRGB(45, 50, 68),
	accent    = Color3.fromRGB(90, 130, 255),
	accentDim = Color3.fromRGB(55, 80, 170),
	green     = Color3.fromRGB(60, 210, 110),
	yellow    = Color3.fromRGB(255, 200, 50),
	orange    = Color3.fromRGB(255, 135, 45),
	red       = Color3.fromRGB(255, 60, 60),
	text      = Color3.fromRGB(215, 215, 230),
	textDim   = Color3.fromRGB(130, 135, 160),
	resetBg   = Color3.fromRGB(170, 35, 35),
	resetHov  = Color3.fromRGB(215, 45, 45),
	btnBlue   = Color3.fromRGB(35, 110, 195),
	btnBlueH  = Color3.fromRGB(50, 140, 235),
	btnGreen  = Color3.fromRGB(30, 140, 80),
	btnGreenH = Color3.fromRGB(40, 175, 100),
}

-- ═══════════════════════════════════════════
-- UI HELPERS
-- ═══════════════════════════════════════════
local function corner(p, r)
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 8); c.Parent = p; return c
end
local function stroke(p, col, t)
	local s = Instance.new("UIStroke"); s.Color = col or C.border; s.Thickness = t or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = p; return s
end
local function pad(p, t, b, l, r)
	local u = Instance.new("UIPadding")
	u.PaddingTop = UDim.new(0,t or 8); u.PaddingBottom = UDim.new(0,b or 8)
	u.PaddingLeft = UDim.new(0,l or 10); u.PaddingRight = UDim.new(0,r or 10)
	u.Parent = p; return u
end

-- ═══════════════════════════════════════════
-- SCREEN GUI
-- ═══════════════════════════════════════════
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "NetworkOptimizer"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 998
screenGui.Parent = playerGui
trackInstance(screenGui)

-- ═══════════════════════════════════════════
-- MAIN FRAME
-- ═══════════════════════════════════════════
local mainFrame = Instance.new("Frame")
mainFrame.Name = "NetPanel"
mainFrame.Size = UDim2.new(0, 360, 0, 520)
mainFrame.Position = UDim2.new(1, -372, 0.5, -260)
mainFrame.BackgroundColor3 = C.bg
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui
corner(mainFrame, 12)
stroke(mainFrame, C.border, 1.5)

-- Shadow
local shadow = Instance.new("ImageLabel")
shadow.Size = UDim2.new(1, 30, 1, 30)
shadow.Position = UDim2.new(0, -15, 0, -15)
shadow.BackgroundTransparency = 1
shadow.ImageColor3 = Color3.fromRGB(0,0,0)
shadow.ImageTransparency = 0.6
shadow.Image = "rbxassetid://5554236805"
shadow.ScaleType = Enum.ScaleType.Slice
shadow.SliceCenter = Rect.new(23,23,277,277)
shadow.ZIndex = -1
shadow.Parent = mainFrame

-- ═══════════════════════════════════════════
-- TITLE BAR + DRAG
-- ═══════════════════════════════════════════
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 42)
titleBar.BackgroundColor3 = C.bgLight
titleBar.BorderSizePixel = 0
titleBar.Parent = mainFrame
corner(titleBar, 12)

local titleMask = Instance.new("Frame")
titleMask.Size = UDim2.new(1, 0, 0, 14)
titleMask.Position = UDim2.new(0, 0, 1, -14)
titleMask.BackgroundColor3 = C.bgLight
titleMask.BorderSizePixel = 0
titleMask.Parent = titleBar

local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -100, 1, 0)
titleLabel.Position = UDim2.new(0, 14, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "🌐 NETWORK OPTIMIZER"
titleLabel.TextColor3 = C.accent
titleLabel.TextSize = 14
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

-- Dragging
local dragging, dragStart, startPos
track(titleBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true; dragStart = input.Position; startPos = mainFrame.Position
	end
end))
track(UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - dragStart
		mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end))
track(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end))

-- Minimize
local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 28, 0, 28)
minBtn.Position = UDim2.new(1, -72, 0, 7)
minBtn.BackgroundColor3 = C.border
minBtn.Text = "—"; minBtn.TextColor3 = C.text; minBtn.TextSize = 14
minBtn.Font = Enum.Font.GothamBold; minBtn.BorderSizePixel = 0
minBtn.Parent = titleBar; corner(minBtn, 6)

local contentFrame -- forward declare
local isMin = false
track(minBtn.MouseButton1Click:Connect(function()
	isMin = not isMin
	if isMin then
		mainFrame.Size = UDim2.new(0, 360, 0, 42)
		minBtn.Text = "+"; if contentFrame then contentFrame.Visible = false end
	else
		mainFrame.Size = UDim2.new(0, 360, 0, 520)
		minBtn.Text = "—"; if contentFrame then contentFrame.Visible = true end
	end
end))

-- Reset button
local resetBtn = Instance.new("TextButton")
resetBtn.Size = UDim2.new(0, 28, 0, 28)
resetBtn.Position = UDim2.new(1, -38, 0, 7)
resetBtn.BackgroundColor3 = C.resetBg
resetBtn.Text = "✕"; resetBtn.TextColor3 = Color3.new(1,1,1)
resetBtn.TextSize = 14; resetBtn.Font = Enum.Font.GothamBold
resetBtn.BorderSizePixel = 0; resetBtn.Parent = titleBar; corner(resetBtn, 6)
track(resetBtn.MouseEnter:Connect(function() resetBtn.BackgroundColor3 = C.resetHov end))
track(resetBtn.MouseLeave:Connect(function() resetBtn.BackgroundColor3 = C.resetBg end))

-- ═══════════════════════════════════════════
-- CONTENT AREA
-- ═══════════════════════════════════════════
contentFrame = Instance.new("ScrollingFrame")
contentFrame.Name = "Content"
contentFrame.Size = UDim2.new(1, -16, 1, -52)
contentFrame.Position = UDim2.new(0, 8, 0, 46)
contentFrame.BackgroundTransparency = 1
contentFrame.BorderSizePixel = 0
contentFrame.ScrollBarThickness = 4
contentFrame.ScrollBarImageColor3 = C.accent
contentFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
contentFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
contentFrame.Parent = mainFrame

local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 8)
layout.Parent = contentFrame

-- ═══════════════════════════════════════════
-- SECTION BUILDER
-- ═══════════════════════════════════════════
local function makeSection(name, order, h)
	local s = Instance.new("Frame")
	s.Name = name; s.Size = UDim2.new(1, -8, 0, h or 100)
	s.BackgroundColor3 = C.panel; s.BorderSizePixel = 0; s.LayoutOrder = order
	s.Parent = contentFrame; corner(s, 8); stroke(s, C.border, 1); pad(s, 6, 6, 10, 10)
	return s
end

local function makeTitle(p, txt, y)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, 16); l.Position = UDim2.new(0, 0, 0, y or 0)
	l.BackgroundTransparency = 1; l.Text = txt; l.TextColor3 = C.accent
	l.TextSize = 12; l.Font = Enum.Font.GothamBold; l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = p; return l
end

local function makeStat(p, y, label)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 18); f.Position = UDim2.new(0, 0, 0, y)
	f.BackgroundTransparency = 1; f.Parent = p
	local n = Instance.new("TextLabel")
	n.Size = UDim2.new(0.55, 0, 1, 0); n.BackgroundTransparency = 1
	n.Text = label; n.TextColor3 = C.textDim; n.TextSize = 11
	n.Font = Enum.Font.Gotham; n.TextXAlignment = Enum.TextXAlignment.Left; n.Parent = f
	local v = Instance.new("TextLabel"); v.Name = "Value"
	v.Size = UDim2.new(0.45, 0, 1, 0); v.Position = UDim2.new(0.55, 0, 0, 0)
	v.BackgroundTransparency = 1; v.Text = "—"; v.TextColor3 = C.text; v.TextSize = 11
	v.Font = Enum.Font.GothamBold; v.TextXAlignment = Enum.TextXAlignment.Right; v.Parent = f
	return v
end

-- ═══════════════════════════════════════════
-- SEC 1: LIVE NETWORK STATS
-- ═══════════════════════════════════════════
local netSection = makeSection("NetStats", 1, 125)
makeTitle(netSection, "📡 NETWORK STATUS")

local pingVal     = makeStat(netSection, 22, "Current Ping")
local avgPingVal   = makeStat(netSection, 42, "Avg Ping (60s)")
local peakPingVal  = makeStat(netSection, 62, "Peak Ping (60s)")
local qualityVal   = makeStat(netSection, 82, "Connection Quality")
local jitterVal    = makeStat(netSection, 102, "Jitter (stability)")

-- ═══════════════════════════════════════════
-- SEC 2: PING GRAPH
-- ═══════════════════════════════════════════
local graphSection = makeSection("PingGraph", 2, 100)
makeTitle(graphSection, "📈 PING HISTORY (60 seconds)")

local graphFrame = Instance.new("Frame")
graphFrame.Name = "Graph"
graphFrame.Size = UDim2.new(1, 0, 0, 60)
graphFrame.Position = UDim2.new(0, 0, 0, 22)
graphFrame.BackgroundColor3 = C.bgLight
graphFrame.BorderSizePixel = 0
graphFrame.ClipsDescendants = true
graphFrame.Parent = graphSection
corner(graphFrame, 6)

-- Threshold line (150ms)
local threshLine = Instance.new("Frame")
threshLine.Size = UDim2.new(1, 0, 0, 1)
threshLine.BackgroundColor3 = C.red
threshLine.BackgroundTransparency = 0.6
threshLine.BorderSizePixel = 0
threshLine.Parent = graphFrame
-- Position set dynamically

local threshLabel = Instance.new("TextLabel")
threshLabel.Size = UDim2.new(0, 40, 0, 12)
threshLabel.BackgroundTransparency = 1
threshLabel.Text = "150ms"
threshLabel.TextColor3 = C.red
threshLabel.TextTransparency = 0.4
threshLabel.TextSize = 8
threshLabel.Font = Enum.Font.Code
threshLabel.Parent = graphFrame

-- Graph bars (60 bars for 60 seconds)
local GRAPH_BARS = 60
local graphBars = {}
local barWidth = 1 / GRAPH_BARS

for i = 1, GRAPH_BARS do
	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(barWidth, -1, 0, 0)
	bar.Position = UDim2.new(barWidth * (i - 1), 0, 1, 0)
	bar.AnchorPoint = Vector2.new(0, 1)
	bar.BackgroundColor3 = C.accent
	bar.BorderSizePixel = 0
	bar.Parent = graphFrame
	corner(bar, 1)
	graphBars[i] = bar
end

-- ═══════════════════════════════════════════
-- SEC 3: RECOMMENDATIONS
-- ═══════════════════════════════════════════
local recSection = makeSection("Recommendations", 3, 44)
recSection.AutomaticSize = Enum.AutomaticSize.Y
makeTitle(recSection, "💡 RECOMMENDATIONS")

local recLabel = Instance.new("TextLabel")
recLabel.Name = "RecText"
recLabel.Size = UDim2.new(1, 0, 0, 0)
recLabel.Position = UDim2.new(0, 0, 0, 22)
recLabel.AutomaticSize = Enum.AutomaticSize.Y
recLabel.BackgroundTransparency = 1
recLabel.Text = "Gathering data..."
recLabel.TextColor3 = C.textDim
recLabel.TextSize = 11
recLabel.Font = Enum.Font.Gotham
recLabel.TextXAlignment = Enum.TextXAlignment.Left
recLabel.TextWrapped = true
recLabel.Parent = recSection

-- ═══════════════════════════════════════════
-- SEC 4: TOOLS
-- ═══════════════════════════════════════════
local toolSection = makeSection("Tools", 4, 120)
makeTitle(toolSection, "🛠️ NETWORK TOOLS")

-- Server Hop Button
local hopBtn = Instance.new("TextButton")
hopBtn.Name = "HopBtn"
hopBtn.Size = UDim2.new(1, 0, 0, 32)
hopBtn.Position = UDim2.new(0, 0, 0, 22)
hopBtn.BackgroundColor3 = C.btnBlue
hopBtn.Text = "🔄  HOP TO A DIFFERENT SERVER"
hopBtn.TextColor3 = Color3.new(1,1,1)
hopBtn.TextSize = 12; hopBtn.Font = Enum.Font.GothamBold
hopBtn.BorderSizePixel = 0; hopBtn.Parent = toolSection; corner(hopBtn, 6)
track(hopBtn.MouseEnter:Connect(function() hopBtn.BackgroundColor3 = C.btnBlueH end))
track(hopBtn.MouseLeave:Connect(function() hopBtn.BackgroundColor3 = C.btnBlue end))

track(hopBtn.MouseButton1Click:Connect(function()
	hopBtn.Text = "⏳ TELEPORTING..."
	hopBtn.BackgroundColor3 = C.textDim
	pcall(function()
		TeleportService:Teleport(game.PlaceId, player)
	end)
	task.wait(5)
	hopBtn.Text = "🔄  HOP TO A DIFFERENT SERVER"
	hopBtn.BackgroundColor3 = C.btnBlue
end))

-- Smoother Toggle
local smootherEnabled = false

local smoothBtn = Instance.new("TextButton")
smoothBtn.Name = "SmoothBtn"
smoothBtn.Size = UDim2.new(1, 0, 0, 32)
smoothBtn.Position = UDim2.new(0, 0, 0, 60)
smoothBtn.BackgroundColor3 = C.btnGreen
smoothBtn.Text = "🧈  ENABLE LAG SMOOTHER"
smoothBtn.TextColor3 = Color3.new(1,1,1)
smoothBtn.TextSize = 12; smoothBtn.Font = Enum.Font.GothamBold
smoothBtn.BorderSizePixel = 0; smoothBtn.Parent = toolSection; corner(smoothBtn, 6)
track(smoothBtn.MouseEnter:Connect(function()
	smoothBtn.BackgroundColor3 = smootherEnabled and C.orange or C.btnGreenH
end))
track(smoothBtn.MouseLeave:Connect(function()
	smoothBtn.BackgroundColor3 = smootherEnabled and C.orange or C.btnGreen
end))

-- ═══════════════════════════════════════════
-- SEC 5: SPIKE ALERTS
-- ═══════════════════════════════════════════
local alertSection = makeSection("Alerts", 5, 44)
alertSection.AutomaticSize = Enum.AutomaticSize.Y
makeTitle(alertSection, "⚠️ PING SPIKE ALERTS")

local alertFrame = Instance.new("Frame")
alertFrame.Size = UDim2.new(1, 0, 0, 0)
alertFrame.Position = UDim2.new(0, 0, 0, 22)
alertFrame.BackgroundTransparency = 1
alertFrame.AutomaticSize = Enum.AutomaticSize.Y
alertFrame.Parent = alertSection

local alertLayout = Instance.new("UIListLayout")
alertLayout.SortOrder = Enum.SortOrder.LayoutOrder
alertLayout.Padding = UDim.new(0, 3)
alertLayout.Parent = alertFrame

local alertOrder = 0

local function addPingAlert(pingMs, avgMs)
	alertOrder = alertOrder + 1

	-- Limit entries
	local kids = alertFrame:GetChildren()
	local count = 0
	for _, k in ipairs(kids) do if k:IsA("Frame") then count = count + 1 end end
	if count >= 12 then
		local oldest, low = nil, math.huge
		for _, k in ipairs(kids) do
			if k:IsA("Frame") and k.LayoutOrder < low then low = k.LayoutOrder; oldest = k end
		end
		if oldest then oldest:Destroy() end
	end

	local e = Instance.new("Frame")
	e.Size = UDim2.new(1, 0, 0, 20)
	e.BackgroundColor3 = C.bgLight
	e.BorderSizePixel = 0; e.LayoutOrder = alertOrder
	e.Parent = alertFrame; corner(e, 4)

	local dot = Instance.new("Frame")
	dot.Size = UDim2.new(0, 4, 0, 12)
	dot.Position = UDim2.new(0, 4, 0.5, -6)
	dot.BorderSizePixel = 0; dot.Parent = e; corner(dot, 2)
	dot.BackgroundColor3 = pingMs > 500 and C.red or (pingMs > 250 and C.orange or C.yellow)

	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -14, 1, 0)
	t.Position = UDim2.new(0, 14, 0, 0)
	t.BackgroundTransparency = 1
	t.Text = string.format("[%s]  SPIKE: %dms  (avg was %dms)", os.date("%H:%M:%S"), pingMs, avgMs)
	t.TextColor3 = pingMs > 500 and C.red or C.orange
	t.TextSize = 10; t.Font = Enum.Font.Code
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.TextTruncate = Enum.TextTruncate.AtEnd; t.Parent = e
end

-- ═══════════════════════════════════════════
-- NOTIFICATION BANNER (for spikes)
-- ═══════════════════════════════════════════
local banner = Instance.new("Frame")
banner.Name = "SpikeBanner"
banner.Size = UDim2.new(0, 280, 0, 36)
banner.Position = UDim2.new(0.5, -140, 0, -40)
banner.AnchorPoint = Vector2.new(0, 0)
banner.BackgroundColor3 = C.red
banner.BorderSizePixel = 0
banner.Visible = false
banner.Parent = screenGui
corner(banner, 8)

local bannerText = Instance.new("TextLabel")
bannerText.Size = UDim2.new(1, -16, 1, 0)
bannerText.Position = UDim2.new(0, 8, 0, 0)
bannerText.BackgroundTransparency = 1
bannerText.Text = ""
bannerText.TextColor3 = Color3.new(1,1,1)
bannerText.TextSize = 12
bannerText.Font = Enum.Font.GothamBold
bannerText.TextXAlignment = Enum.TextXAlignment.Center
bannerText.Parent = banner

local bannerCooldown = 0

local function showSpikeBanner(pingMs)
	if tick() - bannerCooldown < 3 then return end
	bannerCooldown = tick()

	bannerText.Text = string.format("⚠️  PING SPIKE: %dms", pingMs)
	banner.Position = UDim2.new(0.5, -140, 0, -40)
	banner.Visible = true
	banner.BackgroundTransparency = 0

	-- Slide in
	TweenService:Create(banner, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, -140, 0, 12)
	}):Play()

	-- Fade out after 2.5s
	task.delay(2.5, function()
		local t = TweenService:Create(banner, TweenInfo.new(0.5, Enum.EasingStyle.Quad), {
			Position = UDim2.new(0.5, -140, 0, -40),
			BackgroundTransparency = 1
		})
		t:Play()
		t.Completed:Connect(function()
			banner.Visible = false
			banner.BackgroundTransparency = 0
		end)
	end)
end

-- ═══════════════════════════════════════════
-- LAG SMOOTHER SYSTEM
-- ═══════════════════════════════════════════
local smootherConnection = nil
local originalPositions = {} -- track original CFrame for cleanup

local function enableSmoother()
	if smootherConnection then return end

	smootherEnabled = true
	smoothBtn.Text = "🧈  DISABLE LAG SMOOTHER"
	smoothBtn.BackgroundColor3 = C.orange

	-- Smooth other players' character movements via interpolation
	smootherConnection = RunService.RenderStepped:Connect(function(dt)
		for _, otherPlayer in ipairs(Players:GetPlayers()) do
			if otherPlayer ~= player and otherPlayer.Character then
				local hrp = otherPlayer.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					-- Store target and lerp toward it
					local key = otherPlayer.UserId
					if not originalPositions[key] then
						originalPositions[key] = {target = hrp.CFrame, current = hrp.CFrame}
					end

					local data = originalPositions[key]
					data.target = hrp.CFrame

					-- Smooth lerp factor (higher = snappier, lower = smoother)
					local lerpFactor = math.clamp(dt * 12, 0, 1)
					data.current = data.current:Lerp(data.target, lerpFactor)

					-- Only apply if there's meaningful difference (anti-jitter)
					local diff = (data.current.Position - data.target.Position).Magnitude
					if diff > 0.05 and diff < 20 then
						hrp.CFrame = data.current
					else
						data.current = data.target
					end
				end
			end
		end
	end)
	track(smootherConnection)
end

local function disableSmoother()
	smootherEnabled = false
	smoothBtn.Text = "🧈  ENABLE LAG SMOOTHER"
	smoothBtn.BackgroundColor3 = C.btnGreen

	if smootherConnection then
		smootherConnection:Disconnect()
		smootherConnection = nil
	end
	originalPositions = {}
end

track(smoothBtn.MouseButton1Click:Connect(function()
	if smootherEnabled then
		disableSmoother()
	else
		enableSmoother()
	end
end))

-- ═══════════════════════════════════════════
-- MAIN UPDATE LOOP
-- ═══════════════════════════════════════════
local pingHistory = {} -- last 60 ping readings (1 per second)
local MAX_HISTORY = 60
local GRAPH_MAX_MS = 300 -- graph scale max (adjusts dynamically)
local SPIKE_THRESHOLD = 0.200 -- 200ms = spike
local lastPingCheck = 0
local updateTick = 0
local smoothPing = 0

track(RunService.Heartbeat:Connect(function(dt)
	local now = tick()
	updateTick = updateTick + 1

	-- Get ping
	local rawPing = 0
	pcall(function()
		rawPing = player:GetNetworkPing()
	end)
	smoothPing = smoothPing * 0.85 + rawPing * 0.15

	-- Record 1 sample per second
	if now - lastPingCheck >= 1 then
		lastPingCheck = now
		table.insert(pingHistory, rawPing)
		if #pingHistory > MAX_HISTORY then
			table.remove(pingHistory, 1)
		end

		-- Spike detection
		local avgMs = 0
		for _, p in ipairs(pingHistory) do avgMs = avgMs + p end
		avgMs = avgMs / math.max(#pingHistory, 1)

		if rawPing > SPIKE_THRESHOLD and rawPing > avgMs * 1.8 then
			addPingAlert(math.floor(rawPing * 1000), math.floor(avgMs * 1000))
			showSpikeBanner(math.floor(rawPing * 1000))
		end
	end

	-- UI update every 15 frames
	if updateTick % 15 ~= 0 then return end

	local pingMs = smoothPing * 1000

	-- Current ping
	pingVal.Text = string.format("%d ms", pingMs)
	if pingMs <= 80 then pingVal.TextColor3 = C.green
	elseif pingMs <= 150 then pingVal.TextColor3 = C.yellow
	elseif pingMs <= 300 then pingVal.TextColor3 = C.orange
	else pingVal.TextColor3 = C.red end

	-- Avg / Peak
	if #pingHistory > 0 then
		local sum, peak = 0, 0
		for _, p in ipairs(pingHistory) do
			sum = sum + p
			if p > peak then peak = p end
		end
		local avg = sum / #pingHistory
		avgPingVal.Text = string.format("%d ms", avg * 1000)
		peakPingVal.Text = string.format("%d ms", peak * 1000)

		if avg * 1000 <= 100 then avgPingVal.TextColor3 = C.green
		elseif avg * 1000 <= 200 then avgPingVal.TextColor3 = C.yellow
		else avgPingVal.TextColor3 = C.red end

		if peak * 1000 <= 150 then peakPingVal.TextColor3 = C.green
		elseif peak * 1000 <= 400 then peakPingVal.TextColor3 = C.orange
		else peakPingVal.TextColor3 = C.red end

		-- Jitter (standard deviation)
		local variance = 0
		for _, p in ipairs(pingHistory) do
			variance = variance + (p - avg)^2
		end
		local jitter = math.sqrt(variance / #pingHistory) * 1000
		jitterVal.Text = string.format("%.0f ms", jitter)
		if jitter <= 15 then jitterVal.TextColor3 = C.green
		elseif jitter <= 40 then jitterVal.TextColor3 = C.yellow
		else jitterVal.TextColor3 = C.red end

		-- Quality rating
		if avg * 1000 <= 80 and jitter <= 15 then
			qualityVal.Text = "🟢 Excellent"
			qualityVal.TextColor3 = C.green
		elseif avg * 1000 <= 120 and jitter <= 30 then
			qualityVal.Text = "🟢 Good"
			qualityVal.TextColor3 = C.green
		elseif avg * 1000 <= 180 and jitter <= 50 then
			qualityVal.Text = "🟡 Fair"
			qualityVal.TextColor3 = C.yellow
		elseif avg * 1000 <= 300 then
			qualityVal.Text = "🟠 Poor"
			qualityVal.TextColor3 = C.orange
		else
			qualityVal.Text = "🔴 Bad"
			qualityVal.TextColor3 = C.red
		end

		-- ═══════════════════════════════════
		-- UPDATE PING GRAPH
		-- ═══════════════════════════════════
		-- Dynamic scale
		local dynMax = math.max(peak * 1000, 200)
		dynMax = math.ceil(dynMax / 50) * 50 -- round to 50

		-- Update threshold line position (150ms)
		local threshY = math.clamp(1 - (150 / dynMax), 0, 1)
		threshLine.Position = UDim2.new(0, 0, threshY, 0)
		threshLabel.Position = UDim2.new(1, -42, threshY, -6)

		for i = 1, GRAPH_BARS do
			local idx = #pingHistory - GRAPH_BARS + i
			if idx >= 1 and idx <= #pingHistory then
				local pMs = pingHistory[idx] * 1000
				local h = math.clamp(pMs / dynMax, 0.01, 1)
				graphBars[i].Size = UDim2.new(barWidth, -1, h, 0)

				if pMs <= 80 then graphBars[i].BackgroundColor3 = C.green
				elseif pMs <= 150 then graphBars[i].BackgroundColor3 = C.yellow
				elseif pMs <= 300 then graphBars[i].BackgroundColor3 = C.orange
				else graphBars[i].BackgroundColor3 = C.red end

				graphBars[i].BackgroundTransparency = 0
			else
				graphBars[i].Size = UDim2.new(barWidth, -1, 0, 0)
				graphBars[i].BackgroundTransparency = 1
			end
		end

		-- ═══════════════════════════════════
		-- RECOMMENDATIONS
		-- ═══════════════════════════════════
		local recs = {}

		if avg * 1000 > 200 then
			table.insert(recs, "🔴 Your avg ping is very high. Try hopping to a different server — you may get one closer to your region.")
		end

		if peak * 1000 > 500 then
			table.insert(recs, "🟠 You're getting huge ping spikes (500ms+). This usually means WiFi interference, background downloads, or ISP issues.")
		end

		if jitter > 40 then
			table.insert(recs, "🟡 High jitter — your connection is unstable. If on WiFi, try moving closer to your router or use ethernet.")
		end

		if avg * 1000 > 150 then
			table.insert(recs, "💡 Close other tabs/apps using internet (YouTube, Discord streams, downloads).")
			table.insert(recs, "💡 If on WiFi, switch to 5GHz band or use an ethernet cable.")
			table.insert(recs, "💡 Try server hopping — the button above teleports you to a fresh server that may be closer.")
		end

		if #recs == 0 then
			table.insert(recs, "🟢 Your connection looks solid! No issues detected.")
		end

		recLabel.Text = table.concat(recs, "\n\n")
	end
end))

-- ═══════════════════════════════════════════
-- RESET — NUKE EVERYTHING
-- ═══════════════════════════════════════════
track(resetBtn.MouseButton1Click:Connect(function()
	-- Disable smoother
	disableSmoother()

	-- Disconnect all
	for _, conn in ipairs(connections) do
		pcall(function() conn:Disconnect() end)
	end
	connections = {}

	-- Destroy all created instances
	for _, inst in ipairs(createdInstances) do
		pcall(function() inst:Destroy() end)
	end
	createdInstances = {}

	-- Destroy GUI
	if screenGui and screenGui.Parent then
		screenGui:Destroy()
	end

	pingHistory = {}
	originalPositions = {}

	print("[NetworkOptimizer] ✅ Fully reset — all UI, connections, and smoothing removed.")
end))

-- ═══════════════════════════════════════════
-- STARTUP
-- ═══════════════════════════════════════════
print("[NetworkOptimizer] 🌐 Loaded! Monitoring network. Drag panel to reposition. ✕ to reset.")
