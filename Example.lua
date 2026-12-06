--[[
  UELinoriaCustom Example
  Centered tabs + accent-tinted menu logo
]]

local repo = "https://raw.githubusercontent.com/YOUR_USER/YOUR_REPO/main/"

local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

-- Optional: override logo from your github raw url (transparent PNG)
-- Library.LogoUrl = repo .. "assets/logo.png"

local Options = getgenv().Options
local Toggles = getgenv().Toggles

Library.ShowToggleFrameInKeybinds = true
Library.ShowCustomCursor = true
Library.NotifySide = "Left"

local Window = Library:CreateWindow({
    Title = "ue linoria custom",
    Center = true,
    AutoShow = true,
    Resizable = true,
    ShowCustomCursor = true,
    NotifySide = "Left",
    TabPadding = 8,
    MenuFadeTime = 0.2,
})

local Tabs = {
    Main = Window:AddTab("main"),
    World = Window:AddTab("world"),
    Esp = Window:AddTab("esp"),
    Settings = Window:AddTab("settings"),
}

local Box = Tabs.Main:AddLeftGroupbox("Body Aim")
Box:AddToggle("BodyAim_Enabled", {
    Text = "Enabled",
    Default = false,
}):AddKeyPicker("BodyAim_Key", {
    Default = "X",
    Mode = "Toggle",
    SyncToggleState = true,
    Text = "Toggle Body Aim",
})

Box:AddLabel("Place Mark"):AddKeyPicker("PlaceMark_Key", {
    Default = "C",
    Mode = "Toggle",
    Text = "Toggle Mark",
})

Box:AddButton({
    Text = "Clear Mark",
    Func = function()
        Library:Notify("Mark cleared", 2)
    end,
})

local Right = Tabs.Main:AddRightGroupbox("Info")
Right:AddLabel("Tabs are centered")
Right:AddLabel("Logo tints with accent color")
Right:AddLabel("RightShift = menu")

-- Theme / config
ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
ThemeManager:SetFolder("UELinoriaCustom")
SaveManager:SetFolder("UELinoriaCustom")
SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)
SaveManager:LoadAutoloadConfig()

Library:Notify("UELinoriaCustom loaded", 3)
