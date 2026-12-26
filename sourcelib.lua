

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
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


	ConfigVersion = "3.2",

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
		if corner and corner.Parent then corner.CornerRadius = UDim.new(0, radius) end
	end
	for _, corner in ipairs(self.IconCorners or {}) do
		if corner and corner.Parent then corner.CornerRadius = IconRadius(radius) end
	end
	local elemR = math.max(0, math.floor(radius * 0.55 + 0.5))
	if radius == 0 then elemR = 0 end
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
	local shadow
	if parent.Name == "BodyFrame" then shadow = ShadowStroke(parent, shadowT) end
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

local function TrackElementBg(frame, role)
	Library.ElementBackgrounds = Library.ElementBackgrounds or {}
	frame:SetAttribute("ElysianColorRole", role or "Card")
	table.insert(Library.ElementBackgrounds, frame)
	frame.BackgroundColor3 = Library.Theme[role or "Card"]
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
	return Library.Theme.TopBar or Library.Theme.Main
end

-- [7] Groupbox underline: a deliberately darker, opaque cut of the outline colour.
local function GroupboxLineColor()
	local b = Library.Theme.Border
	return Color3.new(b.R * 0.30, b.G * 0.30, b.B * 0.30)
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
	local bg = RailColor()
	for i, rail in ipairs(Library.RailFrames or {}) do
		if rail and rail.Parent then
			local isTitle = rail:GetAttribute("ElysianRailKind") == "title"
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
		if f and f.Parent then f.BackgroundColor3 = Library.Theme[f:GetAttribute("ElysianColorRole") or "Card"] or Library.Theme.Card end
	end
	for _, f in ipairs(Library.GroupboxHeaders or {}) do
		if f and f.Parent then f.BackgroundColor3 = Library.Theme.Element end
	end
end

local function ApplyFontColor()
	for _, t in ipairs(Library.TextObjects) do
		if t and t.Parent then t.TextColor3 = t:GetAttribute("ElysianTextRole") == "SubText" and Library.Theme.SubText or Library.Theme.Text end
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
	for _, f in ipairs(Library.TitleOverlays) do
		if f.Parent then f.BackgroundColor3 = RailColor() end
	end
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
	if ok and type(result) == "string" and result ~= "" then return result end
	return "Unknown"
end

local colorKeys = { "Main", "TopBar", "Card", "Element", "Border", "Shadow", "Accent", "Text", "SubText" }
function Library:SaveTheme(name)
	if not writefile then self:Notify("File saving is unavailable", 3) return false end
	local data = {}
	for _, key in ipairs(colorKeys) do
		local color = self.Theme[key]
		data[key] = { R = color.R, G = color.G, B = color.B }
	end
	data.Font = self.Theme.Font.Name
	data.BackgroundImage = self.Theme.BackgroundImage
	local ok, err = pcall(function()
		EnsureFolder(self.ThemesFolder)
		writefile(self.ThemesFolder .. "/" .. name .. ".json", HttpService:JSONEncode(data))
	end)
	if not ok then self:Notify("Theme could not be saved: " .. tostring(err), 3) return false end
	self:Notify("Theme saved: " .. name, 2)
	return true
end
function Library:LoadTheme(name)
	if not (readfile and isfile) then return false end
	local ok, data = pcall(function()
		local path = self.ThemesFolder .. "/" .. name .. ".json"
		if not isfile(path) then return nil end
		return HttpService:JSONDecode(readfile(path))
	end)
	if not ok or type(data) ~= "table" then self:Notify("Theme missing or unreadable", 3) return false end
	local values = {}
	for _, key in ipairs(colorKeys) do
		local c = data[key]
		if type(c) == "table" then
			local r, g, b = tonumber(c.R), tonumber(c.G), tonumber(c.B)
			if r and g and b and r >= 0 and r <= 1 and g >= 0 and g <= 1 and b >= 0 and b <= 1 then
				values[key] = Color3.new(r, g, b)
			end
		end
	end
	if type(data.Font) == "string" then
		for _, font in ipairs(Enum.Font:GetEnumItems()) do
			if font.Name == data.Font then values.Font = font break end
		end
	end
	if type(data.BackgroundImage) == "string" then values.BackgroundImage = data.BackgroundImage end
	self:SetTheme(values)
	self:Notify("Theme loaded: " .. name, 2)
	return true
end

local function decodeEnum(value)
	if type(value.Name) ~= "string" then return nil end
	local enumType = value.EnumType == "Font" and Enum.Font or Enum.KeyCode
	for _, item in ipairs(enumType:GetEnumItems()) do
		if item.Name == value.Name then return item end
	end
	return nil
end

local function decodeValue(value, kind)
	if type(value) == "table" then
		if value._type == "Color3" and kind == "color" then
			local r, g, b = tonumber(value.R), tonumber(value.G), tonumber(value.B)
			if r and g and b and r >= 0 and r <= 1 and g >= 0 and g <= 1 and b >= 0 and b <= 1 then
				return Color3.new(r, g, b)
			end
		elseif value._type == "Enum" and kind == "enum" then
			return decodeEnum(value)
		end
	elseif (kind == "string" and type(value) == "string")
		or (kind == "number" and type(value) == "number")
		or (kind == "boolean" and type(value) == "boolean")
		or (kind == "any" and (type(value) == "string" or type(value) == "number" or type(value) == "boolean")) then
		return value
	end
	return nil
end

local function applyOption(entry, value)
	if not entry or not entry.Obj or type(entry.Obj.SetValue) ~= "function" then return false end
	local decoded = decodeValue(value, entry.Kind)
	if decoded == nil then return false end
	local ok, err = pcall(entry.Obj.SetValue, entry.Obj, decoded)
	if not ok and getgenv().EnableLogs then warn("[Elysian] " .. tostring(err)) end
	return ok
end

local function applyToggle(entry, value)
	if not entry or not entry.Obj or type(entry.Obj.SetValue) ~= "function" or type(value) ~= "boolean" then return false end
	local ok, err = pcall(entry.Obj.SetValue, entry.Obj, value)
	if not ok and getgenv().EnableLogs then warn("[Elysian] " .. tostring(err)) end
	return ok
end

local function RegisterOption(flag, obj, kind)
	if not flag then return end
	local entry = { Obj = obj, Kind = kind or "any" }
	Library.Registry.Options[flag] = entry
	local pending = Library._PendingConfig
	if pending and pending.Options and pending.Options[flag] ~= nil then
		applyOption(entry, pending.Options[flag])
		pending.Options[flag] = nil
	end
end

local function RegisterToggle(flag, obj)
	if not flag then return end
	local entry = { Obj = obj }
	Library.Registry.Toggles[flag] = entry
	local pending = Library._PendingConfig
	if pending and pending.Toggles and pending.Toggles[flag] ~= nil then
		applyToggle(entry, pending.Toggles[flag])
		pending.Toggles[flag] = nil
	end
end

function Library:SaveConfig(name)
	if not writefile then self:Notify("File saving is unavailable", 3) return false end
	local data = { _Version = self.ConfigVersion, _Flags = {}, Toggles = {}, Options = {} }
	for flag, entry in pairs(self.Registry.Toggles) do
		if entry.Obj and type(entry.Obj.Value) == "boolean" then
			data.Toggles[flag] = entry.Obj.Value
			table.insert(data._Flags, flag)
		end
	end
	for flag, entry in pairs(self.Registry.Options) do
		local value = entry.Obj and entry.Obj.Value
		if value ~= nil then
			if typeof(value) == "Color3" then
				data.Options[flag] = { _type = "Color3", R = value.R, G = value.G, B = value.B }
			elseif typeof(value) == "EnumItem" then
				data.Options[flag] = { _type = "Enum", Name = value.Name, EnumType = tostring(value.EnumType):match("Enum%.(.+)") }
			elseif type(value) == "string" or type(value) == "number" or type(value) == "boolean" then
				data.Options[flag] = value
			end
			table.insert(data._Flags, flag)
		end
	end
	local ok, err = pcall(function()
		EnsureFolder(self.ConfigsFolder)
		writefile(self.ConfigsFolder .. "/" .. name .. ".json", HttpService:JSONEncode(data))
	end)
	if not ok then self:Notify("Config could not be saved: " .. tostring(err), 3) return false end
	self:Notify("Config saved: " .. name, 2)
	return true
end

function Library:LoadConfig(name, silent)
	local function report(message)
		if not silent then self:Notify(message, 3) end
	end
	if not (readfile and isfile) then report("File loading is unavailable") return false end
	local ok, data = pcall(function()
		local path = self.ConfigsFolder .. "/" .. name .. ".json"
		if not isfile(path) then return nil end
		return HttpService:JSONDecode(readfile(path))
	end)
	if not ok or type(data) ~= "table" then report("Config missing or unreadable") return false end
	local toggles = type(data.Toggles) == "table" and data.Toggles or {}
	local options = type(data.Options) == "table" and data.Options or {}
	local pending = { Toggles = {}, Options = {} }
	local applied, skipped = 0, 0
	for flag, value in pairs(toggles) do
		local entry = self.Registry.Toggles[flag]
		if entry then
			if applyToggle(entry, value) then applied += 1 else skipped += 1 end
		else
			pending.Toggles[flag] = value
			skipped += 1
		end
	end
	for flag, value in pairs(options) do
		local entry = self.Registry.Options[flag]
		if entry then
			if applyOption(entry, value) then applied += 1 else skipped += 1 end
		else
			pending.Options[flag] = value
			skipped += 1
		end
	end
	-- Controls created after loading receive their matching values once.
	self._PendingConfig = pending
	if not silent then
		self:Notify(("Config loaded: %s (%d applied, %d skipped)"):format(name, applied, skipped), 3)
	end
	return true, tostring(data._Version or "unknown")
end

function Library:LoadAutoloadConfig(name)
	if type(name) ~= "string" or name == "" then return false end
	return self:LoadConfig(name, true)
end

Library.NotificationLog = {}
function Library:Notify(message, duration)
	local text = tostring(message)
	table.insert(self.NotificationLog, { Text = text, Time = os.time() })
	if #self.NotificationLog > 100 then table.remove(self.NotificationLog, 1) end
	if self._ShowToast then self._ShowToast(text, duration) end
	if self._RefreshLogViewer then self._RefreshLogViewer() end
end

function Library:SetTheme(values)
	if type(values) ~= "table" then return end
	for key, value in pairs(values) do
		if self.Theme[key] ~= nil then
			if typeof(self.Theme[key]) == typeof(value) then self.Theme[key] = value end
		end
	end
	ApplyAllTheme()
	if type(values.BackgroundImage) == "string" and self.SetBackgroundImage then
		self.SetBackgroundImage(values.BackgroundImage)
	end
end
function Library:SetOutlineColor(color)
	self:SetTheme({ Border = color })
end
function Library:SetAccentColor(color)
	self:SetTheme({ Accent = color })
end

function Library:CreateWindow(Config)
	if self.ScreenGui then self:Unload() end
	self.Unloaded = false
	self._KeybindHandlers = {}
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
	local ParentGui = gethui and gethui() or LocalPlayer:WaitForChild("PlayerGui")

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

	-- Blur is opt-in because it can be expensive on lower-end devices.
	if Config.Blur == true then
		local blur = Instance.new("BlurEffect")
		blur.Name = "ElysianBlur"
		blur.Size = 12
		blur.Parent = Lighting
		Library._BlurEffect = blur
	end

	pcall(function()
		if syn and syn.protect_gui then syn.protect_gui(ScreenGui) end
	end)

	local camera = workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(1920, 1080)
	local initialW = math.min(680, math.max(1, viewport.X))
	local initialH = math.min(520, math.max(1, viewport.Y - 32))
	local MasterContainer = Create("Frame", {
		Name = "MasterContainer", Size = UDim2.fromOffset(initialW, initialH),
		Position = UDim2.new(0.5, -initialW / 2, 0.5, -initialH / 2), BackgroundTransparency = 1, Parent = ScreenGui,
	})

	-- Tooltips live outside the scrolling tab strip.
	local Tooltip = Create("TextLabel", {
		Name = "Tooltip", Size = UDim2.fromOffset(140, 24),
		BackgroundColor3 = Library.Theme.Element, TextColor3 = Library.Theme.Text,
		TextSize = 12, Visible = false, ZIndex = 40, Parent = MasterContainer,
	})
	Corner(Tooltip, 5, "element")
	Stroke(Tooltip, 0.5)
	local function hideTooltip()
		Tooltip.Visible = false
	end
	local function showTooltip(name, target)
		local p = target.AbsolutePosition - MasterContainer.AbsolutePosition
		Tooltip.Text = name
		Tooltip.BackgroundColor3 = Library.Theme.Element
		Tooltip.TextColor3 = Library.Theme.Text
		Tooltip.Position = UDim2.fromOffset(math.clamp(p.X, 0, math.max(0, MasterContainer.AbsoluteSize.X - 140)), p.Y + 45)
		Tooltip.Visible = true
	end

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
	local BUTTONS_W = (BTN_SIZE * 2) + BTN_GAP
	local EDGE_PAD = 6

	local TitleOverlay = Create("Frame", {
		Name = "TitleOverlay",
		Size = UDim2.fromOffset(TITLE_PILL_W, 42),
		Position = UDim2.new(0, 0, 0.5, -21),
		-- [6] the pill supplies the rail colour, so it is registered for tracking.
		BackgroundColor3 = RailColor(),
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = TopBar,
	})
	Corner(TitleOverlay, 10, "icon")
	DualStroke(TitleOverlay, 0.4, 0.65)
	-- The pill follows the hub background, not the generic element colour.
	table.insert(Library.TitleOverlays, TitleOverlay)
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
		BackgroundTransparency = 0,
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
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Library.Theme.Accent,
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
		BackgroundTransparency = 0,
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
		TabButtonsHolder.Size = UDim2.new(0, math.max(0, avail), 0, 48)
		SepRight.Position = UDim2.new(1, -(BUTTONS_W + EDGE_PAD + RAIL_W + 6), 0.5, -13)
	end
	track(TopBar:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncTitlebar))
	task.defer(syncTitlebar)

	Library.NotificationLog = Library.NotificationLog or {}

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
				local active = stayZoomed
			if type(active) == "function" then active = active() end
			zoomIcon(iconLabel, active and TOP_ICON_ZOOM or TOP_ICON_BASE)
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
		TrackElementBg(btn, "Element")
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
			local layer = ScreenGui:FindFirstChild("FloatLayer")
			if layer then layer.Visible = false end
			if rh then rh.Visible = false end
			MasterContainer.Size = UDim2.new(
				MasterContainer.Size.X.Scale, MasterContainer.Size.X.Offset, 0, 46
			)
		else
			if bf then bf.Visible = true end
			local layer = ScreenGui:FindFirstChild("FloatLayer")
			if layer then layer.Visible = true end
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



	local LogList = Create("ScrollingFrame", {
		Name = "NotificationList", Size = UDim2.new(1, -8, 1, -38),
		Position = UDim2.fromOffset(4, 36), BackgroundTransparency = 1,
		BorderSizePixel = 0, ScrollBarThickness = 3,
		ScrollBarImageColor3 = Library.Theme.Accent,
		CanvasSize = UDim2.fromOffset(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 12, Parent = NotifyBox,
	})
	Create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = LogList })
	local previousPages = {}
	local function refreshLog()
		for _, child in ipairs(LogList:GetChildren()) do
			if child:IsA("TextLabel") then child:Destroy() end
		end
		local log = Library.NotificationLog
		if #log == 0 then
			Create("TextLabel", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1,
				Text = "No notifications yet", TextColor3 = Library.Theme.SubText, TextSize = 13,
				Parent = LogList })
		else
			for i = #log, 1, -1 do
				local item = log[i]
				local row = Create("TextLabel", {
					Size = UDim2.new(1, -6, 0, 34), BackgroundColor3 = Library.Theme.Card,
					Text = "  " .. item.Text, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = #log - i,
					ZIndex = 13, Parent = LogList,
				})
				Corner(row, 5)
			end
		end
	end
	Library._IsLogViewerOpen = function() return LogViewerOpen end
	Library._SetLogViewerVisible = function(visible)
		visible = visible == true
		if visible == LogViewerOpen then return end
		LogViewerOpen = visible
		NotifyViewerFrame.Visible = visible
		if BellIcon then zoomIcon(BellIcon, visible and TOP_ICON_ZOOM or TOP_ICON_BASE) end
		if visible then
			table.clear(previousPages)
			for _, tab in ipairs(Window.Tabs) do
				previousPages[tab.Page] = tab.Page.Visible
				tab.Page.Visible = false
			end
			refreshLog()
		else
			for page, wasVisible in pairs(previousPages) do
				if page.Parent then page.Visible = wasVisible end
			end
			table.clear(previousPages)
		end
	end
	Library._ToggleLogViewer = function() Library._SetLogViewerVisible(not LogViewerOpen) end
	Library._RefreshLogViewer = function() if LogViewerOpen then refreshLog() end end
	Library._ShowToast = function(message, duration)
		local toast = Create("TextLabel", {
			Name = "Notification", Size = UDim2.fromOffset(280, 34),
			Position = UDim2.new(1, -292, 1, -46), BackgroundColor3 = Library.Theme.Card,
			TextColor3 = Library.Theme.Text, Text = tostring(message), TextSize = 13,
			TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 60, Parent = ScreenGui,
		})
		Corner(toast, 7)
		Create("UIStroke", { Color = Library.Theme.Border, Transparency = 0.45, Parent = toast })
		task.delay(math.clamp(tonumber(duration) or 3, 0.5, 30), function()
			if toast.Parent then toast:Destroy() end
		end)
	end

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
		Highlight:SetAttribute("ElysianColorRole", "Element")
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
			if n == 0 then return end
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
			if index == activeIndex then return end
			activeIndex = index
			for i, t in ipairs(tabs) do
				local on = (i == index)
				t.Page.Visible = on
				t.Label:SetAttribute("ElysianTextRole", on and "Text" or "SubText")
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
				Size = UDim2.new(1, 0, 1, 0),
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
			label.TextColor3 = Library.Theme.SubText
			label:SetAttribute("ElysianTextRole", "SubText")

			local entry = { Name = name, Btn = btn, Label = label, Page = page }
			table.insert(tabs, entry)
			relayout()

			btn.MouseButton1Click:Connect(function()
				for i, t in ipairs(tabs) do
					if t == entry then
						select(i)
						break
					end
				end
			end)

			if #tabs == 1 then
				activeIndex = 1
				page.Visible = true
				label.TextColor3 = Library.Theme.Text
				label:SetAttribute("ElysianTextRole", "Text")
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

			local hasKeybind = Opts.ShowKeybind == true or (Opts.Keybind ~= nil and Opts.Keybind ~= false)
			local defaultKey = Enum.KeyCode.Unknown
			if typeof(Opts.Keybind) == "EnumItem" then defaultKey = Opts.Keybind end
			local KeyObj: any = nil
			if hasKeybind then
				KeyObj = { Value = defaultKey }
				getgenv().Options[Flag .. "Keybind"] = KeyObj
				-- Keybinds are saved as Enum options and restored through the same
				-- schema check, so a stale key name is dropped rather than applied.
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

				RegisterOption(Flag .. "Keybind", KeyObj, "enum")
				BindBtn.MouseButton1Click:Connect(function()
					if Library._CancelBinding then Library._CancelBinding() end
					Library.BindingKey = true
					BindBtn.Text = "..."
					Library._CancelBinding = function()
						KeyObj:SetValue(KeyObj.Value)
						Library.BindingKey = false
						Library._BindingCapture, Library._CancelBinding = nil, nil
					end
					Library._BindingCapture = function(input)
						local key = input.KeyCode == Enum.KeyCode.Escape and Enum.KeyCode.Unknown or input.KeyCode
						Library.BindingKey = false
						Library._BindingCapture, Library._CancelBinding = nil, nil
						KeyObj:SetValue(key)
					end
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
				if self.Value == nv then return end
				self.Value = nv
				updateVisual()
				if Opts.Callback then Opts.Callback(nv) end
			end

			if hasKeybind and KeyObj then
				table.insert(Library._KeybindHandlers, { Key = KeyObj, Toggle = ToggleObj })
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
	local function CreateGroupbox(Title, Column, IconName, order)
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
			LayoutOrder = order or 0,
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

		local floating
		PopBtn.MouseButton1Click:Connect(function()
			if floating then
				Box.Parent = Column
				Box.Size = UDim2.new(1, -2, 0, 0)
				floating:Destroy()
				floating = nil
				PopIcon.Rotation = 0
			else
				local width = math.max(240, Box.AbsoluteSize.X)
				floating = Create("Frame", { Name = "FloatingGroupbox", Size = UDim2.fromOffset(width, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.new(0.5, -width / 2, 0.3, 0), BackgroundTransparency = 1, Parent = FloatLayer })
				Box.Size = UDim2.new(1, -2, 0, 0)
				Box.Parent = floating
				PopIcon.Rotation = 180
			end
		end)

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
		IconName = tostring(IconName or "box")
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
		TrackElementBg(TabBtn, "Element")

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
		local columnOrder = {0, 0}
		local function MakeColumn(xScale, index)
			local Col = Create("ScrollingFrame", {
				Size = UDim2.new(0.492, 0, 1, 0), Position = UDim2.new(xScale, 0, 0, 0),
				BackgroundTransparency = 1, ScrollBarThickness = 2, ScrollBarImageColor3 = Library.Theme.Accent,
				CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, Parent = TabPage,
			})
			Create("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = Col })
			return Col
		end
		local LeftCol, RightCol = MakeColumn(0, 1), MakeColumn(0.508, 2)
		local function nextLeft() columnOrder[1] += 1 return columnOrder[1] end
		local function nextRight() columnOrder[2] += 1 return columnOrder[2] end

		local function SelectTab()
			if Window._ActivePage == TabPage and not (Library._IsLogViewerOpen and Library._IsLogViewerOpen()) then return end
			Window._ActivePage = TabPage
			if Library._PlayClickSound then pcall(Library._PlayClickSound) end
			hideTooltip()

			if Library._IsLogViewerOpen and Library._IsLogViewerOpen() and Library._SetLogViewerVisible then
				Library._SetLogViewerVisible(false)
			end
			for _, t in ipairs(Window.Tabs) do
				if t.Page.Visible or (t._IsActive and t._IsActive()) then
					t.Page.Visible = false
					TweenService:Create(t.Btn, TI.Fade, { BackgroundTransparency = 0.50 }):Play()
					if t._SetActive then t._SetActive(false) end
				end
			end
			TabPage.Visible = true
			TweenService:Create(TabBtn, TI.Fade, { BackgroundTransparency = 0.35 }):Play()

			isActive = true
			setIconZoom(true)
			-- Bring the freshly selected tab into view inside the clipped strip.
			-- The clipped tab strip scrolls independently of the content.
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
			return CreateGroupbox(Title, LeftCol, IconName, nextLeft())
		end
		function Tab:AddRightGroupbox(Title, IconName)
			return CreateGroupbox(Title, RightCol, IconName, nextRight())
		end
		-- [4] Obsidian tabbox, available straight off a tab.
		function Tab:AddLeftTabbox()
			return ObsidianTabbox(LeftCol, nextLeft)
		end
		function Tab:AddRightTabbox()
			return ObsidianTabbox(RightCol, nextRight)
		end
		function Tab:AddTabbox()
			return ObsidianTabbox(LeftCol, nextLeft)
		end
		return Tab
	end

	-- [5] Bell now uses the same press effect as the other top-bar buttons.
	BellBtn.MouseButton1Click:Connect(function()
		if Library._ToggleLogViewer then Library._ToggleLogViewer() end
		pressTopBtn(BellBtn, BellIcon, function() return LogViewerOpen end)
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
	if type(Library.AutoloadConfig) == "string" and Library.AutoloadConfig ~= "" then
		task.defer(function()
			if not Library.Unloaded and Library.ScreenGui == ScreenGui then Library:LoadAutoloadConfig(Library.AutoloadConfig) end
		end)
	end

	-- Window movement and resizing run only while a pointer is down.
	local resize = Create("TextButton", {
		Name = "ResizeHandle", Size = UDim2.fromOffset(20, 20),
		Position = UDim2.new(1, -20, 1, -20), BackgroundTransparency = 1,
		Text = "◢", TextSize = 15, TextColor3 = Library.Theme.SubText,
		AutoButtonColor = false, ZIndex = 15, Parent = MasterContainer,
	})
	local dragMode, dragStart, startPos, startSize, touchInput
	local function beginDrag(input, mode)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		if mode == "resize" and isMinimized then return end
		dragMode, dragStart = mode, input.Position
		startPos, startSize = MasterContainer.Position, MasterContainer.Size
		touchInput = input.UserInputType == Enum.UserInputType.Touch and input or nil
	end
	track(TitleOverlay.InputBegan:Connect(function(input) beginDrag(input, "move") end))
	track(resize.InputBegan:Connect(function(input) beginDrag(input, "resize") end))
	track(UserInputService.InputChanged:Connect(function(input)
		if not dragMode then return end
		if touchInput then
			if input ~= touchInput then return end
		elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then return end
		local delta = input.Position - dragStart
		if dragMode == "move" then
			MasterContainer.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		else
			local camera = workspace.CurrentCamera
			local viewport = camera and camera.ViewportSize or Vector2.new(1920, 1080)
			local maxW, maxH = math.max(1, viewport.X), math.max(1, viewport.Y - 32)
			local width = math.clamp(startSize.X.Offset + delta.X, math.min(360, maxW), maxW)
			local height = math.clamp(startSize.Y.Offset + delta.Y, math.min(240, maxH), maxH)
			MasterContainer.Size = UDim2.fromOffset(width, height)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(input)
		if input == touchInput or (not touchInput and input.UserInputType == Enum.UserInputType.MouseButton1) then
			dragMode, touchInput = nil, nil
		end
	end))
	Library.SetUIVisible = function(selfOrVisible, visible)
		if visible == nil then visible = selfOrVisible end
		if Library.Unloaded then return end
		ScreenGui.Enabled = visible == true
		if Library._BlurEffect then Library._BlurEffect.Enabled = ScreenGui.Enabled end
		hideTooltip()
	end
	Library.ToggleUI = function() Library.SetUIVisible(not ScreenGui.Enabled) end
	track(UserInputService.InputBegan:Connect(function(input, processed)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if Library.BindingKey and Library._BindingCapture then
			Library._BindingCapture(input)
			return
		end
		if processed or UserInputService:GetFocusedTextBox() then return end
		if input.KeyCode == Library.ToggleKey then Library.ToggleUI() end
		for _, entry in ipairs(Library._KeybindHandlers) do
			if entry.Key.Value ~= Enum.KeyCode.Unknown and input.KeyCode == entry.Key.Value then
				entry.Toggle:SetValue(not entry.Toggle.Value)
			end
		end
	end))

	return Window, MasterContainer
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
	self.ScreenGui = nil
	self._BlurEffect = nil
	self._ShowToast = nil
	self._RefreshLogViewer = nil
	self._ToggleLogViewer = nil
	self._IsLogViewerOpen = nil
	self._SetLogViewerVisible = nil
	self.SetBackgroundImage = nil
	for _, name in ipairs({ "IconImages", "OutlineStrokes", "BorderLines", "ShadowStrokes", "GlassBackgrounds", "GroupboxBackgrounds", "ElementBackgrounds", "DividerFrames", "TextObjects", "TabIcons", "RailFrames", "GroupboxLines", "TitleOverlays", "ElementCorners", "WindowCorners", "IconCorners" }) do table.clear(self[name]) end
	if self.GroupboxHeaders then table.clear(self.GroupboxHeaders) end
	for flag, entry in pairs(self.Registry.Toggles) do
		if getgenv().Toggles[flag] == entry.Obj then getgenv().Toggles[flag] = nil end
	end
	for flag, entry in pairs(self.Registry.Options) do
		if getgenv().Options[flag] == entry.Obj then getgenv().Options[flag] = nil end
	end
	self.Registry = { Toggles = {}, Options = {} }
	self._PendingConfig = nil
	self.BindingKey = false
	self._BindingCapture, self._CancelBinding, self._KeybindHandlers = nil, nil, nil
	self.SetUIVisible = function() end
	self.ToggleUI = function() end
	self.Unloaded = true
end

return Library
