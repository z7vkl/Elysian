-- UI library only (taken from Elysian Hub)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local TeleportService = game:GetService("TeleportService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer
local getgenv = getgenv or function() return _G end
getgenv().Toggles = getgenv().Toggles or {}
getgenv().Options = getgenv().Options or {}
getgenv().EnableLogs = getgenv().EnableLogs ~= false -- default true

local setclipboard = setclipboard or (getgenv and getgenv().setclipboard)
local getclipboard = getclipboard or (getgenv and getgenv().getclipboard)


-- Cloneref / gethui style protection (Infinite Yield style)
local function missing(t, f, fallback)
	if type(f) == t then return f end
	return fallback
end
local cloneref = missing("function", cloneref, function(...) return ... end)
local gethui = missing("function", gethui or get_hidden_gui, nil)

local LOAD_START_TIME = tick()

-- Hardcoded Lucide icons (rbxassetid) — no external loadstring dependency
local LucideAssets = {
	["lucide-bell"] = "rbxassetid://10709775704",
	["lucide-bell-ring"] = "rbxassetid://10709775560",
	["lucide-box"] = "rbxassetid://10709782497",
	["lucide-check"] = "rbxassetid://10709790644",
	["lucide-check-circle"] = "rbxassetid://10709790387",
	["lucide-check-square"] = "rbxassetid://10709790537",
	["lucide-chevron-down"] = "rbxassetid://10709790948",
	["lucide-chevron-up"] = "rbxassetid://10709791523",
	["lucide-chevron-left"] = "rbxassetid://10709791281",
	["lucide-chevron-right"] = "rbxassetid://10709791437",
	["lucide-eye"] = "rbxassetid://10723346959",
	["lucide-external-link"] = "rbxassetid://10723346684",
	["lucide-home"] = "rbxassetid://10723407389",
	["lucide-maximize"] = "rbxassetid://10734886735",
	["lucide-minus"] = "rbxassetid://10734896206",
	["lucide-move-diagonal-2"] = "rbxassetid://10734898934",
	["lucide-settings"] = "rbxassetid://10734950309",
	["lucide-snowflake"] = "rbxassetid://10734964600",
	["lucide-user"] = "rbxassetid://10747373176",
	["lucide-search"] = "rbxassetid://10734943674",
	["lucide-x"] = "rbxassetid://10747384394",
	["lucide-circle"] = "rbxassetid://10709798174",
}

local function Lucide(name)
	local key = name
	if not string.find(name, "lucide-", 1, true) then
		key = "lucide-" .. name
	end
	return LucideAssets[key] or LucideAssets["lucide-box"] or ""
end

local Library = {
	Unloaded = false,
	ToggleKey = Enum.KeyCode.RightControl,
	DragSmoothness = 0.12,
	Theme = {
		-- Liquid glass frosted panels
		Main = Color3.fromRGB(10, 10, 14),
		TopBar = Color3.fromRGB(18, 18, 24),
		Card = Color3.fromRGB(16, 16, 22),
		Element = Color3.fromRGB(28, 28, 36),
		Border = Color3.fromRGB(80, 80, 95),
		Shadow = Color3.fromRGB(0, 0, 0),
		Accent = Color3.fromRGB(200, 200, 210),
		Text = Color3.fromRGB(245, 245, 250),
		SubText = Color3.fromRGB(160, 160, 175),
		Font = Enum.Font.Gotham,
		BackgroundImage = "",
	},
	Connections = {},
	IconImages = {},
	OutlineStrokes = {},
	ShadowStrokes = {},
	GlassBackgrounds = {},
	GroupboxBackgrounds = {},
	ElementBackgrounds = {},
	DividerFrames = {},
	TextObjects = {},
	TabIcons = {},
	BindingKey = false,
	ThemesFolder = "ElysianThemes",
	ConfigsFolder = "ElysianConfigs",
	DefaultTheme = nil,
	AutoloadConfig = nil,
	Threads = {},
	SoundService = game:GetService("SoundService"),
	NotifySoundId = "rbxassetid://131390520971848",
	SetUIVisible = function(self, visible) end,
	ToggleUI = function(self) end,
	_UpdateCursorState = function() end,
}

local function track(conn)
	table.insert(Library.Connections, conn)
	return conn
end

local function spawnTracked(fn, ...)
	local thread = task.spawn(fn, ...)
	table.insert(Library.Threads, thread)
	return thread
end

local function Create(class, props)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	return inst
end

Library.ElementCorners = Library.ElementCorners or {}
Library.WindowCorners = Library.WindowCorners or {}

local function Corner(parent, radius, trackAs)
	local c = Create("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = parent })
	-- trackAs: "window" | "element" | nil
	if trackAs == "window" then
		table.insert(Library.WindowCorners, c)
	elseif trackAs == "element" then
		table.insert(Library.ElementCorners, c)
	end
	return c
end

function Library:ApplyCornerRadius(radius)
	radius = math.clamp(tonumber(radius) or 8, 0, 24)
	self.CornerRadius = radius
	for _, corner in ipairs(self.WindowCorners or {}) do
		if corner and corner.Parent then
			corner.CornerRadius = UDim.new(0, radius)
		end
	end
	-- In-UI buttons / keybinds use a slightly tighter radius
	local elemR = math.max(2, math.floor(radius * 0.55))
	for _, corner in ipairs(self.ElementCorners or {}) do
		if corner and corner.Parent then
			corner.CornerRadius = UDim.new(0, elemR)
		end
	end
end

-- Outline stroke (Border / Outline Colour only)
local function Stroke(parent, transparency)
	local s = Create("UIStroke", {
		Name = "ElysianOutlineStroke",
		Color = Library.Theme.Border,
		Thickness = 1,
		Transparency = (transparency ~= nil) and transparency or 0.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
	table.insert(Library.OutlineStrokes, s)
	return s
end

-- Shadow stroke (Shadow Colour only — does not share Outline colour)
local function ShadowStroke(parent, transparency)
	local s = Create("UIStroke", {
		Name = "ElysianShadowStroke",
		Color = Library.Theme.Shadow,
		Thickness = 1.5,
		Transparency = (transparency ~= nil) and transparency or 0.65,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
	table.insert(Library.ShadowStrokes, s)
	return s
end

-- Reverie-style dual stroke: outline + independent shadow
local function DualStroke(parent, outlineT, shadowT)
	local outline = Stroke(parent, outlineT)
	local shadow = ShadowStroke(parent, shadowT)
	return outline, shadow
end

local function TrackGlassBg(frame)
	table.insert(Library.GlassBackgrounds, frame)
	frame.BackgroundColor3 = Library.Theme.Main
	return frame
end

local function TrackGroupboxBg(frame)
	table.insert(Library.GroupboxBackgrounds, frame)
	frame.BackgroundColor3 = Library.Theme.Card
	return frame
end

local function TrackElementBg(frame)
	Library.ElementBackgrounds = Library.ElementBackgrounds or {}
	table.insert(Library.ElementBackgrounds, frame)
	frame.BackgroundColor3 = Library.Theme.Card
	return frame
end

local function TrackText(obj)
	table.insert(Library.TextObjects, obj)
	obj.TextColor3 = Library.Theme.Text
	obj.Font = Library.Theme.Font
	return obj
end

local function TrackIcon(img)
	table.insert(Library.IconImages, img)
	img.ImageColor3 = Library.Theme.Accent
	return img
end

local function ApplyAccent()
	for _, img in ipairs(Library.IconImages) do
		if img and img.Parent then img.ImageColor3 = Library.Theme.Accent end
	end
	-- Tab icons also follow Accent colour
	for _, img in ipairs(Library.TabIcons or {}) do
		if img and img.Parent then img.ImageColor3 = Library.Theme.Accent end
	end
	for _, d in ipairs(Library.DividerFrames or {}) do
		if d and d.Parent then d.BackgroundColor3 = Library.Theme.Accent end
	end
end

local function ApplyOutline()
	for _, s in ipairs(Library.OutlineStrokes) do
		if s and s.Parent then s.Color = Library.Theme.Border end
	end
end

local function ApplyShadow()
	for _, s in ipairs(Library.ShadowStrokes) do
		if s and s.Parent then s.Color = Library.Theme.Shadow end
	end
end

local function ApplyGlassBackground()
	for _, f in ipairs(Library.GlassBackgrounds) do
		if f and f.Parent then f.BackgroundColor3 = Library.Theme.Main end
	end
end

local function ApplyGroupboxBackground()
	for _, f in ipairs(Library.GroupboxBackgrounds) do
		if f and f.Parent then f.BackgroundColor3 = Library.Theme.Card end
	end
	for _, f in ipairs(Library.ElementBackgrounds or {}) do
		if f and f.Parent then f.BackgroundColor3 = Library.Theme.Card end
	end
end

local function ApplyFontColor()
	for _, t in ipairs(Library.TextObjects) do
		if t and t.Parent then t.TextColor3 = Library.Theme.Text end
	end
	-- Tab icons stay on Accent (ApplyAccent owns them)
end

local function ApplyFontFace()
	for _, t in ipairs(Library.TextObjects) do
		if t and t.Parent then pcall(function() t.Font = Library.Theme.Font end) end
	end
end

local function EnsureFolder(name)
	if not isfolder or not makefolder then return false end
	if not isfolder(name) then makefolder(name) end
	return true
end

local function ListJsonFiles(folder)
	local list = {}
	if isfolder and listfiles and isfolder(folder) then
		for _, path in ipairs(listfiles(folder)) do
			local name = path:match("([^/\\]+)%.json$")
			if name then table.insert(list, name) end
		end
	end
	table.sort(list)
	return list
end

local function GetGreeting()
	local h = tonumber(os.date("%H")) or 12
	if h < 5 then return "Good Night"
	elseif h < 12 then return "Good Morning"
	elseif h < 17 then return "Good Afternoon"
	elseif h < 21 then return "Good Evening" end
	return "Good Night"
end

local function GetRegion()
	local ok, result = pcall(function()
		return (game:GetService("LocalizationService") :: any).RobloxLocaleId
	end)
	if ok and type(result) == "string" and result ~= "" then return result end
	return "Unknown"
end

function Library:SaveTheme(name)
	if not writefile then return self:Notify("writefile unsupported", 3) end
	EnsureFolder(self.ThemesFolder)
	local data = {
		Accent = { R = self.Theme.Accent.R, G = self.Theme.Accent.G, B = self.Theme.Accent.B },
		Border = { R = self.Theme.Border.R, G = self.Theme.Border.G, B = self.Theme.Border.B },
		Shadow = { R = self.Theme.Shadow.R, G = self.Theme.Shadow.G, B = self.Theme.Shadow.B },
		Text = { R = self.Theme.Text.R, G = self.Theme.Text.G, B = self.Theme.Text.B },
		Main = { R = self.Theme.Main.R, G = self.Theme.Main.G, B = self.Theme.Main.B },
		Card = { R = self.Theme.Card.R, G = self.Theme.Card.G, B = self.Theme.Card.B },
		Font = tostring(self.Theme.Font):match("Enum%.Font%.(.+)") or "Gotham",
		BackgroundImage = self.Theme.BackgroundImage or "",
	}
	writefile(self.ThemesFolder .. "/" .. name .. ".json", HttpService:JSONEncode(data))
	self:Notify("Theme saved: " .. name, 2)
end

function Library:LoadTheme(name)
	if not (readfile and isfile) then return end
	local path = self.ThemesFolder .. "/" .. name .. ".json"
	if not isfile(path) then return self:Notify("Theme not found", 3) end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
	if not ok or type(data) ~= "table" then return end
	if data.Accent then self.Theme.Accent = Color3.new(data.Accent.R, data.Accent.G, data.Accent.B) ApplyAccent() end
	if data.Border then self.Theme.Border = Color3.new(data.Border.R, data.Border.G, data.Border.B) ApplyOutline() end
	if data.Shadow then self.Theme.Shadow = Color3.new(data.Shadow.R, data.Shadow.G, data.Shadow.B) ApplyShadow() end
	if data.Text then self.Theme.Text = Color3.new(data.Text.R, data.Text.G, data.Text.B) ApplyFontColor() end
	if data.Main then
		self.Theme.Main = Color3.new(data.Main.R, data.Main.G, data.Main.B)
		self.Theme.TopBar = self.Theme.Main
		ApplyGlassBackground()
	end
	if data.Card then
		self.Theme.Card = Color3.new(data.Card.R, data.Card.G, data.Card.B)
		ApplyGroupboxBackground()
	end
	if data.Font and Enum.Font[data.Font] then self.Theme.Font = Enum.Font[data.Font] ApplyFontFace() end
	if data.BackgroundImage then
		self.Theme.BackgroundImage = data.BackgroundImage
		if self.SetBackgroundImage then self.SetBackgroundImage(data.BackgroundImage) end
	end
	self:Notify("Theme loaded: " .. name, 2)
end

function Library:SaveConfig(name)
	if not writefile then return self:Notify("writefile unsupported", 3) end
	EnsureFolder(self.ConfigsFolder)
	local data = { Toggles = {}, Options = {} }
	for flag, obj in pairs(getgenv().Toggles) do data.Toggles[flag] = obj.Value end
	for flag, obj in pairs(getgenv().Options) do
		local val: any = obj.Value
		if typeof(val) == "Color3" then
			data.Options[flag] = { R = val.R, G = val.G, B = val.B, _type = "Color3" }
		elseif typeof(val) == "EnumItem" then
			data.Options[flag] = { Name = val.Name, _type = "Enum" }
		else
			data.Options[flag] = val
		end
	end
	writefile(self.ConfigsFolder .. "/" .. name .. ".json", HttpService:JSONEncode(data))
	self:Notify("Config saved: " .. name, 2)
end

function Library:LoadConfig(name)
	if not (readfile and isfile) then return end
	local path = self.ConfigsFolder .. "/" .. name .. ".json"
	if not isfile(path) then return self:Notify("Config not found", 3) end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
	if not ok or type(data) ~= "table" then return end

	-- Obsidian-style safe load:
	-- 1) Force movement toggles OFF so slider callbacks cannot apply jump/walk yet
	-- 2) Load all Options (values only)
	-- 3) Load Toggles last (enable callbacks apply the already-loaded values)
	for flag, val in pairs(data.Options or {}) do
		local opt: any = getgenv().Options[flag]
		if opt and opt.SetValue then
			if type(val) == "table" and val._type == "Color3" then
				opt:SetValue(Color3.new(val.R, val.G, val.B))
			elseif type(val) == "table" and val._type == "Enum" and val.Name then
				local enum = Enum.KeyCode[val.Name] or Enum.Font[val.Name]
				if enum then opt:SetValue(enum) end
			else
				opt:SetValue(val)
			end
		end
	end

	for flag, val in pairs(data.Toggles or {}) do
		local tog: any = getgenv().Toggles[flag]
		if tog and tog.SetValue then
			tog:SetValue(val)
		end
	end

	self:Notify("Config loaded: " .. name, 2)
end

function Library:CreateWindow(Config)
	Config = Config or {}
	local TitleText = Config.Title or "Elysian"
	self.ToggleKey = Config.ToggleKeybind or Enum.KeyCode.RightControl

	-- Infinite Yield style GUI parenting (gethui / protect / CoreGui)
	local function randomString()
		local length = math.random(10, 20)
		local array = {}
		for i = 1, length do
			array[i] = string.char(math.random(97, 122))
		end
		return table.concat(array)
	end
	local ParentGui
	if gethui then
		ParentGui = gethui()
	else
		ParentGui = (pcall(function() return CoreGui.Name end) and CoreGui) or LocalPlayer:WaitForChild("PlayerGui")
	end
	-- Destroy any previous instance (by attribute or name)
	for _, child in ipairs(ParentGui:GetChildren()) do
		if child:GetAttribute("ElysianUI") or child.Name == "ElysianUILib" then
			pcall(function() child:Destroy() end)
		end
	end

	local ScreenGui = Create("ScreenGui", {
		Name = randomString(),
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 1e9,
		Parent = ParentGui,
	})
	ScreenGui:SetAttribute("ElysianUI", true)

	-- Screen blur when UI is open
	local LibraryBlur = Lighting:FindFirstChild("ElysianBlur")
	if LibraryBlur then LibraryBlur:Destroy() end
	LibraryBlur = Instance.new("BlurEffect")
	LibraryBlur.Name = "ElysianBlur"
	LibraryBlur.Size = 0
	LibraryBlur.Parent = Lighting
	Library._BlurEffect = LibraryBlur
	-- Fade in blur since UI starts open
	TweenService:Create(LibraryBlur, TweenInfo.new(0.25, Enum.EasingStyle.Linear), { Size = 12 }):Play()

	pcall(function()
		if syn and syn.protect_gui then syn.protect_gui(ScreenGui) end
	end)

	local MasterContainer = Create("Frame", {
		Name = "MasterContainer", Size = UDim2.fromOffset(680, 520),
		Position = UDim2.new(0.5, -340, 0.5, -260), BackgroundTransparency = 1, Parent = ScreenGui,
	})

	-- Transparent top strip (no solid window-title background). Title overlay + tabs float above body.
	local TopBar = Create("Frame", {
		Name = "TopBar", Size = UDim2.new(1, 0, 0, 48),
		BackgroundTransparency = 1,
		BorderSizePixel = 0, Parent = MasterContainer,
	})
	Library.WindowCorners = Library.WindowCorners or {}

	-- Title overlay: same height as tab buttons (40), left-aligned with body, vertically centered
	local TitleOverlay = Create("Frame", {
		Name = "TitleOverlay",
		Size = UDim2.fromOffset(142, 40),
		Position = UDim2.new(0, 0, 0.5, -20),
		BackgroundColor3 = Library.Theme.Main,
		BackgroundTransparency = 0.50,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = TopBar,
	})
	local TitleOverlayCorner = Corner(TitleOverlay, 10)
	DualStroke(TitleOverlay, 0.45, 0.7)
	TrackGlassBg(TitleOverlay)
	table.insert(Library.WindowCorners, TitleOverlayCorner)

	local TitleIcon = Create("ImageLabel", {
		Size = UDim2.fromOffset(22, 22),
		Position = UDim2.new(0, 12, 0.5, -11),
		BackgroundTransparency = 1,
		Image = Lucide("snowflake"),
		ZIndex = 6,
		Parent = TitleOverlay,
	})
	TrackIcon(TitleIcon)
	local TitleLabel = Create("TextLabel", {
		Size = UDim2.new(1, -42, 1, 0),
		Position = UDim2.fromOffset(38, 0),
		BackgroundTransparency = 1,
		Text = TitleText,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 6,
		Parent = TitleOverlay,
	})
	TrackText(TitleLabel)
	TitleLabel.Font = Enum.Font.GothamBold

	local SepLeft = Create("TextLabel", {
		Size = UDim2.fromOffset(8, 28), Position = UDim2.new(0, 150, 0.5, -14),
		BackgroundTransparency = 1, Text = "|", TextSize = 14, Parent = TopBar,
	})
	TrackText(SepLeft) SepLeft.Font = Enum.Font.GothamBold

	-- Tab strip: equidistant icons, gap from | separators, custom scrollbar only when scrolling
	local TabButtonsHolder = Create("ScrollingFrame", {
		Name = "TabButtonsHolder",
		Size = UDim2.new(1, -280, 0, 40),
		Position = UDim2.new(0, 168, 0.5, -20),
		BackgroundTransparency = 1,
		ScrollBarThickness = 0, -- hide default; we draw custom Obsidian-style bar
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		BorderSizePixel = 0,
		Parent = TopBar,
	})
	local TabListLayout = Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 12), -- equal gap between tab icons
		VerticalAlignment = Enum.VerticalAlignment.Center,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		Parent = TabButtonsHolder,
	})
	Create("UIPadding", {
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6),
		Parent = TabButtonsHolder,
	})

	-- Custom horizontal scrollbar (Obsidian-style thin accent bar) — only visible when content overflows
	local TabScrollBarTrack = Create("Frame", {
		Name = "TabScrollBarTrack",
		Size = UDim2.new(1, -12, 0, 3),
		Position = UDim2.new(0, 6, 1, -4),
		BackgroundColor3 = Library.Theme.Element,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 10,
		Parent = TabButtonsHolder,
	})
	Corner(TabScrollBarTrack, 2)
	local TabScrollBarThumb = Create("Frame", {
		Name = "TabScrollBarThumb",
		Size = UDim2.new(0.3, 0, 1, 0),
		BackgroundColor3 = Library.Theme.Accent,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		ZIndex = 11,
		Parent = TabScrollBarTrack,
	})
	Corner(TabScrollBarThumb, 2)
	table.insert(Library.DividerFrames, TabScrollBarThumb) -- track accent colour

	local function updateTabScrollBar()
		local abs = TabButtonsHolder.AbsoluteSize.X
		local can = TabButtonsHolder.CanvasSize.X.Offset
		if can <= abs + 1 then
			TabScrollBarTrack.Visible = false
			return
		end
		TabScrollBarTrack.Visible = true
		local ratio = abs / can
		TabScrollBarThumb.Size = UDim2.new(math.clamp(ratio, 0.08, 1), 0, 1, 0)
		local maxScroll = can - abs
		local scroll = TabButtonsHolder.CanvasPosition.X
		local pos = (maxScroll > 0) and (scroll / maxScroll) or 0
		local thumbW = TabScrollBarThumb.AbsoluteSize.X
		local trackW = TabScrollBarTrack.AbsoluteSize.X
		TabScrollBarThumb.Position = UDim2.new(0, pos * math.max(0, trackW - thumbW), 0, 0)
	end
	TabButtonsHolder:GetPropertyChangedSignal("CanvasPosition"):Connect(updateTabScrollBar)
	TabButtonsHolder:GetPropertyChangedSignal("CanvasSize"):Connect(updateTabScrollBar)
	TabButtonsHolder:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateTabScrollBar)
	task.defer(updateTabScrollBar)

	-- Shorter right separator; gap between bell and minimize
	local SepRight = Create("TextLabel", {
		Size = UDim2.fromOffset(8, 28), Position = UDim2.new(1, -100, 0.5, -14),
		BackgroundTransparency = 1, Text = "|", TextSize = 14, Parent = TopBar,
	})
	TrackText(SepRight) SepRight.Font = Enum.Font.GothamBold

	-- Notification log history
	Library.NotificationLog = Library.NotificationLog or {}

	local function makeGlassBtn(parent, xOffset)
		local btn = Create("TextButton", {
			Size = UDim2.fromOffset(40, 40),
			Position = UDim2.new(1, xOffset, 0.5, -20),
			BackgroundColor3 = Library.Theme.Main,
			BackgroundTransparency = 0.50,
			Text = "",
			AutoButtonColor = false,
			Parent = parent,
		})
		local btnCorner = Corner(btn, 10)
		DualStroke(btn, 0.45, 0.7)
		TrackGlassBg(btn)
		table.insert(Library.WindowCorners, btnCorner)
		return btn
	end

	-- Bell = Notification Logs (match hub-name height; Accent icon)
	local TOP_ICON_BASE, TOP_ICON_ZOOM = 22, 26
	local function topIconPos(sz)
		local pad = math.floor((40 - sz) / 2)
		return UDim2.fromOffset(pad, pad)
	end
	local function wireTopIcon(btn, iconLabel, isActiveFn)
		if not iconLabel then return end
		btn.MouseEnter:Connect(function()
			TweenService:Create(iconLabel, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
				Size = UDim2.fromOffset(TOP_ICON_ZOOM, TOP_ICON_ZOOM),
				Position = topIconPos(TOP_ICON_ZOOM),
			}):Play()
		end)
		btn.MouseLeave:Connect(function()
			local zoomed = isActiveFn and isActiveFn()
			local sz = zoomed and TOP_ICON_ZOOM or TOP_ICON_BASE
			TweenService:Create(iconLabel, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
				Size = UDim2.fromOffset(sz, sz),
				Position = topIconPos(sz),
			}):Play()
		end)
	end
	local function pulseTopIcon(iconLabel, stayZoomed)
		if not iconLabel then return end
		TweenService:Create(iconLabel, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(TOP_ICON_ZOOM + 4, TOP_ICON_ZOOM + 4),
			Position = topIconPos(TOP_ICON_ZOOM + 4),
		}):Play()
		task.delay(0.08, function()
			if not (iconLabel and iconLabel.Parent) then return end
			local sz = stayZoomed and TOP_ICON_ZOOM or TOP_ICON_BASE
			TweenService:Create(iconLabel, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
				Size = UDim2.fromOffset(sz, sz),
				Position = topIconPos(sz),
			}):Play()
		end)
	end

	local BellBtn = makeGlassBtn(TopBar, -88)
	BellBtn:SetAttribute("TooltipText", "Notification Viewer")
	local BellIcon = nil
	local bellImg = Lucide("bell")
	if bellImg ~= "" then
		BellIcon = Create("ImageLabel", {
			Size = UDim2.fromOffset(TOP_ICON_BASE, TOP_ICON_BASE), Position = topIconPos(TOP_ICON_BASE),
			BackgroundTransparency = 1, Image = bellImg, Parent = BellBtn,
		})
		TrackIcon(BellIcon)
	else
		local BellTxt = Create("TextLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			Text = "🔔", TextSize = 14, Parent = BellBtn,
		})
		TrackText(BellTxt)
	end
	wireTopIcon(BellBtn, BellIcon, function()
		return Library._IsLogViewerOpen and Library._IsLogViewerOpen()
	end)

	-- Minimize (spaced from bell; Accent icon)
	local CloseBtn = makeGlassBtn(TopBar, -42)
	CloseBtn:SetAttribute("TooltipText", "Minimize")
	local MinusIcon = nil
	local MinusTxt = nil
	local minusImg = Lucide("minus")
	local chevronImg = Lucide("chevron-down")
	if minusImg ~= "" then
		MinusIcon = Create("ImageLabel", {
			Size = UDim2.fromOffset(TOP_ICON_BASE, TOP_ICON_BASE), Position = topIconPos(TOP_ICON_BASE),
			BackgroundTransparency = 1, Image = minusImg, Parent = CloseBtn,
		})
		TrackIcon(MinusIcon)
	else
		MinusTxt = Create("TextLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			Text = "−", TextSize = 16, Parent = CloseBtn,
		})
		TrackText(MinusTxt)
	end
	wireTopIcon(CloseBtn, MinusIcon, function() return false end)

	local isMinimized = false
	local normalSize

	local function setMinimizeIcon(minimized)
		if MinusIcon then
			if minimized and chevronImg ~= "" then
				MinusIcon.Image = chevronImg
			else
				MinusIcon.Image = minusImg
			end
		elseif MinusTxt then
			MinusTxt.Text = minimized and "▼" or "−"
		end
	end

	CloseBtn.MouseButton1Click:Connect(function()
		pcall(function()
			if Library._PlayClickSound then Library._PlayClickSound() end
		end)
		pulseTopIcon(MinusIcon, false)
		isMinimized = not isMinimized
		local bf = MasterContainer:FindFirstChild("BodyFrame")
		local rh = MasterContainer:FindFirstChild("ResizeHandle")
		if isMinimized then
			normalSize = MasterContainer.Size
			if bf then bf.Visible = false end
			if rh then rh.Visible = false end
			MasterContainer.Size = UDim2.new(
				MasterContainer.Size.X.Scale, MasterContainer.Size.X.Offset, 0, 46
			)
		else
			if bf then bf.Visible = true end
			if rh then rh.Visible = true end
			if normalSize then MasterContainer.Size = normalSize end
		end
		setMinimizeIcon(isMinimized)
		if Library._UpdateCursorState then Library._UpdateCursorState() end
	end)

	-- Give tab strip a bit more room for the extra button
	TabButtonsHolder.Size = UDim2.new(1, -280, 0, 40)


	local BodyFrame = Create("Frame", {
		Name = "BodyFrame", Size = UDim2.new(1, 0, 1, -54), Position = UDim2.fromOffset(0, 54),
		BackgroundColor3 = Library.Theme.Main, BackgroundTransparency = 0.45,
		BorderSizePixel = 0, ClipsDescendants = true, Parent = MasterContainer,
	})
	local BodyFrameCorner = Corner(BodyFrame, 12)
	DualStroke(BodyFrame, 0.4, 0.65)
	Library.WindowCorners = Library.WindowCorners or {}
	table.insert(Library.WindowCorners, BodyFrameCorner)
	TrackGlassBg(BodyFrame)

	-- Default corner radius (matches Display slider default) — includes title overlay
	Library.CornerRadius = 15
	Library:ApplyCornerRadius(15)

	local BgImage = Create("ImageLabel", {
		Name = "BackgroundImage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		ImageTransparency = 0.82, ScaleType = Enum.ScaleType.Crop, ZIndex = 0, Parent = BodyFrame,
	})
	Library.SetBackgroundImage = function(url)
		Library.Theme.BackgroundImage = url or ""
		if url and url ~= "" then BgImage.Image = url BgImage.Visible = true
		else BgImage.Image = "" BgImage.Visible = false end
	end

	local Window = { Tabs = {} }

	local ContentHolder = Create("Frame", {
		Size = UDim2.new(1, -20, 1, -16), Position = UDim2.fromOffset(10, 8),
		BackgroundTransparency = 1, ZIndex = 2, Parent = BodyFrame,
	})

	-- ========== Notification Viewer (inside main body) ==========
	Library.NotificationLog = Library.NotificationLog or {}
	local LogViewerOpen = false

	local NotifyViewerFrame = Create("Frame", {
		Name = "NotifyViewerFrame",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 10,
		Parent = ContentHolder,
	})

	-- No separate groupbox background — uses main UI body background only
	local NotifyBox = Create("Frame", {
		Size = UDim2.new(1, 0, 1, -48),
		Position = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 11,
		Parent = NotifyViewerFrame,
	})

	local NotifyHeader = Create("Frame", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundTransparency = 1,
		ZIndex = 12,
		Parent = NotifyBox,
	})
	local NotifyTitleIcon = Create("ImageLabel", {
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.fromOffset(12, 6),
		BackgroundTransparency = 1,
		Image = Lucide("bell"),
		ZIndex = 13,
		Parent = NotifyHeader,
	})
	TrackIcon(NotifyTitleIcon)
	local NotifyTitle = Create("TextLabel", {
		Size = UDim2.new(1, -40, 1, 0),
		Position = UDim2.fromOffset(34, 0),
		BackgroundTransparency = 1,
		Text = "Notification Viewer",
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
		Parent = NotifyHeader,
	})
	TrackText(NotifyTitle)
	NotifyTitle.Font = Enum.Font.GothamBold

	local NotifyScroll = Create("ScrollingFrame", {
		Size = UDim2.new(1, -16, 1, -40),
		Position = UDim2.fromOffset(8, 32),
		BackgroundTransparency = 1,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Library.Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BorderSizePixel = 0,
		ZIndex = 12,
		Parent = NotifyBox,
	})
	Create("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = NotifyScroll,
	})
	Create("UIPadding", {
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 2),
		PaddingRight = UDim.new(0, 2),
		Parent = NotifyScroll,
	})

	local SearchRow = Create("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		Position = UDim2.new(0, 0, 1, -44),
		BackgroundTransparency = 1,
		ZIndex = 12,
		Parent = NotifyViewerFrame,
	})
	local SearchBox = Create("TextBox", {
		Size = UDim2.new(1, -100, 0, 34),
		Position = UDim2.fromOffset(0, 3),
		BackgroundColor3 = Library.Theme.Card,
		BackgroundTransparency = 0.35,
		Text = "",
		PlaceholderText = "Search...",
		TextSize = 13,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
		Parent = SearchRow,
	})
	Corner(SearchBox, 8)
	Stroke(SearchBox, 0.6)
	TrackText(SearchBox)
	TrackElementBg(SearchBox)
	Create("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		Parent = SearchBox,
	})

	local ClearAllBtn = Create("TextButton", {
		Size = UDim2.fromOffset(90, 34),
		Position = UDim2.new(1, -90, 0, 3),
		BackgroundColor3 = Library.Theme.Card,
		BackgroundTransparency = 0.35,
		Text = "Clear All",
		TextSize = 13,
		AutoButtonColor = false,
		ZIndex = 13,
		Parent = SearchRow,
	})
	Corner(ClearAllBtn, 8)
	Stroke(ClearAllBtn, 0.6)
	TrackText(ClearAllBtn)
	TrackElementBg(ClearAllBtn)

	local function rebuildNotificationLog(filter)
		for _, child in ipairs(NotifyScroll:GetChildren()) do
			if child:IsA("Frame") then child:Destroy() end
		end
		local list = Library.NotificationLog or {}
		local q = (filter or ""):lower():gsub("%s+", "")
		for i = #list, 1, -1 do
			local entry = list[i]
			local hay = ((entry.Text or "") .. " " .. (entry.Title or "") .. " " .. (entry.Time or "")):lower()
			if q ~= "" and not string.find(hay, q, 1, true) then
				-- skip
			else
				local row = Create("Frame", {
					Size = UDim2.new(1, -4, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundColor3 = Library.Theme.Element,
					BackgroundTransparency = 0.35,
					LayoutOrder = (#list - i + 1),
					ZIndex = 13,
					Parent = NotifyScroll,
				})
				Corner(row, 8)
				Stroke(row, 0.7)
				Create("UIPadding", {
					PaddingTop = UDim.new(0, 8),
					PaddingBottom = UDim.new(0, 8),
					PaddingLeft = UDim.new(0, 10),
					PaddingRight = UDim.new(0, 10),
					Parent = row,
				})
				local timeLbl = Create("TextLabel", {
					Size = UDim2.new(1, 0, 0, 14),
					BackgroundTransparency = 1,
					Text = entry.Time or "",
					TextSize = 11,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextColor3 = Library.Theme.SubText,
					ZIndex = 14,
					Parent = row,
				})
				TrackText(timeLbl)
				timeLbl.TextColor3 = Library.Theme.SubText
				local msgLbl = Create("TextLabel", {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					Position = UDim2.fromOffset(0, 16),
					BackgroundTransparency = 1,
					Text = entry.Text or "",
					TextSize = 13,
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					RichText = true,
					ZIndex = 14,
					Parent = row,
				})
				TrackText(msgLbl)
			end
		end
	end

	local function setLogViewerVisible(vis)
		LogViewerOpen = vis and true or false
		NotifyViewerFrame.Visible = LogViewerOpen
		if LogViewerOpen then
			rebuildNotificationLog(SearchBox.Text)
			for _, t in pairs(Window.Tabs or {}) do
				if t.Page then t.Page.Visible = false end
				if t.Btn then
					TweenService:Create(t.Btn, TweenInfo.new(0.18), { BackgroundTransparency = 0.50 }):Play()
				end
				if t._SetActive then t._SetActive(false) end
			end
			-- keep bell icon zoomed while viewer is open
			if BellIcon then
				TweenService:Create(BellIcon, TweenInfo.new(0.15), {
					Size = UDim2.fromOffset(TOP_ICON_ZOOM, TOP_ICON_ZOOM),
					Position = topIconPos(TOP_ICON_ZOOM),
				}):Play()
			end
		else
			-- restore the most recently selected tab
			local active = nil
			for _, t in pairs(Window.Tabs or {}) do
				if t.Btn and (not active or t.Btn.BackgroundTransparency < active.Btn.BackgroundTransparency) then
					active = t
				end
			end
			if active then
				if active.Page then active.Page.Visible = true end
				TweenService:Create(active.Btn, TweenInfo.new(0.18), { BackgroundTransparency = 0.35 }):Play()
				if active._SetActive then active._SetActive(true) end
			elseif Window.Tabs and #Window.Tabs > 0 then
				local t = Window.Tabs[1]
				t.Page.Visible = true
				TweenService:Create(t.Btn, TweenInfo.new(0.18), { BackgroundTransparency = 0.35 }):Play()
				if t._SetActive then t._SetActive(true) end
			end
			if BellIcon then
				TweenService:Create(BellIcon, TweenInfo.new(0.15), {
					Size = UDim2.fromOffset(TOP_ICON_BASE, TOP_ICON_BASE),
					Position = topIconPos(TOP_ICON_BASE),
				}):Play()
			end
		end
	end

	SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
		if LogViewerOpen then rebuildNotificationLog(SearchBox.Text) end
	end)
	ClearAllBtn.MouseButton1Click:Connect(function()
		-- Animate rows left → right out (reparent so UIListLayout does not pin Position)
		local rows = {}
		for _, child in ipairs(NotifyScroll:GetChildren()) do
			if child:IsA("Frame") then table.insert(rows, child) end
		end
		table.sort(rows, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
		for i, row in ipairs(rows) do
			task.delay((i - 1) * 0.045, function()
				if not (row and row.Parent) then return end
				local abs = row.AbsolutePosition
				local absSize = row.AbsoluteSize
				local parentAbs = NotifyViewerFrame.AbsolutePosition
				row.Parent = NotifyViewerFrame
				row.Size = UDim2.fromOffset(absSize.X, absSize.Y)
				row.Position = UDim2.fromOffset(abs.X - parentAbs.X, abs.Y - parentAbs.Y)
				row.ZIndex = 50
				TweenService:Create(row, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = UDim2.fromOffset((abs.X - parentAbs.X) + absSize.X + 40, abs.Y - parentAbs.Y),
					BackgroundTransparency = 1,
				}):Play()
				for _, d in ipairs(row:GetDescendants()) do
					if d:IsA("TextLabel") then
						TweenService:Create(d, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
					elseif d:IsA("UIStroke") then
						TweenService:Create(d, TweenInfo.new(0.3), { Transparency = 1 }):Play()
					end
				end
				task.delay(0.32, function()
					if row then row:Destroy() end
				end)
			end)
		end
		task.delay(math.max(0.35, #rows * 0.045 + 0.35), function()
			table.clear(Library.NotificationLog)
			rebuildNotificationLog(SearchBox.Text)
		end)
	end)
	BellBtn.MouseButton1Click:Connect(function()
		pcall(function() if Library._PlayClickSound then Library._PlayClickSound() end end)
		local willOpen = not LogViewerOpen
		pulseTopIcon(BellIcon, willOpen)
		setLogViewerVisible(willOpen)
	end)

	Library._PushNotificationLog = function(title, contentText)
		local t = os.date("%H:%M:%S")
		local text = tostring(contentText or "")
		if title and tostring(title) ~= "" and tostring(title) ~= "Elysian" then
			text = tostring(title) .. " · " .. text
		end
		table.insert(Library.NotificationLog, { Time = t, Text = text, Title = tostring(title or "") })
		while #Library.NotificationLog > 100 do
			table.remove(Library.NotificationLog, 1)
		end
		if LogViewerOpen then rebuildNotificationLog(SearchBox.Text) end
	end
	Library._SetLogViewerVisible = setLogViewerVisible
	Library._IsLogViewerOpen = function() return LogViewerOpen end
	-- ========== end Notification Viewer ==========


	-- Reverie / Obsidian notification area (top-right)
	local NotifHolder = Create("Frame", {
		Name = "NotificationArea",
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.new(0, 300, 1, -6),
		ZIndex = 200,
		Parent = ScreenGui,
	})
	Create("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = NotifHolder,
	})

	function Library:Notify(TextOrConfig, Duration)
		local config
		if type(TextOrConfig) == "table" then
			config = TextOrConfig
		else
			config = { Content = tostring(TextOrConfig), Duration = Duration }
		end

		local title = config.Title or "Elysian"
		local content = config.Content or config.Description or config.Message or ""
		local icon = config.Icon
		if (not icon or icon == "") and Lucide then
			icon = Lucide("snowflake")
		end
		local dur = tonumber(config.Duration or config.Time or 3) or 3

		-- Store in Notification Logs panel
		if Library._PushNotificationLog then
			pcall(Library._PushNotificationLog, title, content)
		end

		local cardHeight = 62

		local Card = Create("Frame", {
			Size = UDim2.new(1, 0, 0, cardHeight),
			Position = UDim2.fromOffset(310, 0),
			BackgroundColor3 = Library.Theme.TopBar,
			BackgroundTransparency = 0.18,
			Parent = NotifHolder,
		})
		Corner(Card, 8) Stroke(Card, 0.55)

		local NotifyTweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(Card, NotifyTweenInfo, {
			Position = UDim2.fromOffset(0, 0),
		}):Play()

		local contentX = 10
		if icon and icon ~= "" then
			local IconLbl = Create("ImageLabel", {
				Size = UDim2.fromOffset(20, 20),
				Position = UDim2.new(0, 8, 0, 10),
				BackgroundTransparency = 1,
				Image = icon,
				Parent = Card,
			})
			TrackIcon(IconLbl)
			contentX = 34
		end

		local T = Create("TextLabel", {
			Size = UDim2.new(1, -contentX - 48, 0, 18),
			Position = UDim2.fromOffset(contentX, 6),
			BackgroundTransparency = 1,
			Text = tostring(title),
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = Card,
		})
		TrackText(T)
		T.Font = Enum.Font.GothamBold

		-- Timer (seconds remaining) top-right, Obsidian-style
		local TimerLbl = Create("TextLabel", {
			Size = UDim2.fromOffset(40, 18),
			Position = UDim2.new(1, -44, 0, 6),
			BackgroundTransparency = 1,
			Text = string.format("%.0fs", dur),
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = Card,
		})
		TrackText(TimerLbl)
		TimerLbl.TextColor3 = Library.Theme.SubText

		local L = Create("TextLabel", {
			Size = UDim2.new(1, -contentX - 8, 0, 28),
			Position = UDim2.fromOffset(contentX, 24),
			BackgroundTransparency = 1,
			Text = tostring(content),
			TextSize = 13,
			RichText = true,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = Card,
		})
		TrackText(L)

		-- Progress bar at bottom: shrinks from both sides toward the middle
		local BarBg = Create("Frame", {
			Size = UDim2.new(1, -12, 0, 3),
			Position = UDim2.new(0, 6, 1, -7),
			BackgroundColor3 = Library.Theme.Element,
			BackgroundTransparency = 0.4,
			BorderSizePixel = 0,
			Parent = Card,
		})
		Corner(BarBg, 2)
		local BarFill = Create("Frame", {
			Size = UDim2.new(1, 0, 1, 0),
			Position = UDim2.new(0, 0, 0, 0),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = Library.Theme.Accent,
			BorderSizePixel = 0,
			Parent = BarBg,
		})
		BarFill.Position = UDim2.new(0.5, 0, 0, 0)
		Corner(BarFill, 2)

		-- Notification sound disabled

		local startT = tick()
		local remaining = dur
		local timerConn
		timerConn = RunService.Heartbeat:Connect(function()
			if Library.Unloaded or not Card or not Card.Parent then
				if timerConn then timerConn:Disconnect() end
				return
			end
			local elapsed = tick() - startT
			remaining = math.max(0, dur - elapsed)
			TimerLbl.Text = string.format("%.0fs", remaining)
			local pct = math.clamp(1 - (elapsed / dur), 0, 1)
			-- Shrink from both sides toward center
			BarFill.Size = UDim2.new(pct, 0, 1, 0)
			BarFill.Position = UDim2.new(0.5, 0, 0, 0)
			if remaining <= 0 then
				if timerConn then timerConn:Disconnect() end
			end
		end)
		table.insert(Library.Connections, timerConn)

		task.delay(dur, function()
			if Library.Unloaded then return end
			if timerConn then pcall(function() timerConn:Disconnect() end) end
			if Card and Card.Parent then
				TweenService:Create(Card, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.fromOffset(310, 0),
					BackgroundTransparency = 1,
				}):Play()
				task.wait(0.25)
				if Card then Card:Destroy() end
			end
		end)
	end

	function Library:Log(message)
		if not getgenv().EnableLogs or self.Unloaded then return end
		local text = "[Elysian Logs]: " .. tostring(message)
		local sent = false

		-- Modern Roblox chat (TextChatService).
		pcall(function()
			local textChatService = game:GetService("TextChatService")
			local channels = textChatService:FindFirstChild("TextChannels")
			local channel = channels and (channels:FindFirstChild("RBXGeneral") or channels:FindFirstChildWhichIsA("TextChannel"))
			if channel and channel.DisplaySystemMessage then
				channel:DisplaySystemMessage(text)
				sent = true
			end
		end)

		-- Legacy chat fallback for places that do not expose TextChatService channels.
		if not sent then
			task.spawn(function()
				for _ = 1, 8 do
					if self.Unloaded then return end
					local ok = pcall(function()
						game:GetService("StarterGui"):SetCore("ChatMakeSystemMessage", {
							Text = text,
							Color = Color3.fromRGB(255, 215, 0),
							Font = Enum.Font.GothamBold,
							TextSize = 16,
						})
					end)
					if ok then return end
					task.wait(0.25)
				end
			end)
		end
	end

	function Library:Unload()

		if self.Unloaded then return end
		self.Unloaded = true

		for _, c in ipairs(self.Connections) do
			pcall(function() c:Disconnect() end)
		end
		table.clear(self.Connections)

		for _, t in ipairs(self.Threads) do
			pcall(function() task.cancel(t) end)
		end
		table.clear(self.Threads)

		pcall(function()
			for _, s in ipairs(self.SoundService:GetChildren()) do
				if s:IsA("Sound") and s.Name == "ElysianNotifySound" then
					s:Stop()
					s:Destroy()
				end
			end
		end)

		if ScreenGui then pcall(function() ScreenGui:Destroy() end) end
		if Library._BlurEffect then pcall(function() Library._BlurEffect:Destroy() end) end

		print(string.format("Elysian Hub Unloaded in %.2f seconds", tick() - LOAD_START_TIME))
	end

	local dragging, dragStart, startPos
	track(TopBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true dragStart = input.Position startPos = MasterContainer.Position
		end
	end))
	track(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			local target = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			if Library.DragSmoothness <= 0.01 then
				MasterContainer.Position = target
			else
				TweenService:Create(MasterContainer, TweenInfo.new(math.clamp(Library.DragSmoothness, 0, 0.5), Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = target }):Play()
			end
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end))
	function Library:SetUIVisible(visible)
		if MasterContainer and MasterContainer.Parent then
			MasterContainer.Visible = visible and true or false
		end
		if Library._BlurEffect then
			TweenService:Create(Library._BlurEffect, TweenInfo.new(0.2), {
				Size = (visible and 12) or 0
			}):Play()
		end
		if Library._UpdateCursorState then Library._UpdateCursorState() end
	end
	function Library:ToggleUI()
		if MasterContainer and MasterContainer.Parent then
			local newVis = not MasterContainer.Visible
			MasterContainer.Visible = newVis
			if Library._BlurEffect then
				TweenService:Create(Library._BlurEffect, TweenInfo.new(0.2), {
					Size = (newVis and 12) or 0
				}):Play()
			end
			if Library._UpdateCursorState then Library._UpdateCursorState() end
		end
	end

	track(UserInputService.InputBegan:Connect(function(input, gpe)
		if gpe or Library.BindingKey then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if input.KeyCode == Library.ToggleKey then
			Library:ToggleUI()
		end
	end))

	-- Window table declared earlier

	local function AttachElements(Container, NextOrder)
		Library._AttachElements = AttachElements
		local Group = { _Container = Container }

		function Group:AddLabel(Text)
			local Lbl = Create("TextLabel", {
				Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = Text,
				TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = NextOrder(), Parent = Container,
			})
			TrackText(Lbl)
			return { SetText = function(_, t) Lbl.Text = t end, Label = Lbl }
		end

		function Group:AddRichLabel(rich)
			local Lbl = Create("TextLabel", {
				Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, RichText = true, Text = rich,
				TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = NextOrder(), Parent = Container,
			})
			TrackText(Lbl)
			return { SetText = function(_, t) Lbl.Text = t end, Label = Lbl }
		end

		function Group:AddDivider()
			local div = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Library.Theme.Accent,
				BackgroundTransparency = 0.45, BorderSizePixel = 0, LayoutOrder = NextOrder(), Parent = Container,
			})
			table.insert(Library.DividerFrames, div)
			return div
		end

		function Group:AddButton(Opts)
			local Btn = Create("TextButton", {
				Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Library.Theme.Card,
				BackgroundTransparency = 0.45, Text = Opts.Text or "Button", TextSize = 13,
				LayoutOrder = NextOrder(), Parent = Container,
			})
			Corner(Btn, 6, "element") DualStroke(Btn, 0.55, 0.75) TrackText(Btn)
			TrackElementBg(Btn)
			Btn.MouseButton1Click:Connect(function() if Opts.Func then Opts.Func() end end)
			return Btn
		end

		function Group:AddToggle(Flag, Opts)
			Opts = Opts or {}
			local ToggleObj: any = { Value = Opts.Default or false }

			local hasKeybind = Opts.ShowKeybind == true or (Opts.Keybind ~= nil and Opts.Keybind ~= false)
			local defaultKey = Enum.KeyCode.Unknown
			if typeof(Opts.Keybind) == "EnumItem" then
				defaultKey = Opts.Keybind
			end
			local KeyObj: any = nil
			local binding = false
			if hasKeybind then
				KeyObj = { Value = defaultKey }
				getgenv().Options[Flag .. "Keybind"] = KeyObj
			end

			local Row = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1,
				LayoutOrder = NextOrder(), Parent = Container,
			})

			local rightPad = hasKeybind and 90 or 28
			local TL = Create("TextLabel", {
				Size = UDim2.new(1, -rightPad, 1, 0), BackgroundTransparency = 1,
				Text = Opts.Text or Flag, TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left, Parent = Row,
			})
			TrackText(TL)

			-- Inline keybind button placed immediately before the checkbox
			if hasKeybind and KeyObj then
				local BindBtn = Create("TextButton", {
					Size = UDim2.fromOffset(44, 20),
					Position = UDim2.new(1, -70, 0.5, -10),
					BackgroundColor3 = Library.Theme.Card,
					BackgroundTransparency = 0.35,
					Text = KeyObj.Value ~= Enum.KeyCode.Unknown and KeyObj.Value.Name or "None",
					TextSize = 11,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = Row,
				})
				Corner(BindBtn, 4, "element") Stroke(BindBtn, 0.7) TrackText(BindBtn)
				TrackElementBg(BindBtn)

				function KeyObj:SetValue(key)
					self.Value = key
					BindBtn.Text = (key and key ~= Enum.KeyCode.Unknown) and key.Name or "None"
				end

				BindBtn.MouseButton1Click:Connect(function()
					binding = true
					Library.BindingKey = true
					BindBtn.Text = "..."
				end)

			end

			-- Obsidian-style checkbox (square + checkmark)
			local Btn = Create("TextButton", {
				Size = UDim2.fromOffset(20, 20),
				Position = UDim2.new(1, -22, 0.5, -10),
				BackgroundColor3 = Library.Theme.Card,
				BackgroundTransparency = 0.25,
				Text = "",
				AutoButtonColor = false,
				Parent = Row,
			})
			Corner(Btn, 4, "element") Stroke(Btn, 0.55)

			local Check = Create("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = "",
				TextSize = 14,
				Font = Enum.Font.GothamBold,
				TextColor3 = Library.Theme.Text,
				Parent = Btn,
			})
			TrackText(Check)

			local function updateVisual()
				if ToggleObj.Value then
					Btn.BackgroundColor3 = Library.Theme.Accent
					Btn.BackgroundTransparency = 0.05
					Check.Text = "✓"
					Check.TextColor3 = Library.Theme.Text
				else
					Btn.BackgroundColor3 = Library.Theme.Card
					Btn.BackgroundTransparency = 0.25
					Check.Text = ""
				end
			end

			function ToggleObj:SetValue(v)
				self.Value = v and true or false
				updateVisual()
				if Opts.Callback then Opts.Callback(self.Value) end
			end

			-- One tracked input listener per keyed toggle. Key presses and mouse clicks
			-- both call the same SetValue path, so callbacks and visuals stay in sync.
			if hasKeybind and KeyObj then
				track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
					if binding then
						if input.UserInputType == Enum.UserInputType.Keyboard then
							if input.KeyCode == Enum.KeyCode.Escape then
								KeyObj:SetValue(Enum.KeyCode.Unknown)
							else
								KeyObj:SetValue(input.KeyCode)
							end
							binding = false
							Library.BindingKey = false
						end
						return
					end
					if Library.BindingKey or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
					if UserInputService:GetFocusedTextBox() then return end
					if gameProcessed then return end
					if KeyObj.Value ~= Enum.KeyCode.Unknown and input.KeyCode == KeyObj.Value then
						ToggleObj:SetValue(not ToggleObj.Value)
					end
				end))
			end

			Btn.MouseButton1Click:Connect(function()
				ToggleObj:SetValue(not ToggleObj.Value)
			end)

			updateVisual()
			getgenv().Toggles[Flag] = ToggleObj
			return ToggleObj
		end

		function Group:AddInput(Flag, Opts)
			local InputObj: any = { Value = Opts.Default or "" }
			if Opts.Text then
				local L = Create("TextLabel", {
					Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = Opts.Text,
					TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = NextOrder(), Parent = Container,
				})
				TrackText(L)
			end
			local Box = Create("TextBox", {
				Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Library.Theme.Card,
				BackgroundTransparency = 0.35, PlaceholderText = Opts.Placeholder or "",
				PlaceholderColor3 = Library.Theme.SubText, Text = InputObj.Value, TextSize = 13,
				ClearTextOnFocus = false, LayoutOrder = NextOrder(), Parent = Container,
			})
			Corner(Box, 6) Stroke(Box, 0.7) TrackText(Box)
			TrackElementBg(Box)
			function InputObj:SetValue(val)
				self.Value = tostring(val) Box.Text = self.Value
				if Opts.Callback then Opts.Callback(self.Value) end
			end
			Box.FocusLost:Connect(function() InputObj:SetValue(Box.Text) end)
			getgenv().Options[Flag] = InputObj
			return InputObj
		end

		function Group:AddSlider(Flag, Opts)
			local Min, Max = Opts.Min or 0, Opts.Max or 100
			local Rounding = Opts.Rounding or 0
			local SliderObj: any = { Value = Opts.Default or Min }
			local Holder = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, LayoutOrder = NextOrder(), Parent = Container,
			})
			local Top = Create("TextLabel", {
				Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
				Text = (Opts.Text or Flag) .. ": " .. tostring(SliderObj.Value),
				TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = Holder,
			})
			TrackText(Top)
			local Bar = Create("TextButton", {
				Size = UDim2.new(1, 0, 0, 8), Position = UDim2.fromOffset(0, 22),
				BackgroundColor3 = Library.Theme.Card, Text = "", AutoButtonColor = false, Parent = Holder,
			})
			Corner(Bar, 4)
			TrackElementBg(Bar)
			local Fill = Create("Frame", {
				Size = UDim2.new((SliderObj.Value - Min) / math.max(Max - Min, 1e-6), 0, 1, 0),
				BackgroundColor3 = Library.Theme.Accent, Parent = Bar,
			})
			Corner(Fill, 4)
			function SliderObj:SetValue(val)
				val = math.clamp(val, Min, Max)
				if Rounding == 0 then val = math.floor(val + 0.5)
				else val = tonumber(string.format("%." .. Rounding .. "f", val)) end
				self.Value = val
				Fill.Size = UDim2.new((val - Min) / math.max(Max - Min, 1e-6), 0, 1, 0)
				Top.Text = (Opts.Text or Flag) .. ": " .. tostring(val)
				if Opts.Callback then Opts.Callback(val) end
			end
			local sliding = false
			local function Update(input)
				local pct = math.clamp((input.Position.X - Bar.AbsolutePosition.X) / math.max(Bar.AbsoluteSize.X, 1), 0, 1)
				SliderObj:SetValue(Min + (Max - Min) * pct)
			end
			Bar.InputBegan:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseButton1 then sliding = true Update(i) end
			end)
			track(UserInputService.InputChanged:Connect(function(i)
				if sliding and i.UserInputType == Enum.UserInputType.MouseMovement then Update(i) end
			end))
			track(UserInputService.InputEnded:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseButton1 then sliding = false end
			end))
			getgenv().Options[Flag] = SliderObj
			return SliderObj
		end

		function Group:AddDropdown(Flag, Opts)
			local Values = Opts.Values or {}
			-- Default is nil unless explicitly provided (no auto-select first value)
			local DropObj: any = { Value = Opts.Default }
			local open = false
			local rebuild
			if Opts.Text then
				local L = Create("TextLabel", {
					Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = Opts.Text,
					TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = NextOrder(), Parent = Container,
				})
				TrackText(L)
			end
			local Btn = Create("TextButton", {
				Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Library.Theme.Card,
				BackgroundTransparency = 0.35, Text = "",
				LayoutOrder = NextOrder(), Parent = Container,
			})
			Corner(Btn, 6, "element") Stroke(Btn, 0.7)
			TrackElementBg(Btn)

			-- Value text (no "▼" text anymore; chevron is a proper lucide icon at extreme right)
			local IconsMap = Opts.Icons or {}
			local SelectedIcon = Create("ImageLabel", {
				Size = UDim2.fromOffset(16, 16),
				Position = UDim2.fromOffset(8, 7),
				BackgroundTransparency = 1,
				Image = "",
				Visible = false,
				Parent = Btn,
			})
			TrackIcon(SelectedIcon)

			local TextLbl = Create("TextLabel", {
				Size = UDim2.new(1, -46, 1, 0), Position = UDim2.fromOffset(28, 0),
				BackgroundTransparency = 1, Text = "",
				TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = Btn,
			})
			TrackText(TextLbl)
			local function resolveIcon(val)
				local key = tostring(val)
				local ic = IconsMap[key]
				if not ic or ic == "" then return "" end
				if type(ic) == "string" and not string.find(ic, "rbxasset", 1, true) then
					return Lucide(ic) or ""
				end
				return tostring(ic)
			end
			local function setDisplay(val)
				local t = (val == nil) and "" or tostring(val)
				if t == "---" or t == "nil" then t = "" end
				TextLbl.Text = t
				local img = resolveIcon(val)
				if img ~= "" then
					SelectedIcon.Image = img
					SelectedIcon.Visible = true
					TextLbl.Position = UDim2.fromOffset(28, 0)
					TextLbl.Size = UDim2.new(1, -46, 1, 0)
				else
					SelectedIcon.Visible = false
					TextLbl.Position = UDim2.fromOffset(8, 0)
					TextLbl.Size = UDim2.new(1, -30, 1, 0)
				end
			end
			setDisplay(DropObj.Value)

			-- Chevron-down lucide icon (falls back to text arrow if the asset is missing)
			local chevronImg = Lucide("chevron-down")
			if chevronImg ~= "" then
				local Chevron = Create("ImageLabel", {
					Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -20, 0.5, -8),
					BackgroundTransparency = 1, Image = chevronImg, Parent = Btn,
				})
				TrackIcon(Chevron)
			else
				local Chevron = Create("TextLabel", {
					Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -20, 0.5, -8),
					BackgroundTransparency = 1, Text = "▼", TextSize = 12, Parent = Btn,
				})
				TrackText(Chevron)
			end

			local ListFrame = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Library.Theme.Card, Visible = false, LayoutOrder = NextOrder(), Parent = Container,
			})
			Corner(ListFrame, 6) Stroke(ListFrame, 0.7)
			TrackElementBg(ListFrame)
			Create("UIListLayout", { Padding = UDim.new(0, 2), Parent = ListFrame })
			local itemButtons = {}

			function DropObj:SetValue(val)
				self.Value = val
				setDisplay(val)
				if Opts.Callback then Opts.Callback(val) end
			end
			function DropObj:SetValues(vals)
				Values = vals
				rebuild(vals)
			end

			rebuild = function(vals)
				for _, b in ipairs(itemButtons) do b:Destroy() end
				table.clear(itemButtons)
				for _, v in ipairs(vals) do
					local Item = Create("TextButton", {
						Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1,
						Text = "", TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, Parent = ListFrame,
					})
					-- Checkbox indicator (Vector3-new style)
					local CheckBox = Create("Frame", {
						Size = UDim2.fromOffset(16, 16),
						Position = UDim2.fromOffset(8, 6),
						BackgroundColor3 = Library.Theme.Card,
						BackgroundTransparency = 0.2,
						BorderSizePixel = 0,
						Parent = Item,
					})
					Corner(CheckBox, 4)
					Stroke(CheckBox, 0.55)
					local CheckMark = Create("TextLabel", {
						Size = UDim2.fromScale(1, 1),
						BackgroundTransparency = 1,
						Text = "",
						TextSize = 12,
						Font = Enum.Font.GothamBold,
						TextColor3 = Library.Theme.Text,
						Parent = CheckBox,
					})
					TrackText(CheckMark)

					local function updateCheck()
						local selected = (DropObj.Value == v)
						if selected then
							CheckBox.BackgroundColor3 = Library.Theme.Accent
							CheckBox.BackgroundTransparency = 0.05
							CheckMark.Text = "✓"
						else
							CheckBox.BackgroundColor3 = Library.Theme.Card
							CheckBox.BackgroundTransparency = 0.2
							CheckMark.Text = ""
						end
					end
					updateCheck()

					local rowIcon = resolveIcon(v)
					local labelX = 30
					if rowIcon ~= "" then
						local ic = Create("ImageLabel", {
							Size = UDim2.fromOffset(16, 16),
							Position = UDim2.fromOffset(30, 6),
							BackgroundTransparency = 1,
							Image = rowIcon,
							Parent = Item,
						})
						TrackIcon(ic)
						labelX = 52
					end
					local itemLbl = Create("TextLabel", {
						Size = UDim2.new(1, -labelX - 6, 1, 0),
						Position = UDim2.fromOffset(labelX, 0),
						BackgroundTransparency = 1,
						Text = tostring(v),
						TextSize = 12,
						TextXAlignment = Enum.TextXAlignment.Left,
						Parent = Item,
					})
					TrackText(itemLbl)
					Item.MouseButton1Click:Connect(function()
						DropObj:SetValue(v)
						open = false
						ListFrame.Visible = false
						-- refresh all checks
						rebuild(Values)
					end)
					table.insert(itemButtons, Item)
				end
			end
			rebuild(Values)

			Btn.MouseButton1Click:Connect(function() open = not open ListFrame.Visible = open end)
			getgenv().Options[Flag] = DropObj
			return DropObj
		end

		function Group:AddKeyPicker(Flag, Opts)
			local KeyObj: any = { Value = Opts.Default or Enum.KeyCode.RightControl }
			local binding = false
			local Row = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = NextOrder(), Parent = Container,
			})
			local TL = Create("TextLabel", {
				Size = UDim2.new(1, -80, 1, 0), BackgroundTransparency = 1, Text = Opts.Text or Flag,
				TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = Row,
			})
			TrackText(TL)
			local BindBtn = Create("TextButton", {
				Size = UDim2.fromOffset(72, 24), Position = UDim2.new(1, -72, 0.5, -12),
				BackgroundColor3 = Library.Theme.Card, Text = KeyObj.Value.Name, TextSize = 12, Parent = Row,
			})
			Corner(BindBtn, 6, "element") Stroke(BindBtn, 0.7) TrackText(BindBtn)
			TrackElementBg(BindBtn)
			function KeyObj:SetValue(key)
				self.Value = key BindBtn.Text = key.Name
				if Opts.ChangedCallback then Opts.ChangedCallback(key) end
			end
			BindBtn.MouseButton1Click:Connect(function()
				binding = true
				Library.BindingKey = true
				BindBtn.Text = "..."
			end)
			track(UserInputService.InputBegan:Connect(function(input, gpe)
				if binding and input.UserInputType == Enum.UserInputType.Keyboard then
					binding = false
					Library.BindingKey = false
					KeyObj:SetValue(input.KeyCode)
					if Flag == "MenuBind" then
						Library.ToggleKey = input.KeyCode
					end
					return
				end

				if Flag == "MenuBind" then
					return
				end
				if not gpe and not binding and not Library.BindingKey and input.KeyCode == KeyObj.Value then
					if Opts.Callback then
						Opts.Callback()
					end
				end
			end))
			getgenv().Options[Flag] = KeyObj
			return KeyObj
		end


		function Group:AddColorPicker(Flag, Opts)
			local ColorObj: any = { Value = Opts.Default or Color3.new(1, 1, 1) }
			local open = false
			local Row = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = NextOrder(), Parent = Container,
			})
			local TL = Create("TextLabel", {
				Size = UDim2.new(1, -40, 1, 0), BackgroundTransparency = 1,
				Text = Opts.Title or Opts.Text or Flag, TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left, Parent = Row,
			})
			TrackText(TL)
			local Swatch = Create("TextButton", {
				Size = UDim2.fromOffset(28, 20), Position = UDim2.new(1, -30, 0.5, -10),
				BackgroundColor3 = ColorObj.Value, Text = "", Parent = Row,
			})
			Corner(Swatch, 5) Stroke(Swatch, 0.4)

			local Panel = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 210), BackgroundColor3 = Library.Theme.TopBar,
				Visible = false, LayoutOrder = NextOrder(), Parent = Container,
			})
			Corner(Panel, 8) Stroke(Panel, 0.55)

			local SV = Create("ImageButton", {
				Size = UDim2.fromOffset(160, 140), Position = UDim2.fromOffset(10, 10),
				BackgroundColor3 = Color3.fromRGB(255, 0, 0), Image = "rbxassetid://4155801252",
				AutoButtonColor = false, Parent = Panel,
			})
			Corner(SV, 4)

			local HueBar = Create("ImageButton", {
				Size = UDim2.fromOffset(18, 140), Position = UDim2.fromOffset(178, 10),
				BackgroundColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, Parent = Panel,
			})
			Corner(HueBar, 4)
			local hueGrad = Instance.new("UIGradient")
			hueGrad.Rotation = 90
			hueGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
				ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
				ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 255)),
				ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
				ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
			})
			hueGrad.Parent = HueBar

			local HexBox = Create("TextBox", {
				Size = UDim2.fromOffset(90, 24), Position = UDim2.fromOffset(10, 158),
				BackgroundColor3 = Library.Theme.Element, Text = "#ffffff", TextSize = 12,
				ClearTextOnFocus = false, Parent = Panel,
			})
			Corner(HexBox, 4) Stroke(HexBox, 0.7) TrackText(HexBox)

			local RgbBox = Create("TextBox", {
				Size = UDim2.fromOffset(100, 24), Position = UDim2.fromOffset(108, 158),
				BackgroundColor3 = Library.Theme.Element, Text = "255, 255, 255", TextSize = 12,
				ClearTextOnFocus = false, Parent = Panel,
			})
			Corner(RgbBox, 4) Stroke(RgbBox, 0.7) TrackText(RgbBox)

			local CopyBtn = Create("TextButton", {
				Size = UDim2.fromOffset(90, 22), Position = UDim2.fromOffset(10, 186),
				BackgroundColor3 = Library.Theme.Element, Text = "Copy color", TextSize = 11, Parent = Panel,
			})
			Corner(CopyBtn, 4) TrackText(CopyBtn)

			local PasteBtn = Create("TextButton", {
				Size = UDim2.fromOffset(100, 22), Position = UDim2.fromOffset(108, 186),
				BackgroundColor3 = Library.Theme.Element, Text = "Paste color", TextSize = 11, Parent = Panel,
			})
			Corner(PasteBtn, 4) TrackText(PasteBtn)

			local h, s, v = ColorObj.Value:ToHSV()
			local function toHex(c)
				return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
			end
			local function toRgb(c)
				return string.format("%d, %d, %d", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
			end
			local function refreshUI()
				local c = Color3.fromHSV(h, s, v)
				ColorObj.Value = c
				Swatch.BackgroundColor3 = c
				SV.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
				HexBox.Text = toHex(c)
				RgbBox.Text = toRgb(c)
				if Opts.Callback then Opts.Callback(c) end
			end
			function ColorObj:SetValue(col) h, s, v = col:ToHSV() refreshUI() end

			local function pickSV(input)
				local x = math.clamp((input.Position.X - SV.AbsolutePosition.X) / math.max(SV.AbsoluteSize.X, 1), 0, 1)
				local y = math.clamp((input.Position.Y - SV.AbsolutePosition.Y) / math.max(SV.AbsoluteSize.Y, 1), 0, 1)
				s, v = x, 1 - y refreshUI()
			end
			local function pickHue(input)
				local y = math.clamp((input.Position.Y - HueBar.AbsolutePosition.Y) / math.max(HueBar.AbsoluteSize.Y, 1), 0, 1)
				h = y refreshUI()
			end
			local dragSV, dragHue = false, false
			SV.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then dragSV = true pickSV(i) end end)
			HueBar.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then dragHue = true pickHue(i) end end)
			track(UserInputService.InputChanged:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseMovement then
					if dragSV then pickSV(i) elseif dragHue then pickHue(i) end
				end
			end))
			track(UserInputService.InputEnded:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseButton1 then dragSV, dragHue = false, false end
			end))
			HexBox.FocusLost:Connect(function()
				local hex = HexBox.Text:gsub("#", "")
				if #hex == 6 then
					local r, g, b = tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
					if r and g and b then ColorObj:SetValue(Color3.fromRGB(r, g, b)) end
				end
			end)
			RgbBox.FocusLost:Connect(function()
				local r, g, b = RgbBox.Text:match("(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
				if r then ColorObj:SetValue(Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b))) end
			end)
			CopyBtn.MouseButton1Click:Connect(function()
				if setclipboard then setclipboard(toHex(ColorObj.Value)) Library:Notify("Copied " .. toHex(ColorObj.Value), 1.5) end
			end)
			PasteBtn.MouseButton1Click:Connect(function()
				if getclipboard then
					local ok, clip = pcall(getclipboard)
					if ok and type(clip) == "string" then
						HexBox.Text = clip
						local hex = clip:gsub("#", "")
						if #hex == 6 then
							local r = tonumber(hex:sub(1, 2), 16)
							local g = tonumber(hex:sub(3, 4), 16)
							local b = tonumber(hex:sub(5, 6), 16)
							if r and g and b then ColorObj:SetValue(Color3.fromRGB(r, g, b)) end
						end
					end
				end
			end)
			Swatch.MouseButton1Click:Connect(function() open = not open Panel.Visible = open end)
			refreshUI()
			getgenv().Options[Flag] = ColorObj
			return ColorObj
		end


		function Group:AddProfileViewer()
			-- Static Roblox account avatar (UserId thumbnail + 3D fallback)
			-- No extra background — fully adapts to groupbox / theme background colour
			local Holder = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 176),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				LayoutOrder = NextOrder(),
				Parent = Container,
			})

			local Stage = Create("Frame", {
				Size = UDim2.new(1, -14, 1, -14),
				Position = UDim2.fromOffset(7, 7),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				Parent = Holder,
			})
			Corner(Stage, 10)

			-- Primary: official headshot thumbnail (static, reliable)
			local AvatarImage = Create("ImageLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Image = "",
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 2,
				Parent = Stage,
			})

			-- Fallback 3D bust if thumbnail fails
			local Viewport = Create("ViewportFrame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Ambient = Color3.fromRGB(210, 210, 220),
				LightColor = Color3.fromRGB(255, 255, 255),
				LightDirection = Vector3.new(-0.3, -0.8, -0.5),
				Visible = false,
				ZIndex = 1,
				Parent = Stage,
			})
			Corner(Viewport, 10)

			local World = Instance.new("WorldModel")
			World.Parent = Viewport
			local Cam = Instance.new("Camera")
			Cam.FieldOfView = 28
			Cam.Parent = Viewport
			Viewport.CurrentCamera = Cam

			local function freezeModel(model)
				if not model then return end
				for _, p in ipairs(model:GetDescendants()) do
					if p:IsA("BasePart") then
						p.Anchored = true
						p.CanCollide = false
						p.Massless = true
					elseif p:IsA("Script") or p:IsA("LocalScript") or p:IsA("ForceField") then
						p:Destroy()
					end
				end
				local hum = model:FindFirstChildOfClass("Humanoid")
				if hum then
					hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
					pcall(function()
						hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
					end)
				end
				for _, d in ipairs(model:GetDescendants()) do
					if d:IsA("BillboardGui") or d:IsA("Highlight") then
						d:Destroy()
					end
				end
			end

			local function framePortrait(model)
				local head = model:FindFirstChild("Head")
				local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or head
				if not root then return end
				model.PrimaryPart = root
				model:PivotTo(CFrame.new(0, 0, 0))
				head = model:FindFirstChild("Head")
				root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or head
				local focus = head and head.Position or root.Position
				Cam.CFrame = CFrame.new(focus + Vector3.new(0, 0.2, -5.2), focus + Vector3.new(0, -0.05, 0))
			end

			local function load3DFallback()
				for _, c in ipairs(World:GetChildren()) do
					if c:IsA("Model") then c:Destroy() end
				end
				local model = nil
				local okUid, m = pcall(function()
					return Players:CreateHumanoidModelFromUserIdAsync(LocalPlayer.UserId)
				end)
				if not okUid or not m then
					okUid, m = pcall(function()
						return Players:CreateHumanoidModelFromUserId(LocalPlayer.UserId)
					end)
				end
				if okUid and m then model = m end
				if not model then
					local okDesc, desc = pcall(function()
						return Players:GetHumanoidDescriptionFromUserId(LocalPlayer.UserId)
					end)
					if okDesc and desc then
						local okM, m2 = pcall(function()
							return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
						end)
						if okM and m2 then model = m2 end
					end
				end
				if not model then return end
				freezeModel(model)
				model.Parent = World
				framePortrait(model)
				Viewport.Visible = true
				AvatarImage.Visible = false
			end

			task.spawn(function()
				local ok, content = pcall(function()
					return Players:GetUserThumbnailAsync(
						LocalPlayer.UserId,
						Enum.ThumbnailType.AvatarBust,
						Enum.ThumbnailSize.Size420x420
					)
				end)
				if ok and type(content) == "string" and content ~= "" then
					AvatarImage.Image = content
					AvatarImage.Visible = true
					Viewport.Visible = false
				else
					load3DFallback()
				end
			end)

			return Holder
		end


		-- Obsidian-style tabbox inside a groupbox
		function Group:AddTabbox()
			local TabboxHolder = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				LayoutOrder = NextOrder(),
				Parent = Container,
			})
			local TabBtnRow = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundTransparency = 1,
				Parent = TabboxHolder,
			})
			Create("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 4),
				Parent = TabBtnRow,
			})
			local ContentHost = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Position = UDim2.fromOffset(0, 32),
				BackgroundTransparency = 1,
				Parent = TabboxHolder,
			})
			local tabs = {}
			local active = nil
			local Tabbox = {}
			function Tabbox:AddTab(name)
				local orderCount = 0
				local function nextOrder()
					orderCount += 1
					return orderCount
				end
				local page = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					Visible = false,
					Parent = ContentHost,
				})
				Create("UIListLayout", {
					Padding = UDim.new(0, 7),
					SortOrder = Enum.SortOrder.LayoutOrder,
					Parent = page,
				})
				local btn = Create("TextButton", {
					Size = UDim2.fromOffset(0, 26),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = Library.Theme.Card,
					BackgroundTransparency = 0.45,
					Text = "  " .. tostring(name) .. "  ",
					TextSize = 12,
					AutoButtonColor = false,
					Parent = TabBtnRow,
				})
				Corner(btn, 6) Stroke(btn, 0.6) TrackText(btn) TrackElementBg(btn)
				local function selectTab()
					for _, t in ipairs(tabs) do
						t.Page.Visible = false
						t.Btn.BackgroundTransparency = 0.55
					end
					page.Visible = true
					btn.BackgroundTransparency = 0.2
					active = name
				end
				btn.MouseButton1Click:Connect(selectTab)
				local entry = { Name = name, Btn = btn, Page = page }
				table.insert(tabs, entry)
				if #tabs == 1 then selectTab() end
				local group = AttachElements(page, nextOrder)
				group._Page = page
				return group
			end
			return Tabbox
		end

		-- Obsidian-style one-line toggle + two color swatches (fill / outline)
		function Group:AddToggleWithColors(Flag, Opts)
			Opts = Opts or {}
			local ToggleObj: any = { Value = Opts.Default or false }
			local FillObj: any = { Value = Opts.FillDefault or Color3.new(1, 1, 1) }
			local OutlineObj: any = { Value = Opts.OutlineDefault or Color3.new(1, 1, 1) }

			local Row = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundTransparency = 1,
				LayoutOrder = NextOrder(),
				Parent = Container,
			})

			local TL = Create("TextLabel", {
				Size = UDim2.new(1, -92, 1, 0),
				BackgroundTransparency = 1,
				Text = Opts.Text or Flag,
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = Row,
			})
			TrackText(TL)

			-- Outline swatch (rightmost before checkbox)
			local OutlineSwatch = Create("TextButton", {
				Size = UDim2.fromOffset(18, 18),
				Position = UDim2.new(1, -70, 0.5, -9),
				BackgroundColor3 = OutlineObj.Value,
				Text = "",
				AutoButtonColor = false,
				Parent = Row,
			})
			Corner(OutlineSwatch, 4) Stroke(OutlineSwatch, 0.4)

			-- Fill swatch
			local FillSwatch = Create("TextButton", {
				Size = UDim2.fromOffset(18, 18),
				Position = UDim2.new(1, -48, 0.5, -9),
				BackgroundColor3 = FillObj.Value,
				Text = "",
				AutoButtonColor = false,
				Parent = Row,
			})
			Corner(FillSwatch, 4) Stroke(FillSwatch, 0.4)

			-- Checkbox
			local Btn = Create("TextButton", {
				Size = UDim2.fromOffset(20, 20),
				Position = UDim2.new(1, -22, 0.5, -10),
				BackgroundColor3 = Library.Theme.Card,
				BackgroundTransparency = 0.25,
				Text = "",
				AutoButtonColor = false,
				Parent = Row,
			})
			Corner(Btn, 4) Stroke(Btn, 0.55)

			local Check = Create("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = "",
				TextSize = 14,
				Font = Enum.Font.GothamBold,
				TextColor3 = Library.Theme.Text,
				Parent = Btn,
			})
			TrackText(Check)

			local function updateVisual()
				if ToggleObj.Value then
					Btn.BackgroundColor3 = Library.Theme.Accent
					Btn.BackgroundTransparency = 0.05
					Check.Text = "✓"
				else
					Btn.BackgroundColor3 = Library.Theme.Card
					Btn.BackgroundTransparency = 0.25
					Check.Text = ""
				end
			end

			function ToggleObj:SetValue(v)
				self.Value = v and true or false
				updateVisual()
				if Opts.Callback then Opts.Callback(self.Value) end
			end
			function FillObj:SetValue(c)
				if typeof(c) ~= "Color3" then return end
				self.Value = c
				FillSwatch.BackgroundColor3 = c
				if Opts.FillCallback then Opts.FillCallback(c) end
			end
			function OutlineObj:SetValue(c)
				if typeof(c) ~= "Color3" then return end
				self.Value = c
				OutlineSwatch.BackgroundColor3 = c
				if Opts.OutlineCallback then Opts.OutlineCallback(c) end
			end

			-- Compact color panels (open below row, shared pattern)
			local function makeColorPanel(swatch, colorObj)
				local open = false
				local Panel = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundColor3 = Library.Theme.TopBar,
					Visible = false,
					LayoutOrder = NextOrder(),
					Parent = Container,
				})
				Corner(Panel, 8) Stroke(Panel, 0.55)
				local HexBox = Create("TextBox", {
					Size = UDim2.new(1, -16, 0, 24),
					Position = UDim2.fromOffset(8, 8),
					BackgroundColor3 = Library.Theme.Element,
					Text = "",
					TextSize = 12,
					ClearTextOnFocus = false,
					Parent = Panel,
				})
				Corner(HexBox, 4) Stroke(HexBox, 0.7) TrackText(HexBox)
				Create("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = Panel })
				local function toHex(c)
					return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
				end
				HexBox.Text = toHex(colorObj.Value)
				HexBox.FocusLost:Connect(function()
					local hex = HexBox.Text:gsub("#", "")
					if #hex == 6 then
						local r, g, b = tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
						if r and g and b then colorObj:SetValue(Color3.fromRGB(r, g, b)) end
					end
				end)
				swatch.MouseButton1Click:Connect(function()
					open = not open
					Panel.Visible = open
					HexBox.Text = toHex(colorObj.Value)
				end)
			end
			makeColorPanel(FillSwatch, FillObj)
			makeColorPanel(OutlineSwatch, OutlineObj)

			Btn.MouseButton1Click:Connect(function()
				ToggleObj:SetValue(not ToggleObj.Value)
			end)
			updateVisual()
			getgenv().Toggles[Flag] = ToggleObj
			getgenv().Options[Flag .. "Fill"] = FillObj
			getgenv().Options[Flag .. "Outline"] = OutlineObj
			return ToggleObj, FillObj, OutlineObj
		end

		return Group
	end
	Library._AttachElements = AttachElements

	-- Floating layer for popped-out groupboxes (Obsidian-style)
	local FloatLayer = Create("Frame", {
		Name = "FloatLayer",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 50,
		Parent = ScreenGui,
	})

	local function CreateGroupbox(Title, Column, IconName)
		local OrderCount = 0
		local function NextOrder()
			OrderCount += 1
			return OrderCount
		end

		local Box = Create("Frame", {
			Size = UDim2.new(1, -2, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Library.Theme.Card,
			BackgroundTransparency = 0.40,
			Parent = Column,
			ZIndex = 2,
		})
		Corner(Box, 12)
		DualStroke(Box, 0.5, 0.72)
		TrackGroupboxBg(Box)

		-- Obsidian-style title bar: darker strip connected to the groupbox
		local Header = Create("Frame", {
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundColor3 = Library.Theme.Element,
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			LayoutOrder = 0,
			Parent = Box,
			ZIndex = 3,
		})
		-- Match top corners of the groupbox; square bottom edge of title bar
		local HeaderCorner = Corner(Header, 12)
		Create("Frame", {
			Size = UDim2.new(1, 0, 0, 14),
			Position = UDim2.new(0, 0, 1, -14),
			BackgroundColor3 = Library.Theme.Element,
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = Header,
		})
		-- Track header for theme Element colour updates
		Library.ElementBackgrounds = Library.ElementBackgrounds or {}
		table.insert(Library.ElementBackgrounds, Header)

		-- title icon
		local titleIconImg = Lucide(IconName or "box")
		local TitleIcon = Create("ImageLabel", {
			Size = UDim2.fromOffset(16, 16),
			Position = UDim2.fromOffset(10, 6),
			BackgroundTransparency = 1,
			Image = titleIconImg,
			ZIndex = 4,
			Parent = Header,
		})
		TrackIcon(TitleIcon)

		local TitleLbl = Create("TextLabel", {
			Size = UDim2.new(1, -80, 1, 0),
			Position = UDim2.fromOffset(32, 0),
			BackgroundTransparency = 1,
			Text = Title,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 4,
			Parent = Header,
		})
		TrackText(TitleLbl)
		TitleLbl.Font = Enum.Font.GothamBold

		-- Collapse chevron (Obsidian-style) — rotates clockwise on toggle
		local collapsed = false
		local ChevronBtn = Create("TextButton", {
			Size = UDim2.fromOffset(22, 22),
			Position = UDim2.new(1, -50, 0.5, -11),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 5,
			Parent = Header,
		})
		local ChevronIcon = Create("ImageLabel", {
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.fromOffset(4, 4),
			BackgroundTransparency = 1,
			Image = Lucide("chevron-down"),
			ZIndex = 5,
			Rotation = 0,
			Parent = ChevronBtn,
		})
		TrackIcon(ChevronIcon)

		-- collapse state (ContentContainer created after layout setup)
		local ContentContainer
		local function toggleCollapse()
			if not ContentContainer then return end
			collapsed = not collapsed
			if collapsed then
				ContentContainer.Visible = false
				ContentContainer.AutomaticSize = Enum.AutomaticSize.None
				ContentContainer.Size = UDim2.new(1, 0, 0, 0)
			else
				ContentContainer.Size = UDim2.new(1, 0, 0, 0)
				ContentContainer.AutomaticSize = Enum.AutomaticSize.Y
				ContentContainer.Visible = true
			end
			-- Smooth clockwise rotation (180° each toggle)
			local targetRot = collapsed and 180 or 360
			TweenService:Create(ChevronIcon, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Rotation = targetRot,
			}):Play()
			if not collapsed then
				-- Reset to 0 after full circle so next collapse starts clean
				task.delay(0.28, function()
					if ChevronIcon and ChevronIcon.Parent and not collapsed then
						ChevronIcon.Rotation = 0
					end
				end)
			end
		end
		ChevronBtn.MouseButton1Click:Connect(toggleCollapse)

		-- Pop-out grip (drag out of main UI like Obsidian)
		local PopBtn = Create("TextButton", {
			Size = UDim2.fromOffset(22, 22),
			Position = UDim2.new(1, -26, 0.5, -11),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 5,
			Parent = Header,
		})
		local PopIcon = Create("ImageLabel", {
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.fromOffset(4, 4),
			BackgroundTransparency = 1,
			Image = Lucide("external-link") ~= "" and Lucide("external-link") or Lucide("maximize"),
			ZIndex = 4,
			Parent = PopBtn,
		})
		TrackIcon(PopIcon)

		Create("UIPadding", {
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 12),
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
			Parent = Box,
		})
		Create("UIListLayout", {
			Padding = UDim.new(0, 7),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = Box,
		})
		Header.LayoutOrder = NextOrder()

		ContentContainer = Create("Frame", {
			Name = "GroupboxContent",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = NextOrder(),
			Visible = true,
			Parent = Box,
		})
		Create("UIListLayout", {
			Padding = UDim.new(0, 7),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = ContentContainer,
		})

		-- Pop-out state
		local popped = false
		local homeParent = Column
		local floating = false
		local dragPop, popStart, boxStart

		local function dock()
			popped = false
			Box.Parent = homeParent
			Box.Size = UDim2.new(1, -2, 0, 0)
			Box.Position = UDim2.new(0, 0, 0, 0)
			Box.ZIndex = 2
		end

		local function undock()
			popped = true
			-- Capture absolute position before reparent
			local abs = Box.AbsolutePosition
			local absSize = Box.AbsoluteSize
			Box.Parent = FloatLayer
			Box.Size = UDim2.fromOffset(math.max(240, absSize.X), absSize.Y)
			Box.Position = UDim2.fromOffset(abs.X, abs.Y)
			Box.ZIndex = 60
		end

		PopBtn.MouseButton1Click:Connect(function()
			if popped then
				dock()
			else
				undock()
			end
		end)

		-- Drag when popped (header drag)
		Header.InputBegan:Connect(function(input)
			if not popped then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragPop = true
				popStart = input.Position
				boxStart = Box.Position
			end
		end)
		track(UserInputService.InputChanged:Connect(function(input)
			if not dragPop or not popped then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				local d = input.Position - popStart
				Box.Position = UDim2.fromOffset(boxStart.X.Offset + d.X, boxStart.Y.Offset + d.Y)
			end
		end))
		track(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragPop = false
			end
		end))

		-- Also allow dragging the box out by holding header and pulling far (optional snap-out)
		local pullStart = nil
		Header.InputBegan:Connect(function(input)
			if popped then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				pullStart = input.Position
			end
		end)
		track(UserInputService.InputChanged:Connect(function(input)
			if not pullStart or popped then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseMovement then
				local d = input.Position - pullStart
				if math.abs(d.X) > 48 or math.abs(d.Y) > 48 then
					pullStart = nil
					undock()
					-- seed drag
					dragPop = true
					popStart = input.Position
					boxStart = Box.Position
				end
			end
		end))
		track(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				pullStart = nil
			end
		end))

		-- Attach elements into the collapsible content container
		local GroupApi = AttachElements(ContentContainer, NextOrder)
		-- expose collapse helpers (call toggleCollapse, never :Fire on a signal)
		GroupApi.Collapse = function()
			if not collapsed then toggleCollapse() end
		end
		GroupApi.Expand = function()
			if collapsed then toggleCollapse() end
		end
		GroupApi.ToggleCollapse = toggleCollapse
		return GroupApi
	end

	-- Tooltip helper (Obsidian-like)
	local TooltipFrame = Create("Frame", {
		Name = "ElysianTooltip",
		Size = UDim2.fromOffset(0, 28),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Library.Theme.Main,
		BackgroundTransparency = 0.25,
		Visible = false,
		ZIndex = 300,
		Parent = ScreenGui,
	})
	Corner(TooltipFrame, 6)
	DualStroke(TooltipFrame, 0.4, 0.65)
	TrackGlassBg(TooltipFrame)
	local TooltipLabel = Create("TextLabel", {
		Size = UDim2.fromOffset(0, 28),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 301,
		Parent = TooltipFrame,
	})
	TrackText(TooltipLabel)
	Create("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
		Parent = TooltipFrame,
	})

	local function showTooltip(text, anchor)
		TooltipLabel.Text = text
		TooltipFrame.Visible = true
		local abs = anchor.AbsolutePosition
		local size = anchor.AbsoluteSize
		TooltipFrame.Position = UDim2.fromOffset(abs.X + size.X / 2 - TooltipFrame.AbsoluteSize.X / 2, abs.Y + size.Y + 6)
	end
	local function hideTooltip()
		TooltipFrame.Visible = false
	end

	-- Click sound for tabs / top-bar buttons
	local TabClickSound = Instance.new("Sound")
	TabClickSound.Name = "ElysianTabClick"
	TabClickSound.SoundId = "rbxassetid://8686400790"
	TabClickSound.Volume = 0.45
	TabClickSound.Parent = Library.SoundService
	Library._PlayClickSound = function()
		pcall(function()
			TabClickSound:Stop()
			TabClickSound.TimePosition = 0
			TabClickSound:Play()
		end)
	end

	local TAB_DISPLAY_NAMES = {
		home = "Home Tab",
		user = "Player Tab",
		eye = "Visuals Tab",
		settings = "Settings Tab",
	}

	function Window:AddTab(IconName)
		-- Same size as notification viewer / minimize buttons (40x40)
		local TabBtn = Create("TextButton", {
			Size = UDim2.fromOffset(40, 40),
			BackgroundColor3 = Library.Theme.Main,
			BackgroundTransparency = 0.50,
			Text = "",
			AutoButtonColor = false,
			Parent = TabButtonsHolder,
		})
		local tabCorner = Corner(TabBtn, 10)
		DualStroke(TabBtn, 0.45, 0.7)
		TrackGlassBg(TabBtn)
		table.insert(Library.WindowCorners, tabCorner)
		-- Larger base icon (22px); hover/active = 26px
		local ICON_BASE = 22
		local ICON_ZOOM = 26
		local function iconPos(sz)
			local pad = math.floor((40 - sz) / 2)
			return UDim2.fromOffset(pad, pad)
		end
		local Icon = Create("ImageLabel", {
			Size = UDim2.fromOffset(ICON_BASE, ICON_BASE),
			Position = iconPos(ICON_BASE),
			BackgroundTransparency = 1,
			Image = Lucide(IconName),
			Parent = TabBtn,
		})
		Icon.ImageColor3 = Library.Theme.Accent
		table.insert(Library.TabIcons, Icon)

		local displayName = TAB_DISPLAY_NAMES[IconName] or (IconName:sub(1,1):upper() .. IconName:sub(2) .. " Tab")
		local isActive = false

		local function setIconZoom(zoomed, instant)
			local sz = zoomed and ICON_ZOOM or ICON_BASE
			local info = TweenInfo.new(instant and 0 or 0.15, Enum.EasingStyle.Quad)
			TweenService:Create(Icon, info, {
				Size = UDim2.fromOffset(sz, sz),
				Position = iconPos(sz),
			}):Play()
		end

		-- Hover zoom (icon only) + tooltip — inactive tabs only shrink on leave
		TabBtn.MouseEnter:Connect(function()
			showTooltip(displayName, TabBtn)
			setIconZoom(true)
		end)
		TabBtn.MouseLeave:Connect(function()
			hideTooltip()
			if not isActive then
				setIconZoom(false)
			end
		end)

		local TabPage = Create("Frame", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = ContentHolder,
		})
		local function MakeColumn(xScale)
			local Col = Create("ScrollingFrame", {
				Size = UDim2.new(0.492, 0, 1, 0), Position = UDim2.new(xScale, 0, 0, 0),
				BackgroundTransparency = 1, ScrollBarThickness = 2, ScrollBarImageColor3 = Library.Theme.Accent,
				CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = TabPage,
			})
			Create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = Col })
			return Col
		end
		local LeftCol, RightCol = MakeColumn(0), MakeColumn(0.508)

		local function SelectTab()
			if Library._PlayClickSound then Library._PlayClickSound() end
			hideTooltip()
			-- Close notification viewer if open
			if Library._IsLogViewerOpen and Library._IsLogViewerOpen() and Library._SetLogViewerVisible then
				Library._SetLogViewerVisible(false)
			end
			for _, t in pairs(Window.Tabs) do
				t.Page.Visible = false
				TweenService:Create(t.Btn, TweenInfo.new(0.18), { BackgroundTransparency = 0.50 }):Play()
				if t._SetActive then t._SetActive(false) end
			end
			TabPage.Visible = true
			TweenService:Create(TabBtn, TweenInfo.new(0.18), { BackgroundTransparency = 0.35 }):Play()
			-- Click pulse: briefly larger, settle at zoom size (active)
			isActive = true
			TweenService:Create(Icon, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(ICON_ZOOM + 4, ICON_ZOOM + 4),
				Position = iconPos(ICON_ZOOM + 4),
			}):Play()
			task.delay(0.08, function()
				if Icon and Icon.Parent then
					setIconZoom(true)
				end
			end)
		end
		local function setActive(active)
			isActive = active and true or false
			setIconZoom(isActive)
		end
		TabBtn.MouseButton1Click:Connect(SelectTab)
		table.insert(Window.Tabs, {
			Btn = TabBtn, Page = TabPage, Icon = Icon, Name = displayName,
			_SetActive = setActive, _IsActive = function() return isActive end,
		})
		if #Window.Tabs == 1 then SelectTab() end

		local Tab = {}
		function Tab:AddLeftGroupbox(Title, IconName)
			return CreateGroupbox(Title, LeftCol, IconName)
		end
		function Tab:AddRightGroupbox(Title, IconName)
			return CreateGroupbox(Title, RightCol, IconName)
		end
		return Tab
	end


	-- Wire tooltips for Bell / Minimize (after helpers exist)
	pcall(function()
		if BellBtn then
			BellBtn.MouseEnter:Connect(function() showTooltip("Notification Viewer", BellBtn) end)
			BellBtn.MouseLeave:Connect(hideTooltip)
		end
		if CloseBtn then
			CloseBtn.MouseEnter:Connect(function() showTooltip("Minimize", CloseBtn) end)
			CloseBtn.MouseLeave:Connect(hideTooltip)
		end
	end)

	Library.ScreenGui = ScreenGui
	return Window, MasterContainer
end

local BaseCreateWindow = Library.CreateWindow
function Library:CreateWindow(Config)
	local Window, MasterContainer = BaseCreateWindow(self, Config)


	-- Custom cursor: plus icon only. Visible only while the UI is open.
	-- When UI is hidden, original game cursor + mouse behavior are restored
	-- (Obsidian-style toggle on MasterContainer.Visible).
	do
		local cursorParent = (pcall(function() return CoreGui.Name end) and CoreGui) or LocalPlayer:WaitForChild("PlayerGui")

		-- DisplayOrder above main UI (1e9) so cursor is always on top
		local CursorScreenGui = Create("ScreenGui", {
			Name = "ElysianCursorGui",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 2147483647,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			Parent = cursorParent,
		})

		local ElysianCursor = Create("Frame", {
			Name = "ElysianCursor",
			Size = UDim2.fromOffset(20, 20),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 10000,
			Parent = CursorScreenGui,
		})

		local cursorPlus = Create("TextLabel", {
			Name = "CursorPlus",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "+",
			TextSize = 18,
			Font = Enum.Font.GothamBold,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			ZIndex = 10001,
			Parent = ElysianCursor,
		})
		-- Stroke so the cursor stays visible over any UI colour
		Create("UIStroke", {
			Color = Color3.fromRGB(0, 0, 0),
			Thickness = 1.25,
			Transparency = 0.15,
			Parent = cursorPlus,
		})
		TrackText(cursorPlus)

		local savedMouseIconEnabled = nil
		local savedMouseBehavior = nil

		local function setCursorVisible(visible)
			if visible then
				if savedMouseIconEnabled == nil then
					savedMouseIconEnabled = UserInputService.MouseIconEnabled
				end
				if savedMouseBehavior == nil then
					savedMouseBehavior = UserInputService.MouseBehavior
				end
				UserInputService.MouseIconEnabled = false
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				ElysianCursor.Visible = true
			else
				if savedMouseIconEnabled ~= nil then
					UserInputService.MouseIconEnabled = savedMouseIconEnabled
					savedMouseIconEnabled = nil
				end
				if savedMouseBehavior ~= nil then
					UserInputService.MouseBehavior = savedMouseBehavior
					savedMouseBehavior = nil
				end
				ElysianCursor.Visible = false
				-- Correct the restored state for the CURRENT view. If the UI was
				-- opened in first person (saved = LockCenter) and the player zoomed
				-- out to third while the UI was open, the restore would leave the
				-- mouse stuck locked in third person. Fix it once here.
				local cam = workspace.CurrentCamera
				local char = LocalPlayer.Character
				local head = char and char:FindFirstChild("Head")
				if cam and head then
					local dist = (cam.CFrame.Position - head.Position).Magnitude
					if dist > 2 then
						UserInputService.MouseIconEnabled = true
						UserInputService.MouseBehavior = Enum.MouseBehavior.Default
					else
						UserInputService.MouseIconEnabled = false
						UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
					end
				end
			end
		end

		local lastThirdPerson = nil

		track(RunService.RenderStepped:Connect(function()
			if ElysianCursor.Visible then
				-- Keep mouse free for UI interaction and third-person camera rotation
				-- (Obsidian-style). Only correct LockCenter; do not fight other behaviors.
				if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
					UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				end
				-- GetMouseLocation is the tip of the OS cursor; pin the + centre slightly below-right of tip
				local pos = UserInputService:GetMouseLocation()
				local sz = ElysianCursor.AbsoluteSize
				ElysianCursor.Position = UDim2.fromOffset(pos.X - sz.X * 0.5, pos.Y - sz.Y * 0.5)
				return
			end

			local cam = workspace.CurrentCamera
			local char = LocalPlayer.Character
			local head = char and char:FindFirstChild("Head")
			if not (cam and head) then return end

			local isThird = (cam.CFrame.Position - head.Position).Magnitude > 2
			if isThird == lastThirdPerson then return end
			lastThirdPerson = isThird

			if isThird then
				UserInputService.MouseIconEnabled = true
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			else
				UserInputService.MouseIconEnabled = false
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			end
		end))
		local function isUIOpen()
			if not MasterContainer or not MasterContainer.Parent then return false end
			if not MasterContainer.Visible then return false end
			local bf = MasterContainer:FindFirstChild("BodyFrame")
			if bf and not bf.Visible then return false end
			return true
		end

		Library._UpdateCursorState = function()
			setCursorVisible(isUIOpen())
		end

		if MasterContainer then
			Library._UpdateCursorState()
			track(MasterContainer:GetPropertyChangedSignal("Visible"):Connect(function()
				Library._UpdateCursorState()
			end))
			local bf = MasterContainer:FindFirstChild("BodyFrame")
			if bf then
				track(bf:GetPropertyChangedSignal("Visible"):Connect(function()
					Library._UpdateCursorState()
				end))
			end
		end

		local _oldUnload = Library.Unload
		Library.Unload = function(self)
			if savedMouseIconEnabled ~= nil then
				UserInputService.MouseIconEnabled = savedMouseIconEnabled
				savedMouseIconEnabled = nil
			end
			if savedMouseBehavior ~= nil then
				UserInputService.MouseBehavior = savedMouseBehavior
				savedMouseBehavior = nil
			end
			pcall(function() CursorScreenGui:Destroy() end)
			if _oldUnload then _oldUnload(self) end
		end
	end

	-- Resize handle (bottom-right corner, move-diagonal-2)
	do
		if MasterContainer then
			local ResizeHandle = Create("TextButton", {
				Name = "ResizeHandle",
				Size = UDim2.fromOffset(22, 22),
				Position = UDim2.new(1, -24, 1, -24),
				BackgroundTransparency = 1,
				Text = "",
				Parent = MasterContainer,
				ZIndex = 20,
			})

			local resizeImg = Lucide("move-diagonal-2")
			if resizeImg ~= "" then
				local ResizeIcon = Create("ImageLabel", {
					Size = UDim2.fromOffset(16, 16),
					Position = UDim2.fromOffset(3, 3),
					BackgroundTransparency = 1,
					Image = resizeImg,
					Parent = ResizeHandle,
				})
				TrackIcon(ResizeIcon)
			else
				local ResizeTxt = Create("TextLabel", {
					Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
					Text = "⤡", TextSize = 14, Parent = ResizeHandle,
				})
				TrackText(ResizeTxt)
			end

			local resizing = false
			local resizeStart, startSize

			ResizeHandle.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch then
					resizing = true
					resizeStart = input.Position
					startSize = MasterContainer.Size
				end
			end)
			track(UserInputService.InputChanged:Connect(function(input)
				if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement
					or input.UserInputType == Enum.UserInputType.Touch) then
					local delta = input.Position - resizeStart
					MasterContainer.Size = UDim2.new(
						startSize.X.Scale, math.max(420, startSize.X.Offset + delta.X),
						startSize.Y.Scale, math.max(200, startSize.Y.Offset + delta.Y)
					)
				end
			end))
			track(UserInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch then
					resizing = false
				end
			end))
		end
	end

	return Window, MasterContainer
end

return Library
-- UI library only (taken from Elysian Hub)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local TeleportService = game:GetService("TeleportService")

local LocalPlayer = Players.LocalPlayer
local getgenv = getgenv or function() return _G end
getgenv().Toggles = getgenv().Toggles or {}
getgenv().Options = getgenv().Options or {}
getgenv().EnableLogs = getgenv().EnableLogs ~= false -- default true

local setclipboard = setclipboard or (getgenv and getgenv().setclipboard)
local getclipboard = getclipboard or (getgenv and getgenv().getclipboard)


-- Cloneref / gethui style protection (Infinite Yield style)
local function missing(t, f, fallback)
	if type(f) == t then return f end
	return fallback
end
local cloneref = missing("function", cloneref, function(...) return ... end)
local gethui = missing("function", gethui or get_hidden_gui, nil)

local LOAD_START_TIME = tick()

local LucideAssets = {}
do
	local ok, result = pcall(function()
		return loadstring(game:HttpGet("https://raw.githubusercontent.com/Vector3-new/MyLibrary/refs/heads/main/Icons.Lua"))()
	end)
	if ok and type(result) == "table" and result.assets then
		LucideAssets = result.assets
	end
end

local function Lucide(name)
	local key = name
	if not string.find(name, "lucide-", 1, true) then
		key = "lucide-" .. name
	end
	return LucideAssets[key] or ""
end

local Library = {
	Unloaded = false,
	ToggleKey = Enum.KeyCode.RightControl,
	DragSmoothness = 0.12,
	Theme = {
		-- Liquid glass frosted panels
		Main = Color3.fromRGB(12, 12, 16),
		TopBar = Color3.fromRGB(18, 18, 24),
		Card = Color3.fromRGB(20, 20, 28),
		Element = Color3.fromRGB(28, 28, 36),
		Border = Color3.fromRGB(80, 80, 95),
		Shadow = Color3.fromRGB(0, 0, 0),
		Accent = Color3.fromRGB(200, 200, 210),
		Text = Color3.fromRGB(245, 245, 250),
		SubText = Color3.fromRGB(160, 160, 175),
		Font = Enum.Font.Gotham,
		BackgroundImage = "",
	},
	Connections = {},
	IconImages = {},
	OutlineStrokes = {},
	ShadowStrokes = {},
	GlassBackgrounds = {},
	GroupboxBackgrounds = {},
	ElementBackgrounds = {},
	DividerFrames = {},
	TextObjects = {},
	TabIcons = {},
	BindingKey = false,
	ThemesFolder = "ElysianThemes",
	ConfigsFolder = "ElysianConfigs",
	DefaultTheme = nil,
	AutoloadConfig = nil,
	Threads = {},
	SoundService = game:GetService("SoundService"),
	NotifySoundId = "rbxassetid://131390520971848",
	SetUIVisible = function(self, visible) end,
	ToggleUI = function(self) end,
	_UpdateCursorState = function() end,
}

local function track(conn)
	table.insert(Library.Connections, conn)
	return conn
end

local function spawnTracked(fn, ...)
	local thread = task.spawn(fn, ...)
	table.insert(Library.Threads, thread)
	return thread
end

local function Create(class, props)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	return inst
end

local function Corner(parent, radius)
	return Create("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = parent })
end

-- Outline stroke (Border / Outline Colour only)
local function Stroke(parent, transparency)
	local s = Create("UIStroke", {
		Name = "ElysianOutlineStroke",
		Color = Library.Theme.Border,
		Thickness = 1,
		Transparency = (transparency ~= nil) and transparency or 0.5,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
	table.insert(Library.OutlineStrokes, s)
	return s
end

-- Shadow stroke (Shadow Colour only — does not share Outline colour)
local function ShadowStroke(parent, transparency)
	local s = Create("UIStroke", {
		Name = "ElysianShadowStroke",
		Color = Library.Theme.Shadow,
		Thickness = 1.5,
		Transparency = (transparency ~= nil) and transparency or 0.65,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round,
		Parent = parent,
	})
	table.insert(Library.ShadowStrokes, s)
	return s
end

-- Reverie-style dual stroke: outline + independent shadow
local function DualStroke(parent, outlineT, shadowT)
	local outline = Stroke(parent, outlineT)
	local shadow = ShadowStroke(parent, shadowT)
	return outline, shadow
end

local function TrackGlassBg(frame)
	table.insert(Library.GlassBackgrounds, frame)
	frame.BackgroundColor3 = Library.Theme.Main
	return frame
end

local function TrackGroupboxBg(frame)
	table.insert(Library.GroupboxBackgrounds, frame)
	frame.BackgroundColor3 = Library.Theme.Card
	return frame
end

local function TrackElementBg(frame)
	Library.ElementBackgrounds = Library.ElementBackgrounds or {}
	table.insert(Library.ElementBackgrounds, frame)
	frame.BackgroundColor3 = Library.Theme.Card
	return frame
end

local function TrackText(obj)
	table.insert(Library.TextObjects, obj)
	obj.TextColor3 = Library.Theme.Text
	obj.Font = Library.Theme.Font
	return obj
end

local function TrackIcon(img)
	table.insert(Library.IconImages, img)
	img.ImageColor3 = Library.Theme.Accent
	return img
end

local function ApplyAccent()
	for _, img in ipairs(Library.IconImages) do
		if img and img.Parent then img.ImageColor3 = Library.Theme.Accent end
	end
	for _, d in ipairs(Library.DividerFrames or {}) do
		if d and d.Parent then d.BackgroundColor3 = Library.Theme.Accent end
	end
end

local function ApplyOutline()
	for _, s in ipairs(Library.OutlineStrokes) do
		if s and s.Parent then s.Color = Library.Theme.Border end
	end
end

local function ApplyShadow()
	for _, s in ipairs(Library.ShadowStrokes) do
		if s and s.Parent then s.Color = Library.Theme.Shadow end
	end
end

local function ApplyGlassBackground()
	for _, f in ipairs(Library.GlassBackgrounds) do
		if f and f.Parent then f.BackgroundColor3 = Library.Theme.Main end
	end
end

local function ApplyGroupboxBackground()
	for _, f in ipairs(Library.GroupboxBackgrounds) do
		if f and f.Parent then f.BackgroundColor3 = Library.Theme.Card end
	end
	for _, f in ipairs(Library.ElementBackgrounds or {}) do
		if f and f.Parent then f.BackgroundColor3 = Library.Theme.Card end
	end
end

local function ApplyFontColor()
	for _, t in ipairs(Library.TextObjects) do
		if t and t.Parent then t.TextColor3 = Library.Theme.Text end
	end
	for _, img in ipairs(Library.TabIcons) do
		if img and img.Parent then img.ImageColor3 = Library.Theme.Text end
	end
end

local function ApplyFontFace()
	for _, t in ipairs(Library.TextObjects) do
		if t and t.Parent then pcall(function() t.Font = Library.Theme.Font end) end
	end
end

local function EnsureFolder(name)
	if not isfolder or not makefolder then return false end
	if not isfolder(name) then makefolder(name) end
	return true
end

local function ListJsonFiles(folder)
	local list = {}
	if isfolder and listfiles and isfolder(folder) then
		for _, path in ipairs(listfiles(folder)) do
			local name = path:match("([^/\\]+)%.json$")
			if name then table.insert(list, name) end
		end
	end
	table.sort(list)
	return list
end

local function GetGreeting()
	local h = tonumber(os.date("%H")) or 12
	if h < 5 then return "Good Night"
	elseif h < 12 then return "Good Morning"
	elseif h < 17 then return "Good Afternoon"
	elseif h < 21 then return "Good Evening" end
	return "Good Night"
end

local function GetRegion()
	local ok, result = pcall(function()
		return (game:GetService("LocalizationService") :: any).RobloxLocaleId
	end)
	if ok and type(result) == "string" and result ~= "" then return result end
	return "Unknown"
end

function Library:SaveTheme(name)
	if not writefile then return self:Notify("writefile unsupported", 3) end
	EnsureFolder(self.ThemesFolder)
	local data = {
		Accent = { R = self.Theme.Accent.R, G = self.Theme.Accent.G, B = self.Theme.Accent.B },
		Border = { R = self.Theme.Border.R, G = self.Theme.Border.G, B = self.Theme.Border.B },
		Shadow = { R = self.Theme.Shadow.R, G = self.Theme.Shadow.G, B = self.Theme.Shadow.B },
		Text = { R = self.Theme.Text.R, G = self.Theme.Text.G, B = self.Theme.Text.B },
		Main = { R = self.Theme.Main.R, G = self.Theme.Main.G, B = self.Theme.Main.B },
		Card = { R = self.Theme.Card.R, G = self.Theme.Card.G, B = self.Theme.Card.B },
		Font = tostring(self.Theme.Font):match("Enum%.Font%.(.+)") or "Gotham",
		BackgroundImage = self.Theme.BackgroundImage or "",
	}
	writefile(self.ThemesFolder .. "/" .. name .. ".json", HttpService:JSONEncode(data))
	self:Notify("Theme saved: " .. name, 2)
end

function Library:LoadTheme(name)
	if not (readfile and isfile) then return end
	local path = self.ThemesFolder .. "/" .. name .. ".json"
	if not isfile(path) then return self:Notify("Theme not found", 3) end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
	if not ok or type(data) ~= "table" then return end
	if data.Accent then self.Theme.Accent = Color3.new(data.Accent.R, data.Accent.G, data.Accent.B) ApplyAccent() end
	if data.Border then self.Theme.Border = Color3.new(data.Border.R, data.Border.G, data.Border.B) ApplyOutline() end
	if data.Shadow then self.Theme.Shadow = Color3.new(data.Shadow.R, data.Shadow.G, data.Shadow.B) ApplyShadow() end
	if data.Text then self.Theme.Text = Color3.new(data.Text.R, data.Text.G, data.Text.B) ApplyFontColor() end
	if data.Main then
		self.Theme.Main = Color3.new(data.Main.R, data.Main.G, data.Main.B)
		self.Theme.TopBar = self.Theme.Main
		ApplyGlassBackground()
	end
	if data.Card then
		self.Theme.Card = Color3.new(data.Card.R, data.Card.G, data.Card.B)
		ApplyGroupboxBackground()
	end
	if data.Font and Enum.Font[data.Font] then self.Theme.Font = Enum.Font[data.Font] ApplyFontFace() end
	if data.BackgroundImage then
		self.Theme.BackgroundImage = data.BackgroundImage
		if self.SetBackgroundImage then self.SetBackgroundImage(data.BackgroundImage) end
	end
	self:Notify("Theme loaded: " .. name, 2)
end

function Library:SaveConfig(name)
	if not writefile then return self:Notify("writefile unsupported", 3) end
	EnsureFolder(self.ConfigsFolder)
	local data = { Toggles = {}, Options = {} }
	for flag, obj in pairs(getgenv().Toggles) do data.Toggles[flag] = obj.Value end
	for flag, obj in pairs(getgenv().Options) do
		local val: any = obj.Value
		if typeof(val) == "Color3" then
			data.Options[flag] = { R = val.R, G = val.G, B = val.B, _type = "Color3" }
		elseif typeof(val) == "EnumItem" then
			data.Options[flag] = { Name = val.Name, _type = "Enum" }
		else
			data.Options[flag] = val
		end
	end
	writefile(self.ConfigsFolder .. "/" .. name .. ".json", HttpService:JSONEncode(data))
	self:Notify("Config saved: " .. name, 2)
end

function Library:LoadConfig(name)
	if not (readfile and isfile) then return end
	local path = self.ConfigsFolder .. "/" .. name .. ".json"
	if not isfile(path) then return self:Notify("Config not found", 3) end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
	if not ok or type(data) ~= "table" then return end

	-- Obsidian-style safe load:
	-- 1) Force movement toggles OFF so slider callbacks cannot apply jump/walk yet
	-- 2) Load all Options (values only)
	-- 3) Load Toggles last (enable callbacks apply the already-loaded values)
	for flag, val in pairs(data.Options or {}) do
		local opt: any = getgenv().Options[flag]
		if opt and opt.SetValue then
			if type(val) == "table" and val._type == "Color3" then
				opt:SetValue(Color3.new(val.R, val.G, val.B))
			elseif type(val) == "table" and val._type == "Enum" and val.Name then
				local enum = Enum.KeyCode[val.Name] or Enum.Font[val.Name]
				if enum then opt:SetValue(enum) end
			else
				opt:SetValue(val)
			end
		end
	end

	for flag, val in pairs(data.Toggles or {}) do
		local tog: any = getgenv().Toggles[flag]
		if tog and tog.SetValue then
			tog:SetValue(val)
		end
	end

	self:Notify("Config loaded: " .. name, 2)
end

function Library:CreateWindow(Config)
	Config = Config or {}
	local TitleText = Config.Title or "Elysian"
	self.ToggleKey = Config.ToggleKeybind or Enum.KeyCode.RightControl

	-- Infinite Yield style GUI parenting (gethui / protect / CoreGui)
	local function randomString()
		local length = math.random(10, 20)
		local array = {}
		for i = 1, length do
			array[i] = string.char(math.random(97, 122))
		end
		return table.concat(array)
	end
	local ParentGui
	if gethui then
		ParentGui = gethui()
	else
		ParentGui = (pcall(function() return CoreGui.Name end) and CoreGui) or LocalPlayer:WaitForChild("PlayerGui")
	end
	-- Destroy any previous instance (by attribute or name)
	for _, child in ipairs(ParentGui:GetChildren()) do
		if child:GetAttribute("ElysianUI") or child.Name == "ElysianUILib" then
			pcall(function() child:Destroy() end)
		end
	end

	local ScreenGui = Create("ScreenGui", {
		Name = randomString(),
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 1e9,
		Parent = ParentGui,
	})
	ScreenGui:SetAttribute("ElysianUI", true)
	pcall(function()
		if syn and syn.protect_gui then syn.protect_gui(ScreenGui) end
	end)

	local MasterContainer = Create("Frame", {
		Name = "MasterContainer", Size = UDim2.fromOffset(680, 520),
		Position = UDim2.new(0.5, -340, 0.5, -260), BackgroundTransparency = 1, Parent = ScreenGui,
	})

	-- Transparent top strip (no solid window-title background). Title overlay + tabs float above body.
	local TopBar = Create("Frame", {
		Name = "TopBar", Size = UDim2.new(1, 0, 0, 50),
		BackgroundTransparency = 1,
		BorderSizePixel = 0, Parent = MasterContainer,
	})
	Library.WindowCorners = Library.WindowCorners or {}

	-- Title overlay: same height as tab buttons (40), left-aligned with body, vertically centered
	local TitleOverlay = Create("Frame", {
		Name = "TitleOverlay",
		Size = UDim2.fromOffset(142, 40),
		Position = UDim2.new(0, 0, 0.5, -20),
		BackgroundColor3 = Library.Theme.Main,
		BackgroundTransparency = 0.68,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = TopBar,
	})
	local TitleOverlayCorner = Corner(TitleOverlay, 10)
	DualStroke(TitleOverlay, 0.45, 0.7)
	TrackGlassBg(TitleOverlay)
	table.insert(Library.WindowCorners, TitleOverlayCorner)

	local TitleIcon = Create("ImageLabel", {
		Size = UDim2.fromOffset(22, 22),
		Position = UDim2.new(0, 12, 0.5, -11),
		BackgroundTransparency = 1,
		Image = Lucide("snowflake"),
		ZIndex = 6,
		Parent = TitleOverlay,
	})
	TrackIcon(TitleIcon)
	local TitleLabel = Create("TextLabel", {
		Size = UDim2.new(1, -42, 1, 0),
		Position = UDim2.fromOffset(38, 0),
		BackgroundTransparency = 1,
		Text = TitleText,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 6,
		Parent = TitleOverlay,
	})
	TrackText(TitleLabel)
	TitleLabel.Font = Enum.Font.GothamBold

	local SepLeft = Create("TextLabel", {
		Size = UDim2.fromOffset(8, 28), Position = UDim2.new(0, 150, 0.5, -14),
		BackgroundTransparency = 1, Text = "|", TextSize = 14, Parent = TopBar,
	})
	TrackText(SepLeft) SepLeft.Font = Enum.Font.GothamBold

	-- Tab strip: equidistant icons, gap from | separators, custom scrollbar only when scrolling
	local TabButtonsHolder = Create("ScrollingFrame", {
		Name = "TabButtonsHolder",
		Size = UDim2.new(1, -280, 1, -6),
		Position = UDim2.fromOffset(168, 3),
		BackgroundTransparency = 1,
		ScrollBarThickness = 0, -- hide default; we draw custom Obsidian-style bar
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		BorderSizePixel = 0,
		Parent = TopBar,
	})
	local TabListLayout = Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 12), -- equal gap between tab icons
		VerticalAlignment = Enum.VerticalAlignment.Center,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		Parent = TabButtonsHolder,
	})
	Create("UIPadding", {
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 6),
		Parent = TabButtonsHolder,
	})

	-- Custom horizontal scrollbar (Obsidian-style thin accent bar) — only visible when content overflows
	local TabScrollBarTrack = Create("Frame", {
		Name = "TabScrollBarTrack",
		Size = UDim2.new(1, -12, 0, 3),
		Position = UDim2.new(0, 6, 1, -4),
		BackgroundColor3 = Library.Theme.Element,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 10,
		Parent = TabButtonsHolder,
	})
	Corner(TabScrollBarTrack, 2)
	local TabScrollBarThumb = Create("Frame", {
		Name = "TabScrollBarThumb",
		Size = UDim2.new(0.3, 0, 1, 0),
		BackgroundColor3 = Library.Theme.Accent,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		ZIndex = 11,
		Parent = TabScrollBarTrack,
	})
	Corner(TabScrollBarThumb, 2)
	table.insert(Library.DividerFrames, TabScrollBarThumb) -- track accent colour

	local function updateTabScrollBar()
		local abs = TabButtonsHolder.AbsoluteSize.X
		local can = TabButtonsHolder.CanvasSize.X.Offset
		if can <= abs + 1 then
			TabScrollBarTrack.Visible = false
			return
		end
		TabScrollBarTrack.Visible = true
		local ratio = abs / can
		TabScrollBarThumb.Size = UDim2.new(math.clamp(ratio, 0.08, 1), 0, 1, 0)
		local maxScroll = can - abs
		local scroll = TabButtonsHolder.CanvasPosition.X
		local pos = (maxScroll > 0) and (scroll / maxScroll) or 0
		local thumbW = TabScrollBarThumb.AbsoluteSize.X
		local trackW = TabScrollBarTrack.AbsoluteSize.X
		TabScrollBarThumb.Position = UDim2.new(0, pos * math.max(0, trackW - thumbW), 0, 0)
	end
	TabButtonsHolder:GetPropertyChangedSignal("CanvasPosition"):Connect(updateTabScrollBar)
	TabButtonsHolder:GetPropertyChangedSignal("CanvasSize"):Connect(updateTabScrollBar)
	TabButtonsHolder:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateTabScrollBar)
	task.defer(updateTabScrollBar)

	-- Shorter right separator; gap between bell and minimize
	local SepRight = Create("TextLabel", {
		Size = UDim2.fromOffset(8, 28), Position = UDim2.new(1, -100, 0.5, -14),
		BackgroundTransparency = 1, Text = "|", TextSize = 14, Parent = TopBar,
	})
	TrackText(SepRight) SepRight.Font = Enum.Font.GothamBold

	-- Notification log history
	Library.NotificationLog = Library.NotificationLog or {}

	local function makeGlassBtn(parent, xOffset)
		local btn = Create("TextButton", {
			Size = UDim2.fromOffset(40, 40),
			Position = UDim2.new(1, xOffset, 0.5, -20),
			BackgroundColor3 = Library.Theme.Main,
			BackgroundTransparency = 0.68,
			Text = "",
			AutoButtonColor = false,
			Parent = parent,
		})
		local btnCorner = Corner(btn, 10)
		DualStroke(btn, 0.45, 0.7)
		TrackGlassBg(btn)
		table.insert(Library.WindowCorners, btnCorner)
		return btn
	end

	-- Bell = Notification Logs (match hub-name height; Accent icon)
	local BellBtn = makeGlassBtn(TopBar, -88)
	-- tooltip wired after tooltip helpers exist; temporary attributes
	BellBtn:SetAttribute("TooltipText", "Notification Viewer")
	local bellImg = Lucide("bell")
	if bellImg ~= "" then
		local BellIcon = Create("ImageLabel", {
			Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(10, 10),
			BackgroundTransparency = 1, Image = bellImg, Parent = BellBtn,
		})
		TrackIcon(BellIcon)
	else
		local BellTxt = Create("TextLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			Text = "🔔", TextSize = 14, Parent = BellBtn,
		})
		TrackText(BellTxt)
	end

	-- Minimize (spaced from bell; Accent icon)
	local CloseBtn = makeGlassBtn(TopBar, -42)
	CloseBtn:SetAttribute("TooltipText", "Minimize")
	local MinusIcon = nil
	local MinusTxt = nil
	local minusImg = Lucide("minus")
	local chevronImg = Lucide("chevron-down")
	if minusImg ~= "" then
		MinusIcon = Create("ImageLabel", {
			Size = UDim2.fromOffset(20, 20), Position = UDim2.fromOffset(10, 10),
			BackgroundTransparency = 1, Image = minusImg, Parent = CloseBtn,
		})
		TrackIcon(MinusIcon)
	else
		MinusTxt = Create("TextLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
			Text = "−", TextSize = 16, Parent = CloseBtn,
		})
		TrackText(MinusTxt)
	end

	local isMinimized = false
	local normalSize

	local function setMinimizeIcon(minimized)
		if MinusIcon then
			if minimized and chevronImg ~= "" then
				MinusIcon.Image = chevronImg
			else
				MinusIcon.Image = minusImg
			end
		elseif MinusTxt then
			MinusTxt.Text = minimized and "▼" or "−"
		end
	end

	CloseBtn.MouseButton1Click:Connect(function()
		pcall(function()
			if Library._PlayClickSound then Library._PlayClickSound() end
		end)
		isMinimized = not isMinimized
		local bf = MasterContainer:FindFirstChild("BodyFrame")
		local rh = MasterContainer:FindFirstChild("ResizeHandle")
		if isMinimized then
			normalSize = MasterContainer.Size
			if bf then bf.Visible = false end
			if rh then rh.Visible = false end
			MasterContainer.Size = UDim2.new(
				MasterContainer.Size.X.Scale, MasterContainer.Size.X.Offset, 0, 46
			)
		else
			if bf then bf.Visible = true end
			if rh then rh.Visible = true end
			if normalSize then MasterContainer.Size = normalSize end
		end
		setMinimizeIcon(isMinimized)
		if Library._UpdateCursorState then Library._UpdateCursorState() end
	end)

	-- Notification Logs panel (glass, front of screen, draggable)
	local LogPanelOpen = false
	local LogPanel = Create("Frame", {
		Name = "NotificationLogPanel",
		Size = UDim2.fromOffset(360, 420),
		Position = UDim2.new(1, -380, 0, 56),
		AnchorPoint = Vector2.new(0, 0),
		BackgroundColor3 = Library.Theme.Main,
		BackgroundTransparency = 0.68,
		Visible = false,
		ZIndex = 250,
		Parent = ScreenGui,
	})
	Corner(LogPanel, 12)
	DualStroke(LogPanel, 0.45, 0.7)
	TrackGlassBg(LogPanel)

	local LogHeader = Create("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = Library.Theme.Main,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		ZIndex = 251,
		Parent = LogPanel,
	})
	Corner(LogHeader, 12)
	-- square bottom of header
	Create("Frame", {
		Size = UDim2.new(1, 0, 0, 12),
		Position = UDim2.new(0, 0, 1, -12),
		BackgroundColor3 = Library.Theme.Main,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		ZIndex = 251,
		Parent = LogHeader,
	})
	TrackGlassBg(LogHeader)

	local LogTitle = Create("TextLabel", {
		Size = UDim2.new(1, -80, 1, 0),
		Position = UDim2.fromOffset(14, 0),
		BackgroundTransparency = 1,
		Text = "Notify Viewer",
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 252,
		Parent = LogHeader,
	})
	TrackText(LogTitle)
	LogTitle.Font = Enum.Font.GothamBold

	local LogClearBtn = Create("TextButton", {
		Size = UDim2.fromOffset(50, 24),
		Position = UDim2.new(1, -90, 0.5, -12),
		BackgroundColor3 = Library.Theme.Element,
		BackgroundTransparency = 0.3,
		Text = "Clear",
		TextSize = 11,
		ZIndex = 252,
		Parent = LogHeader,
	})
	Corner(LogClearBtn, 6)
	TrackText(LogClearBtn)

	local LogCloseBtn = Create("TextButton", {
		Size = UDim2.fromOffset(24, 24),
		Position = UDim2.new(1, -32, 0.5, -12),
		BackgroundColor3 = Library.Theme.Element,
		BackgroundTransparency = 0.3,
		Text = "×",
		TextSize = 16,
		ZIndex = 252,
		Parent = LogHeader,
	})
	Corner(LogCloseBtn, 6)
	TrackText(LogCloseBtn)

	-- Drag Notify Viewer by header
	do
		local logDragging, logDragStart, logStartPos
		LogHeader.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				logDragging = true
				logDragStart = input.Position
				logStartPos = LogPanel.Position
			end
		end)
		track(UserInputService.InputChanged:Connect(function(input)
			if logDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local delta = input.Position - logDragStart
				LogPanel.Position = UDim2.new(
					logStartPos.X.Scale, logStartPos.X.Offset + delta.X,
					logStartPos.Y.Scale, logStartPos.Y.Offset + delta.Y
				)
			end
		end))
		track(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				logDragging = false
			end
		end))
	end

	local LogScroll = Create("ScrollingFrame", {
		Size = UDim2.new(1, -16, 1, -52),
		Position = UDim2.fromOffset(8, 44),
		BackgroundTransparency = 1,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Library.Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BorderSizePixel = 0,
		ZIndex = 251,
		Parent = LogPanel,
	})
	Create("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = LogScroll,
	})
	Create("UIPadding", {
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 2),
		PaddingRight = UDim.new(0, 2),
		Parent = LogScroll,
	})

	local function rebuildNotificationLog()
		for _, child in ipairs(LogScroll:GetChildren()) do
			if child:IsA("Frame") then child:Destroy() end
		end
		local list = Library.NotificationLog or {}
		-- newest first
		for i = #list, 1, -1 do
			local entry = list[i]
			local row = Create("Frame", {
				Size = UDim2.new(1, -4, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Library.Theme.Element,
				BackgroundTransparency = 0.45,
				LayoutOrder = (#list - i + 1),
				ZIndex = 252,
				Parent = LogScroll,
			})
			Corner(row, 8)
			Stroke(row, 0.7)
			Create("UIPadding", {
				PaddingTop = UDim.new(0, 8),
				PaddingBottom = UDim.new(0, 8),
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
				Parent = row,
			})
			local timeLbl = Create("TextLabel", {
				Size = UDim2.new(1, 0, 0, 14),
				BackgroundTransparency = 1,
				Text = entry.Time or "",
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = Library.Theme.SubText,
				ZIndex = 253,
				Parent = row,
			})
			TrackText(timeLbl)
			timeLbl.TextColor3 = Library.Theme.SubText
			local msgLbl = Create("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Position = UDim2.fromOffset(0, 16),
				BackgroundTransparency = 1,
				Text = entry.Text or "",
				TextSize = 13,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				RichText = true,
				ZIndex = 253,
				Parent = row,
			})
			TrackText(msgLbl)
		end
	end

	local function setLogPanelVisible(vis)
		LogPanelOpen = vis and true or false
		LogPanel.Visible = LogPanelOpen
		if LogPanelOpen then
			rebuildNotificationLog()
		end
	end

	BellBtn.MouseButton1Click:Connect(function()
		pcall(function()
			if Library._PlayClickSound then Library._PlayClickSound() end
		end)
		setLogPanelVisible(not LogPanelOpen)
	end)
	LogCloseBtn.MouseButton1Click:Connect(function()
		setLogPanelVisible(false)
	end)
	LogClearBtn.MouseButton1Click:Connect(function()
		table.clear(Library.NotificationLog)
		rebuildNotificationLog()
	end)

	Library._PushNotificationLog = function(title, content)
		local t = os.date("%H:%M:%S")
		local text = tostring(content or "")
		if title and tostring(title) ~= "" and tostring(title) ~= "Elysian" then
			text = tostring(title) .. " · " .. text
		elseif title and tostring(title) ~= "" then
			-- keep content only when title is default brand
		end
		table.insert(Library.NotificationLog, { Time = t, Text = text, Title = tostring(title or "") })
		-- cap history
		while #Library.NotificationLog > 100 do
			table.remove(Library.NotificationLog, 1)
		end
		if LogPanelOpen then
			rebuildNotificationLog()
		end
	end

	-- Give tab strip a bit more room for the extra button
	TabButtonsHolder.Size = UDim2.new(1, -280, 1, 0)


	local BodyFrame = Create("Frame", {
		Name = "BodyFrame", Size = UDim2.new(1, 0, 1, -56), Position = UDim2.fromOffset(0, 56),
		BackgroundColor3 = Library.Theme.Main, BackgroundTransparency = 0.68,
		BorderSizePixel = 0, ClipsDescendants = true, Parent = MasterContainer,
	})
	local BodyFrameCorner = Corner(BodyFrame, 12)
	DualStroke(BodyFrame, 0.4, 0.65)
	Library.WindowCorners = Library.WindowCorners or {}
	table.insert(Library.WindowCorners, BodyFrameCorner)
	TrackGlassBg(BodyFrame)

	-- Default corner radius (matches Display slider default) — includes title overlay
	Library.CornerRadius = 15
	for _, corner in ipairs(Library.WindowCorners) do
		if corner and corner.Parent then
			corner.CornerRadius = UDim.new(0, 15)
		end
	end

	local BgImage = Create("ImageLabel", {
		Name = "BackgroundImage", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		ImageTransparency = 0.82, ScaleType = Enum.ScaleType.Crop, ZIndex = 0, Parent = BodyFrame,
	})
	Library.SetBackgroundImage = function(url)
		Library.Theme.BackgroundImage = url or ""
		if url and url ~= "" then BgImage.Image = url BgImage.Visible = true
		else BgImage.Image = "" BgImage.Visible = false end
	end

	local FooterHolder = Create("Frame", {
		Size = UDim2.new(1, -20, 0, 22), Position = UDim2.new(0, 10, 1, -26),
		BackgroundTransparency = 1, ZIndex = 2, Parent = BodyFrame,
	})
	local FooterIconL = Create("ImageLabel", {
		Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0.5, -90, 0.5, -7),
		BackgroundTransparency = 1, Image = Lucide("snowflake"), ZIndex = 2, Parent = FooterHolder,
	})
	TrackIcon(FooterIconL)
	local FooterLabel = Create("TextLabel", {
		Size = UDim2.fromOffset(140, 20), Position = UDim2.new(0.5, -70, 0, 1),
		BackgroundTransparency = 1, Text = "Never Stop Gooning", TextSize = 13, ZIndex = 2, Parent = FooterHolder,
	})
	TrackText(FooterLabel) FooterLabel.Font = Enum.Font.GothamBold
	Create("Frame", {
		Size = UDim2.fromOffset(140, 1), Position = UDim2.new(0.5, -70, 1, -1),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.25,
		BorderSizePixel = 0, ZIndex = 2, Parent = FooterHolder,
	})
	local FooterIconR = Create("ImageLabel", {
		Size = UDim2.fromOffset(14, 14), Position = UDim2.new(0.5, 76, 0.5, -7),
		BackgroundTransparency = 1, Image = Lucide("snowflake"), ZIndex = 2, Parent = FooterHolder,
	})
	TrackIcon(FooterIconR)

	local ContentHolder = Create("Frame", {
		Size = UDim2.new(1, -20, 1, -40), Position = UDim2.fromOffset(10, 10),
		BackgroundTransparency = 1, ZIndex = 2, Parent = BodyFrame,
	})

	-- Reverie / Obsidian notification area (top-right)
	local NotifHolder = Create("Frame", {
		Name = "NotificationArea",
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.new(0, 300, 1, -6),
		ZIndex = 200,
		Parent = ScreenGui,
	})
	Create("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = NotifHolder,
	})

	function Library:Notify(TextOrConfig, Duration)
		local config
		if type(TextOrConfig) == "table" then
			config = TextOrConfig
		else
			config = { Content = tostring(TextOrConfig), Duration = Duration }
		end

		local title = config.Title or "Elysian"
		local content = config.Content or config.Description or config.Message or ""
		local icon = config.Icon
		if (not icon or icon == "") and Lucide then
			icon = Lucide("snowflake")
		end
		local dur = tonumber(config.Duration or config.Time or 3) or 3

		-- Store in Notification Logs panel
		if Library._PushNotificationLog then
			pcall(Library._PushNotificationLog, title, content)
		end

		local cardHeight = 62

		local Card = Create("Frame", {
			Size = UDim2.new(1, 0, 0, cardHeight),
			Position = UDim2.fromOffset(310, 0),
			BackgroundColor3 = Library.Theme.TopBar,
			BackgroundTransparency = 0.18,
			Parent = NotifHolder,
		})
		Corner(Card, 8) Stroke(Card, 0.55)

		local NotifyTweenInfo = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(Card, NotifyTweenInfo, {
			Position = UDim2.fromOffset(0, 0),
		}):Play()

		local contentX = 10
		if icon and icon ~= "" then
			local IconLbl = Create("ImageLabel", {
				Size = UDim2.fromOffset(20, 20),
				Position = UDim2.new(0, 8, 0, 10),
				BackgroundTransparency = 1,
				Image = icon,
				Parent = Card,
			})
			TrackIcon(IconLbl)
			contentX = 34
		end

		local T = Create("TextLabel", {
			Size = UDim2.new(1, -contentX - 48, 0, 18),
			Position = UDim2.fromOffset(contentX, 6),
			BackgroundTransparency = 1,
			Text = tostring(title),
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = Card,
		})
		TrackText(T)
		T.Font = Enum.Font.GothamBold

		-- Timer (seconds remaining) top-right, Obsidian-style
		local TimerLbl = Create("TextLabel", {
			Size = UDim2.fromOffset(40, 18),
			Position = UDim2.new(1, -44, 0, 6),
			BackgroundTransparency = 1,
			Text = string.format("%.0fs", dur),
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = Card,
		})
		TrackText(TimerLbl)
		TimerLbl.TextColor3 = Library.Theme.SubText

		local L = Create("TextLabel", {
			Size = UDim2.new(1, -contentX - 8, 0, 28),
			Position = UDim2.fromOffset(contentX, 24),
			BackgroundTransparency = 1,
			Text = tostring(content),
			TextSize = 13,
			RichText = true,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			Parent = Card,
		})
		TrackText(L)

		-- Progress bar at bottom
		local BarBg = Create("Frame", {
			Size = UDim2.new(1, -12, 0, 3),
			Position = UDim2.new(0, 6, 1, -7),
			BackgroundColor3 = Library.Theme.Element,
			BackgroundTransparency = 0.4,
			BorderSizePixel = 0,
			Parent = Card,
		})
		Corner(BarBg, 2)
		local BarFill = Create("Frame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Library.Theme.Accent,
			BorderSizePixel = 0,
			Parent = BarBg,
		})
		Corner(BarFill, 2)

		-- Notification sound (same as Test Notification)
		pcall(function()
			local sound = Instance.new("Sound")
			sound.Name = "ElysianNotifySound"
			sound.SoundId = Library.NotifySoundId
			sound.Volume = 0.5
			sound.Parent = Library.SoundService
			sound:Play()
			game:GetService("Debris"):AddItem(sound, 5)
		end)

		local startT = tick()
		local remaining = dur
		local timerConn
		timerConn = RunService.Heartbeat:Connect(function()
			if Library.Unloaded or not Card or not Card.Parent then
				if timerConn then timerConn:Disconnect() end
				return
			end
			local elapsed = tick() - startT
			remaining = math.max(0, dur - elapsed)
			TimerLbl.Text = string.format("%.0fs", remaining)
			local pct = math.clamp(1 - (elapsed / dur), 0, 1)
			BarFill.Size = UDim2.new(pct, 0, 1, 0)
			if remaining <= 0 then
				if timerConn then timerConn:Disconnect() end
			end
		end)
		table.insert(Library.Connections, timerConn)

		task.delay(dur, function()
			if Library.Unloaded then return end
			if timerConn then pcall(function() timerConn:Disconnect() end) end
			if Card and Card.Parent then
				TweenService:Create(Card, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Position = UDim2.fromOffset(310, 0),
					BackgroundTransparency = 1,
				}):Play()
				task.wait(0.25)
				if Card then Card:Destroy() end
			end
		end)
	end

	function Library:Log(message)
		if not getgenv().EnableLogs or self.Unloaded then return end
		local text = "[Elysian Logs]: " .. tostring(message)
		local sent = false

		-- Modern Roblox chat (TextChatService).
		pcall(function()
			local textChatService = game:GetService("TextChatService")
			local channels = textChatService:FindFirstChild("TextChannels")
			local channel = channels and (channels:FindFirstChild("RBXGeneral") or channels:FindFirstChildWhichIsA("TextChannel"))
			if channel and channel.DisplaySystemMessage then
				channel:DisplaySystemMessage(text)
				sent = true
			end
		end)

		-- Legacy chat fallback for places that do not expose TextChatService channels.
		if not sent then
			task.spawn(function()
				for _ = 1, 8 do
					if self.Unloaded then return end
					local ok = pcall(function()
						game:GetService("StarterGui"):SetCore("ChatMakeSystemMessage", {
							Text = text,
							Color = Color3.fromRGB(255, 215, 0),
							Font = Enum.Font.GothamBold,
							TextSize = 16,
						})
					end)
					if ok then return end
					task.wait(0.25)
				end
			end)
		end
	end

	function Library:Unload()

		if self.Unloaded then return end
		self.Unloaded = true

		for _, c in ipairs(self.Connections) do
			pcall(function() c:Disconnect() end)
		end
		table.clear(self.Connections)

		for _, t in ipairs(self.Threads) do
			pcall(function() task.cancel(t) end)
		end
		table.clear(self.Threads)

		pcall(function()
			for _, s in ipairs(self.SoundService:GetChildren()) do
				if s:IsA("Sound") and s.Name == "ElysianNotifySound" then
					s:Stop()
					s:Destroy()
				end
			end
		end)

		if ScreenGui then pcall(function() ScreenGui:Destroy() end) end

		print(string.format("Elysian Hub Unloaded in %.2f seconds", tick() - LOAD_START_TIME))
	end

	local dragging, dragStart, startPos
	track(TopBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true dragStart = input.Position startPos = MasterContainer.Position
		end
	end))
	track(UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			local target = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			if Library.DragSmoothness <= 0.01 then
				MasterContainer.Position = target
			else
				TweenService:Create(MasterContainer, TweenInfo.new(math.clamp(Library.DragSmoothness, 0, 0.5), Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = target }):Play()
			end
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end))
	function Library:SetUIVisible(visible)
		if MasterContainer and MasterContainer.Parent then
			MasterContainer.Visible = visible and true or false
		end
	end
	function Library:ToggleUI()
		if MasterContainer and MasterContainer.Parent then
			MasterContainer.Visible = not MasterContainer.Visible
		end
	end

	track(UserInputService.InputBegan:Connect(function(input, gpe)
		if gpe or Library.BindingKey then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end
		if input.KeyCode == Library.ToggleKey then
			Library:ToggleUI()
		end
	end))

	local Window = { Tabs = {} }

	local function AttachElements(Container, NextOrder)
		Library._AttachElements = AttachElements
		local Group = { _Container = Container }

		function Group:AddLabel(Text)
			local Lbl = Create("TextLabel", {
				Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = Text,
				TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = NextOrder(), Parent = Container,
			})
			TrackText(Lbl)
			return { SetText = function(_, t) Lbl.Text = t end, Label = Lbl }
		end

		function Group:AddRichLabel(rich)
			local Lbl = Create("TextLabel", {
				Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, RichText = true, Text = rich,
				TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = NextOrder(), Parent = Container,
			})
			TrackText(Lbl)
			return { SetText = function(_, t) Lbl.Text = t end, Label = Lbl }
		end

		function Group:AddDivider()
			local div = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = Library.Theme.Accent,
				BackgroundTransparency = 0.45, BorderSizePixel = 0, LayoutOrder = NextOrder(), Parent = Container,
			})
			table.insert(Library.DividerFrames, div)
			return div
		end

		function Group:AddButton(Opts)
			local Btn = Create("TextButton", {
				Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Library.Theme.Card,
				BackgroundTransparency = 0.45, Text = Opts.Text or "Button", TextSize = 13,
				LayoutOrder = NextOrder(), Parent = Container,
			})
			Corner(Btn, 6) DualStroke(Btn, 0.55, 0.75) TrackText(Btn)
			TrackElementBg(Btn)
			Btn.MouseButton1Click:Connect(function() if Opts.Func then Opts.Func() end end)
			return Btn
		end

		function Group:AddToggle(Flag, Opts)
			Opts = Opts or {}
			local ToggleObj: any = { Value = Opts.Default or false }

			local hasKeybind = Opts.ShowKeybind == true or (Opts.Keybind ~= nil and Opts.Keybind ~= false)
			local defaultKey = Enum.KeyCode.Unknown
			if typeof(Opts.Keybind) == "EnumItem" then
				defaultKey = Opts.Keybind
			end
			local KeyObj: any = nil
			local binding = false
			if hasKeybind then
				KeyObj = { Value = defaultKey }
				getgenv().Options[Flag .. "Keybind"] = KeyObj
			end

			local Row = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1,
				LayoutOrder = NextOrder(), Parent = Container,
			})

			local rightPad = hasKeybind and 90 or 28
			local TL = Create("TextLabel", {
				Size = UDim2.new(1, -rightPad, 1, 0), BackgroundTransparency = 1,
				Text = Opts.Text or Flag, TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left, Parent = Row,
			})
			TrackText(TL)

			-- Inline keybind button placed immediately before the checkbox
			if hasKeybind and KeyObj then
				local BindBtn = Create("TextButton", {
					Size = UDim2.fromOffset(44, 20),
					Position = UDim2.new(1, -70, 0.5, -10),
					BackgroundColor3 = Library.Theme.Card,
					BackgroundTransparency = 0.35,
					Text = KeyObj.Value ~= Enum.KeyCode.Unknown and KeyObj.Value.Name or "None",
					TextSize = 11,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Parent = Row,
				})
				Corner(BindBtn, 4) Stroke(BindBtn, 0.7) TrackText(BindBtn)
				TrackElementBg(BindBtn)

				function KeyObj:SetValue(key)
					self.Value = key
					BindBtn.Text = (key and key ~= Enum.KeyCode.Unknown) and key.Name or "None"
				end

				BindBtn.MouseButton1Click:Connect(function()
					binding = true
					Library.BindingKey = true
					BindBtn.Text = "..."
				end)

			end

			-- Obsidian-style checkbox (square + checkmark)
			local Btn = Create("TextButton", {
				Size = UDim2.fromOffset(20, 20),
				Position = UDim2.new(1, -22, 0.5, -10),
				BackgroundColor3 = Library.Theme.Card,
				BackgroundTransparency = 0.25,
				Text = "",
				AutoButtonColor = false,
				Parent = Row,
			})
			Corner(Btn, 4) Stroke(Btn, 0.55)

			local Check = Create("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = "",
				TextSize = 14,
				Font = Enum.Font.GothamBold,
				TextColor3 = Library.Theme.Text,
				Parent = Btn,
			})
			TrackText(Check)

			local function updateVisual()
				if ToggleObj.Value then
					Btn.BackgroundColor3 = Library.Theme.Accent
					Btn.BackgroundTransparency = 0.05
					Check.Text = "✓"
					Check.TextColor3 = Library.Theme.Text
				else
					Btn.BackgroundColor3 = Library.Theme.Card
					Btn.BackgroundTransparency = 0.25
					Check.Text = ""
				end
			end

			function ToggleObj:SetValue(v)
				self.Value = v and true or false
				updateVisual()
				if Opts.Callback then Opts.Callback(self.Value) end
			end

			-- One tracked input listener per keyed toggle. Key presses and mouse clicks
			-- both call the same SetValue path, so callbacks and visuals stay in sync.
			if hasKeybind and KeyObj then
				track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
					if binding then
						if input.UserInputType == Enum.UserInputType.Keyboard then
							if input.KeyCode == Enum.KeyCode.Escape then
								KeyObj:SetValue(Enum.KeyCode.Unknown)
							else
								KeyObj:SetValue(input.KeyCode)
							end
							binding = false
							Library.BindingKey = false
						end
						return
					end
					if Library.BindingKey or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
					if UserInputService:GetFocusedTextBox() then return end
					if gameProcessed then return end
					if KeyObj.Value ~= Enum.KeyCode.Unknown and input.KeyCode == KeyObj.Value then
						ToggleObj:SetValue(not ToggleObj.Value)
					end
				end))
			end

			Btn.MouseButton1Click:Connect(function()
				ToggleObj:SetValue(not ToggleObj.Value)
			end)

			updateVisual()
			getgenv().Toggles[Flag] = ToggleObj
			return ToggleObj
		end

		function Group:AddInput(Flag, Opts)
			local InputObj: any = { Value = Opts.Default or "" }
			if Opts.Text then
				local L = Create("TextLabel", {
					Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = Opts.Text,
					TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = NextOrder(), Parent = Container,
				})
				TrackText(L)
			end
			local Box = Create("TextBox", {
				Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Library.Theme.Card,
				BackgroundTransparency = 0.35, PlaceholderText = Opts.Placeholder or "",
				PlaceholderColor3 = Library.Theme.SubText, Text = InputObj.Value, TextSize = 13,
				ClearTextOnFocus = false, LayoutOrder = NextOrder(), Parent = Container,
			})
			Corner(Box, 6) Stroke(Box, 0.7) TrackText(Box)
			TrackElementBg(Box)
			function InputObj:SetValue(val)
				self.Value = tostring(val) Box.Text = self.Value
				if Opts.Callback then Opts.Callback(self.Value) end
			end
			Box.FocusLost:Connect(function() InputObj:SetValue(Box.Text) end)
			getgenv().Options[Flag] = InputObj
			return InputObj
		end

		function Group:AddSlider(Flag, Opts)
			local Min, Max = Opts.Min or 0, Opts.Max or 100
			local Rounding = Opts.Rounding or 0
			local SliderObj: any = { Value = Opts.Default or Min }
			local Holder = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, LayoutOrder = NextOrder(), Parent = Container,
			})
			local Top = Create("TextLabel", {
				Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1,
				Text = (Opts.Text or Flag) .. ": " .. tostring(SliderObj.Value),
				TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = Holder,
			})
			TrackText(Top)
			local Bar = Create("TextButton", {
				Size = UDim2.new(1, 0, 0, 8), Position = UDim2.fromOffset(0, 22),
				BackgroundColor3 = Library.Theme.Card, Text = "", AutoButtonColor = false, Parent = Holder,
			})
			Corner(Bar, 4)
			TrackElementBg(Bar)
			local Fill = Create("Frame", {
				Size = UDim2.new((SliderObj.Value - Min) / math.max(Max - Min, 1e-6), 0, 1, 0),
				BackgroundColor3 = Library.Theme.Accent, Parent = Bar,
			})
			Corner(Fill, 4)
			function SliderObj:SetValue(val)
				val = math.clamp(val, Min, Max)
				if Rounding == 0 then val = math.floor(val + 0.5)
				else val = tonumber(string.format("%." .. Rounding .. "f", val)) end
				self.Value = val
				Fill.Size = UDim2.new((val - Min) / math.max(Max - Min, 1e-6), 0, 1, 0)
				Top.Text = (Opts.Text or Flag) .. ": " .. tostring(val)
				if Opts.Callback then Opts.Callback(val) end
			end
			local sliding = false
			local function Update(input)
				local pct = math.clamp((input.Position.X - Bar.AbsolutePosition.X) / math.max(Bar.AbsoluteSize.X, 1), 0, 1)
				SliderObj:SetValue(Min + (Max - Min) * pct)
			end
			Bar.InputBegan:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseButton1 then sliding = true Update(i) end
			end)
			track(UserInputService.InputChanged:Connect(function(i)
				if sliding and i.UserInputType == Enum.UserInputType.MouseMovement then Update(i) end
			end))
			track(UserInputService.InputEnded:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseButton1 then sliding = false end
			end))
			getgenv().Options[Flag] = SliderObj
			return SliderObj
		end

		function Group:AddDropdown(Flag, Opts)
			local Values = Opts.Values or {}
			-- Default is nil unless explicitly provided (no auto-select first value)
			local DropObj: any = { Value = Opts.Default }
			local open = false
			local rebuild
			if Opts.Text then
				local L = Create("TextLabel", {
					Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = Opts.Text,
					TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = NextOrder(), Parent = Container,
				})
				TrackText(L)
			end
			local Btn = Create("TextButton", {
				Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Library.Theme.Card,
				BackgroundTransparency = 0.35, Text = "",
				LayoutOrder = NextOrder(), Parent = Container,
			})
			Corner(Btn, 6) Stroke(Btn, 0.7)
			TrackElementBg(Btn)

			-- Value text (no "▼" text anymore; chevron is a proper lucide icon at extreme right)
			local IconsMap = Opts.Icons or {}
			local SelectedIcon = Create("ImageLabel", {
				Size = UDim2.fromOffset(16, 16),
				Position = UDim2.fromOffset(8, 7),
				BackgroundTransparency = 1,
				Image = "",
				Visible = false,
				Parent = Btn,
			})
			TrackIcon(SelectedIcon)

			local TextLbl = Create("TextLabel", {
				Size = UDim2.new(1, -46, 1, 0), Position = UDim2.fromOffset(28, 0),
				BackgroundTransparency = 1, Text = "",
				TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = Btn,
			})
			TrackText(TextLbl)
			local function resolveIcon(val)
				local key = tostring(val)
				local ic = IconsMap[key]
				if not ic or ic == "" then return "" end
				if type(ic) == "string" and not string.find(ic, "rbxasset", 1, true) then
					return Lucide(ic) or ""
				end
				return tostring(ic)
			end
			local function setDisplay(val)
				local t = (val == nil) and "" or tostring(val)
				if t == "---" or t == "nil" then t = "" end
				TextLbl.Text = t
				local img = resolveIcon(val)
				if img ~= "" then
					SelectedIcon.Image = img
					SelectedIcon.Visible = true
					TextLbl.Position = UDim2.fromOffset(28, 0)
					TextLbl.Size = UDim2.new(1, -46, 1, 0)
				else
					SelectedIcon.Visible = false
					TextLbl.Position = UDim2.fromOffset(8, 0)
					TextLbl.Size = UDim2.new(1, -30, 1, 0)
				end
			end
			setDisplay(DropObj.Value)

			-- Chevron-down lucide icon (falls back to text arrow if the asset is missing)
			local chevronImg = Lucide("chevron-down")
			if chevronImg ~= "" then
				local Chevron = Create("ImageLabel", {
					Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -20, 0.5, -8),
					BackgroundTransparency = 1, Image = chevronImg, Parent = Btn,
				})
				TrackIcon(Chevron)
			else
				local Chevron = Create("TextLabel", {
					Size = UDim2.fromOffset(16, 16), Position = UDim2.new(1, -20, 0.5, -8),
					BackgroundTransparency = 1, Text = "▼", TextSize = 12, Parent = Btn,
				})
				TrackText(Chevron)
			end

			local ListFrame = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Library.Theme.Card, Visible = false, LayoutOrder = NextOrder(), Parent = Container,
			})
			Corner(ListFrame, 6) Stroke(ListFrame, 0.7)
			TrackElementBg(ListFrame)
			Create("UIListLayout", { Padding = UDim.new(0, 2), Parent = ListFrame })
			local itemButtons = {}

			function DropObj:SetValue(val)
				self.Value = val
				setDisplay(val)
				if Opts.Callback then Opts.Callback(val) end
			end
			function DropObj:SetValues(vals)
				Values = vals
				rebuild(vals)
			end

			rebuild = function(vals)
				for _, b in ipairs(itemButtons) do b:Destroy() end
				table.clear(itemButtons)
				for _, v in ipairs(vals) do
					local Item = Create("TextButton", {
						Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1,
						Text = "", TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, Parent = ListFrame,
					})
					local rowIcon = resolveIcon(v)
					local labelX = 8
					if rowIcon ~= "" then
						local ic = Create("ImageLabel", {
							Size = UDim2.fromOffset(16, 16),
							Position = UDim2.fromOffset(8, 6),
							BackgroundTransparency = 1,
							Image = rowIcon,
							Parent = Item,
						})
						TrackIcon(ic)
						labelX = 30
					end
					local itemLbl = Create("TextLabel", {
						Size = UDim2.new(1, -labelX - 6, 1, 0),
						Position = UDim2.fromOffset(labelX, 0),
						BackgroundTransparency = 1,
						Text = tostring(v),
						TextSize = 12,
						TextXAlignment = Enum.TextXAlignment.Left,
						Parent = Item,
					})
					TrackText(itemLbl)
					Item.MouseButton1Click:Connect(function()
						DropObj:SetValue(v) open = false ListFrame.Visible = false
					end)
					table.insert(itemButtons, Item)
				end
			end
			rebuild(Values)

			Btn.MouseButton1Click:Connect(function() open = not open ListFrame.Visible = open end)
			getgenv().Options[Flag] = DropObj
			return DropObj
		end

		function Group:AddKeyPicker(Flag, Opts)
			local KeyObj: any = { Value = Opts.Default or Enum.KeyCode.RightControl }
			local binding = false
			local Row = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = NextOrder(), Parent = Container,
			})
			local TL = Create("TextLabel", {
				Size = UDim2.new(1, -80, 1, 0), BackgroundTransparency = 1, Text = Opts.Text or Flag,
				TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, Parent = Row,
			})
			TrackText(TL)
			local BindBtn = Create("TextButton", {
				Size = UDim2.fromOffset(72, 24), Position = UDim2.new(1, -72, 0.5, -12),
				BackgroundColor3 = Library.Theme.Card, Text = KeyObj.Value.Name, TextSize = 12, Parent = Row,
			})
			Corner(BindBtn, 6) Stroke(BindBtn, 0.7) TrackText(BindBtn)
			TrackElementBg(BindBtn)
			function KeyObj:SetValue(key)
				self.Value = key BindBtn.Text = key.Name
				if Opts.ChangedCallback then Opts.ChangedCallback(key) end
			end
			BindBtn.MouseButton1Click:Connect(function()
				binding = true
				Library.BindingKey = true
				BindBtn.Text = "..."
			end)
			track(UserInputService.InputBegan:Connect(function(input, gpe)
				if binding and input.UserInputType == Enum.UserInputType.Keyboard then
					binding = false
					Library.BindingKey = false
					KeyObj:SetValue(input.KeyCode)
					if Flag == "MenuBind" then
						Library.ToggleKey = input.KeyCode
					end
					return
				end

				if Flag == "MenuBind" then
					return
				end
				if not gpe and not binding and not Library.BindingKey and input.KeyCode == KeyObj.Value then
					if Opts.Callback then
						Opts.Callback()
					end
				end
			end))
			getgenv().Options[Flag] = KeyObj
			return KeyObj
		end


		function Group:AddColorPicker(Flag, Opts)
			local ColorObj: any = { Value = Opts.Default or Color3.new(1, 1, 1) }
			local open = false
			local Row = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, LayoutOrder = NextOrder(), Parent = Container,
			})
			local TL = Create("TextLabel", {
				Size = UDim2.new(1, -40, 1, 0), BackgroundTransparency = 1,
				Text = Opts.Title or Opts.Text or Flag, TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left, Parent = Row,
			})
			TrackText(TL)
			local Swatch = Create("TextButton", {
				Size = UDim2.fromOffset(28, 20), Position = UDim2.new(1, -30, 0.5, -10),
				BackgroundColor3 = ColorObj.Value, Text = "", Parent = Row,
			})
			Corner(Swatch, 5) Stroke(Swatch, 0.4)

			local Panel = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 210), BackgroundColor3 = Library.Theme.TopBar,
				Visible = false, LayoutOrder = NextOrder(), Parent = Container,
			})
			Corner(Panel, 8) Stroke(Panel, 0.55)

			local SV = Create("ImageButton", {
				Size = UDim2.fromOffset(160, 140), Position = UDim2.fromOffset(10, 10),
				BackgroundColor3 = Color3.fromRGB(255, 0, 0), Image = "rbxassetid://4155801252",
				AutoButtonColor = false, Parent = Panel,
			})
			Corner(SV, 4)

			local HueBar = Create("ImageButton", {
				Size = UDim2.fromOffset(18, 140), Position = UDim2.fromOffset(178, 10),
				BackgroundColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, Parent = Panel,
			})
			Corner(HueBar, 4)
			local hueGrad = Instance.new("UIGradient")
			hueGrad.Rotation = 90
			hueGrad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
				ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 255, 0)),
				ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 255, 0)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 255)),
				ColorSequenceKeypoint.new(0.67, Color3.fromRGB(0, 0, 255)),
				ColorSequenceKeypoint.new(0.83, Color3.fromRGB(255, 0, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0)),
			})
			hueGrad.Parent = HueBar

			local HexBox = Create("TextBox", {
				Size = UDim2.fromOffset(90, 24), Position = UDim2.fromOffset(10, 158),
				BackgroundColor3 = Library.Theme.Element, Text = "#ffffff", TextSize = 12,
				ClearTextOnFocus = false, Parent = Panel,
			})
			Corner(HexBox, 4) Stroke(HexBox, 0.7) TrackText(HexBox)

			local RgbBox = Create("TextBox", {
				Size = UDim2.fromOffset(100, 24), Position = UDim2.fromOffset(108, 158),
				BackgroundColor3 = Library.Theme.Element, Text = "255, 255, 255", TextSize = 12,
				ClearTextOnFocus = false, Parent = Panel,
			})
			Corner(RgbBox, 4) Stroke(RgbBox, 0.7) TrackText(RgbBox)

			local CopyBtn = Create("TextButton", {
				Size = UDim2.fromOffset(90, 22), Position = UDim2.fromOffset(10, 186),
				BackgroundColor3 = Library.Theme.Element, Text = "Copy color", TextSize = 11, Parent = Panel,
			})
			Corner(CopyBtn, 4) TrackText(CopyBtn)

			local PasteBtn = Create("TextButton", {
				Size = UDim2.fromOffset(100, 22), Position = UDim2.fromOffset(108, 186),
				BackgroundColor3 = Library.Theme.Element, Text = "Paste color", TextSize = 11, Parent = Panel,
			})
			Corner(PasteBtn, 4) TrackText(PasteBtn)

			local h, s, v = ColorObj.Value:ToHSV()
			local function toHex(c)
				return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
			end
			local function toRgb(c)
				return string.format("%d, %d, %d", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
			end
			local function refreshUI()
				local c = Color3.fromHSV(h, s, v)
				ColorObj.Value = c
				Swatch.BackgroundColor3 = c
				SV.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
				HexBox.Text = toHex(c)
				RgbBox.Text = toRgb(c)
				if Opts.Callback then Opts.Callback(c) end
			end
			function ColorObj:SetValue(col) h, s, v = col:ToHSV() refreshUI() end

			local function pickSV(input)
				local x = math.clamp((input.Position.X - SV.AbsolutePosition.X) / math.max(SV.AbsoluteSize.X, 1), 0, 1)
				local y = math.clamp((input.Position.Y - SV.AbsolutePosition.Y) / math.max(SV.AbsoluteSize.Y, 1), 0, 1)
				s, v = x, 1 - y refreshUI()
			end
			local function pickHue(input)
				local y = math.clamp((input.Position.Y - HueBar.AbsolutePosition.Y) / math.max(HueBar.AbsoluteSize.Y, 1), 0, 1)
				h = y refreshUI()
			end
			local dragSV, dragHue = false, false
			SV.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then dragSV = true pickSV(i) end end)
			HueBar.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 then dragHue = true pickHue(i) end end)
			track(UserInputService.InputChanged:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseMovement then
					if dragSV then pickSV(i) elseif dragHue then pickHue(i) end
				end
			end))
			track(UserInputService.InputEnded:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseButton1 then dragSV, dragHue = false, false end
			end))
			HexBox.FocusLost:Connect(function()
				local hex = HexBox.Text:gsub("#", "")
				if #hex == 6 then
					local r, g, b = tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
					if r and g and b then ColorObj:SetValue(Color3.fromRGB(r, g, b)) end
				end
			end)
			RgbBox.FocusLost:Connect(function()
				local r, g, b = RgbBox.Text:match("(%d+)%s*,%s*(%d+)%s*,%s*(%d+)")
				if r then ColorObj:SetValue(Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b))) end
			end)
			CopyBtn.MouseButton1Click:Connect(function()
				if setclipboard then setclipboard(toHex(ColorObj.Value)) Library:Notify("Copied " .. toHex(ColorObj.Value), 1.5) end
			end)
			PasteBtn.MouseButton1Click:Connect(function()
				if getclipboard then
					local ok, clip = pcall(getclipboard)
					if ok and type(clip) == "string" then
						HexBox.Text = clip
						local hex = clip:gsub("#", "")
						if #hex == 6 then
							local r = tonumber(hex:sub(1, 2), 16)
							local g = tonumber(hex:sub(3, 4), 16)
							local b = tonumber(hex:sub(5, 6), 16)
							if r and g and b then ColorObj:SetValue(Color3.fromRGB(r, g, b)) end
						end
					end
				end
			end)
			Swatch.MouseButton1Click:Connect(function() open = not open Panel.Visible = open end)
			refreshUI()
			getgenv().Options[Flag] = ColorObj
			return ColorObj
		end


		function Group:AddProfileViewer()
			-- Static Roblox account avatar (UserId thumbnail + 3D fallback)
			-- No extra background — fully adapts to groupbox / theme background colour
			local Holder = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 176),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				LayoutOrder = NextOrder(),
				Parent = Container,
			})

			local Stage = Create("Frame", {
				Size = UDim2.new(1, -14, 1, -14),
				Position = UDim2.fromOffset(7, 7),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				Parent = Holder,
			})
			Corner(Stage, 10)

			-- Primary: official headshot thumbnail (static, reliable)
			local AvatarImage = Create("ImageLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Image = "",
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 2,
				Parent = Stage,
			})

			-- Fallback 3D bust if thumbnail fails
			local Viewport = Create("ViewportFrame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Ambient = Color3.fromRGB(210, 210, 220),
				LightColor = Color3.fromRGB(255, 255, 255),
				LightDirection = Vector3.new(-0.3, -0.8, -0.5),
				Visible = false,
				ZIndex = 1,
				Parent = Stage,
			})
			Corner(Viewport, 10)

			local World = Instance.new("WorldModel")
			World.Parent = Viewport
			local Cam = Instance.new("Camera")
			Cam.FieldOfView = 28
			Cam.Parent = Viewport
			Viewport.CurrentCamera = Cam

			local function freezeModel(model)
				if not model then return end
				for _, p in ipairs(model:GetDescendants()) do
					if p:IsA("BasePart") then
						p.Anchored = true
						p.CanCollide = false
						p.Massless = true
					elseif p:IsA("Script") or p:IsA("LocalScript") or p:IsA("ForceField") then
						p:Destroy()
					end
				end
				local hum = model:FindFirstChildOfClass("Humanoid")
				if hum then
					hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
					pcall(function()
						hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
					end)
				end
				for _, d in ipairs(model:GetDescendants()) do
					if d:IsA("BillboardGui") or d:IsA("Highlight") then
						d:Destroy()
					end
				end
			end

			local function framePortrait(model)
				local head = model:FindFirstChild("Head")
				local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or head
				if not root then return end
				model.PrimaryPart = root
				model:PivotTo(CFrame.new(0, 0, 0))
				head = model:FindFirstChild("Head")
				root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or head
				local focus = head and head.Position or root.Position
				Cam.CFrame = CFrame.new(focus + Vector3.new(0, 0.2, -5.2), focus + Vector3.new(0, -0.05, 0))
			end

			local function load3DFallback()
				for _, c in ipairs(World:GetChildren()) do
					if c:IsA("Model") then c:Destroy() end
				end
				local model = nil
				local okUid, m = pcall(function()
					return Players:CreateHumanoidModelFromUserIdAsync(LocalPlayer.UserId)
				end)
				if not okUid or not m then
					okUid, m = pcall(function()
						return Players:CreateHumanoidModelFromUserId(LocalPlayer.UserId)
					end)
				end
				if okUid and m then model = m end
				if not model then
					local okDesc, desc = pcall(function()
						return Players:GetHumanoidDescriptionFromUserId(LocalPlayer.UserId)
					end)
					if okDesc and desc then
						local okM, m2 = pcall(function()
							return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
						end)
						if okM and m2 then model = m2 end
					end
				end
				if not model then return end
				freezeModel(model)
				model.Parent = World
				framePortrait(model)
				Viewport.Visible = true
				AvatarImage.Visible = false
			end

			task.spawn(function()
				local ok, content = pcall(function()
					return Players:GetUserThumbnailAsync(
						LocalPlayer.UserId,
						Enum.ThumbnailType.AvatarBust,
						Enum.ThumbnailSize.Size420x420
					)
				end)
				if ok and type(content) == "string" and content ~= "" then
					AvatarImage.Image = content
					AvatarImage.Visible = true
					Viewport.Visible = false
				else
					load3DFallback()
				end
			end)

			return Holder
		end


		-- Obsidian-style tabbox inside a groupbox
		function Group:AddTabbox()
			local TabboxHolder = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				LayoutOrder = NextOrder(),
				Parent = Container,
			})
			local TabBtnRow = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundTransparency = 1,
				Parent = TabboxHolder,
			})
			Create("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 4),
				Parent = TabBtnRow,
			})
			local ContentHost = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Position = UDim2.fromOffset(0, 32),
				BackgroundTransparency = 1,
				Parent = TabboxHolder,
			})
			local tabs = {}
			local active = nil
			local Tabbox = {}
			function Tabbox:AddTab(name)
				local orderCount = 0
				local function nextOrder()
					orderCount += 1
					return orderCount
				end
				local page = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					Visible = false,
					Parent = ContentHost,
				})
				Create("UIListLayout", {
					Padding = UDim.new(0, 7),
					SortOrder = Enum.SortOrder.LayoutOrder,
					Parent = page,
				})
				local btn = Create("TextButton", {
					Size = UDim2.fromOffset(0, 26),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundColor3 = Library.Theme.Card,
					BackgroundTransparency = 0.45,
					Text = "  " .. tostring(name) .. "  ",
					TextSize = 12,
					AutoButtonColor = false,
					Parent = TabBtnRow,
				})
				Corner(btn, 6) Stroke(btn, 0.6) TrackText(btn) TrackElementBg(btn)
				local function selectTab()
					for _, t in ipairs(tabs) do
						t.Page.Visible = false
						t.Btn.BackgroundTransparency = 0.55
					end
					page.Visible = true
					btn.BackgroundTransparency = 0.2
					active = name
				end
				btn.MouseButton1Click:Connect(selectTab)
				local entry = { Name = name, Btn = btn, Page = page }
				table.insert(tabs, entry)
				if #tabs == 1 then selectTab() end
				local group = AttachElements(page, nextOrder)
				group._Page = page
				return group
			end
			return Tabbox
		end

		-- Obsidian-style one-line toggle + two color swatches (fill / outline)
		function Group:AddToggleWithColors(Flag, Opts)
			Opts = Opts or {}
			local ToggleObj: any = { Value = Opts.Default or false }
			local FillObj: any = { Value = Opts.FillDefault or Color3.new(1, 1, 1) }
			local OutlineObj: any = { Value = Opts.OutlineDefault or Color3.new(1, 1, 1) }

			local Row = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundTransparency = 1,
				LayoutOrder = NextOrder(),
				Parent = Container,
			})

			local TL = Create("TextLabel", {
				Size = UDim2.new(1, -92, 1, 0),
				BackgroundTransparency = 1,
				Text = Opts.Text or Flag,
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = Row,
			})
			TrackText(TL)

			-- Outline swatch (rightmost before checkbox)
			local OutlineSwatch = Create("TextButton", {
				Size = UDim2.fromOffset(18, 18),
				Position = UDim2.new(1, -70, 0.5, -9),
				BackgroundColor3 = OutlineObj.Value,
				Text = "",
				AutoButtonColor = false,
				Parent = Row,
			})
			Corner(OutlineSwatch, 4) Stroke(OutlineSwatch, 0.4)

			-- Fill swatch
			local FillSwatch = Create("TextButton", {
				Size = UDim2.fromOffset(18, 18),
				Position = UDim2.new(1, -48, 0.5, -9),
				BackgroundColor3 = FillObj.Value,
				Text = "",
				AutoButtonColor = false,
				Parent = Row,
			})
			Corner(FillSwatch, 4) Stroke(FillSwatch, 0.4)

			-- Checkbox
			local Btn = Create("TextButton", {
				Size = UDim2.fromOffset(20, 20),
				Position = UDim2.new(1, -22, 0.5, -10),
				BackgroundColor3 = Library.Theme.Card,
				BackgroundTransparency = 0.25,
				Text = "",
				AutoButtonColor = false,
				Parent = Row,
			})
			Corner(Btn, 4) Stroke(Btn, 0.55)

			local Check = Create("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = "",
				TextSize = 14,
				Font = Enum.Font.GothamBold,
				TextColor3 = Library.Theme.Text,
				Parent = Btn,
			})
			TrackText(Check)

			local function updateVisual()
				if ToggleObj.Value then
					Btn.BackgroundColor3 = Library.Theme.Accent
					Btn.BackgroundTransparency = 0.05
					Check.Text = "✓"
				else
					Btn.BackgroundColor3 = Library.Theme.Card
					Btn.BackgroundTransparency = 0.25
					Check.Text = ""
				end
			end

			function ToggleObj:SetValue(v)
				self.Value = v and true or false
				updateVisual()
				if Opts.Callback then Opts.Callback(self.Value) end
			end
			function FillObj:SetValue(c)
				if typeof(c) ~= "Color3" then return end
				self.Value = c
				FillSwatch.BackgroundColor3 = c
				if Opts.FillCallback then Opts.FillCallback(c) end
			end
			function OutlineObj:SetValue(c)
				if typeof(c) ~= "Color3" then return end
				self.Value = c
				OutlineSwatch.BackgroundColor3 = c
				if Opts.OutlineCallback then Opts.OutlineCallback(c) end
			end

			-- Compact color panels (open below row, shared pattern)
			local function makeColorPanel(swatch, colorObj)
				local open = false
				local Panel = Create("Frame", {
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundColor3 = Library.Theme.TopBar,
					Visible = false,
					LayoutOrder = NextOrder(),
					Parent = Container,
				})
				Corner(Panel, 8) Stroke(Panel, 0.55)
				local HexBox = Create("TextBox", {
					Size = UDim2.new(1, -16, 0, 24),
					Position = UDim2.fromOffset(8, 8),
					BackgroundColor3 = Library.Theme.Element,
					Text = "",
					TextSize = 12,
					ClearTextOnFocus = false,
					Parent = Panel,
				})
				Corner(HexBox, 4) Stroke(HexBox, 0.7) TrackText(HexBox)
				Create("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), Parent = Panel })
				local function toHex(c)
					return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
				end
				HexBox.Text = toHex(colorObj.Value)
				HexBox.FocusLost:Connect(function()
					local hex = HexBox.Text:gsub("#", "")
					if #hex == 6 then
						local r, g, b = tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)
						if r and g and b then colorObj:SetValue(Color3.fromRGB(r, g, b)) end
					end
				end)
				swatch.MouseButton1Click:Connect(function()
					open = not open
					Panel.Visible = open
					HexBox.Text = toHex(colorObj.Value)
				end)
			end
			makeColorPanel(FillSwatch, FillObj)
			makeColorPanel(OutlineSwatch, OutlineObj)

			Btn.MouseButton1Click:Connect(function()
				ToggleObj:SetValue(not ToggleObj.Value)
			end)
			updateVisual()
			getgenv().Toggles[Flag] = ToggleObj
			getgenv().Options[Flag .. "Fill"] = FillObj
			getgenv().Options[Flag .. "Outline"] = OutlineObj
			return ToggleObj, FillObj, OutlineObj
		end

		return Group
	end
	Library._AttachElements = AttachElements

	-- Floating layer for popped-out groupboxes (Obsidian-style)
	local FloatLayer = Create("Frame", {
		Name = "FloatLayer",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 50,
		Parent = ScreenGui,
	})

	local function CreateGroupbox(Title, Column, IconName)
		local OrderCount = 0
		local function NextOrder()
			OrderCount += 1
			return OrderCount
		end

		local Box = Create("Frame", {
			Size = UDim2.new(1, -2, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Library.Theme.Card,
			BackgroundTransparency = 0.62,
			Parent = Column,
			ZIndex = 2,
		})
		Corner(Box, 12)
		DualStroke(Box, 0.5, 0.72)
		TrackGroupboxBg(Box)

		local Header = Create("Frame", {
			Size = UDim2.new(1, 0, 0, 22),
			BackgroundTransparency = 1,
			LayoutOrder = 0,
			Parent = Box,
			ZIndex = 3,
		})
		-- title icon
		local titleIconImg = Lucide(IconName or "box")
		local TitleIcon = Create("ImageLabel", {
			Size = UDim2.fromOffset(16, 16),
			Position = UDim2.fromOffset(0, 3),
			BackgroundTransparency = 1,
			Image = titleIconImg,
			ZIndex = 3,
			Parent = Header,
		})
		TrackIcon(TitleIcon)

		local TitleLbl = Create("TextLabel", {
			Size = UDim2.new(1, -48, 1, 0),
			Position = UDim2.fromOffset(22, 0),
			BackgroundTransparency = 1,
			Text = Title,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 3,
			Parent = Header,
		})
		TrackText(TitleLbl)
		TitleLbl.Font = Enum.Font.GothamBold

		-- Pop-out grip (drag out of main UI like Obsidian)
		local PopBtn = Create("TextButton", {
			Size = UDim2.fromOffset(22, 22),
			Position = UDim2.new(1, -22, 0, 0),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 4,
			Parent = Header,
		})
		local PopIcon = Create("ImageLabel", {
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.fromOffset(4, 4),
			BackgroundTransparency = 1,
			Image = Lucide("external-link") ~= "" and Lucide("external-link") or Lucide("maximize"),
			ZIndex = 4,
			Parent = PopBtn,
		})
		TrackIcon(PopIcon)

		Create("UIPadding", {
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 12),
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
			Parent = Box,
		})
		Create("UIListLayout", {
			Padding = UDim.new(0, 7),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = Box,
		})
		Header.LayoutOrder = NextOrder()

		-- Pop-out state
		local popped = false
		local homeParent = Column
		local floating = false
		local dragPop, popStart, boxStart

		local function dock()
			popped = false
			Box.Parent = homeParent
			Box.Size = UDim2.new(1, -2, 0, 0)
			Box.Position = UDim2.new(0, 0, 0, 0)
			Box.ZIndex = 2
		end

		local function undock()
			popped = true
			-- Capture absolute position before reparent
			local abs = Box.AbsolutePosition
			local absSize = Box.AbsoluteSize
			Box.Parent = FloatLayer
			Box.Size = UDim2.fromOffset(math.max(240, absSize.X), absSize.Y)
			Box.Position = UDim2.fromOffset(abs.X, abs.Y)
			Box.ZIndex = 60
		end

		PopBtn.MouseButton1Click:Connect(function()
			if popped then
				dock()
			else
				undock()
			end
		end)

		-- Drag when popped (header drag)
		Header.InputBegan:Connect(function(input)
			if not popped then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragPop = true
				popStart = input.Position
				boxStart = Box.Position
			end
		end)
		track(UserInputService.InputChanged:Connect(function(input)
			if not dragPop or not popped then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				local d = input.Position - popStart
				Box.Position = UDim2.fromOffset(boxStart.X.Offset + d.X, boxStart.Y.Offset + d.Y)
			end
		end))
		track(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragPop = false
			end
		end))

		-- Also allow dragging the box out by holding header and pulling far (optional snap-out)
		local pullStart = nil
		Header.InputBegan:Connect(function(input)
			if popped then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				pullStart = input.Position
			end
		end)
		track(UserInputService.InputChanged:Connect(function(input)
			if not pullStart or popped then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseMovement then
				local d = input.Position - pullStart
				if math.abs(d.X) > 48 or math.abs(d.Y) > 48 then
					pullStart = nil
					undock()
					-- seed drag
					dragPop = true
					popStart = input.Position
					boxStart = Box.Position
				end
			end
		end))
		track(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 then
				pullStart = nil
			end
		end))

		return AttachElements(Box, NextOrder)
	end

	-- Tooltip helper (Obsidian-like)
	local TooltipFrame = Create("Frame", {
		Name = "ElysianTooltip",
		Size = UDim2.fromOffset(0, 28),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Library.Theme.Main,
		BackgroundTransparency = 0.25,
		Visible = false,
		ZIndex = 300,
		Parent = ScreenGui,
	})
	Corner(TooltipFrame, 6)
	DualStroke(TooltipFrame, 0.4, 0.65)
	TrackGlassBg(TooltipFrame)
	local TooltipLabel = Create("TextLabel", {
		Size = UDim2.fromOffset(0, 28),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 301,
		Parent = TooltipFrame,
	})
	TrackText(TooltipLabel)
	Create("UIPadding", {
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 10),
		Parent = TooltipFrame,
	})

	local function showTooltip(text, anchor)
		TooltipLabel.Text = text
		TooltipFrame.Visible = true
		local abs = anchor.AbsolutePosition
		local size = anchor.AbsoluteSize
		TooltipFrame.Position = UDim2.fromOffset(abs.X + size.X / 2 - TooltipFrame.AbsoluteSize.X / 2, abs.Y + size.Y + 6)
	end
	local function hideTooltip()
		TooltipFrame.Visible = false
	end

	-- Click sound for tabs / top-bar buttons
	local TabClickSound = Instance.new("Sound")
	TabClickSound.Name = "ElysianTabClick"
	TabClickSound.SoundId = "rbxassetid://103421304020039"
	TabClickSound.Volume = 0.45
	TabClickSound.Parent = Library.SoundService
	Library._PlayClickSound = function()
		pcall(function()
			TabClickSound:Stop()
			TabClickSound.TimePosition = 0
			TabClickSound:Play()
		end)
	end

	local TAB_DISPLAY_NAMES = {
		home = "Home Tab",
		user = "Player Tab",
		eye = "Visuals Tab",
		settings = "Settings Tab",
	}

	function Window:AddTab(IconName)
		-- Same size as notification viewer / minimize buttons (40x40)
		local TabBtn = Create("TextButton", {
			Size = UDim2.fromOffset(40, 40),
			BackgroundColor3 = Library.Theme.Main,
			BackgroundTransparency = 0.68,
			Text = "",
			AutoButtonColor = false,
			Parent = TabButtonsHolder,
		})
		local tabCorner = Corner(TabBtn, 10)
		DualStroke(TabBtn, 0.45, 0.7)
		TrackGlassBg(TabBtn)
		table.insert(Library.WindowCorners, tabCorner)
		local Icon = Create("ImageLabel", {
			Size = UDim2.fromOffset(20, 20),
			Position = UDim2.fromOffset(10, 10),
			BackgroundTransparency = 1,
			Image = Lucide(IconName),
			Parent = TabBtn,
		})
		Icon.ImageColor3 = Library.Theme.Text
		table.insert(Library.TabIcons, Icon)

		local displayName = TAB_DISPLAY_NAMES[IconName] or (IconName:sub(1,1):upper() .. IconName:sub(2) .. " Tab")

		-- Hover tooltip
		TabBtn.MouseEnter:Connect(function()
			showTooltip(displayName, TabBtn)
		end)
		TabBtn.MouseLeave:Connect(hideTooltip)

		local TabPage = Create("Frame", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = ContentHolder,
		})
		local function MakeColumn(xScale)
			local Col = Create("ScrollingFrame", {
				Size = UDim2.new(0.492, 0, 1, 0), Position = UDim2.new(xScale, 0, 0, 0),
				BackgroundTransparency = 1, ScrollBarThickness = 2, ScrollBarImageColor3 = Library.Theme.Accent,
				CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = TabPage,
			})
			Create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = Col })
			return Col
		end
		local LeftCol, RightCol = MakeColumn(0), MakeColumn(0.508)

		local function SelectTab()
			if Library._PlayClickSound then Library._PlayClickSound() end
			hideTooltip()
			for _, t in pairs(Window.Tabs) do
				t.Page.Visible = false
				TweenService:Create(t.Btn, TweenInfo.new(0.18), { BackgroundTransparency = 0.68 }):Play()
			end
			TabPage.Visible = true
			TweenService:Create(TabBtn, TweenInfo.new(0.18), { BackgroundTransparency = 0.4 }):Play()
		end
		TabBtn.MouseButton1Click:Connect(SelectTab)
		table.insert(Window.Tabs, { Btn = TabBtn, Page = TabPage, Icon = Icon, Name = displayName })
		if #Window.Tabs == 1 then SelectTab() end

		local Tab = {}
		function Tab:AddLeftGroupbox(Title, IconName)
			return CreateGroupbox(Title, LeftCol, IconName)
		end
		function Tab:AddRightGroupbox(Title, IconName)
			return CreateGroupbox(Title, RightCol, IconName)
		end
		return Tab
	end


	-- Wire tooltips for Bell / Minimize (after helpers exist)
	pcall(function()
		if BellBtn then
			BellBtn.MouseEnter:Connect(function() showTooltip("Notification Viewer", BellBtn) end)
			BellBtn.MouseLeave:Connect(hideTooltip)
		end
		if CloseBtn then
			CloseBtn.MouseEnter:Connect(function() showTooltip("Minimize", CloseBtn) end)
			CloseBtn.MouseLeave:Connect(hideTooltip)
		end
	end)

	Library.ScreenGui = ScreenGui
	return Window, MasterContainer
end

local BaseCreateWindow = Library.CreateWindow
function Library:CreateWindow(Config)
	local Window, MasterContainer = BaseCreateWindow(self, Config)


	-- Custom cursor: plus icon only. Visible only while the UI is open.
	-- When UI is hidden, original game cursor + mouse behavior are restored
	-- (Obsidian-style toggle on MasterContainer.Visible).
	do
		local cursorParent = (pcall(function() return CoreGui.Name end) and CoreGui) or LocalPlayer:WaitForChild("PlayerGui")

		local CursorScreenGui = Create("ScreenGui", {
			Name = "ElysianCursorGui",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 999,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
			Parent = cursorParent,
		})

		local ElysianCursor = Create("Frame", {
			Name = "ElysianCursor",
			Size = UDim2.fromOffset(28, 28),
			BackgroundTransparency = 1,
			Visible = false,
			Parent = CursorScreenGui,
		})

		local cursorPlus = Create("TextLabel", {
			Name = "CursorPlus",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "+",
			TextSize = 26,
			Font = Enum.Font.GothamBold,
			TextColor3 = Library.Theme.Text,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			Parent = ElysianCursor,
		})
		TrackText(cursorPlus)

		local savedMouseIconEnabled = nil
		local savedMouseBehavior = nil

		local function setCursorVisible(visible)
			if visible then
				if savedMouseIconEnabled == nil then
					savedMouseIconEnabled = UserInputService.MouseIconEnabled
				end
				if savedMouseBehavior == nil then
					savedMouseBehavior = UserInputService.MouseBehavior
				end
				UserInputService.MouseIconEnabled = false
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				ElysianCursor.Visible = true
			else
				if savedMouseIconEnabled ~= nil then
					UserInputService.MouseIconEnabled = savedMouseIconEnabled
					savedMouseIconEnabled = nil
				end
				if savedMouseBehavior ~= nil then
					UserInputService.MouseBehavior = savedMouseBehavior
					savedMouseBehavior = nil
				end
				ElysianCursor.Visible = false
				-- Correct the restored state for the CURRENT view. If the UI was
				-- opened in first person (saved = LockCenter) and the player zoomed
				-- out to third while the UI was open, the restore would leave the
				-- mouse stuck locked in third person. Fix it once here.
				local cam = workspace.CurrentCamera
				local char = LocalPlayer.Character
				local head = char and char:FindFirstChild("Head")
				if cam and head then
					local dist = (cam.CFrame.Position - head.Position).Magnitude
					if dist > 2 then
						UserInputService.MouseIconEnabled = true
						UserInputService.MouseBehavior = Enum.MouseBehavior.Default
					else
						UserInputService.MouseIconEnabled = false
						UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
					end
				end
			end
		end

		local lastThirdPerson = nil

		track(RunService.RenderStepped:Connect(function()
			if ElysianCursor.Visible then
				-- Keep mouse free for UI interaction and third-person camera rotation
				-- (Obsidian-style). Only correct LockCenter; do not fight other behaviors.
				if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
					UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				end
				local pos = UserInputService:GetMouseLocation()
				local half = ElysianCursor.AbsoluteSize * 0.5
				ElysianCursor.Position = UDim2.fromOffset(pos.X - half.X, pos.Y - half.Y)
				return
			end

			local cam = workspace.CurrentCamera
			local char = LocalPlayer.Character
			local head = char and char:FindFirstChild("Head")
			if not (cam and head) then return end

			local isThird = (cam.CFrame.Position - head.Position).Magnitude > 2
			if isThird == lastThirdPerson then return end
			lastThirdPerson = isThird

			if isThird then
				UserInputService.MouseIconEnabled = true
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			else
				UserInputService.MouseIconEnabled = false
				UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
			end
		end))
		local function isUIOpen()
			if not MasterContainer or not MasterContainer.Parent then return false end
			if not MasterContainer.Visible then return false end
			local bf = MasterContainer:FindFirstChild("BodyFrame")
			if bf and not bf.Visible then return false end
			return true
		end

		Library._UpdateCursorState = function()
			setCursorVisible(isUIOpen())
		end

		if MasterContainer then
			Library._UpdateCursorState()
			track(MasterContainer:GetPropertyChangedSignal("Visible"):Connect(function()
				Library._UpdateCursorState()
			end))
			local bf = MasterContainer:FindFirstChild("BodyFrame")
			if bf then
				track(bf:GetPropertyChangedSignal("Visible"):Connect(function()
					Library._UpdateCursorState()
				end))
			end
		end

		local _oldUnload = Library.Unload
		Library.Unload = function(self)
			if savedMouseIconEnabled ~= nil then
				UserInputService.MouseIconEnabled = savedMouseIconEnabled
				savedMouseIconEnabled = nil
			end
			if savedMouseBehavior ~= nil then
				UserInputService.MouseBehavior = savedMouseBehavior
				savedMouseBehavior = nil
			end
			pcall(function() CursorScreenGui:Destroy() end)
			if _oldUnload then _oldUnload(self) end
		end
	end

	-- Resize handle (bottom-right corner, move-diagonal-2)
	do
		if MasterContainer then
			local ResizeHandle = Create("TextButton", {
				Name = "ResizeHandle",
				Size = UDim2.fromOffset(22, 22),
				Position = UDim2.new(1, -24, 1, -24),
				BackgroundTransparency = 1,
				Text = "",
				Parent = MasterContainer,
				ZIndex = 20,
			})

			local resizeImg = Lucide("move-diagonal-2")
			if resizeImg ~= "" then
				local ResizeIcon = Create("ImageLabel", {
					Size = UDim2.fromOffset(16, 16),
					Position = UDim2.fromOffset(3, 3),
					BackgroundTransparency = 1,
					Image = resizeImg,
					Parent = ResizeHandle,
				})
				TrackIcon(ResizeIcon)
			else
				local ResizeTxt = Create("TextLabel", {
					Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
					Text = "⤡", TextSize = 14, Parent = ResizeHandle,
				})
				TrackText(ResizeTxt)
			end

			local resizing = false
			local resizeStart, startSize

			ResizeHandle.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch then
					resizing = true
					resizeStart = input.Position
					startSize = MasterContainer.Size
				end
			end)
			track(UserInputService.InputChanged:Connect(function(input)
				if resizing and (input.UserInputType == Enum.UserInputType.MouseMovement
					or input.UserInputType == Enum.UserInputType.Touch) then
					local delta = input.Position - resizeStart
					MasterContainer.Size = UDim2.new(
						startSize.X.Scale, math.max(420, startSize.X.Offset + delta.X),
						startSize.Y.Scale, math.max(200, startSize.Y.Offset + delta.Y)
					)
				end
			end))
			track(UserInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch then
					resizing = false
				end
			end))
		end
	end

	return Window, MasterContainer
end

return Library

<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>cy6vx tools</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Space+Grotesk:wght@400;500;700&display=swap">
<style>
*{box-sizing:border-box}
:root{
  --bg:#09090b; --bg-soft:#0f0f12; --card:#121214; --card-2:#17171a;
  --border:#232327; --border-soft:#1b1b1f;
  --text:#f2f2f3; --muted:#8b8b93; --muted-2:#5e5e66;
  --accent:#e9e9ea; --accent-dim:#c9c9cc;
  --radius:18px; --radius-sm:12px;
  --ease:cubic-bezier(.16,1,.3,1);
}
html{scroll-behavior:smooth}
body{
  margin:0;min-height:100vh;color:var(--text);
  font-family:'Space Grotesk',system-ui,sans-serif;
  background:
    radial-gradient(1100px 600px at 80% -10%, #1c1c20 0%, transparent 55%),
    radial-gradient(900px 500px at -10% 10%, #151517 0%, transparent 50%),
    var(--bg);
  opacity:0;animation:siteFadeIn .8s var(--ease) forwards;
  -webkit-font-smoothing:antialiased;
}
.wrap{max-width:860px;margin:0 auto;padding:0 24px 64px}

/* ---- Brand / header ---- */
.brand{display:flex;align-items:center;gap:14px;padding:32px 0 8px;font-weight:700;font-size:20px;letter-spacing:-.01em}
.brand img{width:40px;height:40px;object-fit:contain;border-radius:10px;transition:transform .35s var(--ease)}
.brand:hover img{transform:rotate(-6deg) scale(1.06)}

h1{margin:28px 0 8px;font-size:clamp(34px,6vw,58px);letter-spacing:-.03em;line-height:1.03;font-weight:700}
.subtitle{margin:0 0 36px;color:var(--muted);font-size:15px;max-width:52ch}

/* ---- Card container for the tool ---- */
.card{
  background:linear-gradient(180deg,var(--card),var(--card-2));
  border:1px solid var(--border);
  border-radius:var(--radius);
  padding:28px;
  box-shadow:0 1px 0 0 #ffffff08 inset, 0 20px 50px -24px #000000aa;
}
.field{margin-bottom:22px}
.field:last-child{margin-bottom:0}
label{display:flex;align-items:center;gap:8px;margin:0 0 10px;color:var(--muted);font-size:13px;font-weight:600;text-transform:uppercase;letter-spacing:.06em}

textarea{
  width:100%;height:220px;resize:vertical;
  border-radius:var(--radius-sm);
  border:1px solid var(--border-soft);
  background:var(--bg-soft);
  color:var(--text);padding:16px;
  font:13.5px/1.6 ui-monospace,SFMono-Regular,Consolas,monospace;
  transition:border-color .2s ease, box-shadow .2s ease, background .2s ease;
}
textarea::placeholder{color:var(--muted-2)}
textarea:focus{outline:none;border-color:#3a3a40;box-shadow:0 0 0 4px #ffffff0d;background:#101013}
#out{white-space:pre;overflow-x:auto;overflow-wrap:normal;word-break:normal}

/* ---- Buttons ---- */
.row{display:flex;gap:10px;flex-wrap:wrap;margin:22px 0 4px}
button{
  min-height:44px;padding:0 20px;border-radius:999px;
  font:600 14px 'Space Grotesk',system-ui,sans-serif;letter-spacing:.01em;
  cursor:pointer;border:1px solid var(--border-soft);
  background:#1a1a1d;color:var(--text);
  transition:transform .2s var(--ease), background .2s ease, border-color .2s ease, box-shadow .2s ease, opacity .2s ease;
}
button:hover:not(:disabled){background:#202023;border-color:#2c2c30;transform:translateY(-1px)}
button:active:not(:disabled){transform:translateY(0) scale(.97)}
button:disabled{opacity:.35;cursor:not-allowed}
button.solid{background:var(--accent);color:#0a0a0b;border-color:var(--accent)}
button.solid:hover:not(:disabled){background:var(--accent-dim);border-color:var(--accent-dim)}

#msg{color:var(--muted);min-height:20px;margin:18px 2px 0;font-size:13.5px;transition:opacity .2s ease}

/* ---- Entrance animation ---- */
@keyframes siteFadeIn{from{opacity:0;transform:translateY(8px)}to{opacity:1;transform:translateY(0)}}
@keyframes fadeUp{from{opacity:0;transform:translateY(12px)}to{opacity:1;transform:translateY(0)}}
@keyframes fadeIn{from{opacity:0}to{opacity:1}}
@keyframes spin{to{transform:rotate(360deg)}}
@keyframes pulseGlow{0%,100%{box-shadow:0 0 0 0 #ffffff14}50%{box-shadow:0 0 0 10px #ffffff00}}

.brand{animation:fadeUp .55s var(--ease) both}
h1{animation:fadeUp .55s var(--ease) .06s both}
.subtitle{animation:fadeUp .55s var(--ease) .1s both}
.card{animation:fadeUp .6s var(--ease) .16s both}

/* ---- Loading overlay ---- */
.overlay{position:fixed;inset:0;background:#000000cc;backdrop-filter:blur(8px);display:none;align-items:center;justify-content:center;z-index:50;animation:fadeIn .2s ease both}
.overlay.show{display:flex}
.panel{
  display:flex;flex-direction:column;align-items:center;gap:16px;
  padding:40px 48px;border:1px solid var(--border);border-radius:20px;
  background:var(--card);
  animation:pulseGlow 2.2s ease-in-out infinite, fadeUp .3s var(--ease) both;
}
.spinner{width:40px;height:40px;border-radius:50%;border:3px solid #28282c;border-top-color:var(--text);animation:spin .8s linear infinite}
.overlay-label{color:var(--muted);font-size:13.5px;letter-spacing:.02em}
</style>
</head>
<body>

<div class="overlay" id="overlay">
  <div class="panel">
    <div class="spinner"></div>
    <div class="overlay-label" id="overlayLabel">Working…</div>
  </div>
</div>
<div class="wrap">
  <div class="brand"><img src="data:image/png;base64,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" alt="">cy6vx tools</div>
  <h1>Luau Obfuscator</h1>
  <label for="inp">Script</label>
  <textarea id="inp" spellcheck="false" placeholder="Paste your Luau script here"></textarea>
  <div class="row">
    <button class="solid" id="ob">Obfuscate</button>
    <button id="de">Deobfuscate</button>
    <button id="cp">Copy output</button>
    <button id="cl">Clear</button>
  </div>
  <label for="out">Output</label>
  <textarea id="out" spellcheck="false" readonly wrap="off"></textarea>
  <p id="msg"></p>
</div>
<script>
const $ = id => document.getElementById(id);
const say = t => { $("msg").textContent = t; };
// ---- Universal Hub custom scheme ----
// Each byte goes through two independent rounds (different LCG key streams,
// opposite rotation directions, different salt formulas), then gets packed as
// a pair of characters from a 16-symbol alphabet (#$%&*+=@^~!?<>_.) instead of
// plain numbers. Chunks of that symbol string are split and shuffled, and a
// few unused "junk" functions are mixed in with the real decoder for noise.
const SYM = ["#","$","%","&","*","+","=","@","^","~","!","?","<",">","_","."];
const SYMIDX = Object.fromEntries(SYM.map((c, i) => [c, i]));
function byteToSym(b) { return SYM[(b >> 4) & 0xF] + SYM[b & 0xF]; }

function imul32(a, b) {
  a = a >>> 0; b = b >>> 0;
  const aHi = Math.floor(a / 65536), aLo = a % 65536;
  const bHi = Math.floor(b / 65536), bLo = b % 65536;
  const lo = aLo * bLo;
  const mid = (aHi * bLo + aLo * bHi) % 65536;
  return (mid * 65536 + lo) % 4294967296;
}
const nextState1 = state => (imul32(state, 1103515245) + 12345) % 4294967296;
const nextState2 = state => (imul32(state, 214013) + 2531011) % 4294967296;
const rotl8 = (b, n) => { n %= 8; return n === 0 ? b : ((b << n) | (b >>> (8 - n))) & 0xFF; };
const rotr8 = (b, n) => { n %= 8; return n === 0 ? b : ((b >>> n) | (b << (8 - n))) & 0xFF; };
const randInt = n => Math.floor(Math.random() * n);
function randName() {
  const c = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ";
  let s = c[randInt(52)];
  for (let i = 0; i < 6 + randInt(5); i++) s += (c + "0123456789_")[randInt(63)];
  return s;
}
function shuffled(arr) {
  const a = arr.slice();
  for (let i = a.length - 1; i > 0; i--) { const j = randInt(i + 1); [a[i], a[j]] = [a[j], a[i]]; }
  return a;
}
function junkFn() {
  const nm = randName(), a = randName(), b = randName(), c = randName();
  const ops = ["bxor", "band", "bor", "lshift", "rshift", "arshift"];
  const op1 = ops[randInt(ops.length)], op2 = ops[randInt(ops.length)];
  const k1 = randInt(255), k2 = randInt(7) + 1;
  return `local function ${nm}(${a},${b})\nlocal ${c}=bit32.${op1}(${a},${k1})\n${c}=bit32.${op2}(${c},${b})\nreturn bit32.bxor(${c},${k1}*${k2}%256)\nend`;
}

function obfuscate(src) {
  const bytes = Array.from(new TextEncoder().encode(src));
  const seedA = 1 + randInt(2147483646);
  const seedB = 1 + randInt(2147483646);
  let s1 = seedA, s2 = seedB;
  const enc = [];
  for (let i = 0; i < bytes.length; i++) {
    s1 = nextState1(s1); s2 = nextState2(s2);
    const key1 = s1 % 256, salt1 = (i * 97 + 53) % 256;
    let t = bytes[i] ^ key1;
    t = rotl8(t, (i % 7) + 1);
    t = t ^ salt1;
    const key2 = s2 % 256, salt2 = (i * 53 + 197) % 256;
    t = t ^ salt2;
    t = rotr8(t, (i % 5) + 1);
    t = t ^ key2;
    enc.push(t);
  }
  const groups = enc.length;
  const K = Math.min(Math.max(4, Math.ceil(groups / 12)), 10);
  const base = Math.floor(groups / K);
  const chunkGroups = [];
  let idx = 0;
  for (let c = 0; c < K; c++) {
    const count = c === K - 1 ? (groups - idx) : (base + (c < groups % K ? 1 : 0));
    let piece = "";
    for (let g = 0; g < count; g++) piece += byteToSym(enc[idx++]);
    chunkGroups.push(piece);
  }
  const order = shuffled(chunkGroups.map((_, i) => i));
  const chunks = order.map(i => chunkGroups[i]);

  const N = {};
  ["SEEDA","SEEDB","CHUNKS","ORDER","MAP","IMUL","NEXT1","NEXT2","ROTL","ROTR","OUT","I","DECODE","STATE1","STATE2","BYTE","J","RUN"]
    .forEach(k => N[k] = randName());
  const chunkLits = chunks.map(s => `"${s}"`).join(",");
  const orderLits = order.map(i => i + 1).join(",");
  const mapLits = SYM.map((c, i) => `["${c}"]=${i}`).join(",");
  const junk = Array.from({ length: 2 + randInt(3) }, junkFn).join("\n");

  const code = `local ${N.SEEDA}=${seedA}
local ${N.SEEDB}=${seedB}
local ${N.CHUNKS}={${chunkLits}}
local ${N.ORDER}={${orderLits}}
local ${N.MAP}={${mapLits}}
${junk}
local function ${N.IMUL}(a,b)
local aH=math.floor(a/65536)%65536 local aL=a%65536
local bH=math.floor(b/65536)%65536 local bL=b%65536
local mid=(aH*bL+aL*bH)%65536
return (mid*65536+aL*bL)%4294967296
end
local function ${N.NEXT1}(s)
return (${N.IMUL}(s,1103515245)+12345)%4294967296
end
local function ${N.NEXT2}(s)
return (${N.IMUL}(s,214013)+2531011)%4294967296
end
local function ${N.ROTL}(b,n)
n=n%8
if n==0 then return b end
return bit32.band(bit32.bor(bit32.lshift(b,n),bit32.rshift(b,8-n)),255)
end
local function ${N.ROTR}(b,n)
n=n%8
if n==0 then return b end
return bit32.band(bit32.bor(bit32.rshift(b,n),bit32.lshift(b,8-n)),255)
end
local ${N.OUT}={}
for ${N.I}=1,#${N.ORDER} do ${N.OUT}[${N.ORDER}[${N.I}]]=${N.CHUNKS}[${N.I}] end
local ${N.DECODE}=table.concat(${N.OUT})
local ${N.STATE1}=${N.SEEDA}
local ${N.STATE2}=${N.SEEDB}
local ${N.BYTE}={}
local ${N.J}=0
for ${N.I}=1,#${N.DECODE},2 do
${N.J}=${N.J}+1
local hi=${N.MAP}[string.sub(${N.DECODE},${N.I},${N.I})]
local lo=${N.MAP}[string.sub(${N.DECODE},${N.I}+1,${N.I}+1)]
local n=bit32.bor(bit32.lshift(hi,4),lo)
${N.STATE1}=${N.NEXT1}(${N.STATE1})
${N.STATE2}=${N.NEXT2}(${N.STATE2})
local key2=${N.STATE2}%256
local salt2=((${N.J}-1)*53+197)%256
local t=bit32.bxor(n,key2)
t=${N.ROTL}(t,(((${N.J}-1)%5)+1))
t=bit32.bxor(t,salt2)
local key1=${N.STATE1}%256
local salt1=((${N.J}-1)*97+53)%256
t=bit32.bxor(t,salt1)
t=${N.ROTR}(t,(((${N.J}-1)%7)+1))
${N.BYTE}[${N.J}]=string.char(bit32.bxor(t,key1))
end
local ${N.RUN}=(loadstring or load)(table.concat(${N.BYTE}))
return ${N.RUN}(...)`;
  // Collapse to a single line. Lua treats whitespace (not just newlines) as a
  // statement separator, so turning every newline into a single space keeps
  // the script's behavior identical while removing all line breaks.
  return code.replace(/\s*\n\s*/g, " ").trim();
}

function deobfuscate(code) {
  const nums = [...code.matchAll(/local \w+=(\d+) /g)].map(m => Number(m[1]));
  const chunksM = code.match(/local \w+=\{((?:"[^"]*",?)+)\}/);
  const orderM = code.match(/local \w+=\{([\d,]+)\}/);
  if (nums.length < 2 || !chunksM || !orderM) throw new Error("Not in this tool's format. It can only reverse scripts it obfuscated.");
  const [seedA, seedB] = nums;
  const chunks = (chunksM[1].match(/"[^"]*"/g) || []).map(s => s.slice(1, -1));
  const order = orderM[1].split(",").map(Number);
  const out = [];
  order.forEach((pos, i) => { out[pos - 1] = chunks[i]; });
  const decodeStr = out.join("");

  let s1 = seedA, s2 = seedB;
  const bytes = [];
  for (let j = 0, p = 0; p < decodeStr.length; p += 2, j++) {
    const hi = SYMIDX[decodeStr[p]], lo = SYMIDX[decodeStr[p + 1]];
    if (hi === undefined || lo === undefined) throw new Error("Not in this tool's format. It can only reverse scripts it obfuscated.");
    const n = (hi << 4) | lo;
    s1 = nextState1(s1); s2 = nextState2(s2);
    const key2 = s2 % 256, salt2 = (j * 53 + 197) % 256;
    let t = n ^ key2;
    t = rotl8(t, (j % 5) + 1);
    t = t ^ salt2;
    const key1 = s1 % 256, salt1 = (j * 97 + 53) % 256;
    t = t ^ salt1;
    t = rotr8(t, (j % 7) + 1);
    bytes.push(t ^ key1);
  }
  return new TextDecoder().decode(Uint8Array.from(bytes));
}


const overlay = $("overlay");
const overlayLabel = $("overlayLabel");
const allButtons = () => document.querySelectorAll("button");

// Simple spinner overlay instead of a fake multi-step loading sequence.
// `label` is shown next to the spinner; `stageLabels` (if passed as an array)
// just uses its first entry as the label, for easy drop-in compatibility.
function runStages(stageLabels, work, onDone, onError) {
  const label = Array.isArray(stageLabels) ? "Working…" : (stageLabels || "Working…");
  allButtons().forEach(b => b.disabled = true);
  overlayLabel.textContent = label;
  overlay.classList.add("show");

  setTimeout(() => {
    overlay.classList.remove("show");
    allButtons().forEach(b => b.disabled = false);
    try { onDone(); } catch (e) { if (onError) onError(e); }
  }, 350 + Math.random() * 250);
}

$("ob").onclick = () => {
  const s = $("inp").value;
  if (!s.trim()) return say("Paste a script first.");
  runStages(
    "Obfuscating…",
    null,
    () => { $("out").value = "-- This file was protected by ctools v1.2\n" + obfuscate(s); say("Obfuscated."); }
  );
};
$("de").onclick = () => {
  const s = $("inp").value;
  if (!s.trim()) return say("Paste a script first.");
  runStages(
    "Deobfuscating…",
    null,
    () => { $("out").value = deobfuscate(s); say("Deobfuscated."); },
    (e) => say(e.message)
  );
};
$("cp").onclick = async () => {
  const o = $("out"); if (!o.value) return say("Nothing to copy.");
  try { await navigator.clipboard.writeText(o.value); say("Copied."); }
  catch (e) { o.select(); document.execCommand("copy"); say("Copied."); }
};
$("cl").onclick = () => { $("inp").value = ""; $("out").value = ""; say(""); };
</script>
</body>
</html>
