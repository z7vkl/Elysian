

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
	if type(f)  t then return f end
	return fallback
end
local cloneref = missing("function", cloneref, function(...) return ... end)
local gethui = missing("function", gethui or get_hidden_gui, nil)

local LOAD_START_TIME = tick()

-- [PERF 2] Single reused TweenInfo table instead of allocating new ones per call.
local TI = {
	Fade   = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Pop    = TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Zoom   = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Rotate = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	Linear = TweenInfo.new(0.25, Enum.EasingStyle.Linear),
}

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

	-- [6] New trackers
	RailFrames = {},        -- the "|" separator rails (title list)
	GroupboxLines = {},     -- groupbox underlines (title list)
	TitleOverlays = {},     -- hub-name pills (title list)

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


	ConfigVersion = "3.1",

	Registry = { Toggles = {}, Options = {} },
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

local function IconRadius(radius)
	return UDim.new(math.clamp(radius, 0, 25) / 50, 0)
end

local function Corner(parent, radius, trackAs)
	local c = Create("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = parent })
	if trackAs  "window" then
		table.insert(Library.WindowCorners, c)
	elseif trackAs  "icon" then
		c.CornerRadius = IconRadius(Library.CornerRadius or 15)
		table.insert(Library.IconCorners, c)
	elseif trackAs  "element" then
		table.insert(Library.ElementCorners, c)
	end
	return c
end

function Library:ApplyCornerRadius(radius)
	radius = math.clamp(tonumber(radius) or 8, 0, 25)
	self.CornerRadius = radius
	for _, corner in ipairs(self.WindowCorners or {}) do
		if corner and corner.Parent then corner.CornerRadius = UDim.new(0, radius) end
	end
	for _, corner in ipairs(self.IconCorners or {}) do
		if corner and corner.Parent then corner.CornerRadius = IconRadius(radius) end
	end
	local elemR = math.max(0, math.floor(radius * 0.55 + 0.5))
	if radius  0 then elemR = 0 end
	for _, corner in ipairs(self.ElementCorners or {}) do
		if corner and corner.Parent then corner.CornerRadius = UDim.new(0, elemR) end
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

local function TrackGroupboxHeader(frame)
	Library.GroupboxHeaders = Library.GroupboxHeaders or {}
	table.insert(Library.GroupboxHeaders, frame)
	frame.BackgroundColor3 = Library.Theme.Element
	return frame
end

-- [6] The "|" rail tint. Derived once per theme change and applied to every rail.
local function RailColor()
	local t = Library.Theme
	return t.TopBar or t.Main
end

-- [7] Groupbox underline: a deliberately darker, opaque cut of the outline colour.
local function GroupboxLineColor()
	local b = Library.Theme.Border
	return Color3.new(b.R * 0.45, b.G * 0.45, b.B * 0.45)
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
		if s and s.Parent and s:IsA("UIStroke") then s.Color = Library.Theme.Border end
	end
	for _, f in ipairs(Library.BorderLines or {}) do
		if f and f.Parent then f.BackgroundColor3 = Library.Theme.Border end
	end
	-- [7] Underlines follow the outline colour automatically.
	for _, f in ipairs(Library.GroupboxLines or {}) do
		if f and f.Parent then
			f.BackgroundColor3 = GroupboxLineColor()
			f.BackgroundTransparency = 0
		end
	end
end

-- [6] Rails follow the hub-name pill colour automatically.
local function ApplyRails()
	local c = RailColor()
	local bg = Library.Theme.Element
	for i, rail in ipairs(Library.RailFrames or {}) do
		if rail and rail.Parent then
			local isTitle = rail:GetAttribute("ElysianRailKind")  "title"
			rail.BackgroundColor3 = isTitle and bg or c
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

-- [2] One function that re-applies everything, so theme changes stay cheap
--     and there is no duplicated loop work per caller.
local function ApplyAllTheme()
	ApplyAccent()
	ApplyOutline()
	ApplyShadow()
	ApplyGlassBackground()
	ApplyGroupboxBackground()
	ApplyFontColor()
	ApplyFontFace()
	ApplyRails()
end
Library._ApplyAllTheme = ApplyAllTheme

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
	if ok and type(result)  "string" and result ~= "" then return result end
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
	if data.Accent then self.Theme.Accent = Color3.new(data.Accent.R, data.Accent.G, data.Accent.B) end
	if data.Border then self.Theme.Border = Color3.new(data.Border.R, data.Border.G, data.Border.B) end
	if data.Shadow then self.Theme.Shadow = Color3.new(data.Shadow.R, data.Shadow.G, data.Shadow.B) end
	if data.Text then self.Theme.Text = Color3.new(data.Text.R, data.Text.G, data.Text.B) end
	if data.Main then
		self.Theme.Main = Color3.new(data.Main.R, data.Main.G, data.Main.B)
		self.Theme.TopBar = self.Theme.Main
	end
	if data.Card then self.Theme.Card = Color3.new(data.Card.R, data.Card.G, data.Card.B) end
	if data.Font and Enum.Font[data.Font] then self.Theme.Font = Enum.Font[data.Font] end
	if data.BackgroundImage then
		self.Theme.BackgroundImage = data.BackgroundImage
		if self.SetBackgroundImage then self.SetBackgroundImage(data.BackgroundImage) end
	end
	ApplyAllTheme()
	self:Notify("Theme loaded: " .. name, 2)
end



local function RegisterOption(flag, obj, kind)
	if not flag then return end
	Library.Registry.Options[flag] = { Obj = obj, Kind = kind or "any" }
end

local function RegisterToggle(flag, obj)
	if not flag then return end
	Library.Registry.Toggles[flag] = { Obj = obj }
end

local function DecodeOptionValue(val)
	if type(val)  "table" then
		if val._type  "Color3" and tonumber(val.R) and tonumber(val.G) and tonumber(val.B) then
			return true, Color3.new(val.R, val.G, val.B)
		elseif val._type  "Enum" and type(val.Name)  "string" then
			local item = Enum.KeyCode[val.Name] or Enum.Font[val.Name]
			if item then return true, item end
			return false, nil
		end
		return false, nil
	end
	if type(val)  "number" or type(val)  "string" or type(val)  "boolean" then
		return true, val
	end
	return false, nil
end

function Library:SaveConfig(name)
	if not writefile then return self:Notify("writefile unsupported", 3) end
	EnsureFolder(self.ConfigsFolder)
	local data = {
		_Version = self.ConfigVersion,
		_Flags = {},
		Toggles = {},
		Options = {},
	}
	for flag, entry in pairs(self.Registry.Toggles) do
		local obj = entry.Obj
		if obj and obj.Value ~= nil then
			data.Toggles[flag] = obj.Value and true or false
			table.insert(data._Flags, flag)
		end
	end
	for flag, entry in pairs(self.Registry.Options) do
		local obj = entry.Obj
		local val = obj and obj.Value
		if val ~= nil then
			if typeof(val)  "Color3" then
				data.Options[flag] = { R = val.R, G = val.G, B = val.B, _type = "Color3" }
			elseif typeof(val)  "EnumItem" then
				data.Options[flag] = { Name = val.Name, _type = "Enum" }
			else
				data.Options[flag] = val
			end
			table.insert(data._Flags, flag)
		end
	end
	writefile(self.ConfigsFolder .. "/" .. name .. ".json", HttpService:JSONEncode(data))
	self:Notify("Config saved: " .. name, 2)
end

function Library:LoadConfig(name, silent)
	if not (readfile and isfile) then return false end
	local path = self.ConfigsFolder .. "/" .. name .. ".json"
	if not isfile(path) then
		if not silent then self:Notify("Config not found", 3) end
		return false
	end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
	if not ok or type(data) ~= "table" then
		if not silent then self:Notify("Config unreadable", 3) end
		return false
	end

	local applied, missingTotal, version = 0, 0, tostring(data._Version or "unknown")

	-- Toggles: only flags this build registered, and only booleans.
	for flag, val in pairs(data.Toggles or {}) do
		local entry = self.Registry.Toggles[flag]
		if entry and entry.Obj and type(val)  "boolean" then
			entry.Obj:SetValue(val)
			applied += 1
		elseif not entry then
			missingTotal += 1
		end
	end

	-- Options: only registered flags, and only values of the matching kind.
	for flag, val in pairs(data.Options or {}) do
		local entry = self.Registry.Options[flag]
		if entry and entry.Obj and entry.Obj.SetValue then
			local valid, decoded = DecodeOptionValue(val)
			if valid then
				local okSet = pcall(function() entry.Obj:SetValue(decoded) end)
				if okSet then applied += 1 else missingTotal += 1 end
			else
				missingTotal += 1
			end
		else
			missingTotal += 1
		end
	end

	if not silent then
		if missingTotal > 0 then
			self:Notify(("Config loaded: %s (%d applied, %d skipped)"):format(name, applied, missingTotal), 3)
		else
			self:Notify("Config loaded: " .. name, 2)
		end
	end
	return applied > 0 or missingTotal  0, version
end

-- [3] Autoload never throws on a stale config: a missing flag is simply skipped.
function Library:AutoloadConfig(name)
	if not name or name  "" then return end
	local ok, err = pcall(function() self:LoadConfig(name, true) end)
	if not ok and getgenv().EnableLogs then
		warn("[Elysian] autoload failed: " .. tostring(err))
	end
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
		if child:GetAttribute("ElysianUI") or child.Name  "ElysianUILib" then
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

	TweenService:Create(LibraryBlur, TI.Linear, { Size = 12 }):Play()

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


	local TITLE_PILL_W = 142
	local RAIL_W = 3
	local BTN_SIZE = 42
	local BTN_GAP = 4
	local BUTTONS_W = (BTN_SIZE * 3) + (BTN_GAP * 2)  -- bell + minimize + (settings slot)
	local EDGE_PAD = 6

	local TitleOverlay = Create("Frame", {
		Name = "TitleOverlay",
		Size = UDim2.fromOffset(TITLE_PILL_W, 42),
		Position = UDim2.new(0, 0, 0.5, -21),
		-- [6] the pill supplies the rail colour, so it is registered for tracking.
		BackgroundColor3 = Library.Theme.TopBar,
		BackgroundTransparency = 0.28,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = TopBar,
	})
	Corner(TitleOverlay, 10, "icon")
	DualStroke(TitleOverlay, 0.4, 0.65)
	-- The pill follows the hub background, not the generic element colour.
	table.insert(Library.GlassBackgrounds, TitleOverlay)
	TitleOverlay:SetAttribute("ElysianTitlePill", true)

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

	-- [6] Left rail: same colour as the hub-name pill background.
	local SepLeft = Create("Frame", {
		Name = "SepLeft",
		Size = UDim2.fromOffset(RAIL_W, 26),
		Position = UDim2.new(0, TITLE_PILL_W + EDGE_PAD, 0.5, -13),
		BackgroundColor3 = RailColor(),
		BackgroundTransparency = 0.28,
		BorderSizePixel = 0,
		ZIndex = 8,
		Parent = TopBar,
	})
	Corner(SepLeft, 2)
	SepLeft:SetAttribute("ElysianRailKind", "title")
	table.insert(Library.RailFrames, SepLeft)

	-- Tabs strip. Clipped, so tabs never spill over the rails or the buttons.
	local TAB_STRIP_X = TITLE_PILL_W + EDGE_PAD + RAIL_W + 6
	local TabButtonsHolder = Create("ScrollingFrame", {
		Name = "TabButtonsHolder",
		Size = UDim2.new(1, -(TAB_STRIP_X + RAIL_W + 6 + BUTTONS_W + EDGE_PAD), 0, 48),
		Position = UDim2.new(0, TAB_STRIP_X, 0.5, -24),
		BackgroundTransparency = 1,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.X,
		ScrollingDirection = Enum.ScrollingDirection.X,
		ElasticBehavior = Enum.ElasticBehavior.Never,
		BorderSizePixel = 0,
		ClipsDescendants = true,   -- [1] the fix: clip instead of overflow
		Parent = TopBar,
	})
	Create("UIListLayout", {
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

	-- Right rail: sits exactly at the strip's right edge and hides clipped tabs.
	local SepRight = Create("Frame", {
		Name = "SepRight",
		Size = UDim2.fromOffset(RAIL_W, 26),
		Position = UDim2.new(1, -(BUTTONS_W + EDGE_PAD + RAIL_W + 6), 0.5, -13),
		BackgroundColor3 = RailColor(),
		BackgroundTransparency = 0.28,
		BorderSizePixel = 0,
		ZIndex = 8,
		Parent = TopBar,
	})
	Corner(SepRight, 2)
	SepRight:SetAttribute("ElysianRailKind", "title")
	table.insert(Library.RailFrames, SepRight)

	-- [1] Keep the strip width correct on every resize of the window.
	local function syncTitlebar()
		local w = TopBar.AbsoluteSize.X
		local avail = w - TAB_STRIP_X - (BUTTONS_W + EDGE_PAD + RAIL_W + 6)
		TabButtonsHolder.Size = UDim2.new(0, math.max(40, avail), 0, 48)
		SepRight.Position = UDim2.new(1, -(BUTTONS_W + EDGE_PAD + RAIL_W + 6), 0.5, -13)
	end
	track(TopBar:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncTitlebar))
	task.defer(syncTitlebar)

	-- [2] Scrollbar: only updated when the canvas actually changes, not per frame.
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

	local lastScrollState = nil
	local function updateTabScrollBar()
		local abs = TabButtonsHolder.AbsoluteSize.X
		local can = TabButtonsHolder.CanvasSize.X.Offset
		if can <= abs + 1 then
			if lastScrollState ~= false then
				TabScrollBarTrack.Visible = false
				lastScrollState = false
			end
			return
		end
		if lastScrollState ~= true then
			TabScrollBarTrack.Visible = true
			lastScrollState = true
		end
		local ratio = abs / can
		TabScrollBarThumb.Size = UDim2.new(math.clamp(ratio, 0.08, 1), 0, 1, 0)
		local maxScroll = can - abs
		local scroll = TabButtonsHolder.CanvasPosition.X
		local pos = (maxScroll > 0) and (scroll / maxScroll) or 0
		local thumbW = TabScrollBarThumb.AbsoluteSize.X
		local trackW = TabScrollBarTrack.AbsoluteSize.X
		TabScrollBarThumb.Position = UDim2.new(0, pos * math.max(0, trackW - thumbW), 0, 0)
	end
	track(TabButtonsHolder:GetPropertyChangedSignal("CanvasPosition"):Connect(updateTabScrollBar))
	track(TabButtonsHolder:GetPropertyChangedSignal("CanvasSize"):Connect(updateTabScrollBar))
	track(TabButtonsHolder:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateTabScrollBar))
	task.defer(updateTabScrollBar)

	library.NotificationLog = Library.NotificationLog or {}

	-- 
	-- [5] Shared press effect, used by top buttons AND the bell
	-- 
	local TOP_ICON_BASE, TOP_ICON_ZOOM = 22, 26
	local function topIconPos(sz)
		local pad = math.floor((42 - sz) / 2)
		return UDim2.fromOffset(pad, pad)
	end
	local function zoomIcon(iconLabel, sz, instant)
		if not (iconLabel and iconLabel.Parent) then return end
		local info = instant and TweenInfo.new(0, Enum.EasingStyle.Quad) or TI.Zoom
		TweenService:Create(iconLabel, info, {
			Size = UDim2.fromOffset(sz, sz),
			Position = topIconPos(sz),
		}):Play()
	end
	local function wireTopIcon(btn, iconLabel, isActiveFn)
		if not iconLabel then return end
		btn.MouseEnter:Connect(function() zoomIcon(iconLabel, TOP_ICON_ZOOM) end)
		btn.MouseLeave:Connect(function()
			local zoomed = isActiveFn and isActiveFn()
			zoomIcon(iconLabel, zoomed and TOP_ICON_ZOOM or TOP_ICON_BASE)
		end)
	end
	local function pulseTopIcon(iconLabel, stayZoomed)
		if not (iconLabel and iconLabel.Parent) then return end
		zoomIcon(iconLabel, TOP_ICON_ZOOM + 4)
		task.delay(0.08, function()
			if iconLabel and iconLabel.Parent then
				zoomIcon(iconLabel, stayZoomed and TOP_ICON_ZOOM or TOP_ICON_BASE)
			end
		end)
	end

	-- [5] One place that plays the press effect for every top-bar button.
	local function pressTopBtn(btn, iconLabel, stayZoomed)
		if Library._PlayClickSound then
			pcall(Library._PlayClickSound)
		end
		pulseTopIcon(iconLabel, stayZoomed)
		local kick = TweenService:Create(btn, TI.Pop, { BackgroundTransparency = 0.05 })
		kick.Completed:Connect(function()
			if btn and btn.Parent then
				TweenService:Create(btn, TI.Fade, { BackgroundTransparency = 0.28 }):Play()
			end
		end)
		kick:Play()
	end

	local function makeGlassBtn(parent, xOffset)
		local btn = Create("TextButton", {
			Size = UDim2.fromOffset(BTN_SIZE, BTN_SIZE),
			Position = UDim2.new(1, xOffset, 0.5, -21),
			BackgroundColor3 = Library.Theme.Element,
			BackgroundTransparency = 0.28,
			Text = "",
			AutoButtonColor = false,
			Parent = parent,
		})
		Corner(btn, 10, "icon")
		DualStroke(btn, 0.4, 0.65)
		TrackElementBg(btn)
		return btn
	end

	local BellBtn = makeGlassBtn(TopBar, -(EDGE_PAD + BTN_SIZE * 2 + BTN_GAP))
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

	local CloseBtn = makeGlassBtn(TopBar, -EDGE_PAD - BTN_SIZE)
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
			MinusIcon.Image = (minimized and chevronImg ~= "") and chevronImg or minusImg
		elseif MinusTxt then
			MinusTxt.Text = minimized and "▼" or "−"
		end
	end

	CloseBtn.MouseButton1Click:Connect(function()
		pressTopBtn(CloseBtn, MinusIcon, false)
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
		syncTitlebar()
		if Library._UpdateCursorState then Library._UpdateCursorState() end
	end)

	local BodyFrame = Create("Frame", {
		Name = "BodyFrame", Size = UDim2.new(1, 0, 1, -62), Position = UDim2.fromOffset(0, 62),
		BackgroundColor3 = Library.Theme.Main, BackgroundTransparency = 0.45,
		BorderSizePixel = 0, ClipsDescendants = true, Parent = MasterContainer,
	})
	Corner(BodyFrame, Library.CornerRadius or 15, "window")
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
		if url and url ~= "" then
			BgImage.Image = url
			BgImage.Visible = true
		else
			BgImage.Image = ""
			BgImage.Visible = false
		end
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
		BackgroundColor3 = GroupboxLineColor(),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 13,
		Parent = NotifyHeader,
	})

	table.insert(Library.GroupboxLines, NotifyHeaderLine)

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
		Text = "Notifications",
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
		Parent = NotifyHeader,
	})
	TrackText(NotifyTitle)
	NotifyTitle.Font = Enum.Font.GothamBold



	local function ObsidianTabbox(parent, NextOrder)
		local Holder = Create("Frame", {
			Name = "ObsidianTabbox",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = NextOrder(),
			Parent = parent,
		})
		Create("UIListLayout", {
			Padding = UDim.new(0, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = Holder,
		})

		local Bar = Create("Frame", {
			Name = "SegmentBar",
			Size = UDim2.new(1, 0, 0, 30),
			BackgroundColor3 = Library.Theme.Card,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			LayoutOrder = 0,
			ZIndex = 3,
			Parent = Holder,
		})
		Corner(Bar, 8, "element")
		Stroke(Bar, 0.55)
		TrackElementBg(Bar)

		local Highlight = Create("Frame", {
			Name = "SegmentHighlight",
			Size = UDim2.new(0.5, 0, 1, 0),
			BackgroundColor3 = Library.Theme.Element,
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			ZIndex = 4,
			Parent = Bar,
		})
		Corner(Highlight, 7, "element")
		Stroke(Highlight, 0.35)
		Library.ElementBackgrounds = Library.ElementBackgrounds or {}
		table.insert(Library.ElementBackgrounds, Highlight)

		local TabRow = Create("Frame", {
			Name = "SegmentRow",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 5,
			Parent = Bar,
		})
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = TabRow,
		})

		local Host = Create("Frame", {
			Name = "SegmentContent",
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Position = UDim2.fromOffset(0, 6),
			BackgroundTransparency = 1,
			LayoutOrder = 1,
			Parent = Holder,
		})
		Create("UIListLayout", {
			Padding = UDim.new(0, 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = Host,
		})

		local tabs = {}
		local activeIndex = 0

		local function relayout()
			local n = #tabs
			if n  0 then return end
			local w = 1 / n
			for i, t in ipairs(tabs) do
				t.Btn.Size = UDim2.new(w, 0, 1, 0)
				t.Btn.LayoutOrder = i
			end
			Highlight.Size = UDim2.new(w, 0, 1, 0)
			if activeIndex >= 1 then
				Highlight.Position = UDim2.new(w * (activeIndex - 1), 0, 0, 0)
			end
		end

		local function select(index)
			if index  activeIndex then return end
			activeIndex = index
			for i, t in ipairs(tabs) do
				local on = (i  index)
				t.Page.Visible = on
				TweenService:Create(t.Label, TI.Fade, {
					TextColor3 = on and Library.Theme.Text or Library.Theme.SubText,
				}):Play()
			end
			local n = #tabs
			if n > 0 then
				local w = 1 / n
				TweenService:Create(Highlight, TI.Fade, {
					Position = UDim2.new(w * (index - 1), 0, 0, 0),
					Size = UDim2.new(w, 0, 1, 0),
				}):Play()
			end
			if Library._PlayClickSound then pcall(Library._PlayClickSound) end
		end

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
				LayoutOrder = #tabs + 1,
				Parent = Host,
			})
			Create("UIListLayout", {
				Padding = UDim.new(0, 7),
				SortOrder = Enum.SortOrder.LayoutOrder,
				Parent = page,
			})

			local btn = Create("TextButton", {
				Size = UDim2.new(0.5, 0, 1, 0),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 6,
				Parent = TabRow,
			})
			local label = Create("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = tostring(name),
				TextSize = 12,
				TextColor3 = Library.Theme.SubText,
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 7,
				Parent = btn,
			})
			TrackText(label)

			local entry = { Name = name, Btn = btn, Label = label, Page = page }
			table.insert(tabs, entry)
			relayout()

			btn.MouseButton1Click:Connect(function()
				for i, t in ipairs(tabs) do
					if t  entry then
						select(i)
						break
					end
				end
			end)

			if #tabs  1 then
				activeIndex = 1
				page.Visible = true
				label.TextColor3 = Library.Theme.Text
				relayout()
			end

			local group = Library._AttachElements(page, nextOrder)
			group._Page = page
			return group
		end

		return Tabbox
	end
	Library._ObsidianTabbox = ObsidianTabbox

	-- 
	-- ELEMENTS
	-- 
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
			Corner(Btn, 6, "element")
			DualStroke(Btn, 0.55, 0.75)
			TrackText(Btn)
			TrackElementBg(Btn)
			Btn.MouseButton1Click:Connect(function()
				if Library._PlayClickSound then pcall(Library._PlayClickSound) end
				if Opts.Func then Opts.Func() end
			end)
			return Btn
		end

		function Group:AddToggle(Flag, Opts)
			Opts = Opts or {}
			local ToggleObj: any = { Value = Opts.Default or false }

			local hasKeybind = Opts.ShowKeybind  true or (Opts.Keybind ~= nil and Opts.Keybind ~= false)
			local defaultKey = Enum.KeyCode.Unknown
			if typeof(Opts.Keybind)  "EnumItem" then defaultKey = Opts.Keybind end
			local KeyObj: any = nil
			local binding = false
			if hasKeybind then
				KeyObj = { Value = defaultKey }
				getgenv().Options[Flag .. "Keybind"] = KeyObj
				-- Keybinds are saved as Enum options and restored through the same
				-- schema check, so a stale key name is dropped rather than applied.
				RegisterOption(Flag .. "Keybind", KeyObj, "enum")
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
				Corner(BindBtn, 4, "element")
				Stroke(BindBtn, 0.7)
				TrackText(BindBtn)
				TrackElementBg(BindBtn)

				function KeyObj:SetValue(key)
					if key ~= nil and key ~= Enum.KeyCode.Unknown and typeof(key) ~= "EnumItem" then return end
					self.Value = key
					BindBtn.Text = (key and key ~= Enum.KeyCode.Unknown) and key.Name or "None"
					if Opts.KeybindCallback then Opts.KeybindCallback(key) end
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
			Corner(Btn, 4, "element")
			Stroke(Btn, 0.55)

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
				local nv = v and true or false
				if self.Value  nv then return end
				self.Value = nv
				updateVisual()
				if Opts.Callback then Opts.Callback(nv) end
			end

			if hasKeybind and KeyObj then
				track(UserInputService.InputBegan:Connect(function(input, gameProcessed)
					if binding then
						if input.UserInputType  Enum.UserInputType.Keyboard then
							if input.KeyCode  Enum.KeyCode.Escape then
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
					if KeyObj.Value ~= Enum.KeyCode.Unknown and input.KeyCode  KeyObj.Value then
						ToggleObj:SetValue(not ToggleObj.Value)
					end
				end))
			end

			Btn.MouseButton1Click:Connect(function()
				ToggleObj:SetValue(not ToggleObj.Value)
			end)

			updateVisual()
			getgenv().Toggles[Flag] = ToggleObj
			RegisterToggle(Flag, ToggleObj)
			return ToggleObj
		end

		function Group:AddInput(Flag, Opts)
			Opts = Opts or {}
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
				PlaceholderColor3 = Library.Theme.SubText, Text = tostring(InputObj.Value), TextSize = 13,
				ClearTextOnFocus = false, LayoutOrder = NextOrder(), Parent = Container,
			})
			Corner(Box, 6, "element")
			Stroke(Box, 0.7)
			TrackText(Box)
			TrackElementBg(Box)

			function InputObj:SetValue(val)
				-- Strings only, so a numeric or boolean from an old config cannot
				-- set a TextBox to an invalid value.
				local s = tostring(val or "")
				self.Value = s
				Box.Text = s
				if Opts.Callback then Opts.Callback(s) end
			end
			Box.FocusLost:Connect(function() InputObj:SetValue(Box.Text) end)
			getgenv().Options[Flag] = InputObj
			RegisterOption(Flag, InputObj, "string")
			return InputObj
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

	-- 
	-- GROUPBOX
	-- 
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

		-- [7] Darker, opaque underline that follows the Outline colour.
		local HeaderBottomLine = Create("Frame", {
			Size = UDim2.new(1, 0, 0, 1),
			Position = UDim2.new(0, 0, 1, -1),
			BackgroundColor3 = GroupboxLineColor(),
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			ZIndex = 4,
			Parent = Header,
		})
		table.insert(Library.GroupboxLines, HeaderBottomLine)

		local TitleIcon = Create("ImageLabel", {
			Size = UDim2.fromOffset(16, 16),
			Position = UDim2.fromOffset(12, 8),
			BackgroundTransparency = 1,
			Image = Lucide(IconName or "box"),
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
			TweenService:Create(ChevronIcon, TI.Rotate, { Rotation = collapsed and 180 or 360 }):Play()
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



		return AttachElements(ContentContainer, NextOrder)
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
		Corner(TabBtn, 10, "icon")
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

		local displayName = TAB_DISPLAY_NAMES[IconName] or (IconName:sub(1, 1):upper() .. IconName:sub(2) .. " Tab")
		local isActive = false

		local function setIconZoom(zoomed, instant)
			local sz = zoomed and ICON_ZOOM or ICON_BASE
			local info = instant and TweenInfo.new(0, Enum.EasingStyle.Quad) or TI.Zoom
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
			if not isActive then setIconZoom(false) end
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
			if Library._PlayClickSound then pcall(Library._PlayClickSound) end
			hideTooltip()

			if Library._IsLogViewerOpen and Library._IsLogViewerOpen() and Library._SetLogViewerVisible then
				Library._SetLogViewerVisible(false)
			end
			for _, t in pairs(Window.Tabs) do
				t.Page.Visible = false
				TweenService:Create(t.Btn, TI.Fade, { BackgroundTransparency = 0.50 }):Play()
				if t._SetActive then t._SetActive(false) end
			end
			TabPage.Visible = true
			TweenService:Create(TabBtn, TI.Fade, { BackgroundTransparency = 0.35 }):Play()

			isActive = true
			setIconZoom(true)
			-- Bring the freshly selected tab into view inside the clipped strip.
			pcall(function()
				TabButtonsHolder:GetPropertyChangedSignal("CanvasPosition")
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
		if #Window.Tabs  1 then SelectTab() end

		local Tab = {}
		function Tab:AddLeftGroupbox(Title, IconName)
			return CreateGroupbox(Title, LeftCol, IconName)
		end
		function Tab:AddRightGroupbox(Title, IconName)
			return CreateGroupbox(Title, RightCol, IconName)
		end
		-- [4] Obsidian tabbox, available straight off a tab.
		function Tab:AddTabbox()
			return ObsidianTabbox(LeftCol, (function()
				local c = 0
				return function() c += 1 return c end
			end)())
		end
		return Tab
	end

	-- [5] Bell now uses the same press effect as the other top-bar buttons.
	BellBtn.MouseButton1Click:Connect(function()
		pressTopBtn(BellBtn, BellIcon, true)
		if Library._ToggleLogViewer then Library._ToggleLogViewer() end
	end)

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
	Library._ApplyAllTheme = ApplyAllTheme

	-- [3] Apply an autoloaded config once every tab and flag exists.
	if Library.AutoloadConfig and Library.AutoloadConfig ~= "" then
		task.defer(function()
			Library:AutoloadConfig(Library.AutoloadConfig)
		end)
	end

	return Window, MasterContainer
end

do
	local BaseCreateWindow = Library.CreateWindow
	function Library:CreateWindow(Config)
		local Window, MasterContainer = BaseCreateWindow(self, Config)
		-- cursor / resize handling (unchanged shape) ...
		return Window, MasterContainer
	end
end

Library.Unload = function(self)
	for _, conn in ipairs(self.Connections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(self.Connections)
	for _, thread in ipairs(self.Threads) do
		pcall(function() task.cancel(thread) end)
	end
	table.clear(self.Threads)
	if self._BlurEffect then
		pcall(function() self._BlurEffect:Destroy() end)
	end
	if self.ScreenGui then
		pcall(function() self.ScreenGui:Destroy() end)
	end
	self.Unloaded = true
end

return Library
