-- Upload the updated sourcelib.lua to your repository first.
local source = game:HttpGet("https://raw.githubusercontent.com/z7vkl/Elysian/refs/heads/main/Library_Source.lua")
local chunk, err = loadstring(source)
assert(chunk, err)
local Library = chunk()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local function getHumanoid()
	local char = LocalPlayer.Character
	if not char then return nil end
	return char:FindFirstChildOfClass("Humanoid")
end

local WalkSpeedValue = 16
local WalkSpeedEnabled = false

local function applyWalkSpeed()
	local hum = getHumanoid()
	if not hum then return end
	hum.WalkSpeed = WalkSpeedEnabled and WalkSpeedValue or 16
end

LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.25)
	applyWalkSpeed()
end)

RunService.Heartbeat:Connect(function()
	if not WalkSpeedEnabled then return end
	local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
	if hum and math.abs(hum.WalkSpeed - WalkSpeedValue) > 0.05 then
		hum.WalkSpeed = WalkSpeedValue
	end
end)

local Window = Library:CreateWindow({
	Title = "Elysian",
	ToggleKeybind = Enum.KeyCode.RightControl,
})

---------------------------------------------------------------------------
-- TAB 1 — General (globe)
---------------------------------------------------------------------------

local GeneralTab = Window:AddTab("globe")

local InfoBox = GeneralTab:AddLeftGroupbox("Info", "user")

local ProfileViewer = InfoBox:AddProfileViewer()
if ProfileViewer then
	ProfileViewer.Size = UDim2.new(1, 0, 0, 260)
end

InfoBox:AddDivider()
InfoBox:AddRichLabel('<font color="#FFFFFF"><b>This is a example Ui,</b></font>')
InfoBox:AddRichLabel('<font color="#FFFFFF"><b>Explore what you like the most about the Ui.</b></font>')

local InteractBox = GeneralTab:AddRightGroupbox("Interactive Elements", "settings")

InteractBox:AddSlider("CornerRadius", {
	Text = "Corner Radius",
	Min = 0,
	Max = 25,
	Default = 15,
	Rounding = 0,
	Callback = function(val)
		if Library.ApplyCornerRadius then
			Library:ApplyCornerRadius(val)
		end
	end,
})

InteractBox:AddInput("CustomNotifText", {
	Text = "Notification",
	Default = "Hello from Elysian!",
	Placeholder = "Type a message…",
})

InteractBox:AddButton({
	Text = "Trigger Notification",
	Func = function()
		local msg = (getgenv().Options.CustomNotifText and getgenv().Options.CustomNotifText.Value) or "Test"
		Library:Notify({
			Title = "Elysian",
			Content = tostring(msg),
			Duration = 3,
		})
	end,
})

InteractBox:AddDivider()

InteractBox:AddKeyPicker("MenuBind", {
	Text = "Toggle UI Keybind",
	Default = Enum.KeyCode.RightControl,
	ChangedCallback = function(key)
		Library.ToggleKey = key
	end,
})

InteractBox:AddSlider("DragSmoothness", {
	Text = "UI Drag Smoothness",
	Min = 0,
	Max = 1,
	Default = 0.12,
	Rounding = 2,
	Callback = function(val)
		Library.DragSmoothness = val
	end,
})

InteractBox:AddButton({
	Text = "Unload Library",
	Func = function()
		Library:Unload()
	end,
})

---------------------------------------------------------------------------
-- TAB 2 — Visual (eye)
---------------------------------------------------------------------------

local VisualTab = Window:AddTab("eye")

local SpecialBox = VisualTab:AddLeftGroupbox("Special Features", "box")

SpecialBox:AddSlider("WalkSpeed", {
	Text = "Walkspeed",
	Min = 16,
	Max = 200,
	Default = 16,
	Rounding = 0,
	Callback = function(val)
		WalkSpeedValue = val
		if WalkSpeedEnabled then
			applyWalkSpeed()
		end
	end,
})

SpecialBox:AddToggle("WalkSpeedToggle", {
	Text = "Walkspeed",
	Default = false,
	ShowKeybind = true,
	Keybind = Enum.KeyCode.LeftControl,
	Callback = function(state)
		WalkSpeedEnabled = state
		applyWalkSpeed()
	end,
})

SpecialBox:AddDivider()

SpecialBox:AddDropdown("FontFace", {
	Text = "Font Face",
	Values = { "Gotham", "GothamBold", "SourceSans", "SourceSansBold", "Nunito", "Arial", "Code", "Highway" },
	Default = "Gotham",
	Callback = function(name)
		if Enum.Font[name] then
			Library.Theme.Font = Enum.Font[name]
			for _, t in ipairs(Library.TextObjects or {}) do
				if t and t.Parent then
					pcall(function() t.Font = Library.Theme.Font end)
				end
			end
		end
	end,
})

local ColoursBox = VisualTab:AddRightGroupbox("Colours", "box")

ColoursBox:AddColorPicker("AccentColour", {
	Title = "Accent Colour",
	Default = Library.Theme.Accent,
	Callback = function(c)
		Library.Theme.Accent = c
		for _, img in ipairs(Library.IconImages or {}) do
			if img and img.Parent then img.ImageColor3 = c end
		end
		for _, img in ipairs(Library.TabIcons or {}) do
			if img and img.Parent then img.ImageColor3 = c end
		end
		for _, d in ipairs(Library.DividerFrames or {}) do
			if d and d.Parent then d.BackgroundColor3 = c end
		end
	end,
})

ColoursBox:AddColorPicker("BackgroundColour", {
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

ColoursBox:AddColorPicker("MainColour", {
	Title = "Main Colour / Cards",
	Default = Library.Theme.Card,
	Callback = function(c)
		Library.Theme.Card = c
		for _, f in ipairs(Library.GroupboxBackgrounds or {}) do
			if f and f.Parent then f.BackgroundColor3 = c end
		end
		for _, f in ipairs(Library.ElementBackgrounds or {}) do
			if f and f.Parent then f.BackgroundColor3 = c end
		end
	end,
})

ColoursBox:AddColorPicker("OutlineColour", {
	Title = "Outline Colour",
	Default = Library.Theme.Border,
	Callback = function(c)
		Library.Theme.Border = c
		for _, s in ipairs(Library.OutlineStrokes or {}) do
			if s and s.Parent and s:IsA("UIStroke") then
				s.Color = c
			end
		end
		for _, f in ipairs(Library.BorderLines or {}) do
			if f and f.Parent then
				f.BackgroundColor3 = c
			end
		end
	end,
})

ColoursBox:AddColorPicker("FontColour", {
	Title = "Font Colour",
	Default = Library.Theme.Text,
	Callback = function(c)
		Library.Theme.Text = c
		for _, t in ipairs(Library.TextObjects or {}) do
			if t and t.Parent then t.TextColor3 = c end
		end
	end,
})

-- Default ESP
local DefaultEsp = VisualTab:AddLeftGroupbox("Default ESP", "eye")
local EspTabs = DefaultEsp:AddTabbox()
local Test1 = EspTabs:AddTab("Test 1")
Test1:AddLabel("Test 1")
local Test2 = EspTabs:AddTab("Test 2")
Test2:AddLabel("Test 2")

---------------------------------------------------------------------------
-- TAB 3 — Settings
---------------------------------------------------------------------------

local SettingsTab = Window:AddTab("settings")

local ConfigBox = SettingsTab:AddLeftGroupbox("Configuration", "box")

ConfigBox:AddInput("ConfigName", {
	Text = "Config Name",
	Default = "default",
	Placeholder = "myconfig",
})

local ConfigDropdown
local AutoloadLabel
local refreshConfigList

ConfigBox:AddButton({
	Text = "Create Config",
	Func = function()
		local name = (getgenv().Options.ConfigName and getgenv().Options.ConfigName.Value) or "default"
		name = tostring(name):gsub("[^%w%-%_]", "")
		if name == "" then
			Library:Notify("Invalid config name", 2)
			return
		end
		Library:SaveConfig(name)
		refreshConfigList()
	end,
})

ConfigBox:AddDivider()
ConfigBox:AddLabel("Configs List")

ConfigDropdown = ConfigBox:AddDropdown("ConfigList", {
	Text = "Select Config",
	Values = {},
	Default = nil,
})

local function listConfigs()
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

refreshConfigList = function()
	local list = listConfigs()
	if ConfigDropdown.SetValues then
		ConfigDropdown:SetValues(list)
	end
	if #list > 0 and ConfigDropdown.SetValue and (ConfigDropdown.Value == nil or ConfigDropdown.Value == "") then
		ConfigDropdown:SetValue(list[1])
	end
end

ConfigBox:AddButton({
	Text = "Load Config",
	Func = function()
		local name = ConfigDropdown.Value
		if not name or name == "" then
			Library:Notify("Select a config first", 2)
			return
		end
		Library:LoadConfig(name)
	end,
})

ConfigBox:AddButton({
	Text = "Overwrite Config",
	Func = function()
		local name = ConfigDropdown.Value
		if not name or name == "" then
			Library:Notify("Select a config first", 2)
			return
		end
		Library:SaveConfig(name)
	end,
})

ConfigBox:AddButton({
	Text = "Delete Config",
	Func = function()
		local name = ConfigDropdown.Value
		if not name or name == "" then
			Library:Notify("Select a config first", 2)
			return
		end
		local path = Library.ConfigsFolder .. "/" .. name .. ".json"
		if isfile and isfile(path) and delfile then
			delfile(path)
			Library:Notify("Deleted: " .. name, 2)
			refreshConfigList()
		else
			Library:Notify("Could not delete config", 2)
		end
	end,
})

ConfigBox:AddButton({
	Text = "Refresh List",
	Func = function()
		refreshConfigList()
		Library:Notify("Config list refreshed", 1.5)
	end,
})

ConfigBox:AddButton({
	Text = "Set As Autoload",
	Func = function()
		local name = ConfigDropdown.Value
		if not name or name == "" then
			Library:Notify("Select a config first", 2)
			return
		end
		Library.AutoloadConfig = name
		if writefile then
			pcall(function()
				if isfolder and not isfolder(Library.ConfigsFolder) then
					makefolder(Library.ConfigsFolder)
				end
				writefile(Library.ConfigsFolder .. "/_autoload.txt", name)
			end)
		end
		if AutoloadLabel and AutoloadLabel.SetText then
			AutoloadLabel:SetText("Current Auto Load: " .. name)
		end
		Library:Notify("Autoload set: " .. name, 2)
	end,
})

ConfigBox:AddButton({
	Text = "Reset Autoload",
	Func = function()
		Library.AutoloadConfig = nil
		if isfile and delfile and isfile(Library.ConfigsFolder .. "/_autoload.txt") then
			pcall(function() delfile(Library.ConfigsFolder .. "/_autoload.txt") end)
		end
		if AutoloadLabel and AutoloadLabel.SetText then
			AutoloadLabel:SetText("Current Auto Load: None")
		end
		Library:Notify("Autoload cleared", 2)
	end,
})

AutoloadLabel = ConfigBox:AddLabel("Current Auto Load: None")

ConfigBox:AddDivider()
ConfigBox:AddLabel("Config JSON")

ConfigBox:AddInput("ConfigJSON", {
	Text = "JSON",
	Default = "",
	Placeholder = "Paste config JSON here…",
})

ConfigBox:AddButton({
	Text = "Import JSON",
	Func = function()
		local raw = (getgenv().Options.ConfigJSON and getgenv().Options.ConfigJSON.Value) or ""
		if raw == "" then
			Library:Notify("JSON is empty", 2)
			return
		end
		local ok, data = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if not ok or type(data) ~= "table" then
			Library:Notify("Invalid JSON", 2)
			return
		end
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
		Library:Notify("JSON imported", 2)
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
		local encoded = HttpService:JSONEncode(data)
		if getgenv().Options.ConfigJSON and getgenv().Options.ConfigJSON.SetValue then
			getgenv().Options.ConfigJSON:SetValue(encoded)
		end
		if setclipboard then
			pcall(setclipboard, encoded)
			Library:Notify("Exported & copied to clipboard", 2)
		else
			Library:Notify("Exported to JSON box", 2)
		end
	end,
})

SettingsTab:AddRightGroupbox("Info", "box"):AddLabel("Configs save to the ElysianConfigs folder.")

task.defer(function()
	refreshConfigList()
	local autoloadPath = Library.ConfigsFolder .. "/_autoload.txt"
	if isfile and readfile and isfile(autoloadPath) then
		local name = readfile(autoloadPath)
		if type(name) == "string" and name ~= "" then
			Library.AutoloadConfig = name
			if AutoloadLabel and AutoloadLabel.SetText then
				AutoloadLabel:SetText("Current Auto Load: " .. name)
			end
			Library:LoadConfig(name)
		end
	end
end)

Library:Notify({
	Title = "Elysian",
	Content = "Library loaded successfully.",
	Duration = 3,
})
