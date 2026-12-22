<img width="728" height="463" alt="image" src="https://github.com/user-attachments/assets/f14014d5-b70d-4ae7-b5e4-76e884bd5940" />
# Limprary

An animated, themeable UI library for Roblox, styled like a dark code editor.

**Version 1.3.0**

![Limprary preview](Limprary_preview.png)

- Toggles, sliders, dropdowns, keybinds, color pickers and more
- Images, Roblox avatars, live player lists and 3D model viewers
- 9 color themes plus a custom hue slider, saved between sessions
- Tabs that resize themselves to fit
- Built-in settings tab with menu key, animations, themes and unload

## Contents

- [Install](#install)
- [Quick start](#quick-start)
- [Window](#window)
- [Tabs](#tabs)
- [Widgets](#widgets)
- [Images](#images)
- [Avatars and players](#avatars-and-players)
- [3D viewers](#3d-viewers)
- [Game info](#game-info)
- [Notifications](#notifications)
- [Flags](#flags)
- [Themes](#themes)
- [Helper functions](#helper-functions)
- [Executor support](#executor-support)
- [Changelog](#changelog)

## Install

Put this at the top of your script:

```lua
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Limpanakacarrot/limprary/main/Limprary.lua"))()
```

## Quick start

```lua
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Limpanakacarrot/limprary/main/Limprary.lua"))()

local Window = Library:CreateWindow({
    Title = "My Script",
    Id = "MyScript",
    MenuKey = Enum.KeyCode.R,
    Profile = true,
})

local Main = Window:AddTab("Main")

Main:AddSection("Farming")

Main:AddToggle({
    Title = "Auto Farm",
    Description = "Farms the nearest target",
    Default = false,
    Flag = "Farm",
    Callback = function(on)
        print("Auto Farm:", on)
    end,
})

Main:AddButton({
    Title = "Say hello",
    ButtonText = "Run",
    Callback = function()
        Window:Notify({Title = "Hello", Text = "Limprary is working.", Type = "Success"})
    end,
})

Window:AddSettingsTab()
```

Press **R** to show or hide the window.

## Window

```lua
local Window = Library:CreateWindow({
    Title = "My Script",
    Id = "MyScript",
    Size = Vector2.new(720, 460),
    MenuKey = Enum.KeyCode.R,
    Hue = nil,
    Icon = 123456789,
    Profile = true,
    Emblem = {Text = "-", Sub = "WINS"},
    Animations = true,
})
```

| Option | Default | What it does |
| --- | --- | --- |
| `Title` | `"Limprary"` | Text in the title bar |
| `Id` | same as `Title` | Unique name. Running the script again unloads the old copy with the same `Id` |
| `Size` | `720 x 460` | Window size as a `Vector2` |
| `MenuKey` | `R` | Key that shows or hides the window |
| `Hue` | `nil` | `nil` uses the saved theme, or Midnight if none is saved. `0`-`360` sets a color |
| `Icon` | none | Title bar icon: asset id, `rbxassetid://` or `https://` URL |
| `Profile` | `false` | Shows your player card at the bottom of the sidebar |
| `Emblem` | none | Animated emblem in the sidebar. Hides itself if the tabs need the space |
| `Animations` | `true` | Moving pixels, glow and emblem animation |

**Methods**

```lua
Window:Toggle()              -- show or hide
Window:Toggle(true)          -- force it open
Window:SelectTab("Main")
Window:SetTheme(212)         -- 0-360, or nil for the default theme
Window:SetAnimations(false)
Window:Unload()              -- close the UI and disconnect everything

Window:OnUnload(function()   -- runs when the UI unloads; stop your loops here
    print("Unloaded")
end)
```

If you used an emblem, you can update it at any time:

```lua
Window.Emblem:SetText("12")
Window.Emblem:SetSub("WINS")
```

`Window.Running` turns `false` on unload, which makes it handy for loops:

```lua
task.spawn(function()
    while Window.Running do
        if Window.Flags.Farm then
            -- your code
        end
        task.wait(0.5)
    end
end)
```

## Tabs

```lua
local Main = Window:AddTab("Main")
local Shop = Window:AddTab("Shop", {Icon = 123456789})
local Tinted = Window:AddTab("Tinted", {Icon = 123456789, IconTint = true})  -- icon uses the theme color
```

For a fully custom page, use `Raw`. You get an empty frame to parent your own UI to:

```lua
local Custom = Window:AddTab("Custom", {Raw = true})

local frame = Instance.new("Frame")
frame.Size = UDim2.new(1, 0, 1, 0)
frame.Parent = Custom.Page
```

## Widgets

Most widgets with a value have `:Set(value)`, and their current value is in `.Value`.
Pass `true` as the second argument to change it **without** running the callback:

```lua
toggle:Set(true)
toggle:Set(true, true)  -- silent
```

### Section, label and divider

```lua
Main:AddSection("Farming")

local label = Main:AddLabel("Waiting...")
label:Set("Ready")

Main:AddDivider()
```

### Paragraph

```lua
local info = Main:AddParagraph({
    Title = "About",
    Text = "Long text wraps and the card grows to fit. <b>Rich text</b> works too.",
})

info:Set("New title", "New text")
```

### Toggle

```lua
local toggle = Main:AddToggle({
    Title = "Auto Mine",
    Description = "Mines the nearest ore",
    Default = false,
    Flag = "Mine",
    Callback = function(on)
        print(on)
    end,
})
```

Add sliders inside a toggle. They slide open when it is switched on:

```lua
toggle:AddSlider({
    Title = "Range",
    Min = 5,
    Max = 60,
    Default = 24,
    Flag = "MineRange",
})
```

### Slider

```lua
local slider = Main:AddSlider({
    Title = "Walk Speed",
    Min = 16,
    Max = 100,
    Step = 1,
    Default = 16,
    Flag = "WalkSpeed",
    Callback = function(value)
        print(value)
    end,
})
```

You can also type a number straight into the box.

### Button

```lua
local button = Main:AddButton({
    Title = "Teleport",
    Description = "Go back to spawn",
    ButtonText = "Go",
    Callback = function()
        print("Clicked")
    end,
})

button:SetText("Done")
```

### Textbox

```lua
Main:AddTextbox({
    Title = "Player",
    Description = "Name to follow",
    Placeholder = "username",
    Default = "",
    Flag = "Target",
    Callback = function(text)
        print(text)
    end,
})
```

The callback runs when the box loses focus.

### Keybind

```lua
Main:AddKeybind({
    Title = "Dash",
    Default = Enum.KeyCode.Q,
    Flag = "DashKey",
    OnPress = function()
        print("Dash!")
    end,
    Callback = function(newKey)
        print("Now bound to", newKey)
    end,
})
```

`OnPress` runs when the key is pressed. `Callback` runs when the user picks a new key. Escape cancels.

### Chips

```lua
Main:AddChips({
    Title = "Mode",
    Options = {"Nearest", "Rarest", "Random"},
    Default = "Nearest",
    Flag = "Mode",
    Callback = function(option)
        print(option)
    end,
})
```

### Dropdown

```lua
local island = Main:AddDropdown({
    Title = "Island",
    Options = {"Spawn", "Cave", "Glacier"},
    Default = "Spawn",
    Flag = "Island",
    Callback = function(option)
        print(option)
    end,
})

island:Refresh({"Spawn", "Volcano"})  -- replace the options
island:SetOpen(true)
```

Set `Multi = true` to pick several. The value is then a list:

```lua
Main:AddDropdown({
    Title = "Ores",
    Options = {"Ice", "Frost", "Iron"},
    Default = {"Ice"},
    Multi = true,
    Flag = "Ores",
    Callback = function(list)
        print(table.concat(list, ", "))
    end,
})
```

Chips and dropdowns also accept a separate value and display name:

```lua
Options = {
    {Key = "near", Label = "Nearest target"},
    {Key = "rare", Label = "Rarest target"},
}
```

### Color picker

```lua
Main:AddColorPicker({
    Title = "Highlight Color",
    Default = Color3.fromRGB(94, 234, 190),
    Flag = "HighlightColor",
    Callback = function(color)
        print(color)
    end,
})
```

### Status card

```lua
local status = Main:AddStatus({Title = "Status", Line1 = "Idle", Line2 = "Disabled"})

status:SetLines("Target: Frost Crystal", "Running")
status:SetActive(true)  -- green pulsing dot
```

### Progress bar

```lua
local bag = Main:AddProgress({
    Title = "Bag",
    Min = 0,
    Max = 50,
    Default = 0,
    Format = function(value)
        return value .. " / 50"
    end,
})

bag:Set(31)
```

Without `Format` it shows a percentage.

### Custom card

```lua
local card = Main:AddCard(80)  -- height in pixels; returns a Frame you can fill
```

## Images

Images can be an asset id, `rbxassetid://...` or an `https://` URL.

```lua
local image = Main:AddImage({
    Title = "Map",
    Caption = "Frozen Island",
    Image = 123456789,
    Height = 160,
    ScaleType = "Fit",  -- "Fit", "Crop" or "Stretch"
    Callback = function()
        print("Image clicked")
    end,
})

image:Set("https://example.com/other.png")
image:SetTitle("New map")
image:SetCaption("New caption")
```

Gallery of clickable images:

```lua
local gallery = Main:AddGallery({
    Title = "Items",
    Columns = 4,
    CellHeight = 90,
    Items = {
        {Image = 123456789, Title = "Sword", Callback = function(item) print(item.Title) end},
        {Image = 987654321, Title = "Shield"},
    },
})

gallery:AddItem({Image = 555555555, Title = "Bow"})
gallery:Clear()
```

## Avatars and players

```lua
local avatar = Main:AddAvatar({
    User = "Roblox",    -- username, user id or Player; leave out for yourself
    Type = "Headshot",  -- "Headshot", "Bust" or "Full"
    Size = 64,
    Square = false,
})

avatar:SetUser(1)
```

Live list of everyone in the server:

```lua
local list = Main:AddPlayerList({
    Title = "Players",
    Height = 220,
    IncludeSelf = false,
    Callback = function(player)
        print("Selected", player.Name)
    end,
})

print(list.Selected)  -- the selected Player, or nil
```

## 3D viewers

Drag to rotate and scroll to zoom.

```lua
local viewer = Main:AddModelViewer({
    Title = "Avatar",
    Height = 220,
    User = "Roblox",   -- or Model = instance, or Asset = assetId
    AutoRotate = true,
})

viewer:SetUser(1)
viewer:SetAsset(123456789)
viewer:SetModel(workspace:FindFirstChildOfClass("Model"))
viewer:SetAutoRotate(false)
viewer:SetZoom(1.5)
```

`AddAvatarViewer` does the same thing under another name.

## Game info

Shows the thumbnail, name, Place ID, Universe ID, creator and player count.

```lua
local info = Main:AddGameInfo()  -- current game
info:Refresh(1818)               -- or any other place id
```

## Notifications

```lua
Window:Notify({
    Title = "Ore collected",
    Text = "Frost Crystal added to your bag.",
    Type = "Success",   -- "Success" (green), "Warning" (gold) or leave out (theme color)
    Duration = 5,       -- seconds; leave out to base it on the text length
    Image = 123456789,  -- optional
})
```

## Flags

Give a widget a `Flag` and you can read its value from anywhere:

```lua
if Window.Flags.Farm then
    print("Speed is", Window.Flags.WalkSpeed)
end
```

Flags are for reading. To change a widget, call its `:Set()`.

## Themes

`Window:AddSettingsTab()` lets users pick a theme. The choice is saved per window `Id`.

| Theme | Hue |
| --- | --- |
| Midnight (default) | `nil` |
| Violet | `256` |
| Ocean | `212` |
| Teal | `178` |
| Emerald | `142` |
| Amber | `42` |
| Sunset | `18` |
| Crimson | `352` |
| Rose | `320` |

To always start with one color:

```lua
local Window = Library:CreateWindow({Title = "My Script", Hue = 256})
```

A `Hue` set in your script overrides the user's saved theme each time it starts.

## Helper functions

```lua
Library.GetUserId("Roblox")
Library.GetAvatarImage("Roblox", "Headshot", 150)  -- waits for the image, then returns it
Library.SetImage(imageLabel, "https://example.com/image.png")

local info = Library.GetGameInfo(game.PlaceId)     -- waits for the data
print(info.Name, info.Creator, info.UniverseId)
```

## Executor support

Limprary skips features your executor does not support:

| Feature | Needs |
| --- | --- |
| Saved themes | `readfile`, `writefile` |
| `https://` images | `writefile` and `getcustomasset` (or `getsynasset`) |
| Copy ID button | `setclipboard` or `toclipboard` |

## Changelog

### 1.3.0

- New dark code-editor design with a status bar, line numbers and file-style tabs
- New default theme, Midnight. The old violet is still available as `Hue = 256`
- Notifications show a bar for the time left
- Fixed the active tab dimming after a theme change
- Fixed Settings always highlighting Violet
- No changes to commands: scripts made for 1.2.0 work as they are
