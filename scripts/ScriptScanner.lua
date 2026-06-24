--[[
	╔══════════════════════════════════════════════════════════╗
	║        SCRIPT SCANNER & THREAT FINDER                   ║
	║        100% CLIENT-SIDED LocalScript                    ║
	║  Place in StarterPlayerScripts or StarterGui            ║
	║                                                          ║
	║  Scans your entire game for:                             ║
	║  • Scripts with suspicious names (anticheat, crash, etc) ║
	║  • Scripts hidden in weird places (inside parts, etc)    ║
	║  • Known malware/free-model patterns                     ║
	║  • The specific "anticheat_crash" & "RemoteSpy" culprits ║
	║  • Shows full path so you can find them in Studio        ║
	║  • RESET button to remove everything                     ║
	╚══════════════════════════════════════════════════════════╝
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ═══════════════════════════════════════════
-- CLEANUP
-- ═══════════════════════════════════════════
local connections = {}
local createdInstances = {}
local function track(c) table.insert(connections, c) return c end
local function trackInst(i) table.insert(createdInstances, i) return i end

-- ═══════════════════════════════════════════
-- COLORS
-- ═══════════════════════════════════════════
local C = {
	bg        = Color3.fromRGB(14, 16, 22),
	bgLight   = Color3.fromRGB(22, 25, 35),
	panel     = Color3.fromRGB(20, 22, 32),
	border    = Color3.fromRGB(45, 50, 68),
	accent    = Color3.fromRGB(100, 140, 255),
	green     = Color3.fromRGB(60, 210, 110),
	yellow    = Color3.fromRGB(255, 200, 50),
	orange    = Color3.fromRGB(255, 135, 45),
	red       = Color3.fromRGB(255, 60, 60),
	redDark   = Color3.fromRGB(60, 20, 20),
	orangeDark= Color3.fromRGB(55, 35, 15),
	yellowDark= Color3.fromRGB(50, 45, 15),
	text      = Color3.fromRGB(215, 215, 230),
	textDim   = Color3.fromRGB(130, 135, 160),
	resetBg   = Color3.fromRGB(170, 35, 35),
	resetHov  = Color3.fromRGB(215, 45, 45),
	scanBtn   = Color3.fromRGB(35, 110, 195),
	scanHov   = Color3.fromRGB(50, 140, 235),
	dangerBtn = Color3.fromRGB(180, 50, 50),
	dangerHov = Color3.fromRGB(220, 60, 60),
}

-- ═══════════════════════════════════════════
-- HELPERS
-- ═══════════════════════════════════════════
local function corner(p, r)
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 8); c.Parent = p
end
local function uiStroke(p, col, t)
	local s = Instance.new("UIStroke"); s.Color = col or C.border; s.Thickness = t or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = p
end
local function pad(p, t, b, l, r)
	local u = Instance.new("UIPadding")
	u.PaddingTop = UDim.new(0,t or 8); u.PaddingBottom = UDim.new(0,b or 8)
	u.PaddingLeft = UDim.new(0,l or 10); u.PaddingRight = UDim.new(0,r or 10)
	u.Parent = p
end

local function getFullPath(inst)
	local parts = {}
	local current = inst
	while current and current ~= game do
		table.insert(parts, 1, current.Name)
		current = current.Parent
	end
	return table.concat(parts, " → ")
end

-- ═══════════════════════════════════════════
-- SUSPICIOUS PATTERNS DATABASE
-- ═══════════════════════════════════════════
local SUSPICIOUS_NAMES = {
	-- Direct matches from user's issue
	{pattern = "anticheat", severity = "CRITICAL", reason = "Contains 'anticheat' — likely the function freezing your client"},
	{pattern = "anti_cheat", severity = "CRITICAL", reason = "Anti-cheat variant — may contain crash/freeze loops"},
	{pattern = "anticheats", severity = "CRITICAL", reason = "Anti-cheat variant"},
	{pattern = "remotespy", severity = "HIGH", reason = "RemoteSpy module — debugging/exploit tool injected in game"},
	{pattern = "remote_spy", severity = "HIGH", reason = "RemoteSpy variant"},
	{pattern = "httpspy", severity = "HIGH", reason = "HTTP spy module — monitors network calls"},

	-- Common free model malware names
	{pattern = "vaccine", severity = "HIGH", reason = "Known free-model malware disguised as 'protection'"},
	{pattern = "intval", severity = "HIGH", reason = "Known obfuscated malware name"},
	{pattern = "infecte", severity = "HIGH", reason = "Infection-type free model virus"},
	{pattern = "firebrand", severity = "HIGH", reason = "Known malware payload"},
	{pattern = "synapse", severity = "MEDIUM", reason = "Exploit-tool related name"},
	{pattern = "backdoor", severity = "CRITICAL", reason = "Possible backdoor script"},
	{pattern = "back_door", severity = "CRITICAL", reason = "Possible backdoor script"},
	{pattern = "require%(", severity = "MEDIUM", reason = "Remote require — can load external malicious code"},
	{pattern = "loadstring", severity = "HIGH", reason = "Loads code from strings — common malware technique"},
	{pattern = "crasher", severity = "CRITICAL", reason = "Designed to crash clients"},
	{pattern = "crash", severity = "HIGH", reason = "May contain crash functions"},
	{pattern = "freeze", severity = "HIGH", reason = "May freeze the client"},
	{pattern = "lag_switch", severity = "CRITICAL", reason = "Intentional lag-causing script"},
	{pattern = "lagswitch", severity = "CRITICAL", reason = "Intentional lag-causing script"},

	-- Obfuscation patterns (names that look like they're hiding something)
	{pattern = "^%s+$", severity = "HIGH", reason = "Script name is only whitespace — hidden on purpose", isRegex = true},
	{pattern = "^%.+$", severity = "HIGH", reason = "Script name is only dots — hidden on purpose", isRegex = true},
	{pattern = "^_+$", severity = "MEDIUM", reason = "Script name is only underscores — possibly hiding", isRegex = true},
}

-- Places scripts shouldn't normally be
local SUSPICIOUS_PARENT_CLASSES = {
	"Texture", "Decal", "Sound", "SpecialMesh", "MeshPart",
	"Sparkles", "Fire", "Smoke", "ParticleEmitter", "Light",
	"Beam", "Trail", "Attachment", "Weld", "Motor6D",
	"BodyVelocity", "BodyGyro", "BodyForce", "BodyPosition",
	"UICorner", "UIStroke", "UIPadding", "UIListLayout",
}

-- ═══════════════════════════════════════════
-- GUI SETUP
-- ═══════════════════════════════════════════
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ScriptScanner"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 1000
screenGui.Parent = playerGui
trackInst(screenGui)

-- Main frame
local mainFrame = Instance.new("Frame")
mainFrame.Name = "ScannerPanel"
mainFrame.Size = UDim2.new(0, 520, 0, 580)
mainFrame.Position = UDim2.new(0.5, -260, 0.5, -290)
mainFrame.BackgroundColor3 = C.bg
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui
corner(mainFrame, 12); uiStroke(mainFrame, C.border, 1.5)

-- Shadow
local shadow = Instance.new("ImageLabel")
shadow.Size = UDim2.new(1, 30, 1, 30); shadow.Position = UDim2.new(0, -15, 0, -15)
shadow.BackgroundTransparency = 1; shadow.ImageColor3 = Color3.new(0,0,0)
shadow.ImageTransparency = 0.55; shadow.Image = "rbxassetid://5554236805"
shadow.ScaleType = Enum.ScaleType.Slice; shadow.SliceCenter = Rect.new(23,23,277,277)
shadow.ZIndex = -1; shadow.Parent = mainFrame

-- Title bar
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, 42); titleBar.BackgroundColor3 = C.bgLight
titleBar.BorderSizePixel = 0; titleBar.Parent = mainFrame; corner(titleBar, 12)
local titleMask = Instance.new("Frame")
titleMask.Size = UDim2.new(1, 0, 0, 14); titleMask.Position = UDim2.new(0, 0, 1, -14)
titleMask.BackgroundColor3 = C.bgLight; titleMask.BorderSizePixel = 0; titleMask.Parent = titleBar

local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(1, -100, 1, 0); titleLbl.Position = UDim2.new(0, 14, 0, 0)
titleLbl.BackgroundTransparency = 1; titleLbl.Text = "🔍 SCRIPT SCANNER"
titleLbl.TextColor3 = C.accent; titleLbl.TextSize = 14; titleLbl.Font = Enum.Font.GothamBold
titleLbl.TextXAlignment = Enum.TextXAlignment.Left; titleLbl.Parent = titleBar

-- Drag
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
minBtn.Size = UDim2.new(0, 28, 0, 28); minBtn.Position = UDim2.new(1, -72, 0, 7)
minBtn.BackgroundColor3 = C.border; minBtn.Text = "—"; minBtn.TextColor3 = C.text
minBtn.TextSize = 14; minBtn.Font = Enum.Font.GothamBold; minBtn.BorderSizePixel = 0
minBtn.Parent = titleBar; corner(minBtn, 6)

-- Reset
local resetBtn = Instance.new("TextButton")
resetBtn.Size = UDim2.new(0, 28, 0, 28); resetBtn.Position = UDim2.new(1, -38, 0, 7)
resetBtn.BackgroundColor3 = C.resetBg; resetBtn.Text = "✕"; resetBtn.TextColor3 = Color3.new(1,1,1)
resetBtn.TextSize = 14; resetBtn.Font = Enum.Font.GothamBold; resetBtn.BorderSizePixel = 0
resetBtn.Parent = titleBar; corner(resetBtn, 6)
track(resetBtn.MouseEnter:Connect(function() resetBtn.BackgroundColor3 = C.resetHov end))
track(resetBtn.MouseLeave:Connect(function() resetBtn.BackgroundColor3 = C.resetBg end))

-- Content
local contentFrame = Instance.new("ScrollingFrame")
contentFrame.Name = "Content"
contentFrame.Size = UDim2.new(1, -16, 1, -52)
contentFrame.Position = UDim2.new(0, 8, 0, 46)
contentFrame.BackgroundTransparency = 1; contentFrame.BorderSizePixel = 0
contentFrame.ScrollBarThickness = 5; contentFrame.ScrollBarImageColor3 = C.accent
contentFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
contentFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
contentFrame.Parent = mainFrame

local contentLayout = Instance.new("UIListLayout")
contentLayout.SortOrder = Enum.SortOrder.LayoutOrder
contentLayout.Padding = UDim.new(0, 6)
contentLayout.Parent = contentFrame

-- Minimize toggle
local isMin = false
track(minBtn.MouseButton1Click:Connect(function()
	isMin = not isMin
	if isMin then
		mainFrame.Size = UDim2.new(0, 520, 0, 42)
		minBtn.Text = "+"; contentFrame.Visible = false
	else
		mainFrame.Size = UDim2.new(0, 520, 0, 580)
		minBtn.Text = "—"; contentFrame.Visible = true
	end
end))

-- ═══════════════════════════════════════════
-- STATS SUMMARY SECTION
-- ═══════════════════════════════════════════
local statsFrame = Instance.new("Frame")
statsFrame.Name = "Stats"; statsFrame.Size = UDim2.new(1, -8, 0, 70)
statsFrame.BackgroundColor3 = C.panel; statsFrame.BorderSizePixel = 0
statsFrame.LayoutOrder = 1; statsFrame.Parent = contentFrame
corner(statsFrame, 8); uiStroke(statsFrame, C.border, 1); pad(statsFrame, 8, 8, 10, 10)

local statsTitle = Instance.new("TextLabel")
statsTitle.Size = UDim2.new(1, 0, 0, 16); statsTitle.BackgroundTransparency = 1
statsTitle.Text = "📊 SCAN SUMMARY"; statsTitle.TextColor3 = C.accent
statsTitle.TextSize = 12; statsTitle.Font = Enum.Font.GothamBold
statsTitle.TextXAlignment = Enum.TextXAlignment.Left; statsTitle.Parent = statsFrame

local statsLabel = Instance.new("TextLabel")
statsLabel.Name = "StatsText"; statsLabel.Size = UDim2.new(1, 0, 0, 36)
statsLabel.Position = UDim2.new(0, 0, 0, 20); statsLabel.BackgroundTransparency = 1
statsLabel.Text = "Press SCAN to begin..."; statsLabel.TextColor3 = C.textDim
statsLabel.TextSize = 11; statsLabel.Font = Enum.Font.Gotham
statsLabel.TextXAlignment = Enum.TextXAlignment.Left; statsLabel.TextWrapped = true
statsLabel.Parent = statsFrame

-- ═══════════════════════════════════════════
-- SCAN BUTTON
-- ═══════════════════════════════════════════
local scanBtnFrame = Instance.new("Frame")
scanBtnFrame.Size = UDim2.new(1, -8, 0, 38); scanBtnFrame.BackgroundTransparency = 1
scanBtnFrame.LayoutOrder = 2; scanBtnFrame.Parent = contentFrame

local scanBtn = Instance.new("TextButton")
scanBtn.Size = UDim2.new(1, 0, 0, 34); scanBtn.BackgroundColor3 = C.scanBtn
scanBtn.Text = "🔍  SCAN ENTIRE GAME FOR SUSPICIOUS SCRIPTS"
scanBtn.TextColor3 = Color3.new(1,1,1); scanBtn.TextSize = 13
scanBtn.Font = Enum.Font.GothamBold; scanBtn.BorderSizePixel = 0
scanBtn.Parent = scanBtnFrame; corner(scanBtn, 6)
track(scanBtn.MouseEnter:Connect(function() scanBtn.BackgroundColor3 = C.scanHov end))
track(scanBtn.MouseLeave:Connect(function() scanBtn.BackgroundColor3 = C.scanBtn end))

-- ═══════════════════════════════════════════
-- RESULTS CONTAINER
-- ═══════════════════════════════════════════
local resultsFrame = Instance.new("Frame")
resultsFrame.Name = "Results"; resultsFrame.Size = UDim2.new(1, -8, 0, 0)
resultsFrame.BackgroundTransparency = 1; resultsFrame.AutomaticSize = Enum.AutomaticSize.Y
resultsFrame.LayoutOrder = 3; resultsFrame.Parent = contentFrame

local resultsLayout = Instance.new("UIListLayout")
resultsLayout.SortOrder = Enum.SortOrder.LayoutOrder
resultsLayout.Padding = UDim.new(0, 5)
resultsLayout.Parent = resultsFrame

-- ═══════════════════════════════════════════
-- RESULT ENTRY BUILDER
-- ═══════════════════════════════════════════
local function createResultCard(data, order)
	-- data = {name, path, className, severity, reasons = {}, instance}
	local sevColors = {
		CRITICAL = {bg = C.redDark, border = C.red, text = C.red, icon = "🔴"},
		HIGH     = {bg = C.orangeDark, border = C.orange, text = C.orange, icon = "🟠"},
		MEDIUM   = {bg = C.yellowDark, border = C.yellow, text = C.yellow, icon = "🟡"},
		LOW      = {bg = C.bgLight, border = C.textDim, text = C.textDim, icon = "⚪"},
	}
	local sev = sevColors[data.severity] or sevColors.LOW

	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, 0, 0, 0)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.BackgroundColor3 = sev.bg
	card.BorderSizePixel = 0; card.LayoutOrder = order
	card.Parent = resultsFrame
	corner(card, 8); uiStroke(card, sev.border, 1)
	pad(card, 8, 8, 10, 10)

	local innerLayout = Instance.new("UIListLayout")
	innerLayout.SortOrder = Enum.SortOrder.LayoutOrder
	innerLayout.Padding = UDim.new(0, 4)
	innerLayout.Parent = card

	-- Severity + Name
	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, 0, 0, 18)
	header.BackgroundTransparency = 1; header.LayoutOrder = 1
	header.Text = string.format("%s  %s  —  %s", sev.icon, data.severity, data.name)
	header.TextColor3 = sev.text; header.TextSize = 12
	header.Font = Enum.Font.GothamBold; header.TextXAlignment = Enum.TextXAlignment.Left
	header.Parent = card

	-- Type
	local typeLbl = Instance.new("TextLabel")
	typeLbl.Size = UDim2.new(1, 0, 0, 14)
	typeLbl.BackgroundTransparency = 1; typeLbl.LayoutOrder = 2
	typeLbl.Text = "Type: " .. data.className
	typeLbl.TextColor3 = C.textDim; typeLbl.TextSize = 10
	typeLbl.Font = Enum.Font.Code; typeLbl.TextXAlignment = Enum.TextXAlignment.Left
	typeLbl.Parent = card

	-- Full path
	local pathLbl = Instance.new("TextLabel")
	pathLbl.Size = UDim2.new(1, 0, 0, 0)
	pathLbl.AutomaticSize = Enum.AutomaticSize.Y
	pathLbl.BackgroundTransparency = 1; pathLbl.LayoutOrder = 3
	pathLbl.Text = "📁 " .. data.path
	pathLbl.TextColor3 = C.accent; pathLbl.TextSize = 10
	pathLbl.Font = Enum.Font.Code; pathLbl.TextXAlignment = Enum.TextXAlignment.Left
	pathLbl.TextWrapped = true
	pathLbl.Parent = card

	-- Reasons
	for i, reason in ipairs(data.reasons) do
		local rLbl = Instance.new("TextLabel")
		rLbl.Size = UDim2.new(1, 0, 0, 0)
		rLbl.AutomaticSize = Enum.AutomaticSize.Y
		rLbl.BackgroundTransparency = 1; rLbl.LayoutOrder = 3 + i
		rLbl.Text = "⚠ " .. reason
		rLbl.TextColor3 = sev.text; rLbl.TextSize = 10
		rLbl.Font = Enum.Font.Gotham; rLbl.TextXAlignment = Enum.TextXAlignment.Left
		rLbl.TextWrapped = true
		rLbl.Parent = card
	end

	-- Disable button (tries to disable the script)
	local disableBtn = Instance.new("TextButton")
	disableBtn.Size = UDim2.new(1, 0, 0, 24)
	disableBtn.BackgroundColor3 = C.dangerBtn
	disableBtn.Text = "⛔  ATTEMPT TO DISABLE THIS SCRIPT"
	disableBtn.TextColor3 = Color3.new(1,1,1); disableBtn.TextSize = 10
	disableBtn.Font = Enum.Font.GothamBold; disableBtn.BorderSizePixel = 0
	disableBtn.LayoutOrder = 100; disableBtn.Parent = card
	corner(disableBtn, 4)

	track(disableBtn.MouseEnter:Connect(function() disableBtn.BackgroundColor3 = C.dangerHov end))
	track(disableBtn.MouseLeave:Connect(function() disableBtn.BackgroundColor3 = C.dangerBtn end))

	track(disableBtn.MouseButton1Click:Connect(function()
		if data.instance then
			local success = pcall(function()
				if data.instance:IsA("Script") or data.instance:IsA("LocalScript") then
					data.instance.Disabled = true
				end
				-- Also try destroying it
				data.instance:Destroy()
			end)
			if success then
				disableBtn.Text = "✅  DISABLED & DESTROYED"
				disableBtn.BackgroundColor3 = C.green
			else
				-- Try just disabling
				local s2 = pcall(function()
					if data.instance:IsA("Script") or data.instance:IsA("LocalScript") then
						data.instance.Disabled = true
					end
				end)
				if s2 then
					disableBtn.Text = "✅  DISABLED (couldn't destroy)"
					disableBtn.BackgroundColor3 = C.yellow
				else
					disableBtn.Text = "❌  PROTECTED — Delete manually in Studio"
					disableBtn.BackgroundColor3 = C.textDim
				end
			end
		end
	end))

	return card
end

-- ═══════════════════════════════════════════
-- SCAN LOGIC
-- ═══════════════════════════════════════════
local function runScan()
	-- Clear previous results
	for _, c in ipairs(resultsFrame:GetChildren()) do
		if c:IsA("Frame") then c:Destroy() end
	end

	scanBtn.Text = "⏳  SCANNING..."
	scanBtn.BackgroundColor3 = C.textDim
	statsLabel.Text = "Scanning..."

	task.wait(0.1)

	local totalScripts = 0
	local totalLocal = 0
	local totalModule = 0
	local findings = {} -- {name, path, className, severity, reasons, instance}

	local SEVERITY_RANK = {CRITICAL = 1, HIGH = 2, MEDIUM = 3, LOW = 4}

	-- Scan everywhere the client can access
	local searchLocations = {}
	pcall(function() for _, d in ipairs(game:GetDescendants()) do table.insert(searchLocations, d) end end)

	for _, obj in ipairs(searchLocations) do
		local isScript = obj:IsA("Script") or obj:IsA("LocalScript") or obj:IsA("ModuleScript")
		if not isScript then continue end

		if obj:IsA("Script") then totalScripts = totalScripts + 1
		elseif obj:IsA("LocalScript") then totalLocal = totalLocal + 1
		elseif obj:IsA("ModuleScript") then totalModule = totalModule + 1 end

		-- Skip our own scanner
		if obj:IsDescendantOf(screenGui) then continue end

		local name = obj.Name:lower()
		local fullPath = getFullPath(obj)
		local pathLower = fullPath:lower()
		local reasons = {}
		local highestSeverity = nil

		-- Check name against suspicious patterns
		for _, entry in ipairs(SUSPICIOUS_NAMES) do
			local matched = false
			if entry.isRegex then
				matched = string.match(name, entry.pattern) ~= nil
			else
				-- Check both name and full path
				matched = string.find(name, entry.pattern, 1, true) ~= nil or
				           string.find(pathLower, entry.pattern, 1, true) ~= nil
			end

			if matched then
				table.insert(reasons, entry.reason)
				if not highestSeverity or SEVERITY_RANK[entry.severity] < SEVERITY_RANK[highestSeverity] then
					highestSeverity = entry.severity
				end
			end
		end

		-- Check if script is hidden in a suspicious parent
		if obj.Parent then
			local parentClass = obj.Parent.ClassName
			for _, susClass in ipairs(SUSPICIOUS_PARENT_CLASSES) do
				if parentClass == susClass then
					table.insert(reasons, string.format("Hidden inside a %s — scripts don't belong here!", parentClass))
					if not highestSeverity or SEVERITY_RANK["HIGH"] < SEVERITY_RANK[highestSeverity] then
						highestSeverity = "HIGH"
					end
					break
				end
			end
		end

		-- Check for very short obfuscated names (1-2 chars, not common names)
		if #obj.Name <= 2 and not ({[""] = true, ["e"] = true})[name] then
			local allWeird = true
			for c in obj.Name:gmatch(".") do
				if c:match("[a-zA-Z0-9]") then allWeird = false; break end
			end
			if allWeird or #obj.Name == 0 then
				table.insert(reasons, "Very short/empty name — possibly obfuscated or hidden")
				if not highestSeverity or SEVERITY_RANK["MEDIUM"] < SEVERITY_RANK[highestSeverity] then
					highestSeverity = "MEDIUM"
				end
			end
		end

		-- Specifically flag the scripts from user's console output
		if string.find(pathLower, "clientls", 1, true) and string.find(pathLower, "main", 1, true) then
			table.insert(reasons, "⚡ THIS IS THE SCRIPT from your console — contains anticheat_crash!")
			highestSeverity = "CRITICAL"
		end

		if string.find(pathLower, "remotespy", 1, true) then
			table.insert(reasons, "⚡ RemoteSpy module — detected in your console errors!")
			if not highestSeverity or SEVERITY_RANK["HIGH"] < SEVERITY_RANK[highestSeverity] then
				highestSeverity = "HIGH"
			end
		end

		if string.find(pathLower, "backroomsmodule", 1, true) and string.find(pathLower, "remotespy", 1, true) then
			table.insert(reasons, "⚡ BackroomsModule loading RemoteSpy — from your console!")
			highestSeverity = "CRITICAL"
		end

		-- If any reasons were found, add to findings
		if #reasons > 0 then
			table.insert(findings, {
				name = obj.Name,
				path = fullPath,
				className = obj.ClassName,
				severity = highestSeverity or "LOW",
				reasons = reasons,
				instance = obj,
			})
		end
	end

	-- Sort: CRITICAL first, then HIGH, etc.
	table.sort(findings, function(a, b)
		return (SEVERITY_RANK[a.severity] or 99) < (SEVERITY_RANK[b.severity] or 99)
	end)

	-- Build result cards
	for i, finding in ipairs(findings) do
		createResultCard(finding, i)
	end

	-- Update stats
	local critCount, highCount, medCount = 0, 0, 0
	for _, f in ipairs(findings) do
		if f.severity == "CRITICAL" then critCount = critCount + 1
		elseif f.severity == "HIGH" then highCount = highCount + 1
		elseif f.severity == "MEDIUM" then medCount = medCount + 1 end
	end

	local totalScanned = totalScripts + totalLocal + totalModule
	statsLabel.Text = string.format(
		"Scanned %d scripts (%d Server, %d Local, %d Module)\n🔴 %d Critical  |  🟠 %d High  |  🟡 %d Medium  |  📋 %d Total Findings",
		totalScanned, totalScripts, totalLocal, totalModule,
		critCount, highCount, medCount, #findings
	)

	if critCount > 0 then
		statsLabel.TextColor3 = C.red
	elseif highCount > 0 then
		statsLabel.TextColor3 = C.orange
	elseif medCount > 0 then
		statsLabel.TextColor3 = C.yellow
	else
		statsLabel.TextColor3 = C.green
		statsLabel.Text = statsLabel.Text .. "\n\n🟢 No suspicious scripts found!"
	end

	if #findings == 0 then
		local noResultLbl = Instance.new("TextLabel")
		noResultLbl.Size = UDim2.new(1, 0, 0, 40)
		noResultLbl.BackgroundTransparency = 1
		noResultLbl.Text = "✅ No suspicious scripts detected! Your game looks clean."
		noResultLbl.TextColor3 = C.green; noResultLbl.TextSize = 13
		noResultLbl.Font = Enum.Font.GothamBold; noResultLbl.TextXAlignment = Enum.TextXAlignment.Center
		noResultLbl.Parent = resultsFrame
	end

	scanBtn.Text = "🔍  RE-SCAN GAME"
	scanBtn.BackgroundColor3 = C.scanBtn

	-- Print summary to console too
	print("[ScriptScanner] ═══════════════════════════════════")
	print(string.format("[ScriptScanner] Scanned %d scripts — Found %d suspicious", totalScanned, #findings))
	for _, f in ipairs(findings) do
		print(string.format("[ScriptScanner] [%s] %s — %s", f.severity, f.name, f.path))
		for _, r in ipairs(f.reasons) do
			print(string.format("   → %s", r))
		end
	end
	print("[ScriptScanner] ═══════════════════════════════════")
end

track(scanBtn.MouseButton1Click:Connect(function()
	runScan()
end))

-- ═══════════════════════════════════════════
-- RESET
-- ═══════════════════════════════════════════
track(resetBtn.MouseButton1Click:Connect(function()
	for _, conn in ipairs(connections) do
		pcall(function() conn:Disconnect() end)
	end
	connections = {}
	for _, inst in ipairs(createdInstances) do
		pcall(function() inst:Destroy() end)
	end
	createdInstances = {}
	if screenGui and screenGui.Parent then screenGui:Destroy() end
	print("[ScriptScanner] ✅ Fully reset — all UI removed.")
end))

-- ═══════════════════════════════════════════
-- AUTO-SCAN ON LOAD
-- ═══════════════════════════════════════════
task.delay(1, function()
	runScan()
end)

print("[ScriptScanner] 🔍 Loaded! Auto-scanning in 1 second... ✕ to reset.")
