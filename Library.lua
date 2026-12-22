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

-- Embedded Lucide icons (rbxassetid) — no external loadstring
local LucideAssets = {
	["lucide-bell"] = "rbxassetid://10709775704",
	["lucide-bell-ring"] = "rbxassetid://10709775560",
	["lucide-box"] = "rbxassetid://10709782497",
	["lucide-check"] = "rbxassetid://10709790644",
	["lucide-check-square"] = "rbxassetid://10709790537",
	["lucide-chevron-down"] = "rbxassetid://10709790948",
	["lucide-chevron-up"] = "rbxassetid://10709791523",
	["lucide-external-link"] = "rbxassetid://10723346684",
	["lucide-eye"] = "rbxassetid://10723346959",
	["lucide-home"] = "rbxassetid://10723407389",
	["lucide-maximize"] = "rbxassetid://10734886735",
	["lucide-minus"] = "rbxassetid://10734896206",
	["lucide-move-diagonal-2"] = "rbxassetid://10734898934",
	["lucide-search"] = "rbxassetid://10734943674",
	["lucide-settings"] = "rbxassetid://10734950309",
	["lucide-snowflake"] = "rbxassetid://10734964600",
	["lucide-x"] = "rbxassetid://10747384394",
	["lucide-user"] = "rbxassetid://10747373176",
}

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
		Main = Color3.fromRGB(10, 10, 14),
		TopBar = Color3.fromRGB(14, 14, 20),
		Card = Color3.fromRGB(16, 16, 22),
		Element = Color3.fromRGB(24, 24, 32),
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

-- Hover zoom (icon only) + click pulse for interactive icons
local function AttachIconHoverPulse(iconLabel, button)
	if not iconLabel then return end
	local baseSize = iconLabel.Size
	local basePos = iconLabel.Position
	local function zoom(factor)
		local w = baseSize.X.Offset * factor
		local h = baseSize.Y.Offset * factor
		local dx = (baseSize.X.Offset - w) * 0.5
		local dy = (baseSize.Y.Offset - h) * 0.5
		TweenService:Create(iconLabel, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(w, h),
			Position = UDim2.new(basePos.X.Scale, basePos.X.Offset + dx, basePos.Y.Scale, basePos.Y.Offset + dy),
		}):Play()
	end
	local host = button or iconLabel
	host.MouseEnter:Connect(function() zoom(1.22) end)
	host.MouseLeave:Connect(function() zoom(1) end)
	if button and button:IsA("GuiButton") then
		button.MouseButton1Click:Connect(function()
			zoom(1.35)
			task.delay(0.1, function()
				if iconLabel and iconLabel.Parent then zoom(1.22) end
			end)
			task.delay(0.2, function()
				if iconLabel and iconLabel.Parent then
					-- leave hover state to MouseLeave; if still hovering stay slightly larger
				end
			end)
		end)
	end
end
Library._AttachIconHoverPulse = AttachIconHoverPulse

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

	-- Screen blur while UI is open
	local Lighting = game:GetService("Lighting")
	local UiBlur = Instance.new("BlurEffect")
	UiBlur.Name = "ElysianUIBlur"
	UiBlur.Size = 0
	UiBlur.Enabled = true
	UiBlur.Parent = Lighting
	Library._UiBlur = UiBlur
	local function setBlurEnabled(on)
		if not UiBlur or not UiBlur.Parent then return end
		local target = on and 18 or 0
		TweenService:Create(UiBlur, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = target }):Play()
	end
	Library._SetBlurEnabled = setBlurEnabled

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
	-- Title is not a button; mild hover only
	TitleOverlay.MouseEnter:Connect(function()
		TweenService:Create(TitleIcon, TweenInfo.new(0.12), { Size = UDim2.fromOffset(26, 26), Position = UDim2.new(0, 10, 0.5, -13) }):Play()
	end)
	TitleOverlay.MouseLeave:Connect(function()
		TweenService:Create(TitleIcon, TweenInfo.new(0.12), { Size = UDim2.fromOffset(22, 22), Position = UDim2.new(0, 12, 0.5, -11) }):Play()
	end)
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
		AttachIconHoverPulse(BellIcon, BellBtn)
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
		AttachIconHoverPulse(MinusIcon, CloseBtn)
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

	-- Notification Logs panel (full-width groupbox style with search + clear)
	local LogPanelOpen = false
	local LogPanel = Create("Frame", {
		Name = "NotificationLogPanel",
		Size = UDim2.fromOffset(420, 460),
		Position = UDim2.new(1, -440, 0, 56),
		AnchorPoint = Vector2.new(0, 0),
		BackgroundColor3 = Library.Theme.Main,
		BackgroundTransparency = 0.28,
		Visible = false,
		ZIndex = 250,
		Parent = ScreenGui,
	})
	Corner(LogPanel, 12)
	DualStroke(LogPanel, 0.4, 0.65)
	TrackGlassBg(LogPanel)

	local LogHeader = Create("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = Library.Theme.Main,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 251,
		Parent = LogPanel,
	})
	Corner(LogHeader, 12)
	Create("Frame", {
		Size = UDim2.new(1, 0, 0, 12),
		Position = UDim2.new(0, 0, 1, -12),
		BackgroundColor3 = Library.Theme.Main,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 251,
		Parent = LogHeader,
	})
	TrackGlassBg(LogHeader)

	local LogTitle = Create("TextLabel", {
		Size = UDim2.new(1, -48, 1, 0),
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

	-- Drag by header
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

	-- Main content groupbox area (fills body)
	local LogBody = Create("Frame", {
		Size = UDim2.new(1, -16, 1, -96),
		Position = UDim2.fromOffset(8, 44),
		BackgroundColor3 = Library.Theme.Card,
		BackgroundTransparency = 0.28,
		ZIndex = 251,
		Parent = LogPanel,
	})
	Corner(LogBody, 10)
	DualStroke(LogBody, 0.5, 0.7)
	TrackGroupboxBg(LogBody)

	local LogScroll = Create("ScrollingFrame", {
		Size = UDim2.new(1, -12, 1, -12),
		Position = UDim2.fromOffset(6, 6),
		BackgroundTransparency = 1,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Library.Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BorderSizePixel = 0,
		ZIndex = 252,
		Parent = LogBody,
	})
	Create("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = LogScroll,
	})
	Create("UIPadding", {
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 4),
		Parent = LogScroll,
	})

	-- Bottom bar: Search + Clear All (inside panel, matching reference)
	local LogBottom = Create("Frame", {
		Size = UDim2.new(1, -16, 0, 36),
		Position = UDim2.new(0, 8, 1, -44),
		BackgroundTransparency = 1,
		ZIndex = 252,
		Parent = LogPanel,
	})

	local SearchBox = Create("TextBox", {
		Size = UDim2.new(1, -100, 1, 0),
		Position = UDim2.fromOffset(0, 0),
		BackgroundColor3 = Library.Theme.Element,
		BackgroundTransparency = 0.25,
		Text = "",
		PlaceholderText = "Search...",
		PlaceholderColor3 = Library.Theme.SubText,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		ZIndex = 253,
		Parent = LogBottom,
	})
	Corner(SearchBox, 8)
	Stroke(SearchBox, 0.6)
	TrackText(SearchBox)
	Create("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		Parent = SearchBox,
	})

	local LogClearBtn = Create("TextButton", {
		Size = UDim2.fromOffset(88, 36),
		Position = UDim2.new(1, -88, 0, 0),
		BackgroundColor3 = Library.Theme.Element,
		BackgroundTransparency = 0.25,
		Text = "Clear All",
		TextSize = 13,
		ZIndex = 253,
		Parent = LogBottom,
	})
	Corner(LogClearBtn, 8)
	Stroke(LogClearBtn, 0.6)
	TrackText(LogClearBtn)

	local currentSearch = ""

	local function rebuildNotificationLog()
		for _, child in ipairs(LogScroll:GetChildren()) do
			if child:IsA("Frame") then child:Destroy() end
		end
		local list = Library.NotificationLog or {}
		local query = string.lower(currentSearch or "")
		for i = #list, 1, -1 do
			local entry = list[i]
			local text = tostring(entry.Text or "")
			local title = tostring(entry.Title or "")
			local timeStr = tostring(entry.Time or "")
			local matches = true
			if query ~= "" then
				local hay = string.lower(title .. " " .. text .. " " .. timeStr)
				if not string.find(hay, query, 1, true) then
					matches = false
				end
			end
			if not matches then
				-- skip non-matching entry
			else
			local row = Create("Frame", {
				Size = UDim2.new(1, -4, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Library.Theme.Element,
				BackgroundTransparency = 0.35,
				LayoutOrder = (#list - i + 1),
				ZIndex = 253,
				Parent = LogScroll,
			})
			Corner(row, 8)
			Stroke(row, 0.65)
			Create("UIPadding", {
				PaddingTop = UDim.new(0, 10),
				PaddingBottom = UDim.new(0, 10),
				PaddingLeft = UDim.new(0, 12),
				PaddingRight = UDim.new(0, 12),
				Parent = row,
			})
			-- Title row with check + time
			local topRow = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 16),
				BackgroundTransparency = 1,
				ZIndex = 254,
				Parent = row,
			})
			local checkLbl = Create("TextLabel", {
				Size = UDim2.fromOffset(16, 16),
				BackgroundTransparency = 1,
				Text = "✓",
				TextSize = 13,
				TextColor3 = Library.Theme.Accent,
				ZIndex = 254,
				Parent = topRow,
			})
			TrackText(checkLbl)
			checkLbl.TextColor3 = Library.Theme.Accent
			local titleLbl = Create("TextLabel", {
				Size = UDim2.new(1, -60, 1, 0),
				Position = UDim2.fromOffset(18, 0),
				BackgroundTransparency = 1,
				Text = (title ~= "" and title ~= "Elysian") and title or "Notification",
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				Font = Enum.Font.GothamBold,
				ZIndex = 254,
				Parent = topRow,
			})
			TrackText(titleLbl)
			local timeLbl = Create("TextLabel", {
				Size = UDim2.fromOffset(50, 16),
				Position = UDim2.new(1, -50, 0, 0),
				BackgroundTransparency = 1,
				Text = timeStr,
				TextSize = 11,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = Library.Theme.SubText,
				ZIndex = 254,
				Parent = topRow,
			})
			TrackText(timeLbl)
			timeLbl.TextColor3 = Library.Theme.SubText
			local msgLbl = Create("TextLabel", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Position = UDim2.fromOffset(0, 18),
				BackgroundTransparency = 1,
				Text = text,
				TextSize = 12,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				RichText = true,
				ZIndex = 254,
				Parent = row,
			})
			TrackText(msgLbl)
			end
		end
	end

	SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
		currentSearch = SearchBox.Text or ""
		rebuildNotificationLog()
	end)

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
		table.insert(Library.NotificationLog, { Time = t, Text = text, Title = tostring(title or "") })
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
		BackgroundColor3 = Library.Theme.Main, BackgroundTransparency = 0.32,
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

	-- Footer removed

	local ContentHolder = Create("Frame", {
		Size = UDim2.new(1, -20, 1, -16), Position = UDim2.fromOffset(10, 10),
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

		if Library._PushNotificationLog then
			pcall(Library._PushNotificationLog, title, content)
		end

		local cardHeight = 62

		local Card = Create("Frame", {
			Size = UDim2.new(1, 0, 0, cardHeight),
			Position = UDim2.fromOffset(310, 0),
			BackgroundColor3 = Library.Theme.TopBar,
			BackgroundTransparency = 0.12,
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
			Size = UDim2.new(1, -contentX - 12, 0, 18),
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

		-- Progress bar: shrinks from both sides toward the middle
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
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 0),
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundColor3 = Library.Theme.Accent,
			BorderSizePixel = 0,
			Parent = BarBg,
		})
		Corner(BarFill, 2)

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
		local timerConn
		timerConn = RunService.Heartbeat:Connect(function()
			if Library.Unloaded or not Card or not Card.Parent then
				if timerConn then timerConn:Disconnect() end
				return
			end
			local elapsed = tick() - startT
			local pct = math.clamp(1 - (elapsed / dur), 0, 1)
			BarFill.Size = UDim2.new(pct, 0, 1, 0)
			if pct <= 0 then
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
		if Library._UiBlur then
			pcall(function() Library._UiBlur:Destroy() end)
			Library._UiBlur = nil
		end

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
			if Library._SetBlurEnabled then
				Library._SetBlurEnabled(MasterContainer.Visible)
			end
		end
	end
	function Library:ToggleUI()
		if MasterContainer and MasterContainer.Parent then
			MasterContainer.Visible = not MasterContainer.Visible
			if Library._SetBlurEnabled then
				Library._SetBlurEnabled(MasterContainer.Visible)
			end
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
					-- Checkbox indicator (Vector3 / professional style)
					local CheckBox = Create("Frame", {
						Size = UDim2.fromOffset(16, 16),
						Position = UDim2.fromOffset(8, 6),
						BackgroundColor3 = Library.Theme.Card,
						BackgroundTransparency = 0.2,
						BorderSizePixel = 0,
						Parent = Item,
					})
					Corner(CheckBox, 3)
					Stroke(CheckBox, 0.5)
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
					local function refreshCheck()
						local selected = DropObj.Value == v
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
					refreshCheck()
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
			BackgroundTransparency = 0.28,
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
			Size = UDim2.new(1, -72, 1, 0),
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

		-- Collapse chevron (Obsidian-style)
		local CollapseBtn = Create("TextButton", {
			Size = UDim2.fromOffset(22, 22),
			Position = UDim2.new(1, -46, 0, 0),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 4,
			Parent = Header,
		})
		local ChevronIcon = Create("ImageLabel", {
			Size = UDim2.fromOffset(14, 14),
			Position = UDim2.fromOffset(4, 4),
			BackgroundTransparency = 1,
			Image = Lucide("chevron-down"),
			ZIndex = 4,
			Parent = CollapseBtn,
		})
		TrackIcon(ChevronIcon)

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

		-- Collapse state
		local collapsed = false
		local contentChildren = {}
		local function setCollapsed(state)
			collapsed = state and true or false
			local targetImg = collapsed and Lucide("chevron-up") or Lucide("chevron-down")
			if targetImg ~= "" then
				TweenService:Create(ChevronIcon, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Rotation = collapsed and 180 or 0,
				}):Play()
				-- also swap image for clarity
				task.delay(0.05, function()
					if ChevronIcon and ChevronIcon.Parent then
						ChevronIcon.Image = targetImg
						ChevronIcon.Rotation = 0
					end
				end)
			end
			for _, child in ipairs(Box:GetChildren()) do
				if child ~= Header and not child:IsA("UIPadding") and not child:IsA("UIListLayout") and not child:IsA("UICorner") and not child:IsA("UIStroke") then
					child.Visible = not collapsed
				end
			end
			if collapsed then
				Box.AutomaticSize = Enum.AutomaticSize.None
				Box.Size = UDim2.new(1, -2, 0, 42)
			else
				Box.AutomaticSize = Enum.AutomaticSize.Y
				Box.Size = UDim2.new(1, -2, 0, 0)
			end
		end
		CollapseBtn.MouseButton1Click:Connect(function()
			pcall(function()
				if Library._PlayClickSound then Library._PlayClickSound() end
			end)
			setCollapsed(not collapsed)
		end)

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
		AttachIconHoverPulse(Icon, TabBtn)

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
	if Library._SetBlurEnabled then
		Library._SetBlurEnabled(true)
	end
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
			local open = isUIOpen()
			setCursorVisible(open)
			if Library._SetBlurEnabled then
				Library._SetBlurEnabled(open)
			end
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

