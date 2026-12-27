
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
getgenv().EnableLogs = getgenv().EnableLogs ~= false 

local setclipboard = setclipboard or (getgenv and getgenv().setclipboard)
local getclipboard = getclipboard or (getgenv and getgenv().getclipboard)

local function missing(t, f, fallback)
	if type(f) == t then return f end
	return fallback
end
local cloneref = missing("function", cloneref, function(...) return ... end)
local gethui = missing("function", gethui or get_hidden_gui, nil)

local LOAD_START_TIME = tick()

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
	BorderLines = {},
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
Library.IconCorners = Library.IconCorners or {}

-- 0 = square, 25 = fully round (scale 0.5)
local function IconRadius(radius)
	return UDim.new(math.clamp(radius, 0, 25) / 50, 0)
end

local function Corner(parent, radius, trackAs)
	local c = Create("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = parent })
	
	if trackAs == "window" then
		table.insert(Library.WindowCorners, c)
	elseif trackAs == "icon" then
		c.CornerRadius = IconRadius(Library.CornerRadius or 15)
		table.insert(Library.IconCorners, c)
	elseif trackAs == "element" then
		table.insert(Library.ElementCorners, c)
	end
	return c
end

function Library:ApplyCornerRadius(radius)
	radius = math.clamp(tonumber(radius) or 8, 0, 25)
	self.CornerRadius = radius
	for _, corner in ipairs(self.WindowCorners or {}) do
		if corner and corner.Parent then
			corner.CornerRadius = UDim.new(0, radius)
		end
	end
	for _, corner in ipairs(self.IconCorners or {}) do
		if corner and corner.Parent then
			corner.CornerRadius = IconRadius(radius)
		end
	end
	local elemR = math.max(0, math.floor(radius * 0.55 + 0.5))
	if radius == 0 then elemR = 0 end
	for _, corner in ipairs(self.ElementCorners or {}) do
		if corner and corner.Parent then
			corner.CornerRadius = UDim.new(0, elemR)
		end
	end
end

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
	
	for _, img in ipairs(Library.TabIcons or {}) do
		if img and img.Parent then img.ImageColor3 = Library.Theme.Accent end
	end
	for _, d in ipairs(Library.DividerFrames or {}) do
		if d and d.Parent then d.BackgroundColor3 = Library.Theme.Accent end
	end
end

local function ApplyOutline()
	for _, s in ipairs(Library.OutlineStrokes) do
		if s and s.Parent and s:IsA("UIStroke") then
			s.Color = Library.Theme.Border
		end
	end
	for _, f in ipairs(Library.BorderLines or {}) do
		if f and f.Parent then
			-- Groupbox header underlines stay slightly darker than outline
			local darker = Library.Theme.Border
			if f:GetAttribute("ElysianDarkBorder") then
				local h, s, v = darker:ToHSV()
				darker = Color3.fromHSV(h, s, math.clamp(v * 0.55, 0, 1))
			end
			f.BackgroundColor3 = darker
		end
	end
end

local function ApplySeparators()
	for _, sep in ipairs(Library.SeparatorLabels or {}) do
		if sep and sep.Parent then
			if sep:IsA("TextLabel") then
				sep.TextColor3 = Library.Theme.Element
			elseif sep:IsA("GuiObject") then
				sep.BackgroundColor3 = Library.Theme.Border
			end
		end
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
	for _, f in ipairs(Library.GroupboxHeaders or {}) do
		if f and f.Parent then f.BackgroundColor3 = Library.Theme.Element end
	end
	if ApplySeparators then ApplySeparators() end
end

local function TrackGroupboxHeader(frame)
	Library.GroupboxHeaders = Library.GroupboxHeaders or {}
	table.insert(Library.GroupboxHeaders, frame)
	frame.BackgroundColor3 = Library.Theme.Element
	return frame
end

local function ApplyFontColor()
	for _, t in ipairs(Library.TextObjects) do
		if t and t.Parent then t.TextColor3 = Library.Theme.Text end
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

	-- Apply only flags that exist in the current library version.
	-- Skip unknown / removed values so older configs do not error.
	local options = getgenv().Options or {}
	local toggles = getgenv().Toggles or {}

	for flag, val in pairs(data.Options or {}) do
		local opt = options[flag]
		if type(opt) == "table" and type(opt.SetValue) == "function" then
			pcall(function()
				if type(val) == "table" and val._type == "Color3" then
					opt:SetValue(Color3.new(val.R or 1, val.G or 1, val.B or 1))
				elseif type(val) == "table" and val._type == "Enum" and val.Name then
					local enum = Enum.KeyCode[val.Name] or Enum.Font[val.Name]
					if enum then opt:SetValue(enum) end
				else
					opt:SetValue(val)
				end
			end)
		end
	end

	for flag, val in pairs(data.Toggles or {}) do
		local tog = toggles[flag]
		if type(tog) == "table" and type(tog.SetValue) == "function" then
			pcall(function()
				tog:SetValue(val and true or false)
			end)
		end
	end

	self:Notify("Config loaded: " .. name, 2)
end

function Library:CreateWindow(Config)
	Config = Config or {}
	local TitleText = Config.Title or "Elysian"
	self.ToggleKey = Config.ToggleKeybind or Enum.KeyCode.RightControl

	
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

	
	local LibraryBlur = Lighting:FindFirstChild("ElysianBlur")
	if LibraryBlur then LibraryBlur:Destroy() end
	LibraryBlur = Instance.new("BlurEffect")
	LibraryBlur.Name = "ElysianBlur"
	LibraryBlur.Size = 0
	LibraryBlur.Parent = Lighting
	Library._BlurEffect = LibraryBlur
	
	TweenService:Create(LibraryBlur, TweenInfo.new(0.25, Enum.EasingStyle.Linear), { Size = 12 }):Play()

	pcall(function()
		if syn and syn.protect_gui then syn.protect_gui(ScreenGui) end
	end)

	local MasterContainer = Create("Frame", {
		Name = "MasterContainer", Size = UDim2.fromOffset(680, 520),
		Position = UDim2.new(0.5, -340, 0.5, -260), BackgroundTransparency = 1, Parent = ScreenGui,
	})

	
	local TopBar = Create("Frame", {
		Name = "TopBar", Size = UDim2.new(1, 0, 0, 56),
		BackgroundTransparency = 1,
		BorderSizePixel = 0, Parent = MasterContainer,
	})
	Library.WindowCorners = Library.WindowCorners or {}

	
	local TitleOverlay = Create("Frame", {
		Name = "TitleOverlay",
		Size = UDim2.fromOffset(142, 42),
		Position = UDim2.new(0, 0, 0.5, -21),
		BackgroundColor3 = Library.Theme.Element,
		BackgroundTransparency = 0.28,
		BorderSizePixel = 0,
		ZIndex = 20,
		Parent = TopBar,
	})
	local TitleOverlayCorner = Corner(TitleOverlay, 10, "icon")
	DualStroke(TitleOverlay, 0.4, 0.65)
	TrackElementBg(TitleOverlay)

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

	-- Thin vertical wall lines (not blocky "|") — tabs clip/fade past them
	local SepLeft = Create("Frame", {
		Name = "SepLeft",
		Size = UDim2.fromOffset(1, 22),
		Position = UDim2.new(0, 148, 0.5, -11),
		BackgroundColor3 = Library.Theme.Border,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 25,
		Parent = TopBar,
	})
	Library.SeparatorLabels = Library.SeparatorLabels or {}
	table.insert(Library.SeparatorLabels, SepLeft)

	local TabButtonsHolder = Create("ScrollingFrame", {
		Name = "TabButtonsHolder",
		Size = UDim2.new(1, -262, 0, 48),
		Position = UDim2.new(0, 152, 0.5, -24),
		BackgroundTransparency = 1,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 2,
		Parent = TopBar,
	})
	local TabListLayout = Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 10),
		VerticalAlignment = Enum.VerticalAlignment.Center,
		HorizontalAlignment = Enum.HorizontalAlignment.Left,
		Parent = TabButtonsHolder,
	})
	Create("UIPadding", {
		PaddingLeft = UDim.new(0, 4),
		PaddingRight = UDim.new(0, 4),
		Parent = TabButtonsHolder,
	})

	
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
	table.insert(Library.DividerFrames, TabScrollBarThumb) 

	local _tabScrollScheduled = false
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
	local function scheduleTabScrollBar()
		if _tabScrollScheduled then return end
		_tabScrollScheduled = true
		task.defer(function()
			_tabScrollScheduled = false
			updateTabScrollBar()
		end)
	end
	TabButtonsHolder:GetPropertyChangedSignal("CanvasPosition"):Connect(updateTabScrollBar)
	TabButtonsHolder:GetPropertyChangedSignal("CanvasSize"):Connect(scheduleTabScrollBar)
	TabButtonsHolder:GetPropertyChangedSignal("AbsoluteSize"):Connect(scheduleTabScrollBar)
	task.defer(updateTabScrollBar)

	
	local SepRight = Create("Frame", {
		Name = "SepRight",
		Size = UDim2.fromOffset(1, 22),
		Position = UDim2.new(1, -108, 0.5, -11),
		BackgroundColor3 = Library.Theme.Border,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 25,
		Parent = TopBar,
	})
	Library.SeparatorLabels = Library.SeparatorLabels or {}
	table.insert(Library.SeparatorLabels, SepRight)

	-- Edge fade masks so icons smoothly disappear when scrolling past the wall lines
	local function makeTabEdgeFade(name, side)
		local fade = Create("Frame", {
			Name = name,
			Size = UDim2.new(0, 14, 1, 0),
			Position = side == "left" and UDim2.fromOffset(0, 0) or UDim2.new(1, -14, 0, 0),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 12,
			Parent = TabButtonsHolder,
		})
		local grad = Create("UIGradient", {
			Rotation = side == "left" and 0 or 180,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.55, 0.55),
				NumberSequenceKeypoint.new(1, 1),
			}),
			Parent = fade,
		})
		-- Soft dark veil that only shows while content is under the edge
		fade.BackgroundTransparency = 0.55
		fade.BackgroundColor3 = Library.Theme.Main
		table.insert(Library.GlassBackgrounds, fade)
		return fade
	end
	makeTabEdgeFade("LeftTabFade", "left")
	makeTabEdgeFade("RightTabFade", "right")

	-- Cover strips keep title / right controls above the tab strip
	local LeftTabCover = Create("Frame", {
		Name = "LeftTabCover",
		Size = UDim2.fromOffset(152, 56),
		Position = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 15,
		ClipsDescendants = false,
		Parent = TopBar,
	})
	local RightTabCover = Create("Frame", {
		Name = "RightTabCover",
		Size = UDim2.new(0, 110, 1, 0),
		Position = UDim2.new(1, -110, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 15,
		Parent = TopBar,
	})
	-- Raise right-side glass buttons above tab strip
	local function makeGlassBtn(parent, xOffset)
		local btn = Create("TextButton", {
			Size = UDim2.fromOffset(42, 42),
			Position = UDim2.new(1, xOffset, 0.5, -21),
			BackgroundColor3 = Library.Theme.Element,
			BackgroundTransparency = 0.28,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 20,
			Parent = parent,
		})
		local btnCorner = Corner(btn, 10, "icon")
		DualStroke(btn, 0.4, 0.65)
		TrackElementBg(btn)
		return btn
	end

	
	local TOP_ICON_BASE, TOP_ICON_ZOOM = 22, 26
	local function topIconPos(sz)
		local pad = math.floor((42 - sz) / 2)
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
			Text = "ðŸ””", TextSize = 14, Parent = BellBtn,
		})
		TrackText(BellTxt)
	end
	wireTopIcon(BellBtn, BellIcon, function()
		return Library._IsLogViewerOpen and Library._IsLogViewerOpen()
	end)

	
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
			Text = "âˆ’", TextSize = 16, Parent = CloseBtn,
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
			MinusTxt.Text = minimized and "â–¼" or "âˆ’"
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

	
	TabButtonsHolder.Size = UDim2.new(1, -262, 0, 48)

	local BodyFrame = Create("Frame", {
		Name = "BodyFrame", Size = UDim2.new(1, 0, 1, -62), Position = UDim2.fromOffset(0, 62),
		BackgroundColor3 = Library.Theme.Main, BackgroundTransparency = 0.45,
		BorderSizePixel = 0, ClipsDescendants = true, Parent = MasterContainer,
	})
	local BodyFrameCorner = Corner(BodyFrame, Library.CornerRadius or 15, "window")
	DualStroke(BodyFrame, 0.4, 0.65)
	TrackGlassBg(BodyFrame)

	Library.CornerRadius = Library.CornerRadius or 15
	Library:ApplyCornerRadius(Library.CornerRadius)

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

	
	local NotifyBox = Create("Frame", {
		Size = UDim2.new(1, 0, 1, -36),
		Position = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 11,
		Parent = NotifyViewerFrame,
	})

	local NotifyHeader = Create("Frame", {
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = Library.Theme.Element,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 12,
		Parent = NotifyBox,
	})
	TrackGroupboxHeader(NotifyHeader)
	local NotifyHeaderLine = Create("Frame", {
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, -1),
		BackgroundColor3 = Library.Theme.Border,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		ZIndex = 13,
		Parent = NotifyHeader,
	})
	table.insert(Library.BorderLines, NotifyHeaderLine)
	local NotifyTitleIcon = Create("ImageLabel", {
		Size = UDim2.fromOffset(16, 16),
		Position = UDim2.fromOffset(12, 8),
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
		Size = UDim2.new(1, -16, 1, -44),
		Position = UDim2.fromOffset(8, 36),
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
		Size = UDim2.new(1, 0, 0, 36),
		Position = UDim2.new(0, 0, 1, -36),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 12,
		Parent = NotifyViewerFrame,
	})
	local SearchBox = Create("TextBox", {
		Size = UDim2.new(1, -108, 1, 0),
		Position = UDim2.fromOffset(0, 0),
		BackgroundColor3 = Library.Theme.Main,
		BackgroundTransparency = 0.55,
		Text = "",
		PlaceholderText = "Search...",
		TextSize = 13,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		BorderSizePixel = 0,
		ZIndex = 13,
		Parent = SearchRow,
	})
	Corner(SearchBox, 6, "element")
	Stroke(SearchBox, 0.45)
	TrackText(SearchBox)
	table.insert(Library.GlassBackgrounds, SearchBox)
	Create("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		Parent = SearchBox,
	})

	local ClearAllBtn = Create("TextButton", {
		Size = UDim2.fromOffset(96, 36),
		Position = UDim2.new(1, -96, 0, 0),
		BackgroundColor3 = Library.Theme.Main,
		BackgroundTransparency = 0.55,
		Text = "Clear All",
		TextSize = 13,
		AutoButtonColor = false,
		BorderSizePixel = 0,
		ZIndex = 13,
		Parent = SearchRow,
	})
	Corner(ClearAllBtn, 6, "element")
	Stroke(ClearAllBtn, 0.45)
	TrackText(ClearAllBtn)
	table.insert(Library.GlassBackgrounds, ClearAllBtn)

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
				
			else
				local row = Create("Frame", {
					Size = UDim2.new(1, -4, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundColor3 = Library.Theme.Main,
					BackgroundTransparency = 0.55,
					LayoutOrder = (#list - i + 1),
					ZIndex = 13,
					Parent = NotifyScroll,
				})
				Corner(row, 8)
				Stroke(row, 0.55)
				table.insert(Library.GlassBackgrounds, row)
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
			TweenService:Create(BellBtn, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {
				BackgroundTransparency = 0.12,
			}):Play()
			if BellIcon then
				TweenService:Create(BellIcon, TweenInfo.new(0.15), {
					Size = UDim2.fromOffset(TOP_ICON_ZOOM, TOP_ICON_ZOOM),
					Position = topIconPos(TOP_ICON_ZOOM),
				}):Play()
			end
		else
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
			TweenService:Create(BellBtn, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {
				BackgroundTransparency = 0.28,
			}):Play()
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
		-- Match tab active visual: tighter glass when notification viewer is open
		TweenService:Create(BellBtn, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {
			BackgroundTransparency = willOpen and 0.12 or 0.28,
		}):Play()
		setLogViewerVisible(willOpen)
	end)

	Library._PushNotificationLog = function(title, contentText)
		local t = os.date("%H:%M:%S")
		local text = tostring(contentText or "")
		if title and tostring(title) ~= "" and tostring(title) ~= "Elysian" then
			text = tostring(title) .. " Â· " .. text
		end
		table.insert(Library.NotificationLog, { Time = t, Text = text, Title = tostring(title or "") })
		while #Library.NotificationLog > 100 do
			table.remove(Library.NotificationLog, 1)
		end
		if LogViewerOpen then rebuildNotificationLog(SearchBox.Text) end
	end
	Library._SetLogViewerVisible = setLogViewerVisible
	Library._IsLogViewerOpen = function() return LogViewerOpen end
	

	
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

		
		pcall(function()
			local textChatService = game:GetService("TextChatService")
			local channels = textChatService:FindFirstChild("TextChannels")
			local channel = channels and (channels:FindFirstChild("RBXGeneral") or channels:FindFirstChildWhichIsA("TextChannel"))
			if channel and channel.DisplaySystemMessage then
				channel:DisplaySystemMessage(text)
				sent = true
			end
		end)

		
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

			local Check = Create("ImageLabel", {
				Size = UDim2.fromOffset(14, 14),
				Position = UDim2.fromOffset(3, 3),
				BackgroundTransparency = 1,
				Image = Lucide("check"),
				ImageTransparency = 1,
				ScaleType = Enum.ScaleType.Fit,
				Parent = Btn,
			})
			TrackIcon(Check)

			local function updateVisual()
				if ToggleObj.Value then
					Btn.BackgroundColor3 = Library.Theme.Accent
					Btn.BackgroundTransparency = 0.05
					Check.ImageTransparency = 0
					Check.ImageColor3 = Library.Theme.Text
				else
					Btn.BackgroundColor3 = Library.Theme.Card
					Btn.BackgroundTransparency = 0.25
					Check.ImageTransparency = 1
				end
			end

			function ToggleObj:SetValue(v)
				self.Value = v and true or false
				updateVisual()
				if Opts.Callback then Opts.Callback(self.Value) end
			end

			
			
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
			Corner(Box, 6, "element") Stroke(Box, 0.7) TrackText(Box)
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
					BackgroundTransparency = 1, Text = "â–¼", TextSize = 12, Parent = Btn,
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
					local CheckMark = Create("ImageLabel", {
						Size = UDim2.fromOffset(12, 12),
						Position = UDim2.fromOffset(2, 2),
						BackgroundTransparency = 1,
						Image = Lucide("check"),
						ImageTransparency = 1,
						ScaleType = Enum.ScaleType.Fit,
						Parent = CheckBox,
					})
					TrackIcon(CheckMark)

					local function updateCheck()
						local selected = (DropObj.Value == v)
						if selected then
							CheckBox.BackgroundColor3 = Library.Theme.Accent
							CheckBox.BackgroundTransparency = 0.05
							CheckMark.ImageTransparency = 0
							CheckMark.ImageColor3 = Library.Theme.Text
						else
							CheckBox.BackgroundColor3 = Library.Theme.Card
							CheckBox.BackgroundTransparency = 0.2
							CheckMark.ImageTransparency = 1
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
			Corner(Swatch, 5, "element") Stroke(Swatch, 0.4)

			local Panel = Create("Frame", {
				Size = UDim2.fromOffset(220, 210),
				BackgroundColor3 = Library.Theme.Main,
				BackgroundTransparency = 0.12,
				Visible = false,
				ZIndex = 250,
				Parent = ScreenGui,
			})
			Corner(Panel, 8, "window") DualStroke(Panel, 0.4, 0.65)
			TrackGlassBg(Panel)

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
			local function placePanel()
				local abs = Swatch.AbsolutePosition
				local asz = Swatch.AbsoluteSize
				local cam = workspace.CurrentCamera
				local vp = cam and cam.ViewportSize or Vector2.new(1920, 1080)
				local x = abs.X + asz.X + 6
				local y = abs.Y
				if x + 220 > vp.X then
					x = abs.X - 220 - 6
				end
				if y + 210 > vp.Y then
					y = math.max(8, vp.Y - 218)
				end
				Panel.Position = UDim2.fromOffset(x, y)
			end
			Swatch.MouseButton1Click:Connect(function()
				open = not open
				if open then
					placePanel()
					Panel.Visible = true
				else
					Panel.Visible = false
				end
			end)
			track(UserInputService.InputBegan:Connect(function(input)
				if not open then return end
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					local p = input.Position
					local pp = Panel.AbsolutePosition
					local ps = Panel.AbsoluteSize
					local sp = Swatch.AbsolutePosition
					local ss = Swatch.AbsoluteSize
					local inPanel = p.X >= pp.X and p.X <= pp.X + ps.X and p.Y >= pp.Y and p.Y <= pp.Y + ps.Y
					local inSwatch = p.X >= sp.X and p.X <= sp.X + ss.X and p.Y >= sp.Y and p.Y <= sp.Y + ss.Y
					if not inPanel and not inSwatch then
						open = false
						Panel.Visible = false
					end
				end
			end))
			refreshUI()
			getgenv().Options[Flag] = ColorObj
			return ColorObj
		end

		function Group:AddProfileViewer()
			
			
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

			
			local AvatarImage = Create("ImageLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Image = "",
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 2,
				Parent = Stage,
			})

			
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

		
		function Group:AddTabbox()
			-- Equal-width tab buttons that stay inside the holder and adapt to corner radius.
			local holderRadius = math.max(0, math.floor((Library.CornerRadius or 10) * 0.55 + 0.5))
			local TabboxHolder = Create("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = Library.Theme.Card,
				BackgroundTransparency = 0.40,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				LayoutOrder = NextOrder(),
				Parent = Container,
				ZIndex = 2,
			})
			Corner(TabboxHolder, Library.CornerRadius or 10, "window")
			DualStroke(TabboxHolder, 0.5, 0.72)
			TrackGroupboxBg(TabboxHolder)

			local TabBtnRow = Create("Frame", {
				Name = "TabboxButtons",
				Size = UDim2.new(1, 0, 0, 34),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				ZIndex = 3,
				Parent = TabboxHolder,
			})
			Create("UIPadding", {
				PaddingLeft = UDim.new(0, 5),
				PaddingRight = UDim.new(0, 5),
				PaddingTop = UDim.new(0, 5),
				PaddingBottom = UDim.new(0, 3),
				Parent = TabBtnRow,
			})
			local TabBtnLayout = Create("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 4),
				SortOrder = Enum.SortOrder.LayoutOrder,
				Parent = TabBtnRow,
			})

			local ContentHost = Create("Frame", {
				Name = "TabboxContent",
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Position = UDim2.fromOffset(0, 34),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 3,
				Parent = TabboxHolder,
			})
			Create("UIPadding", {
				PaddingTop = UDim.new(0, 6),
				PaddingBottom = UDim.new(0, 10),
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
				Parent = ContentHost,
			})

			local tabs = {}
			local active = nil
			local Tabbox = { Tabs = tabs }

			local function reflowTabButtons()
				local n = #tabs
				if n <= 0 then return end
				-- Equal width inside padded row; UIPadding already shrinks available space
				local gap = 4
				local totalGap = gap * math.max(0, n - 1)
				local eachOffset = n > 0 and -(totalGap / n) or 0
				for i, t in ipairs(tabs) do
					t.Btn.Size = UDim2.new(1 / n, eachOffset, 1, 0)
					t.Btn.LayoutOrder = i
					if t.Divider then
						t.Divider.Visible = false
					end
				end
			end

			local function updateCorners()
				local n = #tabs
				local radius = math.max(0, math.floor((Library.CornerRadius or 10) * 0.45 + 0.5))
				for i, t in ipairs(tabs) do
					if t.BtnCorner then
						t.BtnCorner.CornerRadius = UDim.new(0, radius)
					end
				end
			end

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
					Size = UDim2.new(0.5, -2, 1, 0),
					BackgroundColor3 = Library.Theme.Element,
					BackgroundTransparency = 0.55,
					Text = tostring(name),
					TextSize = 12,
					AutoButtonColor = false,
					BorderSizePixel = 0,
					ClipsDescendants = true,
					ZIndex = 4,
					Parent = TabBtnRow,
				})
				TrackText(btn)
				TrackElementBg(btn)
				local btnRadius = math.max(0, math.floor((Library.CornerRadius or 10) * 0.45 + 0.5))
				local btnCorner = Corner(btn, btnRadius, "element")

				-- Divider kept for compatibility; reflow hides it (gaps handle separation)
				local divider = Create("Frame", {
					Size = UDim2.new(0, 1, 0.55, 0),
					Position = UDim2.new(1, -1, 0.225, 0),
					BackgroundColor3 = Library.Theme.Border,
					BackgroundTransparency = 0.5,
					BorderSizePixel = 0,
					Visible = false,
					ZIndex = 5,
					Parent = btn,
				})
				table.insert(Library.BorderLines, divider)

				local function selectTab()
					for _, t in ipairs(tabs) do
						t.Page.Visible = false
						TweenService:Create(t.Btn, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
							BackgroundTransparency = 0.55,
						}):Play()
					end
					page.Visible = true
					TweenService:Create(btn, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
						BackgroundTransparency = 0.15,
					}):Play()
					active = name
				end
				btn.MouseButton1Click:Connect(selectTab)

				local entry = {
					Name = name,
					Btn = btn,
					Page = page,
					BtnCorner = btnCorner,
					Divider = divider,
					Select = selectTab,
				}
				table.insert(tabs, entry)
				reflowTabButtons()
				updateCorners()
				if #tabs == 1 then selectTab() end

				local group = AttachElements(page, nextOrder)
				group._Page = page
				return group
			end

			return Tabbox
		end

		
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

			
			local OutlineSwatch = Create("TextButton", {
				Size = UDim2.fromOffset(18, 18),
				Position = UDim2.new(1, -70, 0.5, -9),
				BackgroundColor3 = OutlineObj.Value,
				Text = "",
				AutoButtonColor = false,
				Parent = Row,
			})
			Corner(OutlineSwatch, 4) Stroke(OutlineSwatch, 0.4)

			
			local FillSwatch = Create("TextButton", {
				Size = UDim2.fromOffset(18, 18),
				Position = UDim2.new(1, -48, 0.5, -9),
				BackgroundColor3 = FillObj.Value,
				Text = "",
				AutoButtonColor = false,
				Parent = Row,
			})
			Corner(FillSwatch, 4) Stroke(FillSwatch, 0.4)

			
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

			local Check = Create("ImageLabel", {
				Size = UDim2.fromOffset(14, 14),
				Position = UDim2.fromOffset(3, 3),
				BackgroundTransparency = 1,
				Image = Lucide("check"),
				ImageTransparency = 1,
				ScaleType = Enum.ScaleType.Fit,
				Parent = Btn,
			})
			TrackIcon(Check)

			local function updateVisual()
				if ToggleObj.Value then
					Btn.BackgroundColor3 = Library.Theme.Accent
					Btn.BackgroundTransparency = 0.05
					Check.ImageTransparency = 0
					Check.ImageColor3 = Library.Theme.Text
				else
					Btn.BackgroundColor3 = Library.Theme.Card
					Btn.BackgroundTransparency = 0.25
					Check.ImageTransparency = 1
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

		local currentRadius = Library.CornerRadius or 15
		local Box = Create("Frame", {
			Size = UDim2.new(1, -2, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Library.Theme.Card,
			BackgroundTransparency = 0.40,
			ClipsDescendants = true,
			Parent = Column,
			ZIndex = 2,
		})
		Corner(Box, currentRadius, "window")
		DualStroke(Box, 0.5, 0.72)
		TrackGroupboxBg(Box)

		local Header = Create("Frame", {
			Name = "GroupboxHeader",
			Size = UDim2.new(1, 0, 0, 32),
			BackgroundColor3 = Library.Theme.Element,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = 0,
			Parent = Box,
			ZIndex = 3,
		})
		TrackGroupboxHeader(Header)
		local HeaderBottomLine = Create("Frame", {
			Size = UDim2.new(1, 0, 0, 1),
			Position = UDim2.new(0, 0, 1, -1),
			BackgroundColor3 = (function()
				local h, s, v = Library.Theme.Border:ToHSV()
				return Color3.fromHSV(h, s, math.clamp(v * 0.55, 0, 1))
			end)(),
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			ZIndex = 4,
			Parent = Header,
		})
		HeaderBottomLine:SetAttribute("ElysianDarkBorder", true)
		table.insert(Library.BorderLines, HeaderBottomLine)

		local titleIconImg = Lucide(IconName or "box")
		local TitleIcon = Create("ImageLabel", {
			Size = UDim2.fromOffset(16, 16),
			Position = UDim2.fromOffset(12, 8),
			BackgroundTransparency = 1,
			Image = titleIconImg,
			ZIndex = 4,
			Parent = Header,
		})
		TrackIcon(TitleIcon)

		local TitleLbl = Create("TextLabel", {
			Size = UDim2.new(1, -80, 1, 0),
			Position = UDim2.fromOffset(34, 0),
			BackgroundTransparency = 1,
			Text = Title,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 4,
			Parent = Header,
		})
		TrackText(TitleLbl)
		TitleLbl.Font = Enum.Font.GothamBold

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
			
			local targetRot = collapsed and 180 or 360
			TweenService:Create(ChevronIcon, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Rotation = targetRot,
			}):Play()
			if not collapsed then
				
				task.delay(0.28, function()
					if ChevronIcon and ChevronIcon.Parent and not collapsed then
						ChevronIcon.Rotation = 0
					end
				end)
			end
		end
		ChevronBtn.MouseButton1Click:Connect(toggleCollapse)

		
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

		Create("UIListLayout", {
			Padding = UDim.new(0, 0),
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
		Create("UIPadding", {
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 12),
			PaddingLeft = UDim.new(0, 12),
			PaddingRight = UDim.new(0, 12),
			Parent = ContentContainer,
		})
		Create("UIListLayout", {
			Padding = UDim.new(0, 7),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = ContentContainer,
		})

		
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

		
		local GroupApi = AttachElements(ContentContainer, NextOrder)
		
		GroupApi.Collapse = function()
			if not collapsed then toggleCollapse() end
		end
		GroupApi.Expand = function()
			if collapsed then toggleCollapse() end
		end
		GroupApi.ToggleCollapse = toggleCollapse
		return GroupApi
	end

	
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
		
		local TabBtn = Create("TextButton", {
			Size = UDim2.fromOffset(42, 42),
			BackgroundColor3 = Library.Theme.Element,
			BackgroundTransparency = 0.28,
			Text = "",
			AutoButtonColor = false,
			Parent = TabButtonsHolder,
		})
		local tabCorner = Corner(TabBtn, 10, "icon")
		DualStroke(TabBtn, 0.4, 0.65)
		TrackElementBg(TabBtn)
		
		local ICON_BASE = 22
		local ICON_ZOOM = 26
		local function iconPos(sz)
			local pad = math.floor((42 - sz) / 2)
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

	
	
	
	do
		local cursorParent = (pcall(function() return CoreGui.Name end) and CoreGui) or LocalPlayer:WaitForChild("PlayerGui")

		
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

		-- Lightweight cursor follow; third-person icon state is polled less often
		local _thirdCheckAccum = 0
		track(RunService.RenderStepped:Connect(function(dt)
			if ElysianCursor.Visible then
				if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
					UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				end
				local pos = UserInputService:GetMouseLocation()
				local half = 10 -- fixed half of 20px cursor; avoids AbsoluteSize reads
				ElysianCursor.Position = UDim2.fromOffset(pos.X - half, pos.Y - half)
				return
			end

			_thirdCheckAccum += dt
			if _thirdCheckAccum < 0.12 then return end
			_thirdCheckAccum = 0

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
					Text = "â¤¡", TextSize = 14, Parent = ResizeHandle,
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
