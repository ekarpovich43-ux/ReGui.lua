local Theme = {}
Theme.__index = Theme

local function rgb(r, g, b)
    return Color3.fromRGB(r, g, b)
end

local function deepCopy(value)
    if type(value) ~= "table" then
        return value
    end
    local result = {}
    for key, item in pairs(value) do
        result[key] = deepCopy(item)
    end
    return result
end

Theme.Colors = {
    Text = rgb(230, 233, 238),
    TextDisabled = rgb(145, 153, 163),
    WindowBg = rgb(17, 20, 25),
    ChildBg = rgb(14, 17, 22),
    PopupBg = rgb(18, 21, 27),
    Border = rgb(48, 60, 76),
    BorderLight = rgb(67, 84, 105),
    BorderShadow = rgb(0, 0, 0),

    FrameBg = rgb(25, 34, 45),
    FrameBgHovered = rgb(31, 62, 98),
    FrameBgActive = rgb(38, 87, 142),

    TitleBg = rgb(34, 65, 100),
    TitleBgActive = rgb(45, 86, 132),
    TitleBgCollapsed = rgb(27, 43, 63),

    MenuBarBg = rgb(25, 29, 36),
    ScrollbarBg = rgb(16, 19, 24),
    ScrollbarGrab = rgb(62, 78, 96),
    ScrollbarGrabHovered = rgb(82, 102, 124),
    ScrollbarGrabActive = rgb(98, 125, 150),

    CheckMark = rgb(145, 190, 255),
    SliderGrab = rgb(44, 112, 184),
    SliderGrabActive = rgb(65, 143, 232),

    Button = rgb(31, 72, 116),
    ButtonHovered = rgb(40, 91, 145),
    ButtonActive = rgb(48, 112, 184),

    Header = rgb(31, 72, 116),
    HeaderHovered = rgb(40, 91, 145),
    HeaderActive = rgb(48, 112, 184),

    Tab = rgb(32, 39, 50),
    TabHovered = rgb(42, 84, 132),
    TabActive = rgb(31, 72, 116),

    Separator = rgb(50, 63, 78),
    ResizeGrip = rgb(42, 111, 184),

    PlotHistogram = rgb(230, 171, 0),
    Success = rgb(55, 155, 85),
    Warning = rgb(230, 171, 0),
    Error = rgb(215, 78, 70),
}

Theme.Style = {
    Font = Enum.Font.Code,
    TextSize = 14,
    SmallTextSize = 13,
    TitleSize = 14,

    WindowPadding = Vector2.new(8, 8),
    FramePadding = Vector2.new(6, 3),
    ItemSpacing = Vector2.new(5, 5),
    ItemInnerSpacing = Vector2.new(4, 4),
    IndentSpacing = 16,

    HeaderHeight = 24,
    MenuBarHeight = 24,
    TabHeight = 22,
    WidgetHeight = 24,
    SeparatorHeight = 18,
    ScrollbarSize = 7,

    BorderSize = 1,
    WindowRounding = 0,
    FrameRounding = 0,
    PopupRounding = 0,
    AnimationTime = 0.12,
}

Theme.Icons = {
    ArrowDown = "▼",
    ArrowRight = "▶",
    Close = "X",
    Check = "✓",
    Dot = "•",
    Resize = "◢",
    Plus = "+",
    Minus = "-",
    Search = "⌕",
}

Theme.Palettes = {
    ClassicBlue = nil,
    Green = nil,
    Red = nil,
    Purple = nil,
}
Theme.Palettes.ClassicBlue = { Colors = deepCopy(Theme.Colors), Style = deepCopy(Theme.Style) }
Theme.Palettes.Green = { Colors = deepCopy(Theme.Colors), Style = deepCopy(Theme.Style) }
Theme.Palettes.Green.Colors.TitleBgActive = rgb(42, 102, 72)
Theme.Palettes.Green.Colors.Header = rgb(42, 102, 72)
Theme.Palettes.Green.Colors.Button = rgb(42, 102, 72)
Theme.Palettes.Green.Colors.ButtonHovered = rgb(55, 130, 92)
Theme.Palettes.Green.Colors.ButtonActive = rgb(72, 165, 115)
Theme.Palettes.Green.Colors.TabActive = rgb(42, 102, 72)
Theme.Palettes.Red = { Colors = deepCopy(Theme.Colors), Style = deepCopy(Theme.Style) }
Theme.Palettes.Red.Colors.TitleBgActive = rgb(125, 48, 48)
Theme.Palettes.Red.Colors.Header = rgb(125, 48, 48)
Theme.Palettes.Red.Colors.Button = rgb(125, 48, 48)
Theme.Palettes.Red.Colors.ButtonHovered = rgb(155, 62, 62)
Theme.Palettes.Red.Colors.ButtonActive = rgb(190, 75, 75)
Theme.Palettes.Red.Colors.TabActive = rgb(125, 48, 48)
Theme.Palettes.Purple = { Colors = deepCopy(Theme.Colors), Style = deepCopy(Theme.Style) }
Theme.Palettes.Purple.Colors.TitleBgActive = rgb(88, 58, 135)
Theme.Palettes.Purple.Colors.Header = rgb(88, 58, 135)
Theme.Palettes.Purple.Colors.Button = rgb(88, 58, 135)
Theme.Palettes.Purple.Colors.ButtonHovered = rgb(112, 76, 170)
Theme.Palettes.Purple.Colors.ButtonActive = rgb(132, 92, 205)
Theme.Palettes.Purple.Colors.TabActive = rgb(88, 58, 135)

Theme.Subscribers = {}

function Theme:GetColor(name, fallback)
    return self.Colors[name] or fallback or Color3.new(1, 1, 1)
end

function Theme:SetColor(name, value)
    if typeof(value) ~= "Color3" then
        return false
    end
    self.Colors[name] = value
    self:Notify("Color", name, value)
    return true
end

function Theme:GetStyle(name, fallback)
    local value = self.Style[name]
    if value == nil then
        return fallback
    end
    return value
end

function Theme:SetStyle(name, value)
    self.Style[name] = value
    self:Notify("Style", name, value)
    return true
end

function Theme:GetIcon(name, fallback)
    return self.Icons[name] or fallback or ""
end

function Theme:GetPaletteNames()
    local names = {}
    for name in pairs(self.Palettes) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end

function Theme:RegisterPalette(name, palette)
    if type(name) ~= "string" or name == "" or type(palette) ~= "table" then
        return false
    end
    self.Palettes[name] = deepCopy(palette)
    self:Notify("PaletteRegistered", name, palette)
    return true
end

function Theme:ClonePalette(name, newName)
    local palette = self.Palettes[name]
    if not palette or type(newName) ~= "string" or newName == "" then
        return false
    end
    self.Palettes[newName] = deepCopy(palette)
    self:Notify("PaletteCloned", newName, palette)
    return true
end

function Theme:ColorToTable(value)
    if typeof(value) ~= "Color3" then
        return { 255, 255, 255 }
    end
    return {
        math.floor(value.R * 255 + 0.5),
        math.floor(value.G * 255 + 0.5),
        math.floor(value.B * 255 + 0.5),
    }
end

function Theme:TableToColor(value)
    if type(value) ~= "table" then
        return Color3.new(1, 1, 1)
    end
    return Color3.fromRGB(value[1] or 255, value[2] or 255, value[3] or 255)
end

function Theme:Blend(a, b, alpha)
    alpha = math.clamp(tonumber(alpha) or 0, 0, 1)
    return Color3.new(
        a.R + (b.R - a.R) * alpha,
        a.G + (b.G - a.G) * alpha,
        a.B + (b.B - a.B) * alpha
    )
end

function Theme:Lighten(color, amount)
    return self:Blend(color, Color3.new(1, 1, 1), amount or 0.15)
end

function Theme:Darken(color, amount)
    return self:Blend(color, Color3.new(0, 0, 0), amount or 0.15)
end

function Theme:SetAccent(color)
    if typeof(color) ~= "Color3" then
        return false
    end
    self:SetColor("Button", color)
    self:SetColor("Header", color)
    self:SetColor("TabActive", color)
    self:SetColor("TitleBgActive", color)
    self:SetColor("SliderGrab", color)
    self:SetColor("ButtonHovered", self:Lighten(color, 0.12))
    self:SetColor("ButtonActive", self:Lighten(color, 0.22))
    self:SetColor("HeaderHovered", self:Lighten(color, 0.12))
    self:SetColor("HeaderActive", self:Lighten(color, 0.22))
    self:Notify("Accent", "Accent", color)
    return true
end

function Theme:SaveCurrentAsPalette(name)
    if type(name) ~= "string" or name == "" then
        return false
    end
    self.Palettes[name] = self:CapturePalette()
    self:Notify("PaletteSaved", name, self.Palettes[name])
    return true
end

function Theme:ApplyPalette(name)
    local palette = self.Palettes[name]
    if not palette then
        return false, "Palette not found: " .. tostring(name)
    end
    self.Colors = deepCopy(palette.Colors)
    self.Style = deepCopy(palette.Style)
    self:Notify("Palette", name, palette)
    return true, "Palette applied: " .. name
end

function Theme:Subscribe(callback)
    if typeof(callback) ~= "function" then
        return function() end
    end
    table.insert(self.Subscribers, callback)
    return function()
        for index, stored in ipairs(self.Subscribers) do
            if stored == callback then
                table.remove(self.Subscribers, index)
                break
            end
        end
    end
end

function Theme:Notify(kind, name, value)
    for _, callback in ipairs(self.Subscribers) do
        task.spawn(callback, kind, name, value)
    end
end

function Theme:Serialize()
    local data = { Colors = {}, Style = {} }
    for name, value in pairs(self.Colors) do
        data.Colors[name] = {
            math.floor(value.R * 255 + 0.5),
            math.floor(value.G * 255 + 0.5),
            math.floor(value.B * 255 + 0.5),
        }
    end
    for name, value in pairs(self.Style) do
        if typeof(value) == "Vector2" then
            data.Style[name] = { "Vector2", value.X, value.Y }
        elseif typeof(value) == "EnumItem" then
            data.Style[name] = { "EnumItem", tostring(value) }
        else
            data.Style[name] = value
        end
    end
    return data
end

function Theme:LoadSerialized(data)
    if type(data) ~= "table" then
        return false
    end
    if type(data.Colors) == "table" then
        for name, value in pairs(data.Colors) do
            if type(value) == "table" and #value >= 3 then
                self.Colors[name] = Color3.fromRGB(value[1], value[2], value[3])
            end
        end
    end
    if type(data.Style) == "table" then
        for name, value in pairs(data.Style) do
            if type(value) == "table" and value[1] == "Vector2" then
                self.Style[name] = Vector2.new(value[2], value[3])
            elseif type(value) ~= "table" then
                self.Style[name] = value
            end
        end
    end
    self:Notify("Theme", "LoadSerialized", data)
    return true
end


_G.ReGui_Theme = Theme
return Theme
