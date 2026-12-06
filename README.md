# UELinoriaCustom

Custom fork of [cloudsense-pub/UELinoriaLib](https://github.com/cloudsense-pub/UELinoriaLib) (UE / Unnamed Enhancements style Linoria).

## Changes
- **Centered tabs** — tab bar uses horizontal center alignment
- **Menu logo background** — transparent logo sits behind the content area
- **Accent tint** — logo `ImageColor3` follows `Library.AccentColor` (change theme to red → logo becomes red, no locked black plate)
- Default UE colors kept (`MainColor`, `BackgroundColor`, blue `AccentColor`)

## Structure
```
Library.lua
Example.lua
README.md
addons/
  ThemeManager.lua
  SaveManager.lua
assets/
  logo.png          # transparent white logo (black removed)
```

## Usage
```lua
local repo = "https://raw.githubusercontent.com/YOUR_USER/YOUR_REPO/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

-- optional remote logo (otherwise embedded PNG is used)
-- Library.LogoUrl = repo .. "assets/logo.png"

local Window = Library:CreateWindow({
    Title = "my menu",
    Center = true,
    AutoShow = true,
    TabPadding = 8,
})
```

## Logo notes
- `assets/logo.png` is white on **transparent** background
- Roblox multiplies `ImageColor3` over white → logo matches accent
- Embedded base64 fallback writes `UEL_MenuLogo.png` via `writefile` + `getcustomasset` when available

## Credits
- Original LinoriaLib — Inori / violin-suzutsuki / wally
- UE visual direction — F3kel666 / c98j (Unnamed Enhancements)
- UELinoriaLib base — cloudsense-pub / AT9M fix
