local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer and LocalPlayer:WaitForChild("PlayerGui")

local Theme = rawget(_G, "ReGui_Theme")
if not Theme then
    local ok, result = pcall(function()
        return require(script.Parent:WaitForChild("ReGui_Theme"))
    end)
    if ok then
        Theme = result
    end
end
if not Theme then
    error("ReGui_Theme is not loaded")
end

local Config = rawget(_G, "ReGui_ConfigManager")
if not Config then
    local ok, result = pcall(function()
        return require(script.Parent:WaitForChild("ReGui_ConfigManager"))
    end)
    if ok then
        Config = result
    end
end
if not Config then
    error("ReGui_ConfigManager is not loaded")
end

local ReGui = {}
ReGui.__index = ReGui
ReGui.Version = "3.0.0-split-clean"
ReGui.Windows = {}
ReGui.ScreenGui = nil
ReGui.Theme = Theme
ReGui.Config = Config

local function ensureGui()
    if ReGui.ScreenGui and ReGui.ScreenGui.Parent then
        return ReGui.ScreenGui
    end
    local gui = Instance.new("ScreenGui")
    gui.Name = "ReGui_UI"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = PlayerGui
    ReGui.ScreenGui = gui
    return gui
end

local function C(name, fallback)
    return Theme:GetColor(name, fallback)
end

local function S(name, fallback)
    return Theme:GetStyle(name, fallback)
end

local function I(name, fallback)
    return Theme:GetIcon(name, fallback)
end

local function new(className, props, children)
    local object = Instance.new(className)
    for key, value in pairs(props or {}) do
        object[key] = value
    end
    for _, child in ipairs(children or {}) do
        child.Parent = object
    end
    return object
end

local function stroke(color, thickness)
    return new("UIStroke", {
        Color = color or C("Border"),
        Thickness = thickness or S("BorderSize", 1),
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    })
end

local function padding(left, right, top, bottom)
    return new("UIPadding", {
        PaddingLeft = UDim.new(0, left or 0),
        PaddingRight = UDim.new(0, right or left or 0),
        PaddingTop = UDim.new(0, top or left or 0),
        PaddingBottom = UDim.new(0, bottom or top or left or 0),
    })
end

local function label(parent, text, size, xAlign)
    return new("TextLabel", {
        BackgroundTransparency = 1,
        Font = S("Font", Enum.Font.Code),
        Text = text or "",
        TextColor3 = C("Text"),
        TextSize = size or S("TextSize", 14),
        TextXAlignment = xAlign or Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Parent = parent,
    })
end

local function safe(callback, ...)
    if typeof(callback) == "function" then
        task.spawn(callback, ...)
    end
end

local function tween(object, properties, time)
    TweenService:Create(
        object,
        TweenInfo.new(time or S("AnimationTime", 0.12), Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        properties
    ):Play()
end

local function makeButton(parent, text)
    return new("TextButton", {
        Size = UDim2.new(1, 0, 0, S("WidgetHeight", 24)),
        BackgroundColor3 = C("Button"),
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Font = S("Font", Enum.Font.Code),
        Text = text or "Button",
        TextColor3 = C("Text"),
        TextSize = S("TextSize", 14),
        Parent = parent,
    }, { stroke(C("Border"), 1) })
end

local function addList(parent, paddingAmount)
    return new("UIListLayout", {
        FillDirection = Enum.FillDirection.Vertical,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, paddingAmount or S("ItemSpacing", Vector2.new(5, 5)).Y),
        Parent = parent,
    })
end

function ReGui:GetNotificationContainer()
    ensureGui()
    local container = self.ScreenGui:FindFirstChild("Notifications")
    if container then
        return container
    end
    container = new("Frame", {
        Name = "Notifications",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -18, 1, -18),
        Size = UDim2.fromOffset(330, 500),
        BackgroundTransparency = 1,
        Parent = self.ScreenGui,
        ZIndex = 1000,
    }, {
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Vertical,
            SortOrder = Enum.SortOrder.LayoutOrder,
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            Padding = UDim.new(0, 8),
        }),
    })
    return container
end

function ReGui:Notify(options)
    options = options or {}
    local container = self:GetNotificationContainer()
    local duration = options.Duration or 4
    local kind = options.Kind or "Info"
    local color = C("Header")
    if kind == "Success" then color = C("Success") end
    if kind == "Warning" then color = C("Warning") end
    if kind == "Error" then color = C("Error") end

    local card = new("Frame", {
        Size = UDim2.new(1, 0, 0, 74),
        BackgroundColor3 = C("PopupBg"),
        BorderSizePixel = 0,
        BackgroundTransparency = 1,
        Parent = container,
        ZIndex = 1001,
    }, { stroke(C("BorderLight"), 1) })

    new("Frame", {
        Size = UDim2.new(0, 4, 1, 0),
        BackgroundColor3 = color,
        BorderSizePixel = 0,
        Parent = card,
        ZIndex = 1002,
    })

    local title = label(card, options.Title or kind, S("TextSize", 14), Enum.TextXAlignment.Left)
    title.Size = UDim2.new(1, -18, 0, 24)
    title.Position = UDim2.fromOffset(12, 6)
    title.ZIndex = 1002

    local body = label(card, options.Text or "Notification", S("SmallTextSize", 13), Enum.TextXAlignment.Left)
    body.Size = UDim2.new(1, -18, 0, 36)
    body.Position = UDim2.fromOffset(12, 31)
    body.TextWrapped = true
    body.TextColor3 = C("TextDisabled")
    body.ZIndex = 1002

    tween(card, { BackgroundTransparency = 0 }, 0.18)
    task.delay(duration, function()
        if card.Parent then
            tween(card, { BackgroundTransparency = 1 }, 0.18)
            task.wait(0.2)
            if card.Parent then
                card:Destroy()
            end
        end
    end)

    return card
end

function ReGui:Modal(options)
    options = options or {}
    ensureGui()
    local overlay = new("Frame", {
        Name = "ModalOverlay",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        Parent = self.ScreenGui,
        ZIndex = 900,
    })
    local box = new("Frame", {
        Size = options.Size or UDim2.fromOffset(360, 160),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = C("PopupBg"),
        BorderSizePixel = 0,
        Parent = overlay,
        ZIndex = 901,
    }, { stroke(C("BorderLight"), 1), padding(10, 10, 10, 10) })
    addList(box, 8)
    local title = label(box, options.Title or "Modal", S("TextSize", 14), Enum.TextXAlignment.Left)
    title.Size = UDim2.new(1, 0, 0, 24)
    title.ZIndex = 902
    local text = label(box, options.Text or "", S("SmallTextSize", 13), Enum.TextXAlignment.Left)
    text.Size = UDim2.new(1, 0, 0, 50)
    text.TextWrapped = true
    text.ZIndex = 902
    local buttons = new("Frame", { Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 1, Parent = box, ZIndex = 902 }, {
        new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) })
    })
    local api = {}
    function api:Close()
        overlay:Destroy()
    end
    local okButton = makeButton(buttons, options.OkText or "OK")
    okButton.Size = UDim2.new(0.5, -3, 1, 0)
    okButton.ZIndex = 903
    okButton.MouseButton1Click:Connect(function()
        safe(options.OnOk)
        api:Close()
    end)
    local cancelButton = makeButton(buttons, options.CancelText or "Cancel")
    cancelButton.Size = UDim2.new(0.5, -3, 1, 0)
    cancelButton.ZIndex = 903
    cancelButton.MouseButton1Click:Connect(function()
        safe(options.OnCancel)
        api:Close()
    end)
    return api
end

function ReGui:RegisterFlag(flag, getter, setter, meta)
    if flag then
        Config:Register(flag, getter, setter, meta)
    end
end

function ReGui:Destroy()
    if self.ScreenGui then
        self.ScreenGui:Destroy()
        self.ScreenGui = nil
    end
    table.clear(self.Windows)
end

function ReGui:Window(options)
    options = options or {}
    ensureGui()

    local window = {}
    window.Tabs = {}
    window.ActiveTab = nil
    window.Collapsed = false
    window.Options = options

    local root = new("Frame", {
        Name = options.Title or "ReGui",
        Size = options.Size or UDim2.fromOffset(380, 280),
        Position = options.Position or UDim2.fromOffset(80, 80),
        BackgroundColor3 = C("WindowBg"),
        BorderSizePixel = 0,
        Parent = self.ScreenGui,
    }, { stroke(C("Border"), 1) })

    local titleBar = new("Frame", {
        Name = "TitleBar",
        Size = UDim2.new(1, 0, 0, S("HeaderHeight", 24)),
        BackgroundColor3 = C("TitleBgActive"),
        BorderSizePixel = 0,
        Parent = root,
    })

    new("Frame", {
        Size = UDim2.new(1, 0, 0, 1),
        Position = UDim2.new(0, 0, 1, -1),
        BackgroundColor3 = C("Border"),
        BorderSizePixel = 0,
        Parent = titleBar,
    })

    local arrow = label(titleBar, I("ArrowDown", "▼"), S("TitleSize", 14), Enum.TextXAlignment.Center)
    arrow.Size = UDim2.fromOffset(22, S("HeaderHeight", 24))

    local title = label(titleBar, " " .. (options.Title or "ReGui"), S("TitleSize", 14), Enum.TextXAlignment.Left)
    title.Size = UDim2.new(1, -50, 1, 0)
    title.Position = UDim2.fromOffset(22, 0)

    local close = new("TextButton", {
        Size = UDim2.fromOffset(24, S("HeaderHeight", 24)),
        Position = UDim2.new(1, -24, 0, 0),
        BackgroundTransparency = 1,
        Font = S("Font", Enum.Font.Code),
        Text = I("Close", "X"),
        TextColor3 = C("Text"),
        TextSize = S("TitleSize", 14),
        AutoButtonColor = false,
        Parent = titleBar,
    })

    local content = new("Frame", {
        Name = "Content",
        Size = UDim2.new(1, 0, 1, -S("HeaderHeight", 24)),
        Position = UDim2.fromOffset(0, S("HeaderHeight", 24)),
        BackgroundColor3 = C("WindowBg"),
        BorderSizePixel = 0,
        Parent = root,
    })

    local menuBar = new("Frame", {
        Name = "MenuBar",
        Size = UDim2.new(1, 0, 0, 0),
        Position = UDim2.fromOffset(0, 0),
        BackgroundColor3 = C("MenuBarBg"),
        BorderSizePixel = 0,
        Visible = false,
        Parent = content,
    }, {
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 2),
        }),
        padding(4, 4, 2, 2),
    })

    local tabBar = new("Frame", {
        Name = "TabBar",
        BackgroundColor3 = C("MenuBarBg"),
        BorderSizePixel = 0,
        Parent = content,
    }, {
        new("UIListLayout", {
            FillDirection = Enum.FillDirection.Horizontal,
            SortOrder = Enum.SortOrder.LayoutOrder,
            Padding = UDim.new(0, 2),
        }),
        padding(4, 4, 3, 3),
    })

    local pages = new("Frame", {
        Name = "Pages",
        BackgroundTransparency = 1,
        Parent = content,
    })

    local resize = label(root, I("Resize", "◢"), 17, Enum.TextXAlignment.Center)
    resize.Size = UDim2.fromOffset(18, 18)
    resize.Position = UDim2.new(1, -18, 1, -18)
    resize.TextColor3 = C("ResizeGrip")
    resize.ZIndex = 20

    local function relayout()
        local menuHeight = menuBar.Visible and S("MenuBarHeight", 24) or 0
        local tabHeight = options.NoTabs and 0 or (S("TabHeight", 22) + 4)
        menuBar.Size = UDim2.new(1, 0, 0, menuHeight)
        tabBar.Visible = not options.NoTabs
        tabBar.Position = UDim2.fromOffset(0, menuHeight)
        tabBar.Size = UDim2.new(1, 0, 0, tabHeight)
        pages.Position = UDim2.fromOffset(0, menuHeight + tabHeight)
        pages.Size = UDim2.new(1, 0, 1, -(menuHeight + tabHeight))
    end
    relayout()

    do
        local dragging = false
        local dragStart
        local startPosition

        titleBar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPosition = root.Position
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                    end
                end)
            end
        end)

        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                local delta = input.Position - dragStart
                root.Position = UDim2.new(
                    startPosition.X.Scale,
                    startPosition.X.Offset + delta.X,
                    startPosition.Y.Scale,
                    startPosition.Y.Offset + delta.Y
                )
            end
        end)
    end

    do
        local resizing = false
        local startMouse
        local startSize

        resize.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                resizing = true
                startMouse = input.Position
                startSize = root.AbsoluteSize
            end
        end)

        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                resizing = false
            end
        end)

        UserInputService.InputChanged:Connect(function(input)
            if resizing and input.UserInputType == Enum.UserInputType.MouseMovement then
                local delta = input.Position - startMouse
                root.Size = UDim2.fromOffset(
                    math.max(220, startSize.X + delta.X),
                    math.max(90, startSize.Y + delta.Y)
                )
            end
        end)
    end

    function window:SetCollapsed(state)
        self.Collapsed = state == true
        arrow.Text = self.Collapsed and I("ArrowRight", "▶") or I("ArrowDown", "▼")
        content.Visible = not self.Collapsed
        resize.Visible = not self.Collapsed
        if self.Collapsed then
            root.Size = UDim2.fromOffset(root.AbsoluteSize.X, S("HeaderHeight", 24))
        else
            root.Size = options.Size or UDim2.fromOffset(380, 280)
        end
    end

    arrow.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            window:SetCollapsed(not window.Collapsed)
        end
    end)

    close.MouseEnter:Connect(function() close.TextColor3 = C("Error") end)
    close.MouseLeave:Connect(function() close.TextColor3 = C("Text") end)
    close.MouseButton1Click:Connect(function() root:Destroy() end)

    function window:SelectTab(tab)
        for _, item in ipairs(self.Tabs) do
            local active = item == tab
            item.Page.Visible = active
            item.Button.BackgroundColor3 = active and C("TabActive") or C("Tab")
            item.Button.TextColor3 = active and C("Text") or C("TextDisabled")
        end
        self.ActiveTab = tab
    end

    function window:MenuBar()
        menuBar.Visible = true
        relayout()
        local bar = {}

        function bar:Button(text, callback)
            local button = new("TextButton", {
                Size = UDim2.fromOffset(math.max(54, #text * 8 + 14), S("MenuBarHeight", 24) - 4),
                BackgroundTransparency = 1,
                AutoButtonColor = false,
                Font = S("Font", Enum.Font.Code),
                Text = text,
                TextColor3 = C("Text"),
                TextSize = S("TextSize", 14),
                Parent = menuBar,
            })
            button.MouseEnter:Connect(function() button.BackgroundColor3 = C("HeaderHovered"); button.BackgroundTransparency = 0 end)
            button.MouseLeave:Connect(function() button.BackgroundTransparency = 1 end)
            button.MouseButton1Click:Connect(function() safe(callback) end)
            return button
        end

        function bar:Menu(text)
            local menu = {}
            local button = bar:Button(text .. " " .. I("ArrowDown", "▼"))
            local popup = new("Frame", {
                Size = UDim2.fromOffset(160, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Position = UDim2.fromOffset(0, S("MenuBarHeight", 24)),
                BackgroundColor3 = C("PopupBg"),
                BorderSizePixel = 0,
                Visible = false,
                Parent = button,
                ZIndex = 50,
            }, {
                stroke(C("BorderLight"), 1),
                new("UIListLayout", {
                    FillDirection = Enum.FillDirection.Vertical,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 2),
                }),
                padding(4, 4, 4, 4),
            })
            button.MouseButton1Click:Connect(function()
                popup.Visible = not popup.Visible
            end)

            function menu:Item(itemText, callback)
                local item = makeButton(popup, itemText)
                item.ZIndex = 51
                item.MouseButton1Click:Connect(function()
                    popup.Visible = false
                    safe(callback)
                end)
                return item
            end

            function menu:Separator()
                return new("Frame", {
                    Size = UDim2.new(1, 0, 0, 1),
                    BackgroundColor3 = C("Separator"),
                    BorderSizePixel = 0,
                    Parent = popup,
                    ZIndex = 51,
                })
            end

            return menu
        end

        return bar
    end

    function window:Tab(name)
        local tab = {}
        tab.Name = name

        local tabButton = new("TextButton", {
            Size = UDim2.fromOffset(math.max(58, (#name * 9) + 18), S("TabHeight", 22)),
            BackgroundColor3 = C("Tab"),
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Font = S("Font", Enum.Font.Code),
            Text = name,
            TextColor3 = C("TextDisabled"),
            TextSize = S("TextSize", 14),
            Parent = tabBar,
        }, { stroke(C("Border"), 1) })

        local page = new("ScrollingFrame", {
            Name = name .. "Page",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = S("ScrollbarSize", 7),
            ScrollBarImageColor3 = C("ScrollbarGrab"),
            CanvasSize = UDim2.fromOffset(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Visible = false,
            Parent = pages,
        }, {
            new("UIListLayout", {
                FillDirection = Enum.FillDirection.Vertical,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, S("ItemSpacing", Vector2.new(5, 5)).Y),
            }),
            padding(
                S("WindowPadding", Vector2.new(8, 8)).X,
                S("WindowPadding", Vector2.new(8, 8)).X,
                S("WindowPadding", Vector2.new(8, 8)).Y,
                S("WindowPadding", Vector2.new(8, 8)).Y
            ),
        })

        tab.Button = tabButton
        tab.Page = page

        tabButton.MouseButton1Click:Connect(function() window:SelectTab(tab) end)
        tabButton.MouseEnter:Connect(function()
            if window.ActiveTab ~= tab then tabButton.BackgroundColor3 = C("TabHovered") end
        end)
        tabButton.MouseLeave:Connect(function()
            if window.ActiveTab ~= tab then tabButton.BackgroundColor3 = C("Tab") end
        end)

        local function currentPage()
            return page
        end

        function tab:Label(text)
            local widget = label(currentPage(), text, S("TextSize", 14), Enum.TextXAlignment.Left)
            widget.Size = UDim2.new(1, 0, 0, S("WidgetHeight", 24))
            widget.TextWrapped = true
            return widget
        end

        function tab:Separator(text)
            local holder = new("Frame", {
                Size = UDim2.new(1, 0, 0, S("SeparatorHeight", 18)),
                BackgroundTransparency = 1,
                Parent = currentPage(),
            })
            new("Frame", {
                Size = UDim2.new(1, 0, 0, 1),
                Position = UDim2.new(0, 0, 0.5, 0),
                BackgroundColor3 = C("Separator"),
                BorderSizePixel = 0,
                Parent = holder,
            })
            local widget = label(holder, "─ " .. tostring(text or ""), S("TextSize", 14), Enum.TextXAlignment.Left)
            widget.Size = UDim2.fromScale(1, 1)
            return holder
        end

        function tab:Button(text, callback)
            local widget = makeButton(currentPage(), text)
            widget.MouseEnter:Connect(function() tween(widget, { BackgroundColor3 = C("ButtonHovered") }) end)
            widget.MouseLeave:Connect(function() tween(widget, { BackgroundColor3 = C("Button") }) end)
            widget.MouseButton1Click:Connect(function() safe(callback) end)
            return widget
        end

        function tab:Toggle(text, flag, default, callback)
            local value = default == true
            local row = new("TextButton", {
                Size = UDim2.new(1, 0, 0, S("WidgetHeight", 24)),
                BackgroundTransparency = 1,
                AutoButtonColor = false,
                Text = "",
                Parent = currentPage(),
            })
            local box = new("Frame", {
                Size = UDim2.fromOffset(20, 20),
                Position = UDim2.fromOffset(0, 2),
                BackgroundColor3 = value and C("FrameBgActive") or C("FrameBg"),
                BorderSizePixel = 0,
                Parent = row,
            }, { stroke(C("Border"), 1) })
            local mark = label(box, value and I("Check", "✓") or "", S("TextSize", 14), Enum.TextXAlignment.Center)
            mark.Size = UDim2.fromScale(1, 1)
            local textWidget = label(row, text, S("TextSize", 14), Enum.TextXAlignment.Left)
            textWidget.Size = UDim2.new(1, -28, 1, 0)
            textWidget.Position = UDim2.fromOffset(28, 0)

            local function set(newValue, silent)
                value = newValue == true
                box.BackgroundColor3 = value and C("FrameBgActive") or C("FrameBg")
                mark.Text = value and I("Check", "✓") or ""
                if not silent then safe(callback, value) end
            end

            row.MouseButton1Click:Connect(function() set(not value) end)
            ReGui:RegisterFlag(flag, function() return value end, set, { default = default == true, type = "boolean" })
            return { Set = set, Get = function() return value end }
        end

        function tab:Input(text, flag, default, callback)
            local row = new("Frame", {
                Size = UDim2.new(1, 0, 0, S("WidgetHeight", 24) + 2),
                BackgroundTransparency = 1,
                Parent = currentPage(),
            })
            local input = new("TextBox", {
                Size = UDim2.new(0.58, 0, 0, S("WidgetHeight", 24)),
                BackgroundColor3 = C("FrameBg"),
                BorderSizePixel = 0,
                ClearTextOnFocus = false,
                Font = S("Font", Enum.Font.Code),
                Text = tostring(default or ""),
                PlaceholderText = text,
                PlaceholderColor3 = C("TextDisabled"),
                TextColor3 = C("Text"),
                TextSize = S("TextSize", 14),
                Parent = row,
            }, { stroke(C("Border"), 1), padding(6, 6, 0, 0) })
            local textWidget = label(row, text, S("TextSize", 14), Enum.TextXAlignment.Left)
            textWidget.Size = UDim2.new(0.4, -6, 1, 0)
            textWidget.Position = UDim2.new(0.6, 6, 0, 0)

            local function set(value, silent)
                input.Text = tostring(value or "")
                if not silent then safe(callback, input.Text) end
            end

            input.FocusLost:Connect(function() set(input.Text) end)
            ReGui:RegisterFlag(flag, function() return input.Text end, set, { default = tostring(default or ""), type = "string" })
            return input
        end

        function tab:Slider(text, flag, min, max, default, callback)
            min = tonumber(min) or 0
            max = tonumber(max) or 100
            local value = math.clamp(tonumber(default) or min, min, max)
            local row = new("Frame", {
                Size = UDim2.new(1, 0, 0, S("WidgetHeight", 24) + 2),
                BackgroundTransparency = 1,
                Parent = currentPage(),
            })
            local bar = new("Frame", {
                Size = UDim2.new(0.58, 0, 0, S("WidgetHeight", 24)),
                BackgroundColor3 = C("FrameBg"),
                BorderSizePixel = 0,
                Parent = row,
            }, { stroke(C("Border"), 1) })
            local fill = new("Frame", {
                Size = UDim2.new((value - min) / math.max(max - min, 0.0001), 0, 1, 0),
                BackgroundColor3 = C("SliderGrab"),
                BorderSizePixel = 0,
                Parent = bar,
            })
            local valueText = label(bar, tostring(value), S("TextSize", 14), Enum.TextXAlignment.Center)
            valueText.Size = UDim2.fromScale(1, 1)
            valueText.ZIndex = 3
            local textWidget = label(row, text, S("TextSize", 14), Enum.TextXAlignment.Left)
            textWidget.Size = UDim2.new(0.4, -6, 1, 0)
            textWidget.Position = UDim2.new(0.6, 6, 0, 0)

            local dragging = false
            local function set(newValue, silent)
                value = math.clamp(tonumber(newValue) or min, min, max)
                local alpha = (value - min) / math.max(max - min, 0.0001)
                fill.Size = UDim2.new(alpha, 0, 1, 0)
                valueText.Text = tostring(math.floor(value * 1000) / 1000)
                if not silent then safe(callback, value) end
            end
            local function setFromX(x)
                local alpha = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
                set(math.floor((min + (max - min) * alpha) * 1000) / 1000)
            end
            bar.InputBegan:Connect(function(inputObject)
                if inputObject.UserInputType == Enum.UserInputType.MouseButton1 or inputObject.UserInputType == Enum.UserInputType.Touch then
                    dragging = true
                    setFromX(inputObject.Position.X)
                end
            end)
            UserInputService.InputEnded:Connect(function(inputObject)
                if inputObject.UserInputType == Enum.UserInputType.MouseButton1 or inputObject.UserInputType == Enum.UserInputType.Touch then
                    dragging = false
                end
            end)
            UserInputService.InputChanged:Connect(function(inputObject)
                if dragging and (inputObject.UserInputType == Enum.UserInputType.MouseMovement or inputObject.UserInputType == Enum.UserInputType.Touch) then
                    setFromX(inputObject.Position.X)
                end
            end)
            ReGui:RegisterFlag(flag, function() return value end, set, { default = default or min, type = "number" })
            return { Set = set, Get = function() return value end }
        end

        function tab:Dropdown(text, flag, values, default, callback)
            values = values or {}
            local value = default or values[1] or ""
            local index = 1
            for i, item in ipairs(values) do
                if item == value then index = i break end
            end
            local widget = makeButton(currentPage(), tostring(value) .. "  " .. I("ArrowRight", "▶") .. "  " .. text)
            local function set(newValue, silent)
                value = newValue
                widget.Text = tostring(value) .. "  " .. I("ArrowRight", "▶") .. "  " .. text
                if not silent then safe(callback, value) end
            end
            widget.MouseButton1Click:Connect(function()
                if #values == 0 then return end
                index += 1
                if index > #values then index = 1 end
                set(values[index])
            end)
            ReGui:RegisterFlag(flag, function() return value end, set, { default = default, type = "string" })
            return { Set = set, Get = function() return value end }
        end

        function tab:Keybind(text, flag, default, callback)
            local key = default or Enum.KeyCode.Unknown
            local listening = false
            local widget = makeButton(currentPage(), text .. ": " .. tostring(key.Name or key))
            local function set(newKey, silent)
                key = newKey
                widget.Text = text .. ": " .. tostring(key.Name or key)
                if not silent then safe(callback, key) end
            end
            widget.MouseButton1Click:Connect(function()
                listening = true
                widget.Text = text .. ": ..."
            end)
            UserInputService.InputBegan:Connect(function(inputObject, gameProcessed)
                if gameProcessed or not listening then return end
                if inputObject.UserInputType == Enum.UserInputType.Keyboard then
                    listening = false
                    set(inputObject.KeyCode)
                end
            end)
            ReGui:RegisterFlag(flag, function() return key.Name end, function(value, silent)
                set(Enum.KeyCode[value] or key, silent)
            end, { default = key.Name, type = "keycode" })
            return { Set = set, Get = function() return key end }
        end

        function tab:ColorPicker(text, flag, default, callback)
            default = default or Color3.fromRGB(255, 255, 255)
            local color = default
            local holder = new("Frame", {
                Size = UDim2.new(1, 0, 0, 102),
                BackgroundColor3 = C("ChildBg"),
                BorderSizePixel = 0,
                Parent = currentPage(),
            }, { stroke(C("Border"), 1), padding(7, 7, 5, 7) })
            addList(holder, 4)

            local top = new("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Parent = holder })
            local preview = new("Frame", {
                Size = UDim2.fromOffset(42, 20),
                Position = UDim2.new(1, -42, 0, 2),
                BackgroundColor3 = color,
                BorderSizePixel = 0,
                Parent = top,
            }, { stroke(C("BorderLight"), 1) })
            local titleWidget = label(top, text, S("TextSize", 14), Enum.TextXAlignment.Left)
            titleWidget.Size = UDim2.new(1, -50, 1, 0)

            local r = math.floor(color.R * 255 + 0.5)
            local g = math.floor(color.G * 255 + 0.5)
            local b = math.floor(color.B * 255 + 0.5)

            local function miniSlider(channelName, channelValue, channelColor)
                local row = new("Frame", { Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Parent = holder })
                local nameLabel = label(row, channelName, S("SmallTextSize", 13), Enum.TextXAlignment.Left)
                nameLabel.Size = UDim2.fromOffset(18, 20)
                local bar = new("Frame", {
                    Size = UDim2.new(1, -70, 0, 16),
                    Position = UDim2.fromOffset(22, 2),
                    BackgroundColor3 = C("FrameBg"),
                    BorderSizePixel = 0,
                    Parent = row,
                }, { stroke(C("Border"), 1) })
                local fill = new("Frame", {
                    Size = UDim2.new(channelValue / 255, 0, 1, 0),
                    BackgroundColor3 = channelColor,
                    BorderSizePixel = 0,
                    Parent = bar,
                })
                local valueLabel = label(row, tostring(channelValue), S("SmallTextSize", 13), Enum.TextXAlignment.Right)
                valueLabel.Size = UDim2.fromOffset(44, 20)
                valueLabel.Position = UDim2.new(1, -44, 0, 0)

                local dragging = false
                local api = {}
                local function setValue(v)
                    v = math.clamp(math.floor(tonumber(v) or 0), 0, 255)
                    fill.Size = UDim2.new(v / 255, 0, 1, 0)
                    valueLabel.Text = tostring(v)
                    api.Value = v
                end
                local function setFromX(x)
                    local alpha = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
                    setValue(alpha * 255)
                end
                bar.InputBegan:Connect(function(inputObject)
                    if inputObject.UserInputType == Enum.UserInputType.MouseButton1 or inputObject.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                        setFromX(inputObject.Position.X)
                    end
                end)
                UserInputService.InputEnded:Connect(function(inputObject)
                    if inputObject.UserInputType == Enum.UserInputType.MouseButton1 or inputObject.UserInputType == Enum.UserInputType.Touch then
                        dragging = false
                    end
                end)
                UserInputService.InputChanged:Connect(function(inputObject)
                    if dragging and (inputObject.UserInputType == Enum.UserInputType.MouseMovement or inputObject.UserInputType == Enum.UserInputType.Touch) then
                        setFromX(inputObject.Position.X)
                    end
                end)
                api.Value = channelValue
                api.Set = setValue
                return api
            end

            local red = miniSlider("R", r, Color3.fromRGB(230, 70, 70))
            local green = miniSlider("G", g, Color3.fromRGB(70, 200, 100))
            local blue = miniSlider("B", b, Color3.fromRGB(70, 130, 230))

            local function update(silent)
                color = Color3.fromRGB(red.Value, green.Value, blue.Value)
                preview.BackgroundColor3 = color
                if not silent then safe(callback, color) end
            end

            local oldSetR, oldSetG, oldSetB = red.Set, green.Set, blue.Set
            red.Set = function(v) oldSetR(v) update(false) end
            green.Set = function(v) oldSetG(v) update(false) end
            blue.Set = function(v) oldSetB(v) update(false) end

            ReGui:RegisterFlag(flag, function()
                return { red.Value, green.Value, blue.Value }
            end, function(value, silent)
                if typeof(value) == "Color3" then
                    red.Set(math.floor(value.R * 255 + 0.5))
                    green.Set(math.floor(value.G * 255 + 0.5))
                    blue.Set(math.floor(value.B * 255 + 0.5))
                elseif type(value) == "table" then
                    oldSetR(value[1] or red.Value)
                    oldSetG(value[2] or green.Value)
                    oldSetB(value[3] or blue.Value)
                    update(silent)
                end
            end, { default = { r, g, b }, type = "color" })

            return { Set = function(newColor) Config:Set(flag, newColor, false) end, Get = function() return color end }
        end

        function tab:Paragraph(text, height)
            local widget = label(currentPage(), text, S("SmallTextSize", 13), Enum.TextXAlignment.Left)
            widget.Size = UDim2.new(1, 0, 0, height or 54)
            widget.TextWrapped = true
            widget.TextYAlignment = Enum.TextYAlignment.Top
            return widget
        end

        function tab:ProgressBar(text, flag, default, callback)
            local value = math.clamp(tonumber(default) or 0, 0, 1)
            local holder = new("Frame", {
                Size = UDim2.new(1, 0, 0, S("WidgetHeight", 24)),
                BackgroundColor3 = C("FrameBg"),
                BorderSizePixel = 0,
                Parent = currentPage(),
            }, { stroke(C("Border"), 1) })
            local fill = new("Frame", {
                Size = UDim2.new(value, 0, 1, 0),
                BackgroundColor3 = C("SliderGrab"),
                BorderSizePixel = 0,
                Parent = holder,
            })
            local textWidget = label(holder, text .. " " .. tostring(math.floor(value * 100)) .. "%", S("TextSize", 14), Enum.TextXAlignment.Center)
            textWidget.Size = UDim2.fromScale(1, 1)
            textWidget.ZIndex = 3
            local function set(newValue, silent)
                value = math.clamp(tonumber(newValue) or 0, 0, 1)
                fill.Size = UDim2.new(value, 0, 1, 0)
                textWidget.Text = text .. " " .. tostring(math.floor(value * 100)) .. "%"
                if not silent then safe(callback, value) end
            end
            ReGui:RegisterFlag(flag, function() return value end, set, { default = default or 0, type = "number" })
            return { Set = set, Get = function() return value end }
        end

        function tab:SearchBox(text, items, callback)
            items = items or {}
            local holder = new("Frame", {
                Size = UDim2.new(1, 0, 0, 160),
                BackgroundColor3 = C("ChildBg"),
                BorderSizePixel = 0,
                Parent = currentPage(),
            }, { stroke(C("Border"), 1), padding(6, 6, 6, 6) })
            addList(holder, 5)
            local input = new("TextBox", {
                Size = UDim2.new(1, 0, 0, S("WidgetHeight", 24)),
                BackgroundColor3 = C("FrameBg"),
                BorderSizePixel = 0,
                Font = S("Font", Enum.Font.Code),
                Text = "",
                PlaceholderText = text or "Search",
                PlaceholderColor3 = C("TextDisabled"),
                TextColor3 = C("Text"),
                TextSize = S("TextSize", 14),
                Parent = holder,
            }, { stroke(C("Border"), 1), padding(6, 6, 0, 0) })
            local results = new("ScrollingFrame", {
                Size = UDim2.new(1, 0, 1, -29),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = S("ScrollbarSize", 7),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.fromOffset(0, 0),
                Parent = holder,
            })
            addList(results, 3)
            local buttons = {}
            local function rebuild(query)
                for _, button in ipairs(buttons) do
                    button:Destroy()
                end
                table.clear(buttons)
                query = string.lower(query or "")
                for _, item in ipairs(items) do
                    local value = tostring(item)
                    if query == "" or string.find(string.lower(value), query, 1, true) then
                        local button = makeButton(results, value)
                        button.MouseButton1Click:Connect(function()
                            safe(callback, item)
                        end)
                        table.insert(buttons, button)
                    end
                end
            end
            input:GetPropertyChangedSignal("Text"):Connect(function()
                rebuild(input.Text)
            end)
            rebuild("")
            return { Input = input, Results = results, Refresh = rebuild }
        end

        function tab:Child(title, height)
            local section = {}
            local holder = new("Frame", {
                Size = UDim2.new(1, 0, 0, height or 180),
                BackgroundColor3 = C("ChildBg"),
                BorderSizePixel = 0,
                Parent = currentPage(),
            }, { stroke(C("Border"), 1), padding(7, 7, 7, 7) })
            local titleWidget = label(holder, title or "Child", S("TextSize", 14), Enum.TextXAlignment.Left)
            titleWidget.Size = UDim2.new(1, 0, 0, 22)
            local inner = new("ScrollingFrame", {
                Size = UDim2.new(1, 0, 1, -26),
                Position = UDim2.fromOffset(0, 26),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = S("ScrollbarSize", 7),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.fromOffset(0, 0),
                Parent = holder,
            })
            addList(inner, S("ItemSpacing", Vector2.new(5, 5)).Y)
            local originalPage = page
            local methods = { "Label", "Paragraph", "Separator", "Button", "Toggle", "Input", "Slider", "Dropdown", "Keybind", "ColorPicker", "ProgressBar", "SearchBox", "Table", "TreeNode", "Child" }
            for _, method in ipairs(methods) do
                section[method] = function(_, ...)
                    page = inner
                    local result = tab[method](tab, ...)
                    page = originalPage
                    return result
                end
            end
            section.Frame = holder
            section.Page = inner
            return section
        end

        function tab:Table(options)
            options = options or {}
            local columns = options.Columns or { "One", "Two", "Three" }
            local rowHeight = options.RowHeight or 22
            local tableObject = { Rows = {}, Columns = columns }

            local outer = new("Frame", {
                Size = UDim2.new(1, 0, 0, options.Height or 180),
                BackgroundColor3 = C("ChildBg"),
                BorderSizePixel = 0,
                Parent = currentPage(),
            }, { stroke(C("Border"), 1) })

            local header = new("Frame", {
                Size = UDim2.new(1, 0, 0, rowHeight),
                BackgroundColor3 = C("MenuBarBg"),
                BorderSizePixel = 0,
                Parent = outer,
            }, {
                new("UIListLayout", {
                    FillDirection = Enum.FillDirection.Horizontal,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                }),
            })

            for _, column in ipairs(columns) do
                local cell = label(header, " " .. tostring(column), S("SmallTextSize", 13), Enum.TextXAlignment.Left)
                cell.Size = UDim2.new(1 / #columns, 0, 1, 0)
                cell.BackgroundTransparency = 0
                cell.BackgroundColor3 = C("MenuBarBg")
                cell.BorderSizePixel = 0
                stroke(C("Border"), 1).Parent = cell
            end

            local body = new("ScrollingFrame", {
                Size = UDim2.new(1, 0, 1, -rowHeight),
                Position = UDim2.fromOffset(0, rowHeight),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ScrollBarThickness = S("ScrollbarSize", 7),
                ScrollBarImageColor3 = C("ScrollbarGrab"),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                CanvasSize = UDim2.fromOffset(0, 0),
                Parent = outer,
            }, {
                new("UIListLayout", {
                    FillDirection = Enum.FillDirection.Vertical,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                }),
            })

            function tableObject:AddRow(values)
                values = values or {}
                local row = new("Frame", {
                    Size = UDim2.new(1, 0, 0, rowHeight),
                    BackgroundColor3 = (#self.Rows % 2 == 0) and C("WindowBg") or C("FrameBg"),
                    BorderSizePixel = 0,
                    Parent = body,
                }, {
                    new("UIListLayout", {
                        FillDirection = Enum.FillDirection.Horizontal,
                        SortOrder = Enum.SortOrder.LayoutOrder,
                    }),
                })
                for index = 1, #columns do
                    local cell = label(row, " " .. tostring(values[index] or ""), S("SmallTextSize", 13), Enum.TextXAlignment.Left)
                    cell.Size = UDim2.new(1 / #columns, 0, 1, 0)
                    cell.BackgroundTransparency = 1
                end
                table.insert(self.Rows, row)
                return row
            end

            function tableObject:Clear()
                for _, row in ipairs(self.Rows) do
                    row:Destroy()
                end
                table.clear(self.Rows)
            end

            function tableObject:SetRows(rows)
                self:Clear()
                for _, values in ipairs(rows or {}) do
                    self:AddRow(values)
                end
            end

            if options.Rows then
                tableObject:SetRows(options.Rows)
            end

            tableObject.Frame = outer
            tableObject.Body = body
            return tableObject
        end

        function tab:TreeNode(text, defaultOpen)
            local section = {}
            local open = defaultOpen ~= false
            local header = new("TextButton", {
                Size = UDim2.new(1, 0, 0, S("WidgetHeight", 24)),
                BackgroundColor3 = C("Header"),
                BorderSizePixel = 0,
                AutoButtonColor = false,
                Font = S("Font", Enum.Font.Code),
                Text = (open and I("ArrowDown", "▼") or I("ArrowRight", "▶")) .. " " .. text,
                TextColor3 = C("Text"),
                TextSize = S("TextSize", 14),
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = currentPage(),
            }, { stroke(C("Border"), 1), padding(7, 0, 0, 0) })

            local inner = new("Frame", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Visible = open,
                Parent = currentPage(),
            }, {
                new("UIListLayout", {
                    FillDirection = Enum.FillDirection.Vertical,
                    SortOrder = Enum.SortOrder.LayoutOrder,
                    Padding = UDim.new(0, 4),
                }),
                padding(S("IndentSpacing", 16), 0, 3, 4),
            })

            header.MouseButton1Click:Connect(function()
                open = not open
                inner.Visible = open
                header.Text = (open and I("ArrowDown", "▼") or I("ArrowRight", "▶")) .. " " .. text
            end)

            local originalPage = page
            local function proxy(method)
                return function(_, ...)
                    page = inner
                    local result = tab[method](tab, ...)
                    page = originalPage
                    return result
                end
            end

            section.Label = proxy("Label")
            section.Paragraph = proxy("Paragraph")
            section.Separator = proxy("Separator")
            section.Button = proxy("Button")
            section.Toggle = proxy("Toggle")
            section.Input = proxy("Input")
            section.Slider = proxy("Slider")
            section.Dropdown = proxy("Dropdown")
            section.Keybind = proxy("Keybind")
            section.ColorPicker = proxy("ColorPicker")
            section.ProgressBar = proxy("ProgressBar")
            section.SearchBox = proxy("SearchBox")
            section.Child = proxy("Child")
            section.Table = proxy("Table")
            section.TreeNode = proxy("TreeNode")
            section.CollapsingHeader = section.TreeNode
            return section
        end

        tab.CollapsingHeader = tab.TreeNode

        table.insert(window.Tabs, tab)
        if not window.ActiveTab then
            window:SelectTab(tab)
        end
        return tab
    end

    if options.NoTabs then
        local main = window:Tab("Main")
        options.NoTabs = true
        relayout()
        window.MainTab = main
    end

    window.Root = root
    window.Content = content
    window.Pages = pages
    window.TabBar = tabBar
    window.MenuBarFrame = menuBar
    window.Relayout = relayout

    table.insert(self.Windows, window)
    return window
end

function ReGui:ConfigManager(parentTab)
    local tab = parentTab
    local madeWindow
    if not tab then
        madeWindow = self:Window({
            Title = "ReGui Config Manager",
            Size = UDim2.fromOffset(420, 300),
            Position = UDim2.fromOffset(120, 120),
        })
        tab = madeWindow:Tab("Configs")
    end

    tab:Separator("Config Manager")
    local profileInput = tab:Input("Profile", "regui.config.profile", Config.Profile, function(text)
        Config:SetProfile(text)
    end)

    tab:Button("Save Config", function()
        Config:SetProfile(profileInput.Text)
        local ok, message = Config:Save(profileInput.Text)
        self:Notify({ Kind = ok and "Success" or "Error", Title = "Config", Text = message })
    end)

    tab:Button("Load Config", function()
        Config:SetProfile(profileInput.Text)
        local ok, message = Config:Load(profileInput.Text)
        self:Notify({ Kind = ok and "Success" or "Error", Title = "Config", Text = message })
    end)

    tab:Button("Delete Config", function()
        Config:SetProfile(profileInput.Text)
        local ok, message = Config:Delete(profileInput.Text)
        self:Notify({ Kind = ok and "Warning" or "Error", Title = "Config", Text = message })
    end)

    tab:Button("Export Config to Clipboard / Console", function()
        local exported = Config:Export()
        if typeof(setclipboard) == "function" then
            setclipboard(exported)
            self:Notify({ Kind = "Success", Title = "Export", Text = "Config copied to clipboard" })
        else
            print("[ReGui Config Export]", exported)
            self:Notify({ Kind = "Warning", Title = "Export", Text = "setclipboard not found, printed to console" })
        end
    end)

    local importInput = tab:Input("Import JSON", "regui.config.import_json", "")
    tab:Button("Import JSON", function()
        local ok, message = Config:Import(importInput.Text)
        self:Notify({ Kind = ok and "Success" or "Error", Title = "Import", Text = message })
    end)

    tab:Button("Reset Registered Values", function()
        Config:Reset(false)
        self:Notify({ Kind = "Warning", Title = "Config", Text = "Registered values reset" })
    end)

    return madeWindow or tab
end

function ReGui:Demo()
    local window = self:Window({
        Title = "Dear ReGui Demo",
        Size = UDim2.fromOffset(620, 480),
        Position = UDim2.fromOffset(80, 80),
    })

    local menu = window:MenuBar()
    local fileMenu = menu:Menu("File")
    fileMenu:Item("Save", function()
        local ok, message = Config:Save("default")
        ReGui:Notify({ Kind = ok and "Success" or "Error", Title = "File", Text = message })
    end)
    fileMenu:Item("Load", function()
        local ok, message = Config:Load("default")
        ReGui:Notify({ Kind = ok and "Success" or "Error", Title = "File", Text = message })
    end)
    fileMenu:Separator()
    fileMenu:Item("Notify", function()
        ReGui:Notify({ Title = "ReGui", Text = "Notification system works", Kind = "Success" })
    end)

    local themeMenu = menu:Menu("Theme")
    themeMenu:Item("Classic Blue", function() Theme:ApplyPalette("ClassicBlue") ReGui:Notify({ Title = "Theme", Text = "Restart/recreate UI to fully redraw colors", Kind = "Info" }) end)
    themeMenu:Item("Green", function() Theme:ApplyPalette("Green") ReGui:Notify({ Title = "Theme", Text = "Green palette applied", Kind = "Success" }) end)
    themeMenu:Item("Red", function() Theme:ApplyPalette("Red") ReGui:Notify({ Title = "Theme", Text = "Red palette applied", Kind = "Warning" }) end)
    themeMenu:Item("Purple", function() Theme:ApplyPalette("Purple") ReGui:Notify({ Title = "Theme", Text = "Purple palette applied", Kind = "Success" }) end)

    local widgets = window:Tab("Widgets")
    widgets:Label("Clean split ReGui-like UI")
    widgets:Separator("Basic")
    widgets:Button("Button", function() print("Button clicked") end)
    widgets:Toggle("Toggle", "demo.toggle", false, function(value) print("Toggle", value) end)
    widgets:Input("InputText", "demo.input", "Hello")
    widgets:Slider("SliderFloat", "demo.slider", 0, 1, 0.5)
    widgets:Dropdown("Combo", "demo.combo", { "One", "Two", "Three" }, "One")
    widgets:Keybind("Keybind", "demo.keybind", Enum.KeyCode.F)
    widgets:ColorPicker("Accent Color", "demo.color", C("Button"), function(color)
        Theme:SetColor("Button", color)
    end)

    local tree = widgets:TreeNode("Tree Node", true)
    tree:Label("Nested label")
    tree:Button("Nested button", function() print("Nested button") end)
    tree:Toggle("Nested toggle", "demo.nested_toggle", true)

    local tables = window:Tab("Tables")
    tables:Label("Table widget")
    local tableWidget = tables:Table({
        Columns = { "Name", "Value", "State" },
        Height = 220,
        Rows = {
            { "WalkSpeed", "16", "Default" },
            { "JumpPower", "50", "Default" },
            { "AutoFarm", "false", "Off" },
        },
    })
    tables:Button("Add Row", function()
        tableWidget:AddRow({ "Row " .. tostring(#tableWidget.Rows + 1), math.random(1, 100), "Generated" })
    end)
    tables:Button("Clear Rows", function()
        tableWidget:Clear()
    end)

    local configTab = window:Tab("Config")
    self:ConfigManager(configTab)

    local themeTab = window:Tab("Theme")
    themeTab:Label("Theme editor")
    themeTab:Dropdown("Palette", "demo.palette", { "ClassicBlue", "Green", "Red", "Purple" }, "ClassicBlue", function(value)
        Theme:ApplyPalette(value)
        ReGui:Notify({ Title = "Theme", Text = "Palette applied: " .. value, Kind = "Success" })
    end)
    themeTab:ColorPicker("Window Background", "theme.window_bg", C("WindowBg"), function(color)
        Theme:SetColor("WindowBg", color)
    end)
    themeTab:ColorPicker("Button", "theme.button", C("Button"), function(color)
        Theme:SetColor("Button", color)
    end)

    return window
end


_G.ReGui = ReGui
return ReGui
