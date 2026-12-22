--[[
    Limprary - animated, themeable Roblox UI library
    Version 1.4.0

    1.4.0 scales the whole interface to the player's screen so it never looks oversized.
    1.3.0 is a visual redesign (dark code-editor look). Every function, option, flag and
    callback from 1.2.0 works exactly as before, so existing scripts need no changes.

    Tabs auto-fit: tab height, spacing, font and sidebar width adapt as tabs are added
    (the emblem hides itself if there is no room). Notifications size to their text.

    local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/Limpanakacarrot/limprary/main/Limprary.lua"))()

    local Window = Library:CreateWindow({
        Title = "My Script",
        Id = "MyScript",                 -- re-running the script unloads the old copy
        Size = Vector2.new(720, 460),
        MenuKey = Enum.KeyCode.R,
        Hue = nil,                       -- nil = default midnight blue, 0-360 = custom hue
        Icon = 123456789,                -- optional header icon (asset id, rbxassetid:// or https:// url)
        Scale = 1,                       -- optional size multiplier on top of auto-scaling (0.5-1.5)
        AutoScale = true,                -- false = always full size, ignore the screen size
        Profile = true,                  -- optional local player card at the bottom of the sidebar
        Emblem = {Text = "-", Sub = "WINS"}, -- optional spinning emblem (nil to hide)
    })

    local Tab = Window:AddTab("Main", {Icon = 123456789})   -- Icon optional

    ---- Basic widgets
    Tab:AddSection("Farming")
    Tab:AddLabel("text")
    Tab:AddParagraph({Title = "About", Text = "Long wrapped text..."})
    Tab:AddDivider()
    Tab:AddToggle({Title, Description, Default, Flag, Callback})  -- toggle:AddSlider({...}) nests sliders
    Tab:AddSlider({Title, Min, Max, Step, Default, Flag, Callback})
    Tab:AddButton({Title, Description, ButtonText, Callback})
    Tab:AddTextbox({Title, Description, Default, Placeholder, Flag, Callback})
    Tab:AddKeybind({Title, Description, Default, OnPress, Flag, Callback})
    Tab:AddChips({Title, Options = {"A","B"}, Default, Flag, Callback})
    Tab:AddStatus({Title, Line1, Line2})      -- :SetLines(a, b)  :SetActive(bool)
    Tab:AddDropdown({Title, Options = {"A","B"}, Default, Multi = false, Flag, Callback})
    Tab:AddColorPicker({Title, Default = Color3, Flag, Callback})
    Tab:AddProgress({Title, Min, Max, Default, Format})   -- :Set(value)

    ---- Images
    Tab:AddImage({Title, Caption, Image = id | "rbxassetid://.." | "https://..", Height, ScaleType = "Fit"|"Crop"|"Stretch",
                  RectOffset = Vector2, RectSize = Vector2, Callback})   -- :Set(src)
    Tab:AddGallery({Title, Columns = 4, CellHeight = 90, Items = {{Image, Title, Callback}}})  -- :AddItem(item) :Clear()

    ---- Roblox avatars / players
    Tab:AddAvatar({User = "Username" | userId | Player, Type = "Headshot"|"Bust"|"Full", Size = 64, Square = false})  -- :SetUser(x)
    Tab:AddPlayerList({Title, Height, IncludeSelf, Callback = function(player) end})  -- live server player list with headshots

    ---- 3D viewers (ViewportFrame, drag to rotate, scroll to zoom, auto-rotate)
    Tab:AddModelViewer({Title, Height, Model = instance, Asset = assetId, User = "Username"|userId, AutoRotate = true})
        -- :SetModel(instance)  :SetAsset(assetId)  :SetUser(userOrId)  :SetAutoRotate(bool)  :SetZoom(n)
    Tab:AddAvatarViewer({...}) -- alias of AddModelViewer, intended for User = ...

    ---- Game identification
    Tab:AddGameInfo({PlaceId = game.PlaceId, Title})   -- thumbnail, name, PlaceId, UniverseId, creator, players; copy button
        -- :Refresh(placeId)

    Window:Notify({Title, Text, Duration, Image = id, Type = "Success"})
    Window:AddSettingsTab()           -- keybind, animations, game info, themes, unload

    Window.Flags.Farm  -- read any control's value by its Flag

    Window:SetScale(0.8)  -- 0.5-1.5, multiplies the automatic size; saved like the theme

    Library.GetUserId(userOrName)
    Library.GetAvatarImage(user, "Headshot"|"Bust"|"Full", size)   -- yields, returns content string
    Library.SetImage(imageLabel, src)                               -- supports ids and https urls (executor)
    Library.GetGameInfo(placeId)      -- yields, returns {PlaceId, UniverseId, Name, Creator, Description, Icon (url), IconAsset (id)}
]]

local env = (typeof(getgenv) == "function" and getgenv()) or _G

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local InsertService = game:GetService("InsertService")
local TextService = game:GetService("TextService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")

local Library = {Name = "Limprary", Version = "1.4.0"}
local Window = {}
Window.__index = Window
local Tab = {}
Tab.__index = Tab

----------------------------------------------------------------------
-- Theme
----------------------------------------------------------------------

-- The original keys keep their names and meaning. New in 1.3.0:
--   Accent2 (active tab / caret), Glow (window edge), OnAccent (text on accent buttons)
local DefaultTheme = {
    Background = Color3.fromRGB(8, 13, 24),
    Aurora = Color3.fromRGB(18, 34, 60),
    Panel = Color3.fromRGB(12, 20, 35),
    Card = Color3.fromRGB(16, 27, 46),
    Stroke = Color3.fromRGB(30, 46, 72),
    Selected = Color3.fromRGB(52, 78, 116),
    Text = Color3.fromRGB(222, 233, 248),
    SubText = Color3.fromRGB(134, 154, 184),
    Accent = Color3.fromRGB(98, 187, 255),
    Accent2 = Color3.fromRGB(94, 234, 190),
    Glow = Color3.fromRGB(134, 104, 255),
    OnAccent = Color3.fromRGB(6, 18, 32),
    ToggleOn = Color3.fromRGB(28, 78, 124),
    ToggleOff = Color3.fromRGB(38, 54, 80),
    Knob = Color3.fromRGB(196, 214, 238),
    Good = Color3.fromRGB(94, 234, 170),
    Gold = Color3.fromRGB(255, 214, 102)
}

-- Position of the hue slider while the default theme is active
local DEFAULT_HUE = 207

local function buildTheme(hue)
    local function hsv(s, v, shift)
        return Color3.fromHSV(((hue + (shift or 0)) % 360) / 360, s, v)
    end
    return {
        Background = hsv(0.55, 0.09),
        Aurora = hsv(0.60, 0.22),
        Panel = hsv(0.52, 0.13),
        Card = hsv(0.50, 0.17),
        Stroke = hsv(0.45, 0.28),
        Selected = hsv(0.42, 0.45),
        Text = hsv(0.08, 0.97),
        SubText = hsv(0.22, 0.72),
        Accent = hsv(0.55, 1),
        Accent2 = hsv(0.50, 0.95, -45),
        Glow = hsv(0.58, 1, 45),
        OnAccent = hsv(0.70, 0.12),
        ToggleOn = hsv(0.62, 0.46),
        ToggleOff = hsv(0.42, 0.31),
        Knob = hsv(0.14, 0.93),
        Good = DefaultTheme.Good,
        Gold = DefaultTheme.Gold
    }
end

Library.ThemePresets = {
    {Name = "Midnight", Hue = nil},
    {Name = "Violet", Hue = 256},
    {Name = "Ocean", Hue = 212},
    {Name = "Teal", Hue = 178},
    {Name = "Emerald", Hue = 142},
    {Name = "Amber", Hue = 42},
    {Name = "Sunset", Hue = 18},
    {Name = "Crimson", Hue = 352},
    {Name = "Rose", Hue = 320}
}

----------------------------------------------------------------------
-- Fonts (falls back if a client does not have the newer faces)
----------------------------------------------------------------------

local function pickFont(name, fallback)
    local ok, font = pcall(function()
        return Enum.Font[name]
    end)
    return ok and font or fallback
end

local FONT = pickFont("BuilderSans", Enum.Font.Gotham)
local FONT_MEDIUM = pickFont("BuilderSansMedium", Enum.Font.GothamMedium)
local FONT_BOLD = pickFont("BuilderSansBold", Enum.Font.GothamBold)
local MONO = pickFont("RobotoMono", Enum.Font.Code)

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------

local function create(class, props, parent)
    local inst = Instance.new(class)
    for key, value in pairs(props) do
        inst[key] = value
    end
    inst.Parent = parent
    return inst
end

local function tween(inst, duration, props, style, direction)
    local t = TweenService:Create(
        inst,
        TweenInfo.new(duration, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
        props
    )
    t:Play()
    return t
end

-- Set properties instantly, or tween them
local function apply(inst, animate, duration, props)
    if animate then
        tween(inst, duration, props)
    else
        for key, value in pairs(props) do
            inst[key] = value
        end
    end
end

local function round(inst, radius)
    return create("UICorner", {CornerRadius = UDim.new(0, radius)}, inst)
end

local function decimalsOf(step)
    local frac = tostring(step):match("%.(%d+)")
    return frac and #frac or 0
end

local function snapValue(value, def)
    value = math.clamp(value, def.Min, def.Max)
    value = def.Min + math.floor((value - def.Min) / def.Step + 0.5) * def.Step
    value = math.clamp(value, def.Min, def.Max)
    return tonumber(string.format("%." .. def.Decimals .. "f", value))
end

-- Measures text the way a TextLabel would render it (width is the wrap width)
local function measureText(text, size, font, width)
    local ok, bounds = pcall(function()
        return TextService:GetTextSize(text, size, font, Vector2.new(width or 10000, 10000))
    end)
    if ok and bounds then
        return bounds
    end
    local perLine = math.max(1, math.floor((width or 10000) / (size * 0.55)))
    return Vector2.new(math.min(#text * size * 0.55, width or 10000), math.ceil(#text / perLine) * (size + 2))
end

-- Text with rich text tags removed, for measuring
local function plainText(text)
    text = tostring(text):gsub("<br%s*/?>", "\n"):gsub("<[^<>]->", "")
    return (text:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&quot;", '"'):gsub("&apos;", "'"):gsub("&amp;", "&"))
end

local function isPress(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch
end

----------------------------------------------------------------------
-- Images (asset ids, rbxassetid://, and https urls via executor file API)
----------------------------------------------------------------------

local imageCache = {}

local function checksum(text)
    local h = 5381
    for i = 1, #text do
        h = (h * 33 + string.byte(text, i)) % 4294967296
    end
    return string.format("%08x", h)
end

local function themeFile(id)
    return "Limprary_Theme_" .. checksum(tostring(id)) .. ".json"
end

local function executorFunction(name)
    local fn = env[name]
    if typeof(fn) ~= "function" then
        local ok, globalFn = pcall(function()
            return _G[name]
        end)
        if ok then
            fn = globalFn
        end
    end
    return typeof(fn) == "function" and fn or nil
end

-- Saved per window Id: {Hue = 0-360 or -1 for default, Scale = number}
local function loadSettings(id)
    local read = executorFunction("readfile")
    local exists = executorFunction("isfile")
    if not read then
        return {}
    end

    local ok, data = pcall(function()
        local path = themeFile(id)
        if exists and not exists(path) then
            return nil
        end
        return HttpService:JSONDecode(read(path))
    end)
    return ok and type(data) == "table" and data or {}
end

local function saveSetting(id, key, value)
    local write = executorFunction("writefile")
    if not write then
        return false
    end

    local data = loadSettings(id)
    data[key] = value
    return (pcall(function()
        write(themeFile(id), HttpService:JSONEncode(data))
    end))
end

local function loadSavedHue(id)
    local hue = loadSettings(id).Hue
    return type(hue) == "number" and hue >= 0 and hue <= 360 and hue or nil
end

local function saveThemeHue(id, hue)
    return saveSetting(id, "Hue", hue == nil and -1 or hue)
end

----------------------------------------------------------------------
-- Auto-scaling
----------------------------------------------------------------------

local SCALE_MIN, SCALE_MAX = 0.5, 1.5

local function clampScale(value)
    return math.clamp(tonumber(value) or 1, SCALE_MIN, SCALE_MAX)
end

-- Scale for a window of width x height on the current screen
local function screenScale(width, height, userScale, auto)
    if not auto then
        return userScale
    end
    local camera = workspace.CurrentCamera
    local view = camera and camera.ViewportSize
    if not view or view.X < 50 or view.Y < 50 then
        return userScale
    end
    -- full size from about 1440p; smaller screens shrink, but text stays readable
    local scale = math.clamp(math.min(view.X / 1700, view.Y / 1150), 0.75, 1) * userScale
    -- and the window always fits on screen with room around it (phones)
    return math.min(scale, view.X * 0.85 / width, view.Y * 0.85 / height)
end

local function httpGet(url)
    local fn = (typeof(request) == "function" and request)
        or (typeof(http_request) == "function" and http_request)
        or (typeof(syn) == "table" and syn.request)
    if fn then
        local res = fn({Url = url, Method = "GET"})
        return res and res.Body
    end
    return game:HttpGet(url)
end

local function fetchUrlImage(url)
    local getAsset = (typeof(getcustomasset) == "function" and getcustomasset)
        or (typeof(getsynasset) == "function" and getsynasset)
    if not (getAsset and typeof(writefile) == "function") then
        return nil
    end
    local ok, content = pcall(function()
        if typeof(isfolder) == "function" and typeof(makefolder) == "function" then
            if not isfolder("Limprary") then
                makefolder("Limprary")
            end
            if not isfolder("Limprary/cache") then
                makefolder("Limprary/cache")
            end
        end
        local path = "Limprary/cache/" .. checksum(url) .. ".png"
        if not (typeof(isfile) == "function" and isfile(path)) then
            writefile(path, httpGet(url))
        end
        return getAsset(path)
    end)
    return ok and content or nil
end

-- Sets an ImageLabel/ImageButton image from an id, rbxassetid://, or https url
local function setImage(label, src)
    if typeof(src) == "number" or (type(src) == "string" and src:match("^%d+$")) then
        label.Image = "rbxassetid://" .. tostring(src)
        return
    end
    if type(src) ~= "string" or src == "" then
        label.Image = ""
        return
    end
    if src:match("^https?://") then
        if imageCache[src] then
            label.Image = imageCache[src]
            return
        end
        task.spawn(function()
            local content = fetchUrlImage(src)
            if content then
                imageCache[src] = content
                if label.Parent then
                    label.Image = content
                end
            end
        end)
        return
    end
    label.Image = src
end

Library.SetImage = setImage

----------------------------------------------------------------------
-- Roblox users / avatars
----------------------------------------------------------------------

local function getUserId(user)
    if typeof(user) == "Instance" and user:IsA("Player") then
        return user.UserId
    end
    if type(user) == "number" then
        return user
    end
    if user == nil then
        return Players.LocalPlayer and Players.LocalPlayer.UserId
    end
    local number = tonumber(user)
    if number then
        return number
    end
    local ok, id = pcall(Players.GetUserIdFromNameAsync, Players, tostring(user))
    return ok and id or nil
end

local function getUserName(userId)
    local player = Players:GetPlayerByUserId(userId)
    if player then
        return player.Name, player.DisplayName
    end
    local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
    if ok then
        return name, name
    end
    return "Unknown", "Unknown"
end

-- kind: "Headshot" | "Bust" | "Full"; size: 48, 60, 100, 150, 180, 352, 420
local function getThumbnail(userId, kind, size)
    kind = kind or "Headshot"
    local thumbType = Enum.ThumbnailType.HeadShot
    if kind == "Full" then
        thumbType = Enum.ThumbnailType.AvatarThumbnail
    elseif kind == "Bust" then
        thumbType = Enum.ThumbnailType.AvatarBust
    end
    size = size or (kind == "Headshot" and 150 or 420)
    local sizeEnum = Enum.ThumbnailSize["Size" .. size .. "x" .. size] or Enum.ThumbnailSize.Size150x150

    for _ = 1, 6 do
        local ok, content, ready = pcall(Players.GetUserThumbnailAsync, Players, userId, thumbType, sizeEnum)
        if ok and content and ready then
            return content
        end
        task.wait(0.5)
    end
    return nil
end

Library.GetUserId = getUserId
Library.GetAvatarImage = function(user, kind, size)
    local id = getUserId(user)
    return id and getThumbnail(id, kind, size) or nil
end

----------------------------------------------------------------------
-- Game identification (PlaceId -> name, universe, creator, thumbnail)
----------------------------------------------------------------------

local function jsonGet(url)
    local ok, body = pcall(httpGet, url)
    if not (ok and body) then
        return nil
    end
    local ok2, data = pcall(HttpService.JSONDecode, HttpService, body)
    return ok2 and data or nil
end

-- Yields. Returns a table; fields are nil when they could not be fetched.
local function getGameInfo(placeId)
    placeId = tonumber(placeId) or game.PlaceId
    local info = {
        PlaceId = placeId,
        UniverseId = (placeId == game.PlaceId and game.GameId ~= 0) and game.GameId or nil,
        Name = "Unknown game",
        Creator = nil,
        Description = nil,
        Icon = nil,
        IconAsset = nil
    }

    local ok, product = pcall(MarketplaceService.GetProductInfo, MarketplaceService, placeId)
    if ok and type(product) == "table" then
        info.Name = product.Name or info.Name
        info.Description = product.Description
        info.Creator = product.Creator and product.Creator.Name or nil
        if tonumber(product.IconImageAssetId) and product.IconImageAssetId ~= 0 then
            info.IconAsset = product.IconImageAssetId
        end
    end

    if not info.UniverseId then
        local data = jsonGet("https://apis.roblox.com/universes/v1/places/" .. placeId .. "/universe")
        info.UniverseId = data and data.universeId or nil
    end

    if info.UniverseId then
        local data = jsonGet("https://thumbnails.roblox.com/v1/games/icons?universeIds=" .. info.UniverseId
            .. "&returnPolicy=PlaceHolder&size=256x256&format=Png&isCircular=false")
        local entry = data and data.data and data.data[1]
        if entry and entry.imageUrl and entry.imageUrl ~= "" then
            info.Icon = entry.imageUrl
        end
    end

    return info
end

Library.GetGameInfo = getGameInfo

----------------------------------------------------------------------
-- Window: theme-aware building blocks
----------------------------------------------------------------------

-- Binds instance properties to theme keys: win:Bind(frame, {BackgroundColor3 = "Card"})
function Window:Bind(inst, map)
    for prop, key in pairs(map) do
        inst[prop] = self.Theme[key]
        table.insert(self.Binds, {inst, prop, key})
    end
    return inst
end

-- fn(animate) runs now and again whenever the theme changes
function Window:OnTheme(fn)
    table.insert(self.Hooks, fn)
    fn(false)
end

function Window:Stroke(inst, key, thickness)
    local stroke = create("UIStroke", {
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    }, inst)
    return self:Bind(stroke, {Color = key or "Stroke"})
end

function Window:Label(parent, text, size, pos, font, key, width)
    local l = create("TextLabel", {
        BackgroundTransparency = 1,
        Text = text,
        Font = font or FONT_MEDIUM,
        TextSize = size,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = pos,
        Size = width and UDim2.new(0, width, 0, size + 4)
            or UDim2.new(1, -(pos.X.Offset + 90), 0, size + 4)
    }, parent)
    return self:Bind(l, {TextColor3 = key or "Text"})
end

function Window:Connect(signal, fn)
    local connection = signal:Connect(fn)
    table.insert(self.Connections, connection)
    return connection
end

-- Keeps a list's scroll area equal to its content. Roblox's AutomaticCanvasSize gets this
-- wrong inside a scaled window, which would leave the last widgets out of reach.
function Window:_fitCanvas(scroller, layout, padding)
    local function sync()
        if not scroller.Parent then
            return
        end
        local content = math.ceil(layout.AbsoluteContentSize.Y / self._scale.Scale) + padding
        if math.abs(scroller.CanvasSize.Y.Offset - content) >= 1 then
            scroller.CanvasSize = UDim2.new(0, 0, 0, content)
        end
    end
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(sync)
    table.insert(self._canvases, sync)
    sync()
end

local function setFlag(win, opts, value)
    if opts.Flag then
        win.Flags[opts.Flag] = value
    end
end

----------------------------------------------------------------------
-- Window creation
----------------------------------------------------------------------

-- Title bar + status bar take the same room the old header and margins did,
-- so tab pages keep (at least) the size they had in 1.2.0.
local HEADER_H, STATUS_H = 34, 22

function Library:CreateWindow(opts)
    opts = opts or {}

    local id = opts.Id or opts.Title or "Limprary"
    env.__LimparyUnloaders = env.__LimparyUnloaders or {}
    if env.__LimparyUnloaders[id] then
        pcall(env.__LimparyUnloaders[id])
    end

    local self = setmetatable({}, Window)
    self.Id = id
    self.Running = true
    self.Flags = {}
    self.Connections = {}
    self.Binds = {}
    self.Hooks = {}
    self._canvases = {}
    self.Tabs = {}
    self.TabList = {}
    self.Keybinds = {}
    self.UnloadCallbacks = {}
    self.Animations = opts.Animations ~= false
    self.MenuKey = opts.MenuKey or Enum.KeyCode.R
    local savedHue = loadSavedHue(id)
    self.Hue = opts.Hue ~= nil and opts.Hue or savedHue
    self.Theme = {}
    for key, value in pairs(self.Hue and buildTheme(self.Hue) or DefaultTheme) do
        self.Theme[key] = value
    end
    self.Open = true
    self._activeSlider = nil
    self._listener = nil

    local width = opts.Size and opts.Size.X or 720
    local height = opts.Size and opts.Size.Y or 460
    local title = opts.Title or "Limprary"

    self.AutoScale = opts.AutoScale ~= false
    self.Scale = clampScale(loadSettings(id).Scale or opts.Scale)
    self._fit = screenScale(width, height, self.Scale, self.AutoScale)

    -- ScreenGui ---------------------------------------------------------
    local parent = (typeof(gethui) == "function" and gethui()) or Players.LocalPlayer:WaitForChild("PlayerGui")
    local old = parent:FindFirstChild("Limprary_" .. id)
    if old then
        old:Destroy()
    end

    local gui = create("ScreenGui", {
        Name = "Limprary_" .. id,
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 999
    }, parent)
    self.Gui = gui

    local window = create("Frame", {
        Name = "Window",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.fromOffset(width, height),
        BorderSizePixel = 0,
        ClipsDescendants = true
    }, gui)
    round(window, 8)
    -- ClipsDescendants ignores rounded corners, so the window itself paints the
    -- title bar, sidebar and status bar; only the content panel has its own fill.
    self:Bind(window, {BackgroundColor3 = "Background"})
    self.Frame = window

    local windowStroke = create("UIStroke", {
        Color = Color3.new(1, 1, 1),
        Thickness = 1.5,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    }, window)

    local windowScale = create("UIScale", {Scale = self._fit * 0.85}, window)
    self._scale = windowScale
    local strokeGradient = create("UIGradient", {Rotation = 35}, windowStroke)

    self:OnTheme(function()
        local t = self.Theme
        strokeGradient.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, t.Glow),
            ColorSequenceKeypoint.new(0.35, t.Stroke),
            ColorSequenceKeypoint.new(0.65, t.Stroke),
            ColorSequenceKeypoint.new(1, t.Accent)
        })
        self:_paintTabs(false)
    end)

    local function hairline(parentFrame, position, size)
        local line = create("Frame", {
            Position = position,
            Size = size,
            BorderSizePixel = 0
        }, parentFrame)
        return self:Bind(line, {BackgroundColor3 = "Stroke"})
    end

    -- Title bar ---------------------------------------------------------
    local header = create("Frame", {
        Size = UDim2.new(1, 0, 0, HEADER_H),
        BackgroundTransparency = 1
    }, window)
    hairline(header, UDim2.new(0, 0, 1, -1), UDim2.new(1, 0, 0, 1))

    local titleW = math.ceil(measureText(title, 15, FONT_MEDIUM).X) + 6
    titleW = math.min(titleW, math.max(width - 140, 60))
    local titleGroup = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.fromOffset(24 + titleW, 20),
        BackgroundTransparency = 1
    }, header)

    -- Pixel "L" mark, or the script's own icon
    local markPixels = {}
    if opts.Icon then
        local icon = create("ImageLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, -2, 0, 0),
            Size = UDim2.fromOffset(20, 20),
            ScaleType = Enum.ScaleType.Fit
        }, titleGroup)
        setImage(icon, opts.Icon)
    else
        for i, cell in ipairs({{0, 0}, {0, 1}, {0, 2}, {1, 2}, {2, 2}}) do
            local pixel = create("Frame", {
                Position = UDim2.fromOffset(1 + cell[1] * 5, 3 + cell[2] * 5),
                Size = UDim2.fromOffset(4, 4),
                BorderSizePixel = 0
            }, titleGroup)
            self:Bind(pixel, {BackgroundColor3 = i == 5 and "Accent2" or "Accent"})
            markPixels[i] = pixel
        end
    end

    self:Label(titleGroup, title, 15, UDim2.new(0, 24, 0, 0), FONT_MEDIUM, "Accent", titleW)

    local shimmerLine = create("Frame", {
        Position = UDim2.new(0, 0, 1, -1),
        Size = UDim2.new(1, 0, 0, 1),
        BorderSizePixel = 0
    }, header)
    self:Bind(shimmerLine, {BackgroundColor3 = "Accent"})

    local shimmerGradient = create("UIGradient", {
        Offset = Vector2.new(-1, 0),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.3, 1),
            NumberSequenceKeypoint.new(0.5, 0.1),
            NumberSequenceKeypoint.new(0.7, 1),
            NumberSequenceKeypoint.new(1, 1)
        })
    }, shimmerLine)

    local closeButton = create("TextButton", {
        Text = "X",
        Font = FONT_MEDIUM,
        TextSize = 15,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(1, -34, 0, 4),
        Size = UDim2.fromOffset(28, 25),
        AutoButtonColor = false
    }, header)
    round(closeButton, 5)
    self:Bind(closeButton, {TextColor3 = "SubText", BackgroundColor3 = "Selected"})
    closeButton.MouseEnter:Connect(function()
        tween(closeButton, 0.15, {TextColor3 = self.Theme.Text, BackgroundTransparency = 0.4})
    end)
    closeButton.MouseLeave:Connect(function()
        tween(closeButton, 0.15, {TextColor3 = self.Theme.SubText, BackgroundTransparency = 1})
    end)

    -- Status bar --------------------------------------------------------
    local statusBar = create("Frame", {
        Position = UDim2.new(0, 0, 1, -STATUS_H),
        Size = UDim2.new(1, 0, 0, STATUS_H),
        BackgroundTransparency = 1
    }, window)
    hairline(statusBar, UDim2.new(), UDim2.new(1, 0, 0, 1))
    self._statusTab = self:Label(statusBar, "", 12, UDim2.new(0, 14, 0, 3), MONO, "SubText", 240)

    local statusRight = create("Frame", {
        Position = UDim2.new(0.4, 0, 0, 1),
        Size = UDim2.new(0.6, -14, 1, -1),
        BackgroundTransparency = 1
    }, statusBar)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 16),
        SortOrder = Enum.SortOrder.LayoutOrder
    }, statusRight)

    local function setStatus(item, text, extra)
        item.Text = text
        item.Size = UDim2.new(0, math.ceil(measureText(text, 12, MONO).X) + 4 + (extra or 0), 1, 0)
    end

    local function statusItem(text, order, extra)
        local item = create("TextLabel", {
            BackgroundTransparency = 1,
            Text = text,
            Font = MONO,
            TextSize = 12,
            LayoutOrder = order
        }, statusRight)
        setStatus(item, text, extra)
        return self:Bind(item, {TextColor3 = "SubText"})
    end

    local function menuHint()
        return self.MenuKey and ("[" .. self.MenuKey.Name .. "] show/hide") or ""
    end
    local fpsItem = statusItem("-- fps", 1)
    local keyItem = statusItem(menuHint(), 2)
    local runningItem = statusItem("Running", 3, 14)
    create("UIPadding", {PaddingLeft = UDim.new(0, 14)}, runningItem)
    local runningDot = create("Frame", {
        Position = UDim2.new(0, -14, 0.5, -4),
        Size = UDim2.fromOffset(8, 8),
        BorderSizePixel = 0
    }, runningItem)
    round(runningDot, 4)
    self:Bind(runningDot, {BackgroundColor3 = "Good"})

    -- Body --------------------------------------------------------------
    local body = create("Frame", {
        Position = UDim2.new(0, 0, 0, HEADER_H),
        Size = UDim2.new(1, 0, 1, -(HEADER_H + STATUS_H)),
        BackgroundTransparency = 1
    }, window)

    self.SidebarWidth = 160
    self.SidebarHeight = height - HEADER_H - STATUS_H
    self._hasProfile = opts.Profile and true or false

    local sidebar = create("Frame", {
        Size = UDim2.new(0, self.SidebarWidth, 1, 0),
        BackgroundTransparency = 1
    }, body)
    self.Sidebar = sidebar

    -- Pixels drifting up behind the sidebar
    local artHeight = self.SidebarHeight - (opts.Profile and 56 or 0)
    local art = create("Frame", {
        Size = UDim2.new(1, 0, 0, artHeight),
        BackgroundTransparency = 1,
        ClipsDescendants = true
    }, sidebar)

    local particles = {}
    for i = 1, 16 do
        local size = i % 4 == 0 and 6 or 3
        local frame = create("Frame", {
            Size = UDim2.fromOffset(size, size),
            BackgroundTransparency = 1,
            BorderSizePixel = 0
        }, art)
        self:Bind(frame, {BackgroundColor3 = (i % 3 == 0) and "Accent" or "Glow"})
        particles[i] = {
            Frame = frame,
            X = math.random(),
            Y = math.random(),
            Speed = 0.02 + math.random() * 0.04,
            Phase = math.random() * 6.28
        }
    end

    hairline(sidebar, UDim2.new(1, -1, 0, 0), UDim2.new(0, 1, 1, 0))

    local content = create("Frame", {
        Position = UDim2.new(0, self.SidebarWidth, 0, 0),
        Size = UDim2.new(1, -self.SidebarWidth, 1, 0),
        BorderSizePixel = 0,
        ClipsDescendants = true
    }, body)
    self:Bind(content, {BackgroundColor3 = "Panel"})
    self.Content = content

    -- Tab list: holds the tab buttons, resized by Window:_layoutTabs
    local tabHolder = create("ScrollingFrame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 2,
        CanvasSize = UDim2.new(),
        ScrollingDirection = Enum.ScrollingDirection.Y
    }, sidebar)
    self:Bind(tabHolder, {ScrollBarImageColor3 = "Accent"})
    self.TabHolder = tabHolder

    -- Profile card (optional) ------------------------------------------
    if opts.Profile then
        local localPlayer = Players.LocalPlayer
        local pcard = create("Frame", {
            Position = UDim2.new(0, 0, 1, -56),
            Size = UDim2.new(1, -1, 0, 56),
            BackgroundTransparency = 1
        }, sidebar)
        hairline(pcard, UDim2.new(), UDim2.new(1, 0, 0, 1))

        local pimg = create("ImageLabel", {
            Position = UDim2.new(0, 12, 0, 11),
            Size = UDim2.fromOffset(34, 34),
            BorderSizePixel = 0
        }, pcard)
        round(pimg, 6)
        self:Bind(pimg, {BackgroundColor3 = "Card"})
        self:Stroke(pimg)

        self:Label(pcard, localPlayer.DisplayName, 14, UDim2.new(0, 56, 0, 10), FONT_BOLD, "Text", 96)
        self:Label(pcard, "@" .. localPlayer.Name, 12, UDim2.new(0, 56, 0, 28), FONT, "SubText", 96)

        task.spawn(function()
            local thumb = getThumbnail(localPlayer.UserId, "Headshot", 100)
            if thumb and pimg.Parent then
                pimg.Image = thumb
            end
        end)
    end

    -- Emblem (optional) -------------------------------------------------
    if opts.Emblem then
        local emblem = create("Frame", {
            Position = UDim2.new(0.5, -55, 1, opts.Profile and -190 or -130),
            Size = UDim2.fromOffset(110, 110),
            BackgroundTransparency = 1
        }, sidebar)

        local gradients = {}
        local function ring(size, thickness)
            local frame = create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0.5, 0, 0.5, 0),
                Size = UDim2.fromOffset(size, size),
                BackgroundTransparency = 1
            }, emblem)
            round(frame, 10)
            local stroke = create("UIStroke", {
                Color = Color3.new(1, 1, 1),
                Thickness = thickness,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            }, frame)
            local gradient = create("UIGradient", {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(0.6, 0.9),
                    NumberSequenceKeypoint.new(1, 0)
                })
            }, stroke)
            table.insert(gradients, gradient)
            return gradient
        end

        local ringOuter = ring(104, 2)
        local ringInner = ring(80, 1.5)
        self:OnTheme(function()
            for _, g in ipairs(gradients) do
                g.Color = ColorSequence.new(self.Theme.Accent, self.Theme.Glow)
            end
        end)

        local core = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.fromOffset(56, 56)
        }, emblem)
        round(core, 6)
        self:Bind(core, {BackgroundColor3 = "Card"})
        self:Stroke(core)

        local top = create("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 4, 0, 10),
            Size = UDim2.new(1, -8, 0, 22),
            Text = opts.Emblem.Text or "-",
            Font = MONO,
            TextSize = 20,
            TextScaled = true
        }, core)
        self:Bind(top, {TextColor3 = "Text"})
        create("UITextSizeConstraint", {MaxTextSize = 20, MinTextSize = 8}, top)

        local sub = create("TextLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 0, 0, 32),
            Size = UDim2.new(1, 0, 0, 12),
            Text = opts.Emblem.Sub or "",
            Font = FONT_BOLD,
            TextSize = 10
        }, core)
        self:Bind(sub, {TextColor3 = "SubText"})

        self._emblemFrame = emblem
        self.Emblem = {
            RingOuter = ringOuter,
            RingInner = ringInner,
            SetText = function(_, text)
                top.Text = tostring(text)
            end,
            SetSub = function(_, text)
                sub.Text = tostring(text)
            end
        }
    end

    -- Notification holder ----------------------------------------------
    local notifyHolder = create("Frame", {
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -16, 1, -16),
        Size = UDim2.new(0, 290, 1, -32),
        BackgroundTransparency = 1
    }, gui)
    create("UIListLayout", {
        Padding = UDim.new(0, 8),
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        SortOrder = Enum.SortOrder.LayoutOrder
    }, notifyHolder)
    self.NotifyHolder = notifyHolder
    local notifyScale = create("UIScale", {Scale = self._fit}, notifyHolder)

    ------------------------------------------------------------------
    -- Window behaviour
    ------------------------------------------------------------------

    -- Re-fits the interface when the screen or the chosen scale changes
    local function refit(animate)
        local fit = screenScale(width, height, self.Scale, self.AutoScale)
        if math.abs(fit - self._fit) < 0.001 then
            return
        end
        self._fit = fit
        notifyScale.Scale = fit
        if self.Open and self.Running then
            apply(windowScale, animate, 0.2, {Scale = fit})
        end
    end

    -- value: 0.5-1.5, multiplies the automatic size
    function self:SetScale(value)
        self.Scale = clampScale(value)
        saveSetting(self.Id, "Scale", self.Scale)
        refit(true)
    end

    function self:Toggle(show)
        if show == nil then
            show = not self.Open
        end
        self.Open = show
        if show then
            window.Visible = true
            tween(windowScale, 0.3, {Scale = self._fit}, Enum.EasingStyle.Back)
        else
            local t = tween(windowScale, 0.15, {Scale = self._fit * 0.9}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            t.Completed:Connect(function()
                if not self.Open then
                    window.Visible = false
                end
            end)
        end
    end

    function self:OnUnload(fn)
        table.insert(self.UnloadCallbacks, fn)
    end

    local function doUnload()
        if not self.Running then
            return
        end
        self.Running = false

        for _, fn in ipairs(self.UnloadCallbacks) do
            pcall(fn)
        end
        for _, connection in ipairs(self.Connections) do
            connection:Disconnect()
        end

        if env.__LimparyUnloaders[id] == doUnload then
            env.__LimparyUnloaders[id] = nil
        end

        tween(windowScale, 0.15, {Scale = self._fit * 0.8}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
        task.delay(0.17, function()
            gui:Destroy()
        end)
    end

    self.Unload = doUnload -- works as win:Unload() or win.Unload()
    env.__LimparyUnloaders[id] = doUnload

    closeButton.MouseButton1Click:Connect(function()
        self:Toggle(false)
        self:Notify({
            Title = "Interface hidden",
            Text = "Press " .. self.MenuKey.Name .. " to reopen Limprary.",
            Duration = 6
        })
    end)

    -- Dragging + slider dragging
    local dragging, dragStart, startPos = false, nil, nil

    header.InputBegan:Connect(function(input)
        if isPress(input) then
            dragging = true
            dragStart = input.Position
            startPos = window.Position
        end
    end)

    self:Connect(UserInputService.InputChanged, function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            if dragging then
                local delta = input.Position - dragStart
                window.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end
            if self._activeSlider then
                self._activeSlider(input.Position.X)
            end
        end
    end)

    self:Connect(UserInputService.InputEnded, function(input)
        if isPress(input) then
            dragging = false
            self._activeSlider = nil
        end
    end)

    self:Connect(UserInputService.InputBegan, function(input, processed)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end

        if self._listener then
            local listener = self._listener
            self._listener = nil
            listener(input.KeyCode)
            return
        end

        if processed or UserInputService:GetFocusedTextBox() then
            return
        end

        if input.KeyCode == self.MenuKey then
            self:Toggle()
            return
        end

        for _, bind in ipairs(self.Keybinds) do
            if bind.OnPress and bind.Value == input.KeyCode then
                task.spawn(bind.OnPress)
            end
        end
    end)

    -- Animation loop
    local clock = 0
    local frames, elapsed = 0, 0
    self:Connect(RunService.Heartbeat, function(dt)
        -- status bar and screen size check, twice a second
        frames += 1
        elapsed += dt
        if elapsed >= 0.5 then
            setStatus(fpsItem, math.floor(frames / elapsed + 0.5) .. " fps")
            setStatus(keyItem, menuHint())
            frames, elapsed = 0, 0
            refit(false)
            for _, sync in ipairs(self._canvases) do
                sync()
            end
        end

        if not self.Animations or not window.Visible then
            return
        end
        clock += dt

        strokeGradient.Rotation = (35 + clock * 20) % 360
        shimmerGradient.Offset = Vector2.new(((clock * 0.3) % 2) - 1, 0)

        if self.Emblem then
            self.Emblem.RingOuter.Rotation = (clock * 80) % 360
            self.Emblem.RingInner.Rotation = (-clock * 130) % 360
        end

        for i, pixel in ipairs(markPixels) do
            pixel.BackgroundTransparency = 0.3 - 0.3 * math.sin(clock * 3 - i * 0.7)
        end

        for _, p in ipairs(particles) do
            p.Y -= p.Speed * dt
            if p.Y < 0.25 then
                p.Y = 1.02
                p.X = math.random()
            end
            -- move in whole 3px steps so they read as pixels, and fade out on the way up
            p.Frame.Position = UDim2.new(p.X, 0, 0, math.floor(p.Y * artHeight / 3) * 3)
            local strength = math.clamp((p.Y - 0.25) / 0.75, 0, 1) * 0.4
            p.Frame.BackgroundTransparency = 1 - strength * (0.7 + 0.3 * math.sin(clock * 2 + p.Phase))
        end
    end)

    function self:SetAnimations(on)
        self.Animations = on
        art.Visible = on
    end
    art.Visible = self.Animations

    tween(windowScale, 0.45, {Scale = self._fit}, Enum.EasingStyle.Back)

    return self
end

----------------------------------------------------------------------
-- Theme control
----------------------------------------------------------------------

-- hue: 0-360 for a custom theme, nil for the default violet
function Window:SetTheme(hue)
    self.Hue = hue
    saveThemeHue(self.Id, hue)
    local new = hue and buildTheme(hue) or DefaultTheme
    for key, value in pairs(new) do
        self.Theme[key] = value
    end
    for _, bind in ipairs(self.Binds) do
        local inst, prop, key = bind[1], bind[2], bind[3]
        if inst.Parent then
            inst[prop] = self.Theme[key]
        end
    end
    for _, hook in ipairs(self.Hooks) do
        hook(false)
    end
end

----------------------------------------------------------------------
-- Notifications (opts.Image shows an icon, opts.Type = "Success" tints the border)
----------------------------------------------------------------------

local NOTIFY_WIDTH = 290

function Window:Notify(opts)
    opts = opts or {}
    local titleText = tostring(opts.Title or "Notice")
    local bodyText = tostring(opts.Text or "")

    local textX = opts.Image and 60 or 14
    local textW = NOTIFY_WIDTH - textX - 14

    -- measure the wrapped text so the whole message fits (with some slack,
    -- because scaled text can wrap slightly earlier)
    local measureW = math.floor(textW * 0.95)
    local titleH = math.ceil(measureText(titleText, 15, FONT_BOLD, measureW).Y) + 2
    local bodyH = bodyText ~= "" and (math.ceil(measureText(bodyText, 13, FONT, measureW).Y) + 2) or 0
    local height = 10 + titleH + (bodyH > 0 and (4 + bodyH) or 0) + 14
    height = math.max(height, opts.Image and 62 or 44)

    local slot = create("Frame", {
        Size = UDim2.new(1, 0, 0, height),
        BackgroundTransparency = 1
    }, self.NotifyHolder)

    local card = create("Frame", {
        Position = UDim2.new(1, 40, 0, 0),
        Size = UDim2.new(1, 0, 1, 0),
        BorderSizePixel = 0
    }, slot)
    round(card, 6)
    self:Bind(card, {BackgroundColor3 = "Card"})
    local tint = opts.Type == "Success" and "Good" or (opts.Type == "Warning" and "Gold" or "Accent")
    self:Stroke(card, tint).Transparency = 0.45

    -- time left before the notification closes
    local timer = create("Frame", {
        Position = UDim2.new(0, 14, 1, -5),
        Size = UDim2.new(1, -28, 0, 2),
        BorderSizePixel = 0
    }, card)
    self:Bind(timer, {BackgroundColor3 = tint})

    if opts.Image then
        local icon = create("ImageLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 10, 0, math.max(11, math.floor((height - 40) / 2))),
            Size = UDim2.fromOffset(40, 40),
            ScaleType = Enum.ScaleType.Fit
        }, card)
        round(icon, 6)
        setImage(icon, opts.Image)
    end

    local function wrapped(text, size, font, key, y, h)
        local l = create("TextLabel", {
            BackgroundTransparency = 1,
            Text = text,
            Font = font,
            TextSize = size,
            TextWrapped = true,
            TextTruncate = Enum.TextTruncate.None,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            Position = UDim2.new(0, textX, 0, y),
            Size = UDim2.new(1, -(textX + 14), 0, h)
        }, card)
        return self:Bind(l, {TextColor3 = key})
    end

    wrapped(titleText, 15, FONT_BOLD, "Text", 10, titleH)
    if bodyH > 0 then
        wrapped(bodyText, 13, FONT, "SubText", 10 + titleH + 4, bodyH)
    end

    tween(card, 0.35, {Position = UDim2.new(0, 0, 0, 0)}, Enum.EasingStyle.Quint)

    -- longer messages stay up longer
    local duration = opts.Duration or math.clamp(2 + (#titleText + #bodyText) / 18, 4, 12)
    tween(timer, duration, {Size = UDim2.new(0, 0, 0, 2)}, Enum.EasingStyle.Linear)
    task.delay(duration, function()
        if card.Parent then
            local t = tween(card, 0.3, {Position = UDim2.new(1, 40, 0, 0)}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
            t.Completed:Connect(function()
                local shrink = tween(slot, 0.2, {Size = UDim2.new(1, 0, 0, 0)})
                shrink.Completed:Connect(function()
                    slot:Destroy()
                end)
            end)
        end
    end)
end

----------------------------------------------------------------------
-- Tabs
----------------------------------------------------------------------

function Window:_paintTabs(animate)
    for name, tab in pairs(self.Tabs) do
        local on = name == self.CurrentTab
        apply(tab.Button, animate, 0.2, {
            BackgroundTransparency = on and 0 or 1,
            BackgroundColor3 = on and self.Theme.Panel or self.Theme.Selected,
            TextColor3 = on and self.Theme.Text or self.Theme.SubText
        })
        if tab._glyph then
            apply(tab._glyph, animate, 0.2, {Color = on and self.Theme.Accent2 or self.Theme.SubText})
        end
        tab.Dot.Visible = on
    end
end

function Window:SelectTab(name)
    self.CurrentTab = name
    self._statusTab.Text = "<> " .. tostring(name)
    for pageName, tab in pairs(self.Tabs) do
        local page = tab.Page
        if pageName == name then
            if not page.Visible then
                page.Position = UDim2.new(0, 0, 0, 16)
                page.Visible = true
                tween(page, 0.3, {Position = UDim2.new(0, 0, 0, 0)}, Enum.EasingStyle.Quint)
            end
        else
            page.Visible = false
        end
    end
    self:_paintTabs(true)
end

-- opts.Raw = true gives a plain Frame page (no list layout) for fully custom
-- content. Use tab.Page to parent your own instances.
-- opts.Icon = image shown beside the tab name (opts.IconTint = true tints it with the accent)
function Window:AddTab(name, opts)
    opts = opts or {}
    local index = #self.TabList + 1

    local tab = setmetatable({Window = self, Name = name, _order = 0, _fresh = true}, Tab)

    local pad = 40
    tab._pad = pad

    local button = create("TextButton", {
        Text = name,
        Font = FONT_MEDIUM,
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        BorderSizePixel = 0,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Position = UDim2.new(0, 0, 0, 6),
        Size = UDim2.new(1, 0, 0, 36)
    }, self.TabHolder)
    create("UIPadding", {PaddingLeft = UDim.new(0, pad)}, button)
    self:Bind(button, {BackgroundColor3 = "Selected", TextColor3 = "SubText"})

    if opts.Icon then
        local icon = create("ImageLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 13 - pad, 0.5, -10),
            Size = UDim2.fromOffset(20, 20),
            ScaleType = Enum.ScaleType.Fit
        }, button)
        setImage(icon, opts.Icon)
        if opts.IconTint then
            self:Bind(icon, {ImageColor3 = "Accent"})
        end
        tab.IconImage = icon
    else
        -- small file outline, like an editor tab
        local sheet = create("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 18 - pad, 0.5, -6),
            Size = UDim2.fromOffset(10, 12)
        }, button)
        round(sheet, 2)
        tab._glyph = self:Stroke(sheet, "SubText")
    end

    -- marker on the active tab
    local dot = create("Frame", {
        Size = UDim2.new(0, 2, 1, 0),
        Position = UDim2.new(0, -pad, 0, 0),
        BorderSizePixel = 0,
        Visible = false
    }, button)
    self:Bind(dot, {BackgroundColor3 = "Accent2"})

    local page
    if opts.Raw then
        page = create("Frame", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            Visible = false
        }, self.Content)
    else
        page = create("ScrollingFrame", {
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 4,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            Visible = false
        }, self.Content)
        self:Bind(page, {ScrollBarImageColor3 = "Accent"})
        local pageLayout = create("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder}, page)
        self:_fitCanvas(page, pageLayout, 24)
        create("UIPadding", {
            PaddingTop = UDim.new(0, 12),
            PaddingBottom = UDim.new(0, 12),
            PaddingLeft = UDim.new(0, 40),
            PaddingRight = UDim.new(0, 14)
        }, page)

        -- Line numbers live beside the page, not inside the widgets, so widget
        -- instances contain nothing a script would not expect.
        local gutter = create("Frame", {
            Size = UDim2.new(0, 30, 1, 0),
            BackgroundTransparency = 1,
            Visible = false
        }, self.Content)
        tab.Gutter = gutter
        tab._syncs = {}
        local function syncAll()
            for _, sync in pairs(tab._syncs) do
                sync()
            end
        end
        page:GetPropertyChangedSignal("Visible"):Connect(function()
            gutter.Visible = page.Visible
            syncAll()
        end)
        gutter:GetPropertyChangedSignal("AbsolutePosition"):Connect(syncAll)
    end

    tab.Button = button
    tab.Dot = dot
    tab.Page = page

    self.Tabs[name] = tab
    table.insert(self.TabList, tab)

    button.MouseEnter:Connect(function()
        if self.CurrentTab ~= name then
            tween(button, 0.15, {BackgroundTransparency = 0.8, TextColor3 = self.Theme.Text})
        end
    end)
    button.MouseLeave:Connect(function()
        if self.CurrentTab ~= name then
            tween(button, 0.15, {BackgroundTransparency = 1, TextColor3 = self.Theme.SubText})
        end
    end)
    button.MouseButton1Click:Connect(function()
        self:SelectTab(name)
    end)

    self:_layoutTabs(true)

    if index == 1 then
        self:SelectTab(name)
    end

    return tab
end

-- Re-fits every tab button to the sidebar. Runs whenever a tab is added:
--  * tab height, spacing and font shrink as tabs are added (and grow back to the max)
--  * the sidebar widens for long tab names (content area follows)
--  * the emblem hides itself if the tabs would otherwise not fit
--  * if tabs still do not fit at the minimum size, the list scrolls
local TAB_MIN_H, TAB_MAX_H = 28, 36
local TAB_GAP = 2
local SIDEBAR_MIN_W, SIDEBAR_MAX_W = 160, 240

function Window:_layoutTabs(animate)
    local n = #self.TabList
    if n == 0 then
        return
    end

    local H = self.SidebarHeight
    local top = 6
    local base = self._hasProfile and 70 or 12
    local withEmblem = self._emblemFrame and (self._hasProfile and 190 or 130) or base

    local function fit(reserved)
        local avail = H - reserved - top
        local h = math.floor((avail - TAB_GAP * (n - 1)) / n)
        return math.clamp(h, TAB_MIN_H, TAB_MAX_H), avail
    end

    local reserved = withEmblem
    local h = fit(reserved)
    local showEmblem = self._emblemFrame ~= nil
    if self._emblemFrame and h <= TAB_MIN_H then
        -- not enough room beside the emblem: drop it and reclaim the space
        local unclamped = (H - withEmblem - top - TAB_GAP * (n - 1)) / n
        if unclamped < TAB_MIN_H then
            reserved = base
            h = fit(reserved)
            showEmblem = false
        end
    end
    if self._emblemFrame then
        self._emblemFrame.Visible = showEmblem
    end

    local gap = TAB_GAP
    local textSize = math.clamp(math.floor(h * 0.42 + 0.5), 12, 15)
    local holderH = H - reserved
    local total = top + n * h + (n - 1) * gap + 8

    -- sidebar width from the longest tab name
    local needed = SIDEBAR_MIN_W
    for _, tab in ipairs(self.TabList) do
        local w = measureText(tab.Name, textSize, FONT_MEDIUM).X
        needed = math.max(needed, tab._pad + math.ceil(w) + 14)
    end
    local sidebarW = math.clamp(needed, SIDEBAR_MIN_W, SIDEBAR_MAX_W)
    self.SidebarWidth = sidebarW

    apply(self.Sidebar, animate, 0.3, {Size = UDim2.new(0, sidebarW, 1, 0)})
    apply(self.Content, animate, 0.3, {
        Position = UDim2.new(0, sidebarW, 0, 0),
        Size = UDim2.new(1, -sidebarW, 1, 0)
    })

    self.TabHolder.Size = UDim2.new(1, 0, 0, holderH)
    self.TabHolder.CanvasSize = UDim2.new(0, 0, 0, total > holderH and total or 0)

    local iconSize = math.min(20, h - 8)
    for i, tab in ipairs(self.TabList) do
        local anim = animate and not tab._fresh
        tab._fresh = nil
        apply(tab.Button, anim, 0.3, {
            Position = UDim2.new(0, 0, 0, top + (i - 1) * (h + gap)),
            Size = UDim2.new(1, 0, 0, h),
            TextSize = textSize
        })
        if tab.IconImage then
            tab.IconImage.Size = UDim2.fromOffset(iconSize, iconSize)
            tab.IconImage.Position = UDim2.new(0, 13 - tab._pad, 0.5, -iconSize / 2)
        end
    end
end

----------------------------------------------------------------------
-- Tab widgets
----------------------------------------------------------------------

function Tab:_place(inst)
    self._order += 1
    inst.LayoutOrder = self._order
    return inst
end

-- Editor-style line number for a widget; it lights up while the widget is hovered
function Tab:_number(inst, y, stroke)
    if not self.Gutter then
        return
    end
    local win, gutter, syncs = self.Window, self.Gutter, self._syncs
    local number = create("TextLabel", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 16),
        Font = MONO,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTransparency = 0.5,
        Text = tostring(self._order)
    }, gutter)
    win:Bind(number, {TextColor3 = "SubText"})

    local function sync()
        local offset = (inst.AbsolutePosition.Y - gutter.AbsolutePosition.Y) / win._scale.Scale
        number.Position = UDim2.new(0, 0, 0, offset + y)
        number.Visible = inst.Visible and inst.Parent == self.Page
    end
    syncs[inst] = sync
    inst:GetPropertyChangedSignal("AbsolutePosition"):Connect(sync)
    inst:GetPropertyChangedSignal("Visible"):Connect(sync)
    inst:GetPropertyChangedSignal("Parent"):Connect(sync)
    inst.Destroying:Connect(function()
        syncs[inst] = nil
        number:Destroy()
    end)

    inst.MouseEnter:Connect(function()
        tween(number, 0.12, {TextTransparency = 0, TextColor3 = win.Theme.Text})
        if stroke then
            tween(stroke, 0.12, {Color = win.Theme.Selected})
        end
    end)
    inst.MouseLeave:Connect(function()
        tween(number, 0.2, {TextTransparency = 0.5, TextColor3 = win.Theme.SubText})
        if stroke then
            tween(stroke, 0.2, {Color = win.Theme.Stroke})
        end
    end)
    sync()
end

function Tab:AddCard(height)
    local win = self.Window
    local card = create("Frame", {Size = UDim2.new(1, 0, 0, height or 60), BorderSizePixel = 0}, self.Page)
    round(card, 6)
    win:Bind(card, {BackgroundColor3 = "Card"})
    local stroke = win:Stroke(card)
    self:_place(card)
    self:_number(card, 12, stroke)
    return card
end

-- Reads like a code comment: "-- Farming". The dashes are separate, so .Text is just the title.
function Tab:AddSection(text)
    local win = self.Window
    local l = win:Label(self.Page, text, 16, UDim2.new(), FONT_BOLD, "Text", 322)
    create("UIPadding", {PaddingLeft = UDim.new(0, 22)}, l)
    win:Label(l, "--", 14, UDim2.new(0, -22, 0, 1), MONO, "Accent2", 20)
    self:_place(l)
    self:_number(l, 2)
    return l
end

function Tab:AddLabel(text)
    local l = self.Window:Label(self.Page, text, 13, UDim2.new(), FONT, "SubText", 400)
    self:_place(l)
    self:_number(l, 1)
    return {
        Instance = l,
        Set = function(_, value)
            l.Text = tostring(value)
        end
    }
end

function Tab:AddDivider()
    local win = self.Window
    local line = create("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        BorderSizePixel = 0,
        BackgroundTransparency = 0.3
    }, self.Page)
    win:Bind(line, {BackgroundColor3 = "Stroke"})
    return self:_place(line)
end

-- Wrapped, auto-sizing text card
function Tab:AddParagraph(opts)
    opts = opts or {}
    local win = self.Window
    local card = create("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        BorderSizePixel = 0
    }, self.Page)
    round(card, 6)
    win:Bind(card, {BackgroundColor3 = "Card"})
    local cardStroke = win:Stroke(card)
    create("UIPadding", {
        PaddingTop = UDim.new(0, 10),
        PaddingBottom = UDim.new(0, 12),
        PaddingLeft = UDim.new(0, 16),
        PaddingRight = UDim.new(0, 16)
    }, card)
    create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, card)

    local function makeLabel(text, size, font, key, order)
        local l = create("TextLabel", {
            BackgroundTransparency = 1,
            Text = text,
            Font = font,
            TextSize = size,
            TextWrapped = true,
            RichText = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            Size = UDim2.new(1, 0, 0, size + 4),
            LayoutOrder = order
        }, card)
        win:Bind(l, {TextColor3 = key})
        return l
    end

    local titleLabel = makeLabel(opts.Title or "", 16, FONT_BOLD, "Text", 1)
    titleLabel.Visible = opts.Title ~= nil
    local textLabel = makeLabel(opts.Text or "", 13, FONT, "SubText", 2)

    -- height follows the wrapped text
    local function fitText()
        local scale = win._scale.Scale
        local width = card.AbsoluteSize.X / scale - 32
        if width < 40 then
            width = 474
        end
        local function heightOf(label, size, font)
            local measured = measureText(plainText(label.Text), size, font, math.floor(width * 0.97)).Y
            -- TextBounds also covers rich text with custom font sizes
            local h = math.ceil(math.max(measured, label.TextBounds.Y / scale)) + 2
            label.Size = UDim2.new(1, 0, 0, h)
            return h
        end
        local h = 22 + heightOf(textLabel, 13, FONT)
        if titleLabel.Visible then
            h = h + heightOf(titleLabel, 16, FONT_BOLD) + 4
        end
        card.Size = UDim2.new(1, 0, 0, h)
    end
    card:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitText)
    titleLabel:GetPropertyChangedSignal("TextBounds"):Connect(fitText)
    textLabel:GetPropertyChangedSignal("TextBounds"):Connect(fitText)
    fitText()

    self:_place(card)
    self:_number(card, 12, cardStroke)
    return {
        Instance = card,
        Set = function(_, newTitle, newText)
            if newTitle ~= nil then
                titleLabel.Text = newTitle
                titleLabel.Visible = newTitle ~= ""
            end
            if newText ~= nil then
                textLabel.Text = newText
            end
            fitText()
        end
    }
end

local function titleAndDescription(win, card, opts)
    win:Label(card, opts.Title or "Option", 16, UDim2.new(0, 18, 0, 10), FONT_BOLD, "Text")
    if opts.Description then
        win:Label(card, opts.Description, 13, UDim2.new(0, 18, 0, 33), FONT, "SubText")
    end
end

-- Slider builder shared by standalone sliders and sliders nested in cards
local function buildSlider(win, parent, opts, placement, bgKey)
    local def = {
        Min = opts.Min or 0,
        Max = opts.Max or 100,
        Step = opts.Step or 1
    }
    def.Decimals = opts.Decimals or decimalsOf(def.Step)

    local obj = {Value = snapValue(opts.Default or def.Min, def)}

    local row = create("Frame", {
        Position = placement.Position,
        Size = placement.Size,
        BorderSizePixel = 0
    }, parent)
    round(row, 6)
    win:Bind(row, {BackgroundColor3 = bgKey})
    local rowStroke = win:Stroke(row)

    win:Label(row, opts.Title or "Slider", 14, UDim2.new(0, 14, 0, 6), FONT_BOLD, "Text", 220)

    local box = create("TextBox", {
        Position = UDim2.new(1, -76, 0, 4),
        Size = UDim2.fromOffset(62, 24),
        Font = MONO,
        TextSize = 13,
        ClearTextOnFocus = false,
        Text = ""
    }, row)
    round(box, 4)
    win:Bind(box, {BackgroundColor3 = "Background", TextColor3 = "Text"})
    win:Stroke(box)

    local hit = create("TextButton", {
        Text = "",
        AutoButtonColor = false,
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 14, 0, 32),
        Size = UDim2.new(1, -28, 0, 20)
    }, row)

    local bar = create("Frame", {
        Position = UDim2.new(0, 0, 0.5, -2),
        Size = UDim2.new(1, 0, 0, 4),
        BorderSizePixel = 0
    }, hit)
    round(bar, 2)
    win:Bind(bar, {BackgroundColor3 = "ToggleOff"})

    local fill = create("Frame", {Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0}, bar)
    round(fill, 2)
    win:Bind(fill, {BackgroundColor3 = "Accent"})

    -- caret-shaped handle
    local knob = create("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(6, 16),
        BorderSizePixel = 0
    }, hit)
    round(knob, 2)
    win:Bind(knob, {BackgroundColor3 = "Knob"})

    local function render()
        local alpha = (obj.Value - def.Min) / (def.Max - def.Min)
        fill.Size = UDim2.new(alpha, 0, 1, 0)
        knob.Position = UDim2.new(alpha, 0, 0.5, 0)
        box.Text = string.format("%." .. def.Decimals .. "f", obj.Value)
    end

    function obj:Set(value, silent)
        obj.Value = snapValue(value, def)
        setFlag(win, opts, obj.Value)
        render()
        if not silent and opts.Callback then
            task.spawn(opts.Callback, obj.Value)
        end
    end

    local function setFromX(x)
        local alpha = math.clamp((x - hit.AbsolutePosition.X) / hit.AbsoluteSize.X, 0, 1)
        obj:Set(def.Min + alpha * (def.Max - def.Min))
    end

    hit.InputBegan:Connect(function(input)
        if isPress(input) then
            win._activeSlider = setFromX
            tween(knob, 0.1, {Size = UDim2.fromOffset(8, 20)})
            setFromX(input.Position.X)
        end
    end)

    hit.InputEnded:Connect(function(input)
        if isPress(input) then
            tween(knob, 0.15, {Size = UDim2.fromOffset(6, 16)})
        end
    end)

    box.FocusLost:Connect(function()
        local number = tonumber(box.Text)
        if number then
            obj:Set(number)
        else
            render()
        end
    end)

    setFlag(win, opts, obj.Value)
    render()

    obj.Instance = row
    obj._stroke = rowStroke
    return obj
end

function Tab:AddSlider(opts)
    local obj = buildSlider(self.Window, self.Page, opts, {
        Position = UDim2.new(),
        Size = UDim2.new(1, 0, 0, 56)
    }, "Card")
    self:_place(obj.Instance)
    self:_number(obj.Instance, 8, obj._stroke)
    return obj
end

-- Toggle. Call toggle:AddSlider({...}) to nest sliders that slide open
-- when the toggle is switched on.
function Tab:AddToggle(opts)
    local win = self.Window
    local card = self:AddCard(60)
    card.ClipsDescendants = true
    titleAndDescription(win, card, opts)

    local obj = {Value = opts.Default == true, _full = 60, _children = 0}

    local track = create("Frame", {
        Position = UDim2.new(1, -62, 0, 19),
        Size = UDim2.fromOffset(44, 22),
        BorderSizePixel = 0
    }, card)
    round(track, 6)

    local knob = create("Frame", {
        Position = UDim2.new(0, 3, 0.5, -8),
        Size = UDim2.fromOffset(16, 16),
        BorderSizePixel = 0
    }, track)
    round(knob, 4)

    -- click area is larger than the switch itself
    local button = create("TextButton", {
        Text = "",
        BackgroundTransparency = 1,
        Position = UDim2.new(0, -10, 0, -8),
        Size = UDim2.new(1, 20, 1, 16)
    }, track)

    local function render(animate)
        local on = obj.Value
        apply(knob, animate, 0.2, {
            Position = on and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8),
            BackgroundColor3 = on and win.Theme.OnAccent or win.Theme.Knob
        })
        apply(track, animate, 0.2, {
            BackgroundColor3 = on and win.Theme.Accent or win.Theme.ToggleOff
        })
    end

    local function resize(animate)
        local target = UDim2.new(1, 0, 0, (obj.Value and obj._children > 0) and obj._full or 60)
        if animate then
            tween(card, 0.3, {Size = target}, Enum.EasingStyle.Quint)
        else
            card.Size = target
        end
    end

    function obj:Set(value, silent)
        obj.Value = value and true or false
        setFlag(win, opts, obj.Value)
        render(true)
        resize(true)
        if not silent and opts.Callback then
            task.spawn(opts.Callback, obj.Value)
        end
    end

    function obj:AddSlider(sliderOpts)
        if obj._children == 0 then
            local divider = create("Frame", {
                Position = UDim2.new(0, 12, 0, 60),
                Size = UDim2.new(1, -24, 0, 1),
                BorderSizePixel = 0
            }, card)
            win:Bind(divider, {BackgroundColor3 = "Stroke"})
        end
        local y = 66 + obj._children * 62
        obj._children += 1
        obj._full = y + 56 + 8
        local slider = buildSlider(win, card, sliderOpts, {
            Position = UDim2.new(0, 12, 0, y),
            Size = UDim2.new(1, -24, 0, 56)
        }, "Panel")
        resize(false)
        return slider
    end

    button.MouseButton1Click:Connect(function()
        obj:Set(not obj.Value)
    end)

    win:OnTheme(function()
        render(false)
    end)

    setFlag(win, opts, obj.Value)
    resize(false)
    obj.Instance = card
    return obj
end

function Tab:AddButton(opts)
    local win = self.Window
    local card = self:AddCard(60)
    titleAndDescription(win, card, opts)

    local button = create("TextButton", {
        Position = UDim2.new(1, -128, 0.5, -15),
        Size = UDim2.fromOffset(110, 30),
        Text = opts.ButtonText or "Run",
        Font = FONT_BOLD,
        TextSize = 14,
        AutoButtonColor = false
    }, card)
    round(button, 5)
    win:Bind(button, {BackgroundColor3 = "Accent", TextColor3 = "OnAccent"})

    button.MouseEnter:Connect(function()
        tween(button, 0.15, {BackgroundColor3 = win.Theme.Accent:Lerp(win.Theme.Text, 0.45)})
    end)
    button.MouseLeave:Connect(function()
        tween(button, 0.15, {BackgroundColor3 = win.Theme.Accent})
    end)
    button.MouseButton1Click:Connect(function()
        if opts.Callback then
            task.spawn(opts.Callback)
        end
    end)

    return {Instance = card, SetText = function(_, text) button.Text = text end}
end

function Tab:AddTextbox(opts)
    local win = self.Window
    local card = self:AddCard(60)
    titleAndDescription(win, card, opts)

    local box = create("TextBox", {
        Position = UDim2.new(1, -208, 0.5, -15),
        Size = UDim2.fromOffset(190, 30),
        Text = opts.Default or "",
        PlaceholderText = opts.Placeholder or "",
        Font = MONO,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClipsDescendants = true,
        ClearTextOnFocus = false
    }, card)
    round(box, 5)
    create("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8)}, box)
    win:Bind(box, {BackgroundColor3 = "Background", TextColor3 = "Text", PlaceholderColor3 = "SubText"})
    local stroke = win:Stroke(box)

    local obj = {Value = box.Text}

    function obj:Set(value, silent)
        box.Text = tostring(value)
        obj.Value = box.Text
        setFlag(win, opts, obj.Value)
        if not silent and opts.Callback then
            task.spawn(opts.Callback, obj.Value)
        end
    end

    box.Focused:Connect(function()
        tween(stroke, 0.2, {Color = win.Theme.Accent})
    end)
    box.FocusLost:Connect(function()
        tween(stroke, 0.2, {Color = win.Theme.Stroke})
        obj:Set(box.Text)
    end)

    setFlag(win, opts, obj.Value)
    obj.Instance = card
    return obj
end

-- Rebindable key. opts.OnPress fires when the key is pressed.
function Tab:AddKeybind(opts)
    local win = self.Window
    local card = self:AddCard(60)
    titleAndDescription(win, card, opts)

    local obj = {Value = opts.Default, Default = opts.Default, Listening = false, OnPress = opts.OnPress}

    local button = create("TextButton", {
        Position = UDim2.new(1, -118, 0.5, -15),
        Size = UDim2.fromOffset(100, 30),
        Text = "",
        Font = MONO,
        TextSize = 13,
        AutoButtonColor = false
    }, card)
    round(button, 5)
    win:Bind(button, {BackgroundColor3 = "Background", TextColor3 = "Text"})
    local stroke = win:Stroke(button, "Selected")

    local reset = create("TextButton", {
        Position = UDim2.new(1, -178, 0.5, -15),
        Size = UDim2.fromOffset(52, 30),
        BackgroundTransparency = 1,
        Text = "Reset",
        Font = FONT_MEDIUM,
        TextSize = 13,
        AutoButtonColor = false
    }, card)
    win:Bind(reset, {TextColor3 = "SubText"})
    reset.MouseEnter:Connect(function()
        tween(reset, 0.15, {TextColor3 = win.Theme.Accent})
    end)
    reset.MouseLeave:Connect(function()
        tween(reset, 0.15, {TextColor3 = win.Theme.SubText})
    end)

    local function render()
        button.Text = obj.Listening and "Press a key..." or (obj.Value and obj.Value.Name or "None")
        stroke.Thickness = obj.Listening and 2 or 1
        stroke.Color = obj.Listening and win.Theme.Accent2 or win.Theme.Selected
    end

    function obj:Set(key, silent)
        obj.Value = key
        obj.Listening = false
        setFlag(win, opts, key)
        render()
        if not silent and opts.Callback then
            task.spawn(opts.Callback, key)
        end
    end

    local function cancel()
        obj.Listening = false
        render()
    end

    button.MouseButton1Click:Connect(function()
        if win._cancelListen then
            win._cancelListen()
        end
        obj.Listening = true
        win._cancelListen = cancel
        win._listener = function(code)
            win._cancelListen = nil
            if code == Enum.KeyCode.Escape or code == Enum.KeyCode.Unknown then
                cancel()
            else
                obj:Set(code)
            end
        end
        render()
    end)

    reset.MouseButton1Click:Connect(function()
        if obj.Listening then
            win._listener = nil
            win._cancelListen = nil
        end
        obj:Set(obj.Default)
    end)

    table.insert(win.Keybinds, obj)
    setFlag(win, opts, obj.Value)
    render()
    obj.Instance = card
    return obj
end

-- Single-select chips: opts.Options = {"A", "B"} or {{Key = "a", Label = "A"}}
function Tab:AddChips(opts)
    local win = self.Window
    local card = self:AddCard(72)
    win:Label(card, opts.Title or "Select", 14, UDim2.new(0, 18, 0, 8), FONT_BOLD, "Text")

    local row = create("Frame", {
        Position = UDim2.new(0, 18, 0, 36),
        Size = UDim2.new(1, -36, 0, 26),
        BackgroundTransparency = 1
    }, card)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 6),
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder
    }, row)

    local obj = {Value = nil}
    local chips = {}

    local function paint(animate)
        for key, chip in pairs(chips) do
            local on = key == obj.Value
            apply(chip, animate, 0.18, {
                BackgroundColor3 = on and win.Theme.ToggleOn or win.Theme.Panel,
                TextColor3 = on and win.Theme.Text or win.Theme.SubText
            })
        end
    end

    function obj:Set(key, silent)
        obj.Value = key
        setFlag(win, opts, key)
        paint(true)
        if not silent and opts.Callback then
            task.spawn(opts.Callback, key)
        end
    end

    for i, option in ipairs(opts.Options or {}) do
        local key = type(option) == "table" and option.Key or option
        local text = type(option) == "table" and option.Label or tostring(option)

        local chip = create("TextButton", {
            Text = text,
            Font = FONT_MEDIUM,
            TextSize = 13,
            AutoButtonColor = false,
            Size = UDim2.fromOffset(math.ceil(measureText(text, 13, FONT_MEDIUM).X) + 28, 24),
            LayoutOrder = i
        }, row)
        round(chip, 5)
        win:Stroke(chip)
        chips[key] = chip

        chip.MouseButton1Click:Connect(function()
            obj:Set(key)
        end)
    end

    obj.Value = opts.Default
    if obj.Value == nil and opts.Options and opts.Options[1] then
        local first = opts.Options[1]
        obj.Value = type(first) == "table" and first.Key or first
    end
    setFlag(win, opts, obj.Value)

    win:OnTheme(function()
        paint(false)
    end)

    obj.Instance = card
    return obj
end

-- Status card: card:SetLines("Character: X", "Running"), card:SetActive(true)
function Tab:AddStatus(opts)
    opts = opts or {}
    local win = self.Window
    local card = self:AddCard(88)

    win:Label(card, opts.Title or "Status", 20, UDim2.new(0, 18, 0, 10), FONT_BOLD, "Text", 240)
    local line1 = win:Label(card, opts.Line1 or "-", 13, UDim2.new(0, 18, 0, 40), MONO, "SubText")
    local line2 = win:Label(card, opts.Line2 or "Disabled", 13, UDim2.new(0, 18, 0, 60), MONO, "SubText")

    local dot = create("Frame", {
        Position = UDim2.new(1, -28, 0, 16),
        Size = UDim2.fromOffset(10, 10),
        BorderSizePixel = 0
    }, card)
    round(dot, 5)

    local active = false
    local function paint(animate)
        apply(dot, animate, 0.25, {
            BackgroundColor3 = active and win.Theme.Good or win.Theme.ToggleOff
        })
    end
    win:OnTheme(paint)

    local obj = {Instance = card}

    function obj:SetLines(a, b)
        if a then line1.Text = a end
        if b then line2.Text = b end
    end

    function obj:SetActive(on)
        active = on and true or false
        paint(true)
        if not active then
            dot.BackgroundTransparency = 0
        end
    end

    -- subtle pulse while active
    win:Connect(RunService.Heartbeat, function()
        if active and win.Animations and win.Frame.Visible then
            local pulse = 0.5 + 0.5 * math.sin(os.clock() * 3)
            dot.BackgroundTransparency = 0.7 * (1 - pulse)
        end
    end)

    return obj
end

----------------------------------------------------------------------
-- Progress bar
----------------------------------------------------------------------

function Tab:AddProgress(opts)
    opts = opts or {}
    local win = self.Window
    local card = self:AddCard(58)
    local min, max = opts.Min or 0, opts.Max or 100

    win:Label(card, opts.Title or "Progress", 15, UDim2.new(0, 18, 0, 8), FONT_BOLD, "Text")

    local valueLabel = create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -118, 0, 8),
        Size = UDim2.fromOffset(100, 20),
        Font = MONO,
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Right,
        Text = ""
    }, card)
    win:Bind(valueLabel, {TextColor3 = "SubText"})

    local bar = create("Frame", {
        Position = UDim2.new(0, 18, 0, 39),
        Size = UDim2.new(1, -36, 0, 6),
        BorderSizePixel = 0
    }, card)
    round(bar, 2)
    win:Bind(bar, {BackgroundColor3 = "ToggleOff"})

    local fill = create("Frame", {Size = UDim2.new(0, 0, 1, 0), BorderSizePixel = 0}, bar)
    round(fill, 2)
    win:Bind(fill, {BackgroundColor3 = "Accent"})

    local obj = {Value = opts.Default or min, Instance = card}

    function obj:Set(value, text)
        obj.Value = math.clamp(value, min, max)
        local alpha = (obj.Value - min) / math.max(max - min, 1e-9)
        tween(fill, 0.25, {Size = UDim2.new(alpha, 0, 1, 0)}, Enum.EasingStyle.Quint)
        valueLabel.Text = text or (opts.Format and opts.Format(obj.Value, alpha)) or string.format("%d%%", alpha * 100 + 0.5)
        setFlag(win, opts, obj.Value)
    end

    obj:Set(obj.Value)
    return obj
end

----------------------------------------------------------------------
-- Dropdown (single or multi select)
----------------------------------------------------------------------

local function optionKey(option)
    if type(option) == "table" then
        return option.Key ~= nil and option.Key or option.Label
    end
    return option
end

local function optionLabel(option)
    if type(option) == "table" then
        return tostring(option.Label or option.Key)
    end
    return tostring(option)
end

function Tab:AddDropdown(opts)
    opts = opts or {}
    local win = self.Window
    local card = self:AddCard(60)
    card.ClipsDescendants = true
    titleAndDescription(win, card, opts)

    local multi = opts.Multi == true
    local obj = {Options = opts.Options or {}, Open = false, Instance = card}
    local selected = {}
    local rows = {}

    local button = create("TextButton", {
        Position = UDim2.new(1, -208, 0, 15),
        Size = UDim2.fromOffset(190, 30),
        Font = FONT_MEDIUM,
        TextSize = 13,
        AutoButtonColor = false,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Text = ""
    }, card)
    round(button, 5)
    win:Bind(button, {BackgroundColor3 = "Background", TextColor3 = "Text"})
    win:Stroke(button, "Selected")
    create("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 24)}, button)

    local arrow = create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(1, 2, 0, 0),
        Size = UDim2.fromOffset(18, 30),
        Font = MONO,
        TextSize = 12,
        Text = "v"
    }, button)
    win:Bind(arrow, {TextColor3 = "SubText"})

    local list = create("ScrollingFrame", {
        Position = UDim2.new(0, 12, 0, 68),
        Size = UDim2.new(1, -24, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        CanvasSize = UDim2.new()
    }, card)
    win:Bind(list, {ScrollBarImageColor3 = "Accent"})
    local listLayout = create("UIListLayout", {Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder}, list)
    win:_fitCanvas(list, listLayout, 0)

    local function listHeight()
        return math.min(#obj.Options, opts.MaxVisible or 6) * 30
    end

    local function recompute()
        if multi then
            local value = {}
            for _, option in ipairs(obj.Options) do
                if selected[optionKey(option)] then
                    table.insert(value, optionKey(option))
                end
            end
            obj.Value = value
        end
    end

    local function paint(animate)
        for key, row in pairs(rows) do
            local on = selected[key] == true
            apply(row, animate, 0.15, {
                BackgroundColor3 = on and win.Theme.ToggleOn or win.Theme.Panel,
                TextColor3 = on and win.Theme.Text or win.Theme.SubText
            })
        end

        local text
        if multi then
            local labels = {}
            for _, option in ipairs(obj.Options) do
                if selected[optionKey(option)] then
                    table.insert(labels, optionLabel(option))
                end
            end
            text = #labels > 0 and table.concat(labels, ", ") or "None"
        else
            text = "None"
            for _, option in ipairs(obj.Options) do
                if optionKey(option) == obj.Value then
                    text = optionLabel(option)
                end
            end
        end
        button.Text = text
    end

    local function resize(animate)
        local target = UDim2.new(1, 0, 0, obj.Open and (60 + 8 + listHeight() + 10) or 60)
        if animate then
            tween(card, 0.3, {Size = target}, Enum.EasingStyle.Quint)
        else
            card.Size = target
        end
        list.Size = UDim2.new(1, -24, 0, listHeight())
        arrow.Text = obj.Open and "^" or "v"
    end

    local function pick(key)
        if multi then
            selected[key] = not selected[key] or nil
            recompute()
        else
            selected = {[key] = true}
            obj.Value = key
            obj.Open = false
            resize(true)
        end
        setFlag(win, opts, obj.Value)
        paint(true)
        if opts.Callback then
            task.spawn(opts.Callback, obj.Value)
        end
    end

    local function rebuild()
        for _, row in pairs(rows) do
            row:Destroy()
        end
        rows = {}
        for i, option in ipairs(obj.Options) do
            local key = optionKey(option)
            local row = create("TextButton", {
                Size = UDim2.new(1, -6, 0, 28),
                Font = FONT_MEDIUM,
                TextSize = 13,
                AutoButtonColor = false,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = optionLabel(option),
                LayoutOrder = i
            }, list)
            round(row, 4)
            create("UIPadding", {PaddingLeft = UDim.new(0, 10)}, row)
            rows[key] = row
            row.MouseButton1Click:Connect(function()
                pick(key)
            end)
        end
        paint(false)
        resize(false)
    end

    function obj:Set(value, silent)
        selected = {}
        if multi then
            for _, key in ipairs(type(value) == "table" and value or {}) do
                selected[key] = true
            end
            recompute()
        else
            obj.Value = value
            if value ~= nil then
                selected[value] = true
            end
        end
        setFlag(win, opts, obj.Value)
        paint(true)
        if not silent and opts.Callback then
            task.spawn(opts.Callback, obj.Value)
        end
    end

    function obj:Refresh(newOptions)
        obj.Options = newOptions or {}
        local keep = {}
        for _, option in ipairs(obj.Options) do
            keep[optionKey(option)] = true
        end
        for key in pairs(selected) do
            if not keep[key] then
                selected[key] = nil
            end
        end
        if not multi and not keep[obj.Value] then
            obj.Value = nil
        end
        recompute()
        rebuild()
    end

    function obj:SetOpen(open)
        obj.Open = open and true or false
        resize(true)
    end

    button.MouseButton1Click:Connect(function()
        obj:SetOpen(not obj.Open)
    end)

    win:OnTheme(function()
        paint(false)
    end)

    -- initial value
    if multi then
        for _, key in ipairs(type(opts.Default) == "table" and opts.Default or {}) do
            selected[key] = true
        end
        obj.Value = {}
        recompute()
    else
        obj.Value = opts.Default
        if obj.Value == nil and obj.Options[1] ~= nil then
            obj.Value = optionKey(obj.Options[1])
        end
        if obj.Value ~= nil then
            selected[obj.Value] = true
        end
    end
    rebuild()
    setFlag(win, opts, obj.Value)

    return obj
end

----------------------------------------------------------------------
-- Color picker (HSV sliders)
----------------------------------------------------------------------

function Tab:AddColorPicker(opts)
    opts = opts or {}
    local win = self.Window
    local card = self:AddCard(60)
    card.ClipsDescendants = true
    titleAndDescription(win, card, opts)

    local obj = {Value = opts.Default or Color3.fromRGB(150, 120, 235), Open = false, Instance = card}
    local h, s, v = obj.Value:ToHSV()

    local preview = create("TextButton", {
        Position = UDim2.new(1, -70, 0, 16),
        Size = UDim2.fromOffset(52, 28),
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = obj.Value
    }, card)
    round(preview, 5)
    win:Stroke(preview, "Selected")

    local divider = create("Frame", {
        Position = UDim2.new(0, 12, 0, 60),
        Size = UDim2.new(1, -24, 0, 1),
        BorderSizePixel = 0
    }, card)
    win:Bind(divider, {BackgroundColor3 = "Stroke"})

    local sliders = {}

    local function refresh(silent)
        obj.Value = Color3.fromHSV(h, s, v)
        preview.BackgroundColor3 = obj.Value
        setFlag(win, opts, obj.Value)
        if not silent and opts.Callback then
            task.spawn(opts.Callback, obj.Value)
        end
    end

    local function makeSlider(index, title, max, default, onChange)
        return buildSlider(win, card, {
            Title = title, Min = 0, Max = max, Step = 1, Default = default,
            Callback = onChange
        }, {
            Position = UDim2.new(0, 12, 0, 66 + (index - 1) * 62),
            Size = UDim2.new(1, -24, 0, 56)
        }, "Panel")
    end

    sliders.H = makeSlider(1, "Hue", 360, h * 360, function(value) h = value / 360; refresh() end)
    sliders.S = makeSlider(2, "Saturation", 100, s * 100, function(value) s = value / 100; refresh() end)
    sliders.V = makeSlider(3, "Brightness", 100, v * 100, function(value) v = value / 100; refresh() end)

    local fullHeight = 66 + 2 * 62 + 56 + 8

    function obj:SetOpen(open)
        obj.Open = open and true or false
        tween(card, 0.3, {Size = UDim2.new(1, 0, 0, obj.Open and fullHeight or 60)}, Enum.EasingStyle.Quint)
    end

    function obj:Set(color, silent)
        h, s, v = color:ToHSV()
        sliders.H:Set(h * 360, true)
        sliders.S:Set(s * 100, true)
        sliders.V:Set(v * 100, true)
        refresh(silent)
    end

    preview.MouseButton1Click:Connect(function()
        obj:SetOpen(not obj.Open)
    end)

    setFlag(win, opts, obj.Value)
    return obj
end

----------------------------------------------------------------------
-- Images
----------------------------------------------------------------------

function Tab:AddImage(opts)
    opts = opts or {}
    local win = self.Window
    local height = opts.Height or 160
    local top = opts.Title and 34 or 10
    local bottom = opts.Caption and 32 or 10
    local card = self:AddCard(top + height + bottom)

    local titleLabel = opts.Title and win:Label(card, opts.Title, 16, UDim2.new(0, 18, 0, 8), FONT_BOLD, "Text")

    local img = create("ImageLabel", {
        Position = UDim2.new(0, 12, 0, top),
        Size = UDim2.new(1, -24, 0, height),
        BorderSizePixel = 0,
        ScaleType = Enum.ScaleType[opts.ScaleType or "Fit"] or Enum.ScaleType.Fit
    }, card)
    round(img, 5)
    win:Bind(img, {BackgroundColor3 = "Panel"})
    if opts.RectOffset then
        img.ImageRectOffset = opts.RectOffset
    end
    if opts.RectSize then
        img.ImageRectSize = opts.RectSize
    end
    setImage(img, opts.Image)

    local captionLabel = opts.Caption and win:Label(card, opts.Caption, 13, UDim2.new(0, 18, 0, top + height + 8), FONT, "SubText")

    if opts.Callback then
        local click = create("TextButton", {
            Text = "",
            BackgroundTransparency = 1,
            Position = img.Position,
            Size = img.Size
        }, card)
        click.MouseButton1Click:Connect(function()
            task.spawn(opts.Callback)
        end)
    end

    return {
        Instance = card,
        Image = img,
        Set = function(_, src)
            setImage(img, src)
        end,
        SetTitle = function(_, text)
            if titleLabel then titleLabel.Text = text end
        end,
        SetCaption = function(_, text)
            if captionLabel then captionLabel.Text = text end
        end
    }
end

-- Grid of clickable images. Items = {{Image = id, Title = "x", Callback = fn}}
function Tab:AddGallery(opts)
    opts = opts or {}
    local win = self.Window
    local cols = opts.Columns or 4
    local cellHeight = opts.CellHeight or 90
    local top = opts.Title and 34 or 10
    local card = self:AddCard(top + cellHeight + 18)

    if opts.Title then
        win:Label(card, opts.Title, 16, UDim2.new(0, 18, 0, 8), FONT_BOLD, "Text")
    end

    local grid = create("Frame", {
        Position = UDim2.new(0, 10, 0, top),
        Size = UDim2.new(1, -20, 0, cellHeight),
        BackgroundTransparency = 1
    }, card)
    create("UIGridLayout", {
        CellPadding = UDim2.fromOffset(8, 8),
        CellSize = UDim2.new(1 / cols, -8, 0, cellHeight),
        SortOrder = Enum.SortOrder.LayoutOrder
    }, grid)

    local obj = {Items = {}, Instance = card}

    local function relayout()
        local rowsCount = math.max(1, math.ceil(#obj.Items / cols))
        local gridHeight = rowsCount * (cellHeight + 8) - 8
        grid.Size = UDim2.new(1, -20, 0, gridHeight)
        card.Size = UDim2.new(1, 0, 0, top + gridHeight + 12)
    end

    function obj:AddItem(item)
        table.insert(obj.Items, item)

        local cell = create("TextButton", {
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = #obj.Items
        }, grid)
        round(cell, 5)
        win:Bind(cell, {BackgroundColor3 = "Panel"})
        local stroke = win:Stroke(cell)

        local img = create("ImageLabel", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 4, 0, 4),
            Size = UDim2.new(1, -8, 1, item.Title and -24 or -8),
            ScaleType = Enum.ScaleType.Fit
        }, cell)
        setImage(img, item.Image)

        if item.Title then
            local label = create("TextLabel", {
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 4, 1, -20),
                Size = UDim2.new(1, -8, 0, 16),
                Font = FONT_MEDIUM,
                TextSize = 11,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Text = item.Title
            }, cell)
            win:Bind(label, {TextColor3 = "SubText"})
        end

        cell.MouseEnter:Connect(function()
            tween(stroke, 0.15, {Color = win.Theme.Accent})
        end)
        cell.MouseLeave:Connect(function()
            tween(stroke, 0.15, {Color = win.Theme.Stroke})
        end)
        cell.MouseButton1Click:Connect(function()
            local callback = item.Callback or opts.Callback
            if callback then
                task.spawn(callback, item)
            end
        end)

        item._cell = cell
        relayout()
        return cell
    end

    function obj:Clear()
        for _, item in ipairs(obj.Items) do
            if item._cell then
                item._cell:Destroy()
            end
        end
        obj.Items = {}
        relayout()
    end

    for _, item in ipairs(opts.Items or {}) do
        obj:AddItem(item)
    end
    relayout()

    return obj
end

----------------------------------------------------------------------
-- Roblox avatars / players
----------------------------------------------------------------------

-- Avatar card: opts.User = username | userId | Player (defaults to you)
-- opts.Type = "Headshot" | "Bust" | "Full", opts.Size = image size in pixels
function Tab:AddAvatar(opts)
    opts = opts or {}
    local win = self.Window
    local size = opts.Size or 64
    local card = self:AddCard(size + 20)

    local img = create("ImageLabel", {
        Position = UDim2.new(0, 14, 0, 10),
        Size = UDim2.fromOffset(size, size),
        BorderSizePixel = 0,
        ScaleType = Enum.ScaleType.Fit
    }, card)
    round(img, opts.Square and 6 or size)
    win:Bind(img, {BackgroundColor3 = "Panel"})
    win:Stroke(img, "Accent", 1.5)

    local textX = size + 28
    local nameLabel = win:Label(card, "Loading...", 17, UDim2.new(0, textX, 0, math.max(10, size / 2 - 28)), FONT_BOLD, "Text")
    local userLabel = win:Label(card, "", 13, UDim2.new(0, textX, 0, math.max(10, size / 2 - 28) + 24), FONT, "SubText")
    local idLabel = win:Label(card, opts.Extra or "", 12, UDim2.new(0, textX, 0, math.max(10, size / 2 - 28) + 42), FONT, "SubText")

    local obj = {Instance = card, UserId = nil}

    function obj:SetUser(user)
        task.spawn(function()
            local userId = getUserId(user)
            if not userId then
                nameLabel.Text = "User not found"
                userLabel.Text = ""
                idLabel.Text = ""
                img.Image = ""
                return
            end
            obj.UserId = userId
            local name, display = getUserName(userId)
            nameLabel.Text = display
            userLabel.Text = "@" .. name
            idLabel.Text = opts.Extra or ("ID: " .. userId)
            local thumb = getThumbnail(userId, opts.Type or "Headshot", opts.ThumbSize or (size > 150 and 420 or 150))
            if thumb and img.Parent then
                img.Image = thumb
            end
        end)
    end

    obj:SetUser(opts.User)
    return obj
end

-- Live list of players in the server with headshots
function Tab:AddPlayerList(opts)
    opts = opts or {}
    local win = self.Window
    local height = opts.Height or 220
    local card = self:AddCard(height)

    local titleLabel = win:Label(card, opts.Title or "Players", 16, UDim2.new(0, 18, 0, 8), FONT_BOLD, "Text", 200)

    local list = create("ScrollingFrame", {
        Position = UDim2.new(0, 10, 0, 36),
        Size = UDim2.new(1, -20, 1, -46),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        CanvasSize = UDim2.new()
    }, card)
    win:Bind(list, {ScrollBarImageColor3 = "Accent"})
    local listLayout = create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, list)
    win:_fitCanvas(list, listLayout, 0)

    local obj = {Selected = nil, Rows = {}, Instance = card}

    local function paintRows()
        for player, row in pairs(obj.Rows) do
            tween(row, 0.15, {
                BackgroundColor3 = obj.Selected == player and win.Theme.ToggleOn or win.Theme.Panel
            })
        end
    end

    local function addPlayer(player)
        if obj.Rows[player] then
            return
        end
        if opts.IncludeSelf == false and player == Players.LocalPlayer then
            return
        end

        local row = create("TextButton", {
            Size = UDim2.new(1, -6, 0, 44),
            Text = "",
            AutoButtonColor = false,
            LayoutOrder = #list:GetChildren()
        }, list)
        round(row, 5)
        win:Bind(row, {BackgroundColor3 = "Panel"})

        local head = create("ImageLabel", {
            Position = UDim2.new(0, 8, 0, 5),
            Size = UDim2.fromOffset(34, 34),
            BorderSizePixel = 0
        }, row)
        round(head, 5)
        win:Bind(head, {BackgroundColor3 = "Card"})

        win:Label(row, player.DisplayName, 14, UDim2.new(0, 52, 0, 4), FONT_BOLD, "Text")
        win:Label(row, "@" .. player.Name, 12, UDim2.new(0, 52, 0, 23), FONT, "SubText")

        task.spawn(function()
            local thumb = getThumbnail(player.UserId, "Headshot", 48)
            if thumb and head.Parent then
                head.Image = thumb
            end
        end)

        row.MouseButton1Click:Connect(function()
            obj.Selected = player
            paintRows()
            if opts.Callback then
                task.spawn(opts.Callback, player)
            end
        end)

        obj.Rows[player] = row
        titleLabel.Text = (opts.Title or "Players") .. " (" .. #Players:GetPlayers() .. ")"
    end

    local function removePlayer(player)
        local row = obj.Rows[player]
        if row then
            row:Destroy()
            obj.Rows[player] = nil
        end
        if obj.Selected == player then
            obj.Selected = nil
        end
        titleLabel.Text = (opts.Title or "Players") .. " (" .. math.max(#Players:GetPlayers() - 1, 0) .. ")"
    end

    for _, player in ipairs(Players:GetPlayers()) do
        addPlayer(player)
    end
    win:Connect(Players.PlayerAdded, addPlayer)
    win:Connect(Players.PlayerRemoving, removePlayer)

    win:OnTheme(function()
        paintRows()
    end)

    return obj
end

----------------------------------------------------------------------
-- 3D model / avatar viewer
----------------------------------------------------------------------

-- opts.Model = Instance (cloned), opts.Asset = asset id, opts.User = username/userId (R15 avatar)
-- Drag to rotate, scroll to zoom. opts.AutoRotate defaults to true.
function Tab:AddModelViewer(opts)
    opts = opts or {}
    local win = self.Window
    local viewHeight = opts.Height or 220
    local top = opts.Title and 34 or 10
    local card = self:AddCard(top + viewHeight + 10)

    if opts.Title then
        win:Label(card, opts.Title, 16, UDim2.new(0, 18, 0, 8), FONT_BOLD, "Text")
    end

    local vp = create("ViewportFrame", {
        Position = UDim2.new(0, 10, 0, top),
        Size = UDim2.new(1, -20, 0, viewHeight),
        BorderSizePixel = 0,
        Active = true,
        Ambient = Color3.fromRGB(150, 150, 170),
        LightColor = Color3.fromRGB(255, 255, 255),
        LightDirection = Vector3.new(-1, -1, -0.6)
    }, card)
    round(vp, 5)
    win:Bind(vp, {BackgroundColor3 = "Background"})
    win:Stroke(vp)

    local cam = create("Camera", {FieldOfView = 40}, vp)
    vp.CurrentCamera = cam

    local obj = {
        AutoRotate = opts.AutoRotate ~= false,
        Instance = card,
        Model = nil
    }

    local yaw = opts.Yaw or 0.6
    local pitch = opts.Pitch or -0.2
    local zoom = opts.Zoom or 1
    local center, baseDist = Vector3.zero, 10
    local dragging = false
    local rotateSpeed = opts.RotateSpeed or 0.6

    local function updateCamera()
        local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
        cam.CFrame = CFrame.new(center) * rot * CFrame.new(0, 0, baseDist * zoom)
    end

    function obj:SetModel(inst, keepOriginal)
        if obj.Model then
            obj.Model:Destroy()
            obj.Model = nil
        end
        if not inst then
            return
        end

        local clone = keepOriginal and inst or inst:Clone()
        if not clone:IsA("Model") then
            local wrapper = Instance.new("Model")
            clone.Parent = wrapper
            clone = wrapper
        end

        for _, d in ipairs(clone:GetDescendants()) do
            if d:IsA("LuaSourceContainer") then
                d:Destroy()
            elseif d:IsA("BasePart") then
                d.Anchored = true
            end
        end

        local ok, cf, size = pcall(function()
            return clone:GetBoundingBox()
        end)
        if not ok or size.Magnitude < 0.01 then
            clone:Destroy()
            return
        end

        center = cf.Position
        baseDist = (size.Magnitude / 2) / math.tan(math.rad(cam.FieldOfView / 2)) * 1.05
        clone.Parent = vp
        obj.Model = clone
        updateCamera()
    end

    -- Loads a catalog/asset model (needs game:GetObjects from an executor, or LoadAsset)
    function obj:SetAsset(assetId)
        task.spawn(function()
            local url = "rbxassetid://" .. tostring(assetId)
            local ok, result = pcall(function()
                return game:GetObjects(url)[1]
            end)
            if not (ok and result) then
                ok, result = pcall(function()
                    return InsertService:LoadAsset(tonumber(assetId))
                end)
            end
            if ok and result then
                obj:SetModel(result, true)
            end
        end)
    end

    -- Builds an R15 rig with a user's current avatar
    function obj:SetUser(user)
        task.spawn(function()
            local userId = getUserId(user)
            if not userId then
                return
            end
            local ok, description = pcall(Players.GetHumanoidDescriptionFromUserId, Players, userId)
            if not ok or not description then
                return
            end
            local ok2, rig = pcall(Players.CreateHumanoidModelFromDescription, Players, description, Enum.HumanoidRigType.R15)
            if ok2 and rig then
                obj:SetModel(rig, true)
            end
        end)
    end

    function obj:SetAutoRotate(on)
        obj.AutoRotate = on and true or false
    end

    function obj:SetZoom(value)
        zoom = math.clamp(value, 0.3, 3)
        updateCamera()
    end

    vp.InputBegan:Connect(function(input)
        if isPress(input) then
            dragging = true
        end
    end)
    vp.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseWheel then
            zoom = math.clamp(zoom - input.Position.Z * 0.1, 0.3, 3)
            updateCamera()
        end
    end)
    win:Connect(UserInputService.InputEnded, function(input)
        if isPress(input) then
            dragging = false
        end
    end)
    win:Connect(UserInputService.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch) then
            yaw -= input.Delta.X * 0.012
            pitch = math.clamp(pitch - input.Delta.Y * 0.01, -1.3, 1.3)
            updateCamera()
        end
    end)

    local page = self.Page
    win:Connect(RunService.Heartbeat, function(dt)
        if obj.AutoRotate and not dragging and obj.Model and page.Visible and win.Frame.Visible then
            yaw += dt * rotateSpeed
            updateCamera()
        end
    end)

    updateCamera()

    if opts.Model then
        obj:SetModel(opts.Model)
    elseif opts.Asset then
        obj:SetAsset(opts.Asset)
    elseif opts.User ~= nil then
        obj:SetUser(opts.User)
    end

    return obj
end

Tab.AddAvatarViewer = Tab.AddModelViewer

----------------------------------------------------------------------
-- Game info card (thumbnail, name, PlaceId, UniverseId, creator, players)
----------------------------------------------------------------------

-- opts.PlaceId defaults to the current game. Fetching yields, so it runs in a task.
function Tab:AddGameInfo(opts)
    opts = opts or {}
    local win = self.Window
    local card = self:AddCard(92)

    local img = create("ImageLabel", {
        Position = UDim2.new(0, 14, 0, 14),
        Size = UDim2.fromOffset(64, 64),
        BorderSizePixel = 0,
        ScaleType = Enum.ScaleType.Crop
    }, card)
    round(img, 6)
    win:Bind(img, {BackgroundColor3 = "Panel"})
    win:Stroke(img, "Selected")

    local textX = 92
    local nameLabel = win:Label(card, "Loading...", 16, UDim2.new(0, textX, 0, 8), FONT_BOLD, "Text")
    local placeLabel = win:Label(card, "Place ID: " .. tostring(opts.PlaceId or game.PlaceId), 12, UDim2.new(0, textX, 0, 30), MONO, "SubText")
    local universeLabel = win:Label(card, "Universe ID: ...", 12, UDim2.new(0, textX, 0, 48), MONO, "SubText")
    local creatorLabel = win:Label(card, "", 12, UDim2.new(0, textX, 0, 65), FONT, "SubText")

    local obj = {Instance = card, Info = nil, Image = img}

    local clipboard = (typeof(setclipboard) == "function" and setclipboard)
        or (typeof(toclipboard) == "function" and toclipboard)
    if clipboard then
        local copy = create("TextButton", {
            Position = UDim2.new(1, -86, 0.5, -14),
            Size = UDim2.fromOffset(72, 28),
            Text = "Copy ID",
            Font = FONT_BOLD,
            TextSize = 13,
            AutoButtonColor = false
        }, card)
        round(copy, 5)
        win:Bind(copy, {BackgroundColor3 = "Accent", TextColor3 = "OnAccent"})
        copy.MouseEnter:Connect(function()
            tween(copy, 0.15, {BackgroundColor3 = win.Theme.Accent:Lerp(win.Theme.Text, 0.45)})
        end)
        copy.MouseLeave:Connect(function()
            tween(copy, 0.15, {BackgroundColor3 = win.Theme.Accent})
        end)
        copy.MouseButton1Click:Connect(function()
            local id = obj.Info and obj.Info.PlaceId or opts.PlaceId or game.PlaceId
            pcall(clipboard, tostring(id))
            win:Notify({Title = "Copied", Text = "Place ID " .. tostring(id), Type = "Success", Duration = 2})
        end)
    end

    function obj:Refresh(placeId)
        task.spawn(function()
            local info = getGameInfo(placeId or opts.PlaceId)
            if not card.Parent then
                return
            end
            obj.Info = info
            nameLabel.Text = info.Name
            placeLabel.Text = "Place ID: " .. tostring(info.PlaceId)
            universeLabel.Text = "Universe ID: " .. (info.UniverseId and tostring(info.UniverseId) or "unknown")

            local parts = {}
            if info.Creator then
                table.insert(parts, "by " .. info.Creator)
            end
            if info.PlaceId == game.PlaceId then
                table.insert(parts, #Players:GetPlayers() .. "/" .. Players.MaxPlayers .. " players")
            end
            creatorLabel.Text = table.concat(parts, "  |  ")

            -- asset id shows instantly; the thumbnail url replaces it when it loads
            if info.IconAsset then
                setImage(img, info.IconAsset)
            end
            if info.Icon then
                setImage(img, info.Icon)
            end
        end)
    end

    obj:Refresh(opts.PlaceId)
    return obj
end

----------------------------------------------------------------------
-- Built-in settings tab
----------------------------------------------------------------------

function Window:AddSettingsTab(name)
    local tab = self:AddTab(name or "Settings")
    local win = self

    tab:AddSection("Interface")

    tab:AddKeybind({
        Title = "Menu Keybind",
        Description = "Open or close this window",
        Default = self.MenuKey,
        Callback = function(key)
            win.MenuKey = key or Enum.KeyCode.R
        end
    })

    tab:AddToggle({
        Title = "Animations",
        Description = "Background particles, emblem and glow",
        Default = self.Animations,
        Callback = function(on)
            win:SetAnimations(on)
        end
    })

    tab:AddChips({
        Title = "Interface Size",
        Options = {
            {Key = 0.8, Label = "Small"},
            {Key = 1, Label = "Auto"},
            {Key = 1.2, Label = "Large"}
        },
        Default = self.Scale,
        Callback = function(scale)
            win:SetScale(scale)
        end
    })

    tab:AddSection("Game")
    tab:AddGameInfo()

    tab:AddSection("Colors")

    local card = tab:AddCard(148)
    win:Label(card, "Theme Color", 16, UDim2.new(0, 18, 0, 10), FONT_BOLD, "Text", 260)

    local swatchRow = create("Frame", {
        Position = UDim2.new(0, 18, 0, 40),
        Size = UDim2.new(1, -36, 0, 30),
        BackgroundTransparency = 1
    }, card)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 12),
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder
    }, swatchRow)

    local swatches = {}
    local function paintSwatches(selected)
        for presetName, stroke in pairs(swatches) do
            tween(stroke, 0.15, {Transparency = presetName == selected and 0 or 1})
        end
    end

    local hueSlider

    for index, preset in ipairs(Library.ThemePresets) do
        local swatch = create("TextButton", {
            Text = "",
            AutoButtonColor = false,
            BackgroundColor3 = preset.Hue and Color3.fromHSV(preset.Hue / 360, 0.55, 1) or DefaultTheme.Accent,
            Size = UDim2.fromOffset(26, 26),
            LayoutOrder = index
        }, swatchRow)
        round(swatch, 5)

        local stroke = win:Stroke(swatch, "Text", 2)
        stroke.Transparency = 1
        swatches[preset.Name] = stroke

        swatch.MouseButton1Click:Connect(function()
            win:SetTheme(preset.Hue)
            if hueSlider then
                hueSlider:Set(preset.Hue or DEFAULT_HUE, true)
            end
            paintSwatches(preset.Name)
        end)
    end
    local current
    for _, preset in ipairs(Library.ThemePresets) do
        if preset.Hue == self.Hue then
            current = preset.Name
        end
    end
    paintSwatches(current)

    hueSlider = buildSlider(win, card, {
        Title = "Custom Hue",
        Min = 0, Max = 360, Step = 1, Default = self.Hue or DEFAULT_HUE,
        Callback = function(value)
            win:SetTheme(value)
            paintSwatches(nil)
        end
    }, {
        Position = UDim2.new(0, 12, 0, 82),
        Size = UDim2.new(1, -24, 0, 56)
    }, "Panel")

    tab:AddSection("Script")
    tab:AddButton({
        Title = "Unload",
        Description = "Closes the UI and stops its connections",
        ButtonText = "Unload",
        Callback = function()
            win:Unload()
        end
    })

    return tab
end

return Library
