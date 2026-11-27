<img width="783" height="499" alt="Skärmbild 2026-11-27 082659" src="https://github.com/user-attachments/assets/1a6a816f-5699-4755-bc62-067c86396e2f" />
# Limprary

An animated, themeable UI library for Roblox scripts. It has toggles, sliders, dropdowns, color pickers, images, Roblox avatars, 3D model viewers and more.

---

## Quick start

Paste this at the top of your script to load the library:

```lua
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Limpanakacarrot/limprary/main/Limprary.lua"))()
```

Then make a window and add a tab:

```lua
local Window = Library:CreateWindow({
    Title = "My Script",
    Id = "MyScript",
})

local Tab = Window:AddTab("Main")

Tab:AddToggle({
    Title = "Autofarm",
    Description = "Farms automatically",
    Flag = "Farm",
    Callback = function(value)
        print("Autofarm:", value)
    end,
})

Window:AddSettingsTab()
```

Press **R** to show or hide the window (you can change this key in the Settings tab).

---

## Window options

```lua
local Window = Library:CreateWindow({
    Title = "My Script",                  -- window title
    Id = "MyScript",                      -- re-running the script removes the old copy
    Size = Vector2.new(720, 460),         -- window size
    MenuKey = Enum.KeyCode.R,             -- key to open/close
    Hue = nil,                            -- nil = default violet, or 0-360 for a custom color
    Icon = 123456789,                     -- optional icon in the header
    Profile = true,                       -- optional: shows your avatar card in the sidebar
    Emblem = {Text = "-", Sub = "WINS"},  -- optional spinning emblem
})
```

All options are optional.

---

## Reading values (Flags)

Give any control a `Flag` name and read its value anywhere:

```lua
Tab:AddSlider({Title = "Delay", Min = 0, Max = 5, Step = 0.1, Default = 1, Flag = "Delay"})

print(Window.Flags.Delay)
```

---

## Widgets

### Text

```lua
Tab:AddSection("Farming")
Tab:AddLabel("Some small text")
Tab:AddParagraph({Title = "About", Text = "Longer text that wraps onto multiple lines."})
Tab:AddDivider()
```

### Toggle

```lua
local toggle = Tab:AddToggle({
    Title = "Autofarm",
    Description = "Optional description",
    Default = false,
    Flag = "Farm",
    Callback = function(on) end,
})

-- Sliders that slide open when the toggle is on:
toggle:AddSlider({Title = "Speed", Min = 1, Max = 10, Default = 5})
```

### Slider

```lua
Tab:AddSlider({
    Title = "Delay (s)",
    Min = 0, Max = 5, Step = 0.1, Default = 1,
    Flag = "Delay",
    Callback = function(value) end,
})
```

### Button

```lua
Tab:AddButton({
    Title = "Teleport",
    Description = "Go to spawn",
    ButtonText = "Go",
    Callback = function() end,
})
```

### Textbox

```lua
Tab:AddTextbox({
    Title = "Player name",
    Placeholder = "Type here...",
    Flag = "Name",
    Callback = function(text) end,
})
```

### Keybind

```lua
Tab:AddKeybind({
    Title = "Fly key",
    Default = Enum.KeyCode.F,
    OnPress = function() print("pressed") end,
})
```

### Chips (pick one option)

```lua
Tab:AddChips({
    Title = "Mode",
    Options = {"Easy", "Normal", "Hard"},
    Default = "Normal",
    Callback = function(choice) end,
})
```

### Dropdown

```lua
local dropdown = Tab:AddDropdown({
    Title = "Target",
    Options = {"Player 1", "Player 2", "Player 3"},
    Default = "Player 1",
    Callback = function(choice) end,
})

-- Pick several at once:
Tab:AddDropdown({
    Title = "Items",
    Options = {"Sword", "Bow", "Shield"},
    Multi = true,
    Callback = function(list) print(table.concat(list, ", ")) end,
})

-- Change the options later:
dropdown:Refresh({"New 1", "New 2"})
```

### Color picker

```lua
Tab:AddColorPicker({
    Title = "ESP color",
    Default = Color3.fromRGB(255, 0, 0),
    Callback = function(color) end,
})
```

### Progress bar

```lua
local bar = Tab:AddProgress({Title = "Loading", Min = 0, Max = 100})
bar:Set(60) -- shows 60%
```

### Status card

```lua
local status = Tab:AddStatus({Title = "Status", Line1 = "Idle", Line2 = "Disabled"})
status:SetLines("Farming wave 3", "Running")
status:SetActive(true)
```

---

## Images

Images can be an asset ID, an `rbxassetid://` string, or an `https://` link.

> **Note:** `https://` images are downloaded with your executor's file functions (`writefile` and `getcustomasset`). If your executor does not support them, use asset IDs instead.

```lua
-- One image
Tab:AddImage({
    Title = "Logo",
    Caption = "Optional caption under the image",
    Image = 123456789,
    Height = 160,
    ScaleType = "Fit", -- "Fit", "Crop" or "Stretch"
})

-- A grid of clickable images
Tab:AddGallery({
    Title = "Pets",
    Columns = 4,
    Items = {
        {Image = 111111111, Title = "Dog", Callback = function() print("Dog") end},
        {Image = 222222222, Title = "Cat", Callback = function() print("Cat") end},
    },
})
```

Icons also work on tabs, the window header and notifications:

```lua
Window:AddTab("Main", {Icon = 123456789})
Window:Notify({Title = "Hello", Text = "With an icon", Image = 123456789})
```

---

## Roblox avatars

```lua
-- Avatar card (username, user ID, or leave empty for yourself)
local card = Tab:AddAvatar({User = "Roblox", Type = "Headshot", Size = 64})
card:SetUser("Builderman") -- change it later

-- Live list of everyone in the server
Tab:AddPlayerList({
    Title = "Players",
    Height = 220,
    Callback = function(player) print("Selected", player.Name) end,
})
```

`Type` can be `"Headshot"`, `"Bust"` or `"Full"`.

---

## 3D model viewer

Drag to rotate and scroll to zoom. It spins on its own by default.

```lua
-- A user's avatar as a 3D character
local viewer = Tab:AddModelViewer({Title = "Avatar", Height = 240, User = "Roblox"})

-- A model from the game
Tab:AddModelViewer({Model = workspace.SomeModel})

-- A model from an asset ID
Tab:AddModelViewer({Asset = 123456789})

-- Change what it shows later
viewer:SetUser("Builderman")
viewer:SetAutoRotate(false)
```

---

## Notifications

```lua
Window:Notify({
    Title = "Done",
    Text = "Everything finished",
    Duration = 4,
    Type = "Success", -- optional: "Success" or "Warning"
})
```

---

## Settings tab

One line adds a ready-made tab with a menu keybind, an animations toggle, theme colors and an Unload button:

```lua
Window:AddSettingsTab()
```

---

## Unloading

```lua
Window:Unload()

-- Run your own cleanup when it unloads:
Window:OnUnload(function()
    print("cleaning up")
end)
```

---

## Full example

```lua
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Limpanakacarrot/limprary/main/Limprary.lua"))()

local Window = Library:CreateWindow({
    Title = "Demo",
    Id = "Demo",
    Profile = true,
})

local Main = Window:AddTab("Main")
Main:AddSection("Farming")

local farm = Main:AddToggle({Title = "Autofarm", Flag = "Farm"})
farm:AddSlider({Title = "Delay (s)", Min = 0, Max = 5, Step = 0.1, Default = 1, Flag = "Delay"})

Main:AddButton({
    Title = "Say hi",
    ButtonText = "Click",
    Callback = function()
        Window:Notify({Title = "Hi", Text = "Hello from Limprary", Type = "Success"})
    end,
})

local Players = Window:AddTab("Players")
Players:AddAvatar({})
Players:AddModelViewer({Title = "You", User = game.Players.LocalPlayer.UserId})
Players:AddPlayerList({})

Window:AddSettingsTab()
```

---

## Troubleshooting

- **Nothing loads:** open the raw URL in a browser. You should see plain Lua code. If you see a GitHub page or a 404, check the branch name (`main` or `master`) and the file name.
- **Changes don't show up:** GitHub caches raw files for a few minutes. Add `?v=2` to the end of the URL to force a fresh copy.
- **`https://` images don't show:** your executor may not support `writefile` or `getcustomasset`. Use asset IDs.
- **Model viewer is empty:** the model may have no parts, or the asset can't be loaded by your executor.

---

## Files

| File | What it is |
| --- | --- |
| `Limprary.lua` | The library |
| `README.md` | This guide |
