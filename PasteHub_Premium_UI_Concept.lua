--[[
    PASTEHUB // PREMIUM UI CONCEPT
    Standalone visual-only interface demo.

    This file contains UI presentation and local menu interactions only.
    It does not connect to gameplay systems or modify other players/gameplay.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- Remove an older copy of this visual demo.
local old = PlayerGui:FindFirstChild("PasteHubPremiumUI")
if old then
    old:Destroy()
end

local Theme = {
    Background = Color3.fromRGB(10, 11, 17),
    Panel = Color3.fromRGB(16, 18, 27),
    Panel2 = Color3.fromRGB(21, 23, 34),
    Surface = Color3.fromRGB(27, 30, 43),
    Text = Color3.fromRGB(242, 244, 250),
    Muted = Color3.fromRGB(139, 146, 164),
    Accent = Color3.fromRGB(154, 109, 255),
    AccentSoft = Color3.fromRGB(91, 64, 153),
    Good = Color3.fromRGB(97, 219, 164),
    Border = Color3.fromRGB(43, 47, 64),
}

local AccentPresets = {
    { Name = "Violet", Color = Color3.fromRGB(154, 109, 255) },
    { Name = "Crimson", Color = Color3.fromRGB(245, 91, 119) },
    { Name = "Cyan", Color = Color3.fromRGB(75, 205, 229) },
    { Name = "Ice", Color = Color3.fromRGB(167, 204, 255) },
    { Name = "Emerald", Color = Color3.fromRGB(88, 207, 157) },
}

local State = {
    AccentBloom = true,
    CompactSidebar = false,
    Motion = true,
    SoftPanels = true,
    ShowTips = true,
    AccentName = "Violet",
    Scale = 100,
}

local AccentTargets = {}
local CurrentPage = "Overview"
local WindowVisible = true
local ToastSerial = 0

local function create(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    return create("UICorner", {
        CornerRadius = UDim.new(0, radius or 12)
    }, parent)
end

local function stroke(parent, color, transparency, thickness)
    return create("UIStroke", {
        Color = color or Theme.Border,
        Transparency = transparency or 0,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function gradient(parent, first, second, rotation)
    return create("UIGradient", {
        Color = ColorSequence.new(first, second),
        Rotation = rotation or 0,
    }, parent)
end

local function label(parent, text, size, color, font, position, dimensions)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = color or Theme.Text,
        Font = font or Enum.Font.Gotham,
        TextSize = size or 14,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Position = position or UDim2.fromOffset(0, 0),
        Size = dimensions or UDim2.new(1, 0, 0, 22),
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, parent)
end

local function tween(object, duration, properties)
    local info = TweenInfo.new(
        duration,
        Enum.EasingStyle.Quint,
        Enum.EasingDirection.Out
    )
    local animation = TweenService:Create(object, info, properties)
    animation:Play()
    return animation
end

local function addAccentTarget(object, property)
    table.insert(AccentTargets, { Object = object, Property = property })
    object[property] = Theme.Accent
end

local function setAccent(color, name)
    Theme.Accent = color
    Theme.AccentSoft = color:Lerp(Theme.Background, 0.58)
    State.AccentName = name

    for _, entry in ipairs(AccentTargets) do
        if entry.Object and entry.Object.Parent then
            entry.Object[entry.Property] = color
        end
    end

    if _G.PasteHubRefreshTheme then
        _G.PasteHubRefreshTheme()
    end
end

local Gui = create("ScreenGui", {
    Name = "PasteHubPremiumUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 50,
}, PlayerGui)

local Root = create("Frame", {
    Name = "Window",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(900, 590),
    BackgroundColor3 = Theme.Background,
    BorderSizePixel = 0,
    Active = true,
    ClipsDescendants = true,
}, Gui)
corner(Root, 18)
stroke(Root, Theme.Border, 0.12, 1)
gradient(Root, Color3.fromRGB(18, 18, 29), Theme.Background, 35)

local RootScale = create("UIScale", {
    Scale = 1,
}, Root)

local Topbar = create("Frame", {
    Name = "Topbar",
    Size = UDim2.new(1, 0, 0, 66),
    BackgroundColor3 = Color3.fromRGB(15, 16, 24),
    BorderSizePixel = 0,
}, Root)
local topLine = create("Frame", {
    Size = UDim2.new(1, -34, 0, 1),
    Position = UDim2.new(0, 17, 1, -1),
    BackgroundColor3 = Theme.Border,
    BorderSizePixel = 0,
}, Topbar)

local Logo = create("Frame", {
    Position = UDim2.fromOffset(19, 13),
    Size = UDim2.fromOffset(40, 40),
    BackgroundColor3 = Theme.Accent,
    BorderSizePixel = 0,
}, Topbar)
corner(Logo, 12)
gradient(Logo, Theme.Accent, Theme.AccentSoft, 45)
local LogoText = label(Logo, "P", 22, Color3.new(1, 1, 1), Enum.Font.GothamBlack)
LogoText.TextXAlignment = Enum.TextXAlignment.Center
LogoText.Size = UDim2.fromScale(1, 1)

local Brand = label(Topbar, "PASTEHUB", 15, Theme.Text, Enum.Font.GothamBold,
    UDim2.fromOffset(70, 12), UDim2.fromOffset(150, 22))
local BrandSub = label(Topbar, "PREMIUM INTERFACE CONCEPT", 9, Theme.Muted,
    Enum.Font.GothamMedium, UDim2.fromOffset(71, 34), UDim2.fromOffset(230, 16))
BrandSub.TextTransparency = 0.08

local StatusDot = create("Frame", {
    Position = UDim2.new(1, -178, 0, 27),
    Size = UDim2.fromOffset(7, 7),
    BackgroundColor3 = Theme.Good,
    BorderSizePixel = 0,
}, Topbar)
corner(StatusDot, 8)
local StatusText = label(Topbar, "UI READY", 10, Theme.Muted, Enum.Font.GothamSemibold,
    UDim2.new(1, -164, 0, 19), UDim2.fromOffset(70, 22))

local MinimizeButton = create("TextButton", {
    Name = "Minimize",
    Text = "—",
    Font = Enum.Font.GothamBold,
    TextSize = 17,
    TextColor3 = Theme.Muted,
    BackgroundColor3 = Theme.Panel2,
    BorderSizePixel = 0,
    Position = UDim2.new(1, -79, 0, 17),
    Size = UDim2.fromOffset(28, 28),
    AutoButtonColor = false,
}, Topbar)
corner(MinimizeButton, 8)

local CloseButton = create("TextButton", {
    Name = "Close",
    Text = "×",
    Font = Enum.Font.Gotham,
    TextSize = 22,
    TextColor3 = Color3.fromRGB(255, 132, 148),
    BackgroundColor3 = Color3.fromRGB(48, 27, 38),
    BorderSizePixel = 0,
    Position = UDim2.new(1, -43, 0, 17),
    Size = UDim2.fromOffset(28, 28),
    AutoButtonColor = false,
}, Topbar)
corner(CloseButton, 8)

local Sidebar = create("Frame", {
    Name = "Sidebar",
    Position = UDim2.fromOffset(0, 66),
    Size = UDim2.new(0, 190, 1, -66),
    BackgroundColor3 = Color3.fromRGB(13, 14, 21),
    BorderSizePixel = 0,
}, Root)

local SideCaption = label(Sidebar, "WORKSPACE", 9, Theme.Muted, Enum.Font.GothamBold,
    UDim2.fromOffset(20, 20), UDim2.new(1, -35, 0, 18))
SideCaption.TextTransparency = 0.12

local NavHolder = create("Frame", {
    Position = UDim2.fromOffset(10, 48),
    Size = UDim2.new(1, -20, 0, 220),
    BackgroundTransparency = 1,
}, Sidebar)
create("UIListLayout", {
    Padding = UDim.new(0, 7),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, NavHolder)

local SideBottom = create("Frame", {
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 12, 1, -15),
    Size = UDim2.new(1, -24, 0, 54),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
}, Sidebar)
corner(SideBottom, 11)
stroke(SideBottom, Theme.Border, 0.35, 1)
local Avatar = create("Frame", {
    Position = UDim2.fromOffset(10, 10),
    Size = UDim2.fromOffset(32, 32),
    BackgroundColor3 = Theme.AccentSoft,
    BorderSizePixel = 0,
}, SideBottom)
corner(Avatar, 10)
local AvatarText = label(Avatar, "U", 13, Color3.new(1, 1, 1), Enum.Font.GothamBold)
AvatarText.TextXAlignment = Enum.TextXAlignment.Center
AvatarText.Size = UDim2.fromScale(1, 1)
label(SideBottom, "LOCAL SESSION", 9, Theme.Text, Enum.Font.GothamBold,
    UDim2.fromOffset(50, 8), UDim2.new(1, -58, 0, 16))
label(SideBottom, "Visual preview", 9, Theme.Muted, Enum.Font.Gotham,
    UDim2.fromOffset(50, 25), UDim2.new(1, -58, 0, 15))

local Content = create("Frame", {
    Name = "Content",
    Position = UDim2.fromOffset(190, 66),
    Size = UDim2.new(1, -190, 1, -66),
    BackgroundTransparency = 1,
}, Root)

local PageTitle = label(Content, "Overview", 22, Theme.Text, Enum.Font.GothamBold,
    UDim2.fromOffset(26, 20), UDim2.new(1, -52, 0, 30))
local PageSubtitle = label(Content, "A clean workspace for your interface preferences.",
    11, Theme.Muted, Enum.Font.Gotham, UDim2.fromOffset(27, 51),
    UDim2.new(1, -52, 0, 20))

local PageScroll = create("ScrollingFrame", {
    Name = "PageScroll",
    Position = UDim2.fromOffset(25, 84),
    Size = UDim2.new(1, -50, 1, -104),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Theme.Accent,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, Content)
create("UIPadding", {
    PaddingBottom = UDim.new(0, 18),
    PaddingRight = UDim.new(0, 5),
}, PageScroll)
local PageLayout = create("UIListLayout", {
    Padding = UDim.new(0, 13),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, PageScroll)

local function clearPage()
    for _, child in ipairs(PageScroll:GetChildren()) do
        if child ~= PageLayout and not child:IsA("UIPadding") then
            child:Destroy()
        end
    end
end

local function section(titleText, subtitleText)
    local wrapper = create("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, -5, 0, 34),
    }, PageScroll)
    label(wrapper, titleText, 13, Theme.Text, Enum.Font.GothamBold,
        UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 18))
    label(wrapper, subtitleText, 10, Theme.Muted, Enum.Font.Gotham,
        UDim2.fromOffset(0, 18), UDim2.new(1, 0, 0, 14))
    return wrapper
end

local function card(height)
    local frame = create("Frame", {
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        Size = UDim2.new(1, -5, 0, height or 76),
    }, PageScroll)
    corner(frame, 13)
    stroke(frame, Theme.Border, 0.35, 1)
    return frame
end

local function showToast(titleText, bodyText)
    ToastSerial += 1
    local thisToast = ToastSerial
    local toast = create("Frame", {
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 350, 0, 18),
        Size = UDim2.fromOffset(290, 66),
        BackgroundColor3 = Theme.Panel2,
        BorderSizePixel = 0,
        ZIndex = 20,
    }, Gui)
    corner(toast, 12)
    stroke(toast, Theme.Border, 0.1, 1)
    local bar = create("Frame", {
        Size = UDim2.new(0, 3, 1, -20),
        Position = UDim2.fromOffset(10, 10),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 21,
    }, toast)
    corner(bar, 3)
    label(toast, titleText, 11, Theme.Text, Enum.Font.GothamBold,
        UDim2.fromOffset(23, 11), UDim2.new(1, -34, 0, 18)).ZIndex = 21
    label(toast, bodyText, 9, Theme.Muted, Enum.Font.Gotham,
        UDim2.fromOffset(23, 31), UDim2.new(1, -34, 0, 22)).ZIndex = 21

    tween(toast, 0.38, { Position = UDim2.new(1, -18, 0, 18) })
    task.delay(2.6, function()
        if toast.Parent and thisToast <= ToastSerial then
            tween(toast, 0.28, { Position = UDim2.new(1, 350, 0, 18) })
            task.delay(0.3, function()
                if toast then toast:Destroy() end
            end)
        end
    end)
end

local function makeSwitch(parent, titleText, detailText, initial, callback)
    local row = create("Frame", {
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        Size = UDim2.new(1, -5, 0, 72),
    }, parent or PageScroll)
    corner(row, 12)
    stroke(row, Theme.Border, 0.42, 1)

    label(row, titleText, 12, Theme.Text, Enum.Font.GothamSemibold,
        UDim2.fromOffset(16, 12), UDim2.new(1, -92, 0, 20))
    label(row, detailText, 9, Theme.Muted, Enum.Font.Gotham,
        UDim2.fromOffset(16, 34), UDim2.new(1, -100, 0, 18))

    local track = create("TextButton", {
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = initial and Theme.Accent or Theme.Surface,
        BorderSizePixel = 0,
        Position = UDim2.new(1, -61, 0.5, -12),
        Size = UDim2.fromOffset(43, 24),
    }, row)
    corner(track, 12)
    local knob = create("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        Position = initial and UDim2.fromOffset(22, 3) or UDim2.fromOffset(3, 3),
        Size = UDim2.fromOffset(18, 18),
    }, track)
    corner(knob, 10)

    local enabled = initial
    local function refresh()
        tween(track, 0.18, {
            BackgroundColor3 = enabled and Theme.Accent or Theme.Surface
        })
        tween(knob, 0.18, {
            Position = enabled and UDim2.fromOffset(22, 3) or UDim2.fromOffset(3, 3)
        })
    end
    track.Activated:Connect(function()
        enabled = not enabled
        refresh()
        if callback then callback(enabled) end
    end)
    return row
end

local function makeAction(parent, titleText, detailText, buttonText, callback)
    local row = create("Frame", {
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        Size = UDim2.new(1, -5, 0, 76),
    }, parent or PageScroll)
    corner(row, 12)
    stroke(row, Theme.Border, 0.42, 1)
    label(row, titleText, 12, Theme.Text, Enum.Font.GothamSemibold,
        UDim2.fromOffset(16, 12), UDim2.new(1, -150, 0, 20))
    label(row, detailText, 9, Theme.Muted, Enum.Font.Gotham,
        UDim2.fromOffset(16, 35), UDim2.new(1, -150, 0, 18))

    local button = create("TextButton", {
        Text = buttonText,
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextColor3 = Color3.new(1, 1, 1),
        BackgroundColor3 = Theme.AccentSoft,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Position = UDim2.new(1, -122, 0.5, -16),
        Size = UDim2.fromOffset(105, 32),
    }, row)
    corner(button, 9)
    button.Activated:Connect(callback)
    return button
end

local function makeStat(parent, titleText, valueText, detailText)
    local panel = create("Frame", {
        BackgroundColor3 = Theme.Panel,
        BorderSizePixel = 0,
        Size = UDim2.new(1/3, -9, 0, 94),
    }, parent)
    corner(panel, 13)
    stroke(panel, Theme.Border, 0.4, 1)
    label(panel, titleText, 9, Theme.Muted, Enum.Font.GothamBold,
        UDim2.fromOffset(13, 11), UDim2.new(1, -24, 0, 16))
    label(panel, valueText, 22, Theme.Text, Enum.Font.GothamBold,
        UDim2.fromOffset(13, 30), UDim2.new(1, -24, 0, 29))
    label(panel, detailText, 9, Theme.Muted, Enum.Font.Gotham,
        UDim2.fromOffset(13, 64), UDim2.new(1, -24, 0, 16))
    return panel
end

local function makeScaleControl()
    local panel = card(94)
    label(panel, "Interface scale", 12, Theme.Text, Enum.Font.GothamSemibold,
        UDim2.fromOffset(16, 10), UDim2.new(1, -120, 0, 20))
    local valueLabel = label(panel, tostring(State.Scale) .. "%", 11, Theme.Accent,
        Enum.Font.GothamBold, UDim2.new(1, -66, 0, 10), UDim2.fromOffset(48, 20))
    local track = create("TextButton", {
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
        Position = UDim2.fromOffset(16, 51),
        Size = UDim2.new(1, -32, 0, 8),
    }, panel)
    corner(track, 8)
    local fill = create("Frame", {
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Size = UDim2.new((State.Scale - 80) / 60, 0, 1, 0),
    }, track)
    corner(fill, 8)
    local knob = create("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new((State.Scale - 80) / 60, 0, 0.5, 0),
        Size = UDim2.fromOffset(14, 14),
    }, track)
    corner(knob, 10)

    local function setScaleFromX(x)
        local relative = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        local percent = math.floor(80 + relative * 60 + 0.5)
        State.Scale = percent
        local ratio = (percent - 80) / 60
        valueLabel.Text = tostring(percent) .. "%"
        fill.Size = UDim2.new(ratio, 0, 1, 0)
        knob.Position = UDim2.new(ratio, 0, 0.5, 0)
        RootScale.Scale = percent / 100
    end

    track.Activated:Connect(function()
        setScaleFromX(UserInputService:GetMouseLocation().X)
    end)
    track.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement then
            -- Dragging the slider is handled by the global input listener below.
        end
    end)
    track:SetAttribute("ScaleSlider", true)
    track:SetAttribute("ScaleTrack", true)
    return track
end

local NavButtons = {}
local updateNavigation
local Pages = {
    Overview = { Icon = "◈", Subtitle = "A clean workspace for your interface preferences." },
    Interface = { Icon = "▣", Subtitle = "Fine-tune the way this visual demo looks and feels." },
    Themes = { Icon = "◉", Subtitle = "Choose a subtle accent that fits your style." },
    About = { Icon = "ⓘ", Subtitle = "Information about this standalone interface concept." },
}

local function buildPage(pageName)
    CurrentPage = pageName
    clearPage()
    PageTitle.Text = pageName
    PageSubtitle.Text = Pages[pageName].Subtitle

    if pageName == "Overview" then
        section("AT A GLANCE", "Your menu, your visual preferences.")
        local stats = create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, -5, 0, 94),
        }, PageScroll)
        local statLayout = create("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 12),
            SortOrder = Enum.SortOrder.LayoutOrder,
        }, stats)
        makeStat(stats, "INTERFACE", "Premium", "Dark workspace")
        makeStat(stats, "ACTIVE PAGE", "Overview", "Local navigation")
        makeStat(stats, "ACCENT", State.AccentName, "Current color preset")

        section("QUICK PREFERENCES", "Small changes, instantly previewed.")
        makeSwitch(PageScroll, "Accent bloom", "Use the active accent color on key UI details.",
            State.AccentBloom, function(value)
                State.AccentBloom = value
                showToast("Appearance updated", value and "Accent bloom enabled." or "Accent bloom disabled.")
            end)
        makeSwitch(PageScroll, "Soft panel edges", "Keep the interface calm with rounded panel styling.",
            State.SoftPanels, function(value)
                State.SoftPanels = value
                showToast("Panel style", value and "Soft panels enabled." or "Soft panels disabled.")
            end)
        makeAction(PageScroll, "Open appearance studio", "Pick a palette and adjust the interface scale.",
            "CUSTOMIZE", function()
                buildPage("Themes")
                updateNavigation()
            end)

    elseif pageName == "Interface" then
        section("WINDOW BEHAVIOR", "These settings only affect this menu.")
        makeSwitch(PageScroll, "Compact sidebar", "Reduce the navigation area for a tighter layout.",
            State.CompactSidebar, function(value)
                State.CompactSidebar = value
                local targetWidth = value and 156 or 190
                tween(Sidebar, 0.25, { Size = UDim2.new(0, targetWidth, 1, -66) })
                tween(Content, 0.25, {
                    Position = UDim2.fromOffset(targetWidth, 66),
                    Size = UDim2.new(1, -targetWidth, 1, -66),
                })
            end)
        makeSwitch(PageScroll, "Motion effects", "Enable smooth transitions between interface states.",
            State.Motion, function(value)
                State.Motion = value
            end)
        makeSwitch(PageScroll, "Show helper tips", "Display small explanations in this demo.",
            State.ShowTips, function(value)
                State.ShowTips = value
            end)
        section("DISPLAY", "Change the preview size without changing gameplay.")
        makeScaleControl()
        makeAction(PageScroll, "Reset interface settings", "Restore the original layout and scale.",
            "RESET", function()
                State.CompactSidebar = false
                State.Motion = true
                State.ShowTips = true
                State.Scale = 100
                RootScale.Scale = 1
                tween(Sidebar, 0.2, { Size = UDim2.new(0, 190, 1, -66) })
                tween(Content, 0.2, {
                    Position = UDim2.fromOffset(190, 66),
                    Size = UDim2.new(1, -190, 1, -66),
                })
                buildPage("Interface")
                updateNavigation()
                showToast("Settings reset", "Default interface layout restored.")
            end)

    elseif pageName == "Themes" then
        section("ACCENT PRESETS", "Select a color for the interface highlights.")
        for _, preset in ipairs(AccentPresets) do
            local row = create("Frame", {
                BackgroundColor3 = Theme.Panel,
                BorderSizePixel = 0,
                Size = UDim2.new(1, -5, 0, 62),
            }, PageScroll)
            corner(row, 12)
            stroke(row, Theme.Border, 0.42, 1)

            local swatch = create("Frame", {
                Position = UDim2.fromOffset(15, 15),
                Size = UDim2.fromOffset(31, 31),
                BackgroundColor3 = preset.Color,
                BorderSizePixel = 0,
            }, row)
            corner(swatch, 9)
            label(row, preset.Name, 12, Theme.Text, Enum.Font.GothamSemibold,
                UDim2.fromOffset(58, 9), UDim2.new(1, -170, 0, 20))
            label(row, preset.Name == State.AccentName and "CURRENT PALETTE" or "ACCENT PRESET",
                8, Theme.Muted, Enum.Font.GothamBold,
                UDim2.fromOffset(58, 31), UDim2.new(1, -170, 0, 14))

            local choose = create("TextButton", {
                Text = preset.Name == State.AccentName and "SELECTED" or "APPLY",
                Font = Enum.Font.GothamBold,
                TextSize = 9,
                TextColor3 = Color3.new(1, 1, 1),
                BackgroundColor3 = preset.Name == State.AccentName and Theme.AccentSoft or Theme.Surface,
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Position = UDim2.new(1, -100, 0.5, -14),
                Size = UDim2.fromOffset(84, 28),
            }, row)
            corner(choose, 8)
            choose.Activated:Connect(function()
                setAccent(preset.Color, preset.Name)
                buildPage("Themes")
                updateNavigation()
                showToast("Theme applied", preset.Name .. " accent is now active.")
            end)
        end

    elseif pageName == "About" then
        section("PASTE HUB // UI CONCEPT", "A standalone interface sample.")
        local about = card(145)
        label(about, "DESIGNED FOR CLARITY", 12, Theme.Text, Enum.Font.GothamBold,
            UDim2.fromOffset(17, 15), UDim2.new(1, -34, 0, 22))
        label(about,
            "This file is a visual-only menu concept. Navigation, theme presets, interface scale, and display preferences are local UI interactions.",
            10, Theme.Muted, Enum.Font.Gotham, UDim2.fromOffset(17, 45),
            UDim2.new(1, -34, 0, 48))
        label(about, "No gameplay hooks or player-targeting features are included.",
            9, Theme.Accent, Enum.Font.GothamSemibold, UDim2.fromOffset(17, 105),
            UDim2.new(1, -34, 0, 20))
        section("CONTROLS", "Keyboard shortcuts.")
        makeAction(PageScroll, "Toggle menu visibility", "Use RightShift to show or hide this window.",
            "GOT IT", function()
                showToast("Shortcut", "RightShift toggles the menu.")
            end)
    end
end

updateNavigation = function()
    for name, button in pairs(NavButtons) do
        local selected = name == CurrentPage
        button.BackgroundColor3 = selected and Theme.AccentSoft or Theme.Panel
        button.TextColor3 = selected and Theme.Text or Theme.Muted
        local marker = button:FindFirstChild("ActiveMark")
        if marker then
            marker.Visible = selected
            marker.BackgroundColor3 = Theme.Accent
        end
    end
end

local function addNav(name)
    local item = Pages[name]
    local button = create("TextButton", {
        Name = name .. "Button",
        Text = "",
        BackgroundColor3 = Theme.Panel,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 42),
        AutoButtonColor = false,
    }, NavHolder)
    corner(button, 10)

    local marker = create("Frame", {
        Name = "ActiveMark",
        Position = UDim2.fromOffset(0, 10),
        Size = UDim2.fromOffset(3, 22),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        Visible = false,
    }, button)
    corner(marker, 3)

    local icon = label(button, item.Icon, 15, Theme.Muted, Enum.Font.GothamBold,
        UDim2.fromOffset(13, 0), UDim2.fromOffset(22, 42))
    icon.TextXAlignment = Enum.TextXAlignment.Center
    local textLabel = label(button, name, 11, Theme.Muted, Enum.Font.GothamSemibold,
        UDim2.fromOffset(45, 0), UDim2.new(1, -55, 1, 0))

    button.Activated:Connect(function()
        buildPage(name)
        updateNavigation()
    end)
    NavButtons[name] = button
end

for _, pageName in ipairs({ "Overview", "Interface", "Themes", "About" }) do
    addNav(pageName)
end

_G.PasteHubRefreshTheme = function()
    Logo.BackgroundColor3 = Theme.Accent
    Avatar.BackgroundColor3 = Theme.AccentSoft
    StatusDot.BackgroundColor3 = Theme.Good
    PageScroll.ScrollBarImageColor3 = Theme.Accent
    for _, target in ipairs(AccentTargets) do
        if target.Object and target.Object.Parent then
            target.Object[target.Property] = Theme.Accent
        end
    end
    if CurrentPage then
        -- Rebuild ensures all page accent details use the selected palette.
        buildPage(CurrentPage)
        updateNavigation()
    end
end

-- Initial navigation and page.
buildPage("Overview")
updateNavigation()

-- Topbar dragging.
local dragging = false
local dragStart
local startPosition

Topbar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPosition = Root.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        Root.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

local function setWindowVisible(visible)
    WindowVisible = visible
    Root.Visible = visible
end

MinimizeButton.Activated:Connect(function()
    setWindowVisible(false)
    showToast("Menu hidden", "Press RightShift to reopen.")
end)

CloseButton.Activated:Connect(function()
    Gui:Destroy()
    _G.PasteHubRefreshTheme = nil
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then
        return
    end

    if input.KeyCode == Enum.KeyCode.RightShift and Gui.Parent then
        setWindowVisible(not WindowVisible)
    end
end)

showToast("PASTEHUB READY", "Premium visual concept loaded.")
