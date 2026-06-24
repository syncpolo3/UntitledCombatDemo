--[[
	╔══════════════════════════════════════════════════════════╗
	║         PERFORMANCE PROFILER — 100% CLIENT-SIDED        ║
	║  Place this LocalScript in StarterPlayerScripts          ║
	║  or StarterGui                                           ║
	║                                                          ║
	║  Features:                                               ║
	║  • Real-time FPS counter with spike detection            ║
	║  • Network ping monitor                                  ║
	║  • Memory usage tracker                                  ║
	║  • Full game scan for lag sources                        ║
	║  • Categorized lag report                                ║
	║  • Lag spike history log                                 ║
	║  • Draggable UI panel                                    ║
	║  • RESET button to remove everything                     ║
	╚══════════════════════════════════════════════════════════╝
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ═══════════════════════════════════════════
-- CLEANUP REGISTRY (for reset)
-- ═══════════════════════════════════════════
local connections = {}
local function track(conn)
	table.insert(connections, conn)
	return conn
end

-- ═══════════════════════════════════════════
-- COLOR PALETTE
-- ═══════════════════════════════════════════
local COLORS = {
	bg = Color3.fromRGB(18, 18, 24),
	bgLight = Color3.fromRGB(28, 28, 38),
	panel = Color3.fromRGB(24, 24, 34),
	border = Color3.fromRGB(50, 50, 70),
	accent = Color3.fromRGB(100, 140, 255),
	accentDim = Color3.fromRGB(60, 90, 180),
	green = Color3.fromRGB(80, 220, 120),
	yellow = Color3.fromRGB(255, 200, 60),
	orange = Color3.fromRGB(255, 140, 50),
	red = Color3.fromRGB(255, 70, 70),
	text = Color3.fromRGB(220, 220, 235),
	textDim = Color3.fromRGB(140, 140, 165),
	resetBg = Color3.fromRGB(180, 40, 40),
	resetHover = Color3.fromRGB(220, 50, 50),
	scanBtn = Color3.fromRGB(40, 120, 200),
	scanHover = Color3.fromRGB(50, 145, 240),
}

-- ═══════════════════════════════════════════
-- UI CREATION HELPERS
-- ═══════════════════════════════════════════
local function createCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = parent
	return c
end

local function createStroke(parent, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color or COLORS.border
	s.Thickness = thickness or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function createPadding(parent, t, b, l, r)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, t or 8)
	p.PaddingBottom = UDim.new(0, b or 8)
	p.PaddingLeft = UDim.new(0, l or 10)
	p.PaddingRight = UDim.new(0, r or 10)
	p.Parent = parent
	return p
end

-- ═══════════════════════════════════════════
-- MAIN SCREEN GUI
-- ═══════════════════════════════════════════
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PerformanceProfiler"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 999
screenGui.Parent = playerGui

-- ═══════════════════════════════════════════
-- MAIN FRAME (draggable)
-- ═══════════════════════════════════════════
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainPanel"
mainFrame.Size = UDim2.new(0, 380, 0, 560)
mainFrame.Position = UDim2.new(0, 12, 0.5, -280)
mainFrame.BackgroundColor3 = COLORS.bg
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui
createCorner(mainFrame, 12)
createStroke(mainFrame, COLORS.border, 1.5)

-- Drop shadow
local shadow = Instance.new("ImageLabel")
shadow.Name = "Shadow"
shadow.Size = UDim2.new(1, 30, 1, 30)
shadow.Position = UDim2.new(0, -15, 0, -15)
shadow.BackgroundTransparency = 1
shadow.ImageColor3 = Color3.fromRGB(0, 0, 0)
shadow.ImageTransparency = 0.6
shadow.Image = "rbxassetid://5554236805"
shadow.ScaleType = Enum.ScaleType.Slice
shadow.SliceCenter = Rect.new(23, 23, 277, 277)
shadow.ZIndex = -1
shadow.Parent = mainFrame

-- ═══════════════════════════════════════════
-- TITLE BAR (drag handle)
-- ═══════════════════════════════════════════
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 42)
titleBar.BackgroundColor3 = COLORS.bgLight
titleBar.BorderSizePixel = 0
titleBar.Parent = mainFrame
createCorner(titleBar, 12)

-- Bottom corner mask for title bar
local titleMask = Instance.new("Frame")
titleMask.Size = UDim2.new(1, 0, 0, 14)
titleMask.Position = UDim2.new(0, 0, 1, -14)
titleMask.BackgroundColor3 = COLORS.bgLight
titleMask.BorderSizePixel = 0
titleMask.Parent = titleBar

local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "Title"
titleLabel.Size = UDim2.new(1, -100, 1, 0)
titleLabel.Position = UDim2.new(0, 14, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "⚡ PERFORMANCE PROFILER"
titleLabel.TextColor3 = COLORS.accent
titleLabel.TextSize = 14
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = titleBar

-- Drag logic
local dragging, dragStart, startPos
track(titleBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = mainFrame.Position
	end
end))

track(UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		local delta = input.Position - dragStart
		mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end
end))

track(UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end))

-- ═══════════════════════════════════════════
-- MINIMIZE BUTTON
-- ═══════════════════════════════════════════
local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Name = "MinimizeBtn"
minimizeBtn.Size = UDim2.new(0, 28, 0, 28)
minimizeBtn.Position = UDim2.new(1, -72, 0, 7)
minimizeBtn.BackgroundColor3 = COLORS.border
minimizeBtn.Text = "—"
minimizeBtn.TextColor3 = COLORS.text
minimizeBtn.TextSize = 14
minimizeBtn.Font = Enum.Font.GothamBold
minimizeBtn.BorderSizePixel = 0
minimizeBtn.Parent = titleBar
createCorner(minimizeBtn, 6)

local isMinimized = false
local contentFrame -- defined below

track(minimizeBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	if isMinimized then
		mainFrame.Size = UDim2.new(0, 380, 0, 42)
		minimizeBtn.Text = "+"
		if contentFrame then contentFrame.Visible = false end
	else
		mainFrame.Size = UDim2.new(0, 380, 0, 560)
		minimizeBtn.Text = "—"
		if contentFrame then contentFrame.Visible = true end
	end
end))

-- ═══════════════════════════════════════════
-- RESET BUTTON (in title bar)
-- ═══════════════════════════════════════════
local resetBtn = Instance.new("TextButton")
resetBtn.Name = "ResetBtn"
resetBtn.Size = UDim2.new(0, 28, 0, 28)
resetBtn.Position = UDim2.new(1, -38, 0, 7)
resetBtn.BackgroundColor3 = COLORS.resetBg
resetBtn.Text = "✕"
resetBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
resetBtn.TextSize = 14
resetBtn.Font = Enum.Font.GothamBold
resetBtn.BorderSizePixel = 0
resetBtn.Parent = titleBar
createCorner(resetBtn, 6)

track(resetBtn.MouseEnter:Connect(function()
	resetBtn.BackgroundColor3 = COLORS.resetHover
end))
track(resetBtn.MouseLeave:Connect(function()
	resetBtn.BackgroundColor3 = COLORS.resetBg
end))

-- ═══════════════════════════════════════════
-- CONTENT AREA (scrolling)
-- ═══════════════════════════════════════════
contentFrame = Instance.new("ScrollingFrame")
contentFrame.Name = "Content"
contentFrame.Size = UDim2.new(1, -16, 1, -52)
contentFrame.Position = UDim2.new(0, 8, 0, 46)
contentFrame.BackgroundTransparency = 1
contentFrame.BorderSizePixel = 0
contentFrame.ScrollBarThickness = 4
contentFrame.ScrollBarImageColor3 = COLORS.accent
contentFrame.CanvasSize = UDim2.new(0, 0, 0, 900)
contentFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
contentFrame.Parent = mainFrame

local contentLayout = Instance.new("UIListLayout")
contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
contentLayout.Padding = UDim.new(0, 8)
contentLayout.Parent = contentFrame

-- ═══════════════════════════════════════════
-- SECTION BUILDER
-- ═══════════════════════════════════════════
local function createSection(name, order, height)
	local section = Instance.new("Frame")
	section.Name = name
	section.Size = UDim2.new(1, -8, 0, height or 100)
	section.BackgroundColor3 = COLORS.panel
	section.BorderSizePixel = 0
	section.LayoutOrder = order
	section.Parent = contentFrame
	createCorner(section, 8)
	createStroke(section, COLORS.border, 1)
	createPadding(section, 6, 6, 10, 10)
	return section
end

local function createSectionTitle(parent, text, posY)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 0, 16)
	lbl.Position = UDim2.new(0, 0, 0, posY or 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = COLORS.accent
	lbl.TextSize = 12
	lbl.Font = Enum.Font.GothamBold
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = parent
	return lbl
end

local function createStatLabel(parent, posY, labelText)
	local container = Instance.new("Frame")
	container.Size = UDim2.new(1, 0, 0, 18)
	container.Position = UDim2.new(0, 0, 0, posY)
	container.BackgroundTransparency = 1
	container.Parent = parent

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(0.55, 0, 1, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = labelText
	nameLabel.TextColor3 = COLORS.textDim
	nameLabel.TextSize = 11
	nameLabel.Font = Enum.Font.Gotham
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Parent = container

	local valueLabel = Instance.new("TextLabel")
	valueLabel.Name = "Value"
	valueLabel.Size = UDim2.new(0.45, 0, 1, 0)
	valueLabel.Position = UDim2.new(0.55, 0, 0, 0)
	valueLabel.BackgroundTransparency = 1
	valueLabel.Text = "—"
	valueLabel.TextColor3 = COLORS.text
	valueLabel.TextSize = 11
	valueLabel.Font = Enum.Font.GothamBold
	valueLabel.TextXAlignment = Enum.TextXAlignment.Right
	valueLabel.Parent = container

	return valueLabel
end

-- ═══════════════════════════════════════════
-- SECTION 1: LIVE STATS (FPS / Ping / Memory)
-- ═══════════════════════════════════════════
local liveSection = createSection("LiveStats", 1, 135)
createSectionTitle(liveSection, "📊 LIVE PERFORMANCE")

local fpsValue = createStatLabel(liveSection, 22, "FPS (Frames Per Second)")
local pingValue = createStatLabel(liveSection, 42, "Network Ping")
local memoryValue = createStatLabel(liveSection, 62, "Lua Memory Usage")
local frameTimeValue = createStatLabel(liveSection, 82, "Avg Frame Time")
local spikeCountValue = createStatLabel(liveSection, 102, "Lag Spikes (last 30s)")

-- FPS bar
local fpsBarBg = Instance.new("Frame")
fpsBarBg.Size = UDim2.new(1, 0, 0, 6)
fpsBarBg.Position = UDim2.new(0, 0, 1, -8)
fpsBarBg.BackgroundColor3 = COLORS.bgLight
fpsBarBg.BorderSizePixel = 0
fpsBarBg.Parent = liveSection
createCorner(fpsBarBg, 3)

local fpsBar = Instance.new("Frame")
fpsBar.Size = UDim2.new(1, 0, 1, 0)
fpsBar.BackgroundColor3 = COLORS.green
fpsBar.BorderSizePixel = 0
fpsBar.Parent = fpsBarBg
createCorner(fpsBar, 3)

-- ═══════════════════════════════════════════
-- SECTION 2: VERDICT (Is it your internet or game?)
-- ═══════════════════════════════════════════
local verdictSection = createSection("Verdict", 2, 80)
createSectionTitle(verdictSection, "🔍 LAG VERDICT")

local verdictLabel = Instance.new("TextLabel")
verdictLabel.Name = "VerdictText"
verdictLabel.Size = UDim2.new(1, 0, 0, 40)
verdictLabel.Position = UDim2.new(0, 0, 0, 24)
verdictLabel.BackgroundTransparency = 1
verdictLabel.Text = "Analyzing... please wait 5 seconds"
verdictLabel.TextColor3 = COLORS.textDim
verdictLabel.TextSize = 12
verdictLabel.Font = Enum.Font.GothamMedium
verdictLabel.TextXAlignment = Enum.TextXAlignment.Left
verdictLabel.TextWrapped = true
verdictLabel.Parent = verdictSection

-- ═══════════════════════════════════════════
-- SECTION 3: SCAN BUTTON + RESULTS
-- ═══════════════════════════════════════════
local scanSection = createSection("ScanResults", 3, 44)
scanSection.AutomaticSize = Enum.AutomaticSize.Y

local scanBtn = Instance.new("TextButton")
scanBtn.Name = "ScanBtn"
scanBtn.Size = UDim2.new(1, 0, 0, 32)
scanBtn.BackgroundColor3 = COLORS.scanBtn
scanBtn.Text = "🔎  SCAN GAME FOR LAG SOURCES"
scanBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
scanBtn.TextSize = 12
scanBtn.Font = Enum.Font.GothamBold
scanBtn.BorderSizePixel = 0
scanBtn.Parent = scanSection
createCorner(scanBtn, 6)

track(scanBtn.MouseEnter:Connect(function()
	scanBtn.BackgroundColor3 = COLORS.scanHover
end))
track(scanBtn.MouseLeave:Connect(function()
	scanBtn.BackgroundColor3 = COLORS.scanBtn
end))

local scanResultsFrame = Instance.new("Frame")
scanResultsFrame.Name = "ScanResultsContent"
scanResultsFrame.Size = UDim2.new(1, 0, 0, 0)
scanResultsFrame.Position = UDim2.new(0, 0, 0, 38)
scanResultsFrame.BackgroundTransparency = 1
scanResultsFrame.AutomaticSize = Enum.AutomaticSize.Y
scanResultsFrame.Parent = scanSection

local scanLayout = Instance.new("UIListLayout")
scanLayout.SortOrder = Enum.SortOrder.LayoutOrder
scanLayout.Padding = UDim.new(0, 4)
scanLayout.Parent = scanResultsFrame

-- ═══════════════════════════════════════════
-- SECTION 4: LAG SPIKE LOG
-- ═══════════════════════════════════════════
local spikeSection = createSection("SpikeLogs", 4, 44)
spikeSection.AutomaticSize = Enum.AutomaticSize.Y
createSectionTitle(spikeSection, "⚠️ RECENT LAG SPIKES")

local spikeLogFrame = Instance.new("Frame")
spikeLogFrame.Name = "SpikeLogContent"
spikeLogFrame.Size = UDim2.new(1, 0, 0, 0)
spikeLogFrame.Position = UDim2.new(0, 0, 0, 22)
spikeLogFrame.BackgroundTransparency = 1
spikeLogFrame.AutomaticSize = Enum.AutomaticSize.Y
spikeLogFrame.Parent = spikeSection

local spikeLayout = Instance.new("UIListLayout")
spikeLayout.SortOrder = Enum.SortOrder.LayoutOrder
spikeLayout.Padding = UDim.new(0, 3)
spikeLayout.Parent = spikeLogFrame

-- ═══════════════════════════════════════════
-- PERFORMANCE TRACKING STATE
-- ═══════════════════════════════════════════
local frameTimeSamples = {}
local MAX_SAMPLES = 120
local lagSpikes = {} -- {time, fps, ping}
local SPIKE_THRESHOLD_MS = 50 -- frame > 50ms = spike (< 20 FPS)
local spikeLogOrder = 0

local function getColorForFPS(fps)
	if fps >= 55 then return COLORS.green
	elseif fps >= 40 then return COLORS.yellow
	elseif fps >= 25 then return COLORS.orange
	else return COLORS.red end
end

local function getColorForPing(ping)
	if ping <= 80 then return COLORS.green
	elseif ping <= 150 then return COLORS.yellow
	elseif ping <= 250 then return COLORS.orange
	else return COLORS.red end
end

local function addSpikeLog(fps, frameTime, ping)
	spikeLogOrder = spikeLogOrder + 1

	-- Limit to 10 entries
	local children = spikeLogFrame:GetChildren()
	local entryCount = 0
	for _, c in ipairs(children) do
		if c:IsA("Frame") then entryCount = entryCount + 1 end
	end
	if entryCount >= 10 then
		-- Remove oldest
		local oldest = nil
		local lowestOrder = math.huge
		for _, c in ipairs(children) do
			if c:IsA("Frame") and c.LayoutOrder < lowestOrder then
				lowestOrder = c.LayoutOrder
				oldest = c
			end
		end
		if oldest then oldest:Destroy() end
	end

	local entry = Instance.new("Frame")
	entry.Size = UDim2.new(1, 0, 0, 20)
	entry.BackgroundColor3 = COLORS.bgLight
	entry.BorderSizePixel = 0
	entry.LayoutOrder = spikeLogOrder
	entry.Parent = spikeLogFrame
	createCorner(entry, 4)

	local indicator = Instance.new("Frame")
	indicator.Size = UDim2.new(0, 4, 0, 12)
	indicator.Position = UDim2.new(0, 4, 0.5, -6)
	indicator.BackgroundColor3 = COLORS.red
	indicator.BorderSizePixel = 0
	indicator.Parent = entry
	createCorner(indicator, 2)

	local timeStr = os.date("%H:%M:%S")
	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.new(1, -14, 1, 0)
	txt.Position = UDim2.new(0, 14, 0, 0)
	txt.BackgroundTransparency = 1
	txt.Text = string.format("[%s]  FPS: %.0f  |  Frame: %.0fms  |  Ping: %.0fms", timeStr, fps, frameTime * 1000, ping * 1000)
	txt.TextColor3 = COLORS.orange
	txt.TextSize = 10
	txt.Font = Enum.Font.Code
	txt.TextXAlignment = Enum.TextXAlignment.Left
	txt.TextTruncate = Enum.TextTruncate.AtEnd
	txt.Parent = entry
end

-- ═══════════════════════════════════════════
-- LIVE UPDATE LOOP
-- ═══════════════════════════════════════════
local lastTick = tick()
local spikeCountRecent = 0
local spikeTimestamps = {}
local updateCounter = 0
local avgPing = 0

track(RunService.RenderStepped:Connect(function(dt)
	-- FPS calculation
	local now = tick()
	local frameTime = now - lastTick
	lastTick = now

	table.insert(frameTimeSamples, frameTime)
	if #frameTimeSamples > MAX_SAMPLES then
		table.remove(frameTimeSamples, 1)
	end

	-- Get current ping
	local currentPing = 0
	pcall(function()
		currentPing = player:GetNetworkPing() -- returns seconds
	end)
	avgPing = avgPing * 0.9 + currentPing * 0.1 -- smooth it

	-- Spike detection
	if frameTime > (SPIKE_THRESHOLD_MS / 1000) then
		table.insert(spikeTimestamps, now)
		addSpikeLog(1 / frameTime, frameTime, avgPing)
	end

	-- Clean old spike timestamps (keep last 30s)
	local cutoff = now - 30
	local newTimestamps = {}
	for _, t in ipairs(spikeTimestamps) do
		if t > cutoff then
			table.insert(newTimestamps, t)
		end
	end
	spikeTimestamps = newTimestamps

	-- Update UI every 8 frames to save performance
	updateCounter = updateCounter + 1
	if updateCounter % 8 ~= 0 then return end

	-- Average frame time
	local totalFT = 0
	for _, ft in ipairs(frameTimeSamples) do
		totalFT = totalFT + ft
	end
	local avgFT = totalFT / #frameTimeSamples
	local avgFPS = 1 / avgFT

	-- Instantaneous FPS
	local instantFPS = 1 / frameTime

	-- Update labels
	fpsValue.Text = string.format("%.0f FPS", avgFPS)
	fpsValue.TextColor3 = getColorForFPS(avgFPS)

	pingValue.Text = string.format("%.0f ms", avgPing * 1000)
	pingValue.TextColor3 = getColorForPing(avgPing * 1000)

	-- Memory
	local memKB = gcinfo()
	local memMB = memKB / 1024
	memoryValue.Text = string.format("%.1f MB", memMB)
	if memMB > 500 then
		memoryValue.TextColor3 = COLORS.red
	elseif memMB > 256 then
		memoryValue.TextColor3 = COLORS.yellow
	else
		memoryValue.TextColor3 = COLORS.green
	end

	frameTimeValue.Text = string.format("%.1f ms", avgFT * 1000)
	if avgFT * 1000 > 33 then
		frameTimeValue.TextColor3 = COLORS.red
	elseif avgFT * 1000 > 20 then
		frameTimeValue.TextColor3 = COLORS.yellow
	else
		frameTimeValue.TextColor3 = COLORS.green
	end

	spikeCountValue.Text = tostring(#spikeTimestamps)
	if #spikeTimestamps > 10 then
		spikeCountValue.TextColor3 = COLORS.red
	elseif #spikeTimestamps > 3 then
		spikeCountValue.TextColor3 = COLORS.yellow
	else
		spikeCountValue.TextColor3 = COLORS.green
	end

	-- FPS Bar
	local barFill = math.clamp(avgFPS / 60, 0, 1)
	fpsBar.Size = UDim2.new(barFill, 0, 1, 0)
	fpsBar.BackgroundColor3 = getColorForFPS(avgFPS)

	-- ═══════════════════════════════════════
	-- VERDICT LOGIC
	-- ═══════════════════════════════════════
	if #frameTimeSamples >= 30 then
		local highPing = (avgPing * 1000) > 150
		local lowFPS = avgFPS < 40
		local manySpikes = #spikeTimestamps > 5

		if highPing and lowFPS then
			verdictLabel.Text = "🔴 BOTH — High ping AND low FPS detected. Your connection is slow and the game is also struggling to render. Check your internet AND see the scan results below."
			verdictLabel.TextColor3 = COLORS.red
		elseif highPing and not lowFPS then
			verdictLabel.Text = "🟡 NETWORK — Your FPS is fine, but your ping is high. This is likely your internet connection or the server being far away. Game lag feels like rubber-banding or delays."
			verdictLabel.TextColor3 = COLORS.yellow
		elseif not highPing and lowFPS then
			verdictLabel.Text = "🟠 GAME/RENDERING — Your ping is fine, but FPS is low. Something in the game (too many parts, particles, scripts) is causing rendering lag. Run the scan below!"
			verdictLabel.TextColor3 = COLORS.orange
		elseif manySpikes then
			verdictLabel.Text = "🟡 INTERMITTENT SPIKES — FPS and ping averages look OK, but you're getting frequent frame spikes. Could be garbage collection or heavy scripts running in bursts."
			verdictLabel.TextColor3 = COLORS.yellow
		else
			verdictLabel.Text = "🟢 ALL GOOD — FPS and ping look healthy. No major issues detected right now."
			verdictLabel.TextColor3 = COLORS.green
		end
	end
end))

-- ═══════════════════════════════════════════
-- GAME SCAN LOGIC
-- ═══════════════════════════════════════════
local function createScanResultEntry(text, severity, order)
	local entry = Instance.new("Frame")
	entry.Size = UDim2.new(1, 0, 0, 22)
	entry.BackgroundColor3 = COLORS.bgLight
	entry.BorderSizePixel = 0
	entry.LayoutOrder = order
	entry.Parent = scanResultsFrame
	createCorner(entry, 4)

	local sev = Instance.new("Frame")
	sev.Size = UDim2.new(0, 4, 0, 14)
	sev.Position = UDim2.new(0, 4, 0.5, -7)
	sev.BorderSizePixel = 0
	sev.Parent = entry
	createCorner(sev, 2)

	if severity == "high" then
		sev.BackgroundColor3 = COLORS.red
	elseif severity == "medium" then
		sev.BackgroundColor3 = COLORS.orange
	elseif severity == "low" then
		sev.BackgroundColor3 = COLORS.yellow
	else
		sev.BackgroundColor3 = COLORS.green
	end

	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.new(1, -14, 1, 0)
	txt.Position = UDim2.new(0, 14, 0, 0)
	txt.BackgroundTransparency = 1
	txt.Text = text
	txt.TextColor3 = COLORS.text
	txt.TextSize = 10
	txt.Font = Enum.Font.Code
	txt.TextXAlignment = Enum.TextXAlignment.Left
	txt.TextTruncate = Enum.TextTruncate.AtEnd
	txt.Parent = entry

	return entry
end

local function runGameScan()
	-- Clear previous results
	for _, c in ipairs(scanResultsFrame:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end

	scanBtn.Text = "⏳ SCANNING..."
	scanBtn.BackgroundColor3 = COLORS.textDim

	task.wait(0.1) -- Let UI update

	local descendants = workspace:GetDescendants()
	local totalParts = 0
	local totalMeshes = 0
	local totalParticles = 0
	local totalLights = 0
	local totalBeams = 0
	local totalTrails = 0
	local totalDecals = 0
	local totalTextures = 0
	local totalSounds = 0
	local totalUnanchored = 0
	local totalTransparent = 0
	local totalUnions = 0
	local totalHumanoids = 0
	local totalAnimControllers = 0
	local totalConstraints = 0
	local totalScripts = 0
	local totalLocalScripts = 0
	local totalModuleScripts = 0
	local highPartModels = {} -- models with many parts
	local totalGuis = 0

	for _, obj in ipairs(descendants) do
		if obj:IsA("BasePart") then
			totalParts = totalParts + 1
			if not obj.Anchored then
				totalUnanchored = totalUnanchored + 1
			end
			if obj.Transparency > 0 and obj.Transparency < 1 then
				totalTransparent = totalTransparent + 1
			end
		end
		if obj:IsA("MeshPart") or obj:IsA("SpecialMesh") then
			totalMeshes = totalMeshes + 1
		end
		if obj:IsA("UnionOperation") then
			totalUnions = totalUnions + 1
		end
		if obj:IsA("ParticleEmitter") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then
			totalParticles = totalParticles + 1
		end
		if obj:IsA("Light") then
			totalLights = totalLights + 1
		end
		if obj:IsA("Beam") then
			totalBeams = totalBeams + 1
		end
		if obj:IsA("Trail") then
			totalTrails = totalTrails + 1
		end
		if obj:IsA("Decal") then
			totalDecals = totalDecals + 1
		end
		if obj:IsA("Texture") then
			totalTextures = totalTextures + 1
		end
		if obj:IsA("Sound") then
			totalSounds = totalSounds + 1
		end
		if obj:IsA("Humanoid") then
			totalHumanoids = totalHumanoids + 1
		end
		if obj:IsA("AnimationController") or obj:IsA("Animator") then
			totalAnimControllers = totalAnimControllers + 1
		end
		if obj:IsA("Constraint") then
			totalConstraints = totalConstraints + 1
		end
		if obj:IsA("Script") then
			totalScripts = totalScripts + 1
		end
		if obj:IsA("LocalScript") then
			totalLocalScripts = totalLocalScripts + 1
		end
		if obj:IsA("ModuleScript") then
			totalModuleScripts = totalModuleScripts + 1
		end
		if obj:IsA("ScreenGui") or obj:IsA("BillboardGui") or obj:IsA("SurfaceGui") then
			totalGuis = totalGuis + 1
		end
	end

	-- Check for heavy models
	for _, obj in ipairs(workspace:GetChildren()) do
		if obj:IsA("Model") then
			local partCount = 0
			for _, d in ipairs(obj:GetDescendants()) do
				if d:IsA("BasePart") then partCount = partCount + 1 end
			end
			if partCount > 200 then
				table.insert(highPartModels, {name = obj.Name, count = partCount})
			end
		end
	end

	-- Also check Lighting for post-processing effects
	local postFX = 0
	for _, obj in ipairs(Lighting:GetChildren()) do
		if obj:IsA("PostEffect") then
			postFX = postFX + 1
		end
	end

	-- Build results
	local order = 0
	local function addResult(text, severity)
		order = order + 1
		createScanResultEntry(text, severity, order)
	end

	-- HEADER
	addResult(string.format("📦 Total Instances in Workspace: %d", #descendants), 
		#descendants > 50000 and "high" or (#descendants > 20000 and "medium" or "ok"))

	-- PARTS
	local partSeverity = totalParts > 25000 and "high" or (totalParts > 10000 and "medium" or (totalParts > 5000 and "low" or "ok"))
	addResult(string.format("🧱 BaseParts: %d", totalParts), partSeverity)

	-- MESHES
	local meshSeverity = totalMeshes > 5000 and "high" or (totalMeshes > 2000 and "medium" or "ok")
	addResult(string.format("🔷 MeshParts/SpecialMeshes: %d", totalMeshes), meshSeverity)

	-- UNIONS
	if totalUnions > 0 then
		local unionSev = totalUnions > 200 and "high" or (totalUnions > 50 and "medium" or "low")
		addResult(string.format("🔶 UnionOperations: %d (can be slow!)", totalUnions), unionSev)
	end

	-- UNANCHORED
	if totalUnanchored > 0 then
		local uaSev = totalUnanchored > 500 and "high" or (totalUnanchored > 100 and "medium" or "low")
		addResult(string.format("⚙️ Unanchored Parts: %d (physics cost)", totalUnanchored), uaSev)
	end

	-- PARTICLES
	if totalParticles > 0 then
		local pSev = totalParticles > 200 and "high" or (totalParticles > 50 and "medium" or "ok")
		addResult(string.format("✨ Particle Emitters/Effects: %d", totalParticles), pSev)
	end

	-- LIGHTS
	if totalLights > 0 then
		local lSev = totalLights > 200 and "high" or (totalLights > 50 and "medium" or "ok")
		addResult(string.format("💡 Light Objects: %d", totalLights), lSev)
	end

	-- BEAMS + TRAILS
	if totalBeams + totalTrails > 0 then
		local btSev = (totalBeams + totalTrails) > 100 and "high" or ((totalBeams + totalTrails) > 30 and "medium" or "ok")
		addResult(string.format("🌈 Beams: %d  |  Trails: %d", totalBeams, totalTrails), btSev)
	end

	-- DECALS + TEXTURES
	if totalDecals + totalTextures > 0 then
		addResult(string.format("🖼️ Decals: %d  |  Textures: %d", totalDecals, totalTextures),
			(totalDecals + totalTextures) > 500 and "medium" or "ok")
	end

	-- TRANSPARENT PARTS
	if totalTransparent > 0 then
		local tSev = totalTransparent > 2000 and "high" or (totalTransparent > 500 and "medium" or "ok")
		addResult(string.format("👻 Semi-Transparent Parts: %d (GPU cost)", totalTransparent), tSev)
	end

	-- HUMANOIDS
	if totalHumanoids > 0 then
		local hSev = totalHumanoids > 50 and "high" or (totalHumanoids > 20 and "medium" or "ok")
		addResult(string.format("🧍 Humanoids: %d (expensive!)", totalHumanoids), hSev)
	end

	-- CONSTRAINTS
	if totalConstraints > 0 then
		addResult(string.format("🔗 Constraints: %d", totalConstraints),
			totalConstraints > 500 and "medium" or "ok")
	end

	-- SCRIPTS
	addResult(string.format("📜 Scripts: %d | LocalScripts: %d | Modules: %d", totalScripts, totalLocalScripts, totalModuleScripts), "ok")

	-- SOUNDS
	if totalSounds > 0 then
		addResult(string.format("🔊 Sounds: %d", totalSounds), totalSounds > 100 and "medium" or "ok")
	end

	-- POST FX
	if postFX > 0 then
		addResult(string.format("🎨 Post-Processing Effects: %d", postFX), postFX > 5 and "medium" or "ok")
	end

	-- GUIS
	if totalGuis > 0 then
		addResult(string.format("🖥️ GUI Containers: %d", totalGuis), totalGuis > 50 and "medium" or "ok")
	end

	-- HEAVY MODELS
	for _, m in ipairs(highPartModels) do
		addResult(string.format("🏗️ Heavy Model: \"%s\" has %d parts!", m.name, m.count), "high")
	end

	-- SUMMARY
	if totalParts > 25000 or totalUnions > 200 or totalParticles > 200 or totalHumanoids > 50 then
		addResult("🔴 MAJOR lag sources found — see red items above!", "high")
	elseif totalParts > 10000 or totalUnions > 50 or totalParticles > 50 then
		addResult("🟠 Moderate lag sources found — see orange items", "medium")
	else
		addResult("🟢 No major rendering lag sources found", "ok")
	end

	scanBtn.Text = "🔎  RE-SCAN GAME"
	scanBtn.BackgroundColor3 = COLORS.scanBtn
end

track(scanBtn.MouseButton1Click:Connect(function()
	runGameScan()
end))

-- ═══════════════════════════════════════════
-- RESET LOGIC — Removes EVERYTHING
-- ═══════════════════════════════════════════
track(resetBtn.MouseButton1Click:Connect(function()
	-- Disconnect all tracked connections
	for _, conn in ipairs(connections) do
		pcall(function() conn:Disconnect() end)
	end
	connections = {}

	-- Destroy the entire GUI
	if screenGui then
		screenGui:Destroy()
	end

	-- Clear data
	frameTimeSamples = {}
	lagSpikes = {}
	spikeTimestamps = {}

	print("[PerformanceProfiler] ✅ Fully reset — all UI and connections removed.")
end))

-- ═══════════════════════════════════════════
-- STARTUP MESSAGE
-- ═══════════════════════════════════════════
print("[PerformanceProfiler] ⚡ Loaded! Drag the panel to reposition. Click ✕ to fully reset.")
