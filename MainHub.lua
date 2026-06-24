--[[
	╔══════════════════════════════════════════════════════════════╗
	║   UNTITLED COMBAT DEMO REWORK (Marisa) — NEVER DELETE      ║
	║   All-In-One Toolbox Hub — 100% CLIENT-SIDED               ║
	║                                                              ║
	║   Tools:                                                     ║
	║   [1] Performance Profiler — FPS, Memory, Game Scan          ║
	║   [2] Network Optimizer  — Ping, Graph, Server Hop, Smoother ║
	║   [3] Script Scanner     — Find suspicious/malware scripts   ║
	║                                                              ║
	║   Loadstring:                                                ║
	║   loadstring(game:HttpService:GetAsync("RAW_URL"))()         ║
	╚══════════════════════════════════════════════════════════════╝
--]]

-- ═══════════════════════════════════════════════════════════════
-- SERVICES
-- ═══════════════════════════════════════════════════════════════
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ═══════════════════════════════════════════════════════════════
-- GLOBAL CLEANUP REGISTRY
-- ═══════════════════════════════════════════════════════════════
local allConnections = {}
local allInstances = {}

local function trackConn(c) table.insert(allConnections, c) return c end
local function trackInst(i) table.insert(allInstances, i) return i end

-- ═══════════════════════════════════════════════════════════════
-- COLOR PALETTE
-- ═══════════════════════════════════════════════════════════════
local C = {
	bg        = Color3.fromRGB(14, 16, 22),
	bgLight   = Color3.fromRGB(22, 25, 35),
	panel     = Color3.fromRGB(20, 22, 32),
	border    = Color3.fromRGB(45, 50, 68),
	accent    = Color3.fromRGB(100, 140, 255),
	accentDim = Color3.fromRGB(55, 80, 170),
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
	btnBlue   = Color3.fromRGB(35, 110, 195),
	btnBlueH  = Color3.fromRGB(50, 140, 235),
	btnGreen  = Color3.fromRGB(30, 140, 80),
	btnGreenH = Color3.fromRGB(40, 175, 100),
	btnPurple = Color3.fromRGB(100, 60, 180),
	btnPurpleH= Color3.fromRGB(130, 80, 220),
	dangerBtn = Color3.fromRGB(180, 50, 50),
	dangerHov = Color3.fromRGB(220, 60, 60),
}

-- ═══════════════════════════════════════════════════════════════
-- UI HELPERS
-- ═══════════════════════════════════════════════════════════════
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
	u.PaddingLeft = UDim.new(0,l or 10); u.PaddingRight = UDim.new(0,r or 10); u.Parent = p
end
local function makeDraggable(handle, frame)
	local dragging, dragStart, startPos
	trackConn(handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true; dragStart = input.Position; startPos = frame.Position
		end
	end))
	trackConn(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - dragStart
			frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end))
	trackConn(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
end
local function hoverEffect(btn, normalColor, hoverColor)
	trackConn(btn.MouseEnter:Connect(function() btn.BackgroundColor3 = hoverColor end))
	trackConn(btn.MouseLeave:Connect(function() btn.BackgroundColor3 = normalColor end))
end
local function getFullPath(inst)
	local parts = {}
	local cur = inst
	while cur and cur ~= game do table.insert(parts, 1, cur.Name); cur = cur.Parent end
	return table.concat(parts, " → ")
end
local function makeStat(p, y, label)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 18); f.Position = UDim2.new(0, 0, 0, y)
	f.BackgroundTransparency = 1; f.Parent = p
	local n = Instance.new("TextLabel")
	n.Size = UDim2.new(0.55, 0, 1, 0); n.BackgroundTransparency = 1; n.Text = label
	n.TextColor3 = C.textDim; n.TextSize = 11; n.Font = Enum.Font.Gotham
	n.TextXAlignment = Enum.TextXAlignment.Left; n.Parent = f
	local v = Instance.new("TextLabel"); v.Name = "Value"
	v.Size = UDim2.new(0.45, 0, 1, 0); v.Position = UDim2.new(0.55, 0, 0, 0)
	v.BackgroundTransparency = 1; v.Text = "—"; v.TextColor3 = C.text; v.TextSize = 11
	v.Font = Enum.Font.GothamBold; v.TextXAlignment = Enum.TextXAlignment.Right; v.Parent = f
	return v
end

-- ═══════════════════════════════════════════════════════════════
-- MAIN SCREEN GUI
-- ═══════════════════════════════════════════════════════════════
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MarisaToolbox"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 999
screenGui.Parent = playerGui
trackInst(screenGui)

-- ═══════════════════════════════════════════════════════════════
-- HUB MENU (floating bar)
-- ═══════════════════════════════════════════════════════════════
local hubFrame = Instance.new("Frame")
hubFrame.Name = "Hub"
hubFrame.Size = UDim2.new(0, 420, 0, 50)
hubFrame.Position = UDim2.new(0.5, -210, 1, -62)
hubFrame.BackgroundColor3 = C.bg
hubFrame.BorderSizePixel = 0
hubFrame.Parent = screenGui
corner(hubFrame, 12); uiStroke(hubFrame, C.border, 1.5)

-- Hub shadow
local hShadow = Instance.new("ImageLabel")
hShadow.Size = UDim2.new(1, 24, 1, 24); hShadow.Position = UDim2.new(0, -12, 0, -12)
hShadow.BackgroundTransparency = 1; hShadow.ImageColor3 = Color3.new(0,0,0)
hShadow.ImageTransparency = 0.6; hShadow.Image = "rbxassetid://5554236805"
hShadow.ScaleType = Enum.ScaleType.Slice; hShadow.SliceCenter = Rect.new(23,23,277,277)
hShadow.ZIndex = -1; hShadow.Parent = hubFrame

local hubLayout = Instance.new("UIListLayout")
hubLayout.FillDirection = Enum.FillDirection.Horizontal
hubLayout.SortOrder = Enum.SortOrder.LayoutOrder
hubLayout.Padding = UDim.new(0, 4)
hubLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
hubLayout.VerticalAlignment = Enum.VerticalAlignment.Center
hubLayout.Parent = hubFrame

-- Active tool tracking
local activeToolFrame = nil
local activeToolCleanup = nil

local function makeHubBtn(text, color, hoverCol, order)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 125, 0, 36)
	b.BackgroundColor3 = color; b.Text = text; b.TextColor3 = Color3.new(1,1,1)
	b.TextSize = 10; b.Font = Enum.Font.GothamBold; b.BorderSizePixel = 0
	b.LayoutOrder = order; b.Parent = hubFrame; corner(b, 8)
	hoverEffect(b, color, hoverCol)
	return b
end

local profilerBtn = makeHubBtn("⚡ Profiler", C.btnGreen, C.btnGreenH, 1)
local networkBtn  = makeHubBtn("🌐 Network", C.btnBlue, C.btnBlueH, 2)
local scannerBtn  = makeHubBtn("🔍 Scanner", C.btnPurple, C.btnPurpleH, 3)

-- Reset All button (small)
local resetAllBtn = Instance.new("TextButton")
resetAllBtn.Size = UDim2.new(0, 30, 0, 36)
resetAllBtn.BackgroundColor3 = C.resetBg; resetAllBtn.Text = "✕"
resetAllBtn.TextColor3 = Color3.new(1,1,1); resetAllBtn.TextSize = 14
resetAllBtn.Font = Enum.Font.GothamBold; resetAllBtn.BorderSizePixel = 0
resetAllBtn.LayoutOrder = 4; resetAllBtn.Parent = hubFrame; corner(resetAllBtn, 8)
hoverEffect(resetAllBtn, C.resetBg, C.resetHov)

-- Close active tool helper
local function closeActiveTool()
	if activeToolFrame then
		activeToolFrame:Destroy()
		activeToolFrame = nil
	end
	if activeToolCleanup then
		activeToolCleanup()
		activeToolCleanup = nil
	end
end

-- ═══════════════════════════════════════════════════════════════
-- TOOL PANEL BUILDER (shared frame for all tools)
-- ═══════════════════════════════════════════════════════════════
local function createToolPanel(title, width, height, posX)
	closeActiveTool()

	local frame = Instance.new("Frame")
	frame.Name = "ToolPanel"
	frame.Size = UDim2.new(0, width, 0, height)
	frame.Position = UDim2.new(0, posX or 12, 0.5, -(height/2))
	frame.BackgroundColor3 = C.bg; frame.BorderSizePixel = 0
	frame.Parent = screenGui; corner(frame, 12); uiStroke(frame, C.border, 1.5)
	activeToolFrame = frame

	-- Shadow
	local s = Instance.new("ImageLabel")
	s.Size = UDim2.new(1, 30, 1, 30); s.Position = UDim2.new(0, -15, 0, -15)
	s.BackgroundTransparency = 1; s.ImageColor3 = Color3.new(0,0,0)
	s.ImageTransparency = 0.6; s.Image = "rbxassetid://5554236805"
	s.ScaleType = Enum.ScaleType.Slice; s.SliceCenter = Rect.new(23,23,277,277)
	s.ZIndex = -1; s.Parent = frame

	-- Title bar
	local tb = Instance.new("Frame")
	tb.Size = UDim2.new(1, 0, 0, 38); tb.BackgroundColor3 = C.bgLight
	tb.BorderSizePixel = 0; tb.Parent = frame; corner(tb, 12)
	local tbm = Instance.new("Frame")
	tbm.Size = UDim2.new(1, 0, 0, 12); tbm.Position = UDim2.new(0, 0, 1, -12)
	tbm.BackgroundColor3 = C.bgLight; tbm.BorderSizePixel = 0; tbm.Parent = tb

	local tl = Instance.new("TextLabel")
	tl.Size = UDim2.new(1, -50, 1, 0); tl.Position = UDim2.new(0, 14, 0, 0)
	tl.BackgroundTransparency = 1; tl.Text = title; tl.TextColor3 = C.accent
	tl.TextSize = 13; tl.Font = Enum.Font.GothamBold
	tl.TextXAlignment = Enum.TextXAlignment.Left; tl.Parent = tb

	makeDraggable(tb, frame)

	-- Close button
	local cb = Instance.new("TextButton")
	cb.Size = UDim2.new(0, 26, 0, 26); cb.Position = UDim2.new(1, -34, 0, 6)
	cb.BackgroundColor3 = C.resetBg; cb.Text = "✕"; cb.TextColor3 = Color3.new(1,1,1)
	cb.TextSize = 12; cb.Font = Enum.Font.GothamBold; cb.BorderSizePixel = 0
	cb.Parent = tb; corner(cb, 6)
	hoverEffect(cb, C.resetBg, C.resetHov)
	trackConn(cb.MouseButton1Click:Connect(closeActiveTool))

	-- Content scroll
	local content = Instance.new("ScrollingFrame")
	content.Size = UDim2.new(1, -12, 1, -46); content.Position = UDim2.new(0, 6, 0, 42)
	content.BackgroundTransparency = 1; content.BorderSizePixel = 0
	content.ScrollBarThickness = 4; content.ScrollBarImageColor3 = C.accent
	content.CanvasSize = UDim2.new(0,0,0,0); content.AutomaticCanvasSize = Enum.AutomaticSize.Y
	content.Parent = frame

	local cl = Instance.new("UIListLayout")
	cl.SortOrder = Enum.SortOrder.LayoutOrder; cl.Padding = UDim.new(0, 6); cl.Parent = content

	return frame, content
end

local function makeSection(parent, name, order, h)
	local s = Instance.new("Frame")
	s.Name = name; s.Size = UDim2.new(1, -8, 0, h or 100)
	s.BackgroundColor3 = C.panel; s.BorderSizePixel = 0; s.LayoutOrder = order
	s.Parent = parent; corner(s, 8); uiStroke(s, C.border, 1); pad(s, 6, 6, 10, 10)
	return s
end

local function makeTitle(p, txt, y)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, 16); l.Position = UDim2.new(0, 0, 0, y or 0)
	l.BackgroundTransparency = 1; l.Text = txt; l.TextColor3 = C.accent
	l.TextSize = 12; l.Font = Enum.Font.GothamBold; l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = p
end

-- ═══════════════════════════════════════════════════════════════
--  TOOL 1: PERFORMANCE PROFILER
-- ═══════════════════════════════════════════════════════════════
local function openProfiler()
	local toolConns = {}
	local function tc(c) table.insert(toolConns, c); trackConn(c); return c end

	local panel, content = createToolPanel("⚡ PERFORMANCE PROFILER", 380, 520, 12)

	-- Live Stats
	local live = makeSection(content, "Live", 1, 135)
	makeTitle(live, "📊 LIVE PERFORMANCE")
	local fpsVal = makeStat(live, 22, "FPS")
	local pingVal = makeStat(live, 42, "Network Ping")
	local memVal = makeStat(live, 62, "Lua Memory")
	local ftVal = makeStat(live, 82, "Avg Frame Time")
	local spkVal = makeStat(live, 102, "Lag Spikes (30s)")

	local fpsBarBg = Instance.new("Frame")
	fpsBarBg.Size = UDim2.new(1, 0, 0, 6); fpsBarBg.Position = UDim2.new(0, 0, 1, -8)
	fpsBarBg.BackgroundColor3 = C.bgLight; fpsBarBg.BorderSizePixel = 0; fpsBarBg.Parent = live; corner(fpsBarBg, 3)
	local fpsBar = Instance.new("Frame")
	fpsBar.Size = UDim2.new(1, 0, 1, 0); fpsBar.BackgroundColor3 = C.green
	fpsBar.BorderSizePixel = 0; fpsBar.Parent = fpsBarBg; corner(fpsBar, 3)

	-- Verdict
	local verdSec = makeSection(content, "Verdict", 2, 80)
	makeTitle(verdSec, "🔍 LAG VERDICT")
	local verdLbl = Instance.new("TextLabel")
	verdLbl.Size = UDim2.new(1, 0, 0, 40); verdLbl.Position = UDim2.new(0, 0, 0, 24)
	verdLbl.BackgroundTransparency = 1; verdLbl.Text = "Analyzing..."
	verdLbl.TextColor3 = C.textDim; verdLbl.TextSize = 11; verdLbl.Font = Enum.Font.GothamMedium
	verdLbl.TextXAlignment = Enum.TextXAlignment.Left; verdLbl.TextWrapped = true; verdLbl.Parent = verdSec

	-- Scan Button
	local scanSec = makeSection(content, "Scan", 3, 44)
	scanSec.AutomaticSize = Enum.AutomaticSize.Y
	local scanBtn2 = Instance.new("TextButton")
	scanBtn2.Size = UDim2.new(1, 0, 0, 32); scanBtn2.BackgroundColor3 = C.btnBlue
	scanBtn2.Text = "🔎  SCAN GAME FOR LAG SOURCES"; scanBtn2.TextColor3 = Color3.new(1,1,1)
	scanBtn2.TextSize = 12; scanBtn2.Font = Enum.Font.GothamBold; scanBtn2.BorderSizePixel = 0
	scanBtn2.Parent = scanSec; corner(scanBtn2, 6)
	hoverEffect(scanBtn2, C.btnBlue, C.btnBlueH)

	local scanResults = Instance.new("Frame")
	scanResults.Size = UDim2.new(1, 0, 0, 0); scanResults.Position = UDim2.new(0, 0, 0, 38)
	scanResults.BackgroundTransparency = 1; scanResults.AutomaticSize = Enum.AutomaticSize.Y
	scanResults.Parent = scanSec
	local srLayout = Instance.new("UIListLayout")
	srLayout.SortOrder = Enum.SortOrder.LayoutOrder; srLayout.Padding = UDim.new(0, 4); srLayout.Parent = scanResults

	-- Scan entry helper
	local function addScanEntry(text, severity, order)
		local e = Instance.new("Frame")
		e.Size = UDim2.new(1, 0, 0, 22); e.BackgroundColor3 = C.bgLight
		e.BorderSizePixel = 0; e.LayoutOrder = order; e.Parent = scanResults; corner(e, 4)
		local sv = Instance.new("Frame")
		sv.Size = UDim2.new(0, 4, 0, 14); sv.Position = UDim2.new(0, 4, 0.5, -7)
		sv.BorderSizePixel = 0; sv.Parent = e; corner(sv, 2)
		sv.BackgroundColor3 = severity == "high" and C.red or (severity == "medium" and C.orange or (severity == "low" and C.yellow or C.green))
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, -14, 1, 0); t.Position = UDim2.new(0, 14, 0, 0)
		t.BackgroundTransparency = 1; t.Text = text; t.TextColor3 = C.text
		t.TextSize = 10; t.Font = Enum.Font.Code; t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextTruncate = Enum.TextTruncate.AtEnd; t.Parent = e
	end

	-- Scan logic
	tc(scanBtn2.MouseButton1Click:Connect(function()
		for _, c in ipairs(scanResults:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		scanBtn2.Text = "⏳ SCANNING..."; scanBtn2.BackgroundColor3 = C.textDim
		task.wait(0.1)

		local desc = workspace:GetDescendants()
		local counts = {parts=0, meshes=0, unions=0, unanchored=0, particles=0, lights=0, beams=0, trails=0, decals=0, textures=0, transparent=0, humanoids=0, constraints=0, scripts=0, localscripts=0, modules=0, sounds=0, guis=0}
		local heavyModels = {}

		for _, obj in ipairs(desc) do
			if obj:IsA("BasePart") then counts.parts += 1; if not obj.Anchored then counts.unanchored += 1 end; if obj.Transparency > 0 and obj.Transparency < 1 then counts.transparent += 1 end end
			if obj:IsA("MeshPart") or obj:IsA("SpecialMesh") then counts.meshes += 1 end
			if obj:IsA("UnionOperation") then counts.unions += 1 end
			if obj:IsA("ParticleEmitter") or obj:IsA("Fire") or obj:IsA("Smoke") or obj:IsA("Sparkles") then counts.particles += 1 end
			if obj:IsA("Light") then counts.lights += 1 end
			if obj:IsA("Beam") then counts.beams += 1 end
			if obj:IsA("Trail") then counts.trails += 1 end
			if obj:IsA("Decal") then counts.decals += 1 end
			if obj:IsA("Texture") then counts.textures += 1 end
			if obj:IsA("Sound") then counts.sounds += 1 end
			if obj:IsA("Humanoid") then counts.humanoids += 1 end
			if obj:IsA("Constraint") then counts.constraints += 1 end
			if obj:IsA("Script") then counts.scripts += 1 end
			if obj:IsA("LocalScript") then counts.localscripts += 1 end
			if obj:IsA("ModuleScript") then counts.modules += 1 end
			if obj:IsA("ScreenGui") or obj:IsA("BillboardGui") or obj:IsA("SurfaceGui") then counts.guis += 1 end
		end
		for _, obj in ipairs(workspace:GetChildren()) do
			if obj:IsA("Model") then
				local pc = 0; for _, d in ipairs(obj:GetDescendants()) do if d:IsA("BasePart") then pc += 1 end end
				if pc > 200 then table.insert(heavyModels, {name=obj.Name, count=pc}) end
			end
		end
		local postFX = 0
		for _, obj in ipairs(Lighting:GetChildren()) do if obj:IsA("PostEffect") then postFX += 1 end end

		local o = 0
		local function a(t, s) o += 1; addScanEntry(t, s, o) end
		a(string.format("📦 Total Instances: %d", #desc), #desc > 50000 and "high" or (#desc > 20000 and "medium" or "ok"))
		a(string.format("🧱 Parts: %d", counts.parts), counts.parts > 25000 and "high" or (counts.parts > 10000 and "medium" or "ok"))
		a(string.format("🔷 Meshes: %d", counts.meshes), counts.meshes > 5000 and "high" or "ok")
		if counts.unions > 0 then a(string.format("🔶 Unions: %d (slow!)", counts.unions), counts.unions > 200 and "high" or (counts.unions > 50 and "medium" or "low")) end
		if counts.unanchored > 0 then a(string.format("⚙️ Unanchored: %d", counts.unanchored), counts.unanchored > 500 and "high" or (counts.unanchored > 100 and "medium" or "low")) end
		if counts.particles > 0 then a(string.format("✨ Particles: %d", counts.particles), counts.particles > 200 and "high" or (counts.particles > 50 and "medium" or "ok")) end
		if counts.lights > 0 then a(string.format("💡 Lights: %d", counts.lights), counts.lights > 200 and "high" or "ok") end
		if counts.beams + counts.trails > 0 then a(string.format("🌈 Beams: %d | Trails: %d", counts.beams, counts.trails), (counts.beams+counts.trails) > 100 and "high" or "ok") end
		if counts.decals + counts.textures > 0 then a(string.format("🖼️ Decals: %d | Textures: %d", counts.decals, counts.textures), (counts.decals+counts.textures) > 500 and "medium" or "ok") end
		if counts.transparent > 0 then a(string.format("👻 Transparent Parts: %d", counts.transparent), counts.transparent > 2000 and "high" or "ok") end
		if counts.humanoids > 0 then a(string.format("🧍 Humanoids: %d", counts.humanoids), counts.humanoids > 50 and "high" or (counts.humanoids > 20 and "medium" or "ok")) end
		if counts.constraints > 0 then a(string.format("🔗 Constraints: %d", counts.constraints), counts.constraints > 500 and "medium" or "ok") end
		a(string.format("📜 Scripts: %d | Local: %d | Module: %d", counts.scripts, counts.localscripts, counts.modules), "ok")
		if counts.sounds > 0 then a(string.format("🔊 Sounds: %d", counts.sounds), counts.sounds > 100 and "medium" or "ok") end
		if postFX > 0 then a(string.format("🎨 Post-FX: %d", postFX), postFX > 5 and "medium" or "ok") end
		if counts.guis > 0 then a(string.format("🖥️ GUIs: %d", counts.guis), counts.guis > 50 and "medium" or "ok") end
		for _, m in ipairs(heavyModels) do a(string.format("🏗️ Heavy: \"%s\" = %d parts", m.name, m.count), "high") end

		scanBtn2.Text = "🔎  RE-SCAN"; scanBtn2.BackgroundColor3 = C.btnBlue
	end))

	-- Live update loop
	local frameSamples = {}
	local spikeTimes = {}
	local lastT = tick()
	local smoothPing = 0
	local counter = 0

	tc(RunService.RenderStepped:Connect(function(dt)
		local now = tick(); local ft = now - lastT; lastT = now
		table.insert(frameSamples, ft); if #frameSamples > 120 then table.remove(frameSamples, 1) end
		pcall(function() smoothPing = smoothPing * 0.9 + player:GetNetworkPing() * 0.1 end)
		if ft > 0.05 then table.insert(spikeTimes, now) end
		local cutoff = now - 30; local ns = {}; for _, t in ipairs(spikeTimes) do if t > cutoff then table.insert(ns, t) end end; spikeTimes = ns

		counter += 1; if counter % 10 ~= 0 then return end
		local total = 0; for _, f in ipairs(frameSamples) do total += f end
		local avgFT = total / #frameSamples; local avgFPS = 1 / avgFT
		local pingMs = smoothPing * 1000; local memMB = gcinfo() / 1024

		fpsVal.Text = string.format("%.0f", avgFPS)
		fpsVal.TextColor3 = avgFPS >= 55 and C.green or (avgFPS >= 40 and C.yellow or (avgFPS >= 25 and C.orange or C.red))
		pingVal.Text = string.format("%.0f ms", pingMs)
		pingVal.TextColor3 = pingMs <= 80 and C.green or (pingMs <= 150 and C.yellow or (pingMs <= 300 and C.orange or C.red))
		memVal.Text = string.format("%.1f MB", memMB)
		memVal.TextColor3 = memMB > 500 and C.red or (memMB > 256 and C.yellow or C.green)
		ftVal.Text = string.format("%.1f ms", avgFT * 1000)
		ftVal.TextColor3 = avgFT * 1000 > 33 and C.red or (avgFT * 1000 > 20 and C.yellow or C.green)
		spkVal.Text = tostring(#spikeTimes)
		spkVal.TextColor3 = #spikeTimes > 10 and C.red or (#spikeTimes > 3 and C.yellow or C.green)
		fpsBar.Size = UDim2.new(math.clamp(avgFPS / 60, 0, 1), 0, 1, 0)
		fpsBar.BackgroundColor3 = fpsVal.TextColor3

		if #frameSamples >= 30 then
			local hp, lf, ms = pingMs > 150, avgFPS < 40, #spikeTimes > 5
			if hp and lf then verdLbl.Text = "🔴 BOTH — High ping AND low FPS"; verdLbl.TextColor3 = C.red
			elseif hp then verdLbl.Text = "🟡 NETWORK — Ping is high, FPS is fine"; verdLbl.TextColor3 = C.yellow
			elseif lf then verdLbl.Text = "🟠 RENDERING — FPS is low, ping fine. Run scan!"; verdLbl.TextColor3 = C.orange
			elseif ms then verdLbl.Text = "🟡 SPIKES — Intermittent frame drops"; verdLbl.TextColor3 = C.yellow
			else verdLbl.Text = "🟢 ALL GOOD — Performance looks healthy"; verdLbl.TextColor3 = C.green end
		end
	end))

	activeToolCleanup = function()
		for _, c in ipairs(toolConns) do pcall(function() c:Disconnect() end) end
	end
end

-- ═══════════════════════════════════════════════════════════════
--  TOOL 2: NETWORK OPTIMIZER
-- ═══════════════════════════════════════════════════════════════
local function openNetwork()
	local toolConns = {}
	local function tc(c) table.insert(toolConns, c); trackConn(c); return c end

	local panel, content = createToolPanel("🌐 NETWORK OPTIMIZER", 370, 500, 12)

	-- Live Net Stats
	local netSec = makeSection(content, "Net", 1, 125)
	makeTitle(netSec, "📡 NETWORK STATUS")
	local pVal = makeStat(netSec, 22, "Current Ping")
	local aVal = makeStat(netSec, 42, "Avg Ping (60s)")
	local pkVal = makeStat(netSec, 62, "Peak Ping (60s)")
	local qVal = makeStat(netSec, 82, "Connection Quality")
	local jVal = makeStat(netSec, 102, "Jitter (stability)")

	-- Ping Graph
	local graphSec = makeSection(content, "Graph", 2, 100)
	makeTitle(graphSec, "📈 PING HISTORY (60s)")
	local graphFrame = Instance.new("Frame")
	graphFrame.Size = UDim2.new(1, 0, 0, 60); graphFrame.Position = UDim2.new(0, 0, 0, 22)
	graphFrame.BackgroundColor3 = C.bgLight; graphFrame.BorderSizePixel = 0
	graphFrame.ClipsDescendants = true; graphFrame.Parent = graphSec; corner(graphFrame, 6)

	local threshLine = Instance.new("Frame")
	threshLine.Size = UDim2.new(1, 0, 0, 1); threshLine.BackgroundColor3 = C.red
	threshLine.BackgroundTransparency = 0.6; threshLine.BorderSizePixel = 0; threshLine.Parent = graphFrame

	local BARS = 60; local bars = {}; local bw = 1 / BARS
	for i = 1, BARS do
		local b = Instance.new("Frame")
		b.Size = UDim2.new(bw, -1, 0, 0); b.Position = UDim2.new(bw * (i-1), 0, 1, 0)
		b.AnchorPoint = Vector2.new(0, 1); b.BackgroundColor3 = C.accent
		b.BorderSizePixel = 0; b.Parent = graphFrame; corner(b, 1); bars[i] = b
	end

	-- Recommendations
	local recSec = makeSection(content, "Rec", 3, 44)
	recSec.AutomaticSize = Enum.AutomaticSize.Y
	makeTitle(recSec, "💡 RECOMMENDATIONS")
	local recLbl = Instance.new("TextLabel")
	recLbl.Size = UDim2.new(1, 0, 0, 0); recLbl.Position = UDim2.new(0, 0, 0, 22)
	recLbl.AutomaticSize = Enum.AutomaticSize.Y; recLbl.BackgroundTransparency = 1
	recLbl.Text = "Gathering data..."; recLbl.TextColor3 = C.textDim; recLbl.TextSize = 11
	recLbl.Font = Enum.Font.Gotham; recLbl.TextXAlignment = Enum.TextXAlignment.Left
	recLbl.TextWrapped = true; recLbl.Parent = recSec

	-- Tools
	local toolSec = makeSection(content, "Tools", 4, 120)
	makeTitle(toolSec, "🛠️ TOOLS")

	local hopBtn = Instance.new("TextButton")
	hopBtn.Size = UDim2.new(1, 0, 0, 32); hopBtn.Position = UDim2.new(0, 0, 0, 22)
	hopBtn.BackgroundColor3 = C.btnBlue; hopBtn.Text = "🔄  HOP TO DIFFERENT SERVER"
	hopBtn.TextColor3 = Color3.new(1,1,1); hopBtn.TextSize = 12; hopBtn.Font = Enum.Font.GothamBold
	hopBtn.BorderSizePixel = 0; hopBtn.Parent = toolSec; corner(hopBtn, 6)
	hoverEffect(hopBtn, C.btnBlue, C.btnBlueH)
	tc(hopBtn.MouseButton1Click:Connect(function()
		hopBtn.Text = "⏳ TELEPORTING..."; pcall(function() TeleportService:Teleport(game.PlaceId, player) end)
		task.wait(5); hopBtn.Text = "🔄  HOP TO DIFFERENT SERVER"
	end))

	local smootherOn = false
	local smoothConn = nil
	local smoothData = {}
	local smBtn = Instance.new("TextButton")
	smBtn.Size = UDim2.new(1, 0, 0, 32); smBtn.Position = UDim2.new(0, 0, 0, 60)
	smBtn.BackgroundColor3 = C.btnGreen; smBtn.Text = "🧈  ENABLE LAG SMOOTHER"
	smBtn.TextColor3 = Color3.new(1,1,1); smBtn.TextSize = 12; smBtn.Font = Enum.Font.GothamBold
	smBtn.BorderSizePixel = 0; smBtn.Parent = toolSec; corner(smBtn, 6)
	tc(smBtn.MouseButton1Click:Connect(function()
		smootherOn = not smootherOn
		if smootherOn then
			smBtn.Text = "🧈  DISABLE LAG SMOOTHER"; smBtn.BackgroundColor3 = C.orange
			smoothConn = RunService.RenderStepped:Connect(function(dt)
				for _, op in ipairs(Players:GetPlayers()) do
					if op ~= player and op.Character then
						local hrp = op.Character:FindFirstChild("HumanoidRootPart")
						if hrp then
							local k = op.UserId
							if not smoothData[k] then smoothData[k] = {cur = hrp.CFrame} end
							local d = smoothData[k]; d.cur = d.cur:Lerp(hrp.CFrame, math.clamp(dt * 12, 0, 1))
							local diff = (d.cur.Position - hrp.CFrame.Position).Magnitude
							if diff > 0.05 and diff < 20 then hrp.CFrame = d.cur else d.cur = hrp.CFrame end
						end
					end
				end
			end)
			tc(smoothConn)
		else
			smBtn.Text = "🧈  ENABLE LAG SMOOTHER"; smBtn.BackgroundColor3 = C.btnGreen
			if smoothConn then smoothConn:Disconnect(); smoothConn = nil end; smoothData = {}
		end
	end))

	-- Spike banner
	local banner = Instance.new("Frame")
	banner.Size = UDim2.new(0, 280, 0, 36); banner.Position = UDim2.new(0.5, -140, 0, -40)
	banner.BackgroundColor3 = C.red; banner.BorderSizePixel = 0; banner.Visible = false
	banner.Parent = screenGui; corner(banner, 8)
	local bTxt = Instance.new("TextLabel")
	bTxt.Size = UDim2.new(1, -16, 1, 0); bTxt.Position = UDim2.new(0, 8, 0, 0)
	bTxt.BackgroundTransparency = 1; bTxt.TextColor3 = Color3.new(1,1,1); bTxt.TextSize = 12
	bTxt.Font = Enum.Font.GothamBold; bTxt.TextXAlignment = Enum.TextXAlignment.Center; bTxt.Parent = banner
	local bannerCD = 0

	-- Update loop
	local pingHist = {}; local lastPC = 0; local sPing = 0; local uTick = 0
	tc(RunService.Heartbeat:Connect(function(dt)
		local now = tick(); uTick += 1
		local rp = 0; pcall(function() rp = player:GetNetworkPing() end); sPing = sPing * 0.85 + rp * 0.15

		if now - lastPC >= 1 then
			lastPC = now; table.insert(pingHist, rp); if #pingHist > 60 then table.remove(pingHist, 1) end
			local avg = 0; for _, p in ipairs(pingHist) do avg += p end; avg /= math.max(#pingHist, 1)
			if rp > 0.2 and rp > avg * 1.8 and now - bannerCD > 3 then
				bannerCD = now; bTxt.Text = string.format("⚠️ PING SPIKE: %dms", rp*1000)
				banner.Position = UDim2.new(0.5,-140,0,-40); banner.Visible = true; banner.BackgroundTransparency = 0
				TweenService:Create(banner, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Position = UDim2.new(0.5,-140,0,12)}):Play()
				task.delay(2.5, function()
					local tw = TweenService:Create(banner, TweenInfo.new(0.5), {Position = UDim2.new(0.5,-140,0,-40), BackgroundTransparency = 1})
					tw:Play(); tw.Completed:Connect(function() banner.Visible = false; banner.BackgroundTransparency = 0 end)
				end)
			end
		end

		if uTick % 15 ~= 0 then return end
		local pm = sPing * 1000
		pVal.Text = string.format("%d ms", pm)
		pVal.TextColor3 = pm <= 80 and C.green or (pm <= 150 and C.yellow or (pm <= 300 and C.orange or C.red))

		if #pingHist > 0 then
			local sum, peak = 0, 0; for _, p in ipairs(pingHist) do sum += p; if p > peak then peak = p end end
			local avg = sum / #pingHist
			aVal.Text = string.format("%d ms", avg*1000); aVal.TextColor3 = avg*1000 <= 100 and C.green or (avg*1000 <= 200 and C.yellow or C.red)
			pkVal.Text = string.format("%d ms", peak*1000); pkVal.TextColor3 = peak*1000 <= 150 and C.green or (peak*1000 <= 400 and C.orange or C.red)
			local var = 0; for _, p in ipairs(pingHist) do var += (p-avg)^2 end
			local jit = math.sqrt(var/#pingHist)*1000
			jVal.Text = string.format("%.0f ms", jit); jVal.TextColor3 = jit <= 15 and C.green or (jit <= 40 and C.yellow or C.red)
			if avg*1000 <= 80 and jit <= 15 then qVal.Text = "🟢 Excellent"; qVal.TextColor3 = C.green
			elseif avg*1000 <= 120 and jit <= 30 then qVal.Text = "🟢 Good"; qVal.TextColor3 = C.green
			elseif avg*1000 <= 180 then qVal.Text = "🟡 Fair"; qVal.TextColor3 = C.yellow
			elseif avg*1000 <= 300 then qVal.Text = "🟠 Poor"; qVal.TextColor3 = C.orange
			else qVal.Text = "🔴 Bad"; qVal.TextColor3 = C.red end

			local dynMax = math.max(peak*1000, 200); dynMax = math.ceil(dynMax/50)*50
			threshLine.Position = UDim2.new(0, 0, math.clamp(1-(150/dynMax), 0, 1), 0)
			for i = 1, BARS do
				local idx = #pingHist - BARS + i
				if idx >= 1 and idx <= #pingHist then
					local pMs = pingHist[idx]*1000; local h = math.clamp(pMs/dynMax, 0.01, 1)
					bars[i].Size = UDim2.new(bw, -1, h, 0)
					bars[i].BackgroundColor3 = pMs <= 80 and C.green or (pMs <= 150 and C.yellow or (pMs <= 300 and C.orange or C.red))
					bars[i].BackgroundTransparency = 0
				else bars[i].Size = UDim2.new(bw,-1,0,0); bars[i].BackgroundTransparency = 1 end
			end

			local recs = {}
			if avg*1000 > 200 then table.insert(recs, "🔴 High avg ping — try server hopping.") end
			if peak*1000 > 500 then table.insert(recs, "🟠 Huge spikes — WiFi interference or downloads.") end
			if jit > 40 then table.insert(recs, "🟡 Unstable — try ethernet or move closer to router.") end
			if avg*1000 > 150 then table.insert(recs, "💡 Close background apps using internet.") end
			if #recs == 0 then table.insert(recs, "🟢 Connection looks solid!") end
			recLbl.Text = table.concat(recs, "\n\n")
		end
	end))

	activeToolCleanup = function()
		if smoothConn then smoothConn:Disconnect() end; smoothData = {}
		if banner then pcall(function() banner:Destroy() end) end
		for _, c in ipairs(toolConns) do pcall(function() c:Disconnect() end) end
	end
end

-- ═══════════════════════════════════════════════════════════════
--  TOOL 3: SCRIPT SCANNER
-- ═══════════════════════════════════════════════════════════════
local function openScanner()
	local toolConns = {}
	local function tc(c) table.insert(toolConns, c); trackConn(c); return c end

	local panel, content = createToolPanel("🔍 SCRIPT SCANNER", 520, 550, 30)

	-- Stats
	local statsSec = makeSection(content, "Stats", 1, 70)
	makeTitle(statsSec, "📊 SCAN SUMMARY")
	local statsLbl = Instance.new("TextLabel")
	statsLbl.Size = UDim2.new(1, 0, 0, 36); statsLbl.Position = UDim2.new(0, 0, 0, 20)
	statsLbl.BackgroundTransparency = 1; statsLbl.Text = "Press SCAN to begin..."
	statsLbl.TextColor3 = C.textDim; statsLbl.TextSize = 11; statsLbl.Font = Enum.Font.Gotham
	statsLbl.TextXAlignment = Enum.TextXAlignment.Left; statsLbl.TextWrapped = true; statsLbl.Parent = statsSec

	-- Scan button
	local scanFrame = Instance.new("Frame")
	scanFrame.Size = UDim2.new(1, -8, 0, 38); scanFrame.BackgroundTransparency = 1
	scanFrame.LayoutOrder = 2; scanFrame.Parent = content
	local scanBtn3 = Instance.new("TextButton")
	scanBtn3.Size = UDim2.new(1, 0, 0, 34); scanBtn3.BackgroundColor3 = C.btnPurple
	scanBtn3.Text = "🔍  SCAN FOR SUSPICIOUS SCRIPTS"; scanBtn3.TextColor3 = Color3.new(1,1,1)
	scanBtn3.TextSize = 13; scanBtn3.Font = Enum.Font.GothamBold; scanBtn3.BorderSizePixel = 0
	scanBtn3.Parent = scanFrame; corner(scanBtn3, 6)
	hoverEffect(scanBtn3, C.btnPurple, C.btnPurpleH)

	-- Results
	local resultsFrame = Instance.new("Frame")
	resultsFrame.Size = UDim2.new(1, -8, 0, 0); resultsFrame.BackgroundTransparency = 1
	resultsFrame.AutomaticSize = Enum.AutomaticSize.Y; resultsFrame.LayoutOrder = 3; resultsFrame.Parent = content
	local rl = Instance.new("UIListLayout"); rl.SortOrder = Enum.SortOrder.LayoutOrder; rl.Padding = UDim.new(0, 5); rl.Parent = resultsFrame

	-- Suspicious patterns
	local SUS = {
		{p="anticheat", sev="CRITICAL", r="Contains 'anticheat' — likely freezing your client"},
		{p="anti_cheat", sev="CRITICAL", r="Anti-cheat variant — may crash/freeze"},
		{p="remotespy", sev="HIGH", r="RemoteSpy module — exploit/debug tool"},
		{p="remote_spy", sev="HIGH", r="RemoteSpy variant"},
		{p="vaccine", sev="HIGH", r="Known free-model malware"},
		{p="backdoor", sev="CRITICAL", r="Possible backdoor script"},
		{p="back_door", sev="CRITICAL", r="Possible backdoor"},
		{p="loadstring", sev="HIGH", r="Loads code from strings — malware technique"},
		{p="crasher", sev="CRITICAL", r="Designed to crash clients"},
		{p="crash", sev="HIGH", r="May contain crash functions"},
		{p="freeze", sev="HIGH", r="May freeze the client"},
		{p="lagswitch", sev="CRITICAL", r="Intentional lag script"},
		{p="lag_switch", sev="CRITICAL", r="Intentional lag script"},
		{p="httpspy", sev="HIGH", r="HTTP spy module"},
		{p="infecte", sev="HIGH", r="Infection-type virus"},
		{p="firebrand", sev="HIGH", r="Known malware"},
	}
	local SUS_PARENTS = {"Texture","Decal","Sound","SpecialMesh","MeshPart","Sparkles","Fire","Smoke","ParticleEmitter","Light","Beam","Trail","Attachment","Weld","Motor6D","UICorner","UIStroke","UIPadding","UIListLayout"}
	local SEV_RANK = {CRITICAL=1, HIGH=2, MEDIUM=3, LOW=4}

	local function createCard(data, order)
		local sevC = {
			CRITICAL = {bg=C.redDark, bdr=C.red, txt=C.red, ico="🔴"},
			HIGH = {bg=C.orangeDark, bdr=C.orange, txt=C.orange, ico="🟠"},
			MEDIUM = {bg=C.yellowDark, bdr=C.yellow, txt=C.yellow, ico="🟡"},
			LOW = {bg=C.bgLight, bdr=C.textDim, txt=C.textDim, ico="⚪"},
		}
		local sv = sevC[data.sev] or sevC.LOW
		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, 0, 0, 0); card.AutomaticSize = Enum.AutomaticSize.Y
		card.BackgroundColor3 = sv.bg; card.BorderSizePixel = 0; card.LayoutOrder = order
		card.Parent = resultsFrame; corner(card, 8); uiStroke(card, sv.bdr, 1); pad(card, 8, 8, 10, 10)
		local il = Instance.new("UIListLayout"); il.SortOrder = Enum.SortOrder.LayoutOrder; il.Padding = UDim.new(0, 3); il.Parent = card

		local h = Instance.new("TextLabel"); h.Size = UDim2.new(1,0,0,16); h.BackgroundTransparency = 1; h.LayoutOrder = 1
		h.Text = string.format("%s %s — %s", sv.ico, data.sev, data.name)
		h.TextColor3 = sv.txt; h.TextSize = 12; h.Font = Enum.Font.GothamBold; h.TextXAlignment = Enum.TextXAlignment.Left; h.Parent = card

		local tp = Instance.new("TextLabel"); tp.Size = UDim2.new(1,0,0,12); tp.BackgroundTransparency = 1; tp.LayoutOrder = 2
		tp.Text = "Type: " .. data.class; tp.TextColor3 = C.textDim; tp.TextSize = 9; tp.Font = Enum.Font.Code; tp.TextXAlignment = Enum.TextXAlignment.Left; tp.Parent = card

		local pl = Instance.new("TextLabel"); pl.Size = UDim2.new(1,0,0,0); pl.AutomaticSize = Enum.AutomaticSize.Y
		pl.BackgroundTransparency = 1; pl.LayoutOrder = 3; pl.Text = "📁 " .. data.path
		pl.TextColor3 = C.accent; pl.TextSize = 9; pl.Font = Enum.Font.Code; pl.TextXAlignment = Enum.TextXAlignment.Left; pl.TextWrapped = true; pl.Parent = card

		for i, reason in ipairs(data.reasons) do
			local rl2 = Instance.new("TextLabel"); rl2.Size = UDim2.new(1,0,0,0); rl2.AutomaticSize = Enum.AutomaticSize.Y
			rl2.BackgroundTransparency = 1; rl2.LayoutOrder = 3+i; rl2.Text = "⚠ " .. reason
			rl2.TextColor3 = sv.txt; rl2.TextSize = 10; rl2.Font = Enum.Font.Gotham; rl2.TextXAlignment = Enum.TextXAlignment.Left; rl2.TextWrapped = true; rl2.Parent = card
		end

		local db = Instance.new("TextButton"); db.Size = UDim2.new(1,0,0,24); db.BackgroundColor3 = C.dangerBtn
		db.Text = "⛔ DISABLE THIS SCRIPT"; db.TextColor3 = Color3.new(1,1,1); db.TextSize = 10
		db.Font = Enum.Font.GothamBold; db.BorderSizePixel = 0; db.LayoutOrder = 100; db.Parent = card; corner(db, 4)
		hoverEffect(db, C.dangerBtn, C.dangerHov)
		tc(db.MouseButton1Click:Connect(function()
			if data.inst then
				local ok = pcall(function()
					if data.inst:IsA("Script") or data.inst:IsA("LocalScript") then data.inst.Disabled = true end
					data.inst:Destroy()
				end)
				if ok then db.Text = "✅ DISABLED & DESTROYED"; db.BackgroundColor3 = C.green
				else
					pcall(function() if data.inst:IsA("Script") or data.inst:IsA("LocalScript") then data.inst.Disabled = true end end)
					db.Text = "❌ PROTECTED — Delete in Studio"; db.BackgroundColor3 = C.textDim
				end
			end
		end))
	end

	-- Scan logic
	local function runScan()
		for _, c in ipairs(resultsFrame:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
		scanBtn3.Text = "⏳ SCANNING..."; scanBtn3.BackgroundColor3 = C.textDim; task.wait(0.1)

		local ts, tl, tm = 0, 0, 0
		local findings = {}
		local all = {}; pcall(function() for _, d in ipairs(game:GetDescendants()) do table.insert(all, d) end end)

		for _, obj in ipairs(all) do
			if not (obj:IsA("Script") or obj:IsA("LocalScript") or obj:IsA("ModuleScript")) then continue end
			if obj:IsA("Script") then ts += 1 elseif obj:IsA("LocalScript") then tl += 1 else tm += 1 end
			if obj:IsDescendantOf(screenGui) then continue end

			local name = obj.Name:lower(); local fp = getFullPath(obj); local fpl = fp:lower()
			local reasons = {}; local highest = nil

			for _, e in ipairs(SUS) do
				if string.find(name, e.p, 1, true) or string.find(fpl, e.p, 1, true) then
					table.insert(reasons, e.r)
					if not highest or SEV_RANK[e.sev] < SEV_RANK[highest] then highest = e.sev end
				end
			end
			if obj.Parent then
				for _, sc in ipairs(SUS_PARENTS) do
					if obj.Parent.ClassName == sc then
						table.insert(reasons, string.format("Hidden inside a %s!", obj.Parent.ClassName))
						if not highest or SEV_RANK["HIGH"] < SEV_RANK[highest] then highest = "HIGH" end; break
					end
				end
			end
			if fpl:find("clientls") and fpl:find("main") then
				table.insert(reasons, "⚡ THIS SCRIPT contains anticheat_crash!"); highest = "CRITICAL"
			end
			if fpl:find("remotespy") then
				table.insert(reasons, "⚡ RemoteSpy detected!")
				if not highest or SEV_RANK["HIGH"] < SEV_RANK[highest] then highest = "HIGH" end
			end
			if #obj.Name <= 2 then
				local weird = true; for ch in obj.Name:gmatch(".") do if ch:match("[a-zA-Z0-9]") then weird = false; break end end
				if weird or #obj.Name == 0 then
					table.insert(reasons, "Empty/obfuscated name — hidden on purpose")
					if not highest or SEV_RANK["MEDIUM"] < SEV_RANK[highest] then highest = "MEDIUM" end
				end
			end

			if #reasons > 0 then
				table.insert(findings, {name=obj.Name, path=fp, class=obj.ClassName, sev=highest or "LOW", reasons=reasons, inst=obj})
			end
		end

		table.sort(findings, function(a, b) return (SEV_RANK[a.sev] or 99) < (SEV_RANK[b.sev] or 99) end)
		for i, f in ipairs(findings) do createCard(f, i) end

		local crit, high, med = 0, 0, 0
		for _, f in ipairs(findings) do
			if f.sev == "CRITICAL" then crit += 1 elseif f.sev == "HIGH" then high += 1 elseif f.sev == "MEDIUM" then med += 1 end
		end
		statsLbl.Text = string.format("Scanned %d scripts (%d Server, %d Local, %d Module)\n🔴 %d Critical | 🟠 %d High | 🟡 %d Medium | 📋 %d Total", ts+tl+tm, ts, tl, tm, crit, high, med, #findings)
		statsLbl.TextColor3 = crit > 0 and C.red or (high > 0 and C.orange or (med > 0 and C.yellow or C.green))
		if #findings == 0 then statsLbl.Text = statsLbl.Text .. "\n\n🟢 No suspicious scripts found!" end

		scanBtn3.Text = "🔍  RE-SCAN"; scanBtn3.BackgroundColor3 = C.btnPurple
		print("[ScriptScanner] Found " .. #findings .. " suspicious scripts")
	end

	tc(scanBtn3.MouseButton1Click:Connect(function() runScan() end))
	task.delay(0.5, runScan) -- auto scan

	activeToolCleanup = function()
		for _, c in ipairs(toolConns) do pcall(function() c:Disconnect() end) end
	end
end

-- ═══════════════════════════════════════════════════════════════
-- HUB BUTTON CONNECTIONS
-- ═══════════════════════════════════════════════════════════════
trackConn(profilerBtn.MouseButton1Click:Connect(openProfiler))
trackConn(networkBtn.MouseButton1Click:Connect(openNetwork))
trackConn(scannerBtn.MouseButton1Click:Connect(openScanner))

-- ═══════════════════════════════════════════════════════════════
-- MASTER RESET — NUKE EVERYTHING
-- ═══════════════════════════════════════════════════════════════
trackConn(resetAllBtn.MouseButton1Click:Connect(function()
	closeActiveTool()
	for _, c in ipairs(allConnections) do pcall(function() c:Disconnect() end) end
	allConnections = {}
	for _, i in ipairs(allInstances) do pcall(function() i:Destroy() end) end
	allInstances = {}
	if screenGui and screenGui.Parent then screenGui:Destroy() end
	print("[MarisaToolbox] ✅ Everything removed. Clean slate.")
end))

-- ═══════════════════════════════════════════════════════════════
-- STARTUP
-- ═══════════════════════════════════════════════════════════════
print("═══════════════════════════════════════════════════")
print("  ⚡ Marisa Toolbox Loaded!")
print("  Use the hub bar at the bottom to open tools.")
print("  ✕ = Remove everything.")
print("═══════════════════════════════════════════════════")
