-- Still in Development.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

-- Load Library 
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/z7vkl/Elysian/refs/heads/main/Library.lua"))()

-- Remove notification sound
Library.NotifySoundId = ""

local Window = Library:CreateWindow({
	Title = "Elysian",
	ToggleKeybind = Enum.KeyCode.RightControl,
})

--  Helpers
local function getHumanoid()
	local char = LocalPlayer.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local WalkSpeedValue = 16
local WalkSpeedEnabled = false
local ThirdPersonEnabled = false
local FOVValue = 70

-- Infinite Yield–style walkspeed: keep applying while enabled
RunService.Heartbeat:Connect(function()
	if not WalkSpeedEnabled then return end
	local hum = getHumanoid()
	if hum and hum.WalkSpeed ~= WalkSpeedValue then
		hum.WalkSpeed = WalkSpeedValue
	end
end)

LocalPlayer.CharacterAdded:Connect(function(char)
	task.wait(0.3)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		if WalkSpeedEnabled then
			hum.WalkSpeed = WalkSpeedValue
		end
	end
end)

-- TAB 1 — Home 
local HomeTab = Window:AddTab("home")

-- Left: Profile
local ProfileBox = HomeTab:AddLeftGroupbox("Profile", "user")
local ProfileViewer = ProfileBox:AddProfileViewer()
ProfileViewer.Size = UDim2.new(1, 0, 0, 260)
ProfileBox:AddDivider()
ProfileBox:AddRichLabel('<font color="#FFFFFF"><b>This is a example Ui. Bold White accent colour.</b></font>')

-- Right: Interactive Features
local InteractiveBox = HomeTab:AddRightGroupbox("Interactive Features", "activity")

InteractiveBox:AddSlider("WalkSpeed", {
	Text = "Walkspeed",
	Min = 0,
	Max = 200,
	Default = 16,
	Rounding = 0,
	Callback = function(val)
		WalkSpeedValue = val
		if WalkSpeedEnabled then
			local hum = getHumanoid()
			if hum then hum.WalkSpeed = val end
		end
	end,
})

InteractiveBox:AddToggle("WalkSpeedToggle", {
	Text = "Walkspeed",
	Default = false,
	ShowKeybind = true,
	Keybind = Enum.KeyCode.Unknown,
	Callback = function(state)
		WalkSpeedEnabled = state
		local hum = getHumanoid()
		if hum then
			hum.WalkSpeed = state and WalkSpeedValue or 16
		end
	end,
})

InteractiveBox:AddButton({
	Text = "Unload UI",
	Func = function()
		Library:Unload()
	end,
})

-- TAB 2 — Visuals 
local VisualsTab = Window:AddTab("eye")

-- Left: Menu
local MenuBox = VisualsTab:AddLeftGroupbox("Menu", "settings")

MenuBox:AddKeyPicker("MenuBind", {
	Text = "Toggle UI Keybind",
	Default = Enum.KeyCode.RightControl,
	ChangedCallback = function(key)
		Library.ToggleKey = key
	end,
})

MenuBox:AddSlider("DragSmoothness", {
	Text = "Drag Smoothness",
	Min = 0,
	Max = 0.5,
	Default = 0.12,
	Rounding = 2,
	Callback = function(val)
		Library.DragSmoothness = val
	end,
})

MenuBox:AddDivider()

MenuBox:AddToggle("ThirdPerson", {
	Text = "Third Person View",
	Default = false,
	ShowKeybind = true,
	Keybind = Enum.KeyCode.Unknown,
	Callback = function(state)
		ThirdPersonEnabled = state
		local hum = getHumanoid()
		if not hum then return end
		if state then
			LocalPlayer.CameraMode = Enum.CameraMode.Classic
			LocalPlayer.CameraMinZoomDistance = 8
			LocalPlayer.CameraMaxZoomDistance = 32
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		else
			LocalPlayer.CameraMinZoomDistance = 0.5
			LocalPlayer.CameraMaxZoomDistance = 128
		end
	end,
})

MenuBox:AddSlider("FOV", {
	Text = "Field of View",
	Min = 40,
	Max = 120,
	Default = 70,
	Rounding = 0,
	Callback = function(val)
		FOVValue = val
		local cam = workspace.CurrentCamera
		if cam then cam.FieldOfView = val end
	end,
})

-- Right: General
local GeneralBox = VisualsTab:AddRightGroupbox("General", "box")

GeneralBox:AddSlider("CornerRadius", {
	Text = "Corner Radius",
	Min = 0,
	Max = 24,
	Default = 15,
	Rounding = 0,
	Callback = function(val)
		Library.CornerRadius = val
		for _, corner in ipairs(Library.WindowCorners or {}) do
			if corner and corner.Parent then
				corner.CornerRadius = UDim.new(0, val)
			end
		end
	end,
})

GeneralBox:AddToggle("EnableNotifications", {
	Text = "Enable Notifications",
	Default = true,
	ShowKeybind = true,
	Keybind = Enum.KeyCode.Unknown,
	Callback = function(state)
		getgenv().EnableLogs = state
	end,
})

GeneralBox:AddButton({
	Text = "Trigger Notification",
	Func = function()
		if getgenv().EnableLogs ~= false then
			Library:Notify({
				Title = "Elysian",
				Content = "You pressed the example button!",
				Duration = 3,
			})
		end
	end,
})

GeneralBox:AddDivider()

GeneralBox:AddDropdown("FontFace", {
	Text = "Font Face",
	Values = { "Gotham", "GothamBold", "SourceSans", "SourceSansBold", "Cartoon", "Code", "Arcade", "Legacy" },
	Default = "Gotham",
	Callback = function(val)
		if Enum.Font[val] then
			Library.Theme.Font = Enum.Font[val]
			for _, t in ipairs(Library.TextObjects or {}) do
				if t and t.Parent then
					pcall(function() t.Font = Library.Theme.Font end)
				end
			end
		end
	end,
})

GeneralBox:AddColorPicker("AccentColor", {
	Title = "Accent Colour",
	Default = Library.Theme.Accent,
	Callback = function(c)
		Library.Theme.Accent = c
		for _, img in ipairs(Library.IconImages or {}) do
			if img and img.Parent then img.ImageColor3 = c end
		end
		for _, d in ipairs(Library.DividerFrames or {}) do
			if d and d.Parent then d.BackgroundColor3 = c end
		end
	end,
})

GeneralBox:AddColorPicker("BackgroundColor", {
	Title = "Background Colour",
	Default = Library.Theme.Main,
	Callback = function(c)
		Library.Theme.Main = c
		Library.Theme.TopBar = c
		for _, f in ipairs(Library.GlassBackgrounds or {}) do
			if f and f.Parent then f.BackgroundColor3 = c end
		end
	end,
})

GeneralBox:AddColorPicker("FontColor", {
	Title = "Font Colour",
	Default = Library.Theme.Text,
	Callback = function(c)
		Library.Theme.Text = c
		for _, t in ipairs(Library.TextObjects or {}) do
			if t and t.Parent then t.TextColor3 = c end
		end
		for _, img in ipairs(Library.TabIcons or {}) do
			if img and img.Parent then img.ImageColor3 = c end
		end
	end,
})

-- TAB 3 — Settings 
local SettingsTab = Window:AddTab("settings")

local ConfigBox = SettingsTab:AddLeftGroupbox("Configuration", "settings")

local ConfigNameInput = ConfigBox:AddInput("ConfigName", {
	Text = "Config Name",
	Default = "",
	Placeholder = "Enter config name...",
})

ConfigBox:AddButton({
	Text = "Create Config",
	Func = function()
		local name = (getgenv().Options.ConfigName and getgenv().Options.ConfigName.Value) or ""
		name = tostring(name):gsub("^%s+", ""):gsub("%s+$", "")
		if name == "" then
			Library:Notify({ Title = "Config", Content = "Enter a config name first.", Duration = 2 })
			return
		end
		Library:SaveConfig(name)
		refreshConfigList()
	end,
})

ConfigBox:AddDivider()

local function getConfigList()
	local list = {}
	if isfolder and listfiles and isfolder(Library.ConfigsFolder) then
		for _, path in ipairs(listfiles(Library.ConfigsFolder)) do
			local name = path:match("([^/\\]+)%.json$")
			if name then table.insert(list, name) end
		end
	end
	table.sort(list)
	return list
end

local ConfigDropdown = ConfigBox:AddDropdown("ConfigsList", {
	Text = "Configs List",
	Values = getConfigList(),
	Default = nil,
})

function refreshConfigList()
	local list = getConfigList()
	if ConfigDropdown and ConfigDropdown.SetValues then
		ConfigDropdown:SetValues(list)
	end
end

ConfigBox:AddButton({
	Text = "Load Config",
	Func = function()
		local name = getgenv().Options.ConfigsList and getgenv().Options.ConfigsList.Value
		if not name or name == "" then
			Library:Notify({ Title = "Config", Content = "Select a config first.", Duration = 2 })
			return
		end
		Library:LoadConfig(name)
	end,
})

ConfigBox:AddButton({
	Text = "Overwrite Config",
	Func = function()
		local name = getgenv().Options.ConfigsList and getgenv().Options.ConfigsList.Value
		if not name or name == "" then
			Library:Notify({ Title = "Config", Content = "Select a config first.", Duration = 2 })
			return
		end
		Library:SaveConfig(name)
	end,
})

ConfigBox:AddButton({
	Text = "Delete Config",
	Func = function()
		local name = getgenv().Options.ConfigsList and getgenv().Options.ConfigsList.Value
		if not name or name == "" then
			Library:Notify({ Title = "Config", Content = "Select a config first.", Duration = 2 })
			return
		end
		local path = Library.ConfigsFolder .. "/" .. name .. ".json"
		if isfile and isfile(path) and delfile then
			delfile(path)
			Library:Notify({ Title = "Config", Content = "Deleted: " .. name, Duration = 2 })
			refreshConfigList()
		else
			Library:Notify({ Title = "Config", Content = "Could not delete config.", Duration = 2 })
		end
	end,
})

ConfigBox:AddButton({
	Text = "Refresh List",
	Func = function()
		refreshConfigList()
		Library:Notify({ Title = "Config", Content = "Config list refreshed.", Duration = 1.5 })
	end,
})

ConfigBox:AddButton({
	Text = "Set As Autoload",
	Func = function()
		local name = getgenv().Options.ConfigsList and getgenv().Options.ConfigsList.Value
		if not name or name == "" then
			Library:Notify({ Title = "Config", Content = "Select a config first.", Duration = 2 })
			return
		end
		Library.AutoloadConfig = name
		if writefile then
			pcall(function()
				writefile(Library.ConfigsFolder .. "/_autoload.txt", name)
			end)
		end
		if AutoloadLabel then
			AutoloadLabel:SetText("Current Auto Load: " .. name)
		end
		Library:Notify({ Title = "Config", Content = "Autoload set: " .. name, Duration = 2 })
	end,
})

ConfigBox:AddButton({
	Text = "Reset Autoload",
	Func = function()
		Library.AutoloadConfig = nil
		if isfile and delfile and isfile(Library.ConfigsFolder .. "/_autoload.txt") then
			pcall(function() delfile(Library.ConfigsFolder .. "/_autoload.txt") end)
		end
		if AutoloadLabel then
			AutoloadLabel:SetText("Current Auto Load: None")
		end
		Library:Notify({ Title = "Config", Content = "Autoload reset.", Duration = 2 })
	end,
})

local AutoloadLabel = ConfigBox:AddLabel("Current Auto Load: None")

-- Load saved autoload name if present
if isfile and readfile and isfile(Library.ConfigsFolder .. "/_autoload.txt") then
	local ok, name = pcall(readfile, Library.ConfigsFolder .. "/_autoload.txt")
	if ok and type(name) == "string" and name ~= "" then
		Library.AutoloadConfig = name
		AutoloadLabel:SetText("Current Auto Load: " .. name)
	end
end

ConfigBox:AddDivider()

ConfigBox:AddInput("ConfigJSON", {
	Text = "Config JSON",
	Default = "",
	Placeholder = "Paste JSON here...",
})

ConfigBox:AddButton({
	Text = "Import JSON",
	Func = function()
		local raw = getgenv().Options.ConfigJSON and getgenv().Options.ConfigJSON.Value
		if not raw or tostring(raw) == "" then
			Library:Notify({ Title = "Config", Content = "Paste JSON first.", Duration = 2 })
			return
		end
		local ok, data = pcall(function()
			return HttpService:JSONDecode(tostring(raw))
		end)
		if not ok or type(data) ~= "table" then
			Library:Notify({ Title = "Config", Content = "Invalid JSON.", Duration = 2 })
			return
		end
		-- Apply like LoadConfig
		for flag, val in pairs(data.Options or {}) do
			local opt = getgenv().Options[flag]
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
			local tog = getgenv().Toggles[flag]
			if tog and tog.SetValue then
				tog:SetValue(val)
			end
		end
		Library:Notify({ Title = "Config", Content = "JSON imported.", Duration = 2 })
	end,
})

ConfigBox:AddButton({
	Text = "Export JSON",
	Func = function()
		local data = { Toggles = {}, Options = {} }
		for flag, obj in pairs(getgenv().Toggles or {}) do
			data.Toggles[flag] = obj.Value
		end
		for flag, obj in pairs(getgenv().Options or {}) do
			local val = obj.Value
			if typeof(val) == "Color3" then
				data.Options[flag] = { R = val.R, G = val.G, B = val.B, _type = "Color3" }
			elseif typeof(val) == "EnumItem" then
				data.Options[flag] = { Name = val.Name, _type = "Enum" }
			else
				data.Options[flag] = val
			end
		end
		local json = HttpService:JSONEncode(data)
		if setclipboard then
			setclipboard(json)
			Library:Notify({ Title = "Config", Content = "JSON copied to clipboard.", Duration = 2 })
		else
			if getgenv().Options.ConfigJSON and getgenv().Options.ConfigJSON.SetValue then
				getgenv().Options.ConfigJSON:SetValue(json)
			end
			Library:Notify({ Title = "Config", Content = "JSON written to input (clipboard unavailable).", Duration = 2 })
		end
	end,
})

-- Autoload on start
if Library.AutoloadConfig and Library.AutoloadConfig ~= "" then
	task.defer(function()
		Library:LoadConfig(Library.AutoloadConfig)
	end)
end

Library:Notify({
	Title = "Elysian",
	Content = "Library loaded successfully.",
	Duration = 3,
})
