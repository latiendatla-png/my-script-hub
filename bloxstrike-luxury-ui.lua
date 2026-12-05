-- =========================================================================
-- [ PASTEHUB - FULL BUILD | RAINBOW CUBE + TRACERS + GRENADE ESP + WEAPON ESP ]
-- [ BloxStrike Edition ]
-- =========================================================================

local MaterialLimits = {
    [Enum.Material.Asphalt] = 0.25,
    [Enum.Material.Basalt] = 0.25,
    [Enum.Material.Brick] = 0.25,
    [Enum.Material.Cobblestone] = 0.25,
    [Enum.Material.Concrete] = 0.25,
    [Enum.Material.CrackedLava] = 0.25,
    [Enum.Material.DiamondPlate] = 0.25,
    [Enum.Material.Foil] = 0.25,
    [Enum.Material.Glacier] = 0.25,
    [Enum.Material.Granite] = 0.25,
    [Enum.Material.Grass] = 0.25,
    [Enum.Material.Ground] = 0.25,
    [Enum.Material.Ice] = 0.25,
    [Enum.Material.LeafyGrass] = 0.25,
    [Enum.Material.Limestone] = 0.25,
    [Enum.Material.Marble] = 0.25,
    [Enum.Material.Metal] = 0.25,
    [Enum.Material.Mud] = 0.25,
    [Enum.Material.Pavement] = 0.25,
    [Enum.Material.Rock] = 0.25,
    [Enum.Material.Salt] = 0.25,
    [Enum.Material.Sand] = 0.25,
    [Enum.Material.Sandstone] = 0.25,
    [Enum.Material.Slate] = 0.25,
    [Enum.Material.Snow] = 0.25,
    [Enum.Material.ForceField] = 0.25,
    [Enum.Material.Neon] = 0.25,
    [Enum.Material.CorrodedMetal] = 0.25,
    [Enum.Material.Pebble] = 0.25,
    [Enum.Material.CeramicTiles] = 0.25,
    [Enum.Material.Plaster] = 0.25,
    [Enum.Material.Plastic] = 7,
    [Enum.Material.SmoothPlastic] = 7,
    [Enum.Material.Wood] = 7,
    [Enum.Material.WoodPlanks] = 7,
    [Enum.Material.Cardboard] = 7,
    [Enum.Material.Glass] = 100,
    [Enum.Material.Fabric] = 100
}

local MaterialVariantLimits = {
    ["IndoorWall"] = 0.25,
    ["Sandy Brick"] = 0.25
}

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")

local LP = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- =========================================================================
-- [ PENETRATION SYSTEM ]
-- =========================================================================

local function GetPenetrationStats(origin, direction, maxPen, ignoreList, targetRoot)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.CollisionGroup = "Bullet"
    local filter = ignoreList or {LP.Character, Camera}
    params.FilterDescendantsInstances = filter
    local currentOrigin = origin
    local currentDir = direction
    local accMat = {}
    local accVar = {}
    local stats = {
        TotalThickness = 0,
        MaterialStats = {},
        Success = false,
        FailReason = "Max Steps",
        EndPos = Vector3.zero
    }

    local backParams = RaycastParams.new()
    backParams.FilterType = Enum.RaycastFilterType.Include
    backParams.CollisionGroup = "Bullet"

    for i = 1, 100 do
        if not currentOrigin or not currentDir then break end
        local result = Workspace:Raycast(currentOrigin, currentDir * 1000, params)
        if not result then
            if not targetRoot then
                stats.Success = true
                stats.EndPos = currentOrigin + (currentDir * 1000)
            else
                stats.FailReason = "Void (Missed)"
            end
            break
        end
        if not result.Instance or not result.Instance.Parent then
            stats.FailReason = "Destroyed Instance"
            break
        end
        if targetRoot and result.Instance:IsDescendantOf(targetRoot) then
            stats.Success = true
            stats.EndPos = result.Position
            stats.FailReason = "Hit"
            return stats
        end
        table.insert(filter, result.Instance)
        params.FilterDescendantsInstances = filter
        local enterPos = result.Position
        local fakeEnd = enterPos + (currentDir * 1000)
        backParams.FilterDescendantsInstances = {result.Instance}
        local backRes = Workspace:Raycast(fakeEnd, enterPos - fakeEnd, backParams)
        local thickness = 0.5
        local limit = 0.25
        local matName = result.Instance.Material.Name
        if not backRes then
            thickness = 5
            stats.FailReason = "Infinite/Block"
        else
            thickness = (enterPos - backRes.Position).Magnitude
            local variant = backRes.Instance.MaterialVariant
            if variant ~= "" and MaterialVariantLimits[variant] then
                matName = variant
                limit = MaterialVariantLimits[variant]
                accVar[variant] = (accVar[variant] or 0) + thickness
                if accVar[variant] > limit + maxPen then
                    stats.FailReason = string.format("Var: %s (%.1f > %.1f)", variant, accVar[variant], limit + maxPen)
                    stats.MaterialStats = {Type = "Variant", Name = variant, Thickness = accVar[variant], Limit = limit + maxPen}
                    return stats
                end
            else
                local mat = backRes.Material
                matName = mat.Name
                limit = MaterialLimits[mat] or 0.25
                accMat[mat] = (accMat[mat] or 0) + thickness
                if accMat[mat] > limit + maxPen then
                    stats.FailReason = string.format("%s (%.1f / %.1f)", matName, accMat[mat], limit + maxPen)
                    stats.MaterialStats = {Type = "Material", Name = matName, Thickness = accMat[mat], Limit = limit + maxPen}
                    return stats
                end
            end
            currentOrigin = backRes.Position
        end
        stats.TotalThickness = stats.TotalThickness + thickness
    end
    return stats
end

-- =========================================================================
-- [ MATH & BHOP HELPERS ]
-- =========================================================================

local function GetMoveDirection()
    local Direction = Vector3.zero
    local LookVector = Camera.CFrame.LookVector
    local RightVector = Camera.CFrame.RightVector
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then Direction += LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then Direction -= LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then Direction -= RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then Direction += RightVector end
    return Vector3.new(Direction.X, 0, Direction.Z).Unit
end

local charfolder = Workspace:WaitForChild("Characters", 10)

local function get_player_team(player)
    if not player then return nil end
    if player.Team then return player.Team.Name end
    return nil
end

local function IsValidTarget(character, teamCheckEnabled)
    if not character or not character:FindFirstChild("HumanoidRootPart") then return false end
    local targetPlayer = Players:GetPlayerFromCharacter(character)
    if not targetPlayer or targetPlayer == LP then return false end
    if teamCheckEnabled then
        if LP.Team and targetPlayer.Team then
            if LP.Team == targetPlayer.Team then return false end
        end
        if LP.Character and LP.Character.Parent and character.Parent then
            if LP.Character.Parent == character.Parent and character.Parent.Name ~= "Characters" then
                return false
            end
        end
    end
    return true
end

-- =========================================================================
-- [ LIBRARY INIT - BESPOKE LUXURY UI ENGINE (ROUNDED / GLASS / PREMIUM) ]
-- =========================================================================

local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")

local Options = {}
local Toggles = {}

local Library = {
    Options = Options,
    Toggles = Toggles,
    Font = Enum.Font.GothamMedium,
    Unloaded = false,
    Opened = true,
    Theme = {
        Bg = Color3.fromRGB(11, 13, 19),
        Sidebar = Color3.fromRGB(14, 17, 25),
        Topbar = Color3.fromRGB(14, 17, 25),
        Card = Color3.fromRGB(18, 22, 33),
        CardHeader = Color3.fromRGB(22, 27, 40),
        Control = Color3.fromRGB(26, 32, 48),
        ControlHover = Color3.fromRGB(34, 42, 62),
        Stroke = Color3.fromRGB(40, 48, 70),
        Accent = Color3.fromRGB(99, 102, 241),      -- Indigo-Violet
        AccentGlow = Color3.fromRGB(56, 189, 248),  -- Cyan Highlight
        Text = Color3.fromRGB(244, 246, 252),
        SubText = Color3.fromRGB(148, 163, 184),
        Muted = Color3.fromRGB(94, 108, 132),
    },
    ThemeCallbacks = {},
    AllControls = {},
}

local ThemePresets = {
    ["Obsidian Luxury (Indigo)"] = {
        Bg = Color3.fromRGB(11, 13, 19),
        Sidebar = Color3.fromRGB(14, 17, 25),
        Topbar = Color3.fromRGB(14, 17, 25),
        Card = Color3.fromRGB(18, 22, 33),
        CardHeader = Color3.fromRGB(22, 27, 40),
        Control = Color3.fromRGB(26, 32, 48),
        ControlHover = Color3.fromRGB(34, 42, 62),
        Stroke = Color3.fromRGB(40, 48, 70),
        Accent = Color3.fromRGB(99, 102, 241),
        AccentGlow = Color3.fromRGB(56, 189, 248),
    },
    ["Neverlose Cyan"] = {
        Bg = Color3.fromRGB(9, 14, 22),
        Sidebar = Color3.fromRGB(11, 18, 29),
        Topbar = Color3.fromRGB(11, 18, 29),
        Card = Color3.fromRGB(14, 23, 37),
        CardHeader = Color3.fromRGB(18, 29, 46),
        Control = Color3.fromRGB(22, 36, 56),
        ControlHover = Color3.fromRGB(29, 47, 72),
        Stroke = Color3.fromRGB(33, 55, 84),
        Accent = Color3.fromRGB(14, 165, 233),
        AccentGlow = Color3.fromRGB(56, 189, 248),
    },
    ["Crimson Velvet"] = {
        Bg = Color3.fromRGB(15, 11, 15),
        Sidebar = Color3.fromRGB(20, 14, 20),
        Topbar = Color3.fromRGB(20, 14, 20),
        Card = Color3.fromRGB(26, 18, 26),
        CardHeader = Color3.fromRGB(33, 22, 33),
        Control = Color3.fromRGB(42, 28, 42),
        ControlHover = Color3.fromRGB(54, 36, 54),
        Stroke = Color3.fromRGB(66, 42, 64),
        Accent = Color3.fromRGB(244, 63, 94),
        AccentGlow = Color3.fromRGB(251, 113, 133),
    },
    ["Emerald Stealth"] = {
        Bg = Color3.fromRGB(10, 16, 15),
        Sidebar = Color3.fromRGB(13, 21, 19),
        Topbar = Color3.fromRGB(13, 21, 19),
        Card = Color3.fromRGB(17, 27, 25),
        CardHeader = Color3.fromRGB(21, 34, 31),
        Control = Color3.fromRGB(26, 42, 38),
        ControlHover = Color3.fromRGB(34, 54, 49),
        Stroke = Color3.fromRGB(40, 64, 58),
        Accent = Color3.fromRGB(16, 185, 129),
        AccentGlow = Color3.fromRGB(52, 211, 153),
    },
    ["Gold Prestige"] = {
        Bg = Color3.fromRGB(15, 14, 12),
        Sidebar = Color3.fromRGB(20, 18, 15),
        Topbar = Color3.fromRGB(20, 18, 15),
        Card = Color3.fromRGB(26, 24, 19),
        CardHeader = Color3.fromRGB(34, 31, 24),
        Control = Color3.fromRGB(43, 39, 30),
        ControlHover = Color3.fromRGB(55, 50, 38),
        Stroke = Color3.fromRGB(68, 61, 46),
        Accent = Color3.fromRGB(245, 158, 11),
        AccentGlow = Color3.fromRGB(251, 191, 36),
    }
}

local function tween(obj, props, dur)
    if not obj then return end
    local t = TweenService:Create(obj, TweenInfo.new(dur or 0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props)
    t:Play()
    return t
end

local function makeCorner(parent, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 8)
    c.Parent = parent
    return c
end

local function makeStroke(parent, col, thick, trans)
    local s = Instance.new("UIStroke")
    s.Color = col or Library.Theme.Stroke
    s.Thickness = thick or 1
    s.Transparency = trans or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local function makePadding(parent, l, r, t, b)
    local p = Instance.new("UIPadding")
    p.PaddingLeft = UDim.new(0, l or 0)
    p.PaddingRight = UDim.new(0, r or 0)
    p.PaddingTop = UDim.new(0, t or 0)
    p.PaddingBottom = UDim.new(0, b or 0)
    p.Parent = parent
    return p
end

local function registerTheme(fn)
    table.insert(Library.ThemeCallbacks, fn)
    pcall(fn)
end

function Library:RefreshTheme()
    for _, fn in ipairs(Library.ThemeCallbacks) do
        pcall(fn)
    end
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "PasteHub_LuxuryUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.DisplayOrder = 1000
pcall(function() ScreenGui.Parent = CoreGui end)
if not ScreenGui.Parent and LP and LP:FindFirstChild("PlayerGui") then
    ScreenGui.Parent = LP.PlayerGui
end

-- Floating Popup Layer (for Dropdowns & ColorPickers so they never clip inside scrolling frames!)
local PopupLayer = Instance.new("Frame")
PopupLayer.Name = "PopupLayer"
PopupLayer.Size = UDim2.new(1, 0, 1, 0)
PopupLayer.BackgroundTransparency = 1
PopupLayer.ZIndex = 50
PopupLayer.Parent = ScreenGui

local ActivePopup = nil
local function closeActivePopup()
    if ActivePopup then
        pcall(function() ActivePopup:Destroy() end)
        ActivePopup = nil
    end
end

function Library:Toggle()
    if Library.Unloaded then return end
    Library.Opened = not Library.Opened
    closeActivePopup()
    if Library._mainFrame then
        Library._mainFrame.Visible = Library.Opened
    end
end

function Library:Unload()
    Library.Unloaded = true
    closeActivePopup()
    pcall(function() ScreenGui:Destroy() end)
end

local TabIcons = {
    swords = "⚔",
    crosshair = "◎",
    eye = "◉",
    globe = "◈",
    activity = "⚡",
    paintbrush = "✦",
    settings = "⚙",
}

local KeyCodeNames = {
    ["None"] = nil,
    ["RightShift"] = Enum.KeyCode.RightShift,
    ["LeftShift"] = Enum.KeyCode.LeftShift,
    ["RightControl"] = Enum.KeyCode.RightControl,
    ["LeftControl"] = Enum.KeyCode.LeftControl,
    ["RCtrl"] = Enum.KeyCode.RightControl,
    ["LCtrl"] = Enum.KeyCode.LeftControl,
    ["Insert"] = Enum.KeyCode.Insert,
    ["Delete"] = Enum.KeyCode.Delete,
    ["Home"] = Enum.KeyCode.Home,
    ["End"] = Enum.KeyCode.End,
    ["Tab"] = Enum.KeyCode.Tab,
    ["CapsLock"] = Enum.KeyCode.CapsLock,
    ["LeftAlt"] = Enum.KeyCode.LeftAlt,
    ["RightAlt"] = Enum.KeyCode.RightAlt,
    ["Q"] = Enum.KeyCode.Q, ["E"] = Enum.KeyCode.E, ["R"] = Enum.KeyCode.R, ["T"] = Enum.KeyCode.T,
    ["F"] = Enum.KeyCode.F, ["G"] = Enum.KeyCode.G, ["Z"] = Enum.KeyCode.Z, ["X"] = Enum.KeyCode.X,
    ["C"] = Enum.KeyCode.C, ["V"] = Enum.KeyCode.V, ["B"] = Enum.KeyCode.B, ["N"] = Enum.KeyCode.N,
    ["M"] = Enum.KeyCode.M, ["One"] = Enum.KeyCode.One, ["Two"] = Enum.KeyCode.Two,
    ["Three"] = Enum.KeyCode.Three, ["Four"] = Enum.KeyCode.Four, ["Five"] = Enum.KeyCode.Five,
}

function Library:CreateWindow(cfg)
    cfg = cfg or {}
    local winSize = cfg.Size or UDim2.new(0, 760, 0, 540)
    winSize = UDim2.new(0, math.max(winSize.X.Offset, 760), 0, math.max(winSize.Y.Offset, 540))

    -- Outer Drop-Shadow Container
    local ShadowWrap = Instance.new("Frame")
    ShadowWrap.Name = "MainWindowWrap"
    ShadowWrap.Size = winSize
    ShadowWrap.AnchorPoint = Vector2.new(0.5, 0.5)
    ShadowWrap.Position = UDim2.new(0.5, 0, 0.5, 0)
    ShadowWrap.BackgroundTransparency = 1
    ShadowWrap.Parent = ScreenGui
    Library._mainFrame = ShadowWrap

    -- Ambient Glow / Shadow Frame
    local GlowShadow = Instance.new("ImageLabel")
    GlowShadow.Name = "Shadow"
    GlowShadow.AnchorPoint = Vector2.new(0.5, 0.5)
    GlowShadow.Position = UDim2.new(0.5, 0, 0.5, 4)
    GlowShadow.Size = UDim2.new(1, 44, 1, 44)
    GlowShadow.BackgroundTransparency = 1
    GlowShadow.Image = "rbxassetid://6014261993"
    GlowShadow.ImageColor3 = Color3.fromRGB(0, 0, 0)
    GlowShadow.ImageTransparency = 0.35
    GlowShadow.ScaleType = Enum.ScaleType.Slice
    GlowShadow.SliceCenter = Rect.new(49, 49, 450, 450)
    GlowShadow.Parent = ShadowWrap

    -- Main Rounded Window Shell
    local Main = Instance.new("Frame")
    Main.Name = "Main"
    Main.Size = UDim2.new(1, 0, 1, 0)
    Main.BackgroundColor3 = Library.Theme.Bg
    Main.BorderSizePixel = 0
    Main.ClipsDescendants = true
    Main.Parent = ShadowWrap
    makeCorner(Main, 14)
    local mainStroke = makeStroke(Main, Library.Theme.Stroke, 1.2, 0.15)

    registerTheme(function()
        Main.BackgroundColor3 = Library.Theme.Bg
        mainStroke.Color = Library.Theme.Stroke
    end)

    -- Top Accent Gradient Line (2px luxury shimmer bar)
    local TopAccentBar = Instance.new("Frame")
    TopAccentBar.Size = UDim2.new(1, 0, 0, 2)
    TopAccentBar.Position = UDim2.new(0, 0, 0, 0)
    TopAccentBar.BorderSizePixel = 0
    TopAccentBar.ZIndex = 10
    TopAccentBar.Parent = Main
    local topGrad = Instance.new("UIGradient")
    topGrad.Parent = TopAccentBar
    registerTheme(function()
        TopAccentBar.BackgroundColor3 = Color3.new(1, 1, 1)
        topGrad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Library.Theme.Accent),
            ColorSequenceKeypoint.new(0.5, Library.Theme.AccentGlow),
            ColorSequenceKeypoint.new(1, Library.Theme.Accent),
        })
    end)

    -- Left Sidebar (185px wide, rounded floating feel)
    local Sidebar = Instance.new("Frame")
    Sidebar.Name = "Sidebar"
    Sidebar.Size = UDim2.new(0, 185, 1, -2)
    Sidebar.Position = UDim2.new(0, 0, 0, 2)
    Sidebar.BackgroundColor3 = Library.Theme.Sidebar
    Sidebar.BorderSizePixel = 0
    Sidebar.Parent = Main
    registerTheme(function() Sidebar.BackgroundColor3 = Library.Theme.Sidebar end)

    local SideDivider = Instance.new("Frame")
    SideDivider.Size = UDim2.new(0, 1, 1, 0)
    SideDivider.Position = UDim2.new(1, -1, 0, 0)
    SideDivider.BorderSizePixel = 0
    SideDivider.BackgroundColor3 = Library.Theme.Stroke
    SideDivider.BackgroundTransparency = 0.4
    SideDivider.Parent = Sidebar
    registerTheme(function() SideDivider.BackgroundColor3 = Library.Theme.Stroke end)

    -- Brand Header inside Sidebar
    local BrandBox = Instance.new("Frame")
    BrandBox.Size = UDim2.new(1, 0, 0, 62)
    BrandBox.BackgroundTransparency = 1
    BrandBox.Parent = Sidebar

    local BrandBadge = Instance.new("Frame")
    BrandBadge.Size = UDim2.new(0, 32, 0, 32)
    BrandBadge.Position = UDim2.new(0, 16, 0.5, -16)
    BrandBadge.BackgroundColor3 = Library.Theme.Accent
    BrandBadge.BorderSizePixel = 0
    BrandBadge.Parent = BrandBox
    makeCorner(BrandBadge, 9)
    local badgeGrad = Instance.new("UIGradient")
    badgeGrad.Rotation = 45
    badgeGrad.Parent = BrandBadge
    registerTheme(function()
        BrandBadge.BackgroundColor3 = Color3.new(1, 1, 1)
        badgeGrad.Color = ColorSequence.new(Library.Theme.Accent, Library.Theme.AccentGlow)
    end)

    local BrandGlyph = Instance.new("TextLabel")
    BrandGlyph.Size = UDim2.new(1, 0, 1, 0)
    BrandGlyph.BackgroundTransparency = 1
    BrandGlyph.Text = "P"
    BrandGlyph.TextColor3 = Color3.new(1, 1, 1)
    BrandGlyph.Font = Enum.Font.GothamBlack
    BrandGlyph.TextSize = 17
    BrandGlyph.Parent = BrandBadge

    local BrandTitle = Instance.new("TextLabel")
    BrandTitle.Size = UDim2.new(1, -60, 0, 20)
    BrandTitle.Position = UDim2.new(0, 56, 0, 13)
    BrandTitle.BackgroundTransparency = 1
    BrandTitle.RichText = true
    BrandTitle.Text = '<b>PASTE</b><font color="#94a3b8"><b>HUB</b></font>'
    BrandTitle.TextColor3 = Library.Theme.Text
    BrandTitle.Font = Enum.Font.GothamBold
    BrandTitle.TextSize = 15
    BrandTitle.TextXAlignment = Enum.TextXAlignment.Left
    BrandTitle.Parent = BrandBox

    local BrandSub = Instance.new("TextLabel")
    BrandSub.Size = UDim2.new(1, -60, 0, 14)
    BrandSub.Position = UDim2.new(0, 56, 0, 33)
    BrandSub.BackgroundTransparency = 1
    BrandSub.Text = "BLOXSTRIKE • VIP"
    BrandSub.TextColor3 = Library.Theme.AccentGlow
    BrandSub.Font = Enum.Font.GothamBold
    BrandSub.TextSize = 10
    BrandSub.TextXAlignment = Enum.TextXAlignment.Left
    BrandSub.Parent = BrandBox
    registerTheme(function() BrandSub.TextColor3 = Library.Theme.AccentGlow end)

    -- Navigation Tabs Container
    local TabList = Instance.new("ScrollingFrame")
    TabList.Name = "TabList"
    TabList.Size = UDim2.new(1, -20, 1, -118)
    TabList.Position = UDim2.new(0, 10, 0, 66)
    TabList.BackgroundTransparency = 1
    TabList.BorderSizePixel = 0
    TabList.ScrollBarThickness = 0
    TabList.CanvasSize = UDim2.new(0, 0, 0, 0)
    TabList.AutomaticCanvasSize = Enum.AutomaticSize.Y
    TabList.Parent = Sidebar

    local TabListLayout = Instance.new("UIListLayout")
    TabListLayout.Padding = UDim.new(0, 5)
    TabListLayout.SortOrder = Enum.SortOrder.LayoutOrder
    TabListLayout.Parent = TabList

    -- User Footer Pill at bottom of Sidebar
    local UserCard = Instance.new("Frame")
    UserCard.Size = UDim2.new(1, -20, 0, 40)
    UserCard.Position = UDim2.new(0, 10, 1, -48)
    UserCard.BackgroundColor3 = Library.Theme.Card
    UserCard.BorderSizePixel = 0
    UserCard.Parent = Sidebar
    makeCorner(UserCard, 9)
    local userStroke = makeStroke(UserCard, Library.Theme.Stroke, 1, 0.35)
    registerTheme(function()
        UserCard.BackgroundColor3 = Library.Theme.Card
        userStroke.Color = Library.Theme.Stroke
    end)

    local StatusDot = Instance.new("Frame")
    StatusDot.Size = UDim2.new(0, 8, 0, 8)
    StatusDot.Position = UDim2.new(0, 12, 0.5, -4)
    StatusDot.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
    StatusDot.BorderSizePixel = 0
    StatusDot.Parent = UserCard
    makeCorner(StatusDot, 99)

    local UserNameLbl = Instance.new("TextLabel")
    UserNameLbl.Size = UDim2.new(1, -32, 0, 15)
    UserNameLbl.Position = UDim2.new(0, 26, 0, 6)
    UserNameLbl.BackgroundTransparency = 1
    UserNameLbl.Text = (LP and LP.DisplayName) or "VIP Member"
    UserNameLbl.TextColor3 = Library.Theme.Text
    UserNameLbl.Font = Enum.Font.GothamBold
    UserNameLbl.TextSize = 11
    UserNameLbl.TextTruncate = Enum.TextTruncate.AtEnd
    UserNameLbl.TextXAlignment = Enum.TextXAlignment.Left
    UserNameLbl.Parent = UserCard

    local UserRoleLbl = Instance.new("TextLabel")
    UserRoleLbl.Size = UDim2.new(1, -32, 0, 13)
    UserRoleLbl.Position = UDim2.new(0, 26, 0, 20)
    UserRoleLbl.BackgroundTransparency = 1
    UserRoleLbl.Text = "Private Build • Active"
    UserRoleLbl.TextColor3 = Library.Theme.SubText
    UserRoleLbl.Font = Enum.Font.Gotham
    UserRoleLbl.TextSize = 10
    UserRoleLbl.TextXAlignment = Enum.TextXAlignment.Left
    UserRoleLbl.Parent = UserCard

    -- Right Content Area
    local RightArea = Instance.new("Frame")
    RightArea.Name = "RightArea"
    RightArea.Size = UDim2.new(1, -185, 1, -2)
    RightArea.Position = UDim2.new(0, 185, 0, 2)
    RightArea.BackgroundTransparency = 1
    RightArea.Parent = Main

    -- Top Header Bar inside Right Area (Breadcrumb + Search Bar)
    local HeaderBar = Instance.new("Frame")
    HeaderBar.Name = "HeaderBar"
    HeaderBar.Size = UDim2.new(1, 0, 0, 54)
    HeaderBar.BackgroundColor3 = Library.Theme.Topbar
    HeaderBar.BackgroundTransparency = 0.35
    HeaderBar.BorderSizePixel = 0
    HeaderBar.Parent = RightArea

    local HeaderLine = Instance.new("Frame")
    HeaderLine.Size = UDim2.new(1, 0, 0, 1)
    HeaderLine.Position = UDim2.new(0, 0, 1, -1)
    HeaderLine.BackgroundColor3 = Library.Theme.Stroke
    HeaderLine.BackgroundTransparency = 0.45
    HeaderLine.BorderSizePixel = 0
    HeaderLine.Parent = HeaderBar
    registerTheme(function() HeaderLine.BackgroundColor3 = Library.Theme.Stroke end)

    local ActiveTabTitle = Instance.new("TextLabel")
    ActiveTabTitle.Size = UDim2.new(0, 220, 1, 0)
    ActiveTabTitle.Position = UDim2.new(0, 18, 0, 0)
    ActiveTabTitle.BackgroundTransparency = 1
    ActiveTabTitle.Text = "Combat"
    ActiveTabTitle.TextColor3 = Library.Theme.Text
    ActiveTabTitle.Font = Enum.Font.GothamBold
    ActiveTabTitle.TextSize = 16
    ActiveTabTitle.TextXAlignment = Enum.TextXAlignment.Left
    ActiveTabTitle.Parent = HeaderBar

    -- Rounded Pill Search Input
    local SearchWrap = Instance.new("Frame")
    SearchWrap.Size = UDim2.new(0, 230, 0, 32)
    SearchWrap.Position = UDim2.new(1, -246, 0.5, -16)
    SearchWrap.BackgroundColor3 = Library.Theme.Card
    SearchWrap.BorderSizePixel = 0
    SearchWrap.Parent = HeaderBar
    makeCorner(SearchWrap, 16)
    local searchStroke = makeStroke(SearchWrap, Library.Theme.Stroke, 1, 0.25)
    registerTheme(function()
        SearchWrap.BackgroundColor3 = Library.Theme.Card
        searchStroke.Color = Library.Theme.Stroke
    end)

    local SearchIcon = Instance.new("TextLabel")
    SearchIcon.Size = UDim2.new(0, 26, 1, 0)
    SearchIcon.Position = UDim2.new(0, 6, 0, 0)
    SearchIcon.BackgroundTransparency = 1
    SearchIcon.Text = "⌕"
    SearchIcon.TextColor3 = Library.Theme.SubText
    SearchIcon.Font = Enum.Font.GothamBold
    SearchIcon.TextSize = 15
    SearchIcon.Parent = SearchWrap

    local SearchBox = Instance.new("TextBox")
    SearchBox.Size = UDim2.new(1, -36, 1, 0)
    SearchBox.Position = UDim2.new(0, 30, 0, 0)
    SearchBox.BackgroundTransparency = 1
    SearchBox.PlaceholderText = "Search features..."
    SearchBox.PlaceholderColor3 = Library.Theme.Muted
    SearchBox.Text = ""
    SearchBox.TextColor3 = Library.Theme.Text
    SearchBox.Font = Enum.Font.Gotham
    SearchBox.TextSize = 12
    SearchBox.TextXAlignment = Enum.TextXAlignment.Left
    SearchBox.ClearTextOnFocus = false
    SearchBox.Parent = SearchWrap

    -- Pages Container
    local PagesContainer = Instance.new("Frame")
    PagesContainer.Name = "Pages"
    PagesContainer.Size = UDim2.new(1, 0, 1, -54)
    PagesContainer.Position = UDim2.new(0, 0, 0, 54)
    PagesContainer.BackgroundTransparency = 1
    PagesContainer.Parent = RightArea

    -- Smooth Dragging on Topbar / Sidebar Header
    do
        local dragging, dragInput, dragStart, startPos
        local function beginDrag(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                dragStart = input.Position
                startPos = ShadowWrap.Position
                closeActivePopup()
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                    end
                end)
            end
        end
        HeaderBar.InputBegan:Connect(beginDrag)
        BrandBox.InputBegan:Connect(beginDrag)
        UserInputService.InputChanged:Connect(function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                local delta = input.Position - dragStart
                ShadowWrap.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
            end
        end)
    end

    -- Search Filter Logic
    SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
        local q = SearchBox.Text:lower():gsub("^%s+", ""):gsub("%s+$", "")
        for _, item in ipairs(Library.AllControls) do
            if q == "" then
                item.Frame.Visible = (item.VisibleOverride == nil) and true or item.VisibleOverride
            else
                local match = item.SearchText:find(q, 1, true) ~= nil
                item.Frame.Visible = match and ((item.VisibleOverride == nil) and true or item.VisibleOverride)
            end
        end
    end)

    local WindowObj = { Tabs = {}, ActiveTab = nil }

    function WindowObj:AddTab(name, iconKey)
        local TabBtn = Instance.new("TextButton")
        TabBtn.Name = "Tab_" .. name
        TabBtn.Size = UDim2.new(1, 0, 0, 36)
        TabBtn.BackgroundColor3 = Library.Theme.Card
        TabBtn.BackgroundTransparency = 1
        TabBtn.Text = ""
        TabBtn.AutoButtonColor = false
        TabBtn.Parent = TabList
        makeCorner(TabBtn, 9)

        local ActivePill = Instance.new("Frame")
        ActivePill.Size = UDim2.new(0, 3, 0, 18)
        ActivePill.Position = UDim2.new(0, 0, 0.5, -9)
        ActivePill.BackgroundColor3 = Library.Theme.Accent
        ActivePill.BorderSizePixel = 0
        ActivePill.Visible = false
        ActivePill.Parent = TabBtn
        makeCorner(ActivePill, 4)

        local IconLbl = Instance.new("TextLabel")
        IconLbl.Size = UDim2.new(0, 24, 1, 0)
        IconLbl.Position = UDim2.new(0, 10, 0, 0)
        IconLbl.BackgroundTransparency = 1
        IconLbl.Text = TabIcons[iconKey] or "•"
        IconLbl.TextColor3 = Library.Theme.SubText
        IconLbl.Font = Enum.Font.GothamBold
        IconLbl.TextSize = 14
        IconLbl.Parent = TabBtn

        local NameLbl = Instance.new("TextLabel")
        NameLbl.Size = UDim2.new(1, -42, 1, 0)
        NameLbl.Position = UDim2.new(0, 36, 0, 0)
        NameLbl.BackgroundTransparency = 1
        NameLbl.Text = name
        NameLbl.TextColor3 = Library.Theme.SubText
        NameLbl.Font = Enum.Font.GothamMedium
        NameLbl.TextSize = 13
        NameLbl.TextXAlignment = Enum.TextXAlignment.Left
        NameLbl.Parent = TabBtn

        -- Tab Page (2-Column Scrollable Grid)
        local Page = Instance.new("ScrollingFrame")
        Page.Name = "Page_" .. name
        Page.Size = UDim2.new(1, 0, 1, 0)
        Page.BackgroundTransparency = 1
        Page.BorderSizePixel = 0
        Page.ScrollBarThickness = 3
        Page.ScrollBarImageColor3 = Library.Theme.Stroke
        Page.CanvasSize = UDim2.new(0, 0, 0, 0)
        Page.Visible = false
        Page.Parent = PagesContainer
        makePadding(Page, 14, 14, 14, 16)

        local LeftCol = Instance.new("Frame")
        LeftCol.Name = "LeftCol"
        LeftCol.Size = UDim2.new(0.5, -7, 0, 0)
        LeftCol.Position = UDim2.new(0, 0, 0, 0)
        LeftCol.BackgroundTransparency = 1
        LeftCol.AutomaticSize = Enum.AutomaticSize.Y
        LeftCol.Parent = Page

        local LeftLayout = Instance.new("UIListLayout")
        LeftLayout.Padding = UDim.new(0, 12)
        LeftLayout.SortOrder = Enum.SortOrder.LayoutOrder
        LeftLayout.Parent = LeftCol

        local RightCol = Instance.new("Frame")
        RightCol.Name = "RightCol"
        RightCol.Size = UDim2.new(0.5, -7, 0, 0)
        RightCol.Position = UDim2.new(0.5, 7, 0, 0)
        RightCol.BackgroundTransparency = 1
        RightCol.AutomaticSize = Enum.AutomaticSize.Y
        RightCol.Parent = Page

        local RightLayout = Instance.new("UIListLayout")
        RightLayout.Padding = UDim.new(0, 12)
        RightLayout.SortOrder = Enum.SortOrder.LayoutOrder
        RightLayout.Parent = RightCol

        local function updateCanvas()
            local h = math.max(LeftLayout.AbsoluteContentSize.Y, RightLayout.AbsoluteContentSize.Y) + 32
            Page.CanvasSize = UDim2.new(0, 0, 0, h)
        end
        LeftLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)
        RightLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)

        local TabObj = {
            Name = name,
            Button = TabBtn,
            Page = Page,
            ActivePill = ActivePill,
            IconLbl = IconLbl,
            NameLbl = NameLbl,
        }

        local function selectTab()
            closeActivePopup()
            for _, t in ipairs(WindowObj.Tabs) do
                t.Page.Visible = false
                t.ActivePill.Visible = false
                tween(t.Button, { BackgroundTransparency = 1 }, 0.15)
                tween(t.NameLbl, { TextColor3 = Library.Theme.SubText }, 0.15)
                tween(t.IconLbl, { TextColor3 = Library.Theme.SubText }, 0.15)
            end
            WindowObj.ActiveTab = TabObj
            Page.Visible = true
            ActivePill.Visible = true
            ActivePill.BackgroundColor3 = Library.Theme.Accent
            ActiveTabTitle.Text = name
            TabBtn.BackgroundColor3 = Library.Theme.Card
            tween(TabBtn, { BackgroundTransparency = 0.15 }, 0.15)
            tween(NameLbl, { TextColor3 = Library.Theme.Text }, 0.15)
            tween(IconLbl, { TextColor3 = Library.Theme.AccentGlow }, 0.15)
        end

        TabBtn.MouseButton1Click:Connect(selectTab)
        TabBtn.MouseEnter:Connect(function()
            if WindowObj.ActiveTab ~= TabObj then
                tween(TabBtn, { BackgroundTransparency = 0.55 }, 0.12)
            end
        end)
        TabBtn.MouseLeave:Connect(function()
            if WindowObj.ActiveTab ~= TabObj then
                tween(TabBtn, { BackgroundTransparency = 1 }, 0.12)
            end
        end)

        registerTheme(function()
            TabBtn.BackgroundColor3 = Library.Theme.Card
            ActivePill.BackgroundColor3 = Library.Theme.Accent
            if WindowObj.ActiveTab == TabObj then
                IconLbl.TextColor3 = Library.Theme.AccentGlow
            end
        end)

        table.insert(WindowObj.Tabs, TabObj)
        if #WindowObj.Tabs == 1 then
            selectTab()
        end

        -- Groupbox Builder (Used by both Left/Right columns and DependencyBoxes)
        local function createContainerMethods(containerFrame, isDependencyBox)
            local ContainerObj = {}

            local function trackControl(frame, labelText)
                local rec = {
                    Frame = frame,
                    SearchText = (labelText or ""):lower(),
                    VisibleOverride = nil,
                }
                table.insert(Library.AllControls, rec)
                return rec
            end

            -- Attach AddColorPicker & AddKeyPicker to any row element
            local function attachAddons(rowFrame, textLabel, inlineRightContainer)
                local AddonHolder = inlineRightContainer
                if not AddonHolder then
                    AddonHolder = Instance.new("Frame")
                    AddonHolder.Size = UDim2.new(0, 0, 1, 0)
                    AddonHolder.AutomaticSize = Enum.AutomaticSize.X
                    AddonHolder.BackgroundTransparency = 1
                    AddonHolder.LayoutOrder = 1
                    AddonHolder.Parent = rowFrame
                    local hLayout = Instance.new("UIListLayout")
                    hLayout.FillDirection = Enum.FillDirection.Horizontal
                    hLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
                    hLayout.VerticalAlignment = Enum.VerticalAlignment.Center
                    hLayout.Padding = UDim.new(0, 6)
                    hLayout.Parent = AddonHolder
                end

                local ElementApi = {}

                function ElementApi:AddColorPicker(idx, cpCfg)
                    cpCfg = cpCfg or {}
                    local defaultCol = cpCfg.Default or Color3.new(1, 1, 1)
                    local cb = cpCfg.Callback

                    local Swatch = Instance.new("TextButton")
                    Swatch.Name = "CP_" .. tostring(idx)
                    Swatch.Size = UDim2.new(0, 24, 0, 16)
                    Swatch.BackgroundColor3 = defaultCol
                    Swatch.Text = ""
                    Swatch.AutoButtonColor = false
                    Swatch.LayoutOrder = 1
                    Swatch.Parent = AddonHolder
                    makeCorner(Swatch, 5)
                    makeStroke(Swatch, Color3.new(1, 1, 1), 1, 0.72)

                    local OptObj = {
                        Value = defaultCol,
                        Type = "ColorPicker",
                        Callbacks = {},
                    }
                    if cb then table.insert(OptObj.Callbacks, cb) end

                    function OptObj:OnChanged(fn)
                        table.insert(self.Callbacks, fn)
                    end

                    function OptObj:SetValue(col)
                        if typeof(col) == "table" and col.R then
                            col = Color3.new(col.R, col.G, col.B)
                        end
                        if typeof(col) ~= "Color3" then return end
                        self.Value = col
                        Swatch.BackgroundColor3 = col
                        for _, fn in ipairs(self.Callbacks) do
                            pcall(fn, col)
                        end
                    end

                    function OptObj:SetValueRGB(col)
                        self:SetValue(col)
                    end

                    Options[idx] = OptObj

                    Swatch.MouseButton1Click:Connect(function()
                        closeActivePopup()
                        local h, s, v = OptObj.Value:ToHSV()

                        local Pop = Instance.new("Frame")
                        Pop.Size = UDim2.new(0, 210, 0, 175)
                        local absPos = Swatch.AbsolutePosition
                        local vp = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
                        local px = math.clamp(absPos.X - 180, 10, vp.X - 220)
                        local py = math.clamp(absPos.Y + 22, 10, vp.Y - 185)
                        Pop.Position = UDim2.new(0, px, 0, py)
                        Pop.BackgroundColor3 = Library.Theme.CardHeader
                        Pop.BorderSizePixel = 0
                        Pop.ZIndex = 60
                        Pop.Parent = PopupLayer
                        ActivePopup = Pop
                        makeCorner(Pop, 10)
                        makeStroke(Pop, Library.Theme.Stroke, 1.2, 0)
                        makePadding(Pop, 10, 10, 10, 10)

                        local Title = Instance.new("TextLabel")
                        Title.Size = UDim2.new(1, -20, 0, 16)
                        Title.BackgroundTransparency = 1
                        Title.Text = cpCfg.Title or "Color Picker"
                        Title.TextColor3 = Library.Theme.Text
                        Title.Font = Enum.Font.GothamBold
                        Title.TextSize = 11
                        Title.TextXAlignment = Enum.TextXAlignment.Left
                        Title.ZIndex = 61
                        Title.Parent = Pop

                        local CloseBtn = Instance.new("TextButton")
                        CloseBtn.Size = UDim2.new(0, 18, 0, 18)
                        CloseBtn.Position = UDim2.new(1, -18, 0, -1)
                        CloseBtn.BackgroundTransparency = 1
                        CloseBtn.Text = "✕"
                        CloseBtn.TextColor3 = Library.Theme.SubText
                        CloseBtn.Font = Enum.Font.GothamBold
                        CloseBtn.TextSize = 11
                        CloseBtn.ZIndex = 61
                        CloseBtn.Parent = Pop
                        CloseBtn.MouseButton1Click:Connect(closeActivePopup)

                        local function makeChannelSlider(yPos, label, initVal, barColor, onSlide)
                            local Lbl = Instance.new("TextLabel")
                            Lbl.Size = UDim2.new(0, 18, 0, 16)
                            Lbl.Position = UDim2.new(0, 0, 0, yPos)
                            Lbl.BackgroundTransparency = 1
                            Lbl.Text = label
                            Lbl.TextColor3 = Library.Theme.SubText
                            Lbl.Font = Enum.Font.GothamBold
                            Lbl.TextSize = 10
                            Lbl.TextXAlignment = Enum.TextXAlignment.Left
                            Lbl.ZIndex = 61
                            Lbl.Parent = Pop

                            local Track = Instance.new("TextButton")
                            Track.Size = UDim2.new(1, -24, 0, 10)
                            Track.Position = UDim2.new(0, 22, 0, yPos + 3)
                            Track.BackgroundColor3 = barColor
                            Track.Text = ""
                            Track.AutoButtonColor = false
                            Track.ZIndex = 61
                            Track.Parent = Pop
                            makeCorner(Track, 5)

                            local Knob = Instance.new("Frame")
                            Knob.Size = UDim2.new(0, 12, 0, 12)
                            Knob.AnchorPoint = Vector2.new(0.5, 0.5)
                            Knob.Position = UDim2.new(initVal, 0, 0.5, 0)
                            Knob.BackgroundColor3 = Color3.new(1, 1, 1)
                            Knob.BorderSizePixel = 0
                            Knob.ZIndex = 62
                            Knob.Parent = Track
                            makeCorner(Knob, 99)

                            local sliding = false
                            local function update(input)
                                local rel = math.clamp((input.Position.X - Track.AbsolutePosition.X) / math.max(Track.AbsoluteSize.X, 1), 0, 1)
                                Knob.Position = UDim2.new(rel, 0, 0.5, 0)
                                onSlide(rel)
                            end
                            Track.InputBegan:Connect(function(inp)
                                if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                                    sliding = true
                                    update(inp)
                                end
                            end)
                            UserInputService.InputChanged:Connect(function(inp)
                                if sliding and inp.UserInputType == Enum.UserInputType.MouseMovement then
                                    update(inp)
                                end
                            end)
                            UserInputService.InputEnded:Connect(function(inp)
                                if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                                    sliding = false
                                end
                            end)
                            return Track
                        end

                        local hueTrack = makeChannelSlider(28, "H", h, Color3.new(1, 1, 1), function(val)
                            h = val
                            OptObj:SetValue(Color3.fromHSV(h, s, v))
                        end)
                        local hueGrad = Instance.new("UIGradient")
                        hueGrad.Color = ColorSequence.new({
                            ColorSequenceKeypoint.new(0.00, Color3.fromHSV(0.00, 1, 1)),
                            ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17, 1, 1)),
                            ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33, 1, 1)),
                            ColorSequenceKeypoint.new(0.50, Color3.fromHSV(0.50, 1, 1)),
                            ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67, 1, 1)),
                            ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83, 1, 1)),
                            ColorSequenceKeypoint.new(1.00, Color3.fromHSV(1.00, 1, 1)),
                        })
                        hueGrad.Parent = hueTrack

                        makeChannelSlider(54, "S", s, Color3.fromRGB(140, 160, 200), function(val)
                            s = val
                            OptObj:SetValue(Color3.fromHSV(h, s, v))
                        end)

                        makeChannelSlider(80, "V", v, Color3.fromRGB(200, 200, 210), function(val)
                            v = val
                            OptObj:SetValue(Color3.fromHSV(h, s, v))
                        end)

                        -- Quick Preset Swatches
                        local presets = {
                            Color3.fromRGB(255, 59, 48),
                            Color3.fromRGB(255, 149, 0),
                            Color3.fromRGB(255, 204, 0),
                            Color3.fromRGB(52, 199, 89),
                            Color3.fromRGB(56, 189, 248),
                            Color3.fromRGB(99, 102, 241),
                            Color3.fromRGB(236, 72, 153),
                            Color3.fromRGB(255, 255, 255),
                        }
                        for i, pCol in ipairs(presets) do
                            local pBtn = Instance.new("TextButton")
                            pBtn.Size = UDim2.new(0, 18, 0, 18)
                            pBtn.Position = UDim2.new(0, (i - 1) * 23, 0, 114)
                            pBtn.BackgroundColor3 = pCol
                            pBtn.Text = ""
                            pBtn.ZIndex = 61
                            pBtn.Parent = Pop
                            makeCorner(pBtn, 5)
                            pBtn.MouseButton1Click:Connect(function()
                                h, s, v = pCol:ToHSV()
                                OptObj:SetValue(pCol)
                            end)
                        end
                    end)

                    return ElementApi
                end

                function ElementApi:AddKeyPicker(idx, kpCfg)
                    kpCfg = kpCfg or {}
                    local defaultKey = kpCfg.Default or "None"
                    local mode = kpCfg.Mode or "Toggle"
                    local cb = kpCfg.Callback

                    local KeyPill = Instance.new("TextButton")
                    KeyPill.Name = "KP_" .. tostring(idx)
                    KeyPill.Size = UDim2.new(0, 56, 0, 18)
                    KeyPill.BackgroundColor3 = Library.Theme.Control
                    KeyPill.Text = "[" .. tostring(defaultKey) .. "]"
                    KeyPill.TextColor3 = Library.Theme.SubText
                    KeyPill.Font = Enum.Font.GothamBold
                    KeyPill.TextSize = 10
                    KeyPill.AutoButtonColor = false
                    KeyPill.LayoutOrder = 2
                    KeyPill.Parent = AddonHolder
                    makeCorner(KeyPill, 5)
                    makeStroke(KeyPill, Library.Theme.Stroke, 1, 0.25)

                    local binding = false
                    local toggledState = false

                    local OptObj = {
                        Value = defaultKey,
                        Mode = mode,
                        Type = "KeyPicker",
                        Callbacks = {},
                    }
                    if cb then table.insert(OptObj.Callbacks, cb) end

                    function OptObj:OnChanged(fn)
                        table.insert(self.Callbacks, fn)
                    end

                    function OptObj:SetValue(val)
                        if type(val) == "table" then
                            self.Value = val[1] or "None"
                            if val[2] then self.Mode = val[2] end
                        else
                            self.Value = tostring(val)
                        end
                        KeyPill.Text = "[" .. self.Value .. "]"
                    end

                    function OptObj:GetState()
                        if self.Mode == "Always" then return true end
                        if self.Value == "None" then return false end
                        local kc = KeyCodeNames[self.Value] or Enum.KeyCode[self.Value]
                        if self.Mode == "Hold" then
                            return kc and UserInputService:IsKeyDown(kc) or false
                        end
                        return toggledState
                    end

                    Options[idx] = OptObj

                    KeyPill.MouseButton1Click:Connect(function()
                        binding = true
                        KeyPill.Text = "[...]"
                        KeyPill.TextColor3 = Library.Theme.AccentGlow
                    end)

                    UserInputService.InputBegan:Connect(function(input, gp)
                        if binding then
                            if input.UserInputType == Enum.UserInputType.Keyboard then
                                local kName = input.KeyCode.Name
                                if kName == "Escape" or kName == "Backspace" then
                                    kName = "None"
                                end
                                binding = false
                                OptObj.Value = kName
                                KeyPill.Text = "[" .. kName .. "]"
                                KeyPill.TextColor3 = Library.Theme.SubText
                            end
                            return
                        end
                        if gp then return end
                        if OptObj.Value ~= "None" and input.UserInputType == Enum.UserInputType.Keyboard then
                            local kc = KeyCodeNames[OptObj.Value] or Enum.KeyCode[OptObj.Value]
                            if kc and input.KeyCode == kc then
                                if OptObj.Mode == "Toggle" then
                                    toggledState = not toggledState
                                end
                                for _, fn in ipairs(OptObj.Callbacks) do
                                    pcall(fn, toggledState)
                                end
                            end
                        end
                    end)

                    return ElementApi
                end

                return ElementApi
            end

            -- 1. AddToggle (iOS / Modern Pill Switch)
            function ContainerObj:AddToggle(idx, tCfg)
                tCfg = tCfg or {}
                local text = tCfg.Text or idx
                local defaultVal = tCfg.Default or false
                local disabled = tCfg.Disabled or false
                local cb = tCfg.Callback

                local Row = Instance.new("Frame")
                Row.Name = "Toggle_" .. idx
                Row.Size = UDim2.new(1, 0, 0, 26)
                Row.BackgroundTransparency = 1
                Row.Parent = containerFrame

                local Lbl = Instance.new("TextLabel")
                Lbl.Size = UDim2.new(1, -95, 1, 0)
                Lbl.Position = UDim2.new(0, 0, 0, 0)
                Lbl.BackgroundTransparency = 1
                Lbl.Text = text
                Lbl.TextColor3 = disabled and Library.Theme.Muted or Library.Theme.Text
                Lbl.Font = Enum.Font.GothamMedium
                Lbl.TextSize = 12
                Lbl.TextTruncate = Enum.TextTruncate.AtEnd
                Lbl.TextXAlignment = Enum.TextXAlignment.Left
                Lbl.Parent = Row

                local RightWrap = Instance.new("Frame")
                RightWrap.Size = UDim2.new(0, 90, 1, 0)
                RightWrap.Position = UDim2.new(1, -90, 0, 0)
                RightWrap.BackgroundTransparency = 1
                RightWrap.Parent = Row

                local RightLayout = Instance.new("UIListLayout")
                RightLayout.FillDirection = Enum.FillDirection.Horizontal
                RightLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
                RightLayout.VerticalAlignment = Enum.VerticalAlignment.Center
                RightLayout.Padding = UDim.new(0, 6)
                RightLayout.Parent = RightWrap

                local SwitchTrack = Instance.new("TextButton")
                SwitchTrack.Size = UDim2.new(0, 36, 0, 18)
                SwitchTrack.BackgroundColor3 = defaultVal and Library.Theme.Accent or Library.Theme.Control
                SwitchTrack.Text = ""
                SwitchTrack.AutoButtonColor = false
                SwitchTrack.LayoutOrder = 10
                SwitchTrack.Parent = RightWrap
                makeCorner(SwitchTrack, 99)
                local swStroke = makeStroke(SwitchTrack, Library.Theme.Stroke, 1, defaultVal and 1 or 0.25)

                local SwitchKnob = Instance.new("Frame")
                SwitchKnob.Size = UDim2.new(0, 12, 0, 12)
                SwitchKnob.Position = defaultVal and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6)
                SwitchKnob.BackgroundColor3 = Color3.new(1, 1, 1)
                SwitchKnob.BorderSizePixel = 0
                SwitchKnob.Parent = SwitchTrack
                makeCorner(SwitchKnob, 99)

                local ToggleObj = {
                    Value = defaultVal,
                    Type = "Toggle",
                    Callbacks = {},
                }
                if cb then table.insert(ToggleObj.Callbacks, cb) end

                function ToggleObj:OnChanged(fn)
                    table.insert(self.Callbacks, fn)
                end

                function ToggleObj:SetValue(v)
                    v = not not v
                    self.Value = v
                    tween(SwitchTrack, { BackgroundColor3 = v and Library.Theme.Accent or Library.Theme.Control }, 0.16)
                    tween(SwitchKnob, { Position = v and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6) }, 0.16)
                    swStroke.Transparency = v and 1 or 0.25
                    for _, fn in ipairs(self.Callbacks) do
                        pcall(fn, v)
                    end
                end

                registerTheme(function()
                    SwitchTrack.BackgroundColor3 = ToggleObj.Value and Library.Theme.Accent or Library.Theme.Control
                    swStroke.Color = Library.Theme.Stroke
                end)

                Toggles[idx] = ToggleObj
                trackControl(Row, text)

                if not disabled then
                    SwitchTrack.MouseButton1Click:Connect(function()
                        ToggleObj:SetValue(not ToggleObj.Value)
                    end)
                end

                return attachAddons(Row, Lbl, RightWrap)
            end

            -- 2. AddSlider (Sleek Modern Bar + Value Pill)
            function ContainerObj:AddSlider(idx, sCfg)
                sCfg = sCfg or {}
                local text = sCfg.Text or idx
                local minV = sCfg.Min or 0
                local maxV = sCfg.Max or 100
                local defaultV = math.clamp(sCfg.Default or minV, minV, maxV)
                local rounding = sCfg.Rounding or 0
                local suffix = sCfg.Suffix or ""
                local cb = sCfg.Callback

                local Wrap = Instance.new("Frame")
                Wrap.Name = "Slider_" .. idx
                Wrap.Size = UDim2.new(1, 0, 0, 38)
                Wrap.BackgroundTransparency = 1
                Wrap.Parent = containerFrame

                local TopRow = Instance.new("Frame")
                TopRow.Size = UDim2.new(1, 0, 0, 18)
                TopRow.BackgroundTransparency = 1
                TopRow.Parent = Wrap

                local Lbl = Instance.new("TextLabel")
                Lbl.Size = UDim2.new(1, -65, 1, 0)
                Lbl.BackgroundTransparency = 1
                Lbl.Text = text
                Lbl.TextColor3 = Library.Theme.Text
                Lbl.Font = Enum.Font.GothamMedium
                Lbl.TextSize = 12
                Lbl.TextTruncate = Enum.TextTruncate.AtEnd
                Lbl.TextXAlignment = Enum.TextXAlignment.Left
                Lbl.Parent = TopRow

                local ValLbl = Instance.new("TextLabel")
                ValLbl.Size = UDim2.new(0, 62, 1, 0)
                ValLbl.Position = UDim2.new(1, -62, 0, 0)
                ValLbl.BackgroundTransparency = 1
                ValLbl.TextColor3 = Library.Theme.AccentGlow
                ValLbl.Font = Enum.Font.GothamBold
                ValLbl.TextSize = 11
                ValLbl.TextXAlignment = Enum.TextXAlignment.Right
                ValLbl.Parent = TopRow

                local Track = Instance.new("TextButton")
                Track.Size = UDim2.new(1, 0, 0, 8)
                Track.Position = UDim2.new(0, 0, 0, 23)
                Track.BackgroundColor3 = Library.Theme.Control
                Track.Text = ""
                Track.AutoButtonColor = false
                Track.Parent = Wrap
                makeCorner(Track, 99)

                local Fill = Instance.new("Frame")
                Fill.Size = UDim2.new(0, 0, 1, 0)
                Fill.BackgroundColor3 = Library.Theme.Accent
                Fill.BorderSizePixel = 0
                Fill.Parent = Track
                makeCorner(Fill, 99)
                local fillGrad = Instance.new("UIGradient")
                fillGrad.Parent = Fill

                local Knob = Instance.new("Frame")
                Knob.Size = UDim2.new(0, 13, 0, 13)
                Knob.AnchorPoint = Vector2.new(0.5, 0.5)
                Knob.Position = UDim2.new(0, 0, 0.5, 0)
                Knob.BackgroundColor3 = Color3.new(1, 1, 1)
                Knob.BorderSizePixel = 0
                Knob.Parent = Track
                makeCorner(Knob, 99)

                registerTheme(function()
                    Track.BackgroundColor3 = Library.Theme.Control
                    Fill.BackgroundColor3 = Color3.new(1, 1, 1)
                    fillGrad.Color = ColorSequence.new(Library.Theme.Accent, Library.Theme.AccentGlow)
                    ValLbl.TextColor3 = Library.Theme.AccentGlow
                end)

                local function formatNum(n)
                    if rounding <= 0 then
                        return tostring(math.floor(n + 0.5)) .. suffix
                    end
                    return string.format("%." .. rounding .. "f", n) .. suffix
                end

                local SliderObj = {
                    Value = defaultV,
                    Type = "Slider",
                    Callbacks = {},
                }
                if cb then table.insert(SliderObj.Callbacks, cb) end

                function SliderObj:OnChanged(fn)
                    table.insert(self.Callbacks, fn)
                end

                function SliderObj:SetValue(v)
                    v = math.clamp(tonumber(v) or minV, minV, maxV)
                    local mult = 10 ^ rounding
                    v = math.floor(v * mult + 0.5) / mult
                    self.Value = v
                    local pct = (maxV > minV) and ((v - minV) / (maxV - minV)) or 0
                    Fill.Size = UDim2.new(pct, 0, 1, 0)
                    Knob.Position = UDim2.new(pct, 0, 0.5, 0)
                    ValLbl.Text = formatNum(v)
                    for _, fn in ipairs(self.Callbacks) do
                        pcall(fn, v)
                    end
                end

                SliderObj:SetValue(defaultV)
                Options[idx] = SliderObj
                trackControl(Wrap, text)

                local dragging = false
                local function applyInput(input)
                    local pct = math.clamp((input.Position.X - Track.AbsolutePosition.X) / math.max(Track.AbsoluteSize.X, 1), 0, 1)
                    SliderObj:SetValue(minV + (maxV - minV) * pct)
                end

                Track.InputBegan:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                        dragging = true
                        applyInput(inp)
                    end
                end)
                UserInputService.InputChanged:Connect(function(inp)
                    if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
                        applyInput(inp)
                    end
                end)
                UserInputService.InputEnded:Connect(function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                        dragging = false
                    end
                end)

                return SliderObj
            end

            -- 3. AddDropdown (Floating Popup Menu so it never clips!)
            function ContainerObj:AddDropdown(idx, dCfg)
                dCfg = dCfg or {}
                local text = dCfg.Text or idx
                local values = dCfg.Values or {}
                local defaultVal = dCfg.Default
                if type(defaultVal) == "number" then
                    defaultVal = values[defaultVal] or values[1] or "None"
                elseif defaultVal == nil then
                    defaultVal = values[1] or "None"
                end
                local cb = dCfg.Callback

                local Wrap = Instance.new("Frame")
                Wrap.Name = "Dropdown_" .. idx
                Wrap.Size = UDim2.new(1, 0, 0, 46)
                Wrap.BackgroundTransparency = 1
                Wrap.Parent = containerFrame

                local Lbl = Instance.new("TextLabel")
                Lbl.Size = UDim2.new(1, 0, 0, 16)
                Lbl.BackgroundTransparency = 1
                Lbl.Text = text
                Lbl.TextColor3 = Library.Theme.SubText
                Lbl.Font = Enum.Font.GothamMedium
                Lbl.TextSize = 11
                Lbl.TextTruncate = Enum.TextTruncate.AtEnd
                Lbl.TextXAlignment = Enum.TextXAlignment.Left
                Lbl.Parent = Wrap

                local Btn = Instance.new("TextButton")
                Btn.Size = UDim2.new(1, 0, 0, 26)
                Btn.Position = UDim2.new(0, 0, 0, 18)
                Btn.BackgroundColor3 = Library.Theme.Control
                Btn.Text = ""
                Btn.AutoButtonColor = false
                Btn.Parent = Wrap
                makeCorner(Btn, 7)
                local btnStroke = makeStroke(Btn, Library.Theme.Stroke, 1, 0.25)

                local SelLbl = Instance.new("TextLabel")
                SelLbl.Size = UDim2.new(1, -28, 1, 0)
                SelLbl.Position = UDim2.new(0, 10, 0, 0)
                SelLbl.BackgroundTransparency = 1
                SelLbl.Text = tostring(defaultVal)
                SelLbl.TextColor3 = Library.Theme.Text
                SelLbl.Font = Enum.Font.GothamMedium
                SelLbl.TextSize = 12
                SelLbl.TextTruncate = Enum.TextTruncate.AtEnd
                SelLbl.TextXAlignment = Enum.TextXAlignment.Left
                SelLbl.Parent = Btn

                local Arrow = Instance.new("TextLabel")
                Arrow.Size = UDim2.new(0, 20, 1, 0)
                Arrow.Position = UDim2.new(1, -22, 0, 0)
                Arrow.BackgroundTransparency = 1
                Arrow.Text = "▾"
                Arrow.TextColor3 = Library.Theme.SubText
                Arrow.Font = Enum.Font.GothamBold
                Arrow.TextSize = 12
                Arrow.Parent = Btn

                registerTheme(function()
                    Btn.BackgroundColor3 = Library.Theme.Control
                    btnStroke.Color = Library.Theme.Stroke
                end)

                local DropObj = {
                    Value = defaultVal,
                    Values = values,
                    Type = "Dropdown",
                    Callbacks = {},
                }
                if cb then table.insert(DropObj.Callbacks, cb) end

                function DropObj:OnChanged(fn)
                    table.insert(self.Callbacks, fn)
                end

                function DropObj:SetValue(v)
                    if type(v) == "number" then
                        v = self.Values[v] or self.Value
                    end
                    self.Value = v
                    SelLbl.Text = tostring(v)
                    for _, fn in ipairs(self.Callbacks) do
                        pcall(fn, v)
                    end
                end

                function DropObj:SetValues(newVals)
                    self.Values = newVals or {}
                end

                Options[idx] = DropObj
                trackControl(Wrap, text)

                Btn.MouseButton1Click:Connect(function()
                    if ActivePopup and ActivePopup.Name == "DropPop_" .. idx then
                        closeActivePopup()
                        return
                    end
                    closeActivePopup()

                    local listH = math.min(#DropObj.Values * 26 + 10, 190)
                    local Pop = Instance.new("ScrollingFrame")
                    Pop.Name = "DropPop_" .. idx
                    local absPos = Btn.AbsolutePosition
                    local absSize = Btn.AbsoluteSize
                    local vp = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
                    local py = absPos.Y + absSize.Y + 4
                    if py + listH > vp.Y - 10 then
                        py = math.max(10, absPos.Y - listH - 4)
                    end
                    Pop.Position = UDim2.new(0, absPos.X, 0, py)
                    Pop.Size = UDim2.new(0, absSize.X, 0, listH)
                    Pop.BackgroundColor3 = Library.Theme.CardHeader
                    Pop.BorderSizePixel = 0
                    Pop.ScrollBarThickness = 3
                    Pop.AutomaticCanvasSize = Enum.AutomaticSize.Y
                    Pop.CanvasSize = UDim2.new(0, 0, 0, 0)
                    Pop.ZIndex = 60
                    Pop.Parent = PopupLayer
                    ActivePopup = Pop
                    makeCorner(Pop, 8)
                    makeStroke(Pop, Library.Theme.Accent, 1, 0.25)
                    makePadding(Pop, 5, 5, 5, 5)

                    local lLayout = Instance.new("UIListLayout")
                    lLayout.Padding = UDim.new(0, 3)
                    lLayout.Parent = Pop

                    for _, optVal in ipairs(DropObj.Values) do
                        local isSel = (optVal == DropObj.Value)
                        local OptBtn = Instance.new("TextButton")
                        OptBtn.Size = UDim2.new(1, 0, 0, 23)
                        OptBtn.BackgroundColor3 = isSel and Library.Theme.Accent or Library.Theme.Control
                        OptBtn.BackgroundTransparency = isSel and 0.2 or 0.5
                        OptBtn.Text = "  " .. tostring(optVal)
                        OptBtn.TextColor3 = isSel and Color3.new(1, 1, 1) or Library.Theme.Text
                        OptBtn.Font = isSel and Enum.Font.GothamBold or Enum.Font.Gotham
                        OptBtn.TextSize = 11
                        OptBtn.TextXAlignment = Enum.TextXAlignment.Left
                        OptBtn.TextTruncate = Enum.TextTruncate.AtEnd
                        OptBtn.ZIndex = 61
                        OptBtn.Parent = Pop
                        makeCorner(OptBtn, 5)

                        OptBtn.MouseButton1Click:Connect(function()
                            DropObj:SetValue(optVal)
                            closeActivePopup()
                        end)
                    end
                end)

                return DropObj
            end

            -- 4. AddButton
            function ContainerObj:AddButton(text, cb)
                local Btn = Instance.new("TextButton")
                Btn.Name = "Btn_" .. tostring(text)
                Btn.Size = UDim2.new(1, 0, 0, 28)
                Btn.BackgroundColor3 = Library.Theme.Control
                Btn.Text = tostring(text)
                Btn.TextColor3 = Library.Theme.Text
                Btn.Font = Enum.Font.GothamBold
                Btn.TextSize = 12
                Btn.AutoButtonColor = false
                Btn.Parent = containerFrame
                makeCorner(Btn, 7)
                local bStroke = makeStroke(Btn, Library.Theme.Stroke, 1, 0.2)

                registerTheme(function()
                    Btn.BackgroundColor3 = Library.Theme.Control
                    bStroke.Color = Library.Theme.Stroke
                end)

                Btn.MouseEnter:Connect(function()
                    tween(Btn, { BackgroundColor3 = Library.Theme.ControlHover }, 0.12)
                    tween(bStroke, { Color = Library.Theme.AccentGlow }, 0.12)
                end)
                Btn.MouseLeave:Connect(function()
                    tween(Btn, { BackgroundColor3 = Library.Theme.Control }, 0.12)
                    tween(bStroke, { Color = Library.Theme.Stroke }, 0.12)
                end)
                Btn.MouseButton1Click:Connect(function()
                    if cb then pcall(cb) end
                end)

                trackControl(Btn, text)
                return Btn
            end

            -- 5. AddInput
            function ContainerObj:AddInput(idx, iCfg)
                iCfg = iCfg or {}
                local text = iCfg.Text or idx
                local defaultVal = iCfg.Default or ""
                local placeholder = iCfg.Placeholder or ""
                local cb = iCfg.Callback

                local Wrap = Instance.new("Frame")
                Wrap.Name = "Input_" .. idx
                Wrap.Size = UDim2.new(1, 0, 0, 46)
                Wrap.BackgroundTransparency = 1
                Wrap.Parent = containerFrame

                local Lbl = Instance.new("TextLabel")
                Lbl.Size = UDim2.new(1, 0, 0, 16)
                Lbl.BackgroundTransparency = 1
                Lbl.Text = text
                Lbl.TextColor3 = Library.Theme.SubText
                Lbl.Font = Enum.Font.GothamMedium
                Lbl.TextSize = 11
                Lbl.TextXAlignment = Enum.TextXAlignment.Left
                Lbl.Parent = Wrap

                local Box = Instance.new("TextBox")
                Box.Size = UDim2.new(1, 0, 0, 26)
                Box.Position = UDim2.new(0, 0, 0, 18)
                Box.BackgroundColor3 = Library.Theme.Control
                Box.Text = defaultVal
                Box.PlaceholderText = placeholder
                Box.PlaceholderColor3 = Library.Theme.Muted
                Box.TextColor3 = Library.Theme.Text
                Box.Font = Enum.Font.Gotham
                Box.TextSize = 11
                Box.TextXAlignment = Enum.TextXAlignment.Left
                Box.ClearTextOnFocus = false
                Box.Parent = Wrap
                makeCorner(Box, 7)
                makePadding(Box, 9, 9, 0, 0)
                local iStroke = makeStroke(Box, Library.Theme.Stroke, 1, 0.25)

                registerTheme(function()
                    Box.BackgroundColor3 = Library.Theme.Control
                    iStroke.Color = Library.Theme.Stroke
                end)

                local InputObj = {
                    Value = defaultVal,
                    Type = "Input",
                    Callbacks = {},
                }
                if cb then table.insert(InputObj.Callbacks, cb) end

                function InputObj:OnChanged(fn)
                    table.insert(self.Callbacks, fn)
                end

                function InputObj:SetValue(v)
                    self.Value = tostring(v or "")
                    Box.Text = self.Value
                    for _, fn in ipairs(self.Callbacks) do
                        pcall(fn, self.Value)
                    end
                end

                Box:GetPropertyChangedSignal("Text"):Connect(function()
                    InputObj.Value = Box.Text
                    for _, fn in ipairs(InputObj.Callbacks) do
                        pcall(fn, InputObj.Value)
                    end
                end)

                Options[idx] = InputObj
                trackControl(Wrap, text)
                return InputObj
            end

            -- 6. AddLabel
            function ContainerObj:AddLabel(text)
                local Row = Instance.new("Frame")
                Row.Name = "LabelRow"
                Row.Size = UDim2.new(1, 0, 0, 22)
                Row.BackgroundTransparency = 1
                Row.Parent = containerFrame

                local Lbl = Instance.new("TextLabel")
                Lbl.Size = UDim2.new(1, -70, 1, 0)
                Lbl.BackgroundTransparency = 1
                Lbl.Text = tostring(text)
                Lbl.TextColor3 = Library.Theme.SubText
                Lbl.Font = Enum.Font.GothamMedium
                Lbl.TextSize = 12
                Lbl.TextTruncate = Enum.TextTruncate.AtEnd
                Lbl.TextXAlignment = Enum.TextXAlignment.Left
                Lbl.Parent = Row

                local RightWrap = Instance.new("Frame")
                RightWrap.Size = UDim2.new(0, 68, 1, 0)
                RightWrap.Position = UDim2.new(1, -68, 0, 0)
                RightWrap.BackgroundTransparency = 1
                RightWrap.Parent = Row

                local RightLayout = Instance.new("UIListLayout")
                RightLayout.FillDirection = Enum.FillDirection.Horizontal
                RightLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
                RightLayout.VerticalAlignment = Enum.VerticalAlignment.Center
                RightLayout.Padding = UDim.new(0, 6)
                RightLayout.Parent = RightWrap

                trackControl(Row, text)
                return attachAddons(Row, Lbl, RightWrap)
            end

            -- 7. AddDivider
            function ContainerObj:AddDivider()
                local DivWrap = Instance.new("Frame")
                DivWrap.Size = UDim2.new(1, 0, 0, 8)
                DivWrap.BackgroundTransparency = 1
                DivWrap.Parent = containerFrame

                local Line = Instance.new("Frame")
                Line.Size = UDim2.new(1, 0, 0, 1)
                Line.Position = UDim2.new(0, 0, 0.5, 0)
                Line.BackgroundColor3 = Library.Theme.Stroke
                Line.BackgroundTransparency = 0.35
                Line.BorderSizePixel = 0
                Line.Parent = DivWrap
                registerTheme(function() Line.BackgroundColor3 = Library.Theme.Stroke end)
            end

            -- 8. AddDependencyBox
            function ContainerObj:AddDependencyBox()
                local DepFrame = Instance.new("Frame")
                DepFrame.Name = "DependencyBox"
                DepFrame.Size = UDim2.new(1, 0, 0, 0)
                DepFrame.AutomaticSize = Enum.AutomaticSize.Y
                DepFrame.BackgroundTransparency = 1
                DepFrame.Visible = true
                DepFrame.Parent = containerFrame

                local DepLayout = Instance.new("UIListLayout")
                DepLayout.Padding = UDim.new(0, 7)
                DepLayout.SortOrder = Enum.SortOrder.LayoutOrder
                DepLayout.Parent = DepFrame

                local DepApi = createContainerMethods(DepFrame, true)

                function DepApi:SetupDependencies(deps)
                    local function evaluate()
                        local show = true
                        for _, pair in ipairs(deps or {}) do
                            local ctrl = pair[1]
                            local expected = pair[2]
                            if ctrl and ctrl.Value ~= expected then
                                show = false
                                break
                            end
                        end
                        DepFrame.Visible = show
                    end
                    for _, pair in ipairs(deps or {}) do
                        local ctrl = pair[1]
                        if ctrl and ctrl.OnChanged then
                            ctrl:OnChanged(evaluate)
                        end
                    end
                    evaluate()
                end

                return DepApi
            end

            return ContainerObj
        end

        local function createGroupbox(parentCol, title, iconKey)
            local Card = Instance.new("Frame")
            Card.Name = "Card_" .. tostring(title)
            Card.Size = UDim2.new(1, 0, 0, 0)
            Card.AutomaticSize = Enum.AutomaticSize.Y
            Card.BackgroundColor3 = Library.Theme.Card
            Card.BorderSizePixel = 0
            Card.Parent = parentCol
            makeCorner(Card, 11)
            local cStroke = makeStroke(Card, Library.Theme.Stroke, 1, 0.25)

            local Header = Instance.new("Frame")
            Header.Size = UDim2.new(1, 0, 0, 32)
            Header.BackgroundColor3 = Library.Theme.CardHeader
            Header.BorderSizePixel = 0
            Header.Parent = Card
            makeCorner(Header, 11)

            -- Square off bottom corners of header
            local HeaderBottomFix = Instance.new("Frame")
            HeaderBottomFix.Size = UDim2.new(1, 0, 0, 10)
            HeaderBottomFix.Position = UDim2.new(0, 0, 1, -10)
            HeaderBottomFix.BackgroundColor3 = Library.Theme.CardHeader
            HeaderBottomFix.BorderSizePixel = 0
            HeaderBottomFix.Parent = Header

            local HeaderSep = Instance.new("Frame")
            HeaderSep.Size = UDim2.new(1, 0, 0, 1)
            HeaderSep.Position = UDim2.new(0, 0, 1, -1)
            HeaderSep.BackgroundColor3 = Library.Theme.Stroke
            HeaderSep.BackgroundTransparency = 0.45
            HeaderSep.BorderSizePixel = 0
            HeaderSep.Parent = Header

            local IconBadge = Instance.new("TextLabel")
            IconBadge.Size = UDim2.new(0, 18, 0, 18)
            IconBadge.Position = UDim2.new(0, 11, 0.5, -9)
            IconBadge.BackgroundTransparency = 1
            IconBadge.Text = TabIcons[iconKey] or "◆"
            IconBadge.TextColor3 = Library.Theme.AccentGlow
            IconBadge.Font = Enum.Font.GothamBold
            IconBadge.TextSize = 12
            IconBadge.Parent = Header

            local TitleLbl = Instance.new("TextLabel")
            TitleLbl.Size = UDim2.new(1, -38, 1, 0)
            TitleLbl.Position = UDim2.new(0, 32, 0, 0)
            TitleLbl.BackgroundTransparency = 1
            TitleLbl.Text = tostring(title)
            TitleLbl.TextColor3 = Library.Theme.Text
            TitleLbl.Font = Enum.Font.GothamBold
            TitleLbl.TextSize = 12
            TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
            TitleLbl.Parent = Header

            local Body = Instance.new("Frame")
            Body.Name = "Body"
            Body.Size = UDim2.new(1, 0, 0, 0)
            Body.Position = UDim2.new(0, 0, 0, 32)
            Body.AutomaticSize = Enum.AutomaticSize.Y
            Body.BackgroundTransparency = 1
            Body.Parent = Card
            makePadding(Body, 12, 12, 10, 12)

            local BodyLayout = Instance.new("UIListLayout")
            BodyLayout.Padding = UDim.new(0, 7)
            BodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
            BodyLayout.Parent = Body

            registerTheme(function()
                Card.BackgroundColor3 = Library.Theme.Card
                cStroke.Color = Library.Theme.Stroke
                Header.BackgroundColor3 = Library.Theme.CardHeader
                HeaderBottomFix.BackgroundColor3 = Library.Theme.CardHeader
                HeaderSep.BackgroundColor3 = Library.Theme.Stroke
                IconBadge.TextColor3 = Library.Theme.AccentGlow
            end)

            return createContainerMethods(Body, false)
        end

        function TabObj:AddLeftGroupbox(title, iconKey)
            return createGroupbox(LeftCol, title, iconKey)
        end

        function TabObj:AddRightGroupbox(title, iconKey)
            return createGroupbox(RightCol, title, iconKey)
        end

        return TabObj
    end

    return WindowObj
end

-- =========================================================================
-- [ BUILT-IN THEME & CONFIG MANAGER (MATCHES NEW LUXURY UI) ]
-- =========================================================================

local ThemeManager = {
    Folder = "pastehub",
    Ignored = {},
}
function ThemeManager:SetLibrary(lib) self.Library = lib end
function ThemeManager:SetFolder(f) self.Folder = f end
function ThemeManager:ApplyToTab(tab)
    local box = tab:AddRightGroupbox("Luxury Themes", "paintbrush")
    local names = {}
    for k in pairs(ThemePresets) do table.insert(names, k) end
    table.sort(names)

    box:AddDropdown("LuxuryThemeSelect", {
        Text = "UI Color Scheme",
        Values = names,
        Default = "Obsidian Luxury (Indigo)",
        Callback = function(v)
            local p = ThemePresets[v]
            if p then
                for k, col in pairs(p) do
                    Library.Theme[k] = col
                end
                Library:RefreshTheme()
            end
        end
    })

    box:AddLabel("Custom Accent"):AddColorPicker("LuxuryCustomAccent", {
        Default = Library.Theme.Accent,
        Title = "Accent Color",
        Callback = function(c)
            Library.Theme.Accent = c
            Library:RefreshTheme()
        end
    })

    box:AddLabel("Custom Glow"):AddColorPicker("LuxuryCustomGlow", {
        Default = Library.Theme.AccentGlow,
        Title = "Glow Highlight",
        Callback = function(c)
            Library.Theme.AccentGlow = c
            Library:RefreshTheme()
        end
    })
end

local SaveManager = {
    Folder = "pastehub/bloxstrike",
    SubFolder = "pastehub",
    IgnoreIndexes = {},
}
function SaveManager:SetLibrary(lib) self.Library = lib end
function SaveManager:IgnoreThemeSettings() end
function SaveManager:SetIgnoreIndexes(list)
    for _, k in ipairs(list or {}) do self.IgnoreIndexes[k] = true end
end
function SaveManager:SetFolder(f) self.Folder = f end
function SaveManager:SetSubFolder(sf) self.SubFolder = sf end

function SaveManager:GetConfigPath(name)
    return self.Folder .. "/" .. tostring(name) .. ".json"
end

function SaveManager:Save(name)
    if not writefile or not name or name == "" then return end
    pcall(function()
        if makefolder then
            pcall(makefolder, "pastehub")
            pcall(makefolder, self.Folder)
        end
        local data = { toggles = {}, options = {} }
        for k, t in pairs(Toggles) do
            if not self.IgnoreIndexes[k] then
                data.toggles[k] = t.Value
            end
        end
        for k, o in pairs(Options) do
            if not self.IgnoreIndexes[k] then
                if typeof(o.Value) == "Color3" then
                    data.options[k] = { __color = true, R = o.Value.R, G = o.Value.G, B = o.Value.B }
                elseif type(o.Value) == "string" or type(o.Value) == "number" or type(o.Value) == "boolean" then
                    data.options[k] = o.Value
                end
            end
        end
        writefile(self:GetConfigPath(name), HttpService:JSONEncode(data))
    end)
end

function SaveManager:Load(name)
    if not readfile or not isfile or not name or name == "" then return end
    pcall(function()
        local path = self:GetConfigPath(name)
        if not isfile(path) then return end
        local data = HttpService:JSONDecode(readfile(path))
        if data.toggles then
            for k, v in pairs(data.toggles) do
                if Toggles[k] and not self.IgnoreIndexes[k] then
                    Toggles[k]:SetValue(v)
                end
            end
        end
        if data.options then
            for k, v in pairs(data.options) do
                if Options[k] and not self.IgnoreIndexes[k] then
                    if type(v) == "table" and v.__color then
                        Options[k]:SetValue(Color3.new(v.R, v.G, v.B))
                    else
                        Options[k]:SetValue(v)
                    end
                end
            end
        end
    end)
end

function SaveManager:RefreshConfigList()
    local list = {}
    pcall(function()
        if listfiles and isfolder and isfolder(self.Folder) then
            for _, file in ipairs(listfiles(self.Folder)) do
                local name = file:match("([^/\\]+)%.json$")
                if name and name ~= "autoload" then
                    table.insert(list, name)
                end
            end
        end
    end)
    if #list == 0 then table.insert(list, "default") end
    return list
end

function SaveManager:BuildConfigSection(tab)
    local cfgBox = tab:AddRightGroupbox("Configuration", "settings")
    cfgBox:AddInput("ConfigNameInput", { Text = "Config Name", Default = "default", Placeholder = "Enter config name..." })
    cfgBox:AddDropdown("ConfigListDropdown", { Text = "Saved Configs", Values = self:RefreshConfigList(), Default = 1 })

    cfgBox:AddButton("Save Config", function()
        local name = (Options.ConfigNameInput and Options.ConfigNameInput.Value ~= "" and Options.ConfigNameInput.Value)
            or (Options.ConfigListDropdown and Options.ConfigListDropdown.Value)
            or "default"
        self:Save(name)
        if Options.ConfigListDropdown then
            Options.ConfigListDropdown:SetValues(self:RefreshConfigList())
            Options.ConfigListDropdown:SetValue(name)
        end
    end)

    cfgBox:AddButton("Load Config", function()
        local name = (Options.ConfigListDropdown and Options.ConfigListDropdown.Value)
            or (Options.ConfigNameInput and Options.ConfigNameInput.Value)
            or "default"
        self:Load(name)
    end)

    cfgBox:AddButton("Set as Autoload", function()
        if writefile then
            pcall(function()
                if makefolder then
                    pcall(makefolder, "pastehub")
                    pcall(makefolder, self.Folder)
                end
                local name = (Options.ConfigListDropdown and Options.ConfigListDropdown.Value) or "default"
                writefile(self.Folder .. "/autoload.txt", name)
            end)
        end
    end)
end

function SaveManager:LoadAutoloadConfig()
    pcall(function()
        if isfile and readfile and isfile(self.Folder .. "/autoload.txt") then
            local name = readfile(self.Folder .. "/autoload.txt"):gsub("%s+", "")
            if name ~= "" then
                self:Load(name)
            end
        end
    end)
end

local Window = Library:CreateWindow({
    Title = 'PASTEHUB',
    Center = true,
    AutoShow = true,
    Size = UDim2.new(0, 760, 0, 540)
})

local Tabs = {
    Combat = Window:AddTab('Combat', 'swords'),
    Weapons = Window:AddTab('Weapons', 'crosshair'),
    Visuals = Window:AddTab('Visuals', 'eye'),
    World = Window:AddTab('World', 'globe'),
    Misc = Window:AddTab('Misc', 'activity'),
    SkinChanger = Window:AddTab('SkinChanger', 'paintbrush'),
    Settings = Window:AddTab('Settings', 'settings'),
}


-- =========================================================================
-- [ SETTINGS TAB ]
-- =========================================================================

local SettingsGroup = Tabs.Settings:AddLeftGroupbox("Interface Settings", "settings")

SettingsGroup:AddLabel("Menu Keybind"):AddKeyPicker("MenuKeybind", {
    Text = "MenuKeybind",
    Default = "RightShift",
    Mode = "Toggle",
    Callback = function(v) Library:Toggle() end
})

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if not gameProcessed then
        local keybind = Options.MenuKeybind
        if keybind then
            local currentVal = keybind.Value
            local isCtrlKey = (currentVal == "LeftControl" or currentVal == "RightControl" or currentVal == "LCtrl" or currentVal == "RCtrl")
            if isCtrlKey then
                local keyCode = input.KeyCode
                if (currentVal == "LeftControl" or currentVal == "LCtrl") and keyCode == Enum.KeyCode.LeftControl then
                    Library:Toggle()
                elseif (currentVal == "RightControl" or currentVal == "RCtrl") and keyCode == Enum.KeyCode.RightControl then
                    Library:Toggle()
                end
            end
        end
    end
end)

-- =========================================================================
-- [ MISC TAB - MOVEMENT ]
-- =========================================================================

local MiscBox = Tabs.Misc:AddLeftGroupbox("Movement", "activity")

MiscBox:AddToggle("AutoBhop", { Text = "Auto Bhop", Default = false })
MiscBox:AddSlider("BhopSpeed", { Text = "Bhop Speed", Default = 18, Min = 5, Max = 30, Rounding = 1, Suffix = "spd" })
MiscBox:AddToggle("NoFallDamage", { Text = "No Fall Damage", Default = false })

RunService.Heartbeat:Connect(function()
    pcall(function()
        local Character = LP.Character
        if not Character then return end
        local RootPart = Character:FindFirstChild("HumanoidRootPart")
        local Humanoid = Character:FindFirstChild("Humanoid")
        if not RootPart or not Humanoid then return end

        if Toggles.AutoBhop and Toggles.AutoBhop.Value then
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
                local RayParams = RaycastParams.new()
                RayParams.FilterDescendantsInstances = {Character}
                RayParams.FilterType = Enum.RaycastFilterType.Exclude
                local GroundCheck = Workspace:Raycast(RootPart.Position, Vector3.new(0, -4, 0), RayParams)
                if GroundCheck then Humanoid.Jump = true end
            end
            local Success, Result = pcall(function() return GetMoveDirection() end)
            if Success and Result.Magnitude > 0 then
                local currentBhopSpeed = math.clamp(Options.BhopSpeed and Options.BhopSpeed.Value or 18, 5, 30)
                local Direction = Result * currentBhopSpeed
                local Velocity = RootPart.AssemblyLinearVelocity
                local NewX = Velocity.X + (Direction.X - Velocity.X) * 0.2
                local NewZ = Velocity.Z + (Direction.Z - Velocity.Z) * 0.2
                RootPart.AssemblyLinearVelocity = Vector3.new(NewX, Velocity.Y, NewZ)
            end
        end
    end)
end)

RunService.Heartbeat:Connect(function()
    pcall(function()
        if Toggles.NoFallDamage and Toggles.NoFallDamage.Value then
            local character = LP.Character
            if character then
                local humanoid = character:FindFirstChildOfClass("Humanoid")
                if humanoid then
                    pcall(function()
                        humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                        humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                    end)
                end
            end
        end
    end)
end)

-- =========================================================================
-- [ WORLD TAB SETUP ]
-- =========================================================================

local WorldBox = Tabs.World:AddLeftGroupbox("World", "globe")
local WeaponVisualBox = Tabs.World:AddRightGroupbox("Weapon Visual", "activity")

-- =========================================================================
-- [ WEAPON VISUAL - TRACERS ]
-- =========================================================================

WeaponVisualBox:AddToggle("BulletTracers", {
    Text = "Bullet Tracers",
    Default = false,
}):AddColorPicker("BulletTracersColor", {
    Default = Color3.fromRGB(0, 170, 255),
    Title = "Tracer Color",
})

WeaponVisualBox:AddDropdown("TracerStyle", {
    Text = "Tracer Style",
    Values = {"Block", "Cylinder (Obelius)"},
    Default = "Block",
})

WeaponVisualBox:AddToggle("TracerRainbow", {
    Text = "Tracer Rainbow Mode",
    Default = false,
})

WeaponVisualBox:AddSlider("TracerTime", {
    Text = "Tracer Time",
    Default = 2,
    Min = 0.1,
    Max = 10,
    Rounding = 1,
    Suffix = "s"
})

WeaponVisualBox:AddToggle("BulletImpacts", {
    Text = "Bullet Impacts",
    Default = false,
}):AddColorPicker("BulletImpactsColor", {
    Default = Color3.fromRGB(255, 0, 0),
    Title = "Impact Color",
})

-- =========================================================================
-- [ GRENADE ESP - TRACERS ONLY (NO WARNING BOX) ]
-- =========================================================================

local GrenadeVisualBox = Tabs.Visuals:AddRightGroupbox("Grenade ESP", "activity")

GrenadeVisualBox:AddToggle("GrenadeTracers", {
    Text = "Grenade Tracers",
    Default = false,
}):AddColorPicker("GrenadeTracerColor", {
    Default = Color3.fromRGB(255, 100, 0),
    Title = "Tracer Color",
})

GrenadeVisualBox:AddToggle("MolotovZoneESP", {
    Text = "Molotov Zone ESP",
    Default = false,
}):AddColorPicker("GrenadeZoneColor", {
    Default = Color3.fromRGB(255, 60, 0),
    Title = "Zone Color",
})

GrenadeVisualBox:AddToggle("SmokeZoneESP", {
    Text = "Smoke Zone ESP",
    Default = false,
}):AddColorPicker("SmokeZoneColor", {
    Default = Color3.fromRGB(180, 180, 180),
    Title = "Smoke Color",
})

-- =========================================================================
-- [ CUSTOM HANDS ]
-- =========================================================================

local CustomHandsBox = Tabs.World:AddRightGroupbox("Custom Hands Postition", "crosshair")

CustomHandsBox:AddToggle("CustomHandsEnabled", { Text = "Enable", Default = false })
CustomHandsBox:AddSlider("HandsX", { Text = "X", Default = 0.2, Min = -2, Max = 2, Rounding = 3, Suffix = "studs" })
CustomHandsBox:AddSlider("HandsY", { Text = "Y", Default = -0.155, Min = -2, Max = 2, Rounding = 3, Suffix = "studs" })
CustomHandsBox:AddSlider("HandsZ", { Text = "Z", Default = 0.075, Min = -2, Max = 2, Rounding = 3, Suffix = "studs" })

RunService.RenderStepped:Connect(function()
    pcall(function()
        if not Toggles.CustomHandsEnabled or not Toggles.CustomHandsEnabled.Value then return end
        local xOffset = Options.HandsX and Options.HandsX.Value or 0.2
        local yOffset = Options.HandsY and Options.HandsY.Value or -0.155
        local zOffset = Options.HandsZ and Options.HandsZ.Value or 0.075
        for _, child in ipairs(Camera:GetChildren()) do
            if child:IsA("Model") then
                local statsFolder = child:FindFirstChild("Stats")
                if statsFolder then
                    local defaultVal = statsFolder:FindFirstChild("Default")
                    if defaultVal and defaultVal:IsA("Vector3Value") then
                        defaultVal.Value = Vector3.new(xOffset, yOffset, zOffset)
                    end
                end
            end
        end
    end)
end)

-- =========================================================================
-- [ WEAPON CHAMS ]
-- =========================================================================

local WeaponChamsBox = Tabs.World:AddRightGroupbox("Weapon Chams", "eye")

WeaponChamsBox:AddToggle("WeaponChamsEnabled", {
    Text = "Enable Weapon Chams",
    Default = false,
}):AddColorPicker("WeaponChamsColor", {
    Default = Color3.fromRGB(0, 150, 255),
    Title = "Chams Color",
})

WeaponChamsBox:AddDropdown("WeaponChamsMode", {
    Text = "Chams Material/Type",
    Values = {"Glass", "ForceField", "Metal", "Highlight", "Neon"},
    Default = "Glass",
})

WeaponChamsBox:AddSlider("GlassTransparency", { Text = "Glass Transparency", Default = 0.4, Min = 0, Max = 1, Rounding = 2 })
WeaponChamsBox:AddSlider("MetalReflectance", { Text = "Metal Reflectance", Default = 1.0, Min = 0, Max = 1, Rounding = 1 })

local activeNeonHighlights = {}

RunService.RenderStepped:Connect(function()
    pcall(function()
        local chamsEnabled = Toggles.WeaponChamsEnabled and Toggles.WeaponChamsEnabled.Value
        local chamsMode = Options.WeaponChamsMode and Options.WeaponChamsMode.Value or "Glass"
        local chamsColor = Options.WeaponChamsColor and Options.WeaponChamsColor.Value or Color3.fromRGB(0, 150, 255)

        local weaponModel = nil
        for _, child in ipairs(Camera:GetChildren()) do
            if child:IsA("Model") and child.Name ~= "Viewmodel" and not child.Name:lower():find("light") then
                local w = child:FindFirstChild("Weapon") or child
                if w:IsA("Model") and w.Name ~= "Viewmodel" and not w.Name:lower():find("light") then
                    weaponModel = w
                    break
                end
            end
        end

        if not chamsEnabled or not weaponModel then
            for _, h in pairs(activeNeonHighlights) do
                if h and h.Parent then h:Destroy() end
            end
            activeNeonHighlights = {}
            if not chamsEnabled or not weaponModel then return end
        end

        local currentNeonParts = {}

        for _, part in ipairs(weaponModel:GetDescendants()) do
            if part:IsA("BasePart") and part.Name ~= "Hitbox" and part.Name ~= "HumanoidRootPart" then
                if part.Name == "ViewmodelLight" or part:FindFirstAncestor("ViewmodelLight") or part:FindFirstAncestor("Viewmodel") then
                    continue
                end
                pcall(function()
                    if chamsMode == "Highlight" then
                        currentNeonParts[part] = true
                        local h = part:FindFirstChild("WeaponChamsHighlight")
                        if not h then
                            h = Instance.new("Highlight")
                            h.Name = "WeaponChamsHighlight"
                            h.Adornee = part
                            h.Parent = part
                            h.FillTransparency = 0
                            h.OutlineTransparency = 1
                            h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                            table.insert(activeNeonHighlights, h)
                        end
                        h.FillColor = chamsColor
                    else
                        local h = part:FindFirstChild("WeaponChamsHighlight")
                        if h then h:Destroy() end
                        if chamsMode ~= "Neon" then
                            for _, v in ipairs(part:GetChildren()) do
                                if v:IsA("SurfaceAppearance") or v:IsA("Texture") or v:IsA("Decal") then v:Destroy() end
                            end
                        end
                        if chamsMode == "Glass" then
                            part.Material = Enum.Material.Glass
                            part.Color = chamsColor
                            part.Transparency = Options.GlassTransparency and Options.GlassTransparency.Value or 0.4
                        elseif chamsMode == "ForceField" then
                            part.Material = Enum.Material.ForceField
                            part.Color = chamsColor
                            part.Transparency = 0
                        elseif chamsMode == "Metal" then
                            part.Material = Enum.Material.Metal
                            part.Color = chamsColor
                            part.Reflectance = Options.MetalReflectance and Options.MetalReflectance.Value or 1.0
                            part.Transparency = 0
                        elseif chamsMode == "Neon" then
                            part.Material = Enum.Material.Neon
                            part.Color = chamsColor
                            part.Transparency = 0
                            for _, v in ipairs(part:GetChildren()) do
                                if v:IsA("SurfaceAppearance") or v:IsA("Texture") or v:IsA("Decal") then v:Destroy() end
                            end
                        end
                    end
                end)
            end
        end

        if chamsMode == "Highlight" then
            for i = #activeNeonHighlights, 1, -1 do
                local h = activeNeonHighlights[i]
                if not h or not h.Parent or not currentNeonParts[h.Adornee] then
                    if h then h:Destroy() end
                    table.remove(activeNeonHighlights, i)
                end
            end
        end
    end)
end)

-- =========================================================================
-- [ COMBAT TAB - MEMESENSE MODE ]
-- =========================================================================

local CubeCombatBox = Tabs.Combat:AddLeftGroupbox("Memesense mode", "crosshair")

CubeCombatBox:AddToggle("MemesenseMainToggle", {
    Text = "Memesense Mode",
    Default = false,
}):AddKeyPicker("MemesenseKeybind", {
    Text = "Memesense Mode Key",
    Default = "None",
    Mode = "Toggle",
})

local MemesenseDepBox = CubeCombatBox:AddDependencyBox()

MemesenseDepBox:AddToggle("CubeAimbotEnabled", { Text = "Enable Cube Smart Aimbot", Default = false })
MemesenseDepBox:AddToggle("CubeVisibleCheck", { Text = "Enable Visible Check", Default = false })

MemesenseDepBox:AddDropdown("CubeHitPart", {
    Text = "Target Hit Selection",
    Values = {"Head", "HumanoidRootPart", "UpperTorso", "LowerTorso"},
    Default = "Head",
})

MemesenseDepBox:AddDivider()

MemesenseDepBox:AddToggle("CubeTriggerbot", { Text = "Enable Triggerbot", Default = false })
MemesenseDepBox:AddSlider("CubeTriggerbotDelay", { Text = "Triggerbot Delay", Default = 0.01, Min = 0, Max = 1, Rounding = 3 })

MemesenseDepBox:AddDivider()

MemesenseDepBox:AddToggle("BulletImpactV1Enabled", {
    Text = "Cube Checker",
    Default = false,
}):AddColorPicker("BulletImpactV1Color", {
    Default = Color3.fromRGB(255, 0, 0),
    Title = "Cube Checker Color",
})

MemesenseDepBox:AddToggle("BulletImpactV1Rainbow", {
    Text = "Cube Checker Rainbow Mode",
    Default = false,
})

MemesenseDepBox:AddSlider("BulletImpactV1Size", {
    Text = "Impact Size",
    Default = 1.5,
    Min = 0.5,
    Max = 4,
    Rounding = 1,
    Suffix = "studs"
})

MemesenseDepBox:AddSlider("BulletImpactV1Dist", {
    Text = "Max Ray Distance",
    Default = 20,
    Min = 1,
    Max = 50,
    Rounding = 0,
    Suffix = "m"
})

MemesenseDepBox:AddDivider()

MemesenseDepBox:AddToggle("ShowTargetPlayer", { Text = "Show Target Player", Default = false })

MemesenseDepBox:AddDropdown("ShowTargetMode", {
    Text = "Target Display Mode",
    Values = {"Line", "Crosshair"},
    Default = "Crosshair",
})

MemesenseDepBox:AddLabel("Line Color"):AddColorPicker("ShowTargetLineColor", {
    Default = Color3.fromRGB(0, 255, 255),
    Title = "Line Color",
})

MemesenseDepBox:AddLabel("Crosshair Color"):AddColorPicker("ShowTargetCrosshairColor", {
    Default = Color3.fromRGB(0, 255, 255),
    Title = "Crosshair Color",
})

CubeCombatBox:AddToggle("ShowPenetration", { Text = "Show Penetration", Default = false })

-- =========================================================================
-- [ PENETRATION VISUALIZER ]
-- =========================================================================

task.spawn(function()
    local PenText = Drawing.new("Text")
    PenText.Visible = false
    PenText.Center = true
    PenText.Size = 18
    PenText.Font = 2
    PenText.Color = Color3.fromRGB(0, 255, 0)
    PenText.Outline = true

    local penParams = RaycastParams.new()
    penParams.FilterType = Enum.RaycastFilterType.Exclude
    penParams.CollisionGroup = "Bullet"

    RunService.RenderStepped:Connect(function()
        local show = Toggles.ShowPenetration and Toggles.ShowPenetration.Value
        local cam = Workspace.CurrentCamera
        if show and cam then
            PenText.Position = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2 - 70)
            local ignore = {LP.Character, cam, Workspace:FindFirstChild("BacktrackChams")}
            penParams.FilterDescendantsInstances = ignore
            local res = Workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * 1000, penParams)
            if res then
                local stats = GetPenetrationStats(cam.CFrame.Position, cam.CFrame.LookVector, 4, {LP.Character, cam}, nil)
                if stats.Success then
                    PenText.Visible = true
                    PenText.Text = string.format("WALLBANG: YES\n(%.1f studs)", stats.TotalThickness or 0)
                    PenText.Color = Color3.fromRGB(0, 255, 0)
                else
                    PenText.Visible = true
                    PenText.Text = "WALLBANG: NO"
                    PenText.Color = Color3.fromRGB(255, 0, 0)
                end
            else
                PenText.Visible = false
            end
        else
            PenText.Visible = false
        end
    end)
end)

MemesenseDepBox:SetupDependencies({ {Toggles.MemesenseMainToggle, true} })

-- =========================================================================
-- [ HIT SOUND ]
-- =========================================================================

local HitSoundBox = Tabs.World:AddLeftGroupbox("Hit Sound", "volume-2")

HitSoundBox:AddToggle("HitSoundEnabled", { Text = "Enable Hit Sound", Default = false })
HitSoundBox:AddToggle("CustomHitSoundToggle", { Text = "Enable Custom Hit Sound", Default = false })
HitSoundBox:AddSlider("HitSoundVolume", { Text = "Hit Sound Volume", Default = 1, Min = 0.1, Max = 5, Rounding = 1, Suffix = "x" })

local HitSoundPresets = {
    ["Neverlose"] = "rbxassetid://139452805868562",
    ["Skeet"] = "rbxassetid://83717596220569",
    ["Bell"] = "rbxassetid://96481309571950",
    ["Bell2"] = "rbxassetid://124010691633262",
    ["Bubble"] = "rbxassetid://104824514322839",
    ["Rust"] = "rbxassetid://1255040462",
    ["Agro1"] = "rbxassetid://132463144859699",
    ["Agro2"] = "rbxassetid://102651850556408",
    ["Coins"] = "rbxassetid://5613553529",
    ["Schaater"] = "rbxassetid://17405655409",
    ["Pick"] = "rbxassetid://8616930816"
}

HitSoundBox:AddDropdown("HitSoundPreset", {
    Text = "Hit Sound Preset",
    Values = {"Neverlose", "Skeet", "Bell", "Bell2", "Bubble", "Rust", "Agro1", "Agro2", "Coins", "Schaater", "Pick"},
    Default = "Neverlose",
})

HitSoundBox:AddInput("CustomHitSoundID", {
    Text = "Custom Sound ID",
    Default = "",
    Placeholder = "Clean ID or rbxassetid://...",
})

local function PlayHitSound()
    pcall(function()
        if not Toggles.HitSoundEnabled.Value then return end
        local soundId = ""
        if Toggles.CustomHitSoundToggle and Toggles.CustomHitSoundToggle.Value then
            local customInput = Options.CustomHitSoundID and Options.CustomHitSoundID.Value
            if customInput and customInput ~= "" then
                if not customInput:find("rbxassetid://") then
                    local cleanId = customInput:gsub("%D", "")
                    if cleanId ~= "" then soundId = "rbxassetid://" .. cleanId end
                else
                    soundId = customInput
                end
            end
        end
        if soundId == "" then
            soundId = HitSoundPresets[Options.HitSoundPreset.Value] or "rbxassetid://139452805868562"
        end
        local sound = Instance.new("Sound")
        sound.SoundId = soundId
        sound.Volume = Options.HitSoundVolume and Options.HitSoundVolume.Value or 1
        sound.Parent = SoundService
        sound:Play()
        task.spawn(function()
            sound.Ended:Wait()
            sound:Destroy()
        end)
    end)
end

-- =========================================================================
-- [ CUSTOM CAMERA ]
-- =========================================================================

local CustomCameraBox = Tabs.World:AddRightGroupbox("Custom Camera", "video")

CustomCameraBox:AddToggle("CustomFovToggle", {
    Text = "Custom FOV",
    Default = false,
}):AddKeyPicker("CustomFovKey", { Text = "Custom FOV Key", Default = "One", Mode = "Always" })

CustomCameraBox:AddSlider("FovAmount", { Text = "FOV Amount", Default = 90, Min = 70, Max = 120, Rounding = 0, Suffix = "deg" })

CustomCameraBox:AddToggle("ThirdPerson", {
    Text = "Third Person Camera",
    Default = false,
    Callback = function(Value)
        if Value then
            LP.CameraMode = Enum.CameraMode.Classic
            LP.CameraMaxZoomDistance = Options.ThirdPersonDist and Options.ThirdPersonDist.Value or 10
            LP.CameraMinZoomDistance = Options.ThirdPersonDist and Options.ThirdPersonDist.Value or 10
        else
            LP.CameraMode = Enum.CameraMode.LockFirstPerson
            LP.CameraMaxZoomDistance = 0.5
            LP.CameraMinZoomDistance = 0.5
        end
    end
})

CustomCameraBox:AddSlider("ThirdPersonDist", {
    Text = "Third Person Distance",
    Default = 10,
    Min = 5,
    Max = 50,
    Rounding = 1,
    Suffix = "studs",
    Callback = function(Value)
        if Toggles.ThirdPerson and Toggles.ThirdPerson.Value then
            LP.CameraMaxZoomDistance = Value
            LP.CameraMinZoomDistance = Value
        end
    end
})

-- =========================================================================
-- [ CUSTOM SCOPE ]
-- =========================================================================

local CustomScopeBox = Tabs.World:AddRightGroupbox("Custom Scope", "crosshair")

CustomScopeBox:AddToggle("CustomScopeFov", { Text = "Custom Scope FOV", Default = false })
CustomScopeBox:AddSlider("ScopeFovValue", { Text = "Scope FOV", Default = 70, Min = 10, Max = 100, Rounding = 1, Suffix = "deg" })
CustomScopeBox:AddToggle("RemoveScope", { Text = "Remove Scope", Default = false })
CustomScopeBox:AddDivider()

CustomScopeBox:AddToggle("CustomScopeCrosshair", {
    Text = "Scope Crosshair",
    Default = false,
}):AddColorPicker("ScopeCrosshairColor", { Default = Color3.fromRGB(255, 255, 255), Title = "Crosshair Color" })

CustomScopeBox:AddSlider("ScopeCrosshairThickness", { Text = "Crosshair Thickness", Default = 2, Min = 1, Max = 10, Rounding = 1, Suffix = "px" })
CustomScopeBox:AddSlider("ScopeCrosshairLengthLR", { Text = "Left & Right Length", Default = 150, Min = 0, Max = 1000, Rounding = 0, Suffix = "px" })
CustomScopeBox:AddSlider("ScopeCrosshairLengthTB", { Text = "Top & Bottom Length", Default = 100, Min = 0, Max = 1000, Rounding = 0, Suffix = "px" })

-- =========================================================================
-- [ HITMARKER ]
-- =========================================================================

local HitMarkerBox = Tabs.World:AddLeftGroupbox("HitMarker", "crosshair")

HitMarkerBox:AddToggle("HitMarkerEnabled", {
    Text = "Enable HitMarker",
    Default = false,
}):AddColorPicker("HitMarkerColor", { Default = Color3.fromRGB(255, 255, 255), Title = "HitMarker Color" })

HitMarkerBox:AddToggle("HitMarkerRainbow", { Text = "Rainbow Mode", Default = false })
HitMarkerBox:AddSlider("HitMarkerDuration", { Text = "Display Duration", Default = 2, Min = 0.5, Max = 5, Rounding = 1, Suffix = "s" })
HitMarkerBox:AddSlider("HitMarkerSpinSpeed", { Text = "Spin Speed", Default = 720, Min = 0, Max = 1440, Rounding = 0, Suffix = "deg/s" })
HitMarkerBox:AddSlider("HitMarkerSize", { Text = "Size", Default = 25, Min = 5, Max = 50, Rounding = 0, Suffix = "px" })
HitMarkerBox:AddSlider("HitMarkerThickness", { Text = "Thickness", Default = 2, Min = 1, Max = 6, Rounding = 1, Suffix = "px" })

local TriggerHitMarkerEvent = nil

task.spawn(function()
    local activeHitMarkers = {}

    TriggerHitMarkerEvent = function(hitPos)
        if not Toggles.HitMarkerEnabled or not Toggles.HitMarkerEnabled.Value then return end
        local dur = Options.HitMarkerDuration and Options.HitMarkerDuration.Value or 2
        local thick = Options.HitMarkerThickness and Options.HitMarkerThickness.Value or 2
        local lines = {}
        for i = 1, 4 do
            local line = Drawing.new("Line")
            line.Thickness = thick
            line.Transparency = 1
            line.Visible = false
            lines[i] = line
        end
        table.insert(activeHitMarkers, {
            lines = lines,
            worldPos = hitPos,
            spawnTick = tick(),
            expireTick = tick() + dur
        })
    end

    RunService.RenderStepped:Connect(function()
        pcall(function()
            local currentTick = tick()
            local enabled = Toggles.HitMarkerEnabled and Toggles.HitMarkerEnabled.Value
            local col = Options.HitMarkerColor and Options.HitMarkerColor.Value or Color3.fromRGB(255, 255, 255)
            if Toggles.HitMarkerRainbow and Toggles.HitMarkerRainbow.Value then
                col = Color3.fromHSV((currentTick % 5) / 5, 1, 1)
            end
            local baseSize = Options.HitMarkerSize and Options.HitMarkerSize.Value or 25
            local spinSpeed = Options.HitMarkerSpinSpeed and Options.HitMarkerSpinSpeed.Value or 720
            local pulseFactor = 1 + 0.35 * math.sin(currentTick * math.pi)
            local currentSize = baseSize * pulseFactor
            local gap = 6 * pulseFactor

            for i = #activeHitMarkers, 1, -1 do
                local data = activeHitMarkers[i]
                if not enabled or currentTick > data.expireTick then
                    for _, line in ipairs(data.lines) do pcall(function() line:Remove() end) end
                    table.remove(activeHitMarkers, i)
                else
                    local screenPos, onScreen = Camera:WorldToViewportPoint(data.worldPos)
                    if onScreen then
                        local center = Vector2.new(screenPos.X, screenPos.Y)
                        local lifetime = currentTick - data.spawnTick
                        local currentAngle = math.rad((lifetime * spinSpeed) % 360)
                        local baseAngles = {0, 90, 180, 270}
                        for j = 1, 4 do
                            local line = data.lines[j]
                            line.Color = col
                            line.Thickness = Options.HitMarkerThickness and Options.HitMarkerThickness.Value or 2
                            local totalAngle = currentAngle + math.rad(baseAngles[j])
                            local cosA = math.cos(totalAngle)
                            local sinA = math.sin(totalAngle)
                            line.From = center + Vector2.new(cosA * gap, sinA * gap)
                            line.To = center + Vector2.new(cosA * (gap + currentSize), sinA * (gap + currentSize))
                            line.Visible = true
                        end
                    else
                        for _, line in ipairs(data.lines) do line.Visible = false end
                    end
                end
            end
        end)
    end)
end)

-- =========================================================================
-- [ SCOPE CROSSHAIR GUI ]
-- =========================================================================

task.spawn(function()
    local CoreGui = game:GetService("CoreGui")
    local crosshairGui = Instance.new("ScreenGui")
    crosshairGui.Name = "BloxStrike_GdcScopeCrosshair"
    crosshairGui.ResetOnSpawn = false
    pcall(function() crosshairGui.Parent = CoreGui end)

    local container = Instance.new("Frame", crosshairGui)
    container.BackgroundTransparency = 1
    container.AnchorPoint = Vector2.new(0.5, 0.5)
    container.Position = UDim2.new(0.5, 0, 0.5, 0)
    container.Size = UDim2.new(0, 0, 0, 0)

    local leftLine = Instance.new("Frame", container)
    leftLine.AnchorPoint = Vector2.new(1, 0.5)
    leftLine.BorderSizePixel = 0

    local rightLine = Instance.new("Frame", container)
    rightLine.AnchorPoint = Vector2.new(0, 0.5)
    rightLine.BorderSizePixel = 0

    local topLine = Instance.new("Frame", container)
    topLine.AnchorPoint = Vector2.new(0.5, 1)
    topLine.BorderSizePixel = 0

    local bottomLine = Instance.new("Frame", container)
    bottomLine.AnchorPoint = Vector2.new(0.5, 0)
    bottomLine.BorderSizePixel = 0

    RunService.RenderStepped:Connect(function()
        pcall(function()
            local isScoped = false
            local playerGui = LP:FindFirstChild("PlayerGui")
            if playerGui then
                local s, scope = pcall(function() return playerGui.MainGui.Gameplay.Middle.SniperScope end)
                if s and scope and scope.Visible then isScoped = true end
            end
            local enabled = Toggles.CustomScopeCrosshair and Toggles.CustomScopeCrosshair.Value and isScoped
            container.Visible = enabled
            if enabled then
                local col = Options.ScopeCrosshairColor and Options.ScopeCrosshairColor.Value or Color3.fromRGB(255, 255, 255)
                leftLine.BackgroundColor3 = col
                rightLine.BackgroundColor3 = col
                topLine.BackgroundColor3 = col
                bottomLine.BackgroundColor3 = col
                local t = Options.ScopeCrosshairThickness and Options.ScopeCrosshairThickness.Value or 2
                local lenLR = Options.ScopeCrosshairLengthLR and Options.ScopeCrosshairLengthLR.Value or 150
                local lenTB = Options.ScopeCrosshairLengthTB and Options.ScopeCrosshairLengthTB.Value or 100
                leftLine.Size = UDim2.new(0, lenLR, 0, t)
                leftLine.Position = UDim2.new(0, 0, 0, 0)
                rightLine.Size = UDim2.new(0, lenLR, 0, t)
                rightLine.Position = UDim2.new(0, 0, 0, 0)
                topLine.Size = UDim2.new(0, t, 0, lenTB)
                topLine.Position = UDim2.new(0, 0, 0, 0)
                bottomLine.Size = UDim2.new(0, t, 0, lenTB)
                bottomLine.Position = UDim2.new(0, 0, 0, 0)
            end
        end)
    end)
end)

-- =========================================================================
-- [ REMOVE SCOPE ]
-- =========================================================================

task.spawn(function()
    local CachedSniperScope = nil
    RunService.RenderStepped:Connect(function()
        if CachedSniperScope and not CachedSniperScope.Parent then CachedSniperScope = nil end
        if not CachedSniperScope then
            local playerGui = LP:FindFirstChild("PlayerGui")
            if playerGui then
                local s, scope = pcall(function() return playerGui.MainGui.Gameplay.Middle.SniperScope end)
                if s and scope then CachedSniperScope = scope end
            end
        end
        local scopeFrame = CachedSniperScope
        if not Toggles.RemoveScope or not Toggles.RemoveScope.Value then
            if scopeFrame then
                if scopeFrame.Size ~= UDim2.new(1, 0, 1, 0) then scopeFrame.Size = UDim2.new(1, 0, 1, 0) end
            end
            return
        end
        if scopeFrame then
            if scopeFrame.Visible == true then
                scopeFrame.Size = UDim2.new(0, 0, 0, 0)
            else
                if scopeFrame.Size ~= UDim2.new(1, 0, 1, 0) then scopeFrame.Size = UDim2.new(1, 0, 1, 0) end
            end
        end
    end)
end)

-- =========================================================================
-- [ CUSTOM SCOPE FOV ]
-- =========================================================================

task.spawn(function()
    RunService.RenderStepped:Connect(function()
        pcall(function()
            if Toggles.CustomScopeFov and Toggles.CustomScopeFov.Value then
                local cam = Workspace.CurrentCamera
                if cam then
                    local playerGui = LP:FindFirstChild("PlayerGui")
                    if playerGui then
                        local scope = playerGui:FindFirstChild("MainGui") and
                            playerGui.MainGui:FindFirstChild("Gameplay") and
                            playerGui.MainGui.Gameplay:FindFirstChild("Middle") and
                            playerGui.MainGui.Gameplay.Middle:FindFirstChild("SniperScope")
                        if scope and scope.Visible and Options.ScopeFovValue then
                            cam.FieldOfView = Options.ScopeFovValue.Value
                        end
                    end
                end
            end
        end)
    end)
end)

-- =========================================================================
-- [ METATABLE HOOK FOR THIRD PERSON ]
-- =========================================================================

task.spawn(function()
    if getrawmetatable and setreadonly then
        local mt = getrawmetatable(game)
        local oldNewIndex = mt.__newindex
        setreadonly(mt, false)
        mt.__newindex = newcclosure(function(self, key, value)
            if self == LP and Toggles.ThirdPerson and Toggles.ThirdPerson.Value then
                if key == "CameraMode" then
                    return oldNewIndex(self, key, Enum.CameraMode.Classic)
                elseif key == "CameraMaxZoomDistance" then
                    return oldNewIndex(self, key, Options.ThirdPersonDist and Options.ThirdPersonDist.Value or 10)
                elseif key == "CameraMinZoomDistance" then
                    return oldNewIndex(self, key, Options.ThirdPersonDist and Options.ThirdPersonDist.Value or 10)
                end
            end
            return oldNewIndex(self, key, value)
        end)
        setreadonly(mt, true)
    end
end)

RunService.RenderStepped:Connect(function()
    pcall(function()
        if Toggles.CustomFovToggle and Toggles.CustomFovToggle.Value then
            local keypicker = Options.CustomFovKey
            local active = true
            if keypicker and keypicker.Value ~= "Always" and keypicker.Value ~= "One" then
                active = keypicker:GetState()
            end
            if active then
                local cam = Workspace.CurrentCamera
                if cam then cam.FieldOfView = Options.FovAmount.Value or 90 end
            end
        end
        if Toggles.ThirdPerson and Toggles.ThirdPerson.Value then
            local clampedDist = math.clamp(Options.ThirdPersonDist and Options.ThirdPersonDist.Value or 10, 5, 50)
            LP.CameraMode = Enum.CameraMode.Classic
            LP.CameraMaxZoomDistance = clampedDist
            LP.CameraMinZoomDistance = clampedDist
        end
    end)
end)

-- =========================================================================
-- [ SKYBOX SYSTEM ]
-- =========================================================================

local skyboxtable = {
    ["Night"] = {
        SkyboxBk = "rbxassetid://1514717643", SkyboxDn = "rbxassetid://1514716936",
        SkyboxFt = "rbxassetid://1514715910", SkyboxLf = "rbxassetid://1514714945",
        SkyboxRt = "rbxassetid://1514714011", SkyboxUp = "rbxassetid://1514713374"
    },
    ["Ocean Sunset"] = {
        SkyboxBk = "rbxassetid://17525686840", SkyboxDn = "rbxassetid://17525678473",
        SkyboxFt = "rbxassetid://17525684686", SkyboxLf = "rbxassetid://17525680663",
        SkyboxRt = "rbxassetid://17525682665", SkyboxUp = "rbxassetid://17525674545"
    },
    ["My Summer Car"] = {
        SkyboxBk = "rbxassetid://16648590964", SkyboxDn = "rbxassetid://16648617436",
        SkyboxFt = "rbxassetid://16648595424", SkyboxLf = "rbxassetid://16648566370",
        SkyboxRt = "rbxassetid://16648577071", SkyboxUp = "rbxassetid://16648598180"
    },
    ["Standard"] = {
        SkyboxBk = "http://www.roblox.com/asset/?id=91458024",
        SkyboxDn = "http://www.roblox.com/asset/?id=91457980",
        SkyboxFt = "http://www.roblox.com/asset/?id=91458024",
        SkyboxLf = "http://www.roblox.com/asset/?id=91458024",
        SkyboxRt = "http://www.roblox.com/asset/?id=91458024",
        SkyboxUp = "http://www.roblox.com/asset/?id=91458002"
    },
    ["Minecraft"] = {
        SkyboxBk = "http://www.roblox.com/asset/?id=8735166756",
        SkyboxDn = "http://www.roblox.com/asset/?id=8735166707",
        SkyboxFt = "http://www.roblox.com/asset/?id=8735231668",
        SkyboxLf = "http://www.roblox.com/asset/?id=8735166755",
        SkyboxRt = "http://www.roblox.com/asset/?id=8735166751",
        SkyboxUp = "http://www.roblox.com/asset/?id=8735166729"
    },
    ["Spongebob"] = {
        SkyboxBk = "http://www.roblox.com/asset/?id=277099484",
        SkyboxDn = "http://www.roblox.com/asset/?id=277099500",
        SkyboxFt = "http://www.roblox.com/asset/?id=277099554",
        SkyboxLf = "http://www.roblox.com/asset/?id=277099531",
        SkyboxRt = "http://www.roblox.com/asset/?id=277099589",
        SkyboxUp = "http://www.roblox.com/asset/?id=277101591"
    },
    ["Deep Space"] = {
        SkyboxBk = "http://www.roblox.com/asset/?id=159248188",
        SkyboxDn = "http://www.roblox.com/asset/?id=159248183",
        SkyboxFt = "http://www.roblox.com/asset/?id=159248187",
        SkyboxLf = "http://www.roblox.com/asset/?id=159248173",
        SkyboxRt = "http://www.roblox.com/asset/?id=159248192",
        SkyboxUp = "http://www.roblox.com/asset/?id=159248176"
    },
    ["Clouded Sky"] = {
        SkyboxBk = "http://www.roblox.com/asset/?id=252760981",
        SkyboxDn = "http://www.roblox.com/asset/?id=252763035",
        SkyboxFt = "http://www.roblox.com/asset/?id=252761439",
        SkyboxLf = "http://www.roblox.com/asset/?id=252760980",
        SkyboxRt = "http://www.roblox.com/asset/?id=252760986",
        SkyboxUp = "http://www.roblox.com/asset/?id=252762652"
    },
    ["Retro"] = {
        SkyboxBk = "rbxasset://sky/null_plainsky512_bk.jpg",
        SkyboxDn = "rbxasset://sky/null_plainsky512_dn.jpg",
        SkyboxFt = "rbxasset://sky/null_plainsky512_ft.jpg",
        SkyboxLf = "rbxasset://sky/null_plainsky512_lf.jpg",
        SkyboxRt = "rbxasset://sky/null_plainsky512_rt.jpg",
        SkyboxUp = "rbxasset://sky/null_plainsky512_up.jpg"
    },
    ["City"] = {
        SkyboxBk = "http://www.roblox.com/asset/?id=9134792889",
        SkyboxDn = "http://www.roblox.com/asset/?id=9134791975",
        SkyboxFt = "http://www.roblox.com/asset/?id=9134793457",
        SkyboxLf = "http://www.roblox.com/asset/?id=9134791234",
        SkyboxRt = "http://www.roblox.com/asset/?id=9134790419",
        SkyboxUp = "http://www.roblox.com/asset/?id=9134791633"
    },
    ["Purple Nebula"] = {
        SkyboxBk = "http://www.roblox.com/asset/?id=15983968922",
        SkyboxDn = "http://www.roblox.com/asset/?id=15983966825",
        SkyboxFt = "http://www.roblox.com/asset/?id=15983965025",
        SkyboxLf = "http://www.roblox.com/asset/?id=15983967420",
        SkyboxRt = "http://www.roblox.com/asset/?id=15983966246",
        SkyboxUp = "http://www.roblox.com/asset/?id=15983964246"
    },
    ["Pink Sky"] = {
        SkyboxBk = "http://www.roblox.com/asset/?id=7890140060",
        SkyboxDn = "http://www.roblox.com/asset/?id=7890140060",
        SkyboxFt = "http://www.roblox.com/asset/?id=7890140060",
        SkyboxLf = "http://www.roblox.com/asset/?id=7890140060",
        SkyboxRt = "http://www.roblox.com/asset/?id=7890140060",
        SkyboxUp = "http://www.roblox.com/asset/?id=7890140060"
    }
}

local skyNames = {}
for k, _ in pairs(skyboxtable) do table.insert(skyNames, k) end
table.sort(skyNames)

local function UpdateSkybox(name)
    local data = skyboxtable[name]
    if not data then return end
    for _, v in pairs(Lighting:GetChildren()) do
        if v:IsA("Atmosphere") or v:IsA("Clouds") then v:Destroy() end
    end
    local sky = Lighting:FindFirstChild("Memesense_Sky")
    if not sky then
        for _, v in pairs(Lighting:GetChildren()) do
            if v:IsA("Sky") then v:Destroy() end
        end
        sky = Instance.new("Sky")
        sky.Name = "Memesense_Sky"
        sky.Parent = Lighting
    end
    sky.SkyboxBk = data.SkyboxBk
    sky.SkyboxDn = data.SkyboxDn
    sky.SkyboxFt = data.SkyboxFt
    sky.SkyboxLf = data.SkyboxLf
    sky.SkyboxRt = data.SkyboxRt
    sky.SkyboxUp = data.SkyboxUp
    sky.SunTextureId = ""
    sky.MoonTextureId = ""
    sky.StarCount = 0
end

-- =========================================================================
-- [ WEATHER SYSTEM ]
-- =========================================================================

local WeatherPart = nil
local GroundPart = nil

local function UpdateWeather(wType)
    if WeatherPart then WeatherPart:Destroy() WeatherPart = nil end
    if GroundPart then GroundPart:Destroy() GroundPart = nil end
    for _, v in pairs(Workspace:GetChildren()) do
        if v.Name == "Memesense_RainDrop" then v:Destroy() end
    end
    if wType == "None" then return end

    WeatherPart = Instance.new("Part")
    WeatherPart.Name = "Memesense_Weather_Sky"
    WeatherPart.Size = Vector3.new(100, 1, 100)
    WeatherPart.Transparency = 1
    WeatherPart.Anchored = true
    WeatherPart.CanCollide = false
    WeatherPart.Parent = Workspace.CurrentCamera
    local SkyEmitter = Instance.new("ParticleEmitter")
    SkyEmitter.Parent = WeatherPart
    SkyEmitter.EmissionDirection = Enum.NormalId.Bottom
    SkyEmitter.Enabled = true

    GroundPart = Instance.new("Part")
    GroundPart.Name = "Memesense_Weather_Ground"
    GroundPart.Size = Vector3.new(50, 1, 50)
    GroundPart.Transparency = 1
    GroundPart.Anchored = true
    GroundPart.CanCollide = false
    GroundPart.Parent = Workspace.CurrentCamera
    local GroundEmitter = Instance.new("ParticleEmitter")
    GroundEmitter.Parent = GroundPart
    GroundEmitter.Enabled = false

    if wType == "Rain" then
        SkyEmitter.Texture = "rbxassetid://241868005"
        SkyEmitter.Rate = 10000
        SkyEmitter.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
        SkyEmitter.LightEmission = 0.2
        SkyEmitter.Transparency = NumberSequence.new(0)
        SkyEmitter.Size = NumberSequence.new(3, 6)
        SkyEmitter.Lifetime = NumberRange.new(2, 2.5)
        SkyEmitter.Speed = NumberRange.new(80, 100)
        SkyEmitter.SpreadAngle = Vector2.new(0, 0)
        SkyEmitter.Acceleration = Vector3.new(0, -50, 0)
        SkyEmitter.Orientation = Enum.ParticleOrientation.FacingCamera
    elseif wType == "Snow" then
        SkyEmitter.Texture = "rbxassetid://99851851"
        SkyEmitter.Rate = 200
        SkyEmitter.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
        SkyEmitter.Size = NumberSequence.new(0.25, 0.35)
        SkyEmitter.Speed = NumberRange.new(30, 30)
        SkyEmitter.Lifetime = NumberRange.new(5, 10)
        SkyEmitter.Acceleration = Vector3.new(0, 0, 0)
        SkyEmitter.SpreadAngle = Vector2.new(50, 50)
        SkyEmitter.LightEmission = 0.5
        SkyEmitter.Rotation = NumberRange.new(0, 0)
        SkyEmitter.RotSpeed = NumberRange.new(0, 0)
    elseif wType == "Hell Fire" then
        SkyEmitter.Texture = "rbxassetid://242205518"
        SkyEmitter.Rate = 400
        SkyEmitter.Color = ColorSequence.new(Color3.fromRGB(255, 100, 0), Color3.fromRGB(150, 0, 0))
        SkyEmitter.Size = NumberSequence.new(2, 4)
        SkyEmitter.Speed = NumberRange.new(40, 60)
        SkyEmitter.Lifetime = NumberRange.new(2, 3)
        SkyEmitter.Acceleration = Vector3.new(0, -10, 0)
        SkyEmitter.RotSpeed = NumberRange.new(50, 100)
    end
end

-- =========================================================================
-- [ LIGHTING SYSTEM ]
-- =========================================================================

local DefaultLighting = {
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    Brightness = Lighting.Brightness,
    ClockTime = Lighting.ClockTime,
    FogEnd = Lighting.FogEnd,
    FogStart = Lighting.FogStart,
    GlobalShadows = Lighting.GlobalShadows
}

local function UpdateLighting()
    if Toggles.EnableTime and Toggles.EnableTime.Value then
        Lighting.ClockTime = Options.WorldClockTime.Value
    else
        Lighting.ClockTime = DefaultLighting.ClockTime
    end
    if Toggles.EnableBrightness and Toggles.EnableBrightness.Value then
        Lighting.Brightness = Options.WorldBrightness.Value
    else
        Lighting.Brightness = DefaultLighting.Brightness
    end
    if Toggles.EnableColors and Toggles.EnableColors.Value then
        Lighting.Ambient = Options.WorldAmbient.Value
        Lighting.OutdoorAmbient = Options.WorldOutdoorAmbient.Value
    else
        Lighting.Ambient = DefaultLighting.Ambient
        Lighting.OutdoorAmbient = DefaultLighting.OutdoorAmbient
    end
end

WorldBox:AddToggle("EnableSkybox", {
    Text = "Enable Skybox",
    Default = false,
    Callback = function(v)
        if v then
            if Toggles.Atmosphere and Toggles.Atmosphere.Value then Toggles.Atmosphere:SetValue(false) end
            UpdateSkybox(Options.SkyboxPreset.Value)
        end
    end
})

WorldBox:AddDropdown("SkyboxPreset", {
    Text = "Skybox Preset",
    Values = skyNames,
    Default = "Night",
    Callback = function(v) if Toggles.EnableSkybox.Value then UpdateSkybox(v) end end
})

WorldBox:AddDropdown("WeatherType", {
    Text = "Weather",
    Values = {"None", "Rain", "Snow", "Hell Fire"},
    Default = "None",
    Callback = function(v) UpdateWeather(v) end
})

WorldBox:AddToggle("EnableTime", { Text = "Enable Time", Default = false, Callback = function(_) UpdateLighting() end })
WorldBox:AddSlider("WorldClockTime", { Text = "Clock Time", Default = 12, Min = 0, Max = 24, Rounding = 1, Suffix = "h", Callback = function(_) UpdateLighting() end })
WorldBox:AddToggle("EnableBrightness", { Text = "Enable Brightness", Default = false, Callback = function(_) UpdateLighting() end })
WorldBox:AddSlider("WorldBrightness", { Text = "Brightness", Default = 2, Min = 0, Max = 10, Rounding = 1, Suffix = "x", Callback = function(_) UpdateLighting() end })
WorldBox:AddToggle("EnableColors", { Text = "Enable Colors", Default = false, Callback = function(_) UpdateLighting() end })

WorldBox:AddLabel("Ambient Color"):AddColorPicker("WorldAmbient", {
    Default = Color3.fromRGB(127, 127, 127),
    Title = "Ambient Color",
    Callback = function(_) UpdateLighting() end
})

WorldBox:AddLabel("Outdoor Color"):AddColorPicker("WorldOutdoorAmbient", {
    Default = Color3.fromRGB(127, 127, 127),
    Title = "Outdoor Color",
    Callback = function(_) UpdateLighting() end
})

task.spawn(function()
    while task.wait(1) do
        pcall(function()
            if Toggles.EnableSkybox and Toggles.EnableSkybox.Value then
                UpdateSkybox(Options.SkyboxPreset.Value)
            end
            UpdateLighting()
        end)
    end
end)

RunService.RenderStepped:Connect(function()
    if not Workspace.CurrentCamera then return end
    local CamCF = Workspace.CurrentCamera.CFrame
    if WeatherPart then WeatherPart.CFrame = CamCF * CFrame.new(0, 30, 0) end
end)

-- =========================================================================
-- [ SKIN CHANGER SYSTEM ]
-- =========================================================================

local RS = ReplicatedStorage

local G = {
    knifeChangerSupported = true,
    executor = (identifyexecutor and identifyexecutor()) or "Unknown",
    inspectWarningShown = false
}

if string.find(G.executor, "RonixExploit", 1, true) or string.find(G.executor, "Xeno", 1, true) or string.find(G.executor, "Solara", 1, true) then
    G.knifeChangerSupported = false
end

local SD = {SkinsRoot = nil, SkinSelections = {}, GloveSelections = {}, GloveFolders = {}}

pcall(function()
    SD.SkinsRoot = RS:FindFirstChild("Assets") and RS.Assets:FindFirstChild("Skins")
end)

if SD.SkinsRoot then
    pcall(function()
        for _, wf in ipairs(SD.SkinsRoot:GetChildren()) do
            local skins = {}
            for _, sf in ipairs(wf:GetChildren()) do skins[#skins + 1] = sf.Name end
            table.sort(skins)
            SD.SkinSelections[wf.Name] = skins
        end
        for _, folder in ipairs(SD.SkinsRoot:GetChildren()) do
            if (folder.Name:match("Glove") or folder.Name:match("Gloves") or folder.Name == "Hand Wraps")
               and not (folder.Name:match("T Glove") or folder.Name:match("CT Glove") or folder.Name:match("T Gloves") or folder.Name:match("CT Gloves")) then
                SD.GloveFolders[#SD.GloveFolders + 1] = folder
            end
        end
    end)
end

for _, gf in ipairs(SD.GloveFolders) do
    local skins = {"Default"}
    for _, skin in ipairs(gf:GetChildren()) do skins[#skins + 1] = skin.Name end
    SD.GloveSelections[gf.Name] = skins
end

local Config = {
    SkinChanger = {Enabled = false, Skins = {}},
    KnifeChanger = {Enabled = false, Model = "Skeleton Knife"},
    GloveChanger = {Enabled = false, Gloves = {}, Model = "Sports Gloves", Skin = "Default"},
}

for w, s in pairs(SD.SkinSelections) do Config.SkinChanger.Skins[w] = s[1] or "Default" end
for _, gf in ipairs(SD.GloveFolders) do Config.GloveChanger.Gloves[gf.Name] = "Default" end

local Checkifbaseknife = {"CT Knife", "T Knife", "Knife"}
local function Checkknife(w)
    if not w then return false end
    for _, k in ipairs(Checkifbaseknife) do if w == k then return true end end
    return false
end

local SafeRequire = function(module)
    if not module then return nil end
    local success, result = pcall(function() return require(module) end)
    if success and result and type(result) == "table" then return result end
    return nil
end

local Router
pcall(function()
    local module = RS:FindFirstChild("Database") and RS.Database:FindFirstChild("Security") and RS.Database.Security:FindFirstChild("Router")
    if module then Router = SafeRequire(module) end
end)

local SkinsBox = Tabs.SkinChanger:AddLeftGroupbox("Weapon Skins", "palette")
local GlovesBox = Tabs.SkinChanger:AddRightGroupbox("Gloves Changer", "hand")
local KnifeBox = Tabs.SkinChanger:AddRightGroupbox("Knife Changer", "sword")

SkinsBox:AddToggle("EnableSkins", {
    Text = "Enable Weapon Skins",
    Default = false,
    Callback = function(v) Config.SkinChanger.Enabled = v end
})

local KM = {"Karambit", "Butterfly Knife", "Flip Knife", "Gut Knife", "M9 Bayonet", "Skeleton Knife", "Stiletto Knife"}
local EW = {"Driver Gloves", "Sports Gloves", "Operator Gloves", "Hand Wraps"}

KnifeBox:AddToggle("KnifeChangerToggle", {
    Text = "Enable Knife Changer",
    Default = false,
    Callback = function(v) Config.KnifeChanger.Enabled = v end
})

KnifeBox:AddDropdown("KnifeModel", {
    Text = "Knife Model",
    Values = KM,
    Default = "Skeleton Knife",
    Callback = function(v) Config.KnifeChanger.Model = v end
})

for _, kn in ipairs(KM) do
    local ks = SD.SkinSelections[kn]
    if ks then
        KnifeBox:AddDropdown("KnifeSkin_" .. kn, {
            Text = kn .. " Skin",
            Values = ks,
            Default = 1,
            Callback = function(v) Config.SkinChanger.Skins[kn] = v end
        })
    end
end

GlovesBox:AddToggle("GloveChangerToggle", {
    Text = "Enable Gloves Changer",
    Default = false,
    Callback = function(v) Config.GloveChanger.Enabled = v end
})

local GM = {}
for k in pairs(SD.GloveSelections) do GM[#GM + 1] = k end
table.sort(GM)

GlovesBox:AddDropdown("GloveModel", {
    Text = "Glove Model",
    Values = GM,
    Default = GM[1] or "Sports Gloves",
    Callback = function(v) Config.GloveChanger.Model = v end
})

for _, gFolder in ipairs(SD.GloveFolders) do
    local gName = gFolder.Name
    local gSkins = SD.GloveSelections[gName]
    if gSkins then
        GlovesBox:AddDropdown("GloveSkin_" .. gName, {
            Text = gName .. " Skin",
            Values = gSkins,
            Default = 1,
            Callback = function(v) Config.GloveChanger.Gloves[gName] = v end
        })
    end
end

for w, s in pairs(SD.SkinSelections) do
    if not table.find(KM, w) and not table.find(GM, w) and not table.find(EW, w) then
        SkinsBox:AddDropdown("Skin_" .. w, {
            Text = w,
            Values = s,
            Default = 1,
            Callback = function(v) Config.SkinChanger.Skins[w] = v end
        })
    end
end

local function InitKnifeChanger()
    pcall(function()
        local SM = RS:FindFirstChild("Database") and RS.Database:FindFirstChild("Components") and
            RS.Database.Components:FindFirstChild("Libraries") and
            RS.Database.Components.Libraries:FindFirstChild("Skins")
        local VM = RS:FindFirstChild("Classes") and RS.Classes:FindFirstChild("WeaponComponent") and
            RS.Classes.WeaponComponent:FindFirstChild("Classes") and
            RS.Classes.WeaponComponent.Classes:FindFirstChild("Viewmodel")
        if not SM or not VM then return end

        local Sk = SafeRequire(SM)
        local Vm = SafeRequire(VM)
        if not Sk or not Vm then return end

        local oGCM = Sk.GetCameraModel
        Sk.GetCameraModel = function(w, sk, ...)
            if Config.KnifeChanger.Enabled and w and Checkknife(w) then
                local newKnife = Config.KnifeChanger.Model
                local newSkin = Config.SkinChanger.Skins[newKnife] or "Vanilla"
                local success, result = pcall(oGCM, newKnife, newSkin, ...)
                if success and result then return result end
            end
            local success, result = pcall(oGCM, w, sk, ...)
            if success then return result end
            return nil
        end

        local oGChM = Sk.GetCharacterModel
        Sk.GetCharacterModel = function(w, sk, ...)
            if Config.KnifeChanger.Enabled and w and Checkknife(w) then
                local newKnife = Config.KnifeChanger.Model
                local newSkin = Config.SkinChanger.Skins[newKnife] or "Vanilla"
                local success, result = pcall(oGChM, newKnife, newSkin, ...)
                if success and result then return result end
            end
            local success, result = pcall(oGChM, w, sk, ...)
            if success then return result end
            return nil
        end

        local oVN = Vm.new
        Vm.new = function(vc, w, sk, ...)
            if Config.KnifeChanger.Enabled and w and Checkknife(w) then
                local newKnife = Config.KnifeChanger.Model
                local newSkin = Config.SkinChanger.Skins[newKnife] or "Vanilla"
                local success, result = pcall(oVN, vc, newKnife, newSkin, ...)
                if success and result then return result end
            end
            local success, result = pcall(oVN, vc, w, sk, ...)
            if success then return result end
            return nil
        end

        if Sk.GetGloves then
            local oGG = Sk.GetGloves
            Sk.GetGloves = function(g, sk)
                if Config.GloveChanger.Enabled and Config.GloveChanger.Model then
                    local gModel = Config.GloveChanger.Model
                    local ts = Config.GloveChanger.Gloves[gModel] or "Default"
                    local success, result = pcall(oGG, gModel, ts)
                    if success and result then return result end
                end
                local success, result = pcall(oGG, g, sk)
                if success then return result end
                return nil
            end
        end
    end)
end

if G.knifeChangerSupported then InitKnifeChanger() end

local function UpdateInventoryNames()
    local invGui = LP:FindFirstChild("PlayerGui") and LP.PlayerGui:FindFirstChild("MainGui")
    if not invGui then return end
    local gameplay = invGui:FindFirstChild("Gameplay")
    if not gameplay then return end
    local bottom = gameplay:FindFirstChild("Bottom")
    if not bottom then return end
    local inv = bottom:FindFirstChild("Inventory")
    if not inv then return end
    local meleeSlot = inv:FindFirstChild("Melee")
    if meleeSlot and Config.KnifeChanger.Enabled then
        local weapon = meleeSlot:FindFirstChild("Weapon")
        if weapon then
            local weaponName = weapon:FindFirstChild("WeaponName")
            if weaponName and weaponName:IsA("TextLabel") then
                local knifeModel = Config.KnifeChanger.Model
                local sel = Config.SkinChanger.Skins[knifeModel]
                local star = utf8.char(9733)
                if sel and sel ~= "Default" then
                    weaponName.Text = star .. " " .. knifeModel .. " | " .. sel
                else
                    weaponName.Text = star .. " " .. knifeModel
                end
            end
        end
    end
end

local function GetWeaponModel()
    local cam = Workspace.CurrentCamera
    if not cam then return nil end
    for _, ch in pairs(cam:GetChildren()) do
        if ch:IsA("Model") and ch.Name ~= "Arms" and ch.Name ~= "Arms1" and ch.Name ~= "Arms2" and ch.Name ~= "Viewmodel" then
            return ch
        end
    end
    return nil
end

local function ApplySkin()
    if not SD.SkinsRoot then return end
    local wm = GetWeaponModel()
    if not wm then return end
    local own = wm.Name
    local ewn = own
    local ca = false
    if Checkknife(own) then
        if Config.KnifeChanger.Enabled then ewn = Config.KnifeChanger.Model ca = true end
    else
        if Config.SkinChanger.Enabled then ca = true end
    end
    if not ca then return end
    local sel = Config.SkinChanger.Skins[ewn]
    if not sel or sel == "Default" then return end
    local wsf = SD.SkinsRoot:FindFirstChild(ewn)
    if not wsf then return end
    local sf = wsf:FindFirstChild(sel)
    if not sf then return end
    local cf = sf:FindFirstChild("Camera")
    if not cf then return end
    local fn = cf:FindFirstChild("Factory New")
    if not fn then return end
    for _, sa in pairs(fn:GetChildren()) do
        if sa:IsA("SurfaceAppearance") then
            local pt = wm:FindFirstChild(sa.Name, true)
            if pt and (pt:IsA("BasePart") or pt:IsA("MeshPart")) then
                for _, old in pairs(pt:GetChildren()) do
                    if old:IsA("SurfaceAppearance") then old:Destroy() end
                end
                sa:Clone().Parent = pt
            end
        end
    end
    UpdateInventoryNames()
end

local function ApplyGloves()
    if not Config.GloveChanger.Enabled then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end
    local am
    for _, ch in ipairs(cam:GetChildren()) do
        if ch:IsA("Model") and (ch.Name:match("Arms") or ch:FindFirstChild("Right Arm")) then
            am = ch
            break
        end
    end
    if not am then return end
    local la = am:FindFirstChild("Left Arm")
    local ra = am:FindFirstChild("Right Arm")
    if not la or not ra then return end
    local lg = la:FindFirstChild("Glove")
    local rg = ra:FindFirstChild("Glove")
    if not lg or not rg then return end
    for _, old in pairs(lg:GetChildren()) do if old:IsA("SurfaceAppearance") then old:Destroy() end end
    for _, old in pairs(rg:GetChildren()) do if old:IsA("SurfaceAppearance") then old:Destroy() end end
    local selectedModel = Config.GloveChanger.Model
    if not selectedModel then return end
    local sel = Config.GloveChanger.Gloves[selectedModel]
    if not sel or sel == "Default" then return end
    if not SD.SkinsRoot then return end
    local gloveSkinFolder = SD.SkinsRoot:FindFirstChild(selectedModel)
    if not gloveSkinFolder then return end
    local skinVariant = gloveSkinFolder:FindFirstChild(sel)
    if not skinVariant then return end
    local cameraFolder = skinVariant:FindFirstChild("Camera")
    if not cameraFolder then return end
    local factoryNew = cameraFolder:FindFirstChild("Factory New")
    if not factoryNew then return end
    for _, sa in pairs(factoryNew:GetChildren()) do
        if sa:IsA("SurfaceAppearance") then
            sa:Clone().Parent = lg
            sa:Clone().Parent = rg
        end
    end
end
task.spawn(function()
    while true do
        pcall(function()
            if Config.SkinChanger.Enabled or Config.KnifeChanger.Enabled then ApplySkin() end
            if Config.GloveChanger.Enabled then ApplyGloves() end
        end)
        task.wait(0.5)
    end
end)

-- =========================================================================
-- [ WEAPONS TAB ]
-- =========================================================================

local WeaponModsBox = Tabs.Weapons:AddLeftGroupbox("Weapon Mods", "wrench")
local GernadesBox = Tabs.Weapons:AddRightGroupbox("Gernades", "bomb")

GernadesBox:AddToggle("Antiflashbang", {
    Text = "Enable No Flashbang",
    Default = false,
    Disabled = typeof(hookfunction) ~= "function",
    DisabledTooltip = "This feature is not available on your executor.",
})

GernadesBox:AddToggle("Antismoke", {
    Text = "Enable No Smoke",
    Default = false,
    Disabled = typeof(hookfunction) ~= "function",
    DisabledTooltip = "This feature is not available on your executor.",
})

WeaponModsBox:AddToggle("Firerate", {
    Text = "Enable Firerate Changer",
    Default = false,
    Disabled = typeof(hookfunction) ~= "function",
    DisabledTooltip = "This feature is not available on your executor.",
})

WeaponModsBox:AddSlider("FirerateSlider", { Text = "Firerate", Default = 0.01, Min = 0, Max = 1, Rounding = 3 })

WeaponModsBox:AddToggle("NoRecoil", {
    Text = "Enable No Recoil",
    Default = false,
    Disabled = typeof(hookfunction) ~= "function",
    DisabledTooltip = "This feature is not available on your executor.",
})

WeaponModsBox:AddToggle("NoSpread", {
    Text = "Enable No Spread",
    Default = false,
    Disabled = typeof(hookfunction) ~= "function",
    DisabledTooltip = "This feature is not available on your executor.",
})

-- =========================================================================
-- [ COMBAT TAB - BLATANT + RAGE ]
-- =========================================================================

local CombatBlatantBox = Tabs.Combat:AddRightGroupbox("Blatant", "zap")
local RageBlatantBox = Tabs.Combat:AddRightGroupbox("Rage", "flame")

CombatBlatantBox:AddToggle("SilentAim", {
    Text = "Enable Silent Aim",
    Default = false,
    Disabled = typeof(hookfunction) ~= "function",
    DisabledTooltip = "This feature is not available on your executor.",
})

local BlatantDependencyBox = CombatBlatantBox:AddDependencyBox()

BlatantDependencyBox:AddToggle("SilentWallbang", { Text = "Wallbang", Default = false })

BlatantDependencyBox:AddToggle("SilentUseFovCircle", {
    Text = "Use FOV Circle",
    Default = false,
}):AddColorPicker("SilentFovColor", { Default = Color3.fromRGB(255, 0, 0), Title = "Silent FOV Color" })

BlatantDependencyBox:AddSlider("SilentFovCircleRadius", { Text = "FOV Radius", Default = 50, Min = 0, Max = 300, Rounding = 0 })

BlatantDependencyBox:AddDropdown("SilentHitPart", {
    Text = "Hit Selection",
    Values = {
        "HumanoidRootPart", "Head", "LeftLowerArm", "LowerTorso", "RightHand",
        "RightLowerArm", "LeftFoot", "LeftHand", "RightFoot", "RightLowerLeg",
        "LeftLowerLeg", "RightUpperArm", "LeftUpperArm", "UpperTorso", "RightUpperLeg", "LeftUpperLeg"
    },
    Default = "Head",
    Multi = false,
})

BlatantDependencyBox:AddToggle("SilentTeamCheck", { Text = "Enable Team Check", Default = true })
BlatantDependencyBox:SetupDependencies({ {Toggles.SilentAim, true} })

RageBlatantBox:AddToggle("Ragebot", {
    Text = "Enable Ragebot",
    Default = false,
    Disabled = typeof(hookfunction) ~= "function",
    DisabledTooltip = "This feature is not available on your executor.",
})

local RageDependencyBox = RageBlatantBox:AddDependencyBox()

RageDependencyBox:AddSlider("RageDelay", { Text = "Delay", Default = 0.01, Min = 0, Max = 1, Rounding = 3 })

RageDependencyBox:AddDropdown("RageHitPart", {
    Text = "Head / Hit Selection",
    Values = {"Head", "HumanoidRootPart", "UpperTorso", "LowerTorso"},
    Default = "Head",
})

RageDependencyBox:AddToggle("RagebotVisibleCheck", { Text = "Enable Visible Check", Default = true })
RageDependencyBox:AddToggle("RagebotTeamCheck", { Text = "Enable Team Check", Default = true })
RageDependencyBox:AddToggle("RagebotWallCheck", { Text = "Enable Wall Check", Default = false })
RageDependencyBox:SetupDependencies({ {Toggles.Ragebot, true} })

RageDependencyBox:AddDivider()

local priorityTargetName = nil

local function refreshPriorityList()
    local names = {"[ AUTO ]"}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP then
            local pt = get_player_team(p)
            local lt = get_player_team(LP)
            if pt == nil or lt == nil or pt ~= lt then
                table.insert(names, p.Name)
            end
        end
    end
    return names
end

RageDependencyBox:AddDropdown("RagePriorityTarget", {
    Text    = "Priority Target",
    Values  = refreshPriorityList(),
    Default = "[ AUTO ]",
    Callback = function(v)
        priorityTargetName = (v == "[ AUTO ]") and nil or v
    end
})

RageDependencyBox:AddButton("Refresh List", function()
    Options.RagePriorityTarget:SetValues(refreshPriorityList())
    Options.RagePriorityTarget:SetValue("[ AUTO ]")
    priorityTargetName = nil
end)

-- =========================================================================
-- [ VISUALS TAB - ESP SYSTEM ]
-- =========================================================================

local VisualsESPBox = Tabs.Visuals:AddLeftGroupbox("ESP", "eye")

VisualsESPBox:AddToggle("ESPEnabled",   { Text = "ESP Enabled", Default = false })
VisualsESPBox:AddToggle("ESPTeamCheck", { Text = "Team Check", Default = true })

VisualsESPBox:AddDropdown("ESPBoxType", {
    Text    = "Box ESP",
    Values  = {"2D Box","3D Box","Corner Box","Disabled"},
    Default = "2D Box",
})

VisualsESPBox:AddLabel("Box Color A"):AddColorPicker("ESPBoxColorA", { Default = Color3.fromRGB(255,255,255), Title = "Box Color A" })
VisualsESPBox:AddLabel("Box Color B"):AddColorPicker("ESPBoxColorB", { Default = Color3.fromRGB(0,200,255),   Title = "Box Color B" })

VisualsESPBox:AddToggle("ESPBoxFillGradient", { Text = "Fill Gradient", Default = false })
VisualsESPBox:AddLabel("Fill Color "):AddColorPicker("ESPFillColorA", { Default = Color3.fromRGB(255,50,50),  Title = "Fill Color A" })
VisualsESPBox:AddLabel("Fill Color "):AddColorPicker("ESPFillColorB", { Default = Color3.fromRGB(50,50,255),  Title = "Fill Color B" })
VisualsESPBox:AddToggle("ESPBoxFillRotation", { Text = "Fill Rotation", Default = false })
VisualsESPBox:AddSlider("ESPBoxRotationSpeed", { Text = "Rotation Speed", Min = 0.1, Max = 10, Default = 2, Rounding = 1 })

VisualsESPBox:AddToggle("ESPName", { Text = "Name ESP", Default = false })
VisualsESPBox:AddLabel("Name Color"):AddColorPicker("ESPNameColor", { Default = Color3.new(1,1,1), Title = "Name Color" })

VisualsESPBox:AddToggle("ESPHealth", { Text = "Health Bar", Default = false })
VisualsESPBox:AddLabel("Health Top Color"):AddColorPicker("ESPHealthTopColor",       { Default = Color3.fromRGB(0,255,0),   Title = "Health Top"    })
VisualsESPBox:AddLabel("Health Bottom Color"):AddColorPicker("ESPHealthBottomColor", { Default = Color3.fromRGB(255,0,0),   Title = "Health Bottom" })

VisualsESPBox:AddToggle("ESPHealthText", { Text = "Health Text", Default = false })
VisualsESPBox:AddLabel("HP Text Color"):AddColorPicker("ESPHealthTextColor",  { Default = Color3.new(1,1,1), Title = "HP Text Color" })

VisualsESPBox:AddToggle("ESPDistance", { Text = "Distance ESP", Default = false })
VisualsESPBox:AddLabel("Distance Color"):AddColorPicker("ESPDistanceColor",  { Default = Color3.new(1,1,1), Title = "Distance Color" })

VisualsESPBox:AddToggle("ESPWeapon", { Text = "Show Weapon Name", Default = false })
    :AddColorPicker("ESPWeaponColor", { Default = Color3.new(1,1,1), Title = "Weapon Color" })

VisualsESPBox:AddToggle("ESPTracer", { Text = "Tracer ESP", Default = false })
VisualsESPBox:AddLabel("Tracer Color"):AddColorPicker("ESPTracerColor",  { Default = Color3.new(1,1,1)             })
VisualsESPBox:AddLabel("Tracer Color "):AddColorPicker("ESPTracerColorB", { Default = Color3.fromRGB(255,0,128)     })
VisualsESPBox:AddDropdown("ESPTracerOrigin", {
    Text = "Tracer Origin", Values = {"Bottom","Top","Center","Mouse"}, Default = "Bottom",
})

VisualsESPBox:AddToggle("ESPSkeleton", { Text = "Skeleton ESP", Default = false })
VisualsESPBox:AddLabel("Skeleton Color"):AddColorPicker("ESPSkeletonColorA", { Default = Color3.new(1,1,1),         Title = "Skel A" })
VisualsESPBox:AddLabel("Skeleton Color "):AddColorPicker("ESPSkeletonColorB", { Default = Color3.fromRGB(0,255,255), Title = "Skel B" })

VisualsESPBox:AddToggle("ESPCircularTarget", { Text = "Circular Target", Default = false })
VisualsESPBox:AddLabel("Circular Target Color"):AddColorPicker("ESPCircularTargetColor", { Default = Color3.fromRGB(255,200,0), Title = "Circular Target Color" })

-- =========================================================================
-- [ VEST DETAILS TEAM CHECK LOGIC ]
-- =========================================================================

local function hasVestDetails(character)
    if not character then return false end
    local armor = character:FindFirstChild("CharacterArmor")
    if armor and armor:FindFirstChild("VestDetails") then
        return true
    end
    return false
end

local function isCharacterAlly(targetChar)
    if not LP.Character then return false end
    local myHasVest = hasVestDetails(LP.Character)
    local targetHasVest = hasVestDetails(targetChar)
    
    if not myHasVest then
        return not targetHasVest
    else
        return targetHasVest
    end
end

local DEFAULT_ESP_COLOR = Color3.new(1,1,1)
getgenv().esplib_get_color = function(character) return DEFAULT_ESP_COLOR end

local function lerpColor(a,b,t)
    return Color3.new(a.R+(b.R-a.R)*t, a.G+(b.G-a.G)*t, a.B+(b.B-a.B)*t)
end

local _rotAngle = 0 

getgenv().esplib = {
    box = {
        enabled=false, type="2D",
        colorA=Color3.new(1,1,1), colorB=Color3.fromRGB(0,200,255),
        outline=Color3.new(0,0,0),
        fillGradient=false,
        fillColorA=Color3.fromRGB(255,50,50), fillColorB=Color3.fromRGB(50,50,255),
        fillRotation=false, rotationSpeed=2,
    },
    healthbar  = { enabled=false, topColor=Color3.fromRGB(0,255,0), bottomColor=Color3.fromRGB(255,0,0) },
    healthtext = { enabled=false, color=Color3.new(1,1,1), size=12 },
    name       = { enabled=false, fill=Color3.new(1,1,1), size=13 },
    distance   = { enabled=false, color=Color3.new(1,1,1), size=13 },
    tracer     = { enabled=false, fillA=Color3.new(1,1,1), fillB=Color3.fromRGB(255,0,128), outline=Color3.new(0,0,0), from="bottom" },
    skeleton   = { enabled=false, colorA=Color3.new(1,1,1), colorB=Color3.fromRGB(0,255,255), thickness=2 },
    weapon     = { enabled=false, fill=Color3.new(1,1,1), size=13 },
    circulartarget = { enabled=false, color=Color3.fromRGB(255,200,0) },
}

local esplib       = getgenv().esplib
local espinstances = {}
getgenv().esplib_instances = espinstances
local espfunctions = {}

local abs    = math.abs
local huge   = math.huge
local floor  = math.floor
local clamp  = math.clamp
local sin    = math.sin
local cos    = math.cos
local pi     = math.pi
local pi2    = pi * 2

local SKELETON_BONES_R6 = {
    {"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},
    {"Torso","Left Leg"},{"Torso","Right Leg"},
}
local SKELETON_BONES_R15 = {
    {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
    {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
    {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
    {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
    {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
}
local AABB_CORNER_SIGNS = {
    {0,0,0},{1,0,0},{0,1,0},{1,1,0},{0,0,1},{1,0,1},{0,1,1},{1,1,1},
}
local BOX_3D_EDGES = {
    {1,2},{2,4},{4,3},{3,1},{5,6},{6,8},{8,7},{7,5},{1,5},{2,6},{3,7},{4,8},
}

local WorldToViewportPoint = Camera.WorldToViewportPoint
local boxCfg        = esplib.box
local healthCfg     = esplib.healthbar
local healthTextCfg = esplib.healthtext
local nameCfg       = esplib.name
local distCfg       = esplib.distance
local tracerCfg     = esplib.tracer
local skeletonCfg   = esplib.skeleton
local weaponCfg     = esplib.weapon
local circularTargetCfg = esplib.circulartarget

local BASE_DIST = 20
local BASE_W    = 86
local BASE_H    = 155

local partHalfExtentCache = setmetatable({},{__mode="k"})

local function get_part_half_extent(part)
    local c = partHalfExtentCache[part]
    if not c then
        local s=part.Size; c={hx=s.X*.5,hy=s.Y*.5,hz=s.Z*.5}; partHalfExtentCache[part]=c
    end
    return c.hx,c.hy,c.hz
end

local function compute_world_aabb(parts)
    local x0,y0,z0= huge, huge, huge
    local x1,y1,z1=-huge,-huge,-huge
    for i=1,#parts do
        local p=parts[i]
        local hx,hy,hz=get_part_half_extent(p)
        local px,py,pz,r00,r01,r02,r10,r11,r12,r20,r21,r22=p.CFrame:GetComponents()
        local ex=abs(r00)*hx+abs(r01)*hy+abs(r02)*hz
        local ey=abs(r10)*hx+abs(r11)*hy+abs(r12)*hz
        local ez=abs(r20)*hx+abs(r21)*hy+abs(r22)*hz
        if px-ex<x0 then x0=px-ex end; if py-ey<y0 then y0=py-ey end; if pz-ez<z0 then z0=pz-ez end
        if px+ex>x1 then x1=px+ex end; if py+ey>y1 then y1=py+ey end; if pz+ez>z1 then z1=pz+ez end
    end
    if x0==huge then return nil end
    return x0,y0,z0,x1,y1,z1
end

local function project_fixed_box(x0,y0,z0,x1,y1,z1)
    local cx=(x0+x1)*.5; local cy=(y0+y1)*.5; local cz=(z0+z1)*.5
    local sp,vis=WorldToViewportPoint(Camera,Vector3.new(cx,cy,cz))
    if not vis and sp.Z <= 0 then return nil,nil,false end
    local depth=sp.Z
    if depth<=0 then depth = 0.1 end
    local scale=BASE_DIST/depth
    local w=BASE_W*scale
    local h=BASE_H*scale
    local sx,sy=sp.X,sp.Y
    return Vector2.new(sx-w*.5,sy-h*.5), Vector2.new(sx+w*.5,sy+h*.5), true
end

local function project_aabb_corners_3d(x0,y0,z0,x1,y1,z1)
    local sc={}; local on=false
    for i=1,8 do
        local s=AABB_CORNER_SIGNS[i]
        local wx=s[1]==0 and x0 or x1; local wy=s[2]==0 and y0 or y1; local wz=s[3]==0 and z0 or z1
        local pos,vis=WorldToViewportPoint(Camera,Vector3.new(wx,wy,wz))
        sc[i]=Vector2.new(pos.X,pos.Y); if vis then on=true end
    end
    return sc,on
end

local function ensure_character_parts(instance,data)
    if data.partlist then return data.partlist end
    local list={}; local idx=setmetatable({},{__mode="k"})
    local function add(p)
        if p:IsA("BasePart") and not idx[p] then
            list[#list+1]=p; idx[p]=#list
            local c=p:GetPropertyChangedSignal("Size"):Connect(function() partHalfExtentCache[p]=nil end)
            data.sizeConns=data.sizeConns or {}; data.sizeConns[p]=c
        end
    end
    local function rem(p)
        local i=idx[p]; if not i then return end
        local last=#list; local lp=list[last]
        list[i]=lp; idx[lp]=i; list[last]=nil; idx[p]=nil
        if data.sizeConns and data.sizeConns[p] then data.sizeConns[p]:Disconnect(); data.sizeConns[p]=nil end
    end
    if instance:IsA("Model") then
        for _,p in next,instance:GetDescendants() do add(p) end
        data.partConnAdd=instance.DescendantAdded:Connect(add)
        data.partConnRemove=instance.DescendantRemoving:Connect(rem)
    elseif instance:IsA("BasePart") then add(instance) end
    data.partlist=list; return list
end

local MAX_FILL_LINES = 400 

local function setupFillLines()
    local lines = {}
    for i = 1, MAX_FILL_LINES do
        local l = Drawing.new("Line")
        l.Thickness = 4.0
        l.Transparency = 0.3
        l.Visible = false
        lines[i] = l
    end
    return lines
end

local function drawFillGradient360(fillLines, x, y, w, h, colorA, colorB, angle)
    local dx = cos(angle)
    local dy = sin(angle)
    local cx = x + w * 0.5
    local cy = y + h * 0.5
    local maxDot = math.max((abs(dx) * w + abs(dy) * h) * 0.5, 1)

    local targetRows = math.clamp(math.floor(h * 0.8), 15, MAX_FILL_LINES)
    local rowH = h / targetRows

    for i = 1, targetRows do
        local py = y + (i - 0.5) * rowH
        local dotL = ((x     - cx) * dx + (py - cy) * dy) / maxDot
        local dotR = ((x + w - cx) * dx + (py - cy) * dy) / maxDot
        local tL = clamp(dotL * 0.5 + 0.5, 0, 1)
        local tR = clamp(dotR * 0.5 + 0.5, 0, 1)
        
        local line = fillLines[i]
        line.Color = lerpColor(colorA, colorB, (tL + tR) * 0.5)
        line.Thickness = math.clamp(rowH + 1.5, 2, 8) 
        line.From  = Vector2.new(x + 1, py)
        line.To    = Vector2.new(x + w - 1, py)
        line.Visible = true
    end
    for i = targetRows + 1, #fillLines do 
        fillLines[i].Visible = false 
    end
end

local GRAD_STEPS = 4
local function drawBoxOutlineGradient(box, x, y, w, h, colorA, colorB, rotOff)
    local grad=box.grad_lines; local idx=0
    local sides={{x,y,x+w,y},{x+w,y,x+w,y+h},{x+w,y+h,x,y+h},{x,y+h,x,y}}
    for si=1,4 do
        local s=sides[si]; local x1,y1,x2,y2=s[1],s[2],s[3],s[4]
        for step=0,GRAD_STEPS-1 do
            idx=idx+1
            local tA=step/GRAD_STEPS; local tB=(step+1)/GRAD_STEPS
            local tMid=(((si-1)/4)+(tA/4)+rotOff)%1
            local col=lerpColor(colorA,colorB,tMid)
            local line=grad[idx]
            if line then
                line.From=Vector2.new(x1+(x2-x1)*tA,y1+(y2-y1)*tA)
                line.To  =Vector2.new(x1+(x2-x1)*tB,y1+(y2-y1)*tB)
                line.Color=col; line.Visible=true
            end
        end
    end
    for i=idx+1,#grad do grad[i].Visible=false end
end

local function hideBox(box)
    box.outline.Visible=false; box.fill.Visible=false
    for _,l in ipairs(box.grad_lines)      do l.Visible=false end
    for _,l in ipairs(box.fill_grad_lines)  do l.Visible=false end
    for _,l in ipairs(box.corner_fill)     do l.Visible=false end
    for _,l in ipairs(box.corner_outline)   do l.Visible=false end
    for _,l in ipairs(box.box_3d_lines)    do l.Visible=false end
end

function espfunctions.add_box(instance)
    if not instance or (espinstances[instance] and espinstances[instance].box) then return end
    local function mkLine(th) local l=Drawing.new("Line"); l.Thickness=th; l.Transparency=1; l.Visible=false; return l end
    local function mkSq(th,f) local s=Drawing.new("Square"); s.Thickness=th; s.Filled=f; s.Transparency=1; s.Visible=false; return s end
    local box={}
    box.outline=mkSq(3,false); box.fill=mkSq(1,false)
    box.grad_lines={}; for i=1,16 do box.grad_lines[i]=mkLine(1) end
    box.fill_grad_lines = setupFillLines()
    box.corner_fill={}; box.corner_outline={}
    for i=1,8 do box.corner_fill[i]=mkLine(1); box.corner_outline[i]=mkLine(3) end
    box.box_3d_lines={}; for i=1,12 do box.box_3d_lines[i]=mkLine(2) end
    espinstances[instance]=espinstances[instance] or {}
    espinstances[instance].box=box
end

local MAX_HP_SEGMENTS = 12

function espfunctions.add_healthbar(instance)
    if not instance or (espinstances[instance] and espinstances[instance].healthbar) then return end
    local bg = Drawing.new("Square")
    bg.Thickness = 1
    bg.Filled = true
    bg.Color = Color3.new(0, 0, 0)
    bg.Transparency = 0.5
    bg.Visible = false

    local segs = {}
    for i = 1, MAX_HP_SEGMENTS do
        local l = Drawing.new("Line")
        l.Thickness = 3
        l.Transparency = 1
        l.Visible = false
        segs[i] = l
    end

    espinstances[instance] = espinstances[instance] or {}
    espinstances[instance].healthbar = { background = bg, segments = segs }
end

function espfunctions.add_healthtext(instance)
    if not instance or (espinstances[instance] and espinstances[instance].healthtext) then return end
    local t = Drawing.new("Text")
    t.Center = false
    t.Outline = true
    t.Font = 1
    t.Transparency = 1
    t.Visible = false
    espinstances[instance] = espinstances[instance] or {}
    espinstances[instance].healthtext = t
end

function espfunctions.add_name(instance)
    if not instance or (espinstances[instance] and espinstances[instance].name) then return end
    local t=Drawing.new("Text"); t.Center=true; t.Outline=true; t.Font=1; t.Transparency=1
    espinstances[instance]=espinstances[instance] or {}; espinstances[instance].name=t
end

function espfunctions.add_distance(instance)
    if not instance or (espinstances[instance] and espinstances[instance].distance) then return end
    local t=Drawing.new("Text"); t.Center=true; t.Outline=true; t.Font=1; t.Transparency=1
    espinstances[instance]=espinstances[instance] or {}; espinstances[instance].distance=t
end

function espfunctions.add_tracer(instance)
    if not instance or (espinstances[instance] and espinstances[instance].tracer) then return end
    local o=Drawing.new("Line"); o.Thickness=3; o.Transparency=1
    local f=Drawing.new("Line"); f.Thickness=1; f.Transparency=1
    espinstances[instance]=espinstances[instance] or {}; espinstances[instance].tracer={outline=o,fill=f}
end

function espfunctions.add_skeleton(instance,options)
    if not instance or (espinstances[instance] and espinstances[instance].skeleton) then return end
    options=options or {}
    local isR15=instance:FindFirstChild("UpperTorso")~=nil
    local bones=isR15 and SKELETON_BONES_R15 or SKELETON_BONES_R6
    local lines={}; local bp={}
    for i=1,#bones do
        local l=Drawing.new("Line"); l.Thickness=options.thickness or 2; l.Transparency=1; l.Visible=false; lines[i]=l
        bp[i]={instance:FindFirstChild(bones[i][1]),instance:FindFirstChild(bones[i][2])}
    end
    espinstances[instance]=espinstances[instance] or {}
    espinstances[instance].skeleton={lines=lines,bone_parts=bp,screenCache={}}
end

function espfunctions.add_weapon(instance)
    if not instance or (espinstances[instance] and espinstances[instance].weapon) then return end
    local t=Drawing.new("Text"); t.Center=true; t.Outline=true; t.Font=1; t.Transparency=1; t.Visible=false
    espinstances[instance]=espinstances[instance] or {}; espinstances[instance].weapon=t
end

function espfunctions.add_circulartarget(instance)
    if not instance or (espinstances[instance] and espinstances[instance].circulartarget) then return end
    local SEGS=32; local lines={}
    for i=1,SEGS do local l=Drawing.new("Line"); l.Thickness=1.5; l.Transparency=1; l.Visible=false; lines[i]=l end
    
    local TRAIL_SEGS = 25
    local trailLines = {}
    local neonGlowLines = {}
    for i = 1, TRAIL_SEGS do 
        local l = Drawing.new("Line")
        l.Thickness = 2.5
        l.Transparency = 0.4
        l.Visible = false
        trailLines[i] = l

        local glow = Drawing.new("Line")
        glow.Thickness = 5.0
        glow.Transparency = 0.15
        glow.Visible = false
        neonGlowLines[i] = glow
    end
    
    espinstances[instance]=espinstances[instance] or {}
    espinstances[instance].circulartarget={
        lines = lines, 
        trailLines = trailLines, 
        neonGlowLines = neonGlowLines, 
        segments = SEGS, 
        alpha = 0, 
        movingUp = true, 
        trailHistory = {}
    }
end

local function hide_all(data)
    if data.box      then hideBox(data.box) end
    if data.healthbar then 
        data.healthbar.background.Visible=false
        for _,seg in ipairs(data.healthbar.segments) do seg.Visible=false end
    end
    if data.healthtext then data.healthtext.Visible=false end
    if data.name      then data.name.Visible=false end
    if data.distance  then data.distance.Visible=false end
    if data.tracer    then data.tracer.outline.Visible=false; data.tracer.fill.Visible=false end
    if data.skeleton  then for _,l in ipairs(data.skeleton.lines) do l.Visible=false end end
    if data.weapon    then data.weapon.Visible=false end
    if data.circulartarget then 
        for _,l in ipairs(data.circulartarget.lines) do l.Visible=false end 
        for _,l in ipairs(data.circulartarget.trailLines) do l.Visible=false end
        for _,l in ipairs(data.circulartarget.neonGlowLines) do l.Visible=false end
    end
end

local function cleanup_instance(instance,data)
    pcall(function()
        if data.box then
            data.box.outline:Remove(); data.box.fill:Remove()
            for _,l in next,data.box.grad_lines      do l:Remove() end
            for _,l in next,data.box.fill_grad_lines  do l:Remove() end
            for _,l in next,data.box.corner_fill      do l:Remove() end
            for _,l in next,data.box.corner_outline   do l:Remove() end
            for _,l in next,data.box.box_3d_lines     do l:Remove() end
        end
        if data.healthbar  then 
            data.healthbar.background:Remove()
            for _,seg in ipairs(data.healthbar.segments) do seg:Remove() end
        end
        if data.healthtext then data.healthtext:Remove() end
        if data.name       then data.name:Remove() end
        if data.distance   then data.distance:Remove() end
        if data.tracer     then data.tracer.outline:Remove(); data.tracer.fill:Remove() end
        if data.skeleton   then for _,l in next,data.skeleton.lines do l:Remove() end end
        if data.weapon     then data.weapon:Remove() end
        if data.circulartarget then 
            for _,l in ipairs(data.circulartarget.lines) do l:Remove() end 
            for _,l in ipairs(data.circulartarget.trailLines) do l:Remove() end
            for _,l in ipairs(data.circulartarget.neonGlowLines) do l:Remove() end
        end
        if data.partConnAdd    then data.partConnAdd:Disconnect() end
        if data.partConnRemove then data.partConnRemove:Disconnect() end
        if data.sizeConns then for _,c in next,data.sizeConns do c:Disconnect() end end
    end)
end

local weaponAttrCache={}; local weaponNameCache={}
local function GetWeaponName(player)
    if not player then return "None" end
    local attr=player:GetAttribute("CurrentEquipped")
    if attr~=weaponAttrCache[player] then
        weaponAttrCache[player]=attr
        if attr then
            local ok,dec=pcall(function() return game:GetService("HttpService"):JSONDecode(attr) end)
            weaponNameCache[player]=(ok and dec and dec.Name) or "None"
        else weaponNameCache[player]="None" end
    end
    return weaponNameCache[player] or "None"
end

local function get_cached_screen_pos(cache,part)
    local c=cache[part]; if c then return c[1],c[2] end
    local pos,vis=WorldToViewportPoint(Camera,part.Position)
    local sp=Vector2.new(pos.X,pos.Y); cache[part]={sp,vis}; return sp,vis
end

RunService.RenderStepped:Connect(function(dt)
    if boxCfg.fillRotation then
        _rotAngle = (_rotAngle + dt * (boxCfg.rotationSpeed or 2)) % pi2
    end

    local camPos          = Camera.CFrame.Position
    local vp              = Camera.ViewportSize
    local teamCheck       = Toggles.ESPTeamCheck and Toggles.ESPTeamCheck.Value
    local rotOff1         = _rotAngle / pi2

    for instance,data in next,espinstances do
        if not instance or not instance.Parent then
            cleanup_instance(instance,data); espinstances[instance]=nil; continue
        end
        
        if instance == LP.Character then
            hide_all(data); continue
        end

        if instance:IsA("Model") and not instance.PrimaryPart then 
            local head = instance:FindFirstChild("Head")
            local torso = instance:FindFirstChild("HumanoidRootPart") or instance:FindFirstChild("Torso") or instance:FindFirstChild("UpperTorso")
            if head then instance.PrimaryPart = head elseif torso then instance.PrimaryPart = torso end
        end

        if teamCheck and isCharacterAlly(instance) then
            hide_all(data); continue
        end

        local healthAttr = instance:GetAttribute("Health")
        local maxHealthAttr = instance:GetAttribute("MaxHealth") or 100
        local isDeadAttr = instance:GetAttribute("Dead")

        if isDeadAttr == true or (healthAttr and healthAttr <= 0) then 
            hide_all(data)
            continue 
        end

        local needBox    = boxCfg.enabled      and data.box      ~=nil
        local needHp     = healthCfg.enabled   and data.healthbar~=nil
        local needHpTxt  = healthTextCfg.enabled and data.healthtext~=nil
        local needName   = nameCfg.enabled     and data.name     ~=nil
        local needDist   = distCfg.enabled     and data.distance ~=nil
        local needTracer = tracerCfg.enabled   and data.tracer   ~=nil
        local needSkel   = skeletonCfg.enabled and data.skeleton ~=nil
        local needWep    = weaponCfg.enabled   and data.weapon   ~=nil
        local needCirc   = circularTargetCfg.enabled and data.circulartarget ~=nil

        if data.box      and not needBox    then hideBox(data.box) end
        if data.healthbar and not needHp    then 
            data.healthbar.background.Visible=false
            for _,seg in ipairs(data.healthbar.segments) do seg.Visible=false end
        end
        if data.healthtext and not needHpTxt then data.healthtext.Visible=false end
        if data.name     and not needName   then data.name.Visible=false end
        if data.distance and not needDist   then data.distance.Visible=false end
        if data.tracer   and not needTracer then data.tracer.outline.Visible=false; data.tracer.fill.Visible=false end
        if data.skeleton and not needSkel   then for _,l in ipairs(data.skeleton.lines) do l.Visible=false end end
        if data.weapon   and not needWep    then data.weapon.Visible=false end
        if data.circulartarget then 
            if not needCirc then 
                for _,l in ipairs(data.circulartarget.lines) do l.Visible=false end 
                for _,l in ipairs(data.circulartarget.trailLines) do l.Visible=false end
                for _,l in ipairs(data.circulartarget.neonGlowLines) do l.Visible=false end
            end
        end

        if not(needBox or needHp or needHpTxt or needName or needDist or needTracer or needSkel or needWep or needCirc) then continue end

        local parts=ensure_character_parts(instance,data)
        local min2,max2,onscreen=nil,nil,false
        local c3d,on3d=nil,false

        local x0,y0,z0,x1,y1,z1=compute_world_aabb(parts)
        if x0 then
            min2,max2,onscreen=project_fixed_box(x0,y0,z0,x1,y1,z1)
            if needBox and boxCfg.type=="3D" then
                c3d,on3d=project_aabb_corners_3d(x0,y0,z0,x1,y1,z1)
            end
        end

        if data.box then
            if needBox and onscreen and min2 and max2 then
                local x,y = min2.X,min2.Y
                local w   = max2.X-min2.X
                local h   = max2.Y-min2.Y
                local cA  = boxCfg.colorA; local cB=boxCfg.colorB
                local fA  = boxCfg.fillColorA; local fB=boxCfg.fillColorB

                if boxCfg.type=="2D" then
                    if boxCfg.fillGradient then
                        drawFillGradient360(data.box.fill_grad_lines, x, y, w, h, fA, fB, _rotAngle)
                    else
                        for _,l in ipairs(data.box.fill_grad_lines) do l.Visible=false end
                    end
                    drawBoxOutlineGradient(data.box, x, y, w, h, cA, cB, rotOff1)
                    data.box.outline.Visible=false; data.box.fill.Visible=false
                    for _,l in ipairs(data.box.corner_fill)   do l.Visible=false end
                    for _,l in ipairs(data.box.corner_outline) do l.Visible=false end
                    for _,l in ipairs(data.box.box_3d_lines)   do l.Visible=false end

                elseif boxCfg.type=="Corner" then
                    for _,l in ipairs(data.box.grad_lines) do l.Visible=false end
                    data.box.outline.Visible=false; data.box.fill.Visible=false
                    if boxCfg.fillGradient then
                        drawFillGradient360(data.box.fill_grad_lines, x, y, w, h, fA, fB, _rotAngle)
                    else for _,l in ipairs(data.box.fill_grad_lines) do l.Visible=false end end
                    
                    local len=math.min(w,h)*.25
                    local corners={
                        {Vector2.new(x,y),     Vector2.new(x+len,y)  },
                        {Vector2.new(x,y),     Vector2.new(x,y+len)  },
                        {Vector2.new(x+w-len,y),Vector2.new(x+w,y)   },
                        {Vector2.new(x+w,y),   Vector2.new(x+w,y+len)},
                        {Vector2.new(x,y+h),   Vector2.new(x+len,y+h)},
                        {Vector2.new(x,y+h-len),Vector2.new(x,y+h)   },
                        {Vector2.new(x+w-len,y+h),Vector2.new(x+w,y+h)},
                        {Vector2.new(x+w,y+h-len),Vector2.new(x+w,y+h)},
                    }
                    for i=1,8 do
                        local t=(i-1)/8; local col=lerpColor(cA,cB,t)
                        data.box.corner_outline[i].From=corners[i][1]; data.box.corner_outline[i].To=corners[i][2]
                        data.box.corner_outline[i].Color=boxCfg.outline; data.box.corner_outline[i].Visible=true
                        data.box.corner_fill[i].From=corners[i][1]; data.box.corner_fill[i].To=corners[i][2]
                        data.box.corner_fill[i].Color=col; data.box.corner_fill[i].Visible=true
                    end
                    for _,l in ipairs(data.box.box_3d_lines) do l.Visible=false end

                elseif boxCfg.type=="3D" then
                    for _,l in ipairs(data.box.fill_grad_lines) do l.Visible=false end
                    for _,l in ipairs(data.box.grad_lines)      do l.Visible=false end
                    data.box.outline.Visible=false; data.box.fill.Visible=false
                    for _,l in ipairs(data.box.corner_fill)   do l.Visible=false end
                    for _,l in ipairs(data.box.corner_outline) do l.Visible=false end
                    if c3d and #c3d==8 then
                        for i=1,12 do
                            local e=BOX_3D_EDGES[i]
                            data.box.box_3d_lines[i].From=c3d[e[1]]; data.box.box_3d_lines[i].To=c3d[e[2]]
                            data.box.box_3d_lines[i].Color=lerpColor(cA,cB,(i-1)/12)
                            data.box.box_3d_lines[i].Visible=on3d
                        end
                    else for _,l in ipairs(data.box.box_3d_lines) do l.Visible=false end end
                end
            else hideBox(data.box) end
        end

        if data.healthbar then
            local bg = data.healthbar.background
            local segs = data.healthbar.segments
            if needHp and onscreen and min2 and max2 and healthAttr then
                local x = min2.X - 6
                local y = min2.Y
                local w = 3
                local h = max2.Y - min2.Y
                
                local maxHp = maxHealthAttr > 0 and maxHealthAttr or 100
                local hpFraction = clamp(healthAttr / maxHp, 0, 1)
                
                bg.Position = Vector2.new(x - 1, y - 1)
                bg.Size = Vector2.new(w + 2, h + 2)
                bg.Visible = true

                local barHeight = h * hpFraction
                local startY = y + (h - barHeight)
                
                local activeSegCount = math.clamp(math.floor(MAX_HP_SEGMENTS * hpFraction), 1, MAX_HP_SEGMENTS)
                local segH = barHeight / activeSegCount

                for i = 1, MAX_HP_SEGMENTS do
                    local segLine = segs[i]
                    if i <= activeSegCount then
                        local segmentFraction = (i - 0.5) / MAX_HP_SEGMENTS
                        segLine.Color = lerpColor(healthCfg.bottomColor, healthCfg.topColor, segmentFraction)
                        
                        local py1 = startY + (i - 1) * segH
                        local py2 = startY + i * segH
                        
                        segLine.From = Vector2.new(x + w * 0.5, py1)
                        segLine.To = Vector2.new(x + w * 0.5, py2)
                        segLine.Thickness = w
                        segLine.Visible = true
                    else
                        segLine.Visible = false
                    end
                end
            else
                bg.Visible = false
                for _,seg in ipairs(segs) do seg.Visible = false end
            end
        end

        if data.healthtext then
            if needHpTxt and onscreen and min2 and max2 and healthAttr then
                local currentHp = math.floor(healthAttr + 0.5)
                local maxHp = maxHealthAttr > 0 and maxHealthAttr or 100
                
                data.healthtext.Text = tostring(currentHp)
                data.healthtext.Size = healthTextCfg.size
                data.healthtext.Color = healthTextCfg.color
                
                local textX = max2.X + 4
                local textY = min2.Y + (max2.Y - min2.Y) * (1 - (healthAttr / maxHp)) - 4
                data.healthtext.Position = Vector2.new(textX, textY)
                data.healthtext.Visible = true
            else
                data.healthtext.Visible = false
            end
        end

        if data.name then
            if needName and onscreen and min2 and max2 then
                data.name.Text=instance.Name; data.name.Size=nameCfg.size; data.name.Color=nameCfg.fill
                data.name.Position=Vector2.new((min2.X+max2.X)*.5,min2.Y-15); data.name.Visible=true
            else data.name.Visible=false end
        end

        if data.distance then
            if needDist and onscreen and min2 and max2 then
                local dist=999
                if instance:IsA("Model") and instance.PrimaryPart then dist=(camPos-instance.PrimaryPart.Position).Magnitude
                elseif instance:IsA("BasePart") then dist=(camPos-instance.Position).Magnitude end
                data.distance.Text=tostring(floor(dist)).."m"; data.distance.Size=distCfg.size
                data.distance.Color=distCfg.color
                data.distance.Position=Vector2.new((min2.X+max2.X)*.5,max2.Y+2); data.distance.Visible=true
            else data.distance.Visible=false end
        end

        if data.weapon then
            if needWep and onscreen and min2 and max2 then
                if not data.player then data.player=Players:GetPlayerFromCharacter(instance) end
                local wn=data.player and GetWeaponName(data.player) or "None"
                data.weapon.Text="["..wn.."]"; data.weapon.Size=weaponCfg.size or 13
                data.weapon.Color=weaponCfg.fill
                data.weapon.Position=Vector2.new((min2.X+max2.X)*.5,max2.Y+15)
                data.weapon.Center=true; data.weapon.Visible=true
            else data.weapon.Visible=false end
        end

        if data.tracer then
            if needTracer and onscreen and min2 and max2 then
                local from_pos
                if tracerCfg.from=="mouse" then local ml=UserInputService:GetMouseLocation(); from_pos=Vector2.new(ml.X,ml.Y)
                elseif tracerCfg.from=="top" then from_pos=Vector2.new(vp.X/2,0)
                elseif tracerCfg.from=="center" then from_pos=Vector2.new(vp.X/2,vp.Y/2)
                else from_pos=Vector2.new(vp.X/2,vp.Y) end
                local to_pos=(min2+max2)/2
                local dist=0
                if instance:IsA("Model") and instance.PrimaryPart then dist=clamp((camPos-instance.PrimaryPart.Position).Magnitude/200,0,1) end
                local col=lerpColor(tracerCfg.fillA,tracerCfg.fillB,dist)
                data.tracer.outline.From=from_pos; data.tracer.outline.To=to_pos; data.tracer.outline.Color=tracerCfg.outline; data.tracer.outline.Visible=true
                data.tracer.fill.From=from_pos; data.tracer.fill.To=to_pos; data.tracer.fill.Color=col; data.tracer.fill.Visible=true
            else data.tracer.outline.Visible=false; data.tracer.fill.Visible=false end
        end

        if data.skeleton then
            if needSkel then
                local bp=data.skeleton.bone_parts; local lines=data.skeleton.lines; local sc=data.skeleton.screenCache
                for k in next,sc do sc[k]=nil end
                local anyDrawn = false
                for i=1,#bp do
                    local pair=bp[i]; local pA,pB=pair[1],pair[2]; local line=lines[i]
                    if pA and pB and pA.Parent and pB.Parent then
                        local posA,vA=get_cached_screen_pos(sc,pA); local posB,vB=get_cached_screen_pos(sc,pB)
                        if vA or vB then
                            line.From=posA; line.To=posB
                            line.Color=lerpColor(skeletonCfg.colorA,skeletonCfg.colorB,(i-1)/#bp)
                            line.Thickness=skeletonCfg.thickness; line.Visible=true
                            anyDrawn = true
                        else line.Visible=false end
                    else line.Visible=false end
                end
                if not anyDrawn then for _,l in ipairs(lines) do l.Visible=false end end
            else for _,l in ipairs(data.skeleton.lines) do l.Visible=false end end
        end

        if data.circulartarget then
            local ct = data.circulartarget
            local head = instance:FindFirstChild("Head")
            local root = instance:IsA("Model") and instance.PrimaryPart or instance:FindFirstChild("HumanoidRootPart") or head
            
            if needCirc and head and root then
                local speed = 2.0 
                if ct.movingUp then
                    ct.alpha = ct.alpha + dt * speed
                    if ct.alpha >= 1 then ct.alpha = 1; ct.movingUp = false end
                else
                    ct.alpha = ct.alpha - dt * speed
                    if ct.alpha <= 0 then ct.alpha = 0; ct.movingUp = true end
                end

                local footPos = root.Position - Vector3.new(0, (root.Size.Y * 0.8) + 1.2, 0)
                local headPos = head.Position + Vector3.new(0, 0.3, 0)
                local currentWorldPos = footPos:Lerp(headPos, ct.alpha)
                
                table.insert(ct.trailHistory, 1, currentWorldPos)
                if #ct.trailHistory > #ct.trailLines then table.remove(ct.trailHistory) end

                for i = 1, #ct.trailLines do
                    local trailLine = ct.trailLines[i]
                    local glowLine = ct.neonGlowLines[i]
                    local p1 = ct.trailHistory[i]
                    local p2 = ct.trailHistory[i + 1]
                    
                    if p1 and p2 then
                        local s1, v1 = WorldToViewportPoint(Camera, p1)
                        local s2, v2 = WorldToViewportPoint(Camera, p2)
                        if v1 or v2 then
                            local fadeFactor = clamp(1 - (i / #ct.trailLines), 0.05, 1)
                            
                            glowLine.From = Vector2.new(s1.X, s1.Y)
                            glowLine.To = Vector2.new(s2.X, s2.Y)
                            glowLine.Color = circularTargetCfg.color
                            glowLine.Transparency = fadeFactor * 0.35
                            glowLine.Visible = true

                            trailLine.From = Vector2.new(s1.X, s1.Y)
                            trailLine.To = Vector2.new(s2.X, s2.Y)
                            trailLine.Color = circularTargetCfg.color
                            trailLine.Transparency = fadeFactor * 0.85
                            trailLine.Visible = true
                        else
                            trailLine.Visible = false; glowLine.Visible = false
                        end
                    else
                        trailLine.Visible = false; glowLine.Visible = false
                    end
                end

                local R = 2.2
                local SEGS = ct.segments
                local col = circularTargetCfg.color
                for i = 1, SEGS do
                    local aA = pi2 * ((i - 1) / SEGS)
                    local aB = pi2 * (i / SEGS)
                    local wA = currentWorldPos + Vector3.new(cos(aA) * R, 0, sin(aA) * R)
                    local wB = currentWorldPos + Vector3.new(cos(aB) * R, 0, sin(aB) * R)
                    local sA, vA = WorldToViewportPoint(Camera, wA)
                    local sB, vB = WorldToViewportPoint(Camera, wB)
                    local line = ct.lines[i]
                    if vA or vB then
                        line.From = Vector2.new(sA.X, sA.Y)
                        line.To = Vector2.new(sB.X, sB.Y)
                        line.Color = col
                        line.Visible = true
                    else
                        line.Visible = false
                    end
                end
            else
                for _,l in ipairs(ct.lines) do l.Visible=false end
                for _,l in ipairs(ct.trailLines) do l.Visible=false end
                for _,l in ipairs(ct.neonGlowLines) do l.Visible=false end
            end
        end
    end
end)

for k,v in next,espfunctions do esplib[k]=v end

local function updateESPSettings()
    local bt=Options.ESPBoxType.Value
    if bt=="Disabled" then esplib.box.enabled=false
    else esplib.box.enabled=Toggles.ESPEnabled.Value; esplib.box.type=bt:gsub(" Box","") end
    esplib.box.colorA        = Options.ESPBoxColorA.Value
    esplib.box.colorB        = Options.ESPBoxColorB.Value
    esplib.box.fillGradient  = Toggles.ESPBoxFillGradient.Value
    esplib.box.fillColorA    = Options.ESPFillColorA.Value
    esplib.box.fillColorB    = Options.ESPFillColorB.Value
    esplib.box.fillRotation  = Toggles.ESPBoxFillRotation.Value
    esplib.box.rotationSpeed = Options.ESPBoxRotationSpeed.Value
    esplib.name.enabled      = Toggles.ESPEnabled.Value and Toggles.ESPName.Value
    esplib.name.fill         = Options.ESPNameColor.Value
    esplib.healthbar.enabled     = Toggles.ESPEnabled.Value and Toggles.ESPHealth.Value
    esplib.healthbar.topColor    = Options.ESPHealthTopColor.Value
    esplib.healthbar.bottomColor = Options.ESPHealthBottomColor.Value
    esplib.healthtext.enabled    = Toggles.ESPEnabled.Value and Toggles.ESPHealthText.Value
    esplib.healthtext.color      = Options.ESPHealthTextColor.Value
    esplib.distance.enabled      = Toggles.ESPEnabled.Value and Toggles.ESPDistance.Value
    esplib.distance.color        = Options.ESPDistanceColor.Value
    esplib.tracer.enabled        = Toggles.ESPEnabled.Value and Toggles.ESPTracer.Value
    esplib.tracer.fillA          = Options.ESPTracerColor.Value
    esplib.tracer.fillB          = Options.ESPTracerColorB.Value
    esplib.tracer.from           = Options.ESPTracerOrigin.Value:lower()
    esplib.skeleton.enabled      = Toggles.ESPEnabled.Value and Toggles.ESPSkeleton.Value
    esplib.skeleton.colorA       = Options.ESPSkeletonColorA.Value
    esplib.skeleton.colorB       = Options.ESPSkeletonColorB.Value
    esplib.weapon.enabled        = Toggles.ESPEnabled.Value and Toggles.ESPWeapon.Value
    esplib.weapon.fill           = Options.ESPWeaponColor and Options.ESPWeaponColor.Value or Color3.new(1,1,1)
    esplib.circulartarget.enabled = Toggles.ESPEnabled.Value and Toggles.ESPCircularTarget.Value
    esplib.circulartarget.color   = Options.ESPCircularTargetColor.Value
end

local espCharacters={}

local function addEspToCharacter(character)
    if not character or espCharacters[character] then return end
    if character == LP.Character then return end
    
    esplib.add_box(character)
    esplib.add_name(character)
    esplib.add_healthbar(character)
    esplib.add_healthtext(character)
    esplib.add_distance(character)
    esplib.add_tracer(character)
    esplib.add_skeleton(character, {thickness=2})
    esplib.add_weapon(character)
    esplib.add_circulartarget(character)
    
    espCharacters[character]=true
end

local function removeEspFromCharacter(character)
    if character then
        if espinstances[character] then
            cleanup_instance(character, espinstances[character])
            espinstances[character] = nil
        end
        espCharacters[character]=nil
    end
end

local charactersFolder = Workspace:WaitForChild("Characters", 5)

local function scanCharactersFolder()
    if not charactersFolder then return end
    
    local function processContainer(container)
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("Model") then
                if child:GetAttribute("Health") ~= nil or child:FindFirstChild("Head") then
                    addEspToCharacter(child)
                end
                processContainer(child)
            end
        end
    end
    
    processContainer(charactersFolder)
end

scanCharactersFolder()

if charactersFolder then
    charactersFolder.DescendantAdded:Connect(function(descendant)
        if descendant:IsA("Model") then
            task.wait(0.1)
            if descendant:GetAttribute("Health") ~= nil or descendant:FindFirstChild("Head") then
                addEspToCharacter(descendant)
            end
        end
    end)

    charactersFolder.DescendantRemoving:Connect(function(descendant)
        if descendant:IsA("Model") then
            removeEspFromCharacter(descendant)
        end
    end)
end

local function refreshAllCharacters()
    for c in next,espCharacters do removeEspFromCharacter(c) end
    scanCharactersFolder()
end

local function onChange() updateESPSettings(); refreshAllCharacters() end
Toggles.ESPEnabled:OnChanged(onChange); Toggles.ESPTeamCheck:OnChanged(onChange)
Options.ESPBoxType:OnChanged(updateESPSettings)
Options.ESPBoxColorA:OnChanged(updateESPSettings); Options.ESPBoxColorB:OnChanged(updateESPSettings)
Toggles.ESPBoxFillGradient:OnChanged(updateESPSettings)
Options.ESPFillColorA:OnChanged(updateESPSettings); Options.ESPFillColorB:OnChanged(updateESPSettings)
Toggles.ESPBoxFillRotation:OnChanged(updateESPSettings); Options.ESPBoxRotationSpeed:OnChanged(updateESPSettings)
Toggles.ESPName:OnChanged(updateESPSettings); Options.ESPNameColor:OnChanged(updateESPSettings)
Toggles.ESPHealth:OnChanged(updateESPSettings)
Options.ESPHealthTopColor:OnChanged(updateESPSettings); Options.ESPHealthBottomColor:OnChanged(updateESPSettings)
Toggles.ESPHealthText:OnChanged(updateESPSettings)
Options.ESPHealthTextColor:OnChanged(updateESPSettings)
Toggles.ESPDistance:OnChanged(updateESPSettings)
Options.ESPDistanceColor:OnChanged(updateESPSettings)
Toggles.ESPTracer:OnChanged(updateESPSettings)
Options.ESPTracerColor:OnChanged(updateESPSettings); Options.ESPTracerColorB:OnChanged(updateESPSettings)
Options.ESPTracerOrigin:OnChanged(updateESPSettings)
Toggles.ESPSkeleton:OnChanged(updateESPSettings)
Options.ESPSkeletonColorA:OnChanged(updateESPSettings); Options.ESPSkeletonColorB:OnChanged(updateESPSettings)
Toggles.ESPWeapon:OnChanged(updateESPSettings)
if Options.ESPWeaponColor then Options.ESPWeaponColor:OnChanged(updateESPSettings) end
Toggles.ESPCircularTarget:OnChanged(updateESPSettings); Options.ESPCircularTargetColor:OnChanged(updateESPSettings)

updateESPSettings()

Players.PlayerRemoving:Connect(function(p)
    if priorityTargetName and p.Name == priorityTargetName then
        priorityTargetName = nil
        pcall(function()
            Options.RagePriorityTarget:SetValues(refreshPriorityList())
            Options.RagePriorityTarget:SetValue("[ AUTO ]")
        end)
    end
end)

-- =========================================================================
-- [ FOV CIRCLES ]
-- =========================================================================

local SilentFovCircle = Drawing.new("Circle")
SilentFovCircle.NumSides = 128
SilentFovCircle.Thickness = 1
SilentFovCircle.Filled = false
SilentFovCircle.Visible = false

local AimbotFovCircle = Drawing.new("Circle")
AimbotFovCircle.NumSides = 128
AimbotFovCircle.Thickness = 1
AimbotFovCircle.Filled = false
AimbotFovCircle.Visible = false

task.spawn(function()
    while task.wait(5) do
        pcall(function()
            if not SilentFovCircle or not pcall(function() return SilentFovCircle.Visible end) then
                SilentFovCircle = Drawing.new("Circle")
                SilentFovCircle.NumSides = 128
                SilentFovCircle.Thickness = 1
                SilentFovCircle.Filled = false
            end
            if not AimbotFovCircle or not pcall(function() return AimbotFovCircle.Visible end) then
                AimbotFovCircle = Drawing.new("Circle")
                AimbotFovCircle.NumSides = 128
                AimbotFovCircle.Thickness = 1
                AimbotFovCircle.Filled = false
            end
        end)
    end
end)

-- =========================================================================
-- [ TARGET SYSTEM ]
-- =========================================================================

local SilentTarget = nil
local AimbotTarget = nil
local RageTarget = nil
local CubeSmartTarget = nil
local lockedTargetInstance = nil

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local frameCounter = 0

local function isVisible(target)
    local ignoreList = {LP.Character}
    local myTeam = get_player_team(LP)
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and get_player_team(p) == myTeam and p.Character then
            table.insert(ignoreList, p.Character)
        end
    end
    rayParams.FilterDescendantsInstances = ignoreList
    local origin = Workspace.CurrentCamera.CFrame.Position
    local direction = target.Position - origin
    local result = Workspace:Raycast(origin, direction, rayParams)
    if result then
        local hitModel = result.Instance:FindFirstAncestorOfClass("Model")
        local hitPlayer = Players:GetPlayerFromCharacter(hitModel)
        if hitPlayer and hitPlayer.Character == target.Parent then return true end
        return false
    end
    return true
end

local function getMemesenseActive()
    local memesenseActive = Toggles.MemesenseMainToggle and Toggles.MemesenseMainToggle.Value
    if Options.MemesenseKeybind then
        local kState = Options.MemesenseKeybind:GetState()
        if Options.MemesenseKeybind.Value ~= "None" and Options.MemesenseKeybind.Value ~= "Always" and Options.MemesenseKeybind.Value ~= "Toggle" then
            memesenseActive = kState
        end
    end
    return memesenseActive
end

local function isEnemy(char)
    if not char then return false end
    local lchar = LP.Character
    if not lchar then return false end
    local myHasVest = hasVestDetails(lchar)
    local targetHasVest = hasVestDetails(char)
    if myHasVest then return not targetHasVest
    else return targetHasVest end
end

local function FindAllTargets()
    local camera = Workspace.CurrentCamera
    local lchar = LP.Character
    if not lchar then return end
    local myTeam = get_player_team(LP)
    local screenCenter = camera.ViewportSize / 2
    local sDist, sClose = math.huge, nil
    local rDist, rClose = math.huge, nil
    local cDist, cClose = math.huge, nil
    local memesenseActive = getMemesenseActive()

    local charsFolder = Workspace:FindFirstChild("Characters")
    if not charsFolder then return end

    local allChars = {}
    for _, obj in ipairs(charsFolder:GetDescendants()) do
        if obj:IsA("Model") then
            local head = obj:FindFirstChild("Head")
            local root = obj:FindFirstChild("HumanoidRootPart")
            if (head or root) and obj ~= lchar then
                local isDead = obj:GetAttribute("Dead")
                    or obj:GetAttribute("Invincible")
                local hp = obj:GetAttribute("Health")
                if not isDead and (hp == nil or hp > 0) then
                    table.insert(allChars, obj)
                end
            end
        end
    end

    if memesenseActive then
        local chosenPartName = Options.CubeHitPart.Value or "Head"

        if lockedTargetInstance and lockedTargetInstance.Parent then
            local charModel = lockedTargetInstance.Parent
            local isDead = charModel:GetAttribute("Dead")
                or charModel:GetAttribute("Invincible")
            local hp = charModel:GetAttribute("Health")
            if isDead or (hp and hp <= 0) then
                lockedTargetInstance = nil
            elseif Toggles.CubeVisibleCheck and Toggles.CubeVisibleCheck.Value then
                if not isVisible(lockedTargetInstance) then
                    lockedTargetInstance = nil
                end
            end
        else
            lockedTargetInstance = nil
        end

        local bestTarget = lockedTargetInstance
        local bestDist = math.huge
        if lockedTargetInstance then
            local bp = lockedTargetInstance.Parent:FindFirstChild(chosenPartName) or lockedTargetInstance
            if bp then bestDist = (camera.CFrame.Position - bp.Position).Magnitude end
        end

        for _, char in ipairs(allChars) do
            if not isEnemy(char) then continue end
            local targetPart = char:FindFirstChild(chosenPartName)
                or char:FindFirstChild("Head")
                or char:FindFirstChild("HumanoidRootPart")
            if not targetPart then continue end

            local passVis = true
            if Toggles.CubeVisibleCheck and Toggles.CubeVisibleCheck.Value then
                if not isVisible(targetPart) then passVis = false end
            end
            if passVis then
                local dist = (camera.CFrame.Position - targetPart.Position).Magnitude
                if dist < bestDist then
                    bestDist = dist
                    bestTarget = targetPart
                end
            end
        end
        lockedTargetInstance = bestTarget
        cClose = bestTarget
    else
        lockedTargetInstance = nil
    end

    for _, char in ipairs(allChars) do
        if not isEnemy(char) then continue end

        if Toggles.Ragebot and Toggles.Ragebot.Value then
            local rPart = char:FindFirstChild(Options.RageHitPart.Value)
                or char:FindFirstChild("Head")
                or char:FindFirstChild("HumanoidRootPart")
            if rPart then
                local _, rOnScreen = camera:WorldToViewportPoint(rPart.Position)
                local alive = true
                if Toggles.RagebotVisibleCheck and Toggles.RagebotVisibleCheck.Value and not rOnScreen then
                    alive = false
                end
                if alive and Toggles.RagebotWallCheck and Toggles.RagebotWallCheck.Value then
                    if not isVisible(rPart) then alive = false end
                end
                if alive then
                    local rd = (camera.CFrame.Position - rPart.Position).Magnitude
                    local p = Players:GetPlayerFromCharacter(char)
                    if priorityTargetName and p and p.Name == priorityTargetName then
                        rClose = rPart
                        rDist  = 0
                    else
                        if rd < rDist and rDist > 0 then
                            rDist  = rd
                            rClose = rPart
                        end
                    end
                end
            end
        end

        if Toggles.SilentAim and Toggles.SilentAim.Value then
            local silentPartName = Options.SilentHitPart and Options.SilentHitPart.Value or "Head"
            local sPart = char:FindFirstChild(silentPartName)
                or char:FindFirstChild("Head")
                or char:FindFirstChild("HumanoidRootPart")
            if sPart then
                local sScreenPos, sOnScreen = camera:WorldToViewportPoint(sPart.Position)
                if sOnScreen then
                    local sd = (Vector2.new(sScreenPos.X, sScreenPos.Y) - screenCenter).Magnitude
                    local maxRadius = (Toggles.SilentUseFovCircle and Toggles.SilentUseFovCircle.Value)
                        and (Options.SilentFovCircleRadius and Options.SilentFovCircleRadius.Value or 50)
                        or 999999
                    if sd <= maxRadius then
                        local wallOk = (Toggles.SilentWallbang and Toggles.SilentWallbang.Value) or isVisible(sPart)
                        if wallOk and sd < sDist then
                            sDist = sd; sClose = sPart
                        end
                    end
                end
            end
        end
    end

    SilentTarget    = sClose
    RageTarget      = rClose
    CubeSmartTarget = cClose
end

-- =========================================================================
-- [ SHOW TARGET SYSTEM ]
-- =========================================================================

local ShowTargetHitMarkerLines = {}
for i = 1, 4 do
    local l = Drawing.new("Line")
    l.Thickness = 2
    l.Transparency = 1
    l.Visible = false
    ShowTargetHitMarkerLines[i] = l
end

local ShowTargetConnectorLine = Drawing.new("Line")
ShowTargetConnectorLine.Thickness = 1.5
ShowTargetConnectorLine.Transparency = 1
ShowTargetConnectorLine.Visible = false

RunService.RenderStepped:Connect(function()
    pcall(function()
        local cam = Workspace.CurrentCamera
        local memesenseActive = getMemesenseActive()
        local showTargetEnabled = memesenseActive and (Toggles.ShowTargetPlayer and Toggles.ShowTargetPlayer.Value)
        local targetMode = Options.ShowTargetMode and Options.ShowTargetMode.Value or "Crosshair"
        local absoluteClosestPart = nil
        local minAbsoluteDist = math.huge
        local myTeam = get_player_team(LP)
        local chosenPartName = Options.CubeHitPart and Options.CubeHitPart.Value or "Head"

        if showTargetEnabled then
            for _, v in ipairs(Players:GetPlayers()) do
                if v ~= LP then
                    local char = v.Character
                    if char then
                        local hum = char:FindFirstChildOfClass("Humanoid")
                        local isDead = char:GetAttribute("Dead") or char:GetAttribute("Invincible") or (hum and hum.Health <= 0)
                        if not isDead then
                            local vTeam = get_player_team(v)
                            if myTeam ~= vTeam then
                                local pPart = char:FindFirstChild(chosenPartName) or char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
                                if pPart then
                                    local dist = (cam.CFrame.Position - pPart.Position).Magnitude
                                    if dist < minAbsoluteDist then
                                        minAbsoluteDist = dist
                                        absoluteClosestPart = pPart
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        local lineVisible = false
        local crosshairVisible = false

        if showTargetEnabled and absoluteClosestPart and absoluteClosestPart.Parent then
            local screenPos, onScreen = cam:WorldToViewportPoint(absoluteClosestPart.Position)
            local center = Vector2.new(screenPos.X, screenPos.Y)
            local currentTick = tick()

            if targetMode == "Crosshair" then
                local crossCol = Options.ShowTargetCrosshairColor and Options.ShowTargetCrosshairColor.Value or Color3.fromRGB(0, 255, 255)
                local pulseFactor = 1 + 0.3 * math.sin(currentTick * math.pi * 2)
                local baseSize = 16 * pulseFactor
                local gap = 5 * pulseFactor
                local spinAngle = math.rad((currentTick * 180) % 360)
                local baseAngles = {0, math.pi/2, math.pi, (3*math.pi)/2}
                for j = 1, 4 do
                    local line = ShowTargetHitMarkerLines[j]
                    line.Color = crossCol
                    line.Thickness = 2
                    local totalAngle = spinAngle + baseAngles[j]
                    local cosA = math.cos(totalAngle)
                    local sinA = math.sin(totalAngle)
                    line.From = center + Vector2.new(cosA * gap, sinA * gap)
                    line.To = center + Vector2.new(cosA * (gap + baseSize), sinA * (gap + baseSize))
                    line.Visible = true
                end
                crosshairVisible = true
            elseif targetMode == "Line" then
                local lineCol = Options.ShowTargetLineColor and Options.ShowTargetLineColor.Value or Color3.fromRGB(0, 255, 255)
                local viewportCenter = cam.ViewportSize / 2
                ShowTargetConnectorLine.From = viewportCenter
                ShowTargetConnectorLine.To = center
                ShowTargetConnectorLine.Color = lineCol
                ShowTargetConnectorLine.Visible = true
                lineVisible = true
            end
        end

        if not crosshairVisible then
            for j = 1, 4 do ShowTargetHitMarkerLines[j].Visible = false end
        end
        if not lineVisible then ShowTargetConnectorLine.Visible = false end
        if not showTargetEnabled then
            for j = 1, 4 do ShowTargetHitMarkerLines[j].Visible = false end
            ShowTargetConnectorLine.Visible = false
        end
    end)
end)

-- =========================================================================
-- [ MAIN RENDER LOOP ]
-- =========================================================================

RunService.RenderStepped:Connect(function()
    frameCounter = frameCounter + 1
    local cam = Workspace.CurrentCamera
    local viewportCenter = cam.ViewportSize / 2

    pcall(function()
        SilentFovCircle.Position = viewportCenter
        SilentFovCircle.Radius = Options.SilentFovCircleRadius and Options.SilentFovCircleRadius.Value or 50
        SilentFovCircle.Color = Options.SilentFovColor and Options.SilentFovColor.Value or Color3.fromRGB(255, 0, 0)
        SilentFovCircle.Visible = Toggles.SilentAim and Toggles.SilentAim.Value and Toggles.SilentUseFovCircle and Toggles.SilentUseFovCircle.Value
        AimbotFovCircle.Position = viewportCenter
        AimbotFovCircle.Radius = Options.AimbotFovCircleRadius and Options.AimbotFovCircleRadius.Value or 50
        AimbotFovCircle.Color = Options.AimbotFovColor and Options.AimbotFovColor.Value or Color3.fromRGB(0, 255, 0)
        AimbotFovCircle.Visible = Toggles.Aimbot and Toggles.Aimbot.Value and Toggles.AimbotUseFovCircle and Toggles.AimbotUseFovCircle.Value
    end)

    if frameCounter % 2 == 0 then FindAllTargets() end

    local memesenseActive = getMemesenseActive()
    local targetToPull = nil

    if memesenseActive and CubeSmartTarget then
        targetToPull = CubeSmartTarget
    end

    if targetToPull and targetToPull.Parent then
        pcall(function()
            cam.CFrame = CFrame.new(cam.CFrame.Position, targetToPull.Position)
        end)
    end
end)

-- =========================================================================
-- [ CUBE CHECKER - RAINBOW MODE ]
-- =========================================================================

local BulletImpactV1Part = Instance.new("Part")
BulletImpactV1Part.Name = "CubeChecker_Physical"
BulletImpactV1Part.Size = Vector3.new(1.5, 1.5, 0.01)
BulletImpactV1Part.Anchored = true
BulletImpactV1Part.CanCollide = false
BulletImpactV1Part.CanQuery = false
BulletImpactV1Part.CanTouch = false
BulletImpactV1Part.Material = Enum.Material.Neon
BulletImpactV1Part.Transparency = 0.98
BulletImpactV1Part.Parent = Workspace

local selectionBox = Instance.new("SelectionBox")
selectionBox.Adornee = BulletImpactV1Part
selectionBox.Color3 = Color3.fromRGB(255, 0, 0)
selectionBox.LineThickness = 0.04
selectionBox.Transparency = 0.2
selectionBox.Parent = BulletImpactV1Part

local impactRayParams = RaycastParams.new()
impactRayParams.FilterType = Enum.RaycastFilterType.Exclude
impactRayParams.IgnoreWater = true

RunService.RenderStepped:Connect(function()
    pcall(function()
        local cam = Workspace.CurrentCamera
        if not cam then return end
        local memesenseActive = getMemesenseActive()
        local enabled = memesenseActive and (Toggles.BulletImpactV1Enabled and Toggles.BulletImpactV1Enabled.Value)
        BulletImpactV1Part.Parent = enabled and Workspace or nil

        if enabled then
            local sizeVal = Options.BulletImpactV1Size and Options.BulletImpactV1Size.Value or 1.5
            local maxDist = Options.BulletImpactV1Dist and Options.BulletImpactV1Dist.Value or 20
            BulletImpactV1Part.Size = Vector3.new(sizeVal, sizeVal, 0.01)

            local userColor = Options.BulletImpactV1Color and Options.BulletImpactV1Color.Value or Color3.fromRGB(255, 0, 0)

            if Toggles.BulletImpactV1Rainbow and Toggles.BulletImpactV1Rainbow.Value then
                local hue = (tick() % 5) / 5
                userColor = Color3.fromHSV(hue, 1, 1)
            end

            local origin = cam.CFrame.Position
            local direction = cam.CFrame.LookVector * maxDist
            impactRayParams.FilterDescendantsInstances = {LP.Character, BulletImpactV1Part}
            local result = Workspace:Raycast(origin, direction, impactRayParams)

            if result then
                BulletImpactV1Part.Parent = Workspace
                BulletImpactV1Part.CFrame = CFrame.lookAt(result.Position + (result.Normal * 0.02), result.Position + result.Normal)
                if CubeSmartTarget and memesenseActive and Toggles.CubeAimbotEnabled.Value then
                    BulletImpactV1Part.Color = Color3.fromRGB(0, 255, 0)
                    selectionBox.Color3 = Color3.fromRGB(0, 255, 0)
                else
                    BulletImpactV1Part.Color = userColor
                    selectionBox.Color3 = userColor
                end
            else
                BulletImpactV1Part.Parent = nil
            end
        end
    end)
end)

-- =========================================================================
-- [ GC HOOKS ]
-- =========================================================================

local original = {}
local firerateobjs = {}
local SendFunc = nil
local getCurrentEquipped = nil

pcall(function()
    for _, obj in next, getgc(true) do
        if type(obj) == "table" and rawget(obj, "FireRate") then
            pcall(function()
                table.insert(original, table.clone(obj))
                table.insert(firerateobjs, obj)
            end)
        end
        if type(obj) == "table" and rawget(obj, "setWeaponRecoil") then
            pcall(function()
                local oldSetWeaponRecoil
                oldSetWeaponRecoil = hookfunction(obj.setWeaponRecoil, function(...)
                    if Toggles.NoRecoil.Value then return end
                    return oldSetWeaponRecoil(...)
                end)
            end)
        end
        if type(obj) == "function" and debug.getinfo(obj).name == "calculateRecoilOffset" then
            pcall(function()
                local calculateRecoilOffset
                calculateRecoilOffset = hookfunction(obj, function(...)
                    if Toggles.NoRecoil.Value then return UDim2.new() end
                    return calculateRecoilOffset(...)
                end)
            end)
        end
        if type(obj) == "table" and rawget(obj, "weaponKick") then
            pcall(function()
                local oldweaponkick
                oldweaponkick = hookfunction(obj.weaponKick, function(p1, p2)
                    if Toggles.NoRecoil.Value then return end
                    return oldweaponkick(p1, p2)
                end)
            end)
        end
        if type(obj) == "table" and rawget(obj, "getTrueSpread") then
            pcall(function()
                local oldgettruespread
                oldgettruespread = hookfunction(obj.getTrueSpread, function(p1)
                    if Toggles.NoSpread.Value then return 0 end
                    return oldgettruespread(p1)
                end)
            end)
        end
        if type(obj) == "function" and debug.getinfo(obj).name == "Flash" then
            pcall(function()
                local oldflash
                oldflash = hookfunction(obj, function(...)
                    if Toggles.Antiflashbang.Value then return end
                    return oldflash(...)
                end)
            end)
        end
        if type(obj) == "function" and debug.getinfo(obj).name == "CreateVoxel" and debug.getupvalue(obj, 1) and tostring(debug.getupvalue(obj, 1)) == "Smoke" then
            pcall(function()
                local oldsmoke
                oldsmoke = hookfunction(obj, function(...)
                    if Toggles.Antismoke.Value then return end
                    return oldsmoke(...)
                end)
            end)
        end
        if type(obj) == "table" and rawget(obj, "shoot") and typeof(obj.shoot) == "function" then
            pcall(function()
                for _, uv in pairs(debug.getupvalues(obj.shoot)) do
                    if type(uv) == "table" and rawget(uv, "Inventory") and rawget(uv.Inventory, "ShootWeapon") then
                        SendFunc = uv.Inventory.ShootWeapon.Send
                        break
                    end
                end
            end)
        end
        if type(obj) == 'table' and rawget(obj, "getCurrentEquipped") then
            pcall(function() getCurrentEquipped = obj.getCurrentEquipped end)
        end
    end
end)

local function getEquipped()
    local success, result = pcall(function()
        return debug.getupvalue(getCurrentEquipped, 1).CurrentEquipped
    end)
    if not success then return nil end
    return result
end

local Weapon = nil

task.spawn(function()
    while task.wait(1) do
        pcall(function()
            if getEquipped then Weapon = getEquipped() end
        end)
    end
end)

-- =========================================================================
-- [ TRACER SYSTEM ]
-- =========================================================================

local function createTracerBean(startPos, endPos)
    if not Toggles.BulletTracers or not Toggles.BulletTracers.Value then return end
    if not startPos or not endPos then return end

    local style = Options.TracerStyle and Options.TracerStyle.Value or "Block"
    local tracerColor = Options.BulletTracersColor and Options.BulletTracersColor.Value or Color3.fromRGB(0, 170, 255)

    if Toggles.TracerRainbow and Toggles.TracerRainbow.Value then
        tracerColor = Color3.fromHSV((tick() % 5) / 5, 1, 1)
    end

    local duration = Options.TracerTime and Options.TracerTime.Value or 2
    local beamPart = Instance.new("Part")
    beamPart.Name = "Memesense_Tracer"

    if style == "Cylinder (Obelius)" then
        beamPart.Shape = Enum.PartType.Cylinder
        beamPart.Size = Vector3.new((startPos - endPos).Magnitude, 0.12, 0.12)
        beamPart.CFrame = CFrame.new(startPos, endPos) * CFrame.new(0, 0, -beamPart.Size.X / 2) * CFrame.Angles(0, math.rad(90), 0)
    else
        beamPart.Size = Vector3.new(0.1, 0.1, (startPos - endPos).Magnitude)
        beamPart.CFrame = CFrame.new(startPos, endPos) * CFrame.new(0, 0, -beamPart.Size.Z / 2)
    end

    beamPart.Anchored = true
    beamPart.CanCollide = false
    beamPart.CanQuery = false
    beamPart.CanTouch = false
    beamPart.Material = Enum.Material.Neon
    beamPart.Color = tracerColor
    beamPart.Transparency = 0
    beamPart.CastShadow = false
    beamPart.Parent = Workspace

    task.spawn(function()
        local startTime = tick()
        while tick() - startTime < duration do
            local alpha = (tick() - startTime) / duration
            beamPart.Transparency = alpha
            if Toggles.TracerRainbow and Toggles.TracerRainbow.Value then
                beamPart.Color = Color3.fromHSV((tick() % 5) / 5, 1, 1)
            end
            task.wait()
        end
        beamPart:Destroy()
    end)
end

local function createBulletImpact(hitPos)
    if not Toggles.BulletImpacts or not Toggles.BulletImpacts.Value then return end
    if not hitPos then return end
    local impactPart = Instance.new("Part")
    impactPart.Name = "Memesense_Impact"
    impactPart.Size = Vector3.new(0.6, 0.6, 0.6)
    impactPart.Shape = Enum.PartType.Block
    impactPart.Position = hitPos
    impactPart.Anchored = true
    impactPart.CanCollide = false
    impactPart.Material = Enum.Material.Neon
    impactPart.Color = Options.BulletImpactsColor.Value
    impactPart.Transparency = 0
    impactPart.Parent = Workspace
    task.spawn(function()
        local startTime = tick()
        local duration = 3
        while tick() - startTime < duration do
            local alpha = (tick() - startTime) / duration
            impactPart.Transparency = alpha
            task.wait()
        end
        impactPart:Destroy()
    end)
end

-- =========================================================================
-- [ RAGEBOT LOOP ]
-- =========================================================================

task.spawn(function()
    while true do
        task.wait(Options.RageDelay and Options.RageDelay.Value or 0.02)
        if Toggles.Ragebot and Toggles.Ragebot.Value and RageTarget and Weapon and Weapon.IsEquipped and Weapon.Rounds > 0 then
            Weapon:shoot()
        end
    end
end)

-- =========================================================================
-- [ TRIGGERBOT LOOP ]
-- =========================================================================

task.spawn(function()
    local trigRayParams = RaycastParams.new()
    trigRayParams.FilterType = Enum.RaycastFilterType.Exclude
    trigRayParams.IgnoreWater = true

    while true do
        task.wait(Options.TriggerbotDelay and Options.TriggerbotDelay.Value or 0.01)
        pcall(function()
            if Toggles.Triggerbot and Toggles.Triggerbot.Value then
                local cam = Workspace.CurrentCamera
                if not cam then return end
                local shouldShoot = false
                local origin = cam.CFrame.Position
                local direction = cam.CFrame.LookVector * 1000
                trigRayParams.FilterDescendantsInstances = {LP.Character}
                local result = Workspace:Raycast(origin, direction, trigRayParams)
                if result and result.Instance then
                    local char = result.Instance:FindFirstAncestorOfClass("Model")
                    if char then
                        local player = Players:GetPlayerFromCharacter(char)
                        if player and player ~= LP then
                            local _, onScreen = cam:WorldToViewportPoint(result.Instance.Position)
                            if onScreen then
                                if not char:GetAttribute("Dead") and not char:GetAttribute("Invincible") then
                                    if get_player_team(LP) ~= get_player_team(player) then
                                        shouldShoot = true
                                    end
                                end
                            end
                        end
                    end
                end
                if not shouldShoot and CubeSmartTarget and CubeSmartTarget.Parent then
                    local _, onScreen = cam:WorldToViewportPoint(CubeSmartTarget.Position)
                    if onScreen then
                        local camLook = cam.CFrame.LookVector
                        local toTarget = (CubeSmartTarget.Position - cam.CFrame.Position).Unit
                        if camLook:Dot(toTarget) > 0.88 then
                            local char = CubeSmartTarget.Parent
                            if char and char:IsA("Model") then
                                local isDead = char:GetAttribute("Dead") or char:GetAttribute("Invincible")
                                local hp = char:GetAttribute("Health")
                                if not isDead and (hp == nil or hp > 0) then
                                    if isEnemy(char) then
                                        shouldShoot = true
                                    end
                                end
                            end
                        end
                    end
                end
                if shouldShoot and Weapon then pcall(function() Weapon:shoot() end) end
            end
        end)
    end
end)

-- =========================================================================
-- [ CUBE TRIGGERBOT LOOP ]
-- =========================================================================

task.spawn(function()
    local cubeTrigRayParams = RaycastParams.new()
    cubeTrigRayParams.FilterType = Enum.RaycastFilterType.Exclude
    cubeTrigRayParams.IgnoreWater = true

    while true do
        task.wait(Options.CubeTriggerbotDelay and Options.CubeTriggerbotDelay.Value or 0.01)
        pcall(function()
            local memesenseActive = getMemesenseActive()
            if memesenseActive and (Toggles.CubeTriggerbot and Toggles.CubeTriggerbot.Value) then
                local cam = Workspace.CurrentCamera
                if not cam then return end
                local shouldShoot = false
                local origin = cam.CFrame.Position
                local direction = cam.CFrame.LookVector * 1000
                cubeTrigRayParams.FilterDescendantsInstances = {LP.Character}
                local result = Workspace:Raycast(origin, direction, cubeTrigRayParams)
                if result and result.Instance then
                    local char = result.Instance:FindFirstAncestorOfClass("Model")
                    if char then
                        local player = Players:GetPlayerFromCharacter(char)
                        if player and player ~= LP then
                            local _, onScreen = cam:WorldToViewportPoint(result.Instance.Position)
                            if onScreen then
                                if not char:GetAttribute("Dead") and not char:GetAttribute("Invincible") then
                                    if get_player_team(LP) ~= get_player_team(player) then
                                        shouldShoot = true
                                    end
                                end
                            end
                        end
                    end
                end
                                if not shouldShoot and CubeSmartTarget and CubeSmartTarget.Parent then
                    local _, onScreen = cam:WorldToViewportPoint(CubeSmartTarget.Position)
                    if onScreen then
                        local camLook = cam.CFrame.LookVector
                        local toTarget = (CubeSmartTarget.Position - cam.CFrame.Position).Unit
                        if camLook:Dot(toTarget) > 0.88 then
                            local char = CubeSmartTarget.Parent
                            if char and char:IsA("Model") then
                                local isDead = char:GetAttribute("Dead") or char:GetAttribute("Invincible")
                                local hp = char:GetAttribute("Health")
                                if not isDead and (hp == nil or hp > 0) then
                                    if isEnemy(char) then
                                        shouldShoot = true
                                    end
                                end
                            end
                        end
                    end
                end
                if shouldShoot and Weapon then pcall(function() Weapon:shoot() end) end
            end
        end)
    end
end)

-- =========================================================================
-- [ SHOOT HOOK ]
-- =========================================================================
local oldshoot
pcall(function()
    if not SendFunc then return end
    oldshoot = hookfunction(SendFunc, function(...)
        local args = {...}
        local memesenseActive = getMemesenseActive()

        if args[1] and type(args[1].Bullets) == "table" then
            for _, bullet in pairs(args[1].Bullets) do
                if type(bullet.Hits) == "table" then
                    for _, hitData in pairs(bullet.Hits) do
                        local targetPart = nil
                        if Toggles.Ragebot and Toggles.Ragebot.Value and RageTarget then
                            targetPart = RageTarget
                        elseif memesenseActive and Toggles.CubeAimbotEnabled and Toggles.CubeAimbotEnabled.Value and CubeSmartTarget then
                            local chosenPartName = Options.CubeHitPart and Options.CubeHitPart.Value or "Head"
                            targetPart = CubeSmartTarget.Parent and CubeSmartTarget.Parent:FindFirstChild(chosenPartName) or CubeSmartTarget
                        elseif Toggles.SilentAim and Toggles.SilentAim.Value and SilentTarget then
                            targetPart = SilentTarget
                        end
                        
                        if targetPart then
                            hitData.Instance = targetPart
                            hitData.Position = targetPart.Position
                        end
                        
                        pcall(function()
                            local cam = Workspace.CurrentCamera
                            if cam and hitData.Position then
                                local startPos = cam.CFrame.Position
                                local endPos = hitData.Position
                                
                                createTracerBean(startPos, endPos)
                                createBulletImpact(endPos)
                                
                                local isEnemyHit = false
                                if hitData.Instance then
                                    local ancestorModel = hitData.Instance:FindFirstAncestorOfClass("Model")
                                    if ancestorModel then
                                        local hitPlayer = Players:GetPlayerFromCharacter(ancestorModel)
                                        if hitPlayer and hitPlayer ~= LP then
                                            if get_player_team(hitPlayer) ~= get_player_team(LP) then
                                                isEnemyHit = true
                                            end
                                        end
                                    end
                                end

                                if isEnemyHit or targetPart then
                                    PlayHitSound()
                                    
                                    if TriggerHitMarkerEvent then
                                        pcall(function()
                                            TriggerHitMarkerEvent(endPos)
                                        end)
                                    end
                                end
                            end
                        end)
                    end
                end
            end
        end
        return oldshoot(unpack(args))
    end)
end)

-- =========================================================================
-- [ FIRERATE LOOP ]
-- =========================================================================

task.spawn(function()
    while task.wait(0.05) do
        pcall(function()
            if Toggles.Firerate and Toggles.Firerate.Value then
                for _, obj in next, firerateobjs do
                    pcall(function()
                        setreadonly(obj, false)
                        rawset(obj, "FireRate", math.max(Options.FirerateSlider.Value, 0.01))
                        setreadonly(obj, true)
                    end)
                end
            else
                for i, obj in next, firerateobjs do
                    pcall(function()
                        setreadonly(obj, false)
                        rawset(obj, "FireRate", original[i].FireRate)
                        setreadonly(obj, true)
                    end)
                end
            end
        end)
    end
end)

-- =========================================================================
-- [ WORLD COLOR / NIGHT MODE ]
-- =========================================================================

local WorldSettings = {
    WorldColorEnabled = false,
    WorldColor = Color3.fromRGB(255, 255, 255),
    SkyColorEnabled = false,
    SkyColor = Color3.fromRGB(255, 255, 255)
}

local function isLocalPlayerObject(obj)
    local char = LP.Character
    if char and (obj == char or obj:IsDescendantOf(char)) then return true end
    if obj:IsDescendantOf(Workspace.CurrentCamera) then return true end
    if obj.Name == "CubeChecker_Physical" or obj.Name:find("Memesense_") then return true end
    return false
end

local function colorObject(obj)
    if isLocalPlayerObject(obj) then return end
    if obj:IsA("BasePart") then
        if not obj:GetAttribute("OriginalColor") then obj:SetAttribute("OriginalColor", obj.Color) end
        obj.Color = WorldSettings.WorldColor
    elseif obj:IsA("Texture") or obj:IsA("Decal") then
        if not obj:GetAttribute("OriginalColor3") then obj:SetAttribute("OriginalColor3", obj.Color3) end
        obj.Color3 = WorldSettings.WorldColor
    end
end

local function restoreObject(obj)
    if obj:IsA("BasePart") then
        if obj:GetAttribute("OriginalColor") then obj.Color = obj:GetAttribute("OriginalColor") end
    elseif obj:IsA("Texture") or obj:IsA("Decal") then
        if obj:GetAttribute("OriginalColor3") then obj.Color3 = obj:GetAttribute("OriginalColor3") end
    end
end

local function RefreshWorldColor()
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if WorldSettings.WorldColorEnabled then colorObject(obj) else restoreObject(obj) end
    end
end

Workspace.DescendantAdded:Connect(function(obj)
    if WorldSettings.WorldColorEnabled then
        task.defer(function()
            if obj and obj.Parent then colorObject(obj) end
        end)
    end
end)

RunService.RenderStepped:Connect(function()
    if WorldSettings.SkyColorEnabled then
        local skyColor = WorldSettings.SkyColor
        Lighting.Ambient = skyColor
        Lighting.OutdoorAmbient = skyColor
        Lighting.ColorShift_Bottom = skyColor
        Lighting.ColorShift_Top = skyColor
        Lighting.FogColor = skyColor
        local atmosphere = Lighting:FindFirstChild("KamibloxSky")
        if not atmosphere then
            atmosphere = Instance.new("Atmosphere")
            atmosphere.Name = "KamibloxSky"
            atmosphere.Parent = Lighting
        end
        atmosphere.Color = skyColor
        atmosphere.Decay = skyColor
    else
        local atmosphere = Lighting:FindFirstChild("KamibloxSky")
        if atmosphere then atmosphere:Destroy() end
    end
end)

local NightModeBox = Tabs.World:AddLeftGroupbox("Night Mode", "moon")

NightModeBox:AddToggle("WorldColorToggle", {
    Text = "World Color",
    Default = false,
    Callback = function(state)
        WorldSettings.WorldColorEnabled = state
        RefreshWorldColor()
    end
}):AddColorPicker("WorldColorPicker", {
    Default = Color3.fromRGB(255, 255, 255),
    Title = "World Color",
    Callback = function(c)
        WorldSettings.WorldColor = c
        if WorldSettings.WorldColorEnabled then RefreshWorldColor() end
    end
})

NightModeBox:AddToggle("SkyColorToggle", {
    Text = "Second Color",
    Default = false,
    Callback = function(state) WorldSettings.SkyColorEnabled = state end
}):AddColorPicker("SkyColorPicker", {
    Default = Color3.fromRGB(255, 255, 255),
    Title = "Second Color",
    Callback = function(c) WorldSettings.SkyColor = c end
})

-- =========================================================================
-- [ ATMOSPHERE ]
-- =========================================================================

local WorldBoxAtmosphere = Tabs.World:AddLeftGroupbox("Atmosphere", "globe")

WorldBoxAtmosphere:AddToggle("Atmosphere", {
    Text = "Enable",
    Default = false,
    Callback = function(v)
        if v then
            if Toggles.EnableSkybox and Toggles.EnableSkybox.Value then Toggles.EnableSkybox:SetValue(false) end
        end
    end,
})

WorldBoxAtmosphere:AddSlider("AtmosphereDensity", { Text = "Atmosphere Density", Default = 0.3, Min = 0, Max = 1, Rounding = 2 })
WorldBoxAtmosphere:AddSlider("Sub-AtmosphereHaze", { Text = "Atmosphere Haze", Default = 0, Min = 0, Max = 10, Rounding = 1 })
WorldBoxAtmosphere:AddSlider("AtmosphereGlare", { Text = "Atmosphere Glare", Default = 0, Min = 0, Max = 10, Rounding = 1 })
WorldBoxAtmosphere:AddToggle("EnableColorCorrection", { Text = "Enabled Color Correction", Default = false })
WorldBoxAtmosphere:AddSlider("SaturationSlider", { Text = "Saturation", Default = 0, Min = -1, Max = 1, Rounding = 2 })
WorldBoxAtmosphere:AddSlider("ContrastSlider", { Text = "Contrast", Default = 0, Min = -1, Max = 1, Rounding = 1 })

task.spawn(function()
    while task.wait(0.1) do
        pcall(function()
            if Toggles.Atmosphere and Toggles.Atmosphere.Value then
                if Toggles.EnableSkybox and Toggles.EnableSkybox.Value then Toggles.EnableSkybox:SetValue(false) end
                local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
                if not atmosphere then atmosphere = Instance.new("Atmosphere", Lighting) end
                atmosphere.Density = Options.AtmosphereDensity and Options.AtmosphereDensity.Value or 0.3
                atmosphere.Haze = Options.SubAtmosphereHaze and Options.SubAtmosphereHaze.Value or 0
                atmosphere.Glare = Options.AtmosphereGlare and Options.AtmosphereGlare.Value or 0
            else
                local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
                if atmosphere then atmosphere:Destroy() end
            end
            if Toggles.EnableColorCorrection and Toggles.EnableColorCorrection.Value then
                local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
                if not cc then cc = Instance.new("ColorCorrectionEffect", Lighting) end
                cc.Enabled = true
                cc.Saturation = Options.SaturationSlider and Options.SaturationSlider.Value or 0
                cc.Contrast = Options.ContrastSlider and Options.ContrastSlider.Value or 0
            else
                local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
                if cc then cc.Enabled = false end
            end
        end)
    end
end)

-- =========================================================================
-- [ GRENADE ZONE ESP ]
-- =========================================================================

if _G.BS_CircleZoneLoaded then
    warn("[ZoneESP] Already running, skipping re-inject.")
else
    _G.BS_CircleZoneLoaded = true

    if not game:IsLoaded() then game.Loaded:Wait() end
    task.wait(1)

    if type(_G.Config) ~= "table" then _G.Config = {} end
    _G.Config.SmokeZoneESP   = true
    _G.Config.MolotovZoneESP = true

    local function cfgDefault(k,v) if _G.Config[k]==nil then _G.Config[k]=v end end
    cfgDefault("GrenadeESP",     false)
    cfgDefault("GrenadeTracers", false)
    cfgDefault("ColoredSmoke",   false)
    cfgDefault("NoSmoke",        false)
    cfgDefault("SmokeColor",     Color3.fromRGB(255, 0, 0))

    local SETTINGS = {
        Smoke = {
            RadiusTrim   = 0.0,
            HeightOffset = 0.3,
            Segments     = 40,
            Thickness    = 0.28,
        },
        Molotov = {
            RadiusTrim   = 4.5,
            HeightOffset = 0.3,
            Segments     = 40,
            Thickness    = 0.28,
        },
    }

    local FADE_IN_TIME    = 0.4
    local FADE_OUT_TIME   = 0.6
    local RECALC_INTERVAL = 0.05
    local RAYCAST_DOWN    = 14

    local function GetMolotovColor()
        if Options and Options.GrenadeZoneColor then
            return Options.GrenadeZoneColor.Value
        end
        return Color3.fromRGB(255, 60, 0)
    end

    local function GetSmokeColor()
        if Options and Options.SmokeZoneColor then
            return Options.SmokeZoneColor.Value
        end
        return Color3.fromRGB(180, 180, 180)
    end

    local RunService = game:GetService("RunService")
    local Camera     = workspace.CurrentCamera

    local ActiveZones       = {}
    local DebrisConnections = {}

    local RayParams = RaycastParams.new()
    RayParams.FilterType = Enum.RaycastFilterType.Exclude

    local function ComputeZoneBounds(parent)
        local sumX, sumZ = 0, 0
        local minY = math.huge
        local count = 0
        local parts = {}
        for _, v in ipairs(parent:GetChildren()) do
            if v:IsA("BasePart") then
                count = count + 1
                sumX  = sumX + v.Position.X
                sumZ  = sumZ + v.Position.Z
                local b = v.Position.Y - v.Size.Y * 0.5
                if b < minY then minY = b end
                table.insert(parts, v)
            end
        end
        if count == 0 then return nil, nil, false end
        local cx, cz = sumX/count, sumZ/count
        local maxR = 0
        for _, p in ipairs(parts) do
            local dx  = p.Position.X - cx
            local dz  = p.Position.Z - cz
            local ext = math.max(p.Size.X, p.Size.Z) * 0.5
            local r   = math.sqrt(dx*dx + dz*dz) + ext
            if r > maxR then maxR = r end
        end
        return Vector3.new(cx, minY, cz), math.max(maxR, 1.2), true
    end

    local function GetGroundY(x, baseY, z, excludeList)
        RayParams.FilterDescendantsInstances = excludeList or {}
        local result = workspace:Raycast(
            Vector3.new(x, baseY + 5, z),
            Vector3.new(0, -RAYCAST_DOWN, 0),
            RayParams
        )
        return result and result.Position.Y or baseY
    end

    local function MakeCylinder(col, thickness)
        local p = Instance.new("Part")
        p.Name         = "BS_RingSeg"
        p.Anchored     = true
        p.CanCollide   = false
        p.CanQuery     = false
        p.CastShadow   = false
        p.Material     = Enum.Material.Neon
        p.Color        = col
        p.Transparency = 1
        p.Shape        = Enum.PartType.Cylinder
        p.Size         = Vector3.new(thickness, thickness, thickness)
        p.Parent       = workspace
        return p
    end

    local function CreateZoneRing(parent, cfg, isMolotov)
        if ActiveZones[parent] then return end

        local segments  = cfg.Segments  or 40
        local thickness = cfg.Thickness or 0.28
        local initColor = isMolotov and GetMolotovColor() or GetSmokeColor()

        local cylinders = {}
        local allParts  = {}
        for i = 1, segments do
            local cyl = MakeCylinder(initColor, thickness)
            table.insert(cylinders, cyl)
            table.insert(allParts, cyl)
        end

        local record = {
            cylinders  = cylinders,
            allParts   = allParts,
            cfg        = cfg,
            isMolotov  = isMolotov,
            lastRecalc = 0,
            lastRadius = 1,
            alive      = true,
            fadingOut  = false,
            fadeAlpha  = 0,
        }
        ActiveZones[parent] = record

        local fadeInStart = tick()

        local function CurrentAlpha()
            if record.fadingOut then return record.fadeAlpha end
            return math.clamp((tick() - fadeInStart) / FADE_IN_TIME, 0, 1)
        end

        local function FadeOut()
            if record.fadingOut then return end
            record.fadingOut = true
            record.fadeAlpha = CurrentAlpha()
            local startTick  = tick()
            local startAlpha = record.fadeAlpha
            local conn
            conn = RunService.Heartbeat:Connect(function()
                local t = math.clamp((tick() - startTick) / FADE_OUT_TIME, 0, 1)
                record.fadeAlpha = startAlpha * (1 - t)
                local transp = 1 - record.fadeAlpha
                for _, cyl in ipairs(cylinders) do
                    pcall(function() cyl.Transparency = transp end)
                end
                if t >= 1 then
                    conn:Disconnect()
                    record.alive = false
                    for _, cyl in ipairs(cylinders) do
                        pcall(function() cyl:Destroy() end)
                    end
                    ActiveZones[parent] = nil
                end
            end)
        end

        parent.AncestryChanged:Connect(function(_, newParent)
            if newParent == nil then FadeOut() end
        end)

        local updateConn
        updateConn = RunService.Heartbeat:Connect(function()
            if not record.alive then updateConn:Disconnect() return end
            if not parent or not parent.Parent then
                updateConn:Disconnect()
                FadeOut()
                return
            end

            local now = tick()
            if now - record.lastRecalc < RECALC_INTERVAL then return end
            record.lastRecalc = now

            local center, radius, found = ComputeZoneBounds(parent)
            if not found then return end

            local trim     = cfg.RadiusTrim or 0
            local smoothed = record.lastRadius + (radius - record.lastRadius) * 0.25
            record.lastRadius = smoothed
            local finalR   = math.max(smoothed - trim, 0.8)

            local alpha  = CurrentAlpha()
            local transp = 1 - alpha
            local col    = record.isMolotov and GetMolotovColor() or GetSmokeColor()

            for i, cyl in ipairs(cylinders) do
                local angleA   = (2*math.pi) * ((i-1) / segments)
                local angleB   = (2*math.pi) * (i     / segments)
                local angleMid = (angleA + angleB) / 2

                local xA = center.X + math.cos(angleA)   * finalR
                local zA = center.Z + math.sin(angleA)   * finalR
                local xB = center.X + math.cos(angleB)   * finalR
                local zB = center.Z + math.sin(angleB)   * finalR
                local xM = center.X + math.cos(angleMid) * finalR
                local zM = center.Z + math.sin(angleMid) * finalR

                local yA = GetGroundY(xA, center.Y, zA, allParts) + (cfg.HeightOffset or 0.3)
                local yB = GetGroundY(xB, center.Y, zB, allParts) + (cfg.HeightOffset or 0.3)
                local yM = (yA + yB) * 0.5

                local posA = Vector3.new(xA, yA, zA)
                local posB = Vector3.new(xB, yB, zB)
                local mid  = Vector3.new(xM, yM, zM)
                local dir  = posB - posA
                local len  = dir.Magnitude
                if len < 0.001 then continue end

                local cf = CFrame.lookAt(mid, mid + dir) * CFrame.Angles(0, math.rad(90), 0)

                cyl.CFrame       = cf
                cyl.Size         = Vector3.new(len, thickness, thickness)
                cyl.Color        = col
                cyl.Transparency = transp
            end
        end)

        record.updateConn = updateConn
    end

    local function IsToggleOn(name)
        if Toggles and Toggles[name] then return Toggles[name].Value end
        return false
    end

    local ScannedObjects = {}

    local function TryHandleObject(obj)
        if not obj or not obj.Parent then return end
        if ScannedObjects[obj] then return end

        local name = obj.Name:lower()

        local isMolotov = (
            name:find("firezone") or name:find("fire_zone") or
            name:find("molotov")  or name:find("voxelfire") or
            name:find("ignite")   or name:find("flamezone")  or
            name:find("firearea") or name:find("burnzone")
        )

        local isSmoke = (
            name:find("smokezone") or name:find("smoke_zone") or
            name:find("voxelsmoke") or name:find("smokearea") or
            name:find("gaszone")
        )

        if isMolotov and IsToggleOn("MolotovZoneESP") then
            ScannedObjects[obj] = true
            CreateZoneRing(obj, SETTINGS.Molotov, true)
            obj.AncestryChanged:Connect(function(_, p)
                if p == nil then ScannedObjects[obj] = nil end
            end)
        elseif isSmoke and IsToggleOn("SmokeZoneESP") then
            ScannedObjects[obj] = true
            CreateZoneRing(obj, SETTINGS.Smoke, false)
            obj.AncestryChanged:Connect(function(_, p)
                if p == nil then ScannedObjects[obj] = nil end
            end)
        end
    end

    local function ScanFolder(folder)
        if not folder then return end
        for _, child in ipairs(folder:GetChildren()) do
            TryHandleObject(child)
            for _, sub in ipairs(child:GetChildren()) do
                TryHandleObject(sub)
            end
        end
        folder.ChildAdded:Connect(function(child)
            task.wait()
            TryHandleObject(child)
            child.ChildAdded:Connect(function(sub)
                task.wait()
                TryHandleObject(sub)
            end)
        end)
    end

    task.spawn(function()
        task.wait(1)

        ScanFolder(Workspace)

        local debris = Workspace:FindFirstChild("Debris")
        if debris then ScanFolder(debris) end

        local effects = Workspace:FindFirstChild("Effects")
        if effects then ScanFolder(effects) end

        local fx = Workspace:FindFirstChild("FX")
        if fx then ScanFolder(fx) end

        Workspace.ChildAdded:Connect(function(child)
            local n = child.Name:lower()
            if n == "debris" or n == "effects" or n == "fx" then
                ScanFolder(child)
            end
            task.wait()
            TryHandleObject(child)
            child.ChildAdded:Connect(function(sub)
                task.wait()
                TryHandleObject(sub)
            end)
        end)

        while task.wait(3) do
            for _, child in ipairs(Workspace:GetChildren()) do
                TryHandleObject(child)
                for _, sub in ipairs(child:GetChildren()) do
                    TryHandleObject(sub)
                end
            end
        end
    end)
end

-- =========================================================================
-- [ GRENADE FLIGHT TRACER ]
-- =========================================================================

local GrenadeFlightTracers = {}

local function StartGrenadeFlightTracer(part)
    if not part or not part:IsA("BasePart") then return end
    if GrenadeFlightTracers[part] then return end

    local MAX_TRAIL = 30
    local history   = {}
    local lines     = {}

    for i = 1, MAX_TRAIL do
        local l = Drawing.new("Line")
        l.Visible      = false
        l.Thickness    = 2
        l.Transparency = 1
        lines[i] = l
    end

    GrenadeFlightTracers[part] = lines

    local conn
    conn = RunService.RenderStepped:Connect(function()
        local enabled = Toggles and Toggles.GrenadeTracers and Toggles.GrenadeTracers.Value
        local col = Options and Options.GrenadeTracerColor and Options.GrenadeTracerColor.Value or Color3.fromRGB(255, 100, 0)

        if not part or not part.Parent then
            conn:Disconnect()
            GrenadeFlightTracers[part] = nil
            for _, l in ipairs(lines) do
                pcall(function() l:Remove() end)
            end
            return
        end

        if not enabled then
            for _, l in ipairs(lines) do l.Visible = false end
            return
        end

        table.insert(history, 1, part.Position)
        if #history > MAX_TRAIL + 1 then table.remove(history) end

        local cam = workspace.CurrentCamera
        for i = 1, MAX_TRAIL do
            local l  = lines[i]
            local p1 = history[i]
            local p2 = history[i + 1]
            if not p1 or not p2 then
                l.Visible = false
                continue
            end
            local s1, o1 = cam:WorldToViewportPoint(p1)
            local s2, o2 = cam:WorldToViewportPoint(p2)
            if (o1 or o2) and s1.Z > 0 and s2.Z > 0 then
                local fade = 1 - (i / MAX_TRAIL)
                l.From      = Vector2.new(s1.X, s1.Y)
                l.To        = Vector2.new(s2.X, s2.Y)
                l.Color     = col
                l.Thickness = math.max(2 * fade, 0.5)
                l.Transparency = 1 - fade
                l.Visible   = true
            else
                l.Visible = false
            end
        end
    end)
end

local TrackedGrenades = {}

local GRENADE_PATTERNS = {
    "grenade","flash","molotov","bang","frag",
    "he_","_he","throwable","projectile","nade",
    "incendiary","decoy","c4"
}

local GRENADE_BLACKLIST = {
    "gun","rifle","pistol","bullet","casing","debris",
    "light","muzzle","launch","effect","arm","leg",
    "torso","head","humanoid","mesh","handle",
    "constraint","weld","motor","zone","voxel"
}

local function isGrenadeObject(obj)
    if not obj:IsA("BasePart") and not obj:IsA("Model") then return false end
    local name = obj.Name:lower()
    for _, p in ipairs(GRENADE_BLACKLIST) do
        if name:find(p) then return false end
    end
    if #name > 20 and name:find("%-") then return true end
    for _, p in ipairs(GRENADE_PATTERNS) do
        if name:find(p) then return true end
    end
    return false
end

local function TryTrackGrenade(obj)
    if TrackedGrenades[obj] then return end

    local part = obj
    if obj:IsA("Model") then
        part = obj:FindFirstChild("Handle")
             or obj:FindFirstChildWhichIsA("BasePart")
    end
    if not part or not part:IsA("BasePart") then return end
    if part.Size.Magnitude > 8 then return end
    if Players:GetPlayerFromCharacter(obj) then return end
    if Players:GetPlayerFromCharacter(obj.Parent) then return end

    TrackedGrenades[obj] = true

    local cc
    cc = obj.AncestryChanged:Connect(function(_, p)
        if p == nil then
            TrackedGrenades[obj] = nil
            cc:Disconnect()
        end
    end)

    StartGrenadeFlightTracer(part)
end

local function ScanForGrenades(folder)
    if not folder then return end
    for _, child in ipairs(folder:GetChildren()) do
        if isGrenadeObject(child) then TryTrackGrenade(child) end
        if child:IsA("Model") then
            for _, sub in ipairs(child:GetChildren()) do
                if isGrenadeObject(sub) then TryTrackGrenade(sub) end
            end
        end
    end
end

task.spawn(function()
    task.wait(0.5)
    ScanForGrenades(Workspace)

    local toWatch = {"Debris","Effects","FX","Projectiles","Grenades"}
    for _, fname in ipairs(toWatch) do
        local f = Workspace:FindFirstChild(fname)
        if f then
            ScanForGrenades(f)
            f.ChildAdded:Connect(function(child)
                task.wait()
                if isGrenadeObject(child) then TryTrackGrenade(child) end
            end)
        end
    end

    Workspace.ChildAdded:Connect(function(child)
        task.wait()
        if isGrenadeObject(child) then TryTrackGrenade(child) end
        local n = child.Name:lower()
        if n=="debris" or n=="effects" or n=="fx" or n=="projectiles" or n=="grenades" then
            ScanForGrenades(child)
            child.ChildAdded:Connect(function(sub)
                task.wait()
                if isGrenadeObject(sub) then TryTrackGrenade(sub) end
            end)
        end
        child.ChildAdded:Connect(function(sub)
            task.wait()
            if isGrenadeObject(sub) then TryTrackGrenade(sub) end
        end)
    end)
end)

-- =========================================================================
-- [ CHAMS V3 ]
-- =========================================================================

task.spawn(function()
    repeat task.wait() until Tabs and Tabs.Visuals
    repeat task.wait() until Toggles and Options

    local ChamsGroupbox = Tabs.Visuals:AddRightGroupbox("Chams")

    ChamsGroupbox:AddToggle("ChamsEnabled",   { Text = "Enabled",    Default = false })
    ChamsGroupbox:AddToggle("ChamsTeamCheck", { Text = "TeamCheck",  Default = true  })

    ChamsGroupbox:AddDivider()

    ChamsGroupbox:AddLabel("Visible")
    ChamsGroupbox:AddDropdown("ChamsMaterialVisible", {
        Text    = "MaterialVisible",
        Values  = {"Neon", "Metal", "ForceField", "SmoothPlastic"},
        Default = "Neon",
    })
    ChamsGroupbox:AddLabel("ColorVisible"):AddColorPicker("ChamsColorVisible", {
        Default = Color3.fromRGB(0, 200, 0),
        Title   = "ColorVisible",
    })
    ChamsGroupbox:AddSlider("ChamsAlphaVisible", {
        Text     = "FillTransparencyVisible",
        Default  = 0.3,
        Min      = 0,
        Max      = 1,
        Rounding = 2,
    })
    ChamsGroupbox:AddSlider("ChamsOutlineAlphaVisible", {
        Text     = "OutlineTransparencyVisible",
        Default  = 0,
        Min      = 0,
        Max      = 1,
        Rounding = 2,
    })

    ChamsGroupbox:AddDivider()

    ChamsGroupbox:AddLabel("Unvisible")
    ChamsGroupbox:AddDropdown("ChamsMaterialUnvisible", {
        Text    = "MaterialUnvisible",
        Values  = {"Neon", "Metal", "ForceField", "SmoothPlastic"},
        Default = "Metal",
    })
    ChamsGroupbox:AddLabel("ColorUnvisible"):AddColorPicker("ChamsColorUnvisible", {
        Default = Color3.fromRGB(200, 0, 0),
        Title   = "ColorUnvisible",
    })
    ChamsGroupbox:AddSlider("ChamsAlphaUnvisible", {
        Text     = "FillTransparencyUnvisible",
        Default  = 0.3,
        Min      = 0,
        Max      = 1,
        Rounding = 2,
    })
    ChamsGroupbox:AddSlider("ChamsOutlineAlphaUnvisible", {
        Text     = "OutlineTransparencyUnvisible",
        Default  = 0,
        Min      = 0,
        Max      = 1,
        Rounding = 2,
    })

    local Players   = game:GetService("Players")
    local RunService= game:GetService("RunService")
    local Workspace = game:GetService("Workspace")
    local LP        = Players.LocalPlayer

    local ESPFolder
    pcall(function()
        ESPFolder = Instance.new("Folder", game:GetService("CoreGui"))
        ESPFolder.Name = "Chams_Container"
    end)

    local Highlights = {}

    local function getMaterial(str)
        if str == "Metal"          then return Enum.Material.Metal
        elseif str == "ForceField" then return Enum.Material.ForceField
        elseif str == "SmoothPlastic" then return Enum.Material.SmoothPlastic
        else return Enum.Material.Neon end
    end

    local function removeChams(char)
        if Highlights[char] then
            pcall(function() Highlights[char].visible:Destroy() end)
            pcall(function() Highlights[char].unvisible:Destroy() end)
            Highlights[char] = nil
        end
        if not char then return end
        for _, obj in ipairs(char:GetDescendants()) do
            pcall(function()
                if obj:IsA("BasePart") and obj:GetAttribute("OrigMat") then
                    obj.Material = Enum.Material[obj:GetAttribute("OrigMat")]
                    obj.Color    = obj:GetAttribute("OrigColor") or obj.Color
                    obj:SetAttribute("OrigMat",   nil)
                    obj:SetAttribute("OrigColor", nil)
                end
            end)
        end
    end

    local function hasVestDetails(char)
        if not char then return false end
        local armor = char:FindFirstChild("CharacterArmor")
        if armor then
            return armor:FindFirstChild("VestDetails") ~= nil
        end
        return false
    end

    local function isTeammate(char)
        if not char then return false end
        local myChar = LP.Character
        if not myChar then return false end
        local myHasVest  = hasVestDetails(myChar)
        local hisHasVest = hasVestDetails(char)
        return myHasVest == hisHasVest
    end

    local RayParams = RaycastParams.new()
    RayParams.FilterType = Enum.RaycastFilterType.Exclude

    local function isVisible(char)
        local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
        if not root then return false end
        local camPos = Workspace.CurrentCamera.CFrame.Position
        local dir    = root.Position - camPos
        RayParams.FilterDescendantsInstances = {LP.Character, char}
        local result = Workspace:Raycast(camPos, dir, RayParams)
        return result == nil
    end

    RunService.RenderStepped:Connect(function()
        local enabled     = Toggles.ChamsEnabled   and Toggles.ChamsEnabled.Value
        local teamCheckOn = Toggles.ChamsTeamCheck and Toggles.ChamsTeamCheck.Value

        local matVisible   = getMaterial(Options.ChamsMaterialVisible   and Options.ChamsMaterialVisible.Value   or "Neon")
        local matUnvisible = getMaterial(Options.ChamsMaterialUnvisible and Options.ChamsMaterialUnvisible.Value or "Metal")
        local colVisible   = Options.ChamsColorVisible   and Options.ChamsColorVisible.Value   or Color3.fromRGB(0,200,0)
        local colUnvisible = Options.ChamsColorUnvisible and Options.ChamsColorUnvisible.Value or Color3.fromRGB(200,0,0)

        local fillAlphaVis    = Options.ChamsAlphaVisible         and Options.ChamsAlphaVisible.Value         or 0.3
        local fillAlphaUnvis  = Options.ChamsAlphaUnvisible       and Options.ChamsAlphaUnvisible.Value       or 0.3
        local outAlphaVis     = Options.ChamsOutlineAlphaVisible   and Options.ChamsOutlineAlphaVisible.Value   or 0
        local outAlphaUnvis   = Options.ChamsOutlineAlphaUnvisible and Options.ChamsOutlineAlphaUnvisible.Value or 0

        local charactersFolder = Workspace:FindFirstChild("Characters")
        if not charactersFolder then return end

        local enemyChars = {}
        for _, obj in ipairs(charactersFolder:GetDescendants()) do
            if obj:IsA("Model") and obj:FindFirstChild("HumanoidRootPart") then
                local char = obj
                if char == LP.Character then continue end
                if teamCheckOn and isTeammate(char) then
                    removeChams(char)
                    continue
                end
                if not enabled then
                    removeChams(char)
                    continue
                end
                table.insert(enemyChars, char)
            end
        end

        for _, char in ipairs(enemyChars) do
            if not Highlights[char] then
                local hlVis = Instance.new("Highlight")
                hlVis.DepthMode           = Enum.HighlightDepthMode.Occluded
                hlVis.Parent              = ESPFolder

                local hlUnvis = Instance.new("Highlight")
                hlUnvis.DepthMode         = Enum.HighlightDepthMode.AlwaysOnTop
                hlUnvis.Parent            = ESPFolder

                Highlights[char] = { visible = hlVis, unvisible = hlUnvis }

                char.AncestryChanged:Connect(function(_, newParent)
                    if newParent == nil then removeChams(char) end
                end)
            end

            local hl  = Highlights[char]
            local seen = isVisible(char)

            hl.visible.Adornee            = char
            hl.visible.FillColor          = colVisible
            hl.visible.OutlineColor       = colVisible
            hl.visible.FillTransparency   = fillAlphaVis
            hl.visible.OutlineTransparency= outAlphaVis
            hl.visible.Enabled            = seen

            hl.unvisible.Adornee            = char
            hl.unvisible.FillColor          = colUnvisible
            hl.unvisible.OutlineColor       = colUnvisible
            hl.unvisible.FillTransparency   = fillAlphaUnvis
            hl.unvisible.OutlineTransparency= outAlphaUnvis
            hl.unvisible.Enabled            = not seen

            local targetMat = seen and matVisible or matUnvisible
            local targetCol = seen and colVisible or colUnvisible

            for _, part in ipairs(char:GetDescendants()) do
                pcall(function()
                    if part:IsA("SurfaceAppearance") or part:IsA("Decal") or part:IsA("Texture") then
                        part:Destroy()
                    elseif part:IsA("MeshPart") and part.TextureID ~= "" then
                        part.TextureID = ""
                    elseif part:IsA("SpecialMesh") and part.TextureId ~= "" then
                        part.TextureId = ""
                    end
                    if part:IsA("BasePart") then
                        if not part:GetAttribute("OrigMat") then
                            part:SetAttribute("OrigMat",   part.Material.Name)
                            part:SetAttribute("OrigColor", part.Color)
                        end
                        part.Material = targetMat
                        part.Color    = targetCol
                    end
                end)
            end
        end
    end)

    Players.PlayerRemoving:Connect(function(player)
        if player.Character then
            removeChams(player.Character)
        end
    end)
end)

-- =========================================================================
-- [ WEAPON — INSTANT RELOAD ]
-- =========================================================================

task.spawn(function()
    local MiscWeaponBox = Tabs.Weapons:AddRightGroupbox("Weapon", "crosshair")

    MiscWeaponBox:AddToggle("InstantReload", {
        Text = "Instant Reload",
        Default = false,
    })

    local RELOAD_ANIMS = {
        ["Reload"]       = true,
        ["ReloadStart"]  = true,
        ["ReloadAction"] = true,
        ["ReloadEnd"]    = true,
    }

    local RELOAD_SPEED = 199
    local reloadHooked = {}

    local function getWeaponObjectSafe()
        local ok, IC = pcall(function()
            return require(game:GetService("ReplicatedStorage").Controllers.InventoryController)
        end)
        if not ok or not IC then return nil end
        return IC.peekCurrentEquippedForMovement and IC.peekCurrentEquippedForMovement() or nil
    end

    local function hookAnimationReload(animModule)
        if not animModule or reloadHooked[animModule] then return end
        reloadHooked[animModule] = true

        pcall(function()
            local origPlay = animModule.play
            animModule.play = function(self_anim, animName, ...)
                local track = origPlay(self_anim, animName, ...)
                if track and RELOAD_ANIMS[animName] then
                    task.defer(function()
                        pcall(function()
                            if Toggles.InstantReload and Toggles.InstantReload.Value then
                                if track.IsPlaying then
                                    track:AdjustSpeed(RELOAD_SPEED)
                                end
                            end
                        end)
                    end)
                end
                return track
            end
        end)
    end

    local lastReloadWeapon = nil

    task.spawn(function()
        while task.wait(0.1) do
            pcall(function()
                local weapon = getWeaponObjectSafe()
                if not weapon then return end

                if weapon ~= lastReloadWeapon then
                    lastReloadWeapon = weapon
                    if weapon.Viewmodel and weapon.Viewmodel.Animation then
                        hookAnimationReload(weapon.Viewmodel.Animation)
                    end
                    if weapon.CharacterAnimator then
                        hookAnimationReload(weapon.CharacterAnimator)
                    end
                end

                if not (Toggles.InstantReload and Toggles.InstantReload.Value) then return end

                if weapon.IsReloading then
                    pcall(function()
                        if weapon.Viewmodel and weapon.Viewmodel.Animation and weapon.Viewmodel.Animation.Animations then
                            for name, track in pairs(weapon.Viewmodel.Animation.Animations) do
                                if RELOAD_ANIMS[name] and track.IsPlaying then
                                    track:AdjustSpeed(RELOAD_SPEED)
                                end
                            end
                        end
                        if weapon.CharacterAnimator and weapon.CharacterAnimator.Animations then
                            for name, track in pairs(weapon.CharacterAnimator.Animations) do
                                if RELOAD_ANIMS[name] and track.IsPlaying then
                                    track:AdjustSpeed(RELOAD_SPEED)
                                end
                            end
                        end
                    end)
                end
            end)
        end
    end)

    pcall(function()
        local IC = require(game:GetService("ReplicatedStorage").Controllers.InventoryController)
        if IC.OnInventoryItemEquipped then
            IC.OnInventoryItemEquipped:Connect(function(_, weapon)
                if not weapon then return end
                task.defer(function()
                    if weapon.Viewmodel and weapon.Viewmodel.Animation then
                        hookAnimationReload(weapon.Viewmodel.Animation)
                    end
                    if weapon.CharacterAnimator then
                        hookAnimationReload(weapon.CharacterAnimator)
                    end
                end)
            end)
        end
    end)
end)

-- =========================================================================
-- [ SETTINGS FINALIZATION ]
-- =========================================================================

SettingsGroup:AddButton("Unload Menu", function()
    Library:Unload()
end)

ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)

SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({ "MenuKeybind" })

ThemeManager:SetFolder("pastehub")
SaveManager:SetFolder("pastehub/bloxstrike")
SaveManager:SetSubFolder("pastehub")

SaveManager:BuildConfigSection(Tabs.Settings)
ThemeManager:ApplyToTab(Tabs.Settings)

SaveManager:LoadAutoloadConfig()

-- =========================================================================
-- [ LOAD NOTIFICATION - TOP RIGHT ]
-- =========================================================================

task.spawn(function()
    local CoreGui = game:GetService("CoreGui")
    local TweenService = game:GetService("TweenService")

    local notifGui = Instance.new("ScreenGui")
    notifGui.Name = "PasteHub_Notification"
    notifGui.ResetOnSpawn = false
    notifGui.DisplayOrder = 9999
    notifGui.IgnoreGuiInset = true
    pcall(function() notifGui.Parent = CoreGui end)

    local notifFrame = Instance.new("Frame")
    notifFrame.Size = UDim2.new(0, 400, 0, 60)
    notifFrame.Position = UDim2.new(1, 420, 0, 20)
    notifFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
    notifFrame.BorderSizePixel = 0
    notifFrame.Parent = notifGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = notifFrame

    local stroke = Instance.new("UIStroke")
    stroke.Thickness = 1.5
    stroke.Color = Color3.fromRGB(99, 102, 241)
    stroke.Transparency = 0.2
    stroke.Parent = notifFrame

    local accent = Instance.new("Frame")
    accent.Size = UDim2.new(0, 4, 1, 0)
    accent.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
    accent.BorderSizePixel = 0
    accent.Parent = notifFrame

    local accentCorner = Instance.new("UICorner")
    accentCorner.CornerRadius = UDim.new(0, 8)
    accentCorner.Parent = accent

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -20, 0, 22)
    title.Position = UDim2.new(0, 15, 0, 8)
    title.BackgroundTransparency = 1
    title.Text = "EZZZ CRACKED MEMESENCE"
    title.TextColor3 = Color3.fromRGB(255, 50, 50)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 14
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = notifFrame

    local subtitle = Instance.new("TextLabel")
    subtitle.Size = UDim2.new(1, -20, 0, 20)
    subtitle.Position = UDim2.new(0, 15, 0, 32)
    subtitle.BackgroundTransparency = 1
    subtitle.Text = "BY: @crackedscript_onroblox (telegram)"
    subtitle.TextColor3 = Color3.fromRGB(220, 220, 220)
    subtitle.Font = Enum.Font.Gotham
    subtitle.TextSize = 12
    subtitle.TextXAlignment = Enum.TextXAlignment.Left
    subtitle.Parent = notifFrame

    local tweenIn = TweenService:Create(
        notifFrame,
        TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
        { Position = UDim2.new(1, -420, 0, 20) }
    )
    tweenIn:Play()

    task.wait(5)

    local tweenOut = TweenService:Create(
        notifFrame,
        TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
        { Position = UDim2.new(1, 420, 0, 20) }
    )
    tweenOut:Play()

    tweenOut.Completed:Connect(function()
        notifGui:Destroy()
    end)
end)

-- =========================================================================
-- [ END OF PASTEHUB | FULL BUILD ]
-- =========================================================================
